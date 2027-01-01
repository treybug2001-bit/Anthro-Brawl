"""Makes the sounds of a target that breaks and writes them to sounds/: wood that splits and falls apart, and a small bell.
view/sounds.gd plays the bell a step higher with every target.
numpy only, so Blender's Python will do:
    blender -b --factory-startup --python art/sound/make_targets.py"""
import os, sys, wave
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hits import R, OUT, T, fade, noise, drum, modes, at, crunch, room, drive, finish, loudness


def target_break(rng):
    """The blow on a board, the board that gives, and its splinters on the way down."""
    s = .62
    x = .9 * drum(s, 300, 120, .018, .060) + .55 * modes(rng, s, [410, 655, 980, 1490, 2230], .055)
    at(x, noise(rng, .06, 900, 8000, 2) * fade(T(.06), .0003, .012), .002, .8)
    x += 1.1 * crunch(rng, s, 700, 5200, .11, 26, .007)
    # The pieces knock against each other.
    for _ in range(5):
        when = rng.uniform(.09, .34)
        at(x, modes(rng, .16, [rng.uniform(520, 900), rng.uniform(1200, 1900), rng.uniform(2300, 3100)], .022), when, .26 * (1 - when))
    return finish(drive(room(rng, x, .30, .22, 300, 6000), 1.6), .95)


def target_bell(rng):
    """A glass-clear C, with the partials of a small bell."""
    s, f = .95, 1046.5
    t = T(s)
    x = sum(g * np.sin(2 * np.pi * f * k * t) * fade(t, .0012, d) for k, g, d in [(1, 1.0, .30), (2.0, .42, .20), (3.01, .25, .11), (4.21, .16, .07), (5.43, .10, .04)])
    return finish(room(rng, x, .45, .25, 400, 9000), .8)


KINDS = {"target_break": (target_break, 3, -16.0, 21), "target_bell": (target_bell, 1, -21.0, 4)}


if __name__ == "__main__":
    for kind, (make, takes, loud, dice) in KINDS.items():
        for i in range(takes):
            a = make(np.random.default_rng(100 * i + dice))
            a = a * min(10 ** ((loud - loudness(a)) / 20), 1.0 / np.abs(a).max())
            name = "%s_%d" % (kind, i + 1) if takes > 1 else kind
            with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(R)
                w.writeframes(np.round(a * 32767).astype("<i2").tobytes())
            print("%s  %.2f s  %6.1f dB(A)  peak %.2f" % (name, len(a) / R, loudness(a), np.abs(a).max()))
