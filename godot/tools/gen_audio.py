"""Synthesises Chapter 1's sound set from physical ingredients (no samples):
rain = thousands of tiny drop impacts + bubble resonances, metal roof =
damped plate modes, run-off = Minnaert bubble chirps, pipe = comb-filtered
noise, paper = clustered micro-crackles, piano = inharmonic partials.

    python3 -I godot/tools/gen_audio.py      (needs numpy + ffmpeg)

Writes godot/assets/audio/*.ogg"""
import os, subprocess, tempfile, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2024)


# ------------------------------------------------------------------ helpers
def band(x, lo, hi, order_soft=True):
    """FFT band-pass with soft edges."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    X = np.fft.rfft(x)
    m = np.ones_like(f)
    if lo:
        m *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi:
        m *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * m, n)


def pink(n):
    X = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    X /= np.sqrt(np.maximum(f, 20))
    y = np.fft.irfft(X, n)
    return y / np.abs(y).max()


def brown(n):
    X = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    X /= np.maximum(f, 10)
    y = np.fft.irfft(X, n)
    return y / np.abs(y).max()


def env_exp(n, tau_s):
    return np.exp(-np.arange(n) / (tau_s * SR))


def add(buf, at, sig, gain=1.0):
    i = int(at)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i] * gain


def bubble(f0, tau, rise=1.25, amp=1.0):
    """Minnaert bubble: a sine that rises in pitch as it decays."""
    n = int(tau * 6 * SR)
    t = np.arange(n) / SR
    f = f0 * (1 + (rise - 1) * (1 - np.exp(-t / (tau * 1.5))))
    ph = 2 * np.pi * np.cumsum(f) / SR
    a = np.exp(-t / tau) * np.minimum(t / 0.0008, 1)
    return np.sin(ph) * a * amp


def tick(lo, hi, ms):
    n = int(ms / 1000 * SR) + 64
    s = rng.standard_normal(n) * env_exp(n, ms / 3000)
    return band(s, lo, hi)


def reverb(x, seconds=1.8, wet=0.3, bright=6000):
    n = int(seconds * SR)
    ir = rng.standard_normal(n) * env_exp(n, seconds / 6.5)
    ir = band(ir, 120, bright)
    ir[0] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)[: len(x) + n]
    out = np.concatenate([x, np.zeros(n)]) * (1 - wet) + y * wet
    return out


def loopify(x, xfade_s=0.6):
    """Make a seamless loop: crossfade the tail into the head."""
    n = int(xfade_s * SR)
    body = x[:-n].copy()
    tail = x[-n:]
    ramp = np.linspace(0, 1, n)
    body[:n] = body[:n] * ramp + tail * (1 - ramp)
    return body


def norm(x, peak=0.9):
    m = np.abs(x).max()
    return x / m * peak if m > 0 else x


def write(name, x, quality=3):
    x = np.asarray(x)
    if x.ndim == 1:
        x = x[:, None]
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as tf:
        path = tf.name
    with wave.open(path, 'wb') as w:
        w.setnchannels(pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    dst = os.path.join(OUT, name + '.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', path, '-c:a', 'libvorbis', '-q:a', str(quality), dst], check=True)
    os.unlink(path)
    print(f'{name}: {os.path.getsize(dst) // 1024} KB')


def stereo(make, seconds):
    return np.stack([make(seconds, 0), make(seconds, 1)], 1)


# ------------------------------------------------------------------ ambience
def rain_open(sec, ch):
    n = int((sec + 0.6) * SR)
    x = band(pink(n), 300, 9000) * 0.22
    x += band(rng.standard_normal(n), 2500, 9000) * 0.03
    kernels = [tick(rng.uniform(1200, 3500), rng.uniform(4000, 9000), rng.uniform(2, 8)) for _ in range(40)]
    for _ in range(int(sec * 520)):
        add(x, rng.uniform(0, n), kernels[rng.integers(40)], rng.lognormal(-3.2, 0.7))
    for _ in range(int(sec * 10)):
        add(x, rng.uniform(0, n), bubble(rng.uniform(380, 900), rng.uniform(0.006, 0.014)), rng.uniform(0.02, 0.07))
    gust = 0.85 + 0.15 * np.interp(np.arange(n), np.linspace(0, n, 9), rng.uniform(0, 1, 9))
    return loopify(x * gust)


def rain_roof(sec, ch):
    n = int((sec + 0.6) * SR)
    x = band(pink(n), 80, 5000) * 0.1
    for _ in range(int(sec * 240)):
        f0 = rng.uniform(1700, 4300)
        tau = rng.uniform(0.02, 0.06)
        m = int(tau * 5 * SR)
        t = np.arange(m) / SR
        s = sum(np.sin(2 * np.pi * f0 * r * t + rng.uniform(0, 6)) * a for r, a in ((1, 1), (1.59, 0.6), (2.31, 0.35)))
        add(x, rng.uniform(0, n), s * np.exp(-t / tau), rng.lognormal(-3.6, 0.6))
    thump = band(rng.standard_normal(int(0.08 * SR)), 60, 260) * env_exp(int(0.08 * SR), 0.02)
    for _ in range(int(sec * 22)):
        add(x, rng.uniform(0, n), thump, rng.uniform(0.02, 0.08))
    return loopify(x)


def flow(sec, ch, rate=35, noise=0.06, lo=250, hi=2500):
    n = int((sec + 0.6) * SR)
    mod = np.interp(np.arange(n), np.linspace(0, n, 40), rng.uniform(0.4, 1.0, 40))
    x = band(rng.standard_normal(n), lo, hi) * noise * mod
    for _ in range(int(sec * rate)):
        add(x, rng.uniform(0, n), bubble(rng.uniform(300, 1700), rng.uniform(0.008, 0.03)), rng.lognormal(-2.6, 0.6))
    return loopify(x)


def waterfall(sec, ch):
    n = int((sec + 0.6) * SR)
    x = band(rng.standard_normal(n), 60, 1500) * 0.45
    x += band(rng.standard_normal(n), 300, 900) * 0.25 * np.interp(np.arange(n), np.linspace(0, n, 60), rng.uniform(0.5, 1, 60))
    for _ in range(int(sec * 160)):
        add(x, rng.uniform(0, n), bubble(rng.uniform(200, 1100), rng.uniform(0.006, 0.02)), rng.uniform(0.03, 0.12))
    return loopify(x)


def pipe(sec, ch):
    n = int((sec + 0.6) * SR)
    x = band(pink(n), 60, 900) * 0.25
    d = int(SR / 215)  # pipe resonance
    for _ in range(3):
        y = x.copy()
        y[d:] += 0.72 * x[:-d]
        x = y
    x = band(x, 50, 1200)
    for _ in range(int(sec * 1.4)):
        add(x, rng.uniform(0, n), bubble(rng.uniform(700, 1400), 0.03, 1.4), rng.uniform(0.15, 0.35))
    x = reverb(x, 1.4, 0.45, 3000)[: n]
    return loopify(x)


# ------------------------------------------------------------------ one-shots
def crinkle(dur, clicks, lo=2000, hi=9000, swish=0.25):
    n = int((dur + 0.1) * SR)
    x = np.zeros(n)
    centres = np.sort(rng.uniform(0, dur, max(3, clicks // 8)))
    for _ in range(clicks):
        c = rng.choice(centres) + rng.normal(0, 0.02)
        add(x, max(c, 0) * SR, tick(lo, hi, rng.uniform(0.8, 3.5)), rng.lognormal(-1.4, 0.7))
    sw = band(rng.standard_normal(n), 800, 4500) * np.sin(np.linspace(0, np.pi, n)) ** 2
    return x + sw * swish


def thunder(crack):
    sec = 6.5
    n = int(sec * SR)
    x = band(brown(n), 25, 220)
    e = np.zeros(n)
    for _ in range(4):
        c = rng.uniform(0.1, 2.5)
        w = rng.uniform(0.6, 2.2)
        t = np.arange(n) / SR
        e += np.exp(-np.maximum(t - c, 0) / w) * (t > c - 0.25) * np.clip((t - c + 0.25) / 0.25, 0, 1) * rng.uniform(0.4, 1)
    x *= e
    if crack:
        m = int(0.6 * SR)
        k = band(rng.standard_normal(m), 600, 9000) * env_exp(m, 0.12)
        k *= (rng.random(m) < 0.25)
        add(x, 0.05 * SR, k, 0.8)
    return reverb(x, 2.5, 0.35, 2500)


def splash(big):
    sec = 1.4 if big else 0.35
    n = int(sec * SR)
    x = band(rng.standard_normal(n), 250 if big else 500, 4500) * env_exp(n, 0.25 if big else 0.06)
    if big:
        add(x, 0, np.sin(2 * np.pi * 70 * np.arange(int(0.2 * SR)) / SR) * env_exp(int(0.2 * SR), 0.05), 0.8)
    for _ in range(40 if big else 8):
        add(x, rng.uniform(0.01, sec * 0.7) * SR, bubble(rng.uniform(300, 1500), rng.uniform(0.006, 0.02)), rng.uniform(0.1, 0.35))
    return x


def drip(f):
    x = bubble(f, 0.05, 1.45)
    add(x, 0, tick(3000, 9000, 1.0), 0.3)
    return reverb(x, 0.8, 0.25)


def boot():
    sec = 0.35
    n = int(sec * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 75 * t) * np.exp(-t / 0.025) * 0.9
    x += band(rng.standard_normal(n), 80, 300) * np.exp(-t / 0.03) * 0.6
    x += band(rng.standard_normal(n), 400, 3200) * np.exp(-np.maximum(t - 0.01, 0) / 0.07) * 0.35
    for _ in range(4):
        add(x, rng.uniform(0.01, 0.12) * SR, bubble(rng.uniform(500, 1300), 0.012), 0.15)
    return x


def tear():
    sec = 1.3
    n = int(sec * SR)
    t = np.arange(n) / SR
    rough = (rng.random(n) < 0.05) * rng.standard_normal(n)
    x = band(rough, 900, 6000) * np.clip(np.sin(np.pi * t / sec) * 1.4, 0, 1)
    x += band(rng.standard_normal(n), 60, 500) * np.exp(-t / 0.4) * 0.25
    return x


# ------------------------------------------------------------------ piano
def piano_note(midi, dur, vel=0.7):
    f = 440 * 2 ** ((midi - 69) / 12)
    n = int((dur + 2.6) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    B = 0.0004
    for k in range(1, 9):
        fk = k * f * np.sqrt(1 + B * k * k)
        if fk > 12000:
            break
        decay = 1.1 / (0.5 + 0.35 * k) * (440 / f) ** 0.25
        x += np.sin(2 * np.pi * fk * t + rng.uniform(0, 1)) * (1 / k ** 1.4) * np.exp(-t / decay)
    x *= np.minimum(t / 0.003, 1)
    rel = np.clip(1 - (t - dur) / 2.4, 0, 1) ** 2
    x *= np.where(t > dur, rel, 1)
    hammer = band(rng.standard_normal(int(0.012 * SR)), 1000, 6000) * env_exp(int(0.012 * SR), 0.003)
    add(x, 0, hammer, 0.05)
    return x * vel


def lullaby():
    beat = 60 / 72
    D, E, Fs, G, A, B, Cs = 62, 64, 66, 67, 69, 71, 73
    mel = [  # (midi, beats) — 3/4
        (D + 12, 2), (Fs + 12, 1), (A + 12, 3), (G + 12, 1), (Fs + 12, 1), (E + 12, 1), (Fs + 12, 3),
        (D + 12, 2), (E + 12, 1), (Fs + 12, 2), (A, 1), (B, 1), (Cs + 12 - 12, 1), (D + 12, 1), (E + 12, 3),
        (Fs + 12, 2), (A + 12, 1), (B + 12, 2), (A + 12, 1), (G + 12, 1), (Fs + 12, 1), (E + 12, 1), (D + 12, 2), (B, 1),
        (A, 2), (D + 12, 1), (Fs + 12, 2), (E + 12, 1), (D + 12, 3), (D + 12, 3)]
    chords = [D - 12, D - 12, G - 12, D - 12, G - 12, D - 12, G - 12, A - 12, D - 12, G - 12, E - 12, D - 12, A - 12, A - 12, D - 12, D - 12]
    bars = len(chords)
    total = bars * 3 * beat + 5
    x = np.zeros(int(total * SR))
    t = 0.0
    for m, b in mel:
        add(x, t * SR, piano_note(m, b * beat * 0.95, 0.55 + rng.uniform(-0.05, 0.05)))
        t += b * beat
    for i, root in enumerate(chords):
        third = 4 if root % 12 in (2, 7, 9) else 3
        for j, iv in enumerate((0, 7, 12 + third)):
            add(x, (i * 3 + j) * beat * SR, piano_note(root + iv, beat * 2.5, 0.28))
    x = reverb(x, 2.6, 0.32, 5000)
    return norm(x, 0.8)


def squeak():
    """House mouse: two or three short, falling ultrasonic-edge chirps."""
    out = np.zeros(int(0.45 * SR))
    at = 0.0
    for k in range(3):
        d = rng.uniform(0.04, 0.07)
        n = int(d * SR)
        t = np.arange(n) / SR
        f = rng.uniform(5200, 6800) * (1 - 0.25 * t / d) + 300 * np.sin(2 * np.pi * 38 * t)
        c = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 0.6
        add(out, at * SR, c, 0.8 - 0.2 * k)
        at += d + rng.uniform(0.03, 0.08)
    return reverb(out, 0.9, 0.35)


def flutter():
    """Bat wings: soft membrane flaps at ~11 Hz that fade as it flies off."""
    dur = 1.6
    out = np.zeros(int(dur * SR))
    t = 0.0
    while t < dur - 0.06:
        n = int(0.035 * SR)
        flap = band(rng.standard_normal(n), 250, 1800) * np.hanning(n)
        add(out, t * SR, flap, 1.0 - 0.55 * t / dur)
        t += 1 / rng.uniform(10.0, 12.5)
    return reverb(out, 1.2, 0.3)


def quack():
    """Mallard: a nasal, buzzy 'quaack' - a pulse train through a nasal formant, two or three calls."""
    out = np.zeros(int(1.1 * SR))
    at = 0.0
    for k in range(rng.integers(2, 4)):
        d = rng.uniform(0.16, 0.24)
        n = int(d * SR)
        t = np.arange(n) / SR
        f0 = rng.uniform(260, 320) * (1.0 + 0.25 * np.exp(-t / 0.03)) * (1 - 0.15 * t / d)
        ph = np.cumsum(f0) / SR
        pulses = (np.sin(2 * np.pi * ph) > 0.85).astype(float) + 0.25 * np.sign(np.sin(2 * np.pi * ph))
        voiced = band(pulses + 0.08 * rng.standard_normal(n), 500, 3200)
        env = np.minimum(1.0, t / 0.015) * np.exp(-np.maximum(t - d * 0.4, 0) / (d * 0.3))
        add(out, at * SR, voiced * env, 1.0 - 0.15 * k)
        at += d + rng.uniform(0.06, 0.12)
    return reverb(out, 1.4, 0.25)


def gull():
    """Herring gull: a long call - a descending squeal then a few yelping 'kyow' notes."""
    out = np.zeros(int(2.0 * SR))
    at = 0.0
    for k in range(4):
        d = 0.42 if k == 0 else rng.uniform(0.14, 0.2)
        n = int(d * SR)
        t = np.arange(n) / SR
        f0 = (rng.uniform(1700, 2000) if k == 0 else rng.uniform(1100, 1400)) * (1 - 0.35 * (t / d) ** 1.3)
        ph = np.cumsum(f0) / SR
        tone = np.sin(2 * np.pi * ph) + 0.5 * np.sin(4 * np.pi * ph) + 0.25 * np.sin(6 * np.pi * ph)
        rough = 1 + 0.4 * np.sin(2 * np.pi * 70 * t)
        env = np.minimum(1.0, t / 0.02) * np.sin(np.pi * t / d) ** 0.5
        add(out, at * SR, band(tone * rough, 600, 6000) * env, 0.9 - 0.12 * k)
        at += d + rng.uniform(0.05, 0.1)
    return reverb(out, 2.2, 0.3)


def critters():
    write('sfx_squeak', norm(squeak(), 0.55))
    write('sfx_flutter', norm(flutter(), 0.6))
    write('sfx_quack', norm(quack(), 0.6))
    write('sfx_gull', norm(gull(), 0.6))


def sea(sec, ch):
    """Swell on open water: slow surges of wash, hiss as the crests break,
    the slap of small waves on a hull. Loops."""
    n = int((sec + 0.6) * SR)
    t = np.arange(n) / SR
    surge = 0.55 + 0.45 * np.sin(2 * np.pi * t / (sec / 2) + ch * 0.7) ** 2
    x = band(brown(n), 60, 700) * 0.5 * surge
    x += band(pink(n), 1500, 8000) * 0.05 * surge ** 3
    for _ in range(int(sec * 3)):
        m = int(rng.uniform(0.08, 0.2) * SR)
        slap = band(rng.standard_normal(m), 200, 1400) * env_exp(m, rng.uniform(0.02, 0.05))
        add(x, rng.uniform(0, n), slap, rng.uniform(0.05, 0.16))
    return loopify(x)


def foghorn():
    """A lighthouse diaphone across the water: a deep two-tone blast,
    the 'be-oo' ending in its grunt, with the long echo off the fog."""
    dur = 3.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.where(t < 1.4, 178.0, 150.0) * (1 - 0.06 * np.clip((t - 2.9) / 0.5, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * k) / k ** 0.9 for k in range(1, 14))
    x *= 1 + 0.25 * np.sin(2 * np.pi * 31 * t)          # the reed's rattle
    env = np.minimum(1.0, t / 0.12) * np.clip((dur - 0.15 - t) / 0.4, 0, 1)
    env *= np.where((t > 1.32) & (t < 1.46), 0.55, 1.0)  # the step between the tones
    x = band(x * env, 80, 1600)
    return reverb(x, 4.5, 0.55, 2500)


def bell_buoy():
    """A bell buoy rocking in the swell: a cast bell's inharmonic partials,
    struck twice, ringing a long time."""
    dur = 4.5
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    base = 392.0
    for at, g in ((0.0, 1.0), (0.85, 0.6)):
        m = n - int(at * SR)
        tt = t[:m]
        s = np.zeros(m)
        for ratio, amp, tau in ((0.5, 0.5, 2.4), (1.0, 1.0, 1.8), (1.19, 0.6, 1.2), (1.5, 0.45, 1.0),
                                (2.0, 0.5, 0.8), (2.52, 0.25, 0.5), (3.01, 0.18, 0.35)):
            s += amp * np.sin(2 * np.pi * base * ratio * tt) * np.exp(-tt / tau)
        s[:int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
        add(x, int(at * SR), s, g)
    return reverb(x, 3.0, 0.4, 5000)


def engine_run():
    """A diesel at slow ahead, heard from a little way off: a loop."""
    sec = 6.0
    n = int((sec + 0.6) * SR)
    t = np.arange(n) / SR
    rpm_hz = 9.5
    puff = np.maximum(0, np.sin(2 * np.pi * rpm_hz * t)) ** 6
    x = band(rng.standard_normal(n), 40, 400) * (0.3 + puff)
    x += 0.25 * np.sin(2 * np.pi * rpm_hz * 2 * t) * (0.5 + 0.5 * puff)
    x += band(pink(n), 600, 3000) * 0.04
    return loopify(band(x, 30, 2500))


def engine_start():
    """A cold diesel: two coughs, a stumble, then it catches and settles."""
    dur = 3.2
    n = int(dur * SR)
    x = np.zeros(n)
    hits = [0.0, 0.32, 0.9, 1.05, 1.2]
    rate = 0.12
    t = 1.35
    while t < dur - 0.1:
        hits.append(t)
        t += rate
        rate = max(rate * 0.93, 0.075)
    for i, h in enumerate(hits):
        m = int(0.09 * SR)
        thump = band(rng.standard_normal(m), 40, 260) * env_exp(m, 0.03)
        add(x, int(h * SR), thump, 0.9 if i < 5 else 0.6)
    x = band(x, 30, 1800)
    return reverb(x, 1.2, 0.2)


# --------------------------------------------------- mountains, desert, ice
def brook(sec, ch):
    """A mountain stream over stones: dense bright bubbles, a churning bed."""
    n = int((sec + 0.6) * SR)
    mod = np.interp(np.arange(n), np.linspace(0, n, 70), rng.uniform(0.6, 1.0, 70))
    x = band(rng.standard_normal(n), 400, 5000) * 0.11 * mod
    x += band(pink(n), 80, 600) * 0.12
    for _ in range(int(sec * 260)):
        add(x, rng.uniform(0, n), bubble(rng.uniform(500, 2600), rng.uniform(0.004, 0.018), rise=rng.uniform(1.1, 1.6)), rng.lognormal(-2.8, 0.7))
    return loopify(x)


def wind(sec, ch, lo=120, hi=900, gusts=8, whistle=0.0):
    """Wind over rock and snow: brown noise swept by slow gusts, a high hiss
    on the strongest; with `whistle`, a faint resonant moan."""
    n = int((sec + 0.6) * SR)
    g = np.interp(np.arange(n), np.linspace(0, n, gusts + 2), rng.uniform(0.25, 1.0, gusts + 2)) ** 1.6
    x = band(brown(n), lo, hi) * 0.6 * g
    x += band(rng.standard_normal(n), 2500, 7000) * 0.03 * g ** 2
    if whistle > 0:
        t = np.arange(n) / SR
        f = 420 + 60 * np.sin(2 * np.pi * t / sec * 2)
        x += np.sin(2 * np.pi * np.cumsum(f) / SR) * whistle * g ** 3 * 0.05
    return loopify(x)


def city(sec, ch):
    """A town at noon from the water: traffic hum, tyres passing, a far horn."""
    n = int((sec + 0.6) * SR)
    x = band(pink(n), 50, 700) * 0.25
    for _ in range(int(sec * 0.9)):
        m = int(rng.uniform(2.0, 4.0) * SR)
        t = np.linspace(-1, 1, m)
        swell = np.exp(-t ** 2 * 5)
        car = band(rng.standard_normal(m), 150, 2200) * swell * 0.35
        add(x, rng.uniform(0, n - m), car, rng.uniform(0.4, 1.0))
    for _ in range(2):
        m = int(0.35 * SR)
        t = np.arange(m) / SR
        f0 = rng.uniform(380, 480)
        horn = (np.sin(2 * np.pi * f0 * t) + 0.5 * np.sin(2 * np.pi * f0 * 1.26 * t)) * np.minimum(1, t / 0.02) * np.minimum(1, (0.35 - t) / 0.05)
        add(x, rng.uniform(0, n - m), band(horn, 200, 3000), 0.05)
    return loopify(x)


def birds(sec, ch):
    """Woodland: a few small birds, chirps and short trills, far and near."""
    n = int((sec + 0.6) * SR)
    x = band(pink(n), 200, 3000) * 0.02
    for _ in range(int(sec * 3)):
        f0 = rng.uniform(2800, 5200)
        notes = rng.integers(1, 6)
        at = rng.uniform(0, n - SR)
        amp = rng.lognormal(-2.2, 0.6)
        for k in range(notes):
            m = int(rng.uniform(0.04, 0.09) * SR)
            t = np.arange(m) / SR
            f = f0 * (1 + rng.uniform(-0.15, 0.25) * t / t[-1])
            c = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / t[-1]) ** 2
            add(x, at + k * rng.uniform(0.07, 0.12) * SR, c, amp)
    return loopify(reverb(x, 1.2, 0.25))


def main():
    write('amb_rain_open', norm(stereo(rain_open, 12), 0.7))
    write('amb_rain_roof', norm(stereo(rain_roof, 10), 0.7))
    write('amb_gutter', norm(stereo(lambda s, c: flow(s, c, 35, 0.05), 10), 0.6))
    write('amb_channel', norm(stereo(lambda s, c: flow(s, c, 80, 0.09, 200, 3200), 10), 0.7))
    write('amb_waterfall', norm(stereo(waterfall, 10), 0.8))
    write('amb_pipe', norm(stereo(pipe, 12), 0.6))
    write('sfx_thunder_1', norm(thunder(True), 0.95))
    write('sfx_thunder_2', norm(thunder(False), 0.9))
    for i in range(3):
        write(f'sfx_fold_{i + 1}', norm(crinkle(rng.uniform(0.35, 0.6), int(rng.uniform(40, 80))), 0.8))
    b = crinkle(0.12, 14, swish=0.05)
    m = int(0.1 * SR)
    add(b, 0, band(rng.standard_normal(m), 40, 220) * env_exp(m, 0.025), 2.5)
    write('sfx_bump', norm(b, 0.8))
    write('sfx_tear', norm(tear(), 0.8))
    write('sfx_splash_small', norm(splash(False), 0.7))
    write('sfx_splash_big', norm(splash(True), 0.9))
    for i, f in enumerate((950, 1250, 1600)):
        write(f'sfx_drip_{i + 1}', norm(drip(f), 0.6))
    for i in range(3):
        write(f'sfx_boot_{i + 1}', norm(boot(), 0.8))
    pk = piano_note(81, 0.6, 0.4)
    add(pk, 0, piano_note(74, 0.4, 0.6))
    write('sfx_pickup', norm(reverb(pk, 1.5, 0.3), 0.6))
    write('music_mira', np.stack([lullaby()] * 2, 1), 4)


if __name__ == '__main__':
    import sys
    if 'fog' in sys.argv:
        write('sfx_foghorn', norm(foghorn(), 0.9))
        write('sfx_bell', norm(bell_buoy(), 0.7))
        write('amb_engine', norm(stereo(lambda s, c: engine_run(), 6), 0.6))
        sys.exit(0)
    if 'lands' in sys.argv:
        write('amb_brook', norm(stereo(brook, 10), 0.75))
        write('amb_wind', norm(stereo(lambda s, c: wind(s, c), 14), 0.6))
        write('amb_ice', norm(stereo(lambda s, c: wind(s, c, 90, 700, 6, 1.0), 16), 0.6))
        write('amb_city', norm(stereo(city, 16), 0.6))
        write('amb_birds', norm(stereo(birds, 14), 0.6))
        sys.exit(0)
    if 'sea' in sys.argv:
        write('amb_sea', norm(stereo(sea, 16), 0.7))
        write('sfx_engine', norm(engine_start(), 0.85))
        sys.exit(0)
    if 'critters' in sys.argv:
        critters()    # just the mouse and bat sounds
    else:
        main()
        critters()
