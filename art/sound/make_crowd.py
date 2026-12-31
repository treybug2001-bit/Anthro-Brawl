"""Makes the sounds of a full hall for the ring and writes them to sounds/: two takes of the people when somebody is
knocked out, two when somebody only just gets away, and the bell. numpy only, so Blender's Python will do:
    blender -b --factory-startup --python art/sound/make_crowd.py
Every one in the crowd is a voice of its own: a buzz at the pitch of a throat, shaped by a mouth, that starts a little
earlier or later than the others. A hundred of them, some hands and a whistle or two make a hall."""
import os, sys, wave
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hits import R, OUT, T, fade, at, room, finish, loudness

## The mouths: where a vowel is strong, in Hz, how wide and how loud.
AH = ((760, 130, 1.0), (1220, 170, .62), (2650, 300, .22), (3500, 400, .10))
EH = ((560, 110, 1.0), (1800, 200, .50), (2550, 300, .28), (3500, 400, .10))
OH = ((480, 90, 1.0), (860, 130, .60), (2450, 300, .10), (3300, 400, .04))


def throat(rng, s, low, high, rise, drop):
    """A voice that climbs to its pitch, holds it unsteadily, and sinks."""
    t = T(s)
    top = np.exp(rng.uniform(np.log(low), np.log(high)))
    f = top * (1 - .22 * np.exp(-t / rise)) * (1 - drop * np.clip(t / s - .35, 0, 1) ** 1.3)
    wild = np.interp(t, np.linspace(0, s, 24), rng.normal(0, .022, 24))
    turn = np.cumsum(f * (1 + wild + .012 * np.sin(2 * np.pi * rng.uniform(4.5, 6.5) * t))) / R
    edge = rng.uniform(.10, .22)
    p = turn % 1
    # Open, shut: softer than a saw, with some breath in it.
    return np.where(p < edge, p / edge, (1 - p) / (1 - edge)) - .5 + rng.standard_normal(len(t)) * .06


def mouth(rng, x, vowel):
    n = len(x) * 2
    f = np.fft.rfftfreq(n, 1 / R)
    size = rng.uniform(.88, 1.20)
    g = sum(gain / (1 + ((f - at_ * size) / (wide * size)) ** 2) for at_, wide, gain in vowel)
    # Buzzes lose half of their strength with each octave. A shout does not.
    return np.fft.irfft(np.fft.rfft(x, n) * g * np.minimum(f / 300, 3.0), n)[:len(x)]


def people(rng, s, many, vowels, low, high, late, hold, rise, drop):
    out = np.zeros(len(T(s)))
    for _ in range(many):
        start = min(rng.exponential(late), s * .4)
        long = min(rng.uniform(.6, 1.15) * hold, s - start - .02)
        x = mouth(rng, throat(rng, long, low, high, rise, drop), vowels[rng.integers(len(vowels))])
        t = T(long)
        x = x[:len(t)] * np.minimum(t / rng.uniform(.04, .12), 1) * np.clip((long - t) / (long * rng.uniform(.35, .7)), 0, 1) ** 1.2
        # Some sit near the microphone, most do not.
        at(out, x / (np.sqrt((x * x).mean()) + 1e-9), start, .25 + .9 * rng.random() ** 4)
    return out / many ** .5


def hands(rng, s, many, begin):
    out = np.zeros(len(T(s)))
    t = T(.03)
    for _ in range(many):
        when = begin + rng.beta(1.6, 1.9) * (s - begin - .1)
        f = rng.uniform(900, 2300)
        clap = np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / .0035) * .6 + rng.standard_normal(len(t)) * np.exp(-t / .0028) * .4
        at(out, clap, when, rng.uniform(.2, 1.0))
    return out


def whistle(rng, s, when, gain, out):
    t = T(s)
    f = rng.uniform(1900, 2500) * (1 + .22 * np.sin(np.pi * np.clip(t / s, 0, 1)) + .02 * np.sin(2 * np.pi * 21 * t))
    at(out, np.sin(2 * np.pi * np.cumsum(f) / R) * np.minimum(t / .03, 1) * np.clip((s - t) / .08, 0, 1), when, gain)


def cheer(rng):
    s = 2.9
    x = people(rng, s, 110, (AH, AH, EH), 150, 480, .13, 2.3, .10, .22) + .30 * hands(rng, s, 420, .35)
    for _ in range(3):
        whistle(rng, rng.uniform(.35, .7), rng.uniform(.3, 1.5), rng.uniform(.05, .11), x)
    return finish(room(rng, x, 1.1, .55, 160, 4200), .95)


def gasp(rng):
    """Ooooh. That was close."""
    s = 1.6
    x = people(rng, s, 90, (OH, OH, OH, AH), 120, 330, .07, 1.25, .16, .34)
    return finish(room(rng, x, 1.0, .55, 140, 3200), .95)


def bell(rng):
    """The one at the ringside: small, hard and bright, struck once."""
    s = 1.7
    t = T(s)
    x = np.zeros(len(t))
    for h, gain, long in ((1046.5, 1.0, 1.0), (1049.8, .7, .9), (2093.0, .35, .5), (2815.0, .55, .42), (4180.0, .30, .22), (5430.0, .28, .15), (523.3, .22, .8)):
        x += gain * np.sin(2 * np.pi * h * t + rng.uniform(0, 6.28)) * fade(t, .0008, long)
    x[:int(.004 * R)] += rng.standard_normal(int(.004 * R)) * .8
    return finish(room(rng, x, .9, .28, 300, 6500), .95)


# What makes it, how many takes, how loud in dB(A) over its loudest tenth of a second, and what the dice begin with. They
# stay well behind the blows and the blast.
KINDS = {"crowd_cheer": (cheer, 2, -20.0, 5), "crowd_gasp": (gasp, 2, -23.0, 9), "ring_bell": (bell, 1, -20.0, 3)}


if __name__ == "__main__":
    only = [a for a in sys.argv[1:] if a in KINDS] or list(KINDS)
    for kind in only:
        make, takes, loud, dice = KINDS[kind]
        for i in range(takes):
            a = make(np.random.default_rng(100 * i + dice))
            a = a * min(10 ** ((loud - loudness(a)) / 20), 1.0 / np.abs(a).max())
            file = "%s_%d.wav" % (kind, i + 1) if takes > 1 else kind + ".wav"
            with wave.open(os.path.join(OUT, file), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(R)
                w.writeframes(np.round(a * 32767).astype("<i2").tobytes())
            print("%-16s %.2f s  %6.1f dB(A)  peak %.2f" % (file, len(a) / R, loudness(a), np.abs(a).max()))
