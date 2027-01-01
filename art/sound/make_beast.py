"""Makes the sounds of the ringmaster and writes them to sounds/: his whip and what comes out of the lion himself.
numpy only, so Blender's Python will do:
    blender -b --factory-startup --python art/sound/make_beast.py
The end of a whip is faster than sound, so its crack is a tiny bang: all at once, very bright, and gone. A roar is a throat
that slams shut a hundred times a second, never twice alike, with the breath torn to pieces by it."""
import os, sys, wave
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hits import R, OUT, T, fade, noise, drum, at, crunch, room, drive, finish, loudness


def band(x, tones):
    """What a mouth does to a voice: [[pitch, width, gain], ...]"""
    f = np.fft.rfftfreq(len(x), 1 / R)
    g = sum(gain / (1 + ((f - mid) / wide) ** 2) for mid, wide, gain in tones)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def air(rng, s, curve, wide):
    """Something thin through the air: noise in a band that follows curve, [[when, pitch], ...] (Hz)."""
    t = T(s)
    n = rng.standard_normal(len(t))
    g = 2 * np.sin(np.pi * np.interp(t, *zip(*curve)) / R)
    a = b = 0.0
    out = np.zeros(len(t))
    for i in range(len(t)):
        a += g[i] * b
        b += g[i] * (n[i] - a - wide * b)
        out[i] = b
    return out / np.sqrt((out * out).mean())


def throat(rng, s, curve, rough, breath):
    """A beast's voice before it reaches the mouth. curve: [[when, pitch], ...]. rough: how unlike one beat is to the next.
    breath: how much air rushes through with it."""
    t = T(s)
    out = np.zeros(len(t))
    torn = noise(rng, s, 250, 3800, 2)
    when, strong = .004, True
    while when < s - .03:
        f = np.interp(when, *zip(*curve))
        long = 1 / f * (1 + rng.uniform(-rough, rough))
        # Every other beat is weaker. That is what makes it a growl and not a note.
        gain = (1.0 if strong else 1 - 1.5 * rough) * rng.uniform(1 - rough, 1)
        i, n = int(when * R), int(min(long, s - when - .01) * R)
        u = np.arange(n) / n
        beat = np.where(u < .55, np.sin(np.pi * u / .55) ** 2, 0) - 1.6 * np.exp(-((u - .60) / .05) ** 2)
        out[i:i + n] += gain * (beat + breath * torn[i:i + n] * np.where(u < .7, np.sin(np.pi * u / .7), 0))
        when += long
        strong = not strong
    return out


def shape(t, *points):
    return np.interp(t, *zip(*points))


def whip_up(rng):
    """It is drawn back: leather off the floor, and a soft swish."""
    s = .34
    x = .8 * air(rng, s, [(0, 500), (.2, 1500), (s, 900)], .8) * shape(T(s), (0, 0), (.16, 1), (s, 0)) ** 2
    return finish(x + .25 * crunch(rng, s, 500, 2400, .16, 16, .006), .7)


def whip_crack(rng):
    """The hiss of the thong as it rolls out, the bang, and the bang coming back from the walls."""
    s, when = .62, .055 + rng.uniform(-.006, .006)
    x = np.zeros(int(s * R))
    at(x, air(rng, when + .01, [(0, 1400), (when, 5200)], .6) * shape(T(when + .01), (0, 0), (when, 1), (when + .01, 0)) ** 2, 0, .20)
    t = T(.08)
    bang = np.exp(-t * 900) * np.cos(2 * np.pi * 1700 * t) * 3.0 + noise(rng, .08, 1300, 11000, 2) * fade(t, .0002, .020) * 1.1
    at(x, bang, when, 1.0)
    # The leather slaps against itself a moment later.
    at(x, noise(rng, .05, 900, 5000, 2) * fade(T(.05), .0003, .018), when + rng.uniform(.010, .016), .45)
    at(x, drum(.2, 320, 110, .02, .09, .0008), when, .9)
    return finish(drive(room(rng, x, .42, .50, 400, 7000), 1.5), .97)


def whip_whirl(rng):
    """Round and round over his head, a beat each time it comes past."""
    s = .62
    t = T(s)
    x = air(rng, s, [(0, 700), (.12, 1700), (.2, 900), (.33, 1900), (.42, 1000), (.54, 2000), (s, 900)], .7)
    beat = sum(np.exp(-((t - c) / .045) ** 2) for c in (.12, .33, .54))
    return finish(x * beat * .8 + .3 * noise(rng, s, 120, 420) * beat, .75)


def mouth(x, wide):
    """wide: how far his jaws are open, 0 to 1."""
    a, b = band(x, [(260, 110, 1.0), (620, 190, .55), (1350, 320, .22), (2500, 600, .08)]), band(x, [(430, 160, 1.0), (880, 240, .95), (1750, 420, .42), (3000, 800, .20)])
    return a * (1 - wide) + b * wide


def lion_growl(rng):
    s = .78
    t = T(s)
    x = mouth(throat(rng, s, [(0, 62), (.3, 78), (s, 50)], .30, .55), shape(t, (0, .1), (.3, .35), (s, .05)))
    x = x * shape(t, (0, 0), (.10, 1), (.45, .8), (s, 0))
    return finish(drive(room(rng, x / np.abs(x).max(), .3, .2, 120, 3000), 2.0), .85)


def lion_breath(rng):
    """He fills his chest before the roar: nobody can say they were not warned."""
    s = .58
    t = T(s)
    x = mouth(air(rng, s, [(0, 420), (.4, 1150), (s, 800)], 1.1), shape(t, (0, .2), (s, .9))) * shape(t, (0, 0), (.42, 1), (s, 0)) ** 1.3
    x = x / np.abs(x).max() + .35 * band(throat(rng, s, [(0, 48), (s, 66)], .35, .3), [(240, 120, 1)]) * shape(t, (0, 0), (.3, 1), (s, 0))
    return finish(x, .6)


def lion_roar(rng):
    """Up, wide open, and down again into the chest."""
    s = 2.0
    t = T(s)
    x = throat(rng, s, [(0, 80), (.16, 148), (.55, 138), (1.0, 104), (s, 52)], .24, .95)
    x = mouth(x, shape(t, (0, .1), (.14, .95), (.7, 1), (1.2, .5), (s, 0)))
    x *= shape(t, (0, 0), (.06, .75), (.16, 1), (.75, .9), (1.2, .42), (s, 0))
    x = drive(x / np.abs(x).max(), 3.2)
    # The chest of something that weighs half a ton, under it.
    x += .55 * np.sin(2 * np.pi * np.cumsum(shape(t, (0, 58), (.2, 74), (1.0, 52), (s, 40))) / R) * shape(t, (0, 0), (.08, 1), (.9, .6), (1.5, 0), (s, 0))
    return finish(drive(room(rng, x, 1.1, .34, 120, 3600), 1.4), .98)


# What makes it, how many takes, how loud in dB(A) over its loudest tenth of a second, and what the dice begin with.
KINDS = {"whip_up": (whip_up, 2, -27.0, 3), "whip_crack": (whip_crack, 4, -13.5, 7), "whip_whirl": (whip_whirl, 2, -22.0, 5),
         "lion_growl": (lion_growl, 2, -19.0, 9), "lion_breath": (lion_breath, 2, -24.0, 13), "lion_roar": (lion_roar, 2, -11.5, 17)}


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
