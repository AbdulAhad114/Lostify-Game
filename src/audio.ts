/**
 * Procedural WebAudio: ambient drone + synthesized SFX. No audio files needed.
 * The context is created lazily on the first user gesture (required on iOS).
 */
export class Sound {
  private ctx: AudioContext | null = null;
  private master: GainNode | null = null;
  private ambient: GainNode | null = null;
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
    this.master.gain.value = this.muted ? 0 : 0.8;
    this.master.connect(this.ctx.destination);
    this.startAmbient();
  }

  setMuted(m: boolean) {
    this.muted = m;
    if (this.master && this.ctx) this.master.gain.setTargetAtTime(m ? 0 : 0.8, this.ctx.currentTime, 0.05);
  }

  suspend() {
    void this.ctx?.suspend();
  }

  resume() {
    void this.ctx?.resume();
  }

  private startAmbient() {
    const ctx = this.ctx!;
    this.ambient = ctx.createGain();
    this.ambient.gain.value = 0.05;
    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = 700;
    this.ambient.connect(filter).connect(this.master!);
    // a soft minor-ish chord drone with slow beating
    for (const [f, det] of [
      [110, -4],
      [110, 4],
      [164.8, 0],
      [220, 3],
      [261.6, -3],
    ]) {
      const o = ctx.createOscillator();
      o.type = 'sine';
      o.frequency.value = f;
      o.detune.value = det;
      const g = ctx.createGain();
      g.gain.value = 0.25;
      const lfo = ctx.createOscillator();
      lfo.frequency.value = 0.05 + Math.random() * 0.1;
      const lg = ctx.createGain();
      lg.gain.value = 0.18;
      lfo.connect(lg).connect(g.gain);
      o.connect(g).connect(this.ambient);
      o.start();
      lfo.start();
    }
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
    g.gain.exponentialRampToValueAtTime(vol, t + 0.015);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(this.master);
    o.start(t);
    o.stop(t + dur + 0.05);
  }

  private noise(dur: number, vol: number, from: number, to: number) {
    if (!this.ctx || !this.master) return;
    const ctx = this.ctx;
    const len = Math.floor(ctx.sampleRate * dur);
    const buf = ctx.createBuffer(1, len, ctx.sampleRate);
    const d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    const src = ctx.createBufferSource();
    src.buffer = buf;
    const f = ctx.createBiquadFilter();
    f.type = 'bandpass';
    f.Q.value = 2;
    const t = ctx.currentTime;
    f.frequency.setValueAtTime(from, t);
    f.frequency.exponentialRampToValueAtTime(to, t + dur);
    const g = ctx.createGain();
    g.gain.setValueAtTime(vol, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(f).connect(g).connect(this.master);
    src.start();
  }

  shard() {
    [880, 1108.7, 1318.5, 1760].forEach((f, i) => this.tone(f, 0.9, 'sine', 0.12, i * 0.07));
  }
  petal() {
    this.tone(1567.98, 0.4, 'triangle', 0.1);
    this.tone(2093, 0.5, 'sine', 0.08, 0.08);
  }
  pulse() {
    this.noise(0.5, 0.25, 300, 3000);
    this.tone(220, 0.45, 'sine', 0.15, 0, 660);
  }
  hit() {
    this.tone(160, 0.35, 'sine', 0.3, 0, 60);
    this.noise(0.2, 0.15, 800, 200);
  }
  candle() {
    this.tone(523.25, 0.6, 'sine', 0.1);
    this.tone(784, 0.8, 'sine', 0.07, 0.1);
  }
  flower() {
    this.tone(659.25, 0.5, 'triangle', 0.07);
  }
  gate() {
    this.tone(196, 0.8, 'triangle', 0.15, 0, 392);
    this.tone(293.7, 0.8, 'sine', 0.1, 0.1);
  }
  fade() {
    this.tone(440, 1.4, 'sine', 0.15, 0, 110);
  }
  chord() {
    [523.25, 659.25, 783.99].forEach((f, i) => this.tone(f, 0.7, 'sine', 0.1, i * 0.12));
  }
  complete() {
    [523.25, 659.25, 783.99, 1046.5, 1318.5].forEach((f, i) => this.tone(f, 1.6, 'sine', 0.1, i * 0.16));
  }
}
