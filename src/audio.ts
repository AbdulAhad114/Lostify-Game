/**
 * Procedural WebAudio for Paper Sea: rain bed, thunder, paper and water SFX, and "Mira's Tune".
 * No audio files. The context is created on the first user gesture (required on iOS).
 */
export class Sound {
  private ctx: AudioContext | null = null;
  private master: GainNode | null = null;
  private rainGain: GainNode | null = null;
  private rainFilter: BiquadFilterNode | null = null;
  private noiseBuf: AudioBuffer | null = null;
  muted = false;

  unlock() {
    if (this.ctx) {
      if (this.ctx.state === 'suspended') void this.ctx.resume();
      return;
    }
    const AC = window.AudioContext ?? (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    if (!AC) return;
    this.ctx = new AC();
    this.master = this.ctx.createGain();
    this.master.gain.value = this.muted ? 0 : 0.9;
    this.master.connect(this.ctx.destination);
    const len = this.ctx.sampleRate * 2;
    this.noiseBuf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const d = this.noiseBuf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    this.startRain();
  }

  setMuted(m: boolean) {
    this.muted = m;
    if (this.master && this.ctx) this.master.gain.setTargetAtTime(m ? 0 : 0.9, this.ctx.currentTime, 0.05);
  }
  suspend() {
    void this.ctx?.suspend();
  }
  resume() {
    void this.ctx?.resume();
  }

  private startRain() {
    const ctx = this.ctx!;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuf;
    src.loop = true;
    this.rainFilter = ctx.createBiquadFilter();
    this.rainFilter.type = 'lowpass';
    this.rainFilter.frequency.value = 2600;
    const hp = ctx.createBiquadFilter();
    hp.type = 'highpass';
    hp.frequency.value = 300;
    this.rainGain = ctx.createGain();
    this.rainGain.gain.value = 0.16;
    src.connect(hp).connect(this.rainFilter).connect(this.rainGain).connect(this.master!);
    src.start();
  }

  /** rain sounds muffled and quieter under shelter, a touch louder while gliding in the open */
  setRain(state: 'open' | 'shelter' | 'air' | 'menu') {
    if (!this.ctx || !this.rainGain || !this.rainFilter) return;
    const t = this.ctx.currentTime;
    const [g, f] = { open: [0.16, 2600], shelter: [0.09, 900], air: [0.2, 4000], menu: [0.1, 1600] }[state];
    this.rainGain.gain.setTargetAtTime(g, t, 0.3);
    this.rainFilter.frequency.setTargetAtTime(f, t, 0.3);
  }

  private tone(freq: number, dur: number, type: OscillatorType, vol: number, when = 0, slideTo?: number) {
    if (!this.ctx || !this.master) return;
    const t = this.ctx.currentTime + when;
    const o = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(freq, t);
    if (slideTo) o.frequency.exponentialRampToValueAtTime(slideTo, t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(this.master);
    o.start(t);
    o.stop(t + dur + 0.05);
  }

  private noise(dur: number, vol: number, type: BiquadFilterType, from: number, to: number, when = 0, q = 1) {
    if (!this.ctx || !this.master || !this.noiseBuf) return;
    const t = this.ctx.currentTime + when;
    const src = this.ctx.createBufferSource();
    src.buffer = this.noiseBuf;
    const f = this.ctx.createBiquadFilter();
    f.type = type;
    f.Q.value = q;
    f.frequency.setValueAtTime(from, t);
    f.frequency.exponentialRampToValueAtTime(to, t + dur);
    const g = this.ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(f).connect(g).connect(this.master);
    src.start(t, Math.random());
    src.stop(t + dur + 0.05);
  }

  thunder(delay: number) {
    this.noise(2.8, 0.5, 'lowpass', 300, 40, delay);
    this.noise(0.4, 0.25, 'lowpass', 900, 100, delay);
  }
  /** paper crinkle: a few short high-passed noise ticks */
  fold() {
    for (let i = 0; i < 5; i++) this.noise(0.05, 0.12, 'highpass', 2500 + Math.random() * 2500, 4000, i * 0.035, 0.7);
    this.tone(660, 0.25, 'triangle', 0.05, 0.12, 990);
  }
  paddle() {
    this.noise(0.25, 0.18, 'bandpass', 1400, 400, 0, 1.5);
  }
  splash(size: number) {
    this.noise(0.3 + size * 0.2, 0.2 + size * 0.1, 'lowpass', 2500, 300);
  }
  bump() {
    this.tone(240, 0.12, 'square', 0.04, 0, 120);
  }
  gush() {
    this.noise(0.5, 0.2, 'bandpass', 900, 600, 0, 0.8);
  }
  crayon() {
    [987.77, 1318.5, 1567.98].forEach((f, i) => this.tone(f, 0.6, 'sine', 0.09, i * 0.07));
  }
  key() {
    [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => this.tone(f, 0.9, 'triangle', 0.08, i * 0.1));
    this.fold();
  }
  shelter() {
    this.tone(392, 0.5, 'sine', 0.07);
    this.tone(587.33, 0.7, 'sine', 0.05, 0.08);
  }
  crash() {
    this.noise(0.25, 0.25, 'lowpass', 600, 100);
    this.tone(180, 0.3, 'sine', 0.15, 0, 70);
  }
  dissolve() {
    this.tone(523.25, 1.4, 'sine', 0.1, 0, 130);
    this.noise(1.2, 0.12, 'lowpass', 1500, 200);
  }
  whirl() {
    this.noise(0.9, 0.25, 'bandpass', 300, 1500, 0, 3);
  }

  /** "Mira's Tune": a simple, music-box-like phrase. */
  miraTune(full = false) {
    const A = [
      [659.25, 0.4],
      [783.99, 0.4],
      [880, 0.8],
      [783.99, 0.4],
      [659.25, 0.4],
      [587.33, 0.8],
      [523.25, 0.4],
      [587.33, 0.4],
      [659.25, 1.2],
    ];
    const B = [
      [880, 0.4],
      [987.77, 0.4],
      [1046.5, 0.8],
      [987.77, 0.4],
      [880, 0.4],
      [783.99, 0.8],
      [659.25, 0.4],
      [587.33, 0.4],
      [523.25, 1.6],
    ];
    let t = 0;
    for (const [f, d] of full ? [...A, ...B] : A) {
      this.tone(f, d * 1.6, 'sine', 0.07, t);
      this.tone(f * 2, d, 'triangle', 0.015, t);
      t += d * 0.75;
    }
  }
}
