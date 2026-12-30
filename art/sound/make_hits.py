"""Makes the sounds of unarmed blows out of noise and tones and writes them to sounds/, several takes of each.
numpy only, so Blender's Python will do:
    blender -b --factory-startup --python art/sound/make_hits.py
Two ways of making them, chosen by ear for each kind: light and medium hits and the ring of a sweetspot come out of an
arcade machine, heavy hits and the boom of a launch out of a film."""
import os, wave
import numpy as np

R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sounds")


# --- What everything is made of ---

def T(s):
    return np.arange(int(s * R)) / R

def fade(t, attack, decay):
    """Up in `attack` seconds, then dying away over about `decay` seconds."""
    return np.minimum(t / max(attack, 1e-5), 1.0) * np.exp(-np.maximum(t - attack, 0) * 4.0 / decay)

def noise(rng, s, lo, hi, steep=4):
    """Noise between two pitches. Filtered before it is shaped, so nothing smears ahead of the blow."""
    n = int(s * R)
    f = np.fft.rfftfreq(n, 1 / R)
    x = np.fft.rfft(rng.standard_normal(n))
    g = 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** (2 * steep)) / np.sqrt(1 + (f / hi) ** (2 * steep))
    y = np.fft.irfft(x * g, n)
    return y / np.sqrt((y * y).mean() + 1e-12)

def drum(s, high, low, drop, decay, attack=.0012):
    """A sine that falls from one pitch to another."""
    t = T(s)
    f = low + (high - low) * np.exp(-t / drop)
    return np.sin(2 * np.pi * np.cumsum(f) / R) * fade(t, attack, decay)

def modes(rng, s, tones, decay, spread=.04):
    """A body that is struck: tones that do not belong together, the high ones gone first."""
    t = T(s)
    out = np.zeros(len(t))
    for i, h in enumerate(tones):
        out += np.sin(2 * np.pi * h * (1 + rng.uniform(-spread, spread)) * t + rng.uniform(0, 6.28)) * fade(t, .0006, decay / (1 + .35 * i)) / (1 + .4 * i)
    return out

def at(out, x, when, gain=1.0):
    i = int(when * R)
    n = min(len(x), len(out) - i)
    if n > 0:
        out[i:i + n] += x[:n] * gain
    return out

def smack(rng, s, lo, hi, times, decay):
    """Skin on skin never meets all at once: a few slaps, milliseconds apart."""
    out = np.zeros(int(s * R))
    for k, (when, gain) in enumerate(times):
        t = T(min(.12, s - when))
        at(out, noise(rng, len(t) / R, lo * (1 - .06 * k), hi * (1 - .08 * k), 3) * fade(t, .0005, decay * (1 + .25 * k)), when + rng.uniform(0, .0012) * (k > 0), gain)
    return out

def crunch(rng, s, lo, hi, length, grains, decay=.008):
    """Little cracks, thick at first and then fewer."""
    out = np.zeros(int(s * R))
    t = T(.03)
    for g in range(grains):
        when = length * rng.random() ** 1.7
        c = np.exp(rng.uniform(np.log(lo), np.log(hi)))
        at(out, noise(rng, .03, c * .7, c * 1.4, 2) * fade(t, .0004, decay * rng.uniform(.6, 1.5)), when, rng.uniform(.35, 1) * (1 - .75 * when / length))
    return out

def fall(s, high, low, drop, decay, edge):
    """A buzzing tone that drops like a stone. edge 0 is round, 1 is a saw."""
    t = T(s)
    ph = 2 * np.pi * np.cumsum(low + (high - low) * np.exp(-t / drop)) / R
    return sum(np.sin(ph * k) * (edge ** (k - 1)) / k for k in range(1, 9)) * fade(t, .0006, decay)

def cut(rng, s, lo, hi, length, slope=.35):
    """A burst that is cut off instead of dying away: loud, a little less loud, gone."""
    t = T(s)
    e = np.where(t < length, 1 - slope * t / length, np.exp(-(t - length) * 260)) * np.minimum(t / .0006, 1)
    return noise(rng, s, lo, hi, 2) * e

def room(rng, x, size, much, lo=180, hi=5200):
    t = T(size)
    ir = noise(rng, size, lo, hi, 2) * np.exp(-t * 5 / size)
    ir[:int(.006 * R)] = 0
    ir /= np.sqrt((ir * ir).sum())
    n = len(x) + len(ir)
    return x + np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)[:len(x)] * much

def drive(x, d):
    return np.tanh(x * d) / np.tanh(d)

def coarse(x, hold, steps):
    """Like an old arcade board: fewer samples, fewer steps. Quiet ends stay smooth."""
    y = np.round(np.repeat(x[::hold], hold)[:len(x)] * steps) / steps
    e = np.sqrt(np.convolve(x * x, np.ones(1323) / 1323, "same"))
    w = np.clip((e - .10) / .12, 0, 1)
    return y * w + x * (1 - w)

def finish(x, peak):
    """No rumble below hearing, no click at either end."""
    k = int(.02 * R)
    x = x.copy()
    x[-k:] *= np.linspace(1, 0, k) ** 2
    x -= np.convolve(np.pad(x, (1100, 1100), mode="constant"), np.ones(2201) / 2201, "valid") * .6
    x[:8] *= np.linspace(0, 1, 8)
    return x / np.abs(x).max() * peak

def moods(rng):
    """No two takes alike: how high, how bright, how much slap and how much body."""
    return rng.uniform(.90, 1.11), rng.uniform(.82, 1.22), rng.uniform(.8, 1.25), rng.uniform(.8, 1.25)


# --- The blows ---

def arcade(rng, s, tone, burst, sub, hold, steps, hard, peak):
    p, q, u, _v = moods(rng)
    x = tone[4] * fall(s, tone[0] * p, tone[1] * p, tone[2], tone[3], .72)
    for when, lo, hi, length, gain in burst:
        at(x, cut(rng, s - when, lo * q, hi * q, length), when, gain * u)
    x = drive(x * .7, hard)
    # The bass goes past the coarse steps, or its end crackles.
    low = sub[3] * drum(s, sub[0] * p, sub[1] * p, .022, sub[2])
    return finish(.35 * x + .65 * coarse(x, hold, steps) + .8 * low, peak)

def light(rng):
    """A snap."""
    return arcade(rng, .15, (1500, 260, .011, .055, .75), [(0, 2600, 9500, .022, .42)], (220, 140, .05, .35), 3, 16, 2.6, .86)

def medium(rng):
    """A punch, in two bursts."""
    return arcade(rng, .27, (1150, 130, .020, .115, .85), [(0, 1700, 8000, .030, .42), (.036, 900, 5200, .048, .30)], (190, 80, .11, .6), 4, 14, 3.2, .92)

def heavy(rng):
    """A deep crunch: it breaks for a moment longer, with the floor under it."""
    s = .62
    p, q, u, v = moods(rng)
    x = .55 * u * smack(rng, s, 600 * q, 3200 * q, [(0, 1), (.005, .9), (rng.uniform(.010, .016), .7)], .030)
    x += .34 * v * noise(rng, s, 130 * p, 520 * p) * fade(T(s), .0015, .160)
    x += 1.05 * crunch(rng, s, 1000 * q, 3600 * q, .165, 46, .010)
    x += .22 * modes(rng, s, [118 * p, 190 * p, 300 * p], .160)
    x += 1.30 * drum(s, 150 * p, 41 * p, .034, .300)
    return finish(room(rng, drive(x * .58, 2.5), .32, .26), .98)

def launch(rng):
    """When the freeze ends: a boom, and the air behind the one who flies."""
    s = .95
    t = T(s)
    x = 1.0 * drum(s, 120, 36, .055, .52, .003) + .40 * noise(rng, s, 110, 520) * fade(t, .003, .26)
    n = rng.standard_normal(len(t)) * .5
    g = 2 * np.sin(np.pi * np.minimum(2300 * np.exp(-t * 3.1) + 280, 6000) / R)
    low = band = 0.0
    air = np.zeros(len(t))
    for i in range(len(t)):
        low += g[i] * band
        band += g[i] * (n[i] - low - .55 * band)
        air[i] = band
    air /= np.sqrt((air[:R // 5] ** 2).mean())
    air *= np.minimum(t / .035, 1) * np.exp(-t * 4.2) * (1 + .35 * np.sin(2 * np.pi * (21 * t - 9 * t * t)))
    x += .50 * air
    return finish(room(rng, drive(x * .62, 1.7), .40, .18), .90)

def sweet(rng):
    """The ring of a sweetspot, on top of the blow: two quick notes up, like a coin."""
    s = .55
    out = np.zeros(int(s * R))
    p = rng.uniform(.985, 1.015)
    for when, f in ((0, 1568 * p), (.055, 2349 * p)):
        n = T(s - when)
        w = np.sin(2 * np.pi * f * n)
        at(out, (w + .30 * np.sign(w) + .25 * np.sin(4 * np.pi * f * n)) * fade(n, .001, .30 if when else .10), when, 1.0 if when else .8)
    return finish(.6 * out + .4 * coarse(out * .5, 3, 16), .42)


# --- How loud each of them seems, in dB(A) over its loudest tenth of a second ---

def weigh(f):
    f = np.maximum(f, 1.0)
    return 1.2589 * (12194 ** 2 * f ** 4) / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2))

def loudness(a):
    n = 131072
    k = int(.1 * R)
    b = np.pad(np.fft.irfft(np.fft.rfft(a, n) * weigh(np.fft.rfftfreq(n, 1 / R)), n)[:len(a)], (0, k))
    return 20 * np.log10(max(np.sqrt((b[i:i + k] ** 2).mean()) for i in range(0, len(b) - k + 1, k // 10)) + 1e-9)

# What makes it, how many takes, how loud, and what the dice begin with: another number, other takes.
KINDS = {
    "light": (light, 4, -17.0, 57),
    "medium": (medium, 4, -14.6, 57),
    "heavy": (heavy, 3, -11.4, 7),
    "launch": (launch, 2, -11.8, 7),
    "sweet": (sweet, 2, -13.0, 57),
}

def take(kind, i):
    make, _takes, loud, dice = KINDS[kind]
    a = make(np.random.default_rng(100 * i + dice))
    return a * min(10 ** ((loud - loudness(a)) / 20), 1.0 / np.abs(a).max())


if __name__ == "__main__":
    for kind, (_make, takes, _loud, _dice) in KINDS.items():
        for i in range(takes):
            a = take(kind, i)
            with wave.open(os.path.join(OUT, "hit_%s_%d.wav" % (kind, i + 1)), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(R)
                w.writeframes(np.round(a * 32767).astype("<i2").tobytes())
            print("hit_%s_%d  %.2f s  %6.1f dB(A)  peak %.2f" % (kind, i + 1, len(a) / R, loudness(a), np.abs(a).max()))
