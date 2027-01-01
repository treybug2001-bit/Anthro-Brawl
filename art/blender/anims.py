"""Every animation clip, written as poses over time. Lengths are in 60 fps frames.

Clips are baked per character, so each gets its own stance and timing. Pose
fields are described in rig.py (STAND)."""
import math
from types import SimpleNamespace
import clear
from follow import alive
from rig import flow, keys, make_clip, tween, ease

TAU = 2 * math.pi


def both_sides(**kw):
    """Same value for left and right: both_sides(hand=(..)) sets hand.L and hand.R."""
    return {k + s: x for k, x in kw.items() for s in (".L", ".R")}


def turned(n, first, last, degrees):
    """How far a swing has come round by frame n: slowly at first, and at full speed when it lets go."""
    u = max(0.0, min(1.0, (n - first) / (last - first)))
    slow = 0.30
    return degrees * (u * u / (2 * slow) if u < slow else u - slow / 2) / (1 - slow / 2)


def gait(u, stride, lift, duty, heel=-14, push=48):
    """Foot path for one leg. u is its place in the cycle, 0 at touchdown."""
    u %= 1.0
    if u < duty:
        t = u / duty
        return (stride * (1 - 2 * t), 0.0, 0.06 * max(0, t - 0.7) / 0.3), heel * (1 - min(t * 4, 1)) + push * max(0, (t - 0.62) / 0.38)
    t = (u - duty) / (1 - duty)
    x = -stride + 2 * stride * ease(t)
    return (x, 0.0, 0.06 * (1 - t) + lift * math.sin(math.pi * t) ** 0.9), push * (1 - t) ** 1.5 + heel * t


STYLE = {
    "Flak": {
        # A deep kung-fu stance: the weight sits on the bent rear leg, the front leg is stretched out long.
        # The open front hand measures the distance, the other fist waits at the chest.
        "idle": {"hip": (-0.25, 0, -0.47), "hips": (-4, -52, 0), "spine": (-6, -12, 0), "head": (4, -6, 0), "neck_limit": 1,
                 "hand.L": (0.94, 0.02, 0.12), "aim.L": 1, "arm.L": 1.12, "pole.L": (0, 0.3, -1), "point.L": (0.42, 0, 0.90), "thumb.L": (-0.75, -0.56, 0.28),
                 "hand.R": (0.44, 0.14, -0.02), "pole.R": (-0.3, 0.55, -1), "thumb.R": (-0.4, 0.2, 0.8),
                 "foot.L": (0.86, 0.10, 0), "leg.L": 1.12, "turn.L": 10, "foot.R": (-0.46, 0.22, 0), "turn.R": 56, "knee.L": (1, 0.5, 0.2), "knee.R": (0.55, 0.84, 0), "fist.R": 1, "tail": (14, 0, 0)},
        # What his attacks are built on.
        "base": {"hip": (0, 0, -0.10), "hips": (4, -14, 0), "spine": (12, 14, 0), "head": (2, -6, 0),
                 "hand.L": (0.62, 0.02, -0.22), "hand.R": (0.42, 0.22, -0.42), "wrist.L": (-20, 0, 0), "wrist.R": (-15, 0, 0),
                 "foot.L": (0.24, 0.16, 0), "foot.R": (-0.30, 0.14, 0), "tail": (10, 0, 0)},
        "bob": 0.030, "idle_frames": 160, "bobs": 2, "sway": 0.024, "wind": 1.4, "lean": 34, "walk_lean": 4,
        "run_arm": 0.75, "run_frames": 18, "stride": 1.06, "run_lift": 0.60, "walk_frames": 32,
        "sword": False, "flip": "front", "wing": (0, 0, 0),
    },
    "Halvard": {
        # Tall and easy, his sword side leading and both knees soft. The blade reaches out low in front of him, the other
        # arm hangs loose behind, and his chest stays open to whoever is watching.
        "idle": {"hip": (-0.03, 0, -0.13), "hips": (0, 8, 0), "spine": (-4, -20, 0), "head": (3, -2, 0), "neck_limit": 1,
                 "hand.L": (-0.20, 0.36, -0.82), "pole.L": (-0.8, 0.6, 0), "hand.R": (0.40, 0.24, -0.80), "pole.R": (-0.8, 0.6, 0),
                 "foot.L": (-0.38, 0.18, 0), "foot.R": (0.34, 0.12, 0), "knee.L": (1, 0.45, 0), "knee.R": (1, 0.2, 0)},
        "bob": 0.024, "idle_frames": 192, "bobs": 2, "sway": 0.026, "wind": 2.6, "lean": 28, "walk_lean": 3,
        "run_arm": 0.62, "run_frames": 22, "stride": 0.96, "run_lift": 0.44, "walk_frames": 38,
        "sword": True, "flip": "spin", "wing": (0, 0, 0),
    },
    "Talon": {
        "idle": {"hip": (0, 0, -0.06), "hips": (0, -16, 0), "spine": (-3, 6, 0), "head": (3, -4, 0),
                 "hand.L": (0.30, 0.46, -0.66), "hand.R": (0.20, 0.50, -0.70), "pole.L": (-0.6, 0.8, 0), "pole.R": (-0.6, 0.8, 0),
                 "foot.L": (0.20, 0.24, 0), "foot.R": (-0.20, 0.24, 0), "wing": (0, 0, 3)},
        "bob": 0.024, "idle_frames": 208, "bobs": 2, "sway": 0.022, "wind": 2.4, "lean": 26, "walk_lean": 0,
        "run_arm": 0.80, "run_frames": 20, "stride": 0.92, "run_lift": 0.46, "walk_frames": 40,
        "sword": False, "flip": "wings", "wing": (0, 0, 10),
    },
    "Yuzu": {
        # Low and wide, one flat hand up in front of him, the claws held back and down behind.
        "idle": {"hip": (-0.02, 0, -0.27), "hips": (12, -44, 0), "spine": (12, -4, 0), "head": (4, -2, 0), "neck_limit": 1,
                 "hand.L": (0.74, 0.02, -0.06), "aim.L": 1, "pole.L": (-0.1, 0.4, -1), "thumb.L": (-1, 0, 0.3),
                 "hand.R": (-0.86, 0.36, -0.28), "aim.R": 1, "arm.R": 1.04, "pole.R": (-0.3, 0.7, 0.6), "thumb.R": (0, 0.2, 1),
                 "foot.L": (0.46, 0.16, 0), "foot.R": (-0.44, 0.18, 0), "knee.L": (1, 0.35, 0), "knee.R": (1, 0.55, 0)},
        "bob": 0.034, "idle_frames": 144, "bobs": 2, "sway": 0.040, "wind": 3.6, "lean": 40, "walk_lean": 10,
        "run_arm": 0.75, "run_frames": 16, "stride": 0.96, "run_lift": 0.50, "walk_frames": 30,
        "sword": False, "flip": "front", "wing": (0, 0, 0),
    },
    "Bruno": {
        # As wrestlers circle each other: feet far apart, shoulders forward, both great hands open and out in front.
        "idle": {"hip": (-0.04, 0, -0.20), "hips": (10, -30, 0), "spine": (16, 2, 0), "head": (6, -4, 0), "neck_limit": 1,
                 "hand.L": (0.80, 0.02, -0.04), "aim.L": 1, "pole.L": (-0.2, 0.7, -0.8), "point.L": (0.62, -0.20, 0.52), "thumb.L": (-0.3, -0.8, 0.5),
                 "hand.R": (0.50, 0.36, -0.22), "aim.R": 1, "pole.R": (-0.5, 0.8, -0.5), "point.R": (0.66, -0.25, 0.40), "thumb.R": (-0.3, -0.8, 0.5),
                 "foot.L": (0.46, 0.20, 0), "foot.R": (-0.48, 0.24, 0), "knee.L": (1, 0.40, 0), "knee.R": (1, 0.55, 0), "tail": (6, 0, 0)},
        "bob": 0.032, "idle_frames": 224, "bobs": 2, "sway": 0.045, "wind": 4.0, "lean": 40, "walk_lean": 6,
        "run_arm": 0.70, "run_frames": 24, "stride": 0.86, "run_lift": 0.32, "walk_frames": 46,
        "sword": False, "flip": "front", "wing": (0, 0, 0),
    },
    "Trotter": {
        # Light on his big feet: knees soft, both fists up in front of the coat, and a small bounce in all of it. He looks half toward whoever is watching.
        "idle": {"hip": (-0.02, 0, -0.17), "hips": (6, -36, 0), "spine": (6, -4, 0), "head": (2, -16, 0), "neck_limit": 1,
                 "hand.L": (0.74, 0.47, -0.20), "pole.L": (-0.4, 1.0, -0.25), "thumb.L": (-0.2, 0, 1), "hand.R": (0.56, 0.42, -0.30), "pole.R": (-0.6, 0.9, -0.4), "thumb.R": (-0.2, 0, 1),
                 "foot.L": (0.46, 0.18, 0), "turn.L": 8, "foot.R": (-0.44, 0.24, 0), "turn.R": 30, "knee.L": (1, 0.35, 0), "knee.R": (1, 0.6, 0), "fist.L": 1, "fist.R": 1},
        "bob": 0.050, "idle_frames": 128, "bobs": 2, "sway": 0.040, "wind": 3.0, "lean": 30, "walk_lean": 2,
        "run_arm": 0.80, "run_frames": 12, "stride": 1.00, "run_lift": 0.52, "walk_frames": 20,
        "sword": False, "flip": "front", "wing": (0, 0, 0),
    },
    "Magnus": {
        # The ring is his. Chest out, chin up, one clawed hand held out to whoever is next, and the whip hanging from the other as if he had all evening.
        "idle": {"hip": (-0.02, 0, -0.10), "hips": (0, -36, 0), "spine": (-6, -2, 0), "head": (5, -6, 0), "neck_limit": 1,
                 "hand.L": (0.72, 0.20, -0.12), "aim.L": 1, "pole.L": (-0.3, 0.9, -0.7), "point.L": (0.60, -0.10, 0.46), "thumb.L": (-0.3, -0.8, 0.5),
                 "hand.R": (-0.14, 0.50, -0.76), "pole.R": (-0.7, 0.9, 0), "thumb.R": (0.9, 0.2, -0.3),
                 "foot.L": (0.40, 0.20, 0), "turn.L": 8, "foot.R": (-0.40, 0.24, 0), "turn.R": 30, "knee.L": (1, 0.3, 0), "knee.R": (1, 0.55, 0), "tail": (8, 0, 0)},
        "bob": 0.026, "idle_frames": 240, "bobs": 2, "sway": 0.032, "wind": 3.0, "lean": 32, "walk_lean": 0,
        "run_arm": 0.66, "run_frames": 24, "stride": 0.98, "run_lift": 0.40, "walk_frames": 50,
        "sword": False, "flip": "front", "wing": (0, 0, 0),
    },
}


def clips(name, m):
    """{clip: (frames, pose function of 0..1, frames between keys if not 2)}"""
    return alive(name, written(name, m))


def written(name, m):
    """The same as they are written below, before the attacks get their follow-through."""
    st = STYLE[name]
    sword = st["sword"]
    big = name == "Talon"
    ninja = name == "Yuzu"
    pilot = name == "Flak"
    bull = name == "Bruno"
    doc = name == "Trotter"
    lion = name == "Magnus"
    idle0 = st["idle"]
    base0 = st.get("base", idle0)
    W = st["wing"]

    def mod(base, **kw):
        out = dict(base)
        out.update({k.replace("_L", ".L").replace("_R", ".R"): x for k, x in kw.items()})
        return out

    def idle(t):
        """Two breaths to a round. In between his weight goes from one foot to the other and back, so that no breath looks like the one before."""
        b = math.sin(TAU * st["bobs"] * t)
        c = math.sin(TAU * st["bobs"] * t - 0.9)
        w, w2 = math.sin(TAU * t), math.sin(TAU * t - 0.8)
        p = dict(idle0)
        h, q, s, n = idle0["hip"], idle0["hips"], idle0["spine"], idle0["head"]
        p["hip"] = (h[0] + st["sway"] * w, h[1] + 0.5 * st["sway"] * w, h[2] + st["bob"] * b - 0.006 * w * w)
        p["hips"] = (q[0], q[1] + st["wind"] * w, q[2])
        p["spine"] = (s[0] - 3.0 * c, s[1] - 1.4 * st["wind"] * w2, s[2])
        p["head"] = (n[0] + 1.6 * c, n[1], n[2])
        for side, k in (("hand.L", 1), ("hand.R", -1)):
            x = idle0[side]
            p[side] = (x[0] + (0.012 if sword else 0.022) * k * w2, x[1] + 0.02 * c, x[2] + (0.012 if sword else 0.045) * c + (0.0 if sword else 0.020) * k * w)
        if pilot:
            # The open hand draws a slow circle in front of whoever comes closer.
            x = idle0["hand.L"]
            p["hand.L"] = (x[0] + 0.03 * math.cos(TAU * t), x[1], x[2] + 0.07 * w)
        if big:
            # A bird looks here, and then there. Nothing in between.
            look = ease(min(1, max(0, (t - 0.30) / 0.05))) - 1.7 * ease(min(1, max(0, (t - 0.56) / 0.05))) + 0.7 * ease(min(1, max(0, (t - 0.86) / 0.06)))
            shrug = math.sin(math.pi * min(1, max(0, (t - 0.60) / 0.16))) ** 2
            p["head"] = (n[0] + 1.6 * c, n[1] - 13 * look, n[2] + 4 * look)
            p["wing"] = (0, 0, 3 + 1.5 * c + 13 * shrug)
        if bull:
            # Circles with his hands, one coming up as the other goes down.
            x, y = idle0["hand.L"], idle0["hand.R"]
            p["hand.L"] = (x[0] + 0.05 * math.cos(TAU * t), x[1] + 0.02 * c, x[2] + 0.09 * w)
            p["hand.R"] = (y[0] - 0.05 * math.cos(TAU * t), y[1] + 0.02 * c, y[2] - 0.09 * w)
        if doc:
            # Up on his toes with every bounce, one heel and then the other.
            p["toe.L"], p["toe.R"] = 7 * max(0.0, b) * (1 + w) / 2, 5 + 9 * max(0.0, b) * (1 - w) / 2
        p["tail"] = (idle0.get("tail", (0, 0, 0))[0] + 4 * c, 16 * math.sin(TAU * t * 4), 0)
        return p

    def walk(t):
        fl, tl = gait(t, 0.46, 0.17, 0.60, -16, 34)
        fr, tr = gait(t + 0.5, 0.46, 0.17, 0.60, -16, 34)
        sw = math.cos(TAU * t)
        p = {"hip": (0.02, 0, -0.045 + 0.028 * math.cos(2 * TAU * t + 0.8)), "hips": (st["walk_lean"], -8 * sw, 0),
             "spine": (3, 16 * sw, 0), "head": (0, 0, 0),
             "foot.L": (fl[0], 0.04, fl[2]), "foot.R": (fr[0], 0.04, fr[2]), "toe.L": tl, "toe.R": tr,
             "hand.L": (0.10 - 0.42 * sw, 0.28, -0.82 + 0.10 * abs(sw)), "hand.R": (0.10 + 0.42 * sw, 0.28, -0.82 + 0.10 * abs(sw)),
             "tail": (0, 14 * sw, 0), "wing": (0, 0, 3)}
        if sword:
            # The blade stays out in front of him while the other arm swings.
            p["hand.R"], p["pole.R"] = (0.36 + 0.06 * sw, 0.26, -0.80), (-0.8, 0.6, 0)
            p["hips"], p["spine"] = (2, 6 - 7 * sw, 0), (-3, -14 + 10 * sw, 0)
            p["hip"] = (0.02, 0, -0.085 + 0.028 * math.cos(2 * TAU * t + 0.8))
        if big:
            p.update({"hand.L": (0.12 - 0.40 * sw, 0.44, -0.72), "hand.R": (0.12 + 0.40 * sw, 0.44, -0.72)})
        if ninja:
            # Stalks: knees bent, the guard hand up, the claws trailing.
            p.update({"hip": (0.02, 0, -0.17 + 0.024 * math.cos(2 * TAU * t + 0.8)), "hips": (14, -26 - 7 * sw, 0), "spine": (12, 10 * sw, 0), "head": (4, 0, 0)})
            p.update({k: idle0[k] for k in ("aim.L", "aim.R", "pole.L", "pole.R", "thumb.L", "thumb.R", "neck_limit")})
            p["hand.L"], p["hand.R"] = (0.72 - 0.05 * sw, 0.02, -0.10 + 0.03 * sw), (-0.82 + 0.06 * sw, 0.36, -0.35)
        if pilot:
            # Steps with the guard up, sunk into his knees and never crossing his feet for long.
            p.update({k: x for k, x in idle0.items() if k[:4] in ("aim.", "arm.", "pole", "thum", "poin", "fist", "neck")})
            # The front foot stays the front one: it reaches out, the rear one is pulled after it.
            fl, tl = gait(t, 0.36, 0.13, 0.62, -12, 20)
            fr, tr = gait(t + 0.45, 0.36, 0.11, 0.62, -4, 34)
            p.update({"hip": (-0.04, 0, -0.29 + 0.035 * math.cos(2 * TAU * t + 0.8)), "hips": (3, -42 - 7 * sw, 0), "spine": (0, -10 + 12 * sw, 0), "head": (4, -4, 0),
                      "foot.L": (0.30 + fl[0], 0.10, fl[2]), "foot.R": (-0.32 + fr[0], 0.14, fr[2]), "toe.L": tl, "toe.R": tr, "knee.L": (1, 0.4, 0), "knee.R": (0.6, 1, 0),
                      "hand.L": (0.90 - 0.07 * sw, 0.02, 0.10 + 0.03 * sw), "hand.R": (0.43 + 0.06 * sw, 0.16, -0.04 - 0.04 * sw)})
        if bull:
            # Rolls from one foot to the other like a man who has all evening, shoulders swinging and arms held wide.
            p.update({"hip": (0.0, 0.05 * math.sin(TAU * t + 0.6), -0.12 + 0.035 * math.cos(2 * TAU * t + 0.8)), "hips": (6, -14 * sw, 5 * math.sin(TAU * t + 0.6)), "spine": (12, 26 * sw, -7 * math.sin(TAU * t + 0.6)), "head": (4, 0, 0), "neck_limit": 1,
                      "foot.L": (fl[0], 0.16, fl[2]), "foot.R": (fr[0], 0.16, fr[2]), "tail": (4, 18 * sw, 0),
                      "hand.L": (0.16 - 0.44 * sw, 0.52, -0.62), "hand.R": (0.16 + 0.44 * sw, 0.52, -0.62), "pole.L": (-0.7, 0.8, 0.0), "pole.R": (-0.7, 0.8, 0.0)})
        if doc:
            # On his rounds: belly first, arms swinging, a spring in both knees.
            p.update({"hip": (0.02, 0.03 * math.sin(TAU * t + 0.6), -0.09 + 0.060 * math.cos(2 * TAU * t + 0.8)), "hips": (-3, -12 - 10 * sw, 4 * math.sin(TAU * t + 0.6)), "spine": (-2, 18 * sw, -5 * math.sin(TAU * t + 0.6)), "head": (2, -12, 3 * math.sin(TAU * t)), "neck_limit": 1,
                      "foot.L": (fl[0] * 1.15, 0.10, fl[2] * 1.3), "foot.R": (fr[0] * 1.15, 0.10, fr[2] * 1.3), "fist.L": 1, "fist.R": 1,
                      "hand.L": (0.22 - 0.58 * sw, 0.50, -0.60 + 0.12 * abs(sw)), "hand.R": (0.22 + 0.58 * sw, 0.50, -0.60 + 0.12 * abs(sw)), "pole.L": (-0.8, 0.7, 0.0), "pole.R": (-0.8, 0.7, 0.0)})
        if lion:
            # Parades: long slow steps, shoulders rolling, the free arm swinging wide and the whip hand hardly at all.
            p.update({"hip": (0.0, 0.04 * math.sin(TAU * t + 0.6), -0.08 + 0.034 * math.cos(2 * TAU * t + 0.8)), "hips": (-2, -16 - 12 * sw, 4 * math.sin(TAU * t + 0.6)), "spine": (-5, 22 * sw, -5 * math.sin(TAU * t + 0.6)), "head": (5, -6, 0), "neck_limit": 1,
                      "foot.L": (fl[0], 0.14, fl[2]), "foot.R": (fr[0], 0.14, fr[2]), "tail": (8, 18 * sw, 0),
                      "hand.L": (0.16 - 0.48 * sw, 0.48, -0.68 + 0.08 * abs(sw)), "hand.R": (-0.02 + 0.22 * sw, 0.52, -0.76), "pole.L": (-0.7, 0.8, 0.0), "pole.R": (-0.7, 0.9, 0.0), "thumb.R": (0.9, 0.2, -0.3)})
        return p

    # How a running swordsman carries his arms, aimed in the world.
    trail = {"head": (10, 0, 0), "aim.L": 1, "aim.R": 1, "hand.R": (-0.74, 0.24, 0.36), "hand.L": (0.40, -0.12, -0.16), "pole.L": (-0.5, 0.8, -0.4), "pole.R": (0.1, 0.3, 1)}
    # A running ninja: bent low, both arms streaming out behind him.
    stream = {"head": (6, 0, 0), "neck_limit": 1, "aim.L": 1, "aim.R": 1, "hand.L": (-0.90, 0.30, 0.16), "hand.R": (-0.92, 0.32, 0.02), "pole.L": (0, 0.6, 0.6), "pole.R": (0, 0.6, 0.6), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}

    def sprint(t):
        """Every stride drives through the stance again: one arm thrust out ahead, the other drawn back to
        the ribs, one leg stretched out long behind and the other knee high. The left hand stays open, the
        right one a fist, and the whole trunk winds from one side to the other."""
        a, d = st["stride"], 0.32
        fl, tl = gait(t, a, st["run_lift"], d, -8, 66)
        fr, tr = gait(t + 0.5, a, st["run_lift"], d, -8, 66)
        sw = math.cos(TAU * (t - 0.05))
        # Held a little at each end, so a stride reads as a strike and not as a swing.
        hit = math.copysign(abs(sw) ** 0.62, sw)
        ahead, back = lambda k: (1 + k) / 2, lambda k: (1 - k) / 2

        def arm(k):
            u, w = ahead(k), back(k)
            lift = math.sin(math.pi * u)
            return (0.98 * u - 0.38 * w, -0.06 * u + 0.36 * w, 0.02 * u - 0.36 * w - 0.10 * lift)
        return {"hip": (-0.02, 0, -0.17 + 0.085 * math.cos(2 * TAU * (t - 0.40))), "hips": (26, -10 - 20 * hit, 0), "spine": (18, -10 + 44 * hit, 0), "head": (4, -4, 0), "neck_limit": 1,
                "foot.L": (fl[0] - 0.06, -0.04, fl[2]), "foot.R": (fr[0] - 0.06, -0.04, fr[2]), "toe.L": tl, "toe.R": tr,
                "hand.L": arm(-hit), "hand.R": arm(hit), "aim.L": 1, "aim.R": 1, "arm.L": 1 + 0.10 * ahead(-hit), "arm.R": 1 + 0.10 * ahead(hit),
                "pole.L": (-0.7, 0.4, -0.6), "pole.R": (-0.7, 0.4, -0.6), "point.L": (0.80 * ahead(-hit), 0, 0.55 * ahead(-hit)), "thumb.L": (-0.4, -0.5, 0.7), "thumb.R": (0, -0.3, 1),
                "fist.R": 1, "tail": (-24, 14 * sw, 0)}

    def run(t):
        if pilot:
            return sprint(t)
        a, d = st["stride"], 0.34
        fl, tl = gait(t, a, st["run_lift"], d, -6, 62)
        fr, tr = gait(t + 0.5, a, st["run_lift"], d, -6, 62)
        sw = math.cos(TAU * (t - 0.06))
        k = st["run_arm"]
        p = {"hip": (0.06, 0, -0.10 + 0.065 * math.cos(2 * TAU * (t - 0.40))), "hips": (st["lean"] * 0.55, -14 * sw, 0),
             "spine": (st["lean"] * 0.6, 26 * sw, 0), "head": (6, 0, 0),
             "foot.L": (fl[0] - 0.10, -0.05, fl[2]), "foot.R": (fr[0] - 0.10, -0.05, fr[2]), "toe.L": tl, "toe.R": tr,
             "hand.L": (0.18 - k * sw, 0.16, -0.38 - 0.16 * sw), "hand.R": (0.18 + k * sw, 0.16, -0.38 + 0.16 * sw),
             "tail": (-26, 8 * sw, 0), "wing": W}
        if sword:
            # Chest almost level with the ground, sword arm thrown up and back, the other tucked under his chin.
            p.update(trail)
            p.update({"hip": (-0.14, 0, -0.20 + 0.05 * math.cos(2 * TAU * (t - 0.40))), "hips": (54, -6 * sw, 0), "spine": (32, 10 * sw, 0),
                      "hand.R": (-0.74, 0.24, 0.36 + 0.05 * sw), "hand.L": (0.40 + 0.05 * sw, -0.12, -0.16)})
        if ninja:
            p.update(stream)
            p.update({"hip": (-0.10, 0, -0.22 + 0.05 * math.cos(2 * TAU * (t - 0.40))), "hips": (40, -6 * sw, 0), "spine": (22, 8 * sw, 0),
                      "hand.L": (-0.90, 0.30, 0.16 + 0.05 * sw), "hand.R": (-0.92, 0.32, 0.02 - 0.05 * sw)})
        if bull:
            # A bull's charge: bent right over, horns first, both fists working like pistons.
            p.update({"hip": (-0.14, 0, -0.20 + 0.075 * math.cos(2 * TAU * (t - 0.40))), "hips": (36, -13 * sw, 0), "spine": (30, 26 * sw, 0), "head": (30, 0, 0), "neck_limit": 1,
                      "foot.L": (fl[0] - 0.10, 0.04, fl[2]), "foot.R": (fr[0] - 0.10, 0.04, fr[2]), "tail": (-34, 10 * sw, 0),
                      "hand.L": (0.14 - 0.62 * sw, 0.40, -0.40 - 0.20 * sw), "hand.R": (0.14 + 0.62 * sw, 0.40, -0.40 + 0.20 * sw), "pole.L": (-0.8, 0.7, 0.1), "pole.R": (-0.8, 0.7, 0.1), "fist.L": 1, "fist.R": 1})
        if doc:
            # An emergency. Short legs whirling, elbows bent, and the fists going up past his ears.
            p.update({"hip": (0.0, 0, -0.10 + 0.085 * math.cos(2 * TAU * (t - 0.40))), "hips": (20, -8 - 16 * sw, 0), "spine": (12, 30 * sw, 0), "head": (6, -8, 4 * sw), "neck_limit": 1,
                      "foot.L": (fl[0] - 0.08, 0.02, fl[2]), "foot.R": (fr[0] - 0.08, 0.02, fr[2]), "fist.L": 1, "fist.R": 1,
                      "hand.L": (0.24 - 0.62 * sw, 0.46, -0.26 - 0.34 * sw), "hand.R": (0.24 + 0.62 * sw, 0.46, -0.26 + 0.34 * sw), "pole.L": (-0.8, 0.7, -0.3), "pole.R": (-0.8, 0.7, -0.3)})
        if lion:
            # No more manners: bent low, and every stride reaches for them.
            p.update({"hip": (-0.10, 0, -0.18 + 0.080 * math.cos(2 * TAU * (t - 0.40))), "hips": (34, -12 * sw, 0), "spine": (26, 24 * sw, 0), "head": (10, 0, 0), "neck_limit": 1, "foot.L": (fl[0] - 0.10, 0.02, fl[2]), "foot.R": (fr[0] - 0.10, 0.02, fr[2]), "tail": (-26, 12 * sw, 0),
                      "hand.L": (0.26 - 0.66 * sw, 0.38, -0.36 - 0.18 * sw), "hand.R": (0.02 + 0.50 * sw, 0.44, -0.44 + 0.14 * sw), "pole.L": (-0.8, 0.7, 0.1), "pole.R": (-0.8, 0.7, 0.1)})
        return p

    lunge = mod({"hip": (0.16, 0, -0.26), "hips": (st["lean"] * 0.8, -20, 0), "spine": (st["lean"] * 0.7, 24, 0), "head": (4, 0, 0),
                 "foot.L": (0.86, 0.02, 0.10), "foot.R": (-0.98, 0.02, 0.10), "toe.L": -14, "toe.R": 62,
                 "hand.L": (-0.60, 0.40, -0.42), "hand.R": (0.70, 0.10, -0.26), "tail": (-30, 0, 0), "wing": W})
    if sword:
        lunge.update(trail)
        lunge.update({"hip": (0.02, 0, -0.28), "hips": (52, -8, 0), "spine": (30, 8, 0)})
    if ninja:
        lunge.update(stream)
        lunge.update({"hip": (0.06, 0, -0.34), "hips": (44, -10, 0), "spine": (24, 6, 0)})
    if bull:
        lunge.update({"hip": (0.06, 0, -0.32), "hips": (38, -16, 0), "spine": (28, 20, 0), "head": (30, 0, 0), "neck_limit": 1, "foot.L": (0.74, 0.04, 0.10), "foot.R": (-0.92, 0.04, 0.10),
                      "hand.L": (-0.56, 0.52, -0.40), "hand.R": (0.62, 0.34, -0.36), "fist.L": 1, "fist.R": 1})
    if pilot:
        # Bursts out of the stance behind the open hand, the fist still held back.
        lunge.update({"hip": (0.16, 0, -0.30), "hips": (30, -34, 0), "spine": (18, -24, 0), "neck_limit": 1, "aim.L": 1, "aim.R": 1, "hand.L": (1.0, -0.04, 0.06), "arm.L": 1.22, "hand.R": (-0.30, 0.40, -0.22),
                      "foot.L": (0.92, 0.02, 0.12), "foot.R": (-1.10, 0.04, 0.10), "leg.R": 1.10, "pole.L": (-0.2, 0.3, -1), "pole.R": (-0.9, 0.5, -0.2), "point.L": (0.80, 0, 0.60), "thumb.L": (-0.6, -0.5, 0.5), "thumb.R": (0, -0.3, 1)})
    if doc:
        lunge.update({"hip": (0.14, 0, -0.22), "hips": (26, -18, 0), "spine": (14, 20, 0), "head": (4, -6, 0), "neck_limit": 1, "foot.L": (0.86, 0.06, 0.14), "foot.R": (-0.94, 0.06, 0.12),
                      "hand.L": (-0.52, 0.56, -0.44), "hand.R": (0.80, 0.40, 0.06), "fist.L": 1, "fist.R": 1})
    if lion:
        lunge.update({"hip": (0.06, 0, -0.30), "hips": (36, -18, 0), "spine": (24, 16, 0), "head": (10, 0, 0), "neck_limit": 1, "foot.L": (0.80, 0.04, 0.10), "foot.R": (-0.92, 0.04, 0.10), "hand.L": (0.74, 0.34, -0.16), "hand.R": (-0.56, 0.56, -0.34)})
    push = mod(lunge, hip=(0.02, 0, -0.32), foot_L=(0.30, 0.05, 0.0), foot_R=(-0.70, 0.05, 0.02), toe_R=38, toe_L=0)
    dash = flow((0, push), (0.20, lunge), (0.55, mod(lunge, hip=(0.16, 0, -0.20), foot_L=(0.34, 0.0, 0.0), toe_L=0, foot_R=(-0.62, 0, 0.44), toe_R=58)),
                (1, run(0.10)))

    brake = {"hip": (-0.24, 0, -0.27), "hips": (-20, -22, 0), "spine": (4, 20, 0), "head": (6, 0, 0),
             "foot.L": (0.62, 0.10, 0.0), "foot.R": (0.02, 0.18, 0), "toe.L": -12, "toe.R": 6,
             "hand.L": (0.62, 0.42, -0.10), "hand.R": (-0.55, 0.55, -0.30), "tail": (20, 0, 0), "wing": (0, 0, 24 if big else 0)}
    if pilot:
        # Slides to a stop in his stance, front leg braced and the palm held out.
        brake = mod(idle0, hip=(-0.42, 0, -0.46), hips=(-16, -46, 0), spine=(-2, -8, 0), foot_L=(0.76, 0.10, 0.0), foot_R=(-0.42, 0.20, 0), toe_L=-16, hand_L=(0.92, 0.02, 0.16), hand_R=(0.10, 0.42, -0.10), tail=(24, 0, 0))
    if sword:
        brake["hand.R"] = (-0.62, 0.55, 0.02)
    if doc:
        # Heels in, toes up, and both arms going round to stay on them.
        brake.update({"neck_limit": 1, "hips": (-20, -30, 0), "spine": (6, 14, 0), "head": (4, -10, 0), "foot.L": (0.66, 0.16, 0.0), "foot.R": (0.10, 0.22, 0), "toe.L": -22, "toe.R": -10, "hand.L": (0.62, 0.70, 0.10), "hand.R": (-0.30, 0.90, 0.10), "fist.L": 0, "fist.R": 0})
    skid = flow((0, mod(brake, hip=(-0.10, 0, -0.18))), (0.25, brake), (0.7, mod(brake, hip=(-0.18, 0, -0.22))), (1, idle0))
    skid_turn = flow((0, mod(brake, hip=(-0.12, 0, -0.2))), (0.35, brake), (0.6, mod(push, hips=(18, 0, 0))), (1, lunge))
    turn = flow((0, idle0), (0.5, mod(idle0, hip=(0, 0, -0.14), foot_L=(0.05, 0.12, 0.05), foot_R=(-0.05, 0.12, 0))), (1, idle0))

    low = {"hip": (-0.12, 0, -0.50), "hips": (16, -16, 0), "spine": (24, 14, 0), "head": (2, -4, 0),
           "foot.L": (0.26, 0.20, 0), "foot.R": (-0.36, 0.20, 0.05), "toe.R": 26, "knee.L": (1, 0.5, 0), "knee.R": (1, 0.55, 0),
           "hand.L": (0.62, 0.12, -0.50), "hand.R": (0.42, 0.34, -0.62), "tail": (16, 0, 0), "wing": (0, 0, 8 if big else 0)}

    low0 = dict(low)
    if pilot:
        # The same stance sunk right down onto the rear heel, chest bowed over the long front leg.
        low = mod(idle0, hip=(-0.26, 0, -0.70), hips=(20, -46, 0), spine=(34, -4, 0), head=(4, -4, 0), foot_L=(0.80, 0.12, 0), foot_R=(-0.42, 0.22, 0.05), toe_R=22,
                  hand_L=(0.88, 0.02, 0.0), hand_R=(0.40, 0.18, -0.10), tail=(20, 0, 0))
    if sword:
        # The blade level in front of him, clear of the floor.
        low.update({"hip": (-0.10, 0, -0.52), "hips": (14, 4, 0), "spine": (20, -12, 0), "foot.L": (-0.46, 0.20, 0.09), "foot.R": (0.36, 0.16, 0), "toe.L": 24, "toe.R": 0, "knee.L": (1, 0.5, 0), "knee.R": (1, 0.35, 0),
                    "hand.R": (0.72, 0.20, -0.16), "pole.R": (-0.4, 0.6, -0.6), "hand.L": (-0.42, 0.50, -0.56)})
    if bull:
        # Down on his haunches with the knuckles of one hand on the floor, like a man waiting for the bell.
        low.update({"hip": (-0.14, 0, -0.52), "hips": (30, -24, 0), "spine": (24, 4, 0), "head": (4, 0, 0), "neck_limit": 1, "foot.L": (0.40, 0.26, 0), "foot.R": (-0.42, 0.28, 0.05), "toe.R": 24, "knee.L": (1, 0.6, 0), "knee.R": (1, 0.7, 0),
                    "hand.L": (0.56, 0.04, -0.72), "aim.L": 1, "arm.L": 1.02, "pole.L": (-0.5, 0.9, 0.0), "fist.L": 1, "hand.R": (0.42, 0.50, -0.34), "aim.R": 1, "pole.R": (-0.5, 0.9, 0.1), "tail": (10, 0, 0)})
        low0 = {k: x for k, x in low.items() if k[:4] not in ("aim.", "arm.", "fist")}
        low0.update({"hand.L": (0.55, 0.40, -0.55), "hand.R": (0.42, 0.55, -0.55)})
    if doc:
        # Ducks right down behind his fists, all head and shoes.
        low.update({"hip": (-0.10, 0, -0.62), "hips": (18, -32, 0), "spine": (22, 0, 0), "head": (4, -12, 0), "neck_limit": 1, "foot.L": (0.34, 0.26, 0), "foot.R": (-0.30, 0.30, 0.04), "toe.R": 18, "knee.L": (1, 0.7, 0), "knee.R": (1, 0.45, 0), "turn.L": 16, "turn.R": 30,
                    "hand.L": (0.80, 0.26, -0.30), "hand.R": (0.62, 0.46, -0.36), "pole.L": (-0.5, 0.9, 0.0), "pole.R": (-0.5, 0.9, 0.0), "fist.L": 1, "fist.R": 1})
        low0 = {k: x for k, x in low.items() if k[:4] not in ("fist", "turn")}
    if lion:
        # A cat before it jumps.
        low.update({"hip": (-0.12, 0, -0.50), "hips": (26, -30, 0), "spine": (22, 2, 0), "head": (4, 0, 0), "neck_limit": 1, "foot.L": (0.40, 0.24, 0), "foot.R": (-0.42, 0.26, 0.05), "toe.R": 24, "knee.L": (1, 0.6, 0), "knee.R": (1, 0.7, 0), "turn.R": 20,
                    "hand.L": (0.66, 0.40, -0.40), "hand.R": (-0.10, 0.72, -0.54), "pole.L": (-0.5, 0.9, 0.0), "pole.R": (-0.6, 0.9, 0.1), "tail": (4, 0, 0)})
        low0 = {k: x for k, x in low.items() if k[:4] != "turn"}
    if ninja:
        # One palm on the floor in front, the claws spread out behind.
        low.update({"hip": (-0.10, 0, -0.56), "hips": (30, -34, 0), "spine": (22, 0, 0), "head": (0, 0, 0), "neck_limit": 1, "foot.L": (0.42, 0.22, 0), "foot.R": (-0.46, 0.22, 0.06), "toe.R": 30,
                    "hand.L": (0.83, 0.04, -0.13), "pole.L": (-0.4, 0.8, 0.2), "hand.R": (-0.58, 0.50, -0.46), "pole.R": (-0.4, 0.6, 0.6), "thumb.R": (0, 0, 1)})

    def crouch(t):
        # Breathes down there, and leans a little to where he will jump off to.
        b, c = math.sin(TAU * t), math.sin(TAU * t - 0.9)
        h, s, n = low["hip"], low["spine"], low["head"]
        p = mod(low, hip=(h[0] + 0.018 * c, 0, h[2] + 0.016 * b), spine=(s[0] - 3.4 * b, s[1] + 2 * c, 0), head=(n[0] + 2 * c, n[1], n[2]), tail=(low["tail"][0], 14 * c, 0))
        if big:
            p["wing"] = (0, 0, 8 + 3 * c)
        return p

    coil = mod(low0 if pilot or bull else low, hip=(-0.06, 0, -0.42), spine=(26, 0, 0), hand_L=(-0.62, 0.34, -0.55), hand_R=(-0.62, 0.34, -0.55), foot_L=(0.12, 0.12, 0), foot_R=(-0.14, 0.12, 0), toe_R=0)
    if sword:
        coil["hand.R"] = (0.60, 0.40, -0.02)
    if ninja:
        coil.update({"hips": (26, -20, 0), "pole.L": (-0.7, 0.6, 0.0), "pole.R": (-0.7, 0.6, 0.0)})
    if doc:
        coil.update({"hip": (-0.06, 0, -0.50), "hand.L": (-0.56, 0.66, -0.44), "hand.R": (-0.56, 0.66, -0.44), "foot.L": (0.18, 0.20, 0), "foot.R": (-0.20, 0.22, 0), "fist.L": 1, "fist.R": 1})
    jumpsquat = flow((0, mod(idle0, hip=(0, 0, -0.2))), (1, coil))
    land = flow((0, mod(coil, hip=(0, 0, -0.30), hand_L=(0.2, 0.75, -0.20), hand_R=(0.2, 0.75, -0.20))), (0.35, mod(coil, hip=(0, 0, -0.44), hand_L=(0.3, 0.6, -0.55), hand_R=(0.5, 0.5, 0.0) if sword else (0.3, 0.6, -0.55))), (1, mod(idle0, hip=(0, 0, -0.14))))
    # Heavy landing out of an aerial. Stretched to the landing lag, so an L-cancel looks quicker.
    crash = mod(low0 if pilot or bull else low, hip=(-0.06, 0, -0.60), hips=(24, -10, 0), spine=(34, 6, 0), head=(-4, 0, 0), hand_L=(0.30, 0.95, -0.10), hand_R=(-0.10, 1.0, -0.05), wing=(0, 0, 34 if big else 0))
    land_attack = flow((0, mod(crash, hip=(-0.02, 0, -0.34))), (0.18, crash), (0.45, crash), (0.75, low), (1, mod(idle0, hip=(0, 0, -0.16))))
    slide = {"hip": (-0.10, 0, -0.56), "hips": (10, -34, 0), "spine": (26, 18, 0), "head": (0, 0, 0),
             "foot.L": (0.70, 0.14, 0), "foot.R": (-0.42, 0.22, 0.10), "toe.L": -4, "toe.R": 52, "knee.R": (1, 0.6, -0.4),
             "hand.L": (0.78, 0.18, -0.34), "hand.R": (-0.52, 0.70, -0.10), "tail": (6, 0, 0), "wing": (0, 0, 30 if big else 0)}
    land_special = flow((0, slide), (0.65, mod(slide, hip=(-0.10, 0, -0.52))), (1, low))

    rise = {"hip": (0, 0, 0.02), "hips": (6, -14, 0), "spine": (-6, 6, 0), "head": (-8, 0, 0),
            "hand.L": (0.40, 0.22, 0.86), "hand.R": (-0.40, 0.42, -0.62), "foot.L": (0.22, 0.02, 0.50), "foot.R": (-0.22, 0.04, 0.02),
            "toe.L": 24, "toe.R": 66, "tail": (-24, 0, 0), "wing": (0, 0, 34 if big else 0)}
    float_ = {"hip": (0, 0, 0.0), "hips": (4, -16, 0), "spine": (6, 8, 0), "head": (6, 0, 0),
              "hand.L": (0.46, 0.66, 0.08), "hand.R": (-0.24, 0.84, 0.02), "foot.L": (0.24, 0.06, 0.38), "foot.R": (-0.28, 0.08, 0.20),
              "toe.L": 26, "toe.R": 48, "tail": (10, 0, 0), "wing": (0, 0, 44 if big else 0)}
    if sword:
        rise.update({"hand.L": (0.30, 0.50, 0.42), "hand.R": (-0.40, 0.50, -0.66)})
    if bull:
        rise.update({"neck_limit": 1, "hand.L": (0.34, 0.40, 0.80), "hand.R": (-0.30, 0.66, -0.50), "foot.L": (0.26, 0.10, 0.52), "foot.R": (-0.24, 0.12, 0.06), "fist.L": 1, "fist.R": 1})
        float_.update({"neck_limit": 1, "hips": (10, -20, 0), "spine": (12, 6, 0), "hand.L": (0.42, 0.74, -0.02), "hand.R": (-0.12, 0.90, -0.06), "foot.L": (0.28, 0.12, 0.42), "foot.R": (-0.26, 0.14, 0.24)})
    if ninja:
        rise.update({"hips": (12, -20, 0), "neck_limit": 1, "hand.L": (0.52, 0.42, 0.66), "hand.R": (-0.66, 0.40, -0.56), "foot.L": (0.30, 0.02, 0.66)})
        float_.update({"hips": (10, -30, 0), "neck_limit": 1, "hand.L": (0.62, 0.36, 0.20), "hand.R": (-0.62, 0.55, 0.16), "foot.L": (0.34, 0.06, 0.54), "foot.R": (-0.26, 0.10, 0.26)})
    if doc:
        # One fist straight up beside his ear and a knee after it.
        rise.update({"neck_limit": 1, "hips": (2, -30, 0), "spine": (-6, -8, 0), "head": (-6, -10, 0), "hand.R": (0.36, 0.72, 0.98), "arm.R": 1.25, "pole.R": (-0.2, 1, 0), "hand.L": (-0.30, 0.66, -0.62), "foot.L": (0.44, 0.10, 0.74), "foot.R": (-0.34, 0.14, 0.04), "toe.L": 14, "toe.R": 62, "fist.L": 1, "fist.R": 1})
        float_.update({"neck_limit": 1, "hips": (6, -30, 0), "spine": (8, 0, 0), "head": (6, -10, 0), "hand.L": (0.62, 0.72, 0.04), "hand.R": (0.02, 0.98, 0.06), "foot.L": (0.40, 0.18, 0.46), "foot.R": (-0.32, 0.22, 0.26), "toe.L": 18, "toe.R": 44, "fist.L": 1, "fist.R": 1})
    jump = flow((0, mod(rise, foot_L=(0, 0.04, 0.05), toe_L=60)), (0.25, rise), (1, float_))

    def fall(t):
        # The air holds his arms up, now one and now the other, and his legs feel for the floor.
        b, c = math.sin(TAU * t), math.cos(TAU * t)
        flap = 12 * b if big else 0
        turn = {"hips": (float_["hips"][0] + 2 * c, float_["hips"][1] + 3 * b, 3 * b), "spine": (float_["spine"][0] - 2 * c, float_["spine"][1] - 4 * b, -4 * b)}
        if ninja:
            return mod(float_, **turn, hand_L=(0.62, 0.36 + 0.04 * b, 0.24 + 0.10 * b), hand_R=(-0.62, 0.55, 0.20 + 0.12 * c), foot_L=(0.34 + 0.03 * c, 0.06, 0.52 + 0.05 * b), foot_R=(-0.26 - 0.04 * c, 0.10, 0.26 - 0.06 * b))
        if bull:
            return mod(float_, **turn, hand_L=(0.42 + 0.06 * c, 0.74 + 0.03 * b, 0.12 + 0.15 * b), hand_R=(-0.12 - 0.06 * c, 0.90, 0.08 - 0.15 * b), foot_L=(0.28 + 0.06 * c, 0.12, 0.40 + 0.06 * b), foot_R=(-0.26 - 0.06 * c, 0.14, 0.24 - 0.06 * b))
        if doc:
            return mod(float_, **turn, hand_L=(0.62 + 0.05 * c, 0.74 + 0.03 * b, 0.10 + 0.16 * b), hand_R=(0.02 - 0.05 * c, 0.98, 0.10 - 0.16 * b), foot_L=(0.40 + 0.08 * c, 0.18, 0.44 + 0.07 * b), foot_R=(-0.32 - 0.08 * c, 0.22, 0.26 - 0.07 * b))
        if sword:
            # An agent falls with composure, and keeps his feet together.
            return mod(float_, hand_L=(0.46, 0.66 + 0.03 * b, 0.14 + 0.14 * b), hand_R=(-0.24, 0.84, 0.10 + 0.10 * b), foot_L=(0.24, 0.06, 0.34 + 0.03 * b), foot_R=(-0.28, 0.08, 0.20 - 0.03 * b))
        return mod(float_, **turn, hand_L=(0.46 + 0.04 * c, 0.66 + 0.03 * b, 0.15 + 0.13 * b), hand_R=(-0.24 - 0.04 * c, 0.84, 0.11 - 0.13 * b), foot_L=(0.24 + 0.05 * c, 0.06, 0.34 + 0.05 * b),
                   foot_R=(-0.28 - 0.05 * c, 0.08, 0.20 - 0.05 * b), wing=(0, 0, (46 if big else 0) + flap))

    def fast_fall(t):
        b, c = math.sin(TAU * t * 2), math.cos(TAU * t * 2)
        return {"hip": (0, 0, 0.0), "hips": (-4, -10 + 3 * b, 0), "spine": (-4, -3 * b, 2 * c), "head": (16, 0, 0),
                "hand.L": (-0.16 + 0.04 * c, 0.62 + 0.05 * b, 0.70 + 0.03 * c), "hand.R": (-0.22 - 0.04 * c, 0.66 - 0.05 * b, 0.62 - 0.03 * c),
                "foot.L": (0.06 + 0.03 * b, 0.0, 0.10), "foot.R": (-0.12 - 0.03 * b, 0.0, 0.03), "toe.L": 52, "toe.R": 60, "tail": (30, 10 * b, 0), "wing": (0, 0, 16 + 4 * b if big else 0)}

    tuck = {"hip": (0, 0, 0.08), "spine": (46, 0, 0), "head": (24, 0, 0), "head_follows": True, "feet_follow": True,
            "foot.L": (0.42, 0.04, 0.62), "foot.R": (0.34, 0.06, 0.52), "toe.L": 20, "toe.R": 24,
            "hand.L": (0.66, 0.05, -0.34), "hand.R": (0.62, 0.05, -0.40), "tail": (20, 0, 0)}
    if doc:
        # There is no getting round that head: he pulls his knees up to it.
        tuck.update({"spine": (30, 0, 0), "head": (14, 0, 0), "foot.L": (0.62, 0.22, 0.86), "foot.R": (0.50, 0.24, 0.78), "knee.L": (1, 0.6, 0), "knee.R": (1, 0.6, 0), "hand.L": (0.72, 0.44, -0.44), "hand.R": (0.70, 0.46, -0.48), "fist.L": 1, "fist.R": 1})

    def air_jump(t):
        if st["flip"] == "front":
            a = ease(min(t / 0.82, 1))
            shape = math.sin(math.pi * min(t / 0.85, 1)) ** 0.7
            p = tween(mod(float_, head_follows=True, feet_follow=True), tuck, shape)
            p["hips"] = (4 + 360 * a, -14 * (1 - shape), 0)
            return p
        if st["flip"] == "spin":
            a = ease(min(t / 0.8, 1))
            shape = math.sin(math.pi * min(t / 0.9, 1))
            p = tween(rise if t < 0.4 else float_, {"hand.L": (0.2, 0.92, 0.16), "hand.R": (0.1, 0.96, 0.10), "foot.L": (0.10, 0.02, 0.30), "foot.R": (-0.10, 0.04, 0.10), "toe.L": 50, "toe.R": 60, "hip": (0, 0, 0.04)}, shape)
            p["head_follows"] = True
            p["hips"] = (4, -14 + 360 * a, 0)
            return p
        beat = flow((0, mod(rise, wing=(0, 0, 72), hand_L=(0.1, 0.8, 0.5), hand_R=(0.1, 0.8, 0.5))),
                    (0.35, mod(rise, wing=(0, 0, 14), hand_L=(-0.2, 0.7, -0.6), hand_R=(-0.2, 0.7, -0.6), spine=(16, 0, 0), foot_L=(0.2, 0.05, 0.5), foot_R=(0.05, 0.06, 0.4))),
                    (0.75, mod(float_, wing=(0, 0, 58))), (1, float_))
        return beat(t)

    guard = {"hip": (0, 0, 0.0), "hips": (8, -46, 0), "spine": (18, -10, 0), "head": (8, -10, 0),
             "hand.L": (0.56, -0.16, 0.10), "hand.R": (0.62, -0.10, -0.06), "foot.L": (0.18, 0.02, 0.44), "foot.R": (-0.16, 0.04, 0.24),
             "toe.L": 30, "toe.R": 50, "tail": (0, 0, 0), "wing": (0, 0, 2)}
    if doc:
        guard.update({"neck_limit": 1, "hand.L": (0.86, 0.10, 0.02), "hand.R": (0.80, 0.16, -0.18), "foot.L": (0.36, 0.14, 0.56), "foot.R": (-0.10, 0.18, 0.40), "fist.L": 1, "fist.R": 1})
    air_dodge = flow((0, tween(float_, guard, 0.6)), (0.12, guard), (0.7, mod(guard, hips=(6, -52, 0))), (1, float_))

    def helpless(t):
        b, c = math.sin(TAU * t), math.cos(TAU * t)
        p = {"hip": (0, 0, 0), "hips": (-16, -14, 6 * b), "spine": (-10, 0, 8 * c), "head": (22, 10 * b, 10 * c),
             "hand.L": (0.06 + 0.2 * b, 0.84, 0.40 + 0.14 * c), "hand.R": (-0.1 - 0.2 * b, 0.82, 0.44 - 0.14 * c),
             "foot.L": (0.20 + 0.10 * c, 0.10, 0.16), "foot.R": (-0.10 - 0.10 * c, 0.10, 0.10), "toe.L": 40, "toe.R": 40, "tail": (20, 0, 0),
             "wing": (0, 0, (26 + 10 * b) if big else 0)}
        b2, c2 = math.sin(2 * TAU * t), math.cos(2 * TAU * t)
        if pilot:
            # Paddles, as dogs do.
            p.update({"hips": (14, -14, 4 * b), "spine": (10, 0, 4 * c), "head": (2, 0, 6 * c), "hand.L": (0.62 + 0.22 * c2, 0.36, 0.05 + 0.24 * b2), "hand.R": (0.62 - 0.22 * c2, 0.36, 0.05 - 0.24 * b2),
                      "foot.L": (-0.02 + 0.24 * c2, 0.08, 0.28 + 0.12 * b2), "foot.R": (-0.02 - 0.24 * c2, 0.08, 0.28 - 0.12 * b2), "tail": (-10, 26 * b2, 0)})
        if bull:
            # There is a lot of him, and none of it can fly.
            p.update({"neck_limit": 1, "hand.L": (0.10 + 0.34 * c2, 0.96, 0.26 + 0.30 * b2), "hand.R": (0.10 - 0.34 * c2, 0.96, 0.26 - 0.30 * b2), "foot.L": (0.20 + 0.20 * b2, 0.14, 0.26 + 0.08 * c2), "foot.R": (-0.06 - 0.20 * b2, 0.14, 0.26 - 0.08 * c2)})
        return p

    def shield(t):
        # Braced: it costs him something to hold it up, and his arms show it.
        b = math.sin(TAU * t)
        p = {"hip": (-0.04, 0, -0.24 + 0.012 * b), "hips": (8, -30, 0), "spine": (14 - 2.5 * b, 12, 0), "head": (6, 0, 0),
             "hand.L": (0.66, -0.10, 0.02), "hand.R": (0.60, 0.02, -0.16), "foot.L": (0.28, 0.16, 0), "foot.R": (-0.30, 0.18, 0), "wing": (0, 0, 6 if big else 0)}
        if sword:
            # The blade stands upright in front of him.
            p.update({"hand.R": (0.78, 0.02, -0.02), "arm.R": 1.22, "pole.R": (0.1, 0.3, -1), "hand.L": (0.42, 0.06, -0.30), "foot.L": (-0.34, 0.18, 0), "foot.R": (0.30, 0.14, 0), "hips": (6, 4, 0), "spine": (12, -12, 0)})
        if bull:
            # Turtles up behind both forearms, elbows together.
            p.update({"hip": (-0.06, 0, -0.30 + 0.012 * b), "hips": (14, -24, 0), "spine": (24, 8, 0), "head": (4, 0, 0), "neck_limit": 1, "hand.L": (0.86, -0.26, 0.52), "hand.R": (0.86, -0.20, 0.34), "aim.L": 1, "aim.R": 1, "pole.L": (0.8, 0.3, -1), "pole.R": (0.8, 0.3, -1),
                      "arm.L": 1.36, "arm.R": 1.36, "thumb.L": (-1, 0, 0.3), "thumb.R": (-1, 0, 0.3), "fist.L": 1, "fist.R": 1, "foot.L": (0.36, 0.24, 0), "foot.R": (-0.38, 0.26, 0)})
        if big:
            # A high guard: both forearms up in front of the beak, elbows tucked in.
            p.update({"hand.L": (0.86, -0.30, 0.44), "hand.R": (0.86, -0.22, 0.26), "aim.L": 1, "aim.R": 1, "arm.L": 1.18, "arm.R": 1.18, "pole.L": (0.3, 0.3, -1), "pole.R": (0.3, 0.3, -1),
                      "thumb.L": (-1, 0, 0.3), "thumb.R": (-1, 0, 0.3), "head": (4, 0, 0)})
        if doc:
            # Behind both forearms, chin down, one eye still on them.
            p.update({"neck_limit": 1, "hip": (-0.06, 0, -0.30 + 0.014 * b), "hips": (8, -34, 0), "spine": (10 - 2.5 * b, 8, 0), "head": (8, 0, 0), "hand.L": (0.94, -0.10, 0.16), "hand.R": (0.92, -0.02, -0.06), "aim.L": 1, "aim.R": 1, "arm.L": 1.30, "arm.R": 1.30,
                      "pole.L": (0.4, 0.6, -1), "pole.R": (0.4, 0.6, -1), "thumb.L": (-1, 0, 0.3), "thumb.R": (-1, 0, 0.3), "fist.L": 1, "fist.R": 1, "foot.L": (0.40, 0.22, 0), "foot.R": (-0.42, 0.26, 0)})
        if ninja:
            # The bare hand high, the claws held apart from it below.
            p.update({"hand.L": (0.74, 0.02, 0.12), "hand.R": (0.66, 0.16, -0.32)})
        strain = 0.010 * math.sin(6 * TAU * t)
        for side, k in (("hand.L", 1), ("hand.R", -1)):
            x = p[side]
            p[side] = (x[0] + strain * k, x[1], x[2] + 0.02 * b + strain)
        return p

    def teeter(t):
        b, c = math.sin(TAU * t * 2), math.cos(TAU * t * 2)
        return {"hip": (0.08, 0, -0.12), "hips": (12 + 7 * b, 0, 0), "spine": (14 + 8 * b, 0, 6 * c), "head": (16, 0, 0),
                "hand.L": (-0.30 * c, 0.74, 0.30 + 0.34 * b), "hand.R": (0.30 * c, 0.74, 0.30 - 0.34 * b),
                "foot.L": (0.10, 0.04, 0), "foot.R": (-0.16, 0.06, 0), "toe.R": 14, "wing": (0, 0, (30 + 14 * b) if big else 0)}

    # Hands hold a corner a little ahead of the head. The hips hang below it.
    grab = {"hip": (0.06, 0, 0.12), "hips": (-6, 0, 0), "spine": (2, 0, 0), "head": (-14, 0, 0),
            "hand.L": (0.62, 0.0, 0.80), "hand.R": (0.62, 0.0, 0.80), "pole.L": (-0.5, 0.9, -0.2), "pole.R": (-0.5, 0.9, -0.2),
            "foot.L": (-0.06, 0.02, 0.10), "foot.R": (-0.20, 0.03, 0.04), "toe.L": 44, "toe.R": 52, "wing": (0, 0, 4 if big else 0)}
    if bull:
        grab.update({"fist.L": 1, "fist.R": 1, "hand.L": (0.70, -0.06, 0.74), "hand.R": (0.70, -0.06, 0.74)})
    if doc:
        # His arms have to go round his cheeks to get up there.
        grab.update({"fist.L": 1, "fist.R": 1, "hand.L": (0.92, 0.30, 0.86), "hand.R": (0.92, 0.30, 0.86), "arm.L": 1.35, "arm.R": 1.35, "head": (-6, 0, 0), "foot.L": (0.02, 0.10, 0.12), "foot.R": (-0.20, 0.12, 0.04)})
    if sword:
        grab.update({"hand.R": (-0.62, 0.40, -0.62), "pole.R": (-0.5, 0.8, 0.3)})

    def ledge_hang(t):
        b = math.sin(TAU * t)
        # Hangs there and swings, one knee coming up now and then for a foothold that is not there.
        up = max(0.0, math.sin(TAU * t - 0.6)) ** 2
        return mod(grab, hips=(-6 + 5 * b, 0, 0), spine=(2 - 3 * b, 0, 0), head=(-14 - 4 * b, 0, 0), foot_L=(-0.06 + 0.08 * b + 0.10 * up, 0.02, 0.10 + 0.16 * up), foot_R=(-0.20 + 0.09 * b, 0.03, 0.04))
    ledge_catch = flow((0, mod(grab, hips=(-26, 0, 0), foot_L=(0.24, 0.02, 0.16), foot_R=(0.10, 0.03, 0.10))), (1, grab))
    haul = mod(grab, hip=(0.02, 0, 0.0), hips=(16, 0, 0), spine=(22, 0, 0), head=(4, 0, 0), hand_L=(0.60, 0.20, -0.30), hand_R=(0.60, 0.20, -0.30), foot_L=(0.0, 0.05, 0.30), foot_R=(-0.12, 0.05, 0.05))
    over = mod(low0 if pilot or bull else low, hip=(0.0, 0, -0.44), hips=(34, 0, 0), spine=(34, 0, 0), foot_L=(0.20, 0.10, 0.02), foot_R=(-0.50, 0.12, 0.10), hand_L=(0.60, 0.20, -0.80), hand_R=(0.50, 0.24, -0.80))
    ledge_climb = flow((0, grab), (0.28, haul), (0.55, over), (0.78, low), (1, idle0))
    ledge_jump = flow((0, grab), (0.50, haul), (0.78, mod(coil, hip=(-0.02, 0, -0.26), hand_L=(-0.02, 0.86, -0.42), hand_R=(-0.02, 0.86, -0.42))), (1, coil))

    def ledge_roll(t):
        if t < 0.5:
            p = flow((0, grab), (0.3, haul), (0.5, over))(t)
            p = dict(p)
            p["head_follows"] = False
            return p
        u = (t - 0.5) / 0.5
        a = ease(min(u / 0.75, 1))
        shape = math.sin(math.pi * min(u / 0.78, 1)) ** 0.6
        base = mod(low0 if pilot or bull else low, head_follows=True, feet_follow=True, foot_L=(0.2, 0.1, 0.5), foot_R=(0.1, 0.1, 0.46), hips=(16, 0, 0))
        if u >= 0.78:
            return tween(low, idle0, ease((u - 0.78) / 0.22))
        p = tween(base, mod(tuck, hip=(0, 0, -0.52)), shape)
        p["hips"] = (16 + 360 * a, 0, 0)
        return p

    out = {
        "idle": (st["idle_frames"], idle), "walk": (st["walk_frames"], walk), "run": (st["run_frames"], run, 2 if st["run_frames"] > 14 else 1), "dash": (20, dash),
        "skid": (18, skid), "skid_turn": (20, skid_turn), "turn": (12, turn), "crouch": (80, crouch), "jumpsquat": (4, jumpsquat),
        "land": (14, land), "land_attack": (20, land_attack, 1), "land_special": (12, land_special), "jump": (26, jump), "air_jump": (28, air_jump), "fall": (44, fall),
        "fast_fall": (24, fast_fall), "air_dodge": (30, air_dodge), "helpless": (48, helpless), "shield": (60, shield), "teeter": (56, teeter),
        "ledge_catch": (8, ledge_catch), "ledge_hang": (80, ledge_hang), "ledge_climb": (34, ledge_climb), "ledge_roll": (48, ledge_roll), "ledge_jump": (12, ledge_jump),
    }

    # --- Being hit ---
    leg = m["hip"] - m["ankle"]
    flat = (m["lying"] - m["hip"]) / leg
    flinch = {"hip": (-0.18, 0, -0.12), "hips": (-12, -10, 0), "spine": (-26, 0, 0), "head": (-24, 0, 0),
              "hand.L": (0.55, 0.50, 0.25), "hand.R": (0.45, 0.58, 0.10), "foot.L": (0.26, 0.14, 0.08), "foot.R": (-0.34, 0.16, 0), "toe.L": -14,
              "tail": (24, 0, 0), "wing": (0, 0, 20 if big else 0)}
    # Wide of his head: a hilt, claws or a hand like a shovel would be in his face.
    flinch.update({"hand.R": (0.22, 0.86, -0.22), "hand.L": (0.56, 0.62, 0.10)})
    # A low one with a long snout neither goes back any further nor folds as far after it, or he would slip under a second blow that is meant to hit.
    deeper = [] if ninja else [(0.10, mod(flinch, spine=(-27, 0, 0), head=(-36, 0, 0)))]
    folds = mod(flinch, hip=(-0.14, 0, -0.16), hips=(-4, -12, 0), spine=(0, 0, 0), head=(12, 0, 0), foot_L=(0.26, 0.14, 0.04), toe_L=-6) if ninja else \
        mod(flinch, hip=(-0.13, 0, -0.18), hips=(3, -12, 0), spine=(10, 0, 0), head=(16, 0, 0), foot_L=(0.24, 0.14, 0), toe_L=0)
    folded = {"hip": (-0.06, 0, 0.0), "hips": (-26, -10, 0), "spine": (34, 0, 0), "head": (16, 0, 0),
              "hand.L": (0.80, 0.25, 0.10), "hand.R": (0.74, 0.32, -0.05), "foot.L": (0.72, 0.05, 0.40), "foot.R": (0.52, 0.08, 0.24),
              "toe.L": 10, "toe.R": 20, "tail": (30, 0, 0), "wing": (0, 0, 40 if big else 0)}

    lifted_off = {"hip": (0, 0, 0.02), "hips": (-14, -10, 0), "spine": (-26, 0, 0), "head": (-34, 0, 0), "neck_limit": 1,
                  "hand.L": (0.30, 0.66, -0.50), "hand.R": (-0.10, 0.78, -0.46), "foot.L": (0.58, 0.08, 0.30), "foot.R": (0.30, 0.10, 0.12), "toe.L": 30, "toe.R": 46,
                  "tail": (12, 0, 0), "wing": (0, 0, 8 if big else 0)}
    driven = {"hip": (0, 0, 0.06), "hips": (34, -10, 0), "spine": (-14, 0, 0), "head": (-10, 0, 0), "neck_limit": 1,
              "hand.L": (0.30, 0.72, 0.62), "hand.R": (0.10, 0.78, 0.58), "foot.L": (-0.30, 0.14, 0.40), "foot.R": (-0.50, 0.16, 0.34), "toe.L": 56, "toe.R": 62,
              "tail": (40, 0, 0), "wing": (0, 0, 66 if big else 0)}
    if sword:
        # The blade stays clear of his legs and of his face.
        lifted_off.update({"hand.R": (-0.34, 0.86, -0.20)})
        driven.update({"hand.R": (-0.16, 0.92, 0.40)})
    whips = [(0.20, mod(lifted_off, hips=(-20, -10, 0), spine=(-34, 0, 0), head=(-42, 0, 0))), (0.50, lifted_off)]
    if pilot:
        # His long head swings forward again at once. Bent back any longer he would be out of reach of the second cut of Halvard's neutral air.
        whips = [(0.10, mod(lifted_off, spine=(-32, 0, 0), head=(-42, 0, 0))),
                 (0.36, mod(lifted_off, hips=(-16, -10, 0), spine=(20, 0, 0), head=(12, 0, 0), hand_L=(0.62, 0.50, -0.10)))]

    def tumble(t):
        b, c = math.sin(TAU * t * 2), math.cos(TAU * t * 2)
        return {"hip": (0, 0, 0.05), "hips": (-360 * t, 0, 0), "spine": (10 + 8 * b, 0, 8 * c), "head": (10, 0, 8 * c), "head_follows": 1, "feet_follow": 1,
                "hand.L": (0.25 + 0.2 * c, 0.72, 0.45 + 0.2 * b), "hand.R": (0.15 - 0.2 * c, 0.76, 0.35 - 0.2 * b),
                "foot.L": (0.34 + 0.10 * b, 0.10, 0.30), "foot.R": (-0.14 - 0.10 * b, 0.12, 0.14), "toe.L": 30, "toe.R": 40, "wing": (0, 0, 40 if big else 0)}

    # Lying face down with the head up, so tail, cape and wings stay clear of the floor.
    prone = {"hip": (0, 0, flat), "hips": (88, 0, 0), "spine": (-6, 0, 0), "head": (34, 0, 0), "feet_follow": 1,
             "hand.L": (0.24, 0.62, 0.52), "hand.R": (0.20, 0.70, 0.30), "foot.L": (0.04, 0.10, 0), "foot.R": (0.10, 0.14, 0.12), "toe.L": 60, "toe.R": 60,
             "tail": (-30, 0, 0), "wing": (0, 0, 4 if big else 0)}
    if sword:
        # The blade lies flat on the floor beside him.
        prone.update({"swing_roll": -90, "aim.R": 1, "hand.R": (0.62, 0.72, -0.03), "pole.R": (-0.2, 1, 0.1)})
    bounce = mod(prone, hip=(0, 0, flat + 0.20), hips=(76, 0, 0), spine=(18, 0, 0), foot_L=(0.18, 0.10, 0.10), foot_R=(0.24, 0.14, 0.20))
    knockdown = flow((0, mod(prone, hip=(0, 0, flat + 0.42), hips=(58, 0, 0), spine=(24, 0, 0))), (0.20, prone), (0.40, bounce), (0.62, prone), (1, prone))

    def down(t):
        return mod(prone, spine=(-6 - 3 * math.sin(TAU * t), 0, 0), head=(34 + 4 * math.sin(TAU * t - 0.6), 0, 0))
    press = mod(prone, hip=(-0.05, 0, flat + 0.34), hips=(62, 0, 0), spine=(-14, 0, 0), head=(16, 0, 0), feet_follow=0.5, hand_L=(0.62, 0.36, 0.0), hand_R=(0.62, 0.36, 0.0),
                foot_L=(0.10, 0.14, 0.28), foot_R=(-0.30, 0.16, 0.22))
    getup = flow((0, prone), (0.28, press), (0.60, low), (1, idle0))

    # Techs. In place: slaps the floor out of a deep crouch and springs back up.
    slap = mod(low0 if pilot or bull else low, hip=(-0.04, 0, -0.62), hips=(34, -20, 0), spine=(30, 10, 0), head=(-14, 0, 0), hand_L=(0.62, 0.20, -0.86), hand_R=(-0.35, 0.90, 0.35), foot_L=(0.30, 0.24, 0), foot_R=(-0.44, 0.22, 0.05),
               wing=(0, 0, 30 if big else 0))
    spring = mod(idle0, hip=(0.0, 0, 0.16), hips=(-6, -14, 0), spine=(-8, 8, 0), head=(4, 0, 0), foot_L=(0.24, 0.12, 0.26), foot_R=(-0.20, 0.12, 0.22), toe_L=34, toe_R=44,
                 hand_L=(0.40, 0.62, 0.20), hand_R=(0.10, 0.70, 0.05), wing=(0, 0, 40 if big else 0))
    if bull:
        spring.update({"hand.L": (0.62, 0.50, -0.10), "hand.R": (0.30, 0.78, -0.24)})
        slap.update({"hand.L": (0.84, 0.28, -0.40), "wrist.L": (-40, 0, 0)})
    tech = flow((0, slap), (0.22, slap), (0.46, spring), (0.66, mod(idle0, hip=(0, 0, -0.26))), (1, idle0))

    def floor_roll(way, first=slap):
        """A somersault along the floor. way is 1 forward and -1 backward."""
        ball = mod(tuck, hip=(0, 0, -0.52))
        base = mod(low0 if pilot or bull else low, head_follows=True, feet_follow=True, foot_L=(0.2, 0.1, 0.5), foot_R=(0.1, 0.1, 0.46), hips=(16, 0, 0), grounded=0.8)

        def f(t):
            if t < 0.10:
                return tween(first, base, ease(t / 0.10))
            if t > 0.76:
                return tween(low, idle0, ease((t - 0.76) / 0.24))
            u = (t - 0.10) / 0.66
            p = tween(base, ball, math.sin(math.pi * u) ** 0.6)
            p["hips"] = (16 + way * 360 * ease(u), 0, 0)
            p["grounded"] = min(1, 0.8 + 4 * math.sin(math.pi * u))
            if sword:
                # He rolls around his sword arm, which stays level at his side.
                p.update({"swing": min(1, 5 * math.sin(math.pi * u)), "swing_at": 108, "swing_roll": 90})
            return p
        return f

    # Feet and one hand planted on the wall behind, then pushing away from it.
    wall = {"hip": (0.42, 0, 0.0), "hips": (34, -16, 0), "spine": (24, 10, 0), "head": (-22, 0, 0), "foot.L": (-0.42, 0.10, 0.52), "foot.R": (-0.46, 0.14, 0.24), "toe.L": 78, "toe.R": 82,
            "knee.L": (1, 0.4, 0.3), "knee.R": (1, 0.4, 0), "hand.L": (-0.62, 0.40, 0.10), "hand.R": (0.62, 0.40, 0.05), "tail": (30, 0, 0), "wing": (0, 0, 30 if big else 0)}
    wall_tech = flow((0, wall), (0.6, mod(wall, hip=(0.34, 0, -0.03), spine=(30, 10, 0))), (1, float_))
    # Both palms and a bent head against the ceiling.
    # Hats and ears reach higher than the body the game stops at the ceiling.
    duck = {"Flak": -0.36, "Halvard": -0.52, "Talon": -0.62, "Yuzu": -0.50, "Bruno": -0.86, "Trotter": -0.60, "Magnus": -0.90}[name]
    under_roof = {"hip": (0, 0, duck), "hips": (14, 0, 0), "spine": (22, 0, 0), "head": (6, 0, 0), "hand.L": (0.22, 0.44, 0.92), "hand.R": (-0.10, 0.50, 0.92), "wrist.L": (-60, 0, 0),
                  "wrist.R": (-60, 0, 0), "foot.L": (0.34, 0.08, 0.62), "foot.R": (0.10, 0.10, 0.46), "toe.L": 20, "toe.R": 40, "tail": (0, 0, 0), "wing": (0, 0, 14 if big else 0)}
    if bull:
        # His head is too wide for hands beside it.
        under_roof.update({"hand.L": (0.46, 0.66, 0.70), "hand.R": (-0.30, 0.86, 0.62)})
    if doc:
        under_roof.update({"neck_limit": 1, "hand.L": (0.40, 0.90, 0.80), "hand.R": (-0.20, 0.96, 0.76), "arm.L": 1.3, "arm.R": 1.3})
    ceiling_tech = flow((0, under_roof), (0.65, mod(under_roof, hip=(0, 0, duck - 0.05), spine=(28, 0, 0))), (0.85, mod(under_roof, hip=(0, 0, duck * 0.45), spine=(16, 0, 0), hand_L=(0.40, 0.80, 0.40), hand_R=(-0.20, 0.88, 0.36), wrist_L=(-20, 0, 0), wrist_R=(-20, 0, 0))), (1, float_))
    clank = flow((0, mod(brake, hand_R=(-0.20, 0.60, 0.40), hand_L=(-0.10, 0.70, 0.30), spine=(-14, 10, 0))), (0.3, brake), (1, idle0))
    out.update({
        # The head goes back furthest just after the blow, comes forward past where it was, and only then does he find his feet.
        "hurt_ground": (24, keys((0, flinch), *deeper, (0.25, mod(flinch, spine=(-16, 0, 0), head=(-10, 0, 0))), (0.45, folds), (1, idle0)), 1),
        "hurt_air": (30, keys((0, folded), (0.20, mod(folded, hips=(-31, -10, 0), spine=(39, 0, 0), head=(24, 0, 0))), (0.45, folded), (1, float_)), 1),
        # Struck from below: chin up, back bent, arms and legs hanging after him.
        "hurt_up": (30, keys((0, lifted_off), *whips, (1, float_)), 1),
        # Driven down: the middle goes first, and everything else is left above.
        "hurt_down": (30, keys((0, driven), (0.20, mod(driven, spine=(-20, 0, 0), head=(-16, 0, 0))), (0.50, driven), (1, float_)), 1),
        "tumble": (40, tumble), "knockdown": (26, knockdown, 1), "down": (60, down), "getup": (30, getup), "clank": (16, clank, 1),
        "tech": (26, tech), "roll_forward": (40, floor_roll(1), 1), "roll_back": (40, floor_roll(-1), 1),
        # The same out of the shield: he goes down behind his guard instead of coming off the floor.
        "dodge_forward": (32, floor_roll(1, low), 1), "dodge_back": (32, floor_roll(-1, low), 1), "wall_tech": (20, wall_tech), "ceiling_tech": (20, ceiling_tech),
    })

    # --- Shields and grabs, the victim's side ---
    # The shield pose rocked back by a blow, then settling.
    guarded = shield(0)
    rocked = mod(guarded, hip=(-0.20, 0, -0.20), hips=(-14, -34, 0), spine=(-10, 10, 0), head=(-12, 0, 0), foot_L=(0.36, 0.16, 0), foot_R=(-0.44, 0.18, 0.04), toe_R=20)
    if sword:
        # His sword side leads, and the blade stays between them.
        rocked.update({"hips": (-14, 0, 0), "spine": (-10, -12, 0), "foot.L": (-0.46, 0.18, 0.04), "toe.L": 20, "foot.R": (0.38, 0.15, 0), "toe.R": 0, "hand.R": (0.92, 0.06, -0.42)})
    shield_hit = flow((0, rocked), (0.35, mod(rocked, hip=(-0.24, 0, -0.24))), (1, guarded))
    # Blown up into the air with everything flung wide.
    blown = {"hip": (0, 0, 0.05), "hips": (-34, -14, 0), "spine": (-34, 0, 0), "head": (-34, 0, 0), "hand.L": (0.10, 0.92, 0.55), "hand.R": (-0.10, 0.94, 0.45),
             "foot.L": (0.36, 0.16, 0.20), "foot.R": (-0.30, 0.18, 0.12), "toe.L": 40, "toe.R": 50, "tail": (40, 0, 0), "wing": (0, 0, 40 if big else 0)}
    shield_break = flow((0, rocked), (0.12, blown), (0.6, mod(blown, spine=(-22, 0, 0))), (1, float_))

    def dizzy(t):
        # The body circles over planted feet, arms hanging, the head lagging behind it.
        b, c = math.sin(TAU * t), math.cos(TAU * t)
        b2, c2 = math.sin(TAU * t - 1.1), math.cos(TAU * t - 1.1)
        p = {"hip": (0.10 * c, 0.06 * b, -0.16), "hips": (10 * c, 0, 9 * b), "spine": (20 + 14 * c2, 0, 14 * b2), "head": (24 + 16 * c2, 12 * b, 20 * b2),
             "hand.L": (0.30 + 0.16 * b2, 0.34, -0.84), "hand.R": (0.26 - 0.16 * b2, 0.34, -0.84), "foot.L": (0.24, 0.18, 0), "foot.R": (-0.26, 0.18, 0),
             "tail": (-10, 10 * b, 0), "wing": (0, 0, 10 + 6 * b if big else 0)}
        if sword:
            # The sword hangs from a loose arm, its point just off the floor.
            p.update({"aim.R": 1, "hand.R": (0.42 - 0.12 * b2, 0.40, -0.52 + 0.05 * c2), "pole.R": (-0.8, 0.6, 0)})
        return p

    # Taller characters buckle at the knees, so that a shorter one can hold them by the collar.
    buckle = max(0.0, m["neck"] - 1.02) * 1.0
    # Held up by the collar: hangs back from the fist, clawing at it, feet kicking for the floor.
    caught = {"hip": (0.02, 0, 0.02), "hips": (-14, -10, 0), "spine": (-12, 0, 0), "head": (8, 0, 0), "hand.L": (0.64, 0.14, -0.36), "hand.R": (0.60, 0.18, -0.46),
              "pole.L": (-0.4, 0.9, -0.3), "pole.R": (-0.4, 0.9, -0.3), "foot.L": (0.26, 0.10, 0.16 + buckle), "foot.R": (-0.12, 0.10, 0.06 + buckle), "toe.L": 30, "toe.R": 44,
              "tail": (20, 0, 0), "wing": (0, 0, 22 if big else 0)}
    if sword:
        caught.update({"hand.R": (-0.30, 0.62, -0.60), "pole.R": (-0.6, 0.6, 0)})

    def held(t):
        # Kicks twice and tugs at the hand that holds him, once to each side.
        b, c = math.sin(TAU * t * 2), math.cos(TAU * t * 2)
        w = math.sin(TAU * t)
        x, y = caught["hand.L"], caught["hand.R"]
        return mod(caught, hips=(-14 + 4 * c, -10 + 9 * b, 4 * w), spine=(-12 + 6 * w, 0, 0), head=(8 + 8 * b, 12 * c, 6 * w), foot_L=(0.26 + 0.22 * b, 0.10, 0.18 + buckle + 0.07 * c), foot_R=(-0.12 - 0.22 * b, 0.10, 0.12 + buckle - 0.07 * c),
                   hand_L=(x[0], x[1], x[2] + 0.05 * b), hand_R=(y[0], y[1], y[2] - (0.02 if sword else 0.05) * b))
    winded = mod(caught, hip=(-0.14, 0, 0.06), hips=(16, -10, 0), spine=(52, 0, 0), head=(-8, 0, 0), foot_L=(0.40, 0.08, 0.30 + buckle), foot_R=(0.20, 0.10, 0.22 + buckle),
                 hand_L=(0.44, 0.26, -0.70), hand_R=(0.38, 0.30, -0.76), tail=(40, 0, 0))
    if sword:
        winded.update({"hand.R": (0.50, 0.50, 0.10)})
    held_hit = flow((0, winded), (0.35, winded), (1, held(0)))

    # Each throw as the one thrown. Hung by the collar, so turning the hips turns the whole body.
    limp = mod(caught, feet_follow=1, head_follows=1, hand_L=(0.20, 0.80, 0.40), hand_R=(0.10, 0.84, 0.30), foot_L=(0.24, 0.10, 0.12 + buckle), foot_R=(-0.14, 0.12, 0.06 + buckle))
    folded_up = mod(limp, spine=(44, 0, 0), head=(14, 0, 0), foot_L=(0.56, 0.06, 0.34), foot_R=(0.40, 0.08, 0.24), hand_L=(0.70, 0.30, 0.0), hand_R=(0.66, 0.34, -0.10))
    thrown_f = flow((0, held(0)), (7 / 12, mod(limp, hips=(-22, -10, 0), spine=(-20, 0, 0))), (10 / 12, mod(limp, hips=(-26, -10, 0), spine=(-24, 0, 0))), (1, folded_up))
    # A sword arm is flung out sideways, so that the blade passes over the floor.
    flung = {"swing": 1, "swing_at": 108, "swing_roll": 90} if sword else {}
    thrown_b = flow((0, held(0)), (5 / 18, mod(limp, hips=(10, 0, 0))), (11 / 18, {**mod(limp, hips=(84, 0, 0), spine=(-14, 0, 0)), **flung}), (1, {**mod(limp, hips=(166, 0, 0), spine=(-6, 0, 0)), **flung}))
    thrown_u = flow((0, held(0)), (5 / 12, mod(limp, hips=(12, 0, 0), spine=(20, 0, 0))), (9 / 12, mod(limp, hips=(-30, 0, 0))), (1, mod(limp, hips=(-62, 0, 0), spine=(-22, 0, 0))))
    thrown_d = flow((0, held(0)), (6 / 16, mod(limp, hips=(-30, 0, 0), spine=(-10, 0, 0))), (10 / 16, mod(limp, hips=(-84, 0, 0), spine=(12, 0, 0))), (13 / 16, mod(limp, hips=(-90, 0, 0), spine=(4, 0, 0))),
                    (1, mod(limp, hips=(-88, 0, 0), spine=(30, 0, 0), foot_L=(0.60, 0.10, 0.34), foot_R=(0.46, 0.12, 0.26))))
    # Heaved up over somebody's head: flat on his back in the air, kicking and clawing for something to hold.
    aloft_ = mod(limp, hips=(-90, 0, 0), spine=(-10, 0, 0), head=(-6, 0, 0), hand_L=(0.30, 0.90, 0.10), hand_R=(0.20, 0.92, 0.05), foot_L=(0.30, 0.12, 0.20), foot_R=(-0.05, 0.12, 0.10), tail=(-20, 0, 0), wing=(0, 0, 50 if big else 0))
    if sword:
        aloft_.update({"swing": 1, "swing_at": 60, "swing_roll": 90})

    def carried(t):
        b, c = math.sin(TAU * t * 2), math.cos(TAU * t * 2)
        p = mod(aloft_, hips=(-90 + 4 * c, 0, 5 * b), spine=(-8 + 8 * b, 0, 0), head=(-6 + 10 * c, 14 * b, 0), hand_L=(0.40 + 0.30 * b, 0.84, 0.10 + 0.25 * c), hand_R=(0.35 - 0.30 * b, 0.84, 0.10 - 0.25 * c),
                foot_L=(0.36 + 0.26 * b, 0.12, 0.24), foot_R=(0.16 - 0.26 * b, 0.12, 0.18))
        return p
    up_there = carried(0)
    lifted = flow((0, held(0)), (0.35, mod(limp, hips=(-20, 0, 0), spine=(16, 0, 0))), (0.75, mod(aloft_, hips=(-70, 0, 0))), (1, up_there))

    def whirled(t):
        """Spun round over his head, two whole turns, arms and legs flung out."""
        u = max(0.0, (t * 24 - 8) / 16)
        p = tween(held(0), mod(aloft_, spine=(-16, 0, 0), foot_L=(0.12, 0.26, 0.04), foot_R=(-0.02, 0.28, 0.02)), ease(min(1, t * 24 / 7)))
        p["hips"] = (p["hips"][0], p["hips"][1] - 720 * u ** 1.3, 0)
        return p
    # Thrown from up there, frame for frame with the arms under him.
    # Bruno's powerbomb: up on his hands, off the floor with him, and the floor again, back first. The frames from 25 to 31 go round for as long as they fall.
    bomb_up = flow((0, held(0)), (4 / 25, mod(limp, hips=(-30, 0, 0), spine=(20, 0, 0))), (9 / 25, up_there), (12 / 25, mod(aloft_, spine=(22, 0, 0), foot_L=(0.44, 0.14, 0.50), foot_R=(0.30, 0.14, 0.44))), (19 / 25, mod(aloft_, spine=(-24, 0, 0), foot_L=(0.20, 0.20, 0.02), foot_R=(-0.05, 0.20, 0.0))), (1, mod(aloft_, hips=(-88, 0, 0))))

    def bombed(t):
        n = t * 33
        if n < 25:
            return bomb_up(n / 25)
        b, c = math.sin(TAU * (n - 25) / 7), 1 - math.cos(TAU * (n - 25) / 7)
        falling = mod(aloft_, hips=(-88, 0, 0), hand_L=(0.30 + 0.30 * b, 0.90, 0.10 + 0.15 * c), hand_R=(0.20 - 0.30 * b, 0.92, 0.05 + 0.15 * c), foot_L=(0.30 + 0.20 * b, 0.12, 0.20 + 0.08 * c), foot_R=(-0.05 - 0.20 * b, 0.12, 0.10 + 0.08 * c))
        flat = mod(limp, hips=(-90, 0, 0), spine=(4, 0, 0))
        return falling if n < 32 else tween(flat, mod(limp, hips=(-88, 0, 0), spine=(34, 0, 0), foot_L=(0.60, 0.10, 0.40), foot_R=(0.46, 0.12, 0.32)), n - 32)

    # Swung round by the collar at the end of somebody's arm, flat out in the air: once and thrown ahead, or three times and a half and thrown behind.
    # They turn with whoever has them, frame for frame: turned() is what the thrower's hips do, too.
    def swung(total, first, last, degrees):
        def f(t):
            n = t * total
            out_ = ease(max(0.0, min(1.0, (n - first) / (6 + 4 * (degrees > 400)))))
            b, c = math.sin(TAU * n / 11), math.cos(TAU * n / 11)
            flying = mod(limp, neck_limit=1, hips=(64, 0, 0), spine=(-16 + 4 * b, 0, 0), head=(-8 + 6 * c, 0, 6 * b), hand_L=(0.30 + 0.24 * b, 0.86, 0.20 + 0.20 * c), hand_R=(0.20 - 0.24 * b, 0.90, 0.30 - 0.20 * c),
                         foot_L=(0.08 + 0.20 * b, 0.16, 0.06 + 0.06 * c), foot_R=(-0.06 - 0.20 * b, 0.18, 0.06 - 0.06 * c))
            if sword:
                flying.update({"swing": out_, "swing_at": 60, "swing_roll": 90})
            p = tween(held(0), flying, out_)
            h = p["hips"]
            p["hips"] = (h[0], h[1] * (1 - out_) + turned(n, first, last, degrees), h[2])
            return p
        return (total, f, 1)
    out.update({
        "swung_f": swung(20, 4, 20, 360), "swung_b": swung(42, 5, 42, 1260),
        "bombed": (33, bombed, 1),
        "lifted": (16, lifted, 1), "carried": (52, carried), "whirled": (24, whirled, 1),
        "thrown_cf": (11, flow((0, up_there), (5 / 11, mod(up_there, hips=(-100, 0, 0), spine=(10, 0, 0))), (1, mod(limp, hips=(-66, 0, 0), spine=(-22, 0, 0)))), 1),
        "thrown_cb": (11, flow((0, up_there), (4 / 11, mod(up_there, hips=(-80, 0, 0))), (1, mod(limp, hips=(-118, 0, 0), spine=(-20, 0, 0)))), 1),
        "thrown_cu": (10, flow((0, up_there), (4 / 10, mod(up_there, spine=(24, 0, 0))), (1, mod(limp, hips=(-84, 0, 0), spine=(-26, 0, 0)))), 1),
        "thrown_cd": (12, flow((0, up_there), (5 / 12, mod(up_there, hips=(-94, 0, 0), spine=(-20, 0, 0))), (10 / 12, mod(limp, hips=(-90, 0, 0), spine=(4, 0, 0))), (1, mod(limp, hips=(-88, 0, 0), spine=(30, 0, 0), foot_L=(0.60, 0.10, 0.34), foot_R=(0.46, 0.12, 0.26)))), 1),
    })
    stumble = mod(brake, hips=(-26, -16, 0), spine=(-8, 10, 0), hand_L=(0.40, 0.75, 0.20), hand_R=(0.0, 0.85, 0.15))
    grab_release = flow((0, stumble), (0.25, mod(stumble, hip=(-0.28, 0, -0.30))), (0.6, brake), (1, idle0))
    out.update({
        "shield_hit": (12, shield_hit, 1), "shield_break": (36, shield_break), "dizzy": (100, dizzy), "held": (48, held), "held_hit": (14, held_hit, 1),
        "thrown_f": (12, thrown_f, 1), "thrown_b": (18, thrown_b, 1), "thrown_u": (12, thrown_u, 1), "thrown_d": (16, thrown_d, 1), "grab_release": (30, grab_release),
    })
    # Attack times are the exact frames in data/moves/<character>.json.
    def cue(total, *steps, by=flow):
        return (total, by(*[(f / total, p) for f, p in steps]), 1)

    import anims_life
    out.update(anims_life.gestures(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if name == "Halvard":
        import anims_halvard
        out.update(anims_halvard.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if name == "Talon":
        import anims_talon
        out.update(anims_talon.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if name == "Yuzu":
        import anims_yuzu
        out.update(anims_yuzu.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if doc:
        import anims_trotter
        out.update(anims_trotter.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if bull:
        import anims_bruno
        out.update(anims_bruno.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    if lion:
        import anims_magnus
        out.update(anims_magnus.attacks(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))

        def gripped(f):
            # The whip stays in his right fist whatever happens to him.
            return lambda t: {**f(t), "fist.R": 1}
        return {c: (spec[0], gripped(spec[1]), *spec[2:]) for c, spec in out.items()}
    if name != "Flak":
        return out

    # --- Flak's attacks ---
    # Every attack winds up, snaps to its longest reach on the first active frame, drifts
    # there, then swings back. The head and chest lean away from whatever is hitting, and
    # the hitting limb stretches (arm, leg), so the attack is always well clear of the body.
    def swing(degrees, reach=1.0, out=0.0):
        """Foot target for a straight leg. 0 is down, 90 straight ahead, -90 behind, 180 up."""
        a = math.radians(degrees)
        return (math.sin(a) * reach, out, 1 - math.cos(a) * reach)

    # Jab: snaps the fist out from the shoulder while the head rocks back out of range.
    cock = mod(base0, hip=(-0.10, 0, -0.16), hips=(4, -30, 0), spine=(10, -26, 0), hand_R=(-0.35, 0.45, -0.05), hand_L=(0.55, 0.05, 0.0), arm_R=0.95)
    punch = mod(base0, hip=(0.24, 0, -0.18), hips=(-16, 36, 0), spine=(-10, 34, 0), head=(10, -14, 0), hand_R=(1.0, 0.0, 0.06), aim_R=1, arm_R=1.65,
                hand_L=(0.10, 0.45, 0.05), foot_L=(0.66, 0.14, 0), foot_R=(-0.46, 0.14, 0.08), toe_R=36, wrist_R=(0, 0, 0), tail=(34, -26, 0))
    jab_back = mod(punch, hip=(0.10, 0, -0.14), hips=(-6, 16, 0), spine=(4, 10, 0), hand_R=(0.62, 0.05, -0.05), arm_R=1.1, foot_L=(0.40, 0.16, 0))

    # Forward tilt: side kick, torso laid right back.
    chamber = mod(base0, hip=(-0.06, 0, -0.08), hips=(18, 30, 0), spine=(30, -10, 0), head=(-4, 0, 0), foot_R=(0.40, 0.0, 0.80), toe_R=20, foot_L=(-0.04, 0.12, 0),
                  hand_L=(0.45, 0.20, -0.10), hand_R=(0.40, 0.25, -0.20))
    side_kick = mod(chamber, hip=(0.16, 0, 0.0), hips=(-46, 54, 0), spine=(-22, -14, 0), head=(16, -26, 0), foot_R=swing(88, 1.45, -0.05), toe_R=-72, leg_R=1.42,
                    foot_L=(-0.06, 0.14, 0.04), toe_L=16, hand_L=(-0.20, 0.80, 0.35), hand_R=(-0.65, 0.55, -0.20), tail=(-30, -20, 0))

    # Up tilt: bends over backward onto one hand and scythes a leg from front to overhead.
    dip = mod(low0, hip=(-0.04, 0, -0.40), hips=(26, -20, 0), spine=(28, -10, 0), foot_R=(-0.34, 0.12, 0.10), toe_R=30, hand_L=(0.45, 0.4, -0.5), hand_R=(0.35, 0.5, -0.5))

    def scythe(lean, up, stretch):
        return {"hip": (0.10, 0, -0.16), "hips": (-lean, 20, 0), "spine": (-26, 0, 0), "head": (-44, 0, 0), "head_follows": 0.3,
                "foot.L": (0.06, 0.16, 0.0), "toe.L": 0, "knee.L": (1, 0.5, 0), "carry.R": 1, "foot.R": swing(up - lean, 1.4), "toe.R": -(up - lean) + 40, "leg.R": stretch,
                "hand.L": (-0.55, 0.30, -0.80), "aim.L": 1, "arm.L": 1.2, "hand.R": (0.30, 0.90, 0.10), "tail": (40, 0, 0)}

    # Down tilt: drops onto the back hand and sweeps the floor far in front.
    gather = mod(low0, hip=(-0.10, 0, -0.52), hips=(38, -34, 0), spine=(34, -16, 0), foot_R=(-0.50, 0.12, 0.10), toe_R=40, hand_R=(0.2, 0.6, -0.6))
    sweep = mod(low0, hip=(-0.24, 0, -0.62), hips=(-40, 40, 0), spine=(-10, -20, 0), head=(20, -10, 0), foot_R=(1.50, -0.05, 0.10), toe_R=-34, leg_R=1.45,
                foot_L=(-0.02, 0.24, 0), knee_L=(1, 0.8, 0), hand_L=(0.10, 0.85, 0.30), hand_R=(-0.70, 0.25, -0.72), aim_R=1, arm_R=1.15, tail=(-10, 30, 0))

    # Dash attack: baseball slide, lying back with one hand dragging.
    slide_kick = {"hip": (0.10, 0, -0.66), "hips": (-62, 20, 0), "spine": (-4, 0, 0), "head": (24, 0, 0), "foot.R": (1.62, -0.05, 0.22), "toe.R": -50, "leg.R": 1.42,
                  "foot.L": (0.44, 0.22, 0.04), "knee.L": (1, 0.5, 1), "hand.L": (0.10, 0.90, 0.50), "hand.R": (-0.75, 0.30, -0.60), "aim.R": 1, "tail": (-10, 0, 0)}

    # Forward smash: winds the whole body up on one leg, then throws it behind a giant fist.
    wind = {"hip": (-0.32, 0, -0.16), "hips": (-20, -72, 0), "spine": (-8, -52, 0), "head": (6, 40, 0), "hand.R": (-0.80, 0.40, 0.42), "arm.R": 1.25, "hand.L": (0.80, 0.10, 0.20),
            "foot.L": (0.42, 0.10, 0.62), "toe.L": -24, "foot.R": (-0.38, 0.18, 0), "tail": (30, 40, 0)}
    haymaker = {"hip": (0.62, 0, -0.34), "hips": (30, 44, 0), "spine": (10, 46, 0), "head": (-2, -20, 0), "hand.R": (1.0, 0.0, 0.04), "aim.R": 1, "arm.R": 1.7, "hand.L": (-0.80, 0.55, 0.10),
                "foot.L": (1.08, 0.14, 0), "foot.R": (-0.86, 0.10, 0.34), "toe.R": 70, "tail": (-30, -34, 0)}
    stagger = mod(low0, hip=(0.40, 0, -0.42), hips=(34, 26, 0), spine=(30, 20, 0), hand_R=(0.70, 0.10, -0.60), hand_L=(-0.45, 0.6, -0.2), foot_L=(0.72, 0.16, 0), foot_R=(-0.20, 0.16, 0.0), toe_R=10)

    # Down smash: curls up, then both legs burst out sideways under flung arms.
    hop = {"hip": (0, 0, 0.10), "hips": (30, 0, 0), "spine": (62, 0, 0), "head": (40, 0, 0), "foot.L": (0.34, 0.10, 0.74), "foot.R": (0.14, 0.12, 0.70), "toe.L": 20, "toe.R": 20,
           "hand.L": (0.65, 0.10, -0.50), "hand.R": (0.62, 0.10, -0.55), "tail": (40, 0, 0)}
    split = {"hip": (0, 0, 0.34), "hips": (-4, 0, 0), "spine": (-14, 0, 0), "head": (-20, 0, 0), "foot.L": swing(66, 1.5), "foot.R": swing(-66, 1.5), "toe.L": -36, "toe.R": 84,
             "leg.L": 1.38, "leg.R": 1.38, "hand.L": (0.05, 0.62, 0.85), "hand.R": (-0.05, 0.62, 0.85), "arm.L": 1.1, "arm.R": 1.1, "tail": (-40, 0, 0)}
    split["foot.L"], split["foot.R"] = [(x, y, z + 0.34) for x, y, z in (split["foot.L"], split["foot.R"])]

    # Shine: everything flung open at once.
    tense = mod(low0, hip=(0, 0, -0.30), hips=(16, 0, 0), spine=(40, 0, 0), head=(20, 0, 0), hand_L=(0.55, -0.10, -0.20), hand_R=(0.55, -0.10, -0.25))
    burst = {"hip": (0, 0, -0.20), "hips": (-6, -10, 0), "spine": (-22, 0, 0), "head": (-22, 0, 0), "hand.L": (0.10, 0.88, 0.42), "hand.R": (0.05, 0.90, 0.38), "arm.L": 1.2, "arm.R": 1.2,
             "foot.L": (0.44, 0.22, 0), "foot.R": (-0.46, 0.22, 0), "tail": (50, 0, 0)}
    pulse = mod(burst, hip=(0, 0, -0.24), spine=(-8, 0, 0), head=(-4, 0, 0), hand_L=(0.36, 0.74, 0.10), hand_R=(0.30, 0.76, 0.06), arm_L=1, arm_R=1)

    def flip_kick(t):
        f = t * 41
        deep = mod(coil, hip=(-0.04, 0, -0.56), hips=(30, 0, 0), spine=(44, 0, 0), head=(10, 0, 0))
        if f <= 4:
            return flow((0, idle0), (3, deep), (4, deep))(f)
        if f >= 22:
            return flow((22, mod(coil, hip=(0, 0, -0.20))), (25, crash), (31, low), (41, idle0))(f)
        u = (f - 4) / 18
        # The knee leads the kick, the leg snaps straight on the way up, and folds again as he comes over.
        snap = ease(max(0.0, min(1.0, (f - 7.5) / 3))) * (1 - ease(max(0.0, min(1.0, (f - 12) / 2.5))))
        reach = tuple(a + (b - a) * snap for a, b in zip((0.08, 0.0, 0.0), swing(8, 1.26)))
        air = {"hip": (0, 0, 0.0), "spine": (-20, 0, 0), "head": (-24, 0, 0), "head_follows": 1, "feet_follow": 1, "foot.R": reach, "foot.L": (0.40, 0.05, 0.72), "leg.R": 1.45 - 0.15 * snap,
               "toe.R": 34, "toe.L": 40, "hand.L": (-0.10, 0.92, 0.20), "hand.R": (-0.20, 0.92, 0.10), "tail": (-20, 0, 0)}
        rest = mod(coil, hip=(0, 0, -0.20), hips=(0, 0, 0), feet_follow=1, head_follows=1)
        p = tween(rest, air, ease(min(u / 0.14, 1)) * ease(min((1 - u) / 0.16, 1)))
        p["hips"] = (16 * (1 - u) - 360 * u, 0, 0) if u < 1 else (0, 0, 0)
        p["hip"] = (0, 0, p["hip"][2] + 0.86 * math.sin(math.pi * u))
        return p

    # In the air. The feet mark stays put; the body climbs and leans around it.
    drop = mod(float_, foot_L=(0.24, 0.06, 0.36), foot_R=(-0.20, 0.08, 0.24), hand_L=(0.40, 0.55, -0.10), hand_R=(-0.20, 0.70, -0.10))
    knees = mod(drop, hip=(0, 0, 0.06), hips=(16, 0, 0), spine=(40, 0, 0), head=(10, 0, 0), foot_L=(0.40, 0.05, 0.72), foot_R=(0.32, 0.05, 0.78), toe_R=10, hand_L=(0.55, 0.15, -0.35), hand_R=(0.50, 0.20, -0.40))

    # Neutral air: flying side kick, laid out flat behind the boot.
    fly_kick = {"hip": (0.14, 0, 0.12), "hips": (-54, 44, 0), "spine": (-14, -20, 0), "head": (30, -20, 0), "foot.R": swing(78, 1.5, -0.04), "toe.R": -66, "leg.R": 1.50,
                "foot.L": (-0.02, 0.06, 0.74), "toe.L": 60, "hand.L": (-0.35, 0.85, 0.40), "hand.R": (-0.75, 0.60, 0.05), "tail": (-20, -10, 0)}
    fly_hold = mod(fly_kick, hips=(-46, 38, 0), spine=(-8, -14, 0), leg_R=1.28, hand_L=(-0.15, 0.90, 0.20), hand_R=(-0.60, 0.70, -0.10))

    # Forward air: right, left, then a spinning heel with everything behind it.
    kick_a = mod(fly_kick, hip=(0.08, 0, 0.10), hips=(-34, 38, 0), foot_R=swing(80, 1.4), leg_R=1.36, foot_L=(-0.34, 0.06, 0.56), toe_L=70)
    kick_b = mod(fly_kick, hip=(0.08, 0, 0.10), hips=(-34, -36, 0), spine=(-14, 20, 0), head=(30, 20, 0), foot_L=swing(86, 1.4), toe_L=-70, leg_L=1.36, foot_R=(-0.34, 0.06, 0.56), toe_R=70, leg_R=1,
                 hand_L=(-0.75, 0.60, 0.05), hand_R=(-0.35, 0.85, 0.40))
    twist = mod(knees, hips=(20, -80, 0), spine=(30, -50, 0), head=(4, 60, 0), hand_L=(0.6, 0.3, 0.1), hand_R=(-0.5, 0.6, 0.3))
    kick_c = mod(fly_kick, hip=(0.24, 0, 0.14), hips=(-64, 58, 0), foot_R=swing(94, 1.6, -0.04), toe_R=-84, leg_R=1.62)

    # Back air: folds forward and fires the leg out behind.
    back_kick = {"hip": (0.16, 0, 0.14), "hips": (74, -16, 0), "spine": (30, 0, 0), "head": (26, -40, 0), "carry.R": 1, "foot.R": swing(-24, 1.5), "toe.R": 40, "leg.R": 1.55,
                 "foot.L": (0.34, 0.06, 0.80), "toe.L": 40, "hand.L": (0.60, 0.40, 0.30), "hand.R": (0.20, 0.80, 0.30), "tail": (30, 0, 0)}
    back_hold = mod(back_kick, hips=(68, -14, 0), leg_R=1.38)

    # Up air: tucks into a backflip, head to the ground, and pumps both legs at the sky.
    def headstand(pitch, left, right, lift=0.74, **kw):
        p = {"hip": (0.0, 0, lift), "hips": (-pitch, 0, 0), "spine": (-6, 0, 0), "head": (-10, 0, 0), "head_follows": 1, "feet_follow": 1, "toe.L": 40, "toe.R": 40,
             "hand.L": (0.15, 0.95, 0.30), "hand.R": (0.05, 0.98, 0.25), "tail": (-30, 0, 0)}
        for side, (angle, reach, size) in (("L", left), ("R", right)):
            p["foot." + side], p["leg." + side] = swing(angle, reach), size
        p.update({k.replace("_L", ".L").replace("_R", ".R"): x for k, x in kw.items()})
        return p
    folded_leg, up_leg = (70, 0.55, 1.0), (0, 1.4, 1.36)
    up_air = [(0, mod(knees, feet_follow=1, head_follows=1)), (4, headstand(80, folded_leg, folded_leg, 0.52, spine=(36, 0, 0))), (8, headstand(172, up_leg, folded_leg)), (9, headstand(176, up_leg, folded_leg)),
              (11, headstand(184, (28, 1.2, 1.1), (0, 1.6, 1.62), 0.82)), (15, headstand(192, (34, 1.2, 1.1), (0, 1.6, 1.50), 0.80)), (22, headstand(290, folded_leg, folded_leg, 0.40, spine=(36, 0, 0))),
              (28, mod(drop, feet_follow=1, head_follows=1, hips=(-356, -16, 0))), (34, mod(drop, feet_follow=1, head_follows=1, hips=(-356, -16, 0)))]

    # Down air: hunched over the target, arms thrown wide like a tilted propeller, boots
    # stamping one after the other as he spins.
    def drill(t):
        f = t * 42
        stamp = math.sin((f - 5) / 3 * math.pi)  # one boot per hit, every 3 frames
        legs = {"hip": (0, 0, 0.46), "hips": (14, 0, 0), "spine": (34, 0, 0), "head": (22, 0, 0), "head_follows": 1, "feet_follow": 1,
                "foot.L": (0.06 + 0.10 * stamp, -0.02, -0.28 - 0.26 * stamp), "foot.R": (-0.02 - 0.10 * stamp, -0.02, -0.28 + 0.26 * stamp), "knee.L": (1, 0.5, 0), "knee.R": (1, 0.5, 0),
                "toe.L": 60 + 16 * stamp, "toe.R": 60 - 16 * stamp, "leg.L": 1.38, "leg.R": 1.38,
                "hand.L": (-0.25, 0.72, 0.72), "hand.R": (0.35, 0.86, -0.30), "arm.L": 1.18, "arm.R": 1.18, "tail": (50, 0, 0)}
        tucked = mod(knees, feet_follow=1, head_follows=1, hip=(0, 0, 0.50), hips=(24, 0, 0), spine=(56, 0, 0))
        away = mod(drop, feet_follow=1, head_follows=1)
        if f < 3:
            p = tween(away, tucked, ease(f / 3))
        else:
            p = tween(tucked, legs, ease(min((f - 3) / 2, 1)))
            p = tween(p, away, ease(min(max((f - 26) / 9, 0), 1)))
        # Three full turns while the drill is out, easing out of the last one.
        k = min(max((f - 2) / 27, 0), 1)
        p["hips"] = (p["hips"][0], -16 * (1 - k) + 1080 * k - 16 * k if k < 1 else -16, 0)
        return p

    # Grab: a long lunge with both arms, head and hips held back. The right hand reaches furthest.
    reach_back = mod(low0, hip=(-0.10, 0, -0.30), hips=(6, -20, 0), spine=(4, 0, 0), hand_L=(-0.40, 0.55, -0.10), hand_R=(-0.45, 0.55, -0.05), foot_L=(0.30, 0.14, 0), foot_R=(-0.34, 0.16, 0))
    snatch = mod(base0, hip=(0.34, 0, -0.30), hips=(10, 14, 0), spine=(4, 14, 0), head=(-8, -10, 0), hand_L=(0.98, -0.22, 0.02), hand_R=(1.0, -0.10, 0.10), aim_L=1, aim_R=1,
                 arm_L=1.55, arm_R=1.65, foot_L=(0.92, 0.12, 0), foot_R=(-0.58, 0.12, 0.10), toe_R=44, wrist_L=(0, 0, 0), wrist_R=(0, 0, 0), thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), tail=(30, 0, 0))
    clutch = mod(snatch, hip=(0.26, 0, -0.26), hips=(16, 0, 0), spine=(20, 0, 0), head=(4, 0, 0), hand_L=(0.62, -0.50, 0.0), hand_R=(0.62, -0.42, -0.12), arm_L=1.05, arm_R=1.05)

    # Hold: the left fist has them by the collar at arm's length, the right one is cocked.
    grip = mod(base0, hip=(0.02, 0, -0.16), hips=(-4, -18, 0), spine=(2, -10, 0), head=(4, 4, 0), hand_L=(0.94, -0.12, 0.32), aim_L=1, arm_L=1.55, hand_R=(-0.10, 0.50, -0.20),
               foot_L=(0.42, 0.14, 0), foot_R=(-0.40, 0.16, 0), wrist_L=(0, 0, 0), wrist_R=(0, 0, 0), thumb_L=(0, 0, 1))

    def hold(t):
        b, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(0.02, 0, -0.16 + 0.02 * b), hand_L=(0.94, -0.12, 0.32 + 0.05 * b), hand_R=(-0.10 + 0.04 * c, 0.50, -0.20 + 0.06 * b), tail=(10, 14 * c, 0))

    # Pummel: a knee to the stomach, pulling the victim onto it.
    knee_back = mod(grip, hip=(-0.04, 0, -0.14), hips=(6, -26, 0), foot_R=(-0.62, 0.12, 0.20), toe_R=50, arm_L=1.62)
    knee_in = mod(grip, hip=(0.30, 0, -0.02), hips=(-26, 20, 0), spine=(-6, -10, 0), head=(14, 0, 0), foot_L=(0.28, 0.14, 0.02), toe_L=10, foot_R=(0.50, 0.02, 0.46), toe_R=50, knee_R=(1, 0, 0.7),
                  arm_L=1.30, hand_L=(0.95, -0.12, 0.24), hand_R=(-0.50, 0.60, 0.0))

    # Forward throw: holds them still for one enormous right hand.
    load = mod(wind, thumb_L=(0, 0, 1), hand_L=(0.94, -0.12, 0.32), aim_L=1, arm_L=1.55, foot_L=(0.44, 0.12, 0.10), hip=(-0.20, 0, -0.18))
    send = mod(haymaker, thumb_L=(0, 0, 1), hand_L=(0.98, -0.15, 0.10), aim_L=1, arm_L=1.30, hip=(0.44, 0, -0.30))

    # Back throw: a suplex. Ducks under, heaves them overhead and bridges right over backward.
    under = mod(low0, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), hip=(0.16, 0, -0.44), hips=(20, 0, 0), spine=(14, 0, 0), head=(-10, 0, 0), hand_L=(0.98, -0.20, 0.06), aim_L=1, arm_L=1.25, hand_R=(0.90, -0.10, -0.25), aim_R=1, arm_R=1.25)
    aloft = {"thumb.L": (-1, 0, 0), "thumb.R": (-1, 0, 0), "hip": (0.06, 0, 0.0), "hips": (-26, 0, 0), "spine": (-22, 0, 0), "head": (-26, 0, 0), "hand.L": (-0.02, -0.10, 1.0), "aim.L": 1, "arm.L": 1.40, "hand.R": (0.10, -0.10, 0.98), "aim.R": 1, "arm.R": 1.40,
             "foot.L": (0.22, 0.18, 0), "foot.R": (-0.16, 0.18, 0), "toe.L": 0, "toe.R": 14, "tail": (30, 0, 0)}
    bridge = {"thumb.L": (0, 0, -1), "thumb.R": (0, 0, -1), "hip": (0.30, 0, -0.26), "hips": (-76, 0, 0), "spine": (-54, 0, 0), "head": (-60, 0, 0), "head_follows": 0.6, "hand.L": (-1.0, -0.05, -0.16), "aim.L": 1, "arm.L": 1.35,
              "hand.R": (-0.98, -0.05, -0.02), "aim.R": 1, "arm.R": 1.35, "foot.L": (0.36, 0.20, 0.02), "foot.R": (0.04, 0.20, 0.06), "toe.L": 20, "toe.R": 30, "knee.L": (1, 0.4, 0.4), "knee.R": (1, 0.4, 0.4), "tail": (60, 0, 0)}

    # Up throw: scoops low, then leaps after the hands, flinging them at the sky.
    scoop = mod(under, hip=(0.10, 0, -0.52), hips=(30, 0, 0), spine=(20, 0, 0), hand_L=(0.92, -0.16, 0.10))
    fling = mod(aloft, hip=(0.04, 0, 0.42), hips=(-8, 0, 0), spine=(-20, 0, 0), head=(-34, 0, 0), arm_L=1.62, arm_R=1.62, foot_L=(0.10, 0.10, 0.62), foot_R=(-0.26, 0.10, 0.34), toe_L=60, toe_R=66)
    settle = mod(coil, hip=(0, 0, -0.36), hand_L=(0.30, 0.80, 0.20), hand_R=(0.20, 0.84, 0.10))

    # Down throw: hoists them high and drives them into the floor with both hands.
    hoist = mod(aloft, hip=(-0.02, 0, 0.06), hips=(-16, 0, 0), spine=(-16, 0, 0), hand_L=(0.36, -0.10, 0.94), hand_R=(0.30, -0.05, 0.96), arm_L=1.45, arm_R=1.45, foot_R=(-0.20, 0.18, 0.10), toe_R=40)
    slam = mod(low0, thumb_L=(0.5, 0, 1), thumb_R=(0.5, 0, 1), hip=(0.20, 0, -0.46), hips=(46, 0, 0), spine=(40, 0, 0), head=(-6, 0, 0), hand_L=(0.80, -0.12, -0.62), aim_L=1, arm_L=1.50, hand_R=(0.84, -0.05, -0.56), aim_R=1, arm_R=1.50,
               foot_L=(0.56, 0.20, 0), foot_R=(-0.44, 0.20, 0.10), toe_R=40, tail=(-40, 0, 0))
    # They are out of his hands on frame 16. His palms come to rest on the floor, not in it.
    pressed = mod(slam, hand_L=(0.86, -0.12, -0.46), hand_R=(0.90, -0.05, -0.42))

    # Getup attack: off the floor onto both hands, one leg scythes in front, the other lashes out behind.
    perch = mod(press, hip=(0.0, 0, -0.44), hips=(40, -20, 0), spine=(20, 0, 0), feet_follow=0, foot_L=(0.10, 0.20, 0.05), foot_R=(-0.40, 0.14, 0.15), hand_L=(0.60, 0.30, -0.70), hand_R=(0.55, 0.36, -0.70))
    mule = {"hip": (0.16, 0, -0.46), "hips": (72, 24, 0), "spine": (16, 0, 0), "head": (-10, 40, 0), "foot.L": (-1.45, 0.02, 0.34), "leg.L": 1.45, "toe.L": 60, "foot.R": (0.16, 0.20, 0.0),
            "knee.R": (1, 0.7, 0), "hand.L": (0.55, 0.30, -0.86), "hand.R": (0.45, 0.40, -0.86), "aim.L": 1, "aim.R": 1, "tail": (20, 20, 0)}

    # Ledge attack: swings himself up between his hands and shoots out over the edge, boots first.
    vault = mod(over, hip=(-0.04, 0, -0.30), hips=(-6, 0, 0), spine=(34, 0, 0), head=(4, 0, 0), foot_L=(0.36, 0.14, 0.44), foot_R=(0.52, 0.04, 0.60), toe_L=0, toe_R=-10, knee_L=(1, 0.5, 0), hand_L=(0.20, 0.50, -0.84), hand_R=(0.10, 0.52, -0.84))
    shoot = mod(slide_kick, hip=(0.24, 0, -0.60), hips=(-58, 20, 0), foot_R=(1.70, -0.05, 0.30))

    out.update({
        "ledge_attack": cue(44, (0, grab), (4, haul), (8, over), (13, vault), (17, shoot), (21, mod(shoot, hip=(0.28, 0, -0.62), leg_R=1.32)), (30, low), (44, idle0)),
        "getup_attack": cue(44, (0, prone), (6, press), (12, perch), (16, sweep), (18, mod(sweep, leg_R=1.32)), (20, perch), (22, mule), (24, mod(mule, leg_L=1.32)), (30, low), (44, idle0)),
        "jab": cue(17, (0, idle0), (1, cock), (2, punch), (4, mod(punch, hip=(0.28, 0, -0.19), arm_R=1.5)), (8, jab_back), (17, idle0)),
        "ftilt": cue(27, (0, idle0), (3, chamber), (5, side_kick), (8, mod(side_kick, hips=(-50, 58, 0), leg_R=1.32)), (13, chamber), (27, idle0)),
        "utilt": cue(23, (0, idle0), (2, dip), (5, scythe(50, 108, 1.40)), (8, scythe(66, 150, 1.50)), (11, scythe(74, 190, 1.40)), (15, mod(dip, foot_R=(0.0, 0.1, 0.3))), (23, idle0)),
        "dtilt": cue(29, (0, low), (4, gather), (7, sweep), (10, mod(sweep, leg_R=1.30)), (17, low), (29, low)),
        "dash_attack": cue(39, (0, push), (4, slide_kick), (17, mod(slide_kick, hip=(0.04, 0, -0.64), hips=(-54, 20, 0), leg_R=1.25)), (26, low), (39, idle0)),
        "fsmash": cue(40, (0, idle0), (6, wind), (9, mod(wind, hip=(-0.38, 0, -0.20), hips=(-24, -80, 0))), (12, haymaker), (16, mod(haymaker, hip=(0.70, 0, -0.36), arm_R=1.55)),
                      (20, mod(haymaker, hip=(0.68, 0, -0.36), arm_R=1.35, foot_R=(-0.70, 0.1, 0.10))), (28, stagger), (40, idle0), by=keys),
        "usmash": (41, flip_kick, 1),
        "dsmash": cue(46, (0, low), (4, hop), (6, split), (10, mod(split, leg_L=1.25, leg_R=1.25)), (15, crash), (30, low), (46, idle0)),
        "shine": cue(39, (0, tense), (1, burst), (4, burst), (9, pulse), (20, mod(pulse, hip=(0, 0, -0.18))), (39, idle0)),
        "nair": cue(44, (0, knees), (2, knees), (4, fly_kick), (7, fly_kick), (10, fly_hold), (17, mod(fly_hold, hips=(-52, 42, 0), spine=(-14, -18, 0), foot_L=(0.10, 0.08, 0.90), hand_L=(-0.40, 0.84, 0.40), hand_R=(-0.74, 0.60, 0.10))),
                      (24, mod(fly_hold, hips=(-42, 36, 0), spine=(-4, -12, 0), foot_L=(-0.10, 0.06, 0.64), hand_L=(-0.05, 0.92, 0.10), hand_R=(-0.50, 0.76, -0.20), leg_R=1.23)), (31, mod(fly_hold, hips=(-36, 32, 0), leg_R=1.18)), (37, knees), (44, drop)),
        "fair": cue(40, (0, knees), (4, mod(knees, spine=(48, -20, 0))), (6, kick_a), (9, kick_a), (12, knees), (15, kick_b), (18, kick_b), (21, twist), (24, kick_c), (28, mod(kick_c, leg_R=1.4)), (34, knees), (40, drop)),
        "bair": cue(34, (0, knees), (2, knees), (4, back_kick), (9, back_hold), (19, mod(back_hold, hips=(60, -12, 0), leg_R=1.25)), (26, knees), (34, drop)),
        "uair": cue(34, *up_air),
        "dair": (42, drill, 1),
        "grab": cue(30, (0, idle0), (4, reach_back), (7, snatch), (9, snatch), (14, clutch), (20, mod(clutch, hip=(0.16, 0, -0.24))), (30, idle0)),
        "catch": cue(8, (0, snatch), (3, mod(snatch, hand_R=(0.70, 0.10, -0.10), arm_R=1.2)), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(18, (0, hold(0)), (3, knee_back), (6, knee_in), (9, knee_in), (18, hold(0))),
        "fthrow": cue(32, (0, hold(0)), (5, load), (9, mod(load, hip=(-0.28, 0, -0.22), hips=(-24, -80, 0))), (12, send), (16, mod(haymaker, hip=(0.62, 0, -0.34), arm_R=1.5)), (23, stagger), (32, idle0)),
        "bthrow": cue(40, (0, hold(0)), (5, under), (11, aloft), (18, bridge), (24, mod(bridge, hand_L=(-0.8, 0.5, -0.3), hand_R=(-0.8, 0.5, -0.3))), (32, low), (40, idle0)),
        "uthrow": cue(32, (0, hold(0)), (5, scoop), (9, aloft), (12, fling), (17, mod(fling, hip=(0.04, 0, 0.48), arm_L=1.4, arm_R=1.4)), (24, settle), (32, idle0)),
        "dthrow": cue(34, (0, hold(0)), (6, hoist), (8, mod(hoist, hip=(-0.02, 0, 0.12))), (12, slam), (16, slam), (19, mod(pressed, hip=(0.20, 0, -0.50))), (26, low), (34, idle0)),
    })
    import anims_flak
    out.update(anims_flak.specials(SimpleNamespace(**{k: x for k, x in locals().items() if k != "out"})))
    return {n: with_fists(n, *spec) for n, spec in out.items()}


# Which hand is a fist while Flak does something: (left, right), 1 for a fist and 0 for an open hand, or
# [(frame, value), ...] when it changes. Without an entry he keeps the hands of his stance.
FISTS = {
    "jab": ([(0, 1), (11, 0)], 1), "ftilt": ([(0, 1), (15, 0)], 1), "utilt": (0, 1), "dtilt": (0, [(0, 0), (18, 1)]), "dash_attack": ([(0, 1), (30, 0)], 1), "fsmash": ([(0, 1), (30, 0)], 1),
    "usmash": ([(0, 1), (30, 0)], 1), "dsmash": ([(0, 1), (32, 0)], 1), "shine": ([(0, 1), (1, 0)], [(0, 1), (1, 0), (26, 1)]), "nair": ([(0, 1), (38, 0)], 1), "fair": ([(0, 1), (35, 0)], 1),
    "bair": ([(0, 1), (28, 0)], 1), "uair": (0, 0), "dair": (0, 0), "grab": ([(0, 0), (8, 1), (22, 0)], [(0, 0), (8, 1)]), "catch": (1, 1), "hold": (1, 1), "pummel": (1, 1),
    "fthrow": ([(0, 1), (14, 0)], 1), "bthrow": ([(0, 1), (16, 0)], [(0, 1), (16, 0), (30, 1)]), "uthrow": ([(0, 1), (11, 0)], [(0, 1), (11, 0), (26, 1)]), "dthrow": ([(0, 1), (12, 0)], [(0, 1), (12, 0), (26, 1)]),
    "getup_attack": (0, [(0, 0), (32, 1)]), "getup": (0, [(0, 0), (18, 1)]), "hurt_ground": (0, [(0, 0), (14, 1)]), "hurt_air": (0, 0), "tumble": (0, 0), "knockdown": (0, 0), "down": (0, 0), "tech": (0, [(0, 0), (16, 1)]),
    "hurt_up": (0, 0), "hurt_down": (0, 0), "bombed": (0, 0), "antic": (0, 1), "win": ([(0, 1), (34, 0)], [(0, 1), (40, 0), (96, 1)]),
    "shield_break": (0, 0), "dizzy": (0, 0), "held": (1, 1), "held_hit": (0, 0), "thrown_f": (0, 0), "thrown_b": (0, 0), "thrown_u": (0, 0), "thrown_d": (0, 0), "helpless": (0, 0), "teeter": (0, 0),
    "ledge_catch": (1, 1), "ledge_hang": (1, 1), "ledge_climb": ([(0, 1), (12, 0)], [(0, 1), (12, 0), (24, 1)]), "ledge_roll": ([(0, 1), (12, 0)], [(0, 1), (12, 0), (24, 1)]), "ledge_jump": ([(0, 1), (8, 0)], 1),
    "ledge_attack": ([(0, 1), (8, 0)], [(0, 1), (8, 0), (26, 1)]),
    "wall_tech": (0, 0), "ceiling_tech": (0, 0),
    "nspecial": ([(0, 0), (6, 1), (25, 0)], 1), "nspecial_air": ([(0, 0), (6, 1), (25, 0)], 1), "sspecial": (0, [(0, 1), (22, 0), (29, 1)]), "sspecial_air": (0, [(0, 1), (22, 0)]),
    "uspecial": ([(0, 0), (4, 1), (73, 0)], 1), "uspecial_air": ([(0, 0), (4, 1), (73, 0)], [(0, 1), (73, 0)]), "uspecial_fly": (1, 1),
}
# While he has the pistol out: (first frame, last frame).
ARMED = {"nspecial": (2, 27), "nspecial_air": (2, 27)}


def with_fists(name, frames, f, *step):
    """The clip with the hands from FISTS, which a pose never mixes: a hand is open or it is not."""
    pick = lambda x, now: x if not isinstance(x, list) else [v for at, v in x if at <= now + 1e-6][-1]
    left, right = FISTS.get(name, (0, 1))
    first, last = ARMED.get(name, (1, 0))
    return (frames, lambda t: {**f(t), "fist.L": pick(left, t * frames), "fist.R": pick(right, t * frames), "gun": 1 if first <= t * frames + 1e-6 <= last else 0}, *step)


# Those that go on from their end to their beginning.
LOOPS = ("idle", "walk", "run", "crouch", "fall", "fast_fall", "helpless", "shield", "teeter", "ledge_hang", "tumble", "down", "dizzy", "hold", "held", "carry_stand", "carry_walk", "carry_fall", "carried")


def bake(rig, blend):
    """Every clip as an action on the rig. Returns the body points of each. blend is his saved model: his limbs are kept out of that shape."""
    tracks = clear.ask_helpers(rig.name.lower(), blend)
    out = {}
    for name, (frames, f, *step) in clips(rig.name, rig.m).items():
        poses = clear.settled(rig, frames, f, *step)
        for p, track in zip(poses, tracks.get(name, ())):
            p.update(clear.pushes(track))
        out[name] = make_clip(rig, name, frames, lambda t: poses[round(t * (len(poses) - 1))], *step)
    return out
