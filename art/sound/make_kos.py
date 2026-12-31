"""Makes the sounds of a knockout and writes them to sounds/: three takes of the usual one, two for a really hard launch,
and two for somebody's last stock. The same three sizes as the blast on screen, see view/knockout.gd.
numpy only, so Blender's Python will do:
    blender -b --factory-startup --python art/sound/make_kos.py
All of them are one blast: the crack of the line, the boom under it, the fire that roars in and dies down, and for the
last stock a great bell that is struck once."""
import os, sys, wave
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hits import R, OUT, T, fade, noise, drum, modes, at, smack, crunch, cut, room, drive, finish, loudness, moods


def roar(rng, s, high, low, drop, swell, decay, flutter):
    """Fire: air through a band that sinks, never steady."""
    t = T(s)
    n = rng.standard_normal(len(t)) * .5
    g = 2 * np.sin(np.pi * np.minimum(high * np.exp(-t * drop) + low, 6000) / R)
    a = b = 0.0
    out = np.zeros(len(t))
    for i in range(len(t)):
        a += g[i] * b
        b += g[i] * (n[i] - a - .75 * b)
        out[i] = b
    out /= np.sqrt((out[:R // 4] ** 2).mean())
    # The flames lick: slow noise pushes the loudness about.
    k = int(R / flutter)
    lick = np.interp(np.arange(len(t)), np.arange(0, len(t) + k, k), rng.uniform(.55, 1.25, len(t) // k + 2)[:len(np.arange(0, len(t) + k, k))])
    return out * lick * np.minimum(t / swell, 1) * np.exp(-t * 4.0 / decay)


def lift(x, below):
    """Takes away what only shakes the speaker."""
    n = len(x) * 2
    f = np.fft.rfftfreq(n, 1 / R)
    return np.fft.irfft(np.fft.rfft(x, n) / np.sqrt(1 + (below / np.maximum(f, 1)) ** 2), n)[:len(x)]


def blast(rng, s, deep, long, crack, fire, tail):
    """deep: where the boom ends, in Hz. long: how long it takes to die. crack, fire: how loud. tail: the room around it."""
    p, q, u, v = moods(rng)
    x = crack * u * smack(rng, s, 700 * q, 4200 * q, [(0, 1), (.006, .8), (rng.uniform(.013, .020), .6)], .028)
    x += crack * .55 * crunch(rng, s, 900 * q, 4200 * q, .22, 40, .010)
    x += 1.25 * drum(s, 165 * p, deep * p, .050, long, .002)
    x += .45 * v * noise(rng, s, 90 * p, 420 * p) * fade(T(s), .003, long * .55)
    # It rolls on: the same boom again, softer and lower, a little later each time.
    at(x, drum(s - .12, 95 * p, deep * .92 * p, .070, long * .9, .010), .12, .55)
    at(x, drum(s - .27, 70 * p, deep * .85 * p, .090, long * .8, .020), .27, .32)
    x = drive(lift(x, 46) * .62, 2.1)
    # The fire stays outside of that, or the boom would choke it.
    x += fire * v * roar(rng, s, 3400 * q, 260, 1.7, .060, long * 2.1, 15)
    return room(rng, x, tail, .24, 120, 4200)


def usual(rng):
    return finish(drive(blast(rng, 1.7, 42, .80, .60, .50, .50), 1.3), .97)

def hard(rng):
    """Sharper and closer, with a second bang on its heels."""
    s = 1.95
    x = blast(rng, s, 38, .95, .95, .58, .60)
    y = np.zeros(len(x))
    at(y, cut(rng, .12, 700, 5200, .045), .072, .30)
    at(y, drum(.5, 210, 48, .030, .34), .072, .75)
    return finish(drive(x + y, 1.3), .98)

def last(rng):
    """Deeper and longer than the others, with a bell. It is tuned to C, like the tune that ends a match, as both are often
    heard together."""
    s = 2.7
    x = blast(rng, s, 31, 1.45, .80, .56, .85)
    t = T(s)
    bell = np.zeros(len(t))
    for i, (h, gain) in enumerate([(65.4, .8), (130.8, 1), (164.8, .35), (196.0, .55), (261.6, .50), (392.0, .30), (523.3, .20), (784.0, .12)]):
        f = h * (1 + .012 * np.exp(-t * 9))
        beat = 1 + .25 * np.sin(2 * np.pi * (2.3 + .6 * i) * t + rng.uniform(0, 6.28))
        bell += gain * np.sin(2 * np.pi * np.cumsum(f) / R + rng.uniform(0, 6.28)) * beat * fade(t, .004, 2.2 / (1 + .32 * i))
    at(x, room(rng, bell, .8, .2, 150, 3000), .015, .34)
    return finish(drive(x * .9, 1.6), .98)


# What makes it, how many takes, how loud in dB(A) over its loudest tenth of a second, and what the dice begin with.
KINDS = {"ko": (usual, 3, -13.0, 11), "ko_hard": (hard, 2, -11.8, 23), "ko_last": (last, 2, -11.6, 31)}


if __name__ == "__main__":
    only = [a for a in sys.argv[1:] if a in KINDS] or list(KINDS)
    for kind in only:
        make, takes, loud, dice = KINDS[kind]
        for i in range(takes):
            a = make(np.random.default_rng(100 * i + dice))
            a = a * min(10 ** ((loud - loudness(a)) / 20), 1.0 / np.abs(a).max())
            with wave.open(os.path.join(OUT, "%s_%d.wav" % (kind, i + 1)), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(R)
                w.writeframes(np.round(a * 32767).astype("<i2").tobytes())
            print("%s_%d  %.2f s  %6.1f dB(A)  peak %.2f" % (kind, i + 1, len(a) / R, loudness(a), np.abs(a).max()))
