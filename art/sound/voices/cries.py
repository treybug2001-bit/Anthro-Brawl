"""What each fighter's voice can do. Every function returns {name: sound}; the names are explained in data/voices.json.

light_1 to light_3 go with quick attacks, heavy_1 and heavy_2 with strong ones, hurt_1 and hurt_2 with a hit, hard_1 and hard_2 with
one that sends him flying, out with the one that ends it, dizzy with a broken shield, gesture and win with the clips for show.
"""
from throat import call, click, outdoors, together

# How a sound swells and dies away.
SHARP = [(0, 0), (0.06, 1), (0.45, 0.8), (1, 0)]
PUNCH = [(0, 0), (0.12, 1), (0.60, 0.75), (1, 0)]
SWELL = [(0, 0), (0.25, 0.8), (0.55, 1), (1, 0)]
HELD = [(0, 0), (0.06, 0.95), (0.55, 1), (0.8, 0.7), (1, 0)]
FADES = [(0, 0), (0.04, 1), (0.35, 0.85), (0.7, 0.45), (1, 0)]


def flak():
    """A hound of middling size, and a cheerful one. He barks, yelps when it hurts, and bays when he has won."""
    def say(length, hz, loud, mouth, **kw):
        return call(length, hz, loud, mouth, size=0.92, **kw)

    def bark(high, take, length=0.20):
        return say(length, [(0, 0.55 * high), (0.22, high), (0.55, 0.80 * high), (1, 0.42 * high)], PUNCH, [(0, "u"), (0.28, "a"), (0.65, "a"), (1, "u")],
            rough=[(0, 0.3), (0.3, 0.6), (1, 0.5)], breath=0.28, soft=7.5, drive=2.2, take=take)

    def snarl(length, take):
        return say(length, [(0, 95), (1, 160)], [(0, 0), (0.4, 0.8), (0.9, 1), (1, 0)], [(0, "m"), (0.4, "r"), (1, "o")], rough=0.6, breath=0.2, growl=(36, 0.75), soft=8, drive=2.2, take=take)

    def yelp(high, length, take, end=0.55):
        return say(length, [(0, 0.62 * high), (0.22, high), (0.5, 0.86 * high), (1, end * high)], SHARP, [(0, "e"), (0.25, "a"), (0.6, "e"), (1, "u")], rough=[(0, 0.35), (0.3, 0.06), (1, 0.15)], breath=0.10, soft=9.5, drive=1.5, take=take)

    return {
        "light_1": say(0.15, [(0, 200), (0.3, 320), (1, 190)], PUNCH, [(0, "r"), (0.3, "a"), (1, "o")], rough=0.3, breath=0.38, soft=9, take=1),
        "light_2": say(0.19, [(0, 150), (0.4, 350), (1, 170)], PUNCH, [(0, "u"), (0.4, "a"), (1, "u")], rough=0.55, breath=0.3, growl=(42, 0.45), soft=8, drive=1.8, take=2),
        "light_3": say(0.16, [(0, 270), (0.2, 370), (1, 230)], SHARP, [(0, "e"), (0.4, "a"), (1, "a")], rough=0.2, breath=0.6, soft=9, take=3),
        "heavy_1": together([(0, 0.55, snarl(0.15, 4)), (0.11, 1, bark(640, 5, 0.27))]),
        "heavy_2": together([(0, 0.5, snarl(0.12, 6)), (0.08, 1, say(0.34, [(0, 260), (0.25, 520), (0.6, 470), (1, 210)], HELD, [(0, "u"), (0.25, "a"), (0.7, "a"), (1, "o")], rough=0.6, breath=0.25, soft=7, drive=2.6, take=7))]),
        "hurt_1": yelp(1050, 0.17, 8),
        "hurt_2": yelp(820, 0.15, 9, 0.75),
        "hard_1": together([(0, 1, yelp(1320, 0.24, 10)), (0.22, 0.6, yelp(1080, 0.17, 11))]),
        "hard_2": say(0.46, [(0, 560), (0.14, 1060), (0.45, 820), (1, 360)], FADES, [(0, "a"), (0.4, "a"), (0.75, "o"), (1, "u")], rough=[(0, 0.5), (0.3, 0.2), (1, 0.3)], breath=0.15, soft=8.5, shake=(9, 0.03), drive=1.8, take=12),
        "out": outdoors(say(1.25, [(0, 640), (0.07, 1240), (0.30, 1100), (0.65, 720), (1, 330)], FADES, [(0, "e"), (0.10, "a"), (0.5, "o"), (1, "u")], rough=[(0, 0.4), (0.15, 0.1), (1, 0.25)], breath=0.12, soft=8.5, shake=(7, 0.035), take=13), 0.25, 0.4),
        "dizzy": say(1.05, [(0, 560), (0.2, 860), (0.4, 640), (0.65, 900), (1, 480)], [(0, 0), (0.15, 0.8), (0.42, 0.35), (0.62, 0.9), (1, 0)], [(0, "m"), (0.2, "u"), (0.42, "m"), (0.65, "u"), (1, "m")], rough=0.08, breath=0.12, soft=12, shake=(6, 0.035), take=14),
        "gesture": together([(0, 0.85, bark(520, 15, 0.16)), (0.21, 1, bark(620, 16, 0.19))]),
        "win": outdoors(together([
            (0, 1, say(1.0, [(0, 260), (0.10, 380), (0.28, 700), (0.60, 660), (0.80, 520), (1, 400)], [(0, 0), (0.08, 0.7), (0.30, 1), (0.7, 0.85), (1, 0)], [(0, "r"), (0.12, "a"), (0.34, "u"), (0.8, "u"), (1, "o")], rough=[(0, 0.5), (0.25, 0.08), (1, 0.1)], breath=0.1, soft=9, shake=(6, 0.022), drive=1.6, take=17)),
            (1.0, 0.9, bark(600, 18, 0.19))]), 0.2, 0.35),
    }


def halvard():
    """A wolf in a good suit. He says little and says it low, until he has to show his teeth."""
    def say(length, hz, loud, mouth, **kw):
        return call(length, hz, loud, mouth, size=1.12, **kw)

    return {
        "light_1": say(0.14, [(0, 115), (0.3, 135), (1, 95)], SHARP, [(0, "r"), (0.5, "e"), (1, "e")], rough=0.4, breath=0.85, soft=9, take=1),
        "light_2": say(0.18, [(0, 130), (0.3, 165), (1, 100)], PUNCH, [(0, "m"), (0.25, "r"), (1, "r")], rough=0.6, breath=0.3, growl=(38, 0.6), soft=8, drive=2, take=2),
        "light_3": say(0.17, [(0, 150), (0.25, 210), (1, 125)], SHARP, [(0, "e"), (0.3, "a"), (1, "a")], rough=0.45, breath=0.55, soft=8.5, drive=1.6, take=3),
        "heavy_1": say(0.42, [(0, 110), (0.3, 250), (0.62, 215), (1, 105)], [(0, 0), (0.22, 0.7), (0.4, 1), (0.7, 0.8), (1, 0)], [(0, "m"), (0.2, "r"), (0.42, "a"), (0.75, "a"), (1, "r")], rough=0.8, breath=0.25, growl=(31, 0.6), soft=6.8, drive=3.2, take=4),
        "heavy_2": say(0.32, [(0, 170), (0.2, 330), (0.6, 260), (1, 130)], PUNCH, [(0, "r"), (0.22, "a"), (0.7, "a"), (1, "o")], rough=0.75, breath=0.3, growl=(44, 0.4), soft=6.8, drive=3, take=5),
        "hurt_1": say(0.19, [(0, 230), (0.2, 260), (1, 140)], SHARP, [(0, "e"), (0.4, "r"), (1, "m")], rough=0.45, breath=0.22, soft=8.5, drive=1.8, take=6),
        "hurt_2": say(0.20, [(0, 160), (0.25, 205), (1, 110)], PUNCH, [(0, "r"), (0.3, "o"), (1, "m")], rough=0.6, breath=0.3, growl=(34, 0.4), soft=8, drive=2, take=7),
        "hard_1": say(0.40, [(0, 330), (0.15, 640), (0.5, 470), (1, 210)], FADES, [(0, "e"), (0.3, "a"), (0.7, "a"), (1, "r")], rough=[(0, 0.4), (0.4, 0.45), (1, 0.8)], breath=0.2, soft=7.8, drive=2.2, take=8),
        "hard_2": say(0.44, [(0, 210), (0.18, 440), (0.55, 330), (1, 140)], FADES, [(0, "r"), (0.2, "a"), (0.6, "o"), (1, "r")], rough=0.65, breath=0.25, growl=(29, 0.35), soft=7.2, drive=2.6, take=9),
        "out": outdoors(say(1.4, [(0, 300), (0.10, 620), (0.30, 700), (0.65, 560), (1, 220)], [(0, 0), (0.05, 0.9), (0.3, 1), (0.65, 0.6), (1, 0)], [(0, "a"), (0.12, "o"), (0.4, "u"), (0.8, "o"), (1, "u")], rough=[(0, 0.5), (0.15, 0.06), (1, 0.12)], breath=0.08, soft=9.5, shake=(5.5, 0.016), take=10), 0.3, 0.5),
        "dizzy": say(1.05, [(0, 150), (0.2, 190), (0.45, 130), (0.7, 175), (1, 100)], [(0, 0), (0.2, 0.9), (0.45, 0.4), (0.68, 0.9), (1, 0)], [(0, "m"), (0.25, "o"), (0.45, "m"), (0.7, "r"), (1, "m")], rough=0.35, breath=0.2, growl=(21, 0.3), soft=9.5, shake=(4, 0.05), take=11),
        "gesture": say(0.52, [(0, 100), (0.25, 140), (0.6, 112), (1, 84)], SWELL, [(0, "m"), (0.35, "r"), (0.7, "r"), (1, "m")], rough=0.35, breath=0.15, growl=(25, 0.55), soft=8.5, drive=1.8, take=12),
        "win": together([
            (0, 0.75, say(0.13, [(0, 150), (0.3, 170), (1, 120)], SHARP, "r", rough=0.35, breath=0.45, soft=9, take=13)),
            (0.17, 0.85, say(0.13, [(0, 145), (0.3, 160), (1, 112)], SHARP, "r", rough=0.35, breath=0.45, soft=9, take=14)),
            (0.36, 1, say(0.62, [(0, 105), (0.25, 150), (0.6, 120), (1, 80)], SWELL, [(0, "m"), (0.3, "r"), (0.6, "o"), (1, "m")], rough=0.45, breath=0.12, growl=(24, 0.6), soft=8, drive=2, take=15))]),
    }


def talon():
    """An eagle, and an officer: a beak that cracks, a scream from high up, and under it the chest of a large man."""
    def say(length, hz, loud, mouth, **kw):
        return call(length, hz, loud, mouth, size=0.74, **kw)

    def chest(length, high, take):
        return call(length, [(0, 0.8 * high), (0.25, high), (1, 0.6 * high)], PUNCH, [(0, "r"), (0.3, "a"), (1, "o")], size=1.25, rough=0.6, breath=0.3, soft=8, drive=2.2, take=take)

    return {
        "light_1": together([(0, 0.5, click(2300, take=1)), (0.012, 1, say(0.12, [(0, 760), (0.25, 1240), (1, 720)], SHARP, [(0, "e"), (1, "a")], rough=0.6, breath=0.35, soft=8, drive=1.8, take=1)), (0, 0.5, chest(0.14, 190, 31))]),
        "light_2": together([(0, 0.9, chest(0.18, 215, 32)), (0.01, 0.7, say(0.15, [(0, 640), (0.3, 880), (1, 560)], PUNCH, "e", rough=0.8, breath=0.4, growl=(62, 0.7), soft=8, drive=2, take=2))]),
        "light_3": together([(0, 0.6, click(1900, take=3)), (0.02, 1, chest(0.17, 260, 33)), (0.02, 0.45, say(0.13, [(0, 900), (0.3, 1100), (1, 700)], SHARP, "a", rough=0.6, breath=0.5, soft=9, take=3))]),
        "heavy_1": together([(0, 1, say(0.42, [(0, 1050), (0.18, 2250), (0.55, 2000), (1, 900)], HELD, [(0, "i"), (0.25, "e"), (0.7, "a"), (1, "a")], rough=0.5, breath=0.25, growl=(74, 0.35), soft=8.5, drive=2.4, take=4)), (0, 0.6, chest(0.36, 300, 34))]),
        "heavy_2": together([(0, 0.7, click(2100, take=5)), (0.02, 1, say(0.36, [(0, 760), (0.2, 1420), (0.6, 1180), (1, 620)], HELD, [(0, "e"), (0.3, "a"), (1, "a")], rough=0.85, breath=0.3, growl=(58, 0.55), soft=7.5, drive=2.8, take=5)), (0.02, 0.65, chest(0.34, 270, 35))]),
        "hurt_1": say(0.15, [(0, 1250), (0.2, 1400), (1, 760)], SHARP, [(0, "e"), (1, "a")], rough=0.65, breath=0.3, soft=8.5, drive=1.8, take=6),
        "hurt_2": together([(0, 1, say(0.18, [(0, 900), (0.3, 1120), (1, 600)], PUNCH, [(0, "o"), (0.4, "a"), (1, "r")], rough=0.8, breath=0.3, growl=(66, 0.4), soft=8, drive=2, take=7)), (0, 0.4, chest(0.17, 210, 36))]),
        "hard_1": together([(0, 1, say(0.46, [(0, 1200), (0.14, 1900), (0.5, 1480), (1, 640)], FADES, [(0, "e"), (0.3, "a"), (1, "o")], rough=0.7, breath=0.3, growl=(60, 0.4), soft=8, drive=2.4, take=8)), (0, 0.45, chest(0.36, 280, 37))]),
        "hard_2": say(0.42, [(0, 1700), (0.12, 2700), (0.45, 2300), (1, 1150)], FADES, [(0, "i"), (0.5, "e"), (1, "a")], rough=0.45, breath=0.25, growl=(80, 0.3), soft=9, drive=2, take=9),
        "out": outdoors(say(1.4, [(0, 1500), (0.05, 2850), (0.30, 2650), (0.65, 1900), (1, 950)], FADES, [(0, "i"), (0.4, "e"), (1, "a")], rough=[(0, 0.6), (0.2, 0.32), (1, 0.6)], breath=0.22, growl=(72, 0.38), soft=9, drive=2, take=10), 0.32, 0.5),
        "dizzy": say(1.05, [(0, 620), (0.2, 800), (0.45, 560), (0.7, 760), (1, 470)], [(0, 0), (0.18, 0.9), (0.45, 0.4), (0.68, 0.9), (1, 0)], [(0, "u"), (0.25, "o"), (0.45, "u"), (0.7, "o"), (1, "m")], rough=0.4, breath=0.2, growl=(13, 0.8), soft=10, shake=(4, 0.05), take=11),
        "gesture": together([(0, 0.8, call(0.20, [(0, 130), (0.3, 150), (1, 105)], PUNCH, [(0, "m"), (0.5, "r"), (1, "m")], size=1.25, rough=0.5, breath=0.25, soft=8.5, drive=1.8, take=12)),
            (0.30, 0.5, click(2300, take=12)), (0.31, 1, say(0.20, [(0, 1000), (0.22, 1650), (0.6, 1400), (1, 800)], PUNCH, [(0, "e"), (1, "a")], rough=0.55, breath=0.25, growl=(70, 0.35), soft=8.5, drive=2, take=13))]),
        "win": outdoors(together([
            (0, 0.8, say(0.24, [(0, 1300), (0.25, 2300), (1, 1500)], PUNCH, [(0, "i"), (1, "e")], rough=0.4, breath=0.22, growl=(76, 0.3), soft=9, drive=2, take=14)),
            (0.30, 1, say(1.0, [(0, 1500), (0.08, 2750), (0.45, 2550), (0.75, 2050), (1, 1250)], [(0, 0), (0.05, 1), (0.5, 0.9), (1, 0)], [(0, "i"), (0.4, "e"), (1, "a")], rough=0.36, breath=0.2, growl=(76, 0.35), soft=8.8, drive=2.2, take=15)),
            (0.30, 0.4, chest(0.7, 290, 38))]), 0.25, 0.4),
    }


def yuzu():
    """A capybara, and a ninja: next to nothing. A hiss through the bandage, a chirp, a short cry when it counts, a whistle when it hurts."""
    def say(length, hz, loud, mouth, **kw):
        return call(length, hz, loud, mouth, size=0.62, **kw)

    def chirp(length, a, b, c, take, breath=0.12):
        return say(length, [(0, a), (0.45, b), (1, c)], SWELL, [(0, "u"), (0.5, "i"), (1, "i")], breath=breath, rough=0.03, soft=15, drive=1.1, take=take)

    clucks = [(i * 0.072 + (0.02 if i > 3 else 0), 0.6 + 0.08 * i, say(0.050, [(0, 260 + 14 * i), (0.4, 420 + 20 * i), (1, 240)], SHARP, [(0, "u"), (0.5, "o"), (1, "m")], rough=0.25, breath=0.15, soft=9, take=40 + i)) for i in range(6)]
    return {
        "light_1": say(0.12, [(0, 300), (0.3, 420), (1, 260)], SHARP, [(0, "i"), (0.6, "e"), (1, "i")], rough=0.1, breath=0.96, soft=10, take=1),
        "light_2": say(0.12, [(0, 520), (0.35, 900), (1, 560)], PUNCH, [(0, "u"), (0.4, "a"), (1, "u")], rough=0.15, breath=0.5, soft=11, take=2),
        "light_3": chirp(0.09, 1500, 2100, 2500, 3, 0.25),
        "heavy_1": say(0.26, [(0, 460), (0.2, 900), (0.55, 780), (1, 430)], PUNCH, [(0, "i"), (0.2, "e"), (0.4, "a"), (1, "a")], rough=0.3, breath=0.35, soft=8, drive=2, take=4),
        "heavy_2": together([(0, 0.4, click(1500, take=5)), (0.015, 1, say(0.20, [(0, 600), (0.2, 980), (0.6, 800), (1, 380)], SHARP, [(0, "e"), (0.4, "a"), (1, "o")], rough=0.6, breath=0.45, soft=7.8, drive=2.4, take=5))]),
        "hurt_1": say(0.12, [(0, 1350), (0.3, 1900), (1, 1150)], SHARP, [(0, "i"), (1, "e")], rough=0.10, breath=0.12, soft=12, take=6),
        "hurt_2": say(0.14, [(0, 1050), (0.4, 1500), (1, 1300)], PUNCH, [(0, "u"), (0.5, "i"), (1, "e")], rough=0.18, breath=0.18, soft=11, take=7),
        "hard_1": say(0.38, [(0, 1100), (0.18, 2350), (0.5, 1850), (1, 1000)], FADES, [(0, "e"), (0.4, "i"), (1, "e")], rough=[(0, 0.35), (0.4, 0.10), (1, 0.25)], breath=0.12, soft=11, shake=(13, 0.03), drive=1.5, take=8),
        "hard_2": say(0.34, [(0, 700), (0.2, 1450), (0.55, 1150), (1, 560)], FADES, [(0, "e"), (0.4, "a"), (1, "o")], rough=0.45, breath=0.25, soft=8.5, drive=2, take=9),
        "out": outdoors(say(1.2, [(0, 1200), (0.07, 2500), (0.35, 2250), (0.7, 1500), (1, 700)], FADES, [(0, "e"), (0.3, "i"), (0.7, "e"), (1, "u")], rough=[(0, 0.35), (0.2, 0.08), (1, 0.2)], breath=0.1, soft=11, shake=(9.5, 0.04), take=10), 0.3, 0.45),
        "dizzy": together([(i * 0.26, 1 - 0.13 * i, chirp(0.21, 1250 - 60 * i, 1750 - 110 * i, 1150 - 80 * i, 20 + i)) for i in range(4)]),
        "gesture": together(clucks + [(0.56, 0.8, chirp(0.11, 1300, 1700, 2300, 12))]),
        "win": together([
            (0, 1, say(0.62, [(0, 88), (0.4, 104), (1, 84)], SWELL, [(0, "m"), (0.4, "u"), (0.7, "u"), (1, "m")], rough=0.3, breath=0.2, growl=(23, 0.85), soft=6.5, drive=1.6, take=13)),
            (0.68, 0.75, chirp(0.14, 1250, 1500, 2350, 14))]),
    }


def bruno():
    """A bull, and a showman. Everything comes from the bottom of a very large chest, and there is a lot of it."""
    def say(length, hz, loud, mouth, **kw):
        return call(length, hz, loud, mouth, size=1.62, **kw)

    def nostrils(length, take):
        return call(length, 80, SHARP, [(0, "u"), (0.5, "e"), (1, "e")], size=1.0, rough=0.2, breath=1.0, growl=(30, 0.5), soft=9, take=take)

    return {
        "light_1": say(0.18, [(0, 112), (0.3, 165), (1, 98)], PUNCH, [(0, "m"), (0.3, "a"), (1, "o")], rough=0.45, breath=0.3, soft=8, drive=2, take=1),
        "light_2": together([(0, 0.8, nostrils(0.15, 2)), (0.03, 0.9, say(0.16, [(0, 95), (0.3, 125), (1, 85)], PUNCH, [(0, "m"), (0.5, "r"), (1, "m")], rough=0.5, breath=0.2, soft=8.5, take=2))]),
        "light_3": say(0.20, [(0, 130), (0.25, 195), (1, 115)], SHARP, [(0, "o"), (0.3, "a"), (1, "o")], rough=0.35, breath=0.4, soft=8, drive=2, take=3),
        "heavy_1": say(0.58, [(0, 100), (0.22, 235), (0.6, 215), (1, 105)], [(0, 0), (0.15, 0.7), (0.32, 1), (0.7, 0.85), (1, 0)], [(0, "m"), (0.16, "r"), (0.34, "a"), (0.72, "a"), (1, "o")], rough=0.65, breath=0.22, growl=(27, 0.42), soft=6.4, drive=3.4, take=4),
        "heavy_2": say(0.46, [(0, 150), (0.18, 290), (0.55, 240), (1, 110)], HELD, [(0, "o"), (0.25, "a"), (0.7, "a"), (1, "r")], rough=0.75, breath=0.28, growl=(33, 0.45), soft=6.4, drive=3.4, take=5),
        "hurt_1": say(0.21, [(0, 170), (0.2, 210), (1, 115)], SHARP, [(0, "e"), (0.35, "r"), (1, "m")], rough=0.5, breath=0.25, soft=8, drive=2, take=6),
        "hurt_2": together([(0, 1, say(0.20, [(0, 135), (0.25, 165), (1, 92)], PUNCH, [(0, "o"), (0.4, "o"), (1, "m")], rough=0.45, breath=0.25, soft=8, drive=2, take=7)), (0.12, 0.5, nostrils(0.13, 7))]),
        "hard_1": say(0.52, [(0, 190), (0.15, 380), (0.5, 300), (1, 135)], FADES, [(0, "m"), (0.12, "a"), (0.6, "a"), (1, "o")], rough=0.5, breath=0.2, soft=7, shake=(7, 0.03), drive=2.8, take=8),
        "hard_2": say(0.42, [(0, 160), (0.15, 270), (0.5, 205), (1, 100)], FADES, [(0, "o"), (0.3, "a"), (0.6, "o"), (1, "u")], rough=0.65, breath=0.3, growl=(29, 0.35), soft=6.8, drive=2.8, take=9),
        "out": outdoors(say(1.6, [(0, 170), (0.08, 330), (0.35, 305), (0.7, 205), (1, 88)], [(0, 0), (0.05, 0.9), (0.35, 1), (0.7, 0.6), (1, 0)], [(0, "m"), (0.08, "u"), (0.3, "o"), (0.6, "o"), (1, "u")], rough=[(0, 0.4), (0.2, 0.2), (1, 0.4)], breath=0.12, soft=7, shake=(5, 0.022), drive=2.4, take=10), 0.3, 0.55),
        "dizzy": say(1.2, [(0, 120), (0.2, 165), (0.45, 105), (0.7, 150), (1, 80)], [(0, 0), (0.18, 0.9), (0.45, 0.45), (0.68, 0.95), (1, 0)], [(0, "m"), (0.22, "u"), (0.45, "m"), (0.7, "o"), (1, "m")], rough=0.3, breath=0.15, soft=8, shake=(3.5, 0.06), take=11),
        "gesture": together([(0, 1, say(0.66, [(0, 105), (0.2, 225), (0.65, 205), (1, 105)], HELD, [(0, "m"), (0.14, "r"), (0.3, "a"), (0.75, "a"), (1, "o")], rough=0.6, breath=0.2, growl=(26, 0.42), soft=6.4, drive=3.4, take=12)), (0.70, 0.45, nostrils(0.20, 12))]),
        "win": outdoors(say(1.35, [(0, 110), (0.12, 250), (0.45, 275), (0.75, 235), (1, 105)], [(0, 0), (0.10, 0.9), (0.5, 1), (0.8, 0.8), (1, 0)], [(0, "m"), (0.10, "u"), (0.22, "o"), (0.42, "a"), (0.85, "a"), (1, "o")], rough=[(0, 0.4), (0.4, 0.55), (1, 0.7)], breath=0.18, growl=(25, 0.32), soft=6.4, shake=(5, 0.02), drive=3.2, take=13), 0.25, 0.45),
    }


ALL = {"flak": flak, "halvard": halvard, "talon": talon, "yuzu": yuzu, "bruno": bruno}
