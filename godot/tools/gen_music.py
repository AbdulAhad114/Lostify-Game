"""Synthesises the zone music for Chapter 1: seamless loops that the audio
director crossfades as the boat moves from street to lane, tunnel, town and
harbour, and a storm cue for when the weather turns. Instruments are built
from partials and noise like the rest of the sound set (no samples).

    python3 godot/tools/gen_music.py      (needs numpy + ffmpeg)

Writes godot/assets/audio/music_*.ogg"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gen_audio as ga

SR = ga.SR
rng = np.random.default_rng(77)


def midi_f(m):
    return 440 * 2 ** ((m - 69) / 12)


def addw(x, at_s, sig, gain=1.0):
    """Add sig into a loop buffer, wrapping the tail round to the start."""
    n = len(x)
    i0 = int(at_s * SR) % n
    s = sig * gain
    while len(s):
        k = min(len(s), n - i0)
        x[i0:i0 + k] += s[:k]
        s = s[k:]
        i0 = 0


def env_adsr(n, a, d, s, r, dur):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), 1.0)
    e = np.where((t >= a) & (t < a + d), 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    e = np.where((t >= a + d) & (t < dur), s, e)
    e = np.where(t >= dur, s * np.clip(1 - (t - dur) / max(r, 1e-4), 0, 1), e)
    return e


# ------------------------------------------------------------- instruments
def pad(m, dur, vel=0.3, bright=1800):
    """Warm string pad: detuned saws, low-passed, slow swell."""
    f = midi_f(m)
    n = int((dur + 2.5) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for det in (-0.12, 0.0, 0.11):
        ff = f * 2 ** (det / 12)
        for k in range(1, 12):
            if k * ff > 9000:
                break
            x += np.sin(2 * np.pi * k * ff * t + rng.uniform(0, 6.3)) / k
    x = ga.band(x, 60, bright)
    return x * env_adsr(n, 1.2, 0.5, 0.85, 2.3, dur) * vel * 0.12


def bowed(m, dur, vel=0.4):
    """Cello/viola line: harmonics with vibrato and bow noise."""
    f = midi_f(m)
    n = int((dur + 0.8) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    x = np.zeros(n)
    for k in range(1, 14):
        if k * f > 8000:
            break
        x += np.sin(k * ph) * (1 / k ** 1.1) * (1.0 if k % 2 else 0.7)
    x += ga.band(rng.standard_normal(n), 800, 4000) * 0.04
    return x * env_adsr(n, 0.12, 0.2, 0.8, 0.6, dur) * vel * 0.25


def pluck(m, dur, vel=0.5, bright=1.0):
    """Plucked string / harp: bright attack, partials dying high-first."""
    f = midi_f(m)
    n = int((dur + 1.5) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, 16):
        if k * f > 10000:
            break
        x += np.sin(2 * np.pi * k * f * t * (1 + 0.0002 * k * k)) * (bright ** k / k) * np.exp(-t * (1.6 + 0.9 * k))
    return x * np.minimum(t / 0.002, 1) * vel * 0.5


def musicbox(m, vel=0.4):
    """Music-box tine: inharmonic sine partials, long ring."""
    f = midi_f(m)
    n = int(2.5 * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / 1.2)
    x += 0.35 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.25)
    x += 0.15 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.5)
    return x * np.minimum(t / 0.001, 1) * vel * 0.4


def reed(m, dur, vel=0.4):
    """Accordion: two slightly detuned reeds, a touch of bellows tremolo."""
    f = midi_f(m)
    n = int((dur + 0.4) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for det in (0.0, 0.18):
        ff = f * 2 ** (det / 12)
        for k in range(1, 10):
            x += np.sin(2 * np.pi * k * ff * t) * (1 / k) * (1 if k % 2 else 0.55)
    x = ga.band(x, 150, 3500)
    trem = 1 + 0.06 * np.sin(2 * np.pi * 5.5 * t)
    return x * trem * env_adsr(n, 0.04, 0.1, 0.85, 0.15, dur) * vel * 0.15


def whistle(m, dur, vel=0.4):
    """Tin whistle: near-sine with breath and a little vibrato."""
    f = midi_f(m)
    n = int((dur + 0.3) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.8 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    x = np.sin(ph) + 0.12 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)
    x += ga.band(rng.standard_normal(n), 2000, 7000) * 0.05
    return x * env_adsr(n, 0.03, 0.08, 0.8, 0.12, dur) * vel * 0.3


def drone(m, seconds, vel=0.3):
    f = midi_f(m)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, a in ((1, 1.0), (2, 0.5), (3, 0.25), (4, 0.15)):
        x += np.sin(2 * np.pi * k * f * t * (1 + 0.0015 * np.sin(2 * np.pi * 0.07 * t * k))) * a
    return ga.band(x, 30, 900) * vel * 0.3


def piano(m, dur, vel=0.5):
    return ga.piano_note(m, dur, vel)


def finish(x, rev=(2.2, 0.3, 5000), peak=0.75):
    N = len(x)
    y = ga.reverb(x, *rev)
    x = y[:N].copy()
    x[:len(y) - N] += y[N:]
    # the reverb tail of the loop end belongs at the start
    return ga.norm(x, peak)


def loop_len(bars, beats_per_bar, bpm):
    return bars * beats_per_bar * 60 / bpm


# ------------------------------------------------------------- the tracks
def chord(root, minor=False):
    return [root, root + (3 if minor else 4), root + 7]


def street():
    """Wistful piano over a pad: Mira's street in the rain. D major, 76 bpm."""
    bpm, bb = 76, 4
    beat = 60 / bpm
    prog = [(50, False), (57, False), (59, True), (55, False), (50, False), (55, False), (57, False), (57, False)]
    T = loop_len(len(prog) * 2, bb, bpm)
    x = np.zeros(int(T * SR))
    for rep in range(2):
        for i, (r, mi) in enumerate(prog):
            t0 = (rep * len(prog) + i) * bb * beat
            for m in chord(r, mi):
                addw(x, t0, pad(m, bb * beat * 0.95, 0.35))
            # broken chord in the left hand
            for j, m in enumerate([r - 12, r - 5, r, r + (3 if mi else 4)]):
                addw(x, t0 + j * beat, piano(m, beat * 1.5, 0.25))
    mel = [74, 0, 76, 78, 0, 81, 79, 78, 76, 0, 74, 76, 78, 0, 0, 0,
           74, 0, 76, 78, 0, 81, 83, 81, 79, 78, 76, 74, 76, 0, 0, 0]
    for i, m in enumerate(mel):
        if m:
            addw(x, (i + 32) * beat * 0.5 * 2, piano(m, beat * 1.6, 0.45))
    return finish(x)


def lane():
    """Playful: music box and plucks, the lane and Papa's shed. G major, 100 bpm."""
    bpm, bb = 100, 4
    beat = 60 / bpm
    prog = [55, 60, 62, 55, 52, 60, 62, 62]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, r in enumerate(prog):
        t0 = i * bb * beat
        minor = r == 52
        c = chord(r, minor)
        for j in range(bb):
            addw(x, t0 + j * beat, pluck(c[0] - 12 if j % 2 == 0 else c[2] - 12, beat, 0.45))
            addw(x, t0 + (j + 0.5) * beat, pluck(c[1], beat * 0.5, 0.2, 0.8))
    tune = [79, 81, 83, 86, 83, 81, 79, 76, 79, 81, 83, 79, 78, 76, 74, 0,
            79, 81, 83, 86, 88, 86, 83, 81, 79, 76, 74, 76, 79, 0, 0, 0]
    for i, m in enumerate(tune):
        if m:
            addw(x, i * beat, musicbox(m, 0.5))
    return finish(x, (1.6, 0.25, 6000))


def tunnel():
    """Dark and dripping: a low drone, a slow bowed line, glassy notes. D minor."""
    bpm, bb = 56, 4
    beat = 60 / bpm
    T = loop_len(8, bb, bpm)
    n = int(T * SR)
    x = np.zeros(n)
    addw(x, 0, drone(38, T, 0.45))
    addw(x, 0, drone(45, T, 0.2))
    line = [(50, 6), (53, 2), (52, 4), (48, 4), (50, 6), (57, 2), (55, 4), (53, 4)]
    t = 0.0
    for m, b in line:
        addw(x, t * beat, bowed(m - 12, b * beat * 0.95, 0.35))
        t += b
    for i in range(14):
        m = int(rng.choice([74, 77, 81, 84, 86, 89]))
        addw(x, rng.uniform(0, T), musicbox(m, 0.18))
    for i, m in enumerate([62, 65, 69, 67]):
        addw(x, (i * 8 + 4) * beat, piano(m, beat * 3, 0.2))
    return finish(x, (3.5, 0.45, 3500), 0.7)


def town():
    """A canal-side waltz: accordion over plucked bass, F major, 3/4."""
    bpm, bb = 132, 3
    beat = 60 / bpm
    prog = [53, 53, 60, 60, 58, 53, 60, 53, 53, 53, 58, 58, 53, 60, 53, 53]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, r in enumerate(prog):
        t0 = i * bb * beat
        c = chord(r)
        addw(x, t0, pluck(r - 12, beat, 0.6, 0.7))
        for j in (1, 2):
            for m in c:
                addw(x, t0 + j * beat, reed(m, beat * 0.6, 0.18))
    tune = [(72, 2), (74, 1), (76, 2), (77, 1), (79, 3), (77, 2), (76, 1), (74, 3), (72, 3),
            (79, 2), (77, 1), (76, 2), (74, 1), (72, 3), (74, 2), (76, 1), (77, 3), (72, 3),
            (72, 2), (74, 1), (76, 2), (77, 1), (79, 3), (81, 2), (79, 1), (77, 3), (76, 3),
            (74, 2), (76, 1), (77, 2), (74, 1), (72, 6), (0, 3)]
    t = 0.0
    for m, b in tune:
        if m:
            addw(x, t * beat, reed(m, b * beat * 0.92, 0.42))
        t += b
    return finish(x, (1.8, 0.25, 5000))


def harbour():
    """Open water and gulls: a tin whistle air over a slow pad. D mixolydian."""
    bpm, bb = 84, 4
    beat = 60 / bpm
    prog = [(50, False), (48, False), (55, False), (50, False), (50, False), (48, False), (45, True), (50, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r, mi):
            addw(x, t0, pad(m, bb * beat * 0.95, 0.4, 2400))
        addw(x, t0, pluck(r - 12, bb * beat, 0.5, 0.6))
        addw(x, t0 + 2 * beat, pluck(r - 5, bb * beat * 0.5, 0.3, 0.6))
    air = [(74, 1.5), (76, 0.5), (78, 1), (81, 1), (79, 2), (78, 1), (76, 1), (74, 3), (72, 1),
           (74, 1.5), (76, 0.5), (78, 1), (81, 1), (83, 2), (81, 1), (79, 1), (78, 3), (0, 1)]
    t = 0.0
    for m, b in air:
        if m:
            addw(x, t * beat, whistle(m, b * beat * 0.95, 0.5))
        t += b
    return finish(x, (2.6, 0.32, 5000))


def storm():
    """The storm: a driving low ostinato and swelling strings. D minor, 120 bpm."""
    bpm, bb = 120, 4
    beat = 60 / bpm
    prog = [38, 38, 46, 45, 38, 38, 43, 45]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, r in enumerate(prog):
        t0 = i * bb * beat
        for j in range(bb * 2):
            addw(x, t0 + j * beat * 0.5, bowed(r if j % 2 == 0 else r + 12, beat * 0.4, 0.5 if j % 4 == 0 else 0.35))
        minor = r in (38, 43)
        for m in chord(r + 24, minor):
            addw(x, t0, pad(m, bb * beat, 0.3, 2600))
    for i, m in enumerate([62, 65, 69, 70, 69, 65, 67, 69]):
        addw(x, i * bb * beat + beat, bowed(m, beat * 2.8, 0.3))
    return finish(x, (2.0, 0.3, 4500), 0.8)


def dawn():
    """Chapter 2, the sea at first light: a slow piano and bowed air over a
    wide pad, hopeful but not yet home. G major, 72 bpm."""
    bpm, bb = 72, 4
    beat = 60 / bpm
    prog = [(43, False), (50, False), (52, True), (48, False), (43, False), (47, True), (48, False), (50, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 12, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.35, 2000))
        addw(x, t0, bowed(r, bb * beat * 0.95, 0.3))
        for j, off in enumerate((0, 1.5, 2.5)):
            addw(x, t0 + off * beat, piano(chord(r + 24, mi)[j % 3], beat * 1.5, 0.32))
    air = [(74, 3), (71, 1), (72, 2), (74, 2), (76, 3), (74, 1), (71, 4),
           (74, 3), (79, 1), (78, 2), (76, 2), (74, 3), (72, 1), (74, 4)]
    t = 0.0
    for m, b in air:
        addw(x, t * beat, bowed(m, b * beat * 0.92, 0.28))
        t += b
    return finish(x, (3.0, 0.35, 4500))


def fog():
    """Chapter 3, lost in the fog: a low drone, bowed strings that hang and
    do not resolve, a music-box fragment of Mira's tune far off. D minor,
    56 bpm."""
    bpm, bb = 56, 4
    beat = 60 / bpm
    prog = [(38, True), (34, False), (36, False), (33, True), (38, True), (41, False), (36, False), (33, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(26, T, 0.25))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 12, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.28, 1200))
        addw(x, t0 + beat, bowed(r + 24 + (3 if mi else 4), bb * beat * 0.7, 0.18))
    tune = [(74, 1), (77, 1), (76, 2), (72, 4)]
    t = 4 * bb
    for m, b in tune:
        addw(x, t * beat, musicbox(m, 0.22))
        t += b
    return finish(x, (4.0, 0.45, 3000))


def home():
    """Chapter 3, the harbour and home: Mira's tune at last in full, warm,
    D major, 66 bpm."""
    bpm, bb = 66, 4
    beat = 60 / bpm
    prog = [(38, False), (43, False), (45, False), (38, False), (35, True), (43, False), (45, False), (38, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 12, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.32, 2400))
        addw(x, t0, bowed(r, bb * beat * 0.95, 0.3))
        for j in range(4):
            addw(x, t0 + j * beat, piano(chord(r + 24, mi)[j % 3], beat * 1.2, 0.26))
    air = [(74, 2), (76, 1), (78, 1), (81, 3), (78, 1), (76, 2), (74, 2), (71, 3), (74, 1), (76, 4),
           (78, 2), (79, 1), (81, 1), (83, 3), (81, 1), (78, 2), (76, 2), (74, 4)]
    t = 0.0
    for m, b in air:
        addw(x, t * beat, bowed(m, b * beat * 0.92, 0.3))
        t += b
    return finish(x, (3.0, 0.35, 5000))


def frame_drum(low=True, vel=0.5):
    """A hand drum: a pitched thump in the middle, a dry slap at the rim."""
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    if low:
        f = 70 + 40 * np.exp(-t / 0.03)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.18)
    else:
        x = rng.standard_normal(n) * np.exp(-t / 0.025)
        x = np.convolve(x, np.ones(6) / 6, 'same')
        x += np.sin(2 * np.pi * 320 * t) * np.exp(-t / 0.04) * 0.5
    return x * vel


def mountain():
    """Chapter 2, the mountains: open fifths, a plucked harp running up and
    down, a whistle tune that climbs. D mixolydian, 84 bpm."""
    bpm, bb = 84, 4
    beat = 60 / bpm
    prog = [(38, False), (36, False), (38, False), (43, False), (38, False), (36, False), (31, False), (38, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(26, T, 0.2))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        addw(x, t0, pad(r + 12, bb * beat * 0.98, 0.25, 1600))
        addw(x, t0, pad(r + 19, bb * beat * 0.98, 0.2, 1600))
        arp = [r + 24, r + 31, r + 36, r + 31, r + 28, r + 31, r + 36, r + 40]
        for j, m in enumerate(arp):
            addw(x, t0 + j * beat * 0.5, pluck(m, beat * 1.4, 0.3))
    air = [(74, 2), (76, 1), (78, 1), (81, 4), (79, 2), (78, 1), (76, 1), (74, 4),
           (72, 2), (74, 1), (76, 1), (79, 3), (78, 1), (76, 2), (74, 2), (74, 4)]
    t = 0.0
    for m, b in air:
        addw(x, t * beat, whistle(m, b * beat * 0.9, 0.3))
        t += b
    return finish(x, (2.6, 0.3, 5500))


def desert():
    """Chapter 2, the desert town: a plucked lute over a hand drum's pattern,
    a reed tune with the bright augmented second. E, 96 bpm."""
    bpm, bb = 96, 4
    beat = 60 / bpm
    scale = [52, 53, 56, 57, 59, 60, 62, 64]          # E F G# A B C D E
    bars = 8
    T = loop_len(bars, bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(40, T, 0.22))
    for i in range(bars):
        t0 = i * bb * beat
        addw(x, t0, pad(52, bb * beat * 0.98, 0.18, 1400))
        addw(x, t0, pad(59, bb * beat * 0.98, 0.14, 1400))
        for j, (off, low) in enumerate([(0, True), (1, False), (1.5, False), (2, True), (3, False), (3.5, False)]):
            addw(x, t0 + off * beat, frame_drum(low, 0.45 if low else 0.25))
        figure = [0, 2, 1, 2, 3, 2, 1, 0] if i % 2 == 0 else [3, 4, 3, 2, 1, 2, 1, 0]
        for j, k in enumerate(figure):
            addw(x, t0 + j * beat * 0.5, pluck(scale[k] - 12, beat * 0.8, 0.32, 1.3))
    tune = [(4, 2), (5, 1), (4, 1), (3, 2), (2, 2), (1, 1), (2, 1), (3, 2), (2, 4),
            (4, 1), (6, 1), (7, 2), (6, 1), (5, 1), (4, 2), (3, 1), (2, 1), (1, 2), (0, 4)]
    t = 0.0
    for k, b in tune:
        addw(x, t * beat, reed(scale[k] + 12, b * beat * 0.92, 0.28))
        t += b
    return finish(x, (2.0, 0.28, 6000))


def ice():
    """Chapter 3, the ice: glassy music-box bells over a cold high pad, a
    slow bowed line; A minor, 60 bpm."""
    bpm, bb = 60, 4
    beat = 60 / bpm
    prog = [(45, True), (41, False), (43, False), (40, True), (45, True), (48, False), (43, False), (40, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 24, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.22, 3200))
        addw(x, t0, bowed(r + 12, bb * beat * 0.95, 0.22))
        bells = chord(r + 36, mi)
        for j, off in enumerate((0.5, 1.5, 2.25, 3.0)):
            addw(x, t0 + off * beat, musicbox(bells[j % 3] + (12 if j == 3 else 0), 0.18))
    return finish(x, (4.5, 0.45, 6500))


def forest():
    """Chapter 3, the forest canal: a walking pluck, a reed melody, warm
    and green; F major, 80 bpm."""
    bpm, bb = 80, 4
    beat = 60 / bpm
    prog = [(41, False), (46, False), (43, True), (48, False), (41, False), (38, True), (46, False), (48, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 12, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.22, 2200))
        c = chord(r + 24, mi)
        for j in range(8):
            addw(x, t0 + j * beat * 0.5, pluck([c[0], c[1], c[2], c[1]][j % 4], beat * 0.9, 0.26))
        addw(x, t0, pluck(r, beat * 3.5, 0.35, 0.6))
    air = [(72, 2), (74, 1), (76, 1), (77, 3), (76, 1), (74, 2), (72, 2), (69, 4),
           (70, 2), (72, 1), (74, 1), (76, 3), (74, 1), (72, 2), (70, 2), (72, 4)]
    t = 0.0
    for m, b in air:
        addw(x, t * beat, reed(m, b * beat * 0.9, 0.26))
        t += b
    return finish(x, (2.4, 0.3, 5000))


def regatta():
    """Chapter 4, the race: a bright reel. Plucked bass on the beat, a busy
    harp, a reed and a whistle trading the tune. G major, 126 bpm."""
    bpm, bb = 126, 4
    beat = 60 / bpm
    prog = [(43, False), (48, False), (43, False), (50, False), (43, False), (48, False), (40, True), (50, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        third = 3 if mi else 4
        addw(x, t0, pad(r + 12, bb * beat * 0.95, 0.16, 2200))
        for j in range(bb):
            addw(x, t0 + j * beat, pluck(r - 12 + (7 if j % 2 else 0), beat * 0.9, 0.42, 0.7))
        arp = [r + 24, r + 24 + third, r + 31, r + 36, r + 31, r + 24 + third, r + 31, r + 36]
        for j, m in enumerate(arp):
            addw(x, t0 + j * beat * 0.5, pluck(m, beat * 0.7, 0.22, 1.3))
        addw(x, t0, frame_drum(True, 0.35))
        addw(x, t0 + 2 * beat, frame_drum(True, 0.3))
        addw(x, t0 + 1 * beat, frame_drum(False, 0.18))
        addw(x, t0 + 3 * beat, frame_drum(False, 0.18))
    tune = [(79, 1), (81, 0.5), (83, 0.5), (86, 1), (83, 1), (81, 1), (79, 0.5), (81, 0.5), (83, 2),
            (84, 1), (83, 0.5), (81, 0.5), (79, 1), (76, 1), (74, 2), (78, 1), (81, 1),
            (79, 1), (81, 0.5), (83, 0.5), (86, 1), (88, 1), (86, 1), (83, 0.5), (81, 0.5), (79, 2),
            (76, 1), (78, 1), (79, 1), (81, 1), (79, 4)]
    t = 0.0
    for k, (m, b) in enumerate(tune):
        voice = reed if (k // 9) % 2 == 0 else whistle
        addw(x, t * beat, voice(m, b * beat * 0.92, 0.32))
        t += b
    return finish(x, (1.8, 0.25, 6500))


def festival():
    """Chapter 4, evening in the town: a slow waltz for the lanterns coming
    on, a music box over warm strings. F major, 3/4, 92 bpm."""
    bpm, bb = 92, 3
    beat = 60 / bpm
    prog = [(41, False), (46, False), (41, False), (48, False), (38, True), (46, False), (48, False), (41, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        third = 3 if mi else 4
        addw(x, t0, bowed(r, bb * beat * 0.98, 0.3))
        addw(x, t0, pad(r + 12 + third, bb * beat * 0.98, 0.18, 1400))
        addw(x, t0 + beat, pluck(r + 19, beat * 0.8, 0.2))
        addw(x, t0 + 2 * beat, pluck(r + 24, beat * 0.8, 0.2))
    tune = [72, 77, 81, 79, 77, 76, 77, 74, 72, 70, 72, 76, 79, 77, 76, 74, 72, 77, 81, 84, 82, 81, 79, 77]
    for k, m in enumerate(tune):
        addw(x, k * beat, musicbox(m, 0.32))
    return finish(x, (3.0, 0.35, 4500))


def lamp():
    """Chapter 5, the night crossing: a slow sea-song in 6/8. A drone like
    the swell, a rocking harp, and a low whistle carrying the tune over the
    dark water. A minor, 6/8 felt in two, 50 dotted beats a minute."""
    bpm, bb = 150, 6          # quavers
    beat = 60 / bpm
    prog = [(45, True), (41, False), (43, False), (45, True), (45, True), (48, False), (43, False), (40, True)] * 2
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(33, T, 0.2))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        third = 3 if mi else 4
        addw(x, t0, pad(r + 12, bb * beat * 0.98, 0.2, 1200))
        addw(x, t0, pad(r + 12 + third, bb * beat * 0.98, 0.14, 1200))
        rock = [r, r + 7, r + 12, r + 12 + third, r + 12, r + 7]
        for j, m in enumerate(rock):
            addw(x, t0 + j * beat, pluck(m + 12, beat * 1.6, 0.2 if j % 3 == 0 else 0.13, 0.8))
    tune = [(69, 3), (72, 2), (71, 1), (69, 3), (64, 3), (65, 3), (67, 2), (69, 1), (67, 6),
            (69, 3), (72, 2), (74, 1), (76, 3), (74, 2), (72, 1), (71, 3), (67, 3), (69, 6)]
    t = 6.0 * 2
    for m, b in tune:
        addw(x, t * beat, whistle(m, b * beat * 0.95, 0.26))
        t += b
    return finish(x, (4.0, 0.45, 3800))


def saltmere():
    """Chapter 6, the drowned village: still and a little sad, a grey-gold
    morning. Slow bowed strings over a soft drone, a music-box tune like
    something remembered, and now and then a low bell. D Dorian, 3/4,
    66 beats a minute."""
    bpm, bb = 66, 3
    beat = 60 / bpm
    prog = [(50, True), (48, False), (53, False), (50, True), (55, False), (53, False), (48, False), (50, True)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(38, T, 0.16))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        third = 3 if mi else 4
        addw(x, t0, bowed(r, bb * beat * 0.98, 0.13))
        addw(x, t0, pad(r + 12 + third, bb * beat * 0.98, 0.11, 1400))
        addw(x, t0, pad(r + 19, bb * beat * 0.98, 0.09, 1400))
        if i % 4 == 0:
            addw(x, t0, pluck(r - 12, beat * 6.0, 0.16, 0.95))
    tune = [(74, 2), (72, 1), (69, 3), (65, 2), (67, 1), (69, 3), (72, 2), (74, 1), (76, 2), (74, 1), (72, 3), (69, 3),
            (74, 2), (77, 1), (76, 3), (74, 2), (72, 1), (69, 3), (67, 2), (65, 1), (62, 6)]
    t = 0.0
    for m, b in tune:
        addw(x, t * beat, musicbox(m, 0.2))
        t += b
    return finish(x, (4.5, 0.5, 3600))


def lastlight():
    """Chapter 7, the storm night: a driving low ostinato under swelling
    strings, the bell on the first beat of every other bar, and Mira's tune
    breaking through high above it. D minor, 112 bpm."""
    bpm, bb = 112, 4
    beat = 60 / bpm
    prog = [(38, True), (34, False), (36, False), (33, True), (38, True), (41, False), (43, True), (45, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    addw(x, 0, drone(26, T, 0.22))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for j in range(bb * 2):
            addw(x, t0 + j * beat * 0.5, bowed(r if j % 2 == 0 else r + 12, beat * 0.42, 0.46 if j % 4 == 0 else 0.3))
        for m in chord(r + 24, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.26, 2400))
        if i % 2 == 0:
            addw(x, t0, pluck(r - 12, beat * 6.0, 0.3, 0.9))
            addw(x, t0, musicbox(r + 36, 0.12))
    tune = [(74, 2), (76, 1), (77, 1), (81, 3), (77, 1), (76, 2), (74, 2), (69, 4),
            (74, 2), (77, 1), (79, 1), (81, 3), (79, 1), (77, 2), (76, 2), (74, 4)]
    t = 0.0
    for m, b in tune:
        addw(x, t * beat, bowed(m, b * beat * 0.92, 0.26))
        t += b
    return finish(x, (2.6, 0.35, 4600), 0.8)


def light():
    """The ending: the lamp relit. Mira's tune in full on piano and strings,
    slow and warm, everything resolved. D major, 60 bpm."""
    bpm, bb = 60, 4
    beat = 60 / bpm
    prog = [(38, False), (35, True), (43, False), (45, False), (38, False), (42, True), (43, False), (45, False),
            (47, True), (43, False), (38, False), (45, False), (43, False), (45, False), (38, False), (38, False)]
    T = loop_len(len(prog), bb, bpm)
    x = np.zeros(int(T * SR))
    for i, (r, mi) in enumerate(prog):
        t0 = i * bb * beat
        for m in chord(r + 12, mi):
            addw(x, t0, pad(m, bb * beat * 0.98, 0.3, 2200))
        addw(x, t0, bowed(r, bb * beat * 0.95, 0.28))
        for j, off in enumerate((0, 1, 2, 3)):
            addw(x, t0 + off * beat, piano(chord(r + 24, mi)[j % 3], beat * 1.4, 0.22))
    air = [(74, 2), (76, 1), (78, 1), (81, 3), (78, 1), (76, 2), (74, 2), (71, 3), (74, 1), (76, 4),
           (78, 2), (79, 1), (81, 1), (83, 3), (81, 1), (78, 2), (76, 2), (74, 4),
           (81, 2), (79, 1), (78, 1), (76, 3), (74, 1), (76, 2), (78, 2), (74, 8)]
    t = 0.0
    for m, b in air:
        addw(x, t * beat, piano(m, b * beat * 0.95, 0.3))
        addw(x, t * beat, bowed(m - 12, b * beat * 0.92, 0.16))
        t += b
    return finish(x, (3.5, 0.4, 5200))


def main():
    for name, fn in (('street', street), ('lane', lane), ('tunnel', tunnel), ('town', town), ('harbour', harbour), ('storm', storm), ('dawn', dawn), ('fog', fog), ('home', home),
                     ('mountain', mountain), ('desert', desert), ('ice', ice), ('forest', forest), ('regatta', regatta), ('festival', festival), ('lamp', lamp), ('saltmere', saltmere), ('lastlight', lastlight), ('light', light)):
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        x = fn()
        st = np.stack([x, np.roll(x, int(0.011 * SR))], 1)   # a little width
        ga.write('music_' + name, st, 3)


if __name__ == '__main__':
    main()
