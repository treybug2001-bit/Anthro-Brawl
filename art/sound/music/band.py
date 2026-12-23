"""The band: every instrument of the music, made from nothing but arithmetic.

Strings are sums of decaying partials, as a real string rings. Guitars go through a distorted amp and a speaker,
the drums are struck modes and noise. Nothing here is a recording.
Notes come in as (start, end, pitch, marks, loudness, number), times in seconds. The number seeds the small
differences between one stroke and the next, so the same note always sounds the same.
"""
import zlib
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache

import numpy as np

RATE = 44100
F = np.float32
POOL = ThreadPoolExecutor(8)


def db(x):
    return 10.0 ** (x / 20.0)


def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def seconds(n):
    return np.arange(int(n), dtype=np.float64) / RATE


def dice(*what):
    return np.random.default_rng(zlib.crc32(repr(what).encode()))


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


# --- Filters and rooms ---

def min_phase(mag):
    """The impulse of a filter with these magnitudes that answers as early as possible."""
    n = 2 * (len(mag) - 1)
    cep = np.fft.irfft(np.log(np.maximum(mag, 1e-5)), n)
    fold = np.zeros(n)
    fold[0] = fold[n // 2] = 1.0
    fold[1:n // 2] = 2.0
    return np.fft.irfft(np.exp(np.fft.rfft(cep * fold)), n)


@lru_cache(None)
def curve(points, rough=0.0, seed=0, n=4096):
    """An equalizer from (hertz, decibels) points. rough adds the small peaks and dips of a real speaker."""
    f = np.log2(np.maximum(np.fft.rfftfreq(n, 1.0 / RATE), 10.0))
    d = np.interp(f, np.log2([p[0] for p in points]), [p[1] for p in points])
    if rough:
        rng = dice("rough", seed)
        at = np.linspace(np.log2(250.0), np.log2(12000.0), 46)
        d += rough * np.interp(f, at, rng.normal(0.0, 1.0, 46) * np.linspace(0.3, 1.2, 46), left=0.0)
    return min_phase(10.0 ** (d / 20.0)).astype(F)


def convolve(x, ir):
    """Long signals through a filter, block by block."""
    if x.ndim == 2:
        irs = ir if ir.ndim == 2 else np.stack([ir, ir])
        return np.stack(list(POOL.map(convolve, x, irs)))
    m = len(ir)
    size = 1 << max(16, int(np.ceil(np.log2(m * 4))))
    step = size - m + 1
    count = -(-len(x) // step)
    blocks = np.zeros((count, size), F)
    for i in range(count):
        part = x[i * step:(i + 1) * step]
        blocks[i, :len(part)] = part
    wet = np.fft.irfft(np.fft.rfft(blocks, axis=1) * np.fft.rfft(ir.astype(F), size), size, axis=1)
    out = np.zeros(count * step + m, F)
    for i in range(count):
        out[i * step:i * step + size] += wet[i, :len(out) - i * step]
    return out[:len(x)]


def eq(x, points, rough=0.0, seed=0):
    return convolve(x, curve(tuple(points), rough, seed))


def bent(x, shape, up=4):
    """A bend in the signal, worked out at four times the rate, so that no false tones fold back."""
    size, guard = 1 << 17, 2048
    full = size + 2 * guard
    padded = np.zeros(guard + (-(-len(x) // size)) * size + guard, F)
    padded[guard:guard + len(x)] = x
    edge = np.ones(full, F)
    ramp = (0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, guard // 2))).astype(F)
    edge[:guard // 2] = ramp
    edge[-(guard // 2):] = ramp[::-1]

    def one(start):
        spec = np.fft.rfft(padded[start:start + full] * edge)
        wide = np.zeros(full * up // 2 + 1, np.complex64)
        wide[:len(spec)] = spec * up
        back = np.fft.rfft(shape(np.fft.irfft(wide, full * up)))[:len(spec)] / up
        return np.fft.irfft(back, full)[guard:guard + size]

    return np.concatenate(list(POOL.map(one, range(0, len(padded) - 2 * guard, size)))).astype(F)[:len(x)]


def tube(gain, lean=0.0):
    return lambda x: np.tanh(gain * x + lean) - np.tanh(lean)


@lru_cache(None)
def room(length, dark=0.5, before=0.012, seed=1, early=1.0):
    """The echo of a room: noise that dies away, the high part sooner. length is the time to a thousandth."""
    rng = dice("room", seed)
    n = int((length * 1.1 + before) * RATE)
    t = seconds(n)
    out = np.zeros((2, n))
    for side in range(2):
        noise = rng.normal(0.0, 1.0, n)
        spec = np.fft.rfft(noise)
        f = np.fft.rfftfreq(n, 1.0 / RATE)
        for lo, hi, share in ((90, 500, 1.0), (500, 2200, 1.0 - 0.15 * dark), (2200, 5500, 1.0 - 0.5 * dark), (5500, 12000, 1.0 - 0.75 * dark)):
            band = np.fft.irfft(np.where((f >= lo) & (f < hi), spec, 0.0), n)
            out[side] += band * np.exp(-6.9 * t / (length * share)) * (1.0 - 0.4 * dark * (lo > 2000))
        out[side] *= smooth(t / 0.02 + 0.1)
        for _ in range(9):
            at = int(rng.uniform(0.004, 0.06) * RATE)
            out[side][at] += early * rng.choice([-1, 1]) * rng.uniform(2.0, 7.0) * np.exp(-at / RATE / 0.04)
    out /= np.sqrt((out ** 2).sum(1, keepdims=True))
    lead = int(before * RATE)
    return np.concatenate([np.zeros((2, lead)), out], 1)[:, :n].astype(F)


def in_room(x, ir):
    return convolve(x if x.ndim == 2 else np.stack([x, x]), ir)


def pan(x, at):
    """-1 is left, 1 is right."""
    a = (at + 1.0) * np.pi / 4.0
    return np.stack([x * F(np.cos(a) * 1.4142), x * F(np.sin(a) * 1.4142)])


def echo(x, delay, back=0.4, times=5, dark=((200, -6), (500, 0), (3000, 0), (6000, -12))):
    """Repeats that change sides and get darker."""
    out = np.zeros((2, len(x)), F)
    d = int(delay * RATE)
    y = x
    for i in range(1, times + 1):
        y = eq(y, dark) * F(back if i > 1 else 1.0)
        if d * i < len(x):
            out[i % 2, d * i:] += y[:len(x) - d * i]
            out[1 - i % 2, d * i:] += y[:len(x) - d * i] * F(0.35)
    return out


def wobble(x, depth, rate, phase=0.0, mix=0.5, delay=0.012):
    """Chorus: the sound next to a copy of itself that drifts."""
    n = np.arange(len(x), dtype=np.float64)
    back = (delay + depth * np.sin(2 * np.pi * rate * n / RATE + phase)) * RATE
    return (x * F(1.0 - mix) + np.interp(n - back, n, x).astype(F) * F(mix)).astype(F)


# --- Strings that are plucked ---

PLUCK = {
    # where it is struck, how bright, how fast it dies (all of it, the high part), length, sound of the pick, stiffness
    "open": dict(at=0.12, bright=4200, fade=0.55, high=1.0, secs=5.5, pick=0.30, stiff=8e-5, most=70),
    "mute": dict(at=0.09, bright=2600, fade=9.0, high=15.0, secs=0.6, pick=0.40, stiff=8e-5, most=40),
    "dead": dict(at=0.20, bright=2500, fade=55.0, high=60.0, secs=0.1, pick=0.9, stiff=8e-5, most=25),
    "clean": dict(at=0.17, bright=5200, fade=0.9, high=1.6, secs=4.5, pick=0.10, stiff=6e-5, most=60),
    "bass": dict(at=0.14, bright=2300, fade=0.8, high=2.2, secs=4.0, pick=0.22, stiff=1.6e-4, most=60),
    "slap": dict(at=0.27, bright=4300, fade=1.8, high=2.2, secs=2.5, pick=0.55, stiff=1.6e-4, most=70),
    "pop": dict(at=0.07, bright=6000, fade=3.0, high=3.0, secs=1.6, pick=1.0, stiff=1.6e-4, most=70),
    "harpsichord": dict(at=0.10, bright=9000, fade=1.3, high=0.55, secs=3.0, pick=0.35, stiff=3e-5, most=60),
}


@lru_cache(None)
def pluck(midi, kind, take):
    p = PLUCK[kind]
    rng = dice("pluck", midi, kind, take)
    f = hz(midi) * 2.0 ** (rng.normal(0.0, 2.2) / 1200.0)
    t = seconds(p["secs"] * RATE)
    # A hard stroke stretches the string: it starts a touch sharp.
    phase = 2.0 * np.pi * f * (t + 0.005 * 0.03 * (1.0 - np.exp(-t / 0.03)))
    at = p["at"] * rng.uniform(0.85, 1.15)
    out = np.zeros(len(t))
    for k in range(1, min(p["most"], int(15000 / f)) + 1):
        fk = k * f
        loud = abs(np.sin(np.pi * k * at)) / k / (1.0 + (fk / p["bright"]) ** 2) * rng.uniform(0.8, 1.2)
        rate = p["fade"] * (f / 110.0) ** 0.4 + p["high"] * (fk / 1000.0) ** 1.2
        out += loud * np.exp(-rate * t) * np.sin(k * np.sqrt(1.0 + p["stiff"] * k * k) * phase + rng.uniform(-0.3, 0.3))
    n = int(0.012 * RATE)
    noise = np.convolve(rng.normal(0.0, 1.0, n), [0.5, 0.2, -0.3, -0.3], "same") * np.exp(-np.arange(n) / (0.0022 * RATE))
    out /= np.abs(out[:4000]).max() + 1e-9
    out[:n] += p["pick"] * noise
    out[:20] *= np.linspace(0.0, 1.0, 20)
    return out.astype(F)


def struck(total, strokes, release=0.012):
    """strokes: (start, end, pitch, kind, take, loudness)."""
    out = np.zeros(total, F)
    for t0, t1, midi, kind, take, loud in strokes:
        s = pluck(midi, kind, take)
        a = int(max(t0, 0.0) * RATE)
        n = min(len(s), int((t1 - t0 + release) * RATE), total - a)
        if n <= 0:
            continue
        part = s[:n] * F(loud)
        r = min(int(release * RATE), n)
        part[n - r:] *= np.linspace(1.0, 0.0, r, dtype=F) ** 2
        out[a:a + n] += part
    return out


# --- Guitars ---

HEAVY_IN = ((40, -30), (75, -13), (110, -4), (200, 0), (600, 4), (1100, 7), (2200, 5), (4500, 0), (8000, -14), (12000, -30))
HEAVY_MID = ((30, -24), (80, -3), (150, 0), (700, 0), (3000, 1), (7000, -4), (12000, -18))
HEAVY_BOX = ((40, -30), (65, -5), (90, 4), (130, 3.5), (240, -1), (420, -4), (800, -2.5), (1500, 1), (2300, 4.5), (3300, 4.5), (4300, 2),
             (5300, -3), (6800, -12), (9000, -27), (14000, -52))
LEAD_IN = ((60, -34), (160, -10), (300, -2), (700, 3), (1300, 7), (2400, 7), (4500, 2), (8000, -14), (12000, -30))
LEAD_BOX = ((60, -34), (150, -9), (280, -1.5), (500, 0), (800, 0.5), (1500, 2), (2400, 6.5), (3400, 6.5), (4400, 3), (5600, -4), (8000, -20), (14000, -50))


def rhythm(notes, total, side, gain=11.0, box=HEAVY_BOX):
    """One take of the rhythm guitar. A pitch can be several strings at once. Marks: . palm muted, x dead."""
    strokes = []
    for t0, t1, pitch, marks, loud, no in notes:
        rng = dice("rhythm", side, no)
        t0 += rng.normal(0.0, 0.0035)
        strings = pitch if isinstance(pitch, tuple) else (pitch,)
        kind = "dead" if "x" in marks else "mute" if "." in marks else "open"
        if "'" in marks:
            t1 = t0 + (t1 - t0) * 0.55
        for i, midi in enumerate(strings):
            strokes.append((t0 + i * rng.uniform(0.002, 0.005), t1, midi, kind, int(rng.integers(4)) + 10 * side, loud * rng.uniform(0.85, 1.1) * (1.25 if kind == "mute" else 1.0) / len(strings) ** 0.4))
    x = eq(struck(total, strokes, 0.010), HEAVY_IN)
    x = bent(x, tube(gain, 0.18))
    x = bent(eq(x, HEAVY_MID), tube(1.9, -0.12))
    return eq(x, box, 1.6, side) * F(0.5)


def sing(notes, total, side, wide=0.34, partials=34, bright=1.0):
    """The strings of a lead guitar, whose pitch bends. Marks: ~ wide vibrato, ^ bent up to the note, / slid into,
    _ hammered on without the pick, ! a squealing harmonic, ' short."""
    out = np.zeros(total, F)
    last = None
    for i, (t0, t1, midi, marks, loud, no) in enumerate(notes):
        rng = dice("lead", side, no)
        t0 += rng.normal(0.0, 0.004)
        long = t1 - t0
        if "'" in marks:
            long *= 0.6
        n = int((long + 0.018) * RATE)
        a = int(max(t0, 0.0) * RATE)
        n = min(n, total - a)
        if n <= 64:
            continue
        t = seconds(n)
        bend = np.zeros(n)
        if "^" in marks:
            up = min(0.17, 0.45 * long)
            bend -= 2.0 * (1.0 - smooth(t / up))
        elif last is not None and ("/" in marks or "_" in marks):
            up = 0.075 if "/" in marks else 0.010
            bend += (last - midi) * (1.0 - smooth(t / min(up, 0.5 * long)))
        else:
            bend -= 0.25 * np.exp(-t / 0.008)
        depth = wide if "~" in marks else 0.12 if long > 0.3 else 0.0
        if depth:
            start = 0.10 if long < 0.5 else 0.17
            bend += depth * smooth((t - start) / 0.22) * np.sin(2.0 * np.pi * (5.7 + rng.uniform(-0.25, 0.25)) * (t - start))
        f = hz(midi + rng.normal(0.0, 0.025))
        phase = 2.0 * np.pi * np.cumsum(f * 2.0 ** (bend / 12.0)) / RATE
        voice = np.zeros(n)
        at = 0.17 * rng.uniform(0.9, 1.1)
        for k in range(1, min(partials, int(9000 / f)) + 1):
            fk = k * f
            part = abs(np.sin(np.pi * k * at)) / k / (1.0 + (fk / (4200.0 * bright)) ** 2)
            if "!" in marks:
                part = part * 0.25 + (0.5 if k in (3, 6, 9) else 0.0)
            voice += part * np.exp(-(0.30 + 0.5 * (fk / 1000.0) ** 1.1) * t) * np.sin(k * phase)
        voice /= 0.9
        soft = "_" in marks
        rise = int((0.005 if soft else 0.0012) * RATE)
        voice[:rise] *= np.linspace(0.0, 1.0, rise)
        fall = min(int(0.016 * RATE), n)
        voice[-fall:] *= np.linspace(1.0, 0.0, fall) ** 1.5
        if not soft:
            m = min(int(0.010 * RATE), n)
            voice[:m] += 0.22 * rng.normal(0.0, 1.0, m) * np.exp(-np.arange(m) / (0.002 * RATE))
        out[a:a + n] += (voice * loud).astype(F)
        last = midi
    return out


def wah(x, beat, start=0.0):
    """A pedal that rocks with the beat: open on the stroke, closed after it."""
    spots = np.geomspace(480.0, 2300.0, 9)
    t = np.arange(len(x)) / RATE - start
    swing = 0.5 + 0.5 * np.cos(2.0 * np.pi * t / beat)
    slow = 0.5 + 0.5 * np.sin(2.0 * np.pi * t / (beat * 16.0))
    where = np.clip(0.75 * swing + 0.35 * slow, 0.0, 1.0) * (len(spots) - 1)

    def one(i):
        f = spots[i]
        band = eq(x, ((f / 8, -20), (f / 2.2, -9), (f / 1.25, 3), (f, 11), (f * 1.25, 3), (f * 2.4, -9), (f * 7, -20)))
        return band * np.clip(1.0 - np.abs(where - i), 0.0, 1.0).astype(F)

    return sum(POOL.map(one, range(len(spots)))) * F(0.55)


def lead_amp(x, gain=15.0, seed=5):
    x = bent(eq(x, LEAD_IN), tube(gain, 0.22))
    x = bent(eq(x, HEAVY_MID), tube(1.6, -0.1))
    return eq(x, LEAD_BOX, 1.3, seed) * F(0.5)


def clean_guitar(notes, total, side=0):
    strokes = []
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("clean", side, no)
        strokes.append((t0 + rng.normal(0.0, 0.004), t1 + 0.25, midi, "clean", int(rng.integers(3)) + 5 * side, loud * 0.5))
    x = bent(struck(total, strokes, 0.25), tube(1.1, 0.08))
    x = eq(x, ((50, -30), (110, -8), (220, 0), (500, -2), (1200, 0), (3000, 4), (5500, 3), (8000, -6), (12000, -24)), 0.8, 9)
    return np.stack([wobble(x, 0.0022, 0.7, 0.0), wobble(x, 0.0022, 0.7, 2.1)])


# --- Bass ---

def bass(notes, total, grit=0.5):
    """Marks: s thumb, ^ popped, x dead, . muted."""
    strokes = []
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("bass", no)
        kind = "dead" if "x" in marks else "pop" if "^" in marks else "slap" if "s" in marks else "bass"
        if "." in marks or "'" in marks:
            t1 = t0 + (t1 - t0) * 0.6
        strokes.append((t0 + rng.normal(0.0, 0.0025), t1, midi, kind, int(rng.integers(3)), loud))
    x = struck(total, strokes, 0.014)
    low = eq(x, ((25, -20), (45, 0), (90, 3), (200, 1), (500, -6), (1500, -30)))
    dirt = eq(bent(eq(x, ((60, -24), (200, -4), (700, 3), (2000, 3), (6000, -8))), tube(7.0, 0.2)), ((100, -20), (300, -3), (800, 2), (1800, 3), (3200, 0), (5000, -14), (9000, -40)), 1.0, 3)
    top = eq(x, ((200, -30), (700, -4), (1800, 2), (3500, 3), (6000, 0), (10000, -14)))
    return squeeze(bent(low, tube(1.5)) * F(0.62) + dirt * F(0.16 * grit) + top * F(0.55), -14.0, 3.0, 0.006, 0.12)


# --- Keys ---

def hammond(notes, total, bars=(8, 6, 8, 5, 3, 2, 2, 1, 3), fast=True, dirt=1.6):
    """Nine drawbars, the click of the keys, some growl, and a speaker that turns."""
    ratio = (0.5, 1.5, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0)
    out = np.zeros(total, F)
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("organ", no)
        if "'" in marks:
            t1 = t0 + min(t1 - t0, 0.13)
        a = int(max(t0 + rng.normal(0.0, 0.004), 0.0) * RATE)
        n = min(int((t1 - t0 + 0.012) * RATE), total - a)
        if n <= 64:
            continue
        t = seconds(n)
        f = hz(midi)
        v = np.zeros(n)
        for r, b in zip(ratio, bars):
            if b and f * r < 9000:
                # Every wheel turns by itself, so the phases never match.
                v += db(-3.0 * (8 - b)) * np.sin(2.0 * np.pi * (f * r * t + rng.uniform()))
        m = min(int(0.006 * RATE), n)
        v[:m] += rng.normal(0.0, 0.9, m) * np.linspace(1.0, 0.0, m)
        env = np.minimum(np.minimum(t / 0.004, (t[-1] - t) / 0.010), 1.0)
        out[a:a + n] += (v * env * loud * 0.16).astype(F)
    x = bent(eq(out, ((30, -20), (70, 0), (5000, 0), (9000, -10))), tube(dirt, 0.15))
    t = np.arange(total) / RATE
    horn = eq(x, ((250, -30), (700, -3), (1000, 0), (3000, 3), (6000, -2), (9000, -20)))
    drum = x - eq(x, ((250, -30), (700, -3), (1000, 0), (12000, 0)))
    spin, slow = (6.7, 5.7) if fast else (0.85, 0.7)
    sides = []
    for off in (0.0, 1.9):
        turn = 2.0 * np.pi * spin * t + off
        h = np.interp(np.arange(total) - (0.0011 + 0.00034 * np.sin(turn)) * RATE, np.arange(total), horn)
        sides.append(h * (0.78 + 0.22 * np.cos(turn)) + drum * (0.85 + 0.15 * np.cos(2.0 * np.pi * slow * t + off)))
    return np.stack(sides).astype(F)


def pipe_organ(notes, total, full=1.0):
    """Ranks of pipes from sixteen feet to the mixture, each a little off the others."""
    ranks = ((0.5, 0.75, 5), (1.0, 1.0, 7), (1.003, 0.6, 9), (2.0, 0.6, 6), (3.0, 0.22 * full, 3), (4.0, 0.36 * full, 4), (6.0, 0.16 * full, 2), (8.0, 0.13 * full, 2))
    out = np.zeros((2, total), F)
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("pipe", no)
        if "'" in marks:
            t1 = t0 + (t1 - t0) * 0.6
        a = int(max(t0, 0.0) * RATE)
        n = min(int((t1 - t0 + 0.07) * RATE), total - a)
        if n <= 64:
            continue
        t = seconds(n)
        sides = np.zeros((2, n))
        for r, level, many in ranks:
            f = hz(midi) * r * 2.0 ** (dice("tune", midi, r).normal(0.0, 1.8) / 1200.0)
            v = np.zeros(n)
            for k in range(1, many + 1):
                if f * k < 11000:
                    v += np.sin(2.0 * np.pi * f * k * t + k) / k ** 1.15
            left = 0.5 + 0.35 * np.sin(midi * 1.7 + r)
            sides[0] += v * level * left
            sides[1] += v * level * (1.0 - left)
        m = min(int(0.05 * RATE), n)
        chiff = eq(rng.normal(0.0, 1.0, m).astype(F), ((200, -20), (900, 0), (4000, 0), (9000, -20))) * np.linspace(1.0, 0.0, m) ** 2
        sides[:, :m] += 0.35 * chiff
        env = np.minimum(smooth(t / 0.028), smooth((t[-1] - t) / 0.06))
        out[:, a:a + n] += (sides * env * loud * 0.11).astype(F)
    return out


def harpsichord(notes, total):
    strokes, high = [], []
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("harpsichord", no)
        t0 += rng.normal(0.0, 0.003)
        strokes.append((t0, t1 + 0.03, midi, "harpsichord", 0, loud * 0.55))
        strokes.append((t0 + 0.002, t1 + 0.03, midi, "harpsichord", 1, loud * 0.35))
        high.append((t0 + 0.004, t1 + 0.03, midi + 12, "harpsichord", 2, loud * 0.32))
    shape = ((60, -24), (140, -4), (300, 0), (900, -2), (2500, 3), (6000, 4), (10000, 0), (15000, -12))
    a, b = eq(struck(total, strokes, 0.05), shape, 1.5, 21), eq(struck(total, high, 0.05), shape, 1.5, 22)
    return pan(a, -0.25) + pan(b, 0.35)


@lru_cache(None)
def _piano(midi, hard):
    f = hz(midi)
    t = seconds((5.5 if midi < 60 else 3.8) * RATE)
    rng = dice("piano", midi)
    stiff = 3.0e-4 * 2.0 ** ((midi - 60) / 14.0)
    out = np.zeros((2, len(t)))
    for string in range(3):
        g = f * 2.0 ** ((string - 1) * rng.uniform(0.6, 1.4) / 1200.0)
        v = np.zeros(len(t))
        for k in range(1, min(40, int(12000 / f)) + 1):
            fk = k * g * np.sqrt(1.0 + stiff * k * k)
            level = np.sin(np.pi * k * 0.123) / k ** 0.75 * np.exp(-fk / (900.0 + 2600.0 * hard / 10.0 + f))
            rate = 0.35 * (f / 220.0) ** 0.7 + 0.5 * (fk / 1000.0) ** 1.1
            env = 0.7 * np.exp(-rate * 3.2 * t) + 0.3 * np.exp(-rate * 0.8 * t)
            v += level * env * np.sin(2.0 * np.pi * fk * t + rng.uniform(0.0, 0.5))
        lean = 0.5 + 0.22 * (string - 1) + np.clip((midi - 62) / 90.0, -0.25, 0.25)
        out[0] += v * (1.0 - lean)
        out[1] += v * lean
    n = int(0.03 * RATE)
    knock = np.convolve(rng.normal(0.0, 1.0, n), np.ones(40) / 40.0, "same") * np.exp(-np.arange(n) / (0.006 * RATE))
    out[:, :n] += knock * 0.8 * np.abs(out).max()
    out[:, :30] *= np.linspace(0.0, 1.0, 30)
    return (out / np.abs(out).max()).astype(F)


def piano(notes, total):
    out = np.zeros((2, total), F)
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("piano", no)
        a = int(max(t0 + rng.normal(0.0, 0.006), 0.0) * RATE)
        s = _piano(midi, int(np.clip(round(loud * 10), 2, 10)))
        n = min(s.shape[1], int((t1 - t0 + 0.18) * RATE), total - a)
        if n <= 0:
            continue
        env = np.ones(n, F)
        r = min(int(0.18 * RATE), n)
        env[n - r:] = np.linspace(1.0, 0.0, r) ** 2
        out[:, a:a + n] += s[:, :n] * env * F(loud * 0.42)
    return out


@lru_cache(None)
def _bowed(midi):
    """One turn of a bowed string of this pitch, with the resonances of its body."""
    f = hz(midi)
    n = 4096
    x = np.arange(n) / n
    v = np.zeros(n)
    rng = dice("bowed", midi)
    body = curve(((60, -12), (190, 0), (280, 4), (450, 2), (700, -2), (1100, 2), (2000, 0), (3000, 3), (4500, -3), (8000, -14), (14000, -30)), 1.2, 17)
    mags = np.abs(np.fft.rfft(body, 8192))
    for k in range(1, min(int(13000 / f), 300) + 1):
        v += mags[int(k * f / RATE * 8192)] / k * np.sin(2.0 * np.pi * (k * x + rng.uniform(0.0, 0.12) * (k > 1)))
    return np.append(v, v[0])


def bowed(notes, total, players=6, attack=0.09, release=0.16):
    """A section of strings. Marks: ' short strokes."""
    out = np.zeros((2, total), F)
    grid = np.arange(4097) / 4096.0
    for t0, t1, midi, marks, loud, no in notes:
        rng = dice("bowed", no)
        short = "'" in marks
        rise, fall = (0.018, 0.09) if short or t1 - t0 < 0.2 else (attack, release)
        if short:
            t1 = t0 + (t1 - t0) * 0.55
        a = int(max(t0 - rise * 0.35, 0.0) * RATE)
        n = min(int((t1 - t0 + rise * 0.35 + fall) * RATE), total - a)
        if n <= 64:
            continue
        t = seconds(n)
        table = _bowed(midi)
        env = smooth(t / rise) * smooth((t[-1] - t) / fall) * (1.0 + 0.10 * np.exp(-t / 0.1))
        for p in range(players):
            late = rng.uniform(0.0, 0.012)
            rate, deep = rng.uniform(5.0, 6.3), rng.uniform(0.06, 0.15)
            semis = rng.normal(0.0, 0.055) + deep * smooth((t - 0.15) / 0.3) * np.sin(2.0 * np.pi * rate * t + rng.uniform(0.0, 6.28))
            phase = np.cumsum(hz(midi) * 2.0 ** (semis / 12.0)) / RATE + rng.uniform()
            v = np.interp(phase % 1.0, grid, table) * env
            left = (p + 0.5) / players
            out[0, a:a + n] += (v * (1.0 - left) * loud * 0.09).astype(F)
            out[1, a:a + n] += (v * left * loud * 0.09).astype(F)
    return out


# --- Drums ---

def _modes(rng, n, freqs, levels, fades):
    t = seconds(n)
    out = np.zeros(n)
    for f, l, d in zip(freqs, levels, fades):
        out += l * np.exp(-t / d) * np.sin(2.0 * np.pi * f * t + rng.uniform(0.0, 6.28))
    return out


def _noise(rng, n, points, fade, rise=0.0):
    t = seconds(n)
    x = eq(rng.normal(0.0, 1.0, n).astype(F), points)
    return x * np.exp(-t / fade) * (smooth(t / rise) if rise else 1.0)


@lru_cache(None)
def drum(name, take):
    rng = dice("drum", name, take)
    if name == "k":
        t = seconds(0.42 * RATE)
        f = 57.0 + 70.0 * np.exp(-t / 0.013) + 380.0 * np.exp(-t / 0.0032)
        x = np.sin(2.0 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.082)
        x += _noise(rng, len(t), ((300, -30), (1800, -3), (3500, 6), (6000, 2), (12000, -8)), 0.0045) * 0.55
        x = np.tanh(1.9 * x)
        return eq(x.astype(F), ((25, -18), (45, -3), (62, 1.5), (85, 3), (150, 0), (350, -7), (900, -4), (3000, 3), (5000, 3), (12000, -6)))
    if name in "sg":
        t = seconds(0.5 * RATE)
        drop = 1.0 + 0.10 * np.exp(-t / 0.012)
        turn = 2.0 * np.pi * np.cumsum(drop) / RATE
        x = np.sin(192.0 * turn) * np.exp(-t / 0.075) + 0.55 * np.sin(338.0 * turn + 0.5) * np.exp(-t / 0.05) + 0.25 * np.sin(481.0 * turn) * np.exp(-t / 0.035)
        x += _noise(rng, len(t), ((200, -20), (900, -4), (2200, 3), (4500, 2), (8000, 1), (14000, -8)), 0.105, 0.0015) * 1.0
        x += _noise(rng, len(t), ((500, -12), (2500, 3), (9000, 0)), 0.0035) * 1.1
        if name == "g":
            return eq(x.astype(F), ((100, 0), (1500, -2), (5000, -8), (12000, -20))) * F(0.32)
        x = np.tanh(1.5 * x)
        return eq(x.astype(F), ((80, -18), (180, 3), (350, -1), (700, -3), (2000, 2), (5000, 3), (10000, 1), (15000, -6)))
    if name in "1234":
        base = {"1": 172.0, "2": 136.0, "3": 104.0, "4": 78.0}[name]
        t = seconds(0.8 * RATE)
        f = base * (1.0 + 0.45 * np.exp(-t / 0.022))
        turn = 2.0 * np.pi * np.cumsum(f) / RATE
        x = np.sin(turn) * np.exp(-t / (0.16 + 12.0 / base)) + 0.35 * np.sin(1.59 * turn) * np.exp(-t / 0.08)
        x += _noise(rng, len(t), ((300, -14), (2000, 0), (5000, 1), (12000, -12)), 0.007) * 0.7
        return eq(np.tanh(1.5 * x).astype(F), ((40, -14), (base, 3), (base * 3.2, -7), (3500, 3), (12000, -8)))
    if name in "hp":
        n = int(0.16 * RATE)
        fr = rng.uniform(3800.0, 14000.0, 46)
        x = _modes(rng, n, fr, rng.uniform(0.2, 1.0, 46), rng.uniform(0.012, 0.034, 46)) * 0.10
        x += _noise(rng, n, ((2500, -30), (6000, -3), (9500, 3), (15000, 0)), 0.026) * 1.1
        return x.astype(F) * F(0.6 if name == "p" else 1.0)
    if name == "H":
        n = int(1.0 * RATE)
        fr = rng.uniform(2800.0, 14000.0, 70)
        x = _modes(rng, n, fr, rng.uniform(0.2, 1.0, 70), rng.uniform(0.12, 0.34, 70)) * 0.08
        x += _noise(rng, n, ((2000, -30), (5000, -5), (9000, 2), (15000, 0)), 0.22) * 0.8
        return x.astype(F)
    if name in "cC":
        n = int(2.8 * RATE)
        shift = 1.0 if name == "c" else 1.17
        fr = np.exp(rng.uniform(np.log(380.0), np.log(15000.0), 260)) * shift
        x = _modes(rng, n, fr, rng.uniform(0.2, 1.0, 260) * (fr / 4000.0) ** 0.35, 1.05 * (fr / 2500.0) ** -0.45 * rng.uniform(0.5, 1.2, 260)) * 0.045
        x += _noise(rng, n, ((900, -26), (3000, -6), (7000, 2), (14000, 0)), 0.36, 0.002) * 0.9
        x += _noise(rng, n, ((1500, -20), (5000, 0), (12000, 0)), 0.012) * 0.7
        return x.astype(F)
    if name == "n":
        n = int(1.4 * RATE)
        fr = np.exp(rng.uniform(np.log(300.0), np.log(9000.0), 180))
        x = _modes(rng, n, fr, rng.uniform(0.2, 1.0, 180), 0.32 * rng.uniform(0.5, 1.2, 180)) * 0.07
        return (np.tanh(1.8 * x) + _noise(rng, n, ((800, -20), (2500, 0), (7000, 0), (14000, -8)), 0.16) * 0.6).astype(F)
    # The ride cymbal, its edge and its bell.
    n = int(2.0 * RATE)
    if name == "r":
        fr = np.concatenate([[2920.0, 3870.0, 5130.0, 6440.0], rng.uniform(1500.0, 12000.0, 70)])
        x = _modes(rng, n, fr, np.concatenate([[1.6, 1.3, 1.0, 0.7], rng.uniform(0.05, 0.35, 70)]), np.concatenate([[0.30, 0.26, 0.2, 0.16], rng.uniform(0.3, 1.0, 70)])) * 0.13
    else:
        fr = np.concatenate([[741.0, 1127.0, 1604.0, 2370.0, 3390.0, 4720.0], rng.uniform(1500.0, 11000.0, 40)])
        x = _modes(rng, n, fr, np.concatenate([[0.9, 1.0, 1.2, 1.0, 0.7, 0.5], rng.uniform(0.03, 0.2, 40)]), np.concatenate([[0.5, 0.5, 0.42, 0.35, 0.28, 0.2], rng.uniform(0.3, 0.9, 40)])) * 0.13
    x += _noise(rng, n, ((2000, -24), (6000, 0), (13000, 0)), 0.006) * 0.6
    return x.astype(F)


# loudness and place of each part of the kit
KIT = {"k": (1.0, 0.0), "s": (0.80, 0.04), "g": (0.8, 0.04), "1": (0.85, -0.45), "2": (0.85, -0.15), "3": (0.9, 0.25), "4": (0.95, 0.5),
       "h": (0.21, -0.45), "p": (0.20, -0.45), "H": (0.21, -0.45), "c": (0.35, -0.6), "C": (0.34, 0.6), "n": (0.32, 0.7), "r": (0.27, 0.5), "b": (0.28, 0.5)}


def drums(hits, total, level=None):
    """hits: (start, part, loudness, number). Returns the kit, and what the room gets of it."""
    dry, wet = np.zeros((2, total), F), np.zeros((2, total), F)
    for t0, name, loud, no in hits:
        rng = dice("hit", no, name)
        s = drum(name, int(rng.integers(4)))
        a = int(max(t0 + rng.normal(0.0, 0.0018), 0.0) * RATE)
        n = min(len(s), total - a)
        if n <= 0:
            continue
        size, at = KIT[name]
        size *= loud * rng.uniform(0.93, 1.05) * (level or {}).get(name, 1.0)
        both = pan(s[:n], at) * F(size)
        dry[:, a:a + n] += both
        wet[:, a:a + n] += both * F({"k": 0.25, "s": 1.0, "g": 0.8}.get(name, 0.9 if name in "1234" else 0.45))
    return dry, wet


# --- Loudness ---

def squeeze(x, at, ratio, rise, fall, step=64):
    """A compressor. at is in decibels."""
    mono = np.abs(x).max(0) if x.ndim == 2 else np.abs(x)
    n = -(-len(mono) // step)
    peaks = np.zeros(n * step, F)
    peaks[:len(mono)] = mono
    level = 20.0 * np.log10(peaks.reshape(n, step).max(1) + 1e-6)
    over = np.maximum(level - at, 0.0) * (1.0 / ratio - 1.0)
    a, r = np.exp(-step / RATE / rise), np.exp(-step / RATE / fall)
    out = np.empty(n)
    now = 0.0
    for i, goal in enumerate(over.tolist()):
        k = a if goal < now else r
        now = goal + (now - goal) * k
        out[i] = now
    gain = np.interp(np.arange(len(mono)), np.arange(n) * step + step, 10.0 ** (out / 20.0)).astype(F)
    return x * gain


def limit(x, top=0.89, ahead=0.004, fall=0.09):
    """Never louder than top. It turns down before the peak comes."""
    step = 32
    mono = np.abs(x).max(0)
    n = -(-len(mono) // step)
    peaks = np.zeros(n * step, F)
    peaks[:len(mono)] = mono
    need = np.minimum(top / np.maximum(peaks.reshape(n, step).max(1), 1e-6), 1.0)
    w = max(int(ahead * RATE / step), 1)
    held = np.array([need[max(i - 1, 0):i + w + 1].min() for i in range(n)])
    r = np.exp(-step / RATE / fall)
    now, out = 1.0, np.empty(n)
    for i, goal in enumerate(held.tolist()):
        now = goal if goal < now else goal + (now - goal) * r
        out[i] = now
    ease = np.convolve(np.pad(out, (w, w), "edge"), np.ones(w) / w, "same")[w:-w]
    gain = np.minimum(np.interp(np.arange(len(mono)), np.arange(n) * step + step / 2, ease), 1.0).astype(F)
    return np.clip(x * gain, -top, top)


def loudness(x):
    """In LUFS, as in the standard for broadcasting (BS.1770), with its two gates."""
    n = 1 << 13
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    z = np.exp(-2j * np.pi * f / 48000.0)
    shelf = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z * z) / (1.0 - 1.69065929318241 * z + 0.73248077421585 * z * z)
    low = (1.0 - 2.0 * z + z * z) / (1.0 - 1.99004745483398 * z + 0.99007225036621 * z * z)
    ir = min_phase(np.abs(shelf * low)).astype(F)
    y = convolve(x, ir).astype(np.float64) ** 2
    size, hop = int(0.4 * RATE), int(0.1 * RATE)
    total = np.concatenate([[0.0], np.cumsum(y.sum(0))])
    starts = np.arange(0, max(x.shape[1] - size, 1), hop)
    power = (total[np.minimum(starts + size, x.shape[1])] - total[starts]) / size
    lk = -0.691 + 10.0 * np.log10(power + 1e-12)
    keep = lk > -70.0
    gate = -0.691 + 10.0 * np.log10(power[keep].mean()) - 10.0
    keep &= lk > gate
    return -0.691 + 10.0 * np.log10(power[keep].mean())
