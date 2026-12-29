"""Bruno's special moves. Times are the exact frames in data/moves/bruno.json.

Half of it is wrestling and half of it is showing off. Every one of them starts with something the back row can read:
the arm going round, the hoof on the floor, the elbow held up for everybody to see. b holds the shared poses and helpers
of anims.clips(), t those of anims_bruno.attacks()."""
import math
from rig import flow, tween
from follow import ease             # this one stops at 0 and at 1


def specials(b, t):
    mod, gait = b.mod, t.gait
    ready, crouched, drop, cue, arm, both, spread, leg = t.ready, t.crouched, t.drop, t.cue, t.arm, t.both, t.spread, t.leg
    TAU = 2 * math.pi
    fists = {"fist_L": 1, "fist_R": 1}

    def written(total, f):
        return (total, lambda u: {**f(u * total), "neck_limit": 1}, 1)

    # --- Haymaker ---
    # The arm goes round like a windmill, once every twelve frames, and all of him goes with it. The other hand shows him where it is going to land.
    def windmill(n, base, low=-0.30):
        at = 300 - 30 * (n - 10)            # degrees on the circle: 0 down, 90 ahead, 180 up, 270 behind. Over the top and down in front.
        a = math.radians(at)
        s, c = math.sin(a), math.cos(a)     # ahead, and down
        p = mod(base, hip=(-0.10 + 0.07 * s, 0, low - 0.07 * c), hips=(6 + 7 * s, -26 + 13 * s, 0), spine=(6 + 8 * s, -8 + 12 * s, -5 * c), head=(4, 0, 0),
                hand_L=(0.98, -0.02, 0.10 + 0.05 * c), aim_L=1, arm_L=1.20, fist_L=0, point_L=(0.9, 0, 0.4), thumb_L=(-0.2, -0.9, 0.2), pole_L=(-0.3, 0.8, -0.4))
        return {**p, **arm("R", at, 1.34, 0.42, (-0.3, 1.0, 0.0)), "fist.R": 1, "big.R": 1.12}
    set_ = mod(ready, foot_L=(0.50, 0.22, 0), foot_R=(-0.46, 0.26, 0))
    float_set = mod(drop, foot_L=(0.38, 0.14, 0.36), foot_R=(-0.26, 0.16, 0.44), toe_L=20, toe_R=48)

    def winding(base, first, low):
        def f(n):
            p = windmill(n, base, low)
            # He stamps along with it, heel up as the arm goes over.
            p["toe.R"] = p.get("toe.R", 0) + 9 * (1 + math.cos(math.radians(300 - 30 * (n - 10)) - math.pi))
            return tween(first, p, ease(n / 9)) if n < 9 else p
        return f
    # Behind him, as far back as it goes: he stands on his rear leg and looks at them over his front shoulder. Then the step, and the whole of him behind one fist.
    cocked = {**mod(set_, tilt=-6, hip=(-0.34, 0, -0.36), hips=(4, -58, 0), spine=(2, -30, 0), head=(4, 0, 0), hand_L=(0.90, -0.10, 0.10), aim_L=1, arm_L=1.10, foot_L=(0.42, 0.20, 0.26), toe_L=-14, foot_R=(-0.44, 0.26, 0), **fists), **arm("R", 286, 1.36, 0.30, (-0.3, 0.8, 0.5)), "big.R": 1.2}
    cocked_on = {**mod(cocked, tilt=-9, hip=(-0.40, 0, -0.38), hips=(4, -66, 0), spine=(0, -36, 0), foot_L=(0.50, 0.20, 0.36)), **arm("R", 296, 1.44, 0.28, (-0.3, 0.8, 0.5)), "big.R": 1.3}
    fly = {**mod(ready, tilt=12, hip=(0.20, 0, -0.28), hips=(0, 6, 0), spine=(0, 4, 0), head=(4, 0, 0), hand_L=(0.20, 0.76, -0.10), foot_L=(0.92, 0.20, 0.06), toe_L=-10, foot_R=(-0.56, 0.24, 0.08), toe_R=46, **fists), **arm("R", 40, 1.3, 0.50, (-0.2, 1.0, 0.2)), "big.R": 1.4}
    bang = {**mod(ready, tilt=18, hip=(0.44, 0, -0.34), hips=(-2, 40, 0), spine=(-4, 24, 0), head=(4, 0, 0), hand_L=(-0.50, 0.72, 0.06), aim_L=0, foot_L=(0.98, 0.20, 0), foot_R=(-0.66, 0.22, 0.16), toe_R=62, **fists), **arm("R", 97, 1.80, -0.02, (-0.2, 1.0, 0.1)), "big.R": 1.75}
    bang_on = {**mod(bang, tilt=20, hip=(0.50, 0, -0.38), hips=(4, 50, 0), spine=(2, 30, 0), hand_L=(-0.62, 0.66, 0.16)), **arm("R", 88, 1.74, -0.10, (-0.2, 1.0, 0.1)), "big.R": 1.6}
    # It takes him with it: round over his front foot, the other one off the floor, and a hop to stay up.
    reel = mod(bang, tilt=20, hip=(0.56, 0, -0.36), hips=(18, 70, 0), spine=(18, 34, 0), head=(6, 0, 0), hand_R=(0.56, -0.62, -0.30), aim_R=1, arm_R=1.34, big_R=1.2, hand_L=(-0.70, 0.60, 0.34), foot_L=(0.94, 0.20, 0), foot_R=(-0.30, 0.18, 0.44), toe_R=58)
    hop = mod(reel, tilt=8, hip=(0.44, 0, -0.16), hips=(4, 46, 0), spine=(8, 16, 0), hand_R=(0.30, 0.50, -0.20), aim_R=0, arm_R=1.1, big_R=1, hand_L=(-0.10, 0.90, 0.30), foot_L=(0.72, 0.20, 0.16), toe_L=26, foot_R=(0.0, 0.22, 0.34), toe_R=30)
    caught = mod(ready, hip=(0.14, 0, -0.38), hips=(12, -14, 0), spine=(16, -4, 0), head=(4, 0, 0), hand_L=(0.30, 0.76, -0.20), hand_R=(-0.10, 0.90, 0.0), foot_L=(0.60, 0.22, 0), foot_R=(-0.34, 0.26, 0), **fists)

    # --- Stampede ---
    # Head down, one hoof scraping the floor behind him, twice. He snorts, and then there is no stopping him: horns first and both arms wide open.
    paw = mod(crouched, hip=(-0.14, 0, -0.40), hips=(40, 0, 0), spine=(26, 0, 0), head=(20, 0, 0), hand_L=(0.10, 0.84, -0.30), hand_R=(0.10, 0.84, -0.30), foot_L=(0.36, 0.24, 0), foot_R=(0.06, 0.24, 0.10), **fists)
    paw_back = mod(paw, hip=(-0.08, 0, -0.44), hips=(46, 0, 0), spine=(28, 0, 0), head=(24, 0, 0), hand_L=(-0.10, 0.86, -0.20), hand_R=(-0.10, 0.86, -0.20), foot_R=(-0.62, 0.24, 0.02), toe_R=34)
    paw_up = mod(paw, hip=(-0.16, 0, -0.34), foot_R=(-0.30, 0.24, 0.30), toe_R=40)
    snort = mod(paw, tilt=-4, hip=(-0.26, 0, -0.34), hips=(16, 0, 0), spine=(10, 0, 0), head=(-14, 0, 0), hand_L=(-0.30, 0.86, 0.20), hand_R=(-0.30, 0.86, 0.20), foot_L=(0.40, 0.24, 0.10), toe_L=-14, foot_R=(-0.42, 0.24, 0))

    def charge(n):
        """On and on, eight frames for two steps. The arms are a gate that closes."""
        u = (n - 18) / 11
        fl, tl = gait(u, 0.74, 0.44, 0.38, -8, 64)
        fr, tr = gait(u + 0.5, 0.74, 0.44, 0.38, -8, 64)
        s, c = math.sin(2 * TAU * u), math.cos(TAU * u)
        return mod(crouched, hip=(0.18, 0, -0.30 + 0.07 * s), hips=(50 + 4 * s, 12 * c, 0), spine=(18, -12 * c, 7 * c), head=(40 - 6 * s, 0, 0), hand_L=(0.70, 0.66, -0.34 + 0.08 * c), hand_R=(0.56, 0.72, -0.50 - 0.08 * c), aim_L=1, aim_R=1, arm_L=1.34, arm_R=1.34,
                   point_L=(0.8, -0.5, 0.2), point_R=(0.8, -0.5, 0.0), thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), big_L=1.15, big_R=1.15, pole_L=(-0.4, 1.0, 0.3), pole_R=(-0.4, 1.0, 0.3),
                   foot_L=(fl[0], 0.18, fl[2]), foot_R=(fr[0], 0.18, fr[2]), toe_L=tl, toe_R=tr, fist_L=0, fist_R=0)
    # Nobody there. He digs in his heels, both arms going round for balance.
    heels = mod(crouched, tilt=-14, hip=(-0.30, 0, -0.40), hips=(-6, 0, 0), spine=(4, 0, 0), head=(4, 0, 0), foot_L=(0.66, 0.24, 0), foot_R=(0.36, 0.26, 0), toe_L=-22, toe_R=-18, hand_L=(0.50, 0.80, 0.50), hand_R=(-0.40, 0.86, 0.30))
    heels_on = mod(heels, tilt=-8, hip=(-0.22, 0, -0.46), hips=(6, -8, 0), spine=(12, 0, 0), hand_L=(-0.40, 0.88, 0.30), hand_R=(0.50, 0.80, 0.40))
    teeter = mod(crouched, hip=(0.14, 0, -0.30), hips=(24, -10, 0), spine=(20, 0, 0), head=(6, 0, 0), foot_L=(0.52, 0.22, 0), foot_R=(-0.30, 0.24, 0.10), toe_R=30, hand_L=(0.36, 0.84, 0.10), hand_R=(-0.10, 0.94, 0.20))

    def stampede(n):
        n0 = n
        if n < 18:
            return start(n / 18)
        if n <= 42:
            return tween(snort, charge(n), ease((n - 16) / 4)) if n < 20 else charge(n0)
        return stop((n - 42) / 38)
    start = flow((0, ready), (4 / 18, paw_up), (7 / 18, paw_back), (10 / 18, paw_up), (13 / 18, paw_back), (16 / 18, snort), (1, snort))
    stop = flow((0, charge(42)), (4 / 38, heels), (11 / 38, heels_on), (20 / 38, teeter), (27 / 38, teeter), (1, ready))
    # The same in the air: he winds up with both arms behind him, and throws himself at them flat, like a man off the top rope.
    gather = mod(drop, tilt=-10, hip=(-0.10, 0, 0.04), hips=(14, 0, 0), spine=(20, 0, 0), head=(2, 0, 0), hand_L=(-0.60, 0.70, -0.10), hand_R=(-0.60, 0.70, -0.10), foot_L=(0.42, 0.14, 0.70), foot_R=(0.20, 0.16, 0.62), toe_L=10, toe_R=20, **fists)
    dive = mod(drop, tilt=0, hip=(0.10, 0, 0.26), hips=(72, 0, 0), spine=(4, 0, 0), head=(6, 0, 0), hand_L=(0.80, 0.64, -0.36), hand_R=(0.72, 0.68, -0.40), aim_L=1, aim_R=1, arm_L=1.40, arm_R=1.40, big_L=1.2, big_R=1.2, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1),
               foot_L=leg(-74, 1.22, 0.12), foot_R=leg(-60, 1.16, 0.14), toe_L=78, toe_R=70, knee_L=(0.3, 0.4, -1), knee_R=(0.3, 0.4, -1), fist_L=0, fist_R=0)

    def flying(n):
        s = math.sin(TAU * (n - 18) / 12)
        return mod(dive, foot_L=leg(-74 + 7 * s, 1.22, 0.12), foot_R=leg(-62 - 7 * s, 1.16, 0.14), hand_L=(0.80, 0.64 + 0.06 * s, -0.36), hand_R=(0.72, 0.68 - 0.06 * s, -0.40))
    leap_in = flow((0, drop), (6 / 18, gather), (15 / 18, mod(gather, hip=(-0.14, 0, 0.08), hips=(6, 0, 0), spine=(26, 0, 0))), (1, dive))
    miss = flow((0, flying(42)), (8 / 38, mod(dive, hips=(50, 0, 0), arm_L=1.1, arm_R=1.1, hand_L=(0.70, 0.76, -0.10), hand_R=(0.70, 0.76, -0.10))), (20 / 38, mod(drop, hips=(20, 0, 0))), (1, drop))

    def tackle(n):
        return leap_in(n / 18) if n < 18 else flying(n) if n <= 42 else miss((n - 42) / 38)

    # Has them: up on both hands, down into his knees, and off the floor with the pair of them.
    scoop = {**mod(crouched, hip=(0.14, 0, -0.46), hips=(26, 0, 0), spine=(18, 0, 0), head=(0, 0, 0), foot_L=(0.46, 0.26, 0), foot_R=(-0.40, 0.26, 0.04), toe_R=20), **both(92, 1.20, 0.10), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    aloft = {**t.press_up(1.34, hip=(0.02, 0, -0.56)), "foot.L": (0.36, 0.26, 0), "foot.R": (-0.34, 0.26, 0)}
    push = {**t.press_up(1.40, hip=(0.04, 0, 0.06)), "foot.L": (0.10, 0.18, 0.0), "foot.R": (-0.34, 0.20, 0.04), "toe.L": 56, "toe.R": 66, "hips": (6, -8, 0), "head": (-10, 0, 0)}
    top = {**t.press_up(1.42, hip=(0.0, 0, 0.16)), "hips": (-16, -6, 0), "spine": (-18, 0, 0), "head": (-4, 0, 0), **both(196, 1.40, 0.26), "foot.L": (-0.10, 0.22, 0.60), "foot.R": (-0.24, 0.22, 0.56), "toe.L": 60, "toe.R": 66}

    def coming(n):
        """Down they come. His knees swing forward under him, and whoever he has sees the floor."""
        s, c = math.sin(TAU * (n - 25) / 7), math.cos(TAU * (n - 25) / 7)
        return {**t.press_up(1.38, hip=(0.04, 0, 0.20)), "hips": (4 + 2 * c, -6, 0), "spine": (-8 + 2 * s, 0, 0), "head": (8, 0, 0), **both(178 + 2 * c, 1.38, 0.26), "foot.L": (0.52 + 0.04 * s, 0.26, 0.52), "foot.R": (0.36 - 0.04 * s, 0.28, 0.46), "toe.L": -8, "toe.R": -4}
    bomb = {**mod(crouched, grounded=1, hip=(0.02, 0, -0.68), hips=(26, 0, 0), spine=(34, 0, 0), head=(16, 0, 0), foot_L=(0.72, 0.34, 0.0), foot_R=(0.60, 0.36, 0.0), toe_L=-30, toe_R=-28, knee_L=(1, 0.6, 0.6), knee_R=(1, 0.6, 0.6)), **both(64, 1.44, 0.12), "thumb.L": (0.5, 0, 1), "thumb.R": (0.5, 0, 1)}
    bomb_on = {**mod(bomb, hips=(34, 0, 0), spine=(40, 0, 0), head=(20, 0, 0)), **both(56, 1.38, 0.14)}
    # And then he tells everybody about it, still sitting there.
    howl = mod(bomb, hips=(-10, 0, 0), spine=(-14, 0, 0), head=(-26, 0, 0), aim_L=0, aim_R=0, arm_L=1.05, arm_R=1.05, hand_L=(0.10, 0.70, 0.70), hand_R=(0.10, 0.70, 0.70), pole_L=(0, 1, -0.3), pole_R=(0, 1, -0.3), **fists)
    up_again = mod(crouched, hip=(0.02, 0, -0.52), hips=(26, -6, 0), spine=(22, 0, 0), foot_L=(0.44, 0.26, 0), foot_R=(-0.20, 0.26, 0.04), toe_R=24, hand_L=(0.40, 0.60, -0.50), hand_R=(0.0, 0.80, -0.40))

    def powerbomb(n):
        if n < 25:
            return lift(n / 25)
        if n < 32:
            return coming(n)
        return land(min(1, (n - 32) / 36))
    lift = flow((0, scoop), (5 / 25, {**mod(scoop, hip=(0.06, 0, -0.30), hips=(6, 0, 0)), **both(142, 1.16, 0.20)}), (8 / 25, aloft), (9.5 / 25, aloft), (12 / 25, push), (19 / 25, top), (1, coming(25)))
    land = flow((0, bomb), (2 / 36, bomb_on), (6 / 36, bomb), (12 / 36, howl), (21 / 36, mod(howl, hips=(-14, 0, 0), spine=(-18, 0, 0), head=(-30, 0, 0))), (28 / 36, up_again), (1, ready))

    # --- Twister ---
    # Both arms out, and round he goes: half a turn for every hit, slower where his fists point ahead and behind, so that nobody can say they were not warned.
    def turned(n):
        k = (n - 7) / 7
        whole = math.floor(k + 0.5)
        part = k - whole                    # -0.5 to 0.5, 0 where his arms are in line with the stage
        return -90 - 180 * (whole + part - 0.55 * math.sin(TAU * part) / TAU)

    def spinning(n, floor):
        a = turned(n)
        much = ease((n - 4) / 3)
        s = math.sin(TAU * n / 14)
        p = mod(ready if floor else drop, hip=(0.03 * s, 0, -0.36 if floor else 0.14), hips=(0, a, 0), spine=(-4, -10, 5 * s), head=(4, 0, 0), head_follows=1,
                hand_L=(0.06, 0.99, 0.08), hand_R=(0.06, 0.99, 0.08), aim_L=0, aim_R=0, thumb_L=(0, 0, 0), thumb_R=(0, 0, 0), point_L=(0, 0, 0), point_R=(0, 0, 0), arm_L=1.0 + 0.62 * much, arm_R=1.0 + 0.62 * much, pole_L=(-0.4, 0.2, -0.6), pole_R=(-0.4, 0.2, -0.6), big_L=1.3, big_R=1.3, fist_L=1, fist_R=1)
        if floor:
            up = 0.5 + 0.5 * math.cos(TAU * (n - 7) / 7)
            return mod(p, feet_turn=1, foot_L=(0.10, 0.26, 0.10 * up), foot_R=(-0.06, 0.24, 0.10 * (1 - up)), toe_L=24 * up, toe_R=24 * (1 - up))
        return mod(p, feet_follow=1, foot_L=(0.10, 0.06, 0.10), foot_R=(-0.10, 0.08, 0.34), toe_L=46, toe_R=60)
    END = -90 - 180 * 4                     # where the last half turn leaves him, in degrees
    around = lambda p, **kw: mod(p, **{"hips": (p["hips"][0], p["hips"][1] - 720, p["hips"][2]), "head_follows": 1, **kw})
    coil = mod(crouched, hip=(-0.06, 0, -0.50), hips=(14, 34, 0), spine=(18, 34, 0), head=(4, 0, 0), hand_L=(0.60, -0.30, 0.10), hand_R=(-0.30, 0.76, 0.20), foot_L=(0.30, 0.26, 0), foot_R=(-0.30, 0.26, 0), **fists)
    coil_up = mod(coil, hip=(-0.02, 0, 0.02), foot_L=(0.40, 0.12, 0.66), foot_R=(0.10, 0.14, 0.56))
    # It stops, but his head does not. One step this way, one step that way, and a shake of the horns.
    dizzy1 = around(mod(ready, tilt=16, hip=(0.24, 0.06, -0.30), hips=(16, 14, 8), spine=(18, 6, 12), head=(30, 0, -22), hand_L=(0.44, 0.86, 0.36), hand_R=(-0.50, 0.80, 0.44), foot_L=(0.66, 0.30, 0), foot_R=(-0.10, 0.26, 0.30), toe_R=40))
    dizzy2 = around(mod(ready, tilt=-14, hip=(-0.22, -0.06, -0.26), hips=(-14, -26, -10), spine=(-16, -6, -12), head=(-24, 0, 24), hand_L=(-0.16, 0.90, 0.50), hand_R=(0.40, 0.84, 0.40), foot_L=(0.30, 0.28, 0.34), toe_L=-16, foot_R=(-0.52, 0.28, 0)))
    dizzy3 = around(mod(ready, tilt=6, hip=(0.06, 0, -0.34), hips=(16, -12, 0), spine=(24, 0, 0), head=(40, 0, 8), hand_L=(0.30, 0.50, -0.70), hand_R=(0.24, 0.50, -0.70), foot_L=(0.46, 0.26, 0), foot_R=(-0.36, 0.28, 0)))
    whoa = {**around(mod(drop, hips=(-8, -10, 6), spine=(-10, 0, 6), head=(-6, 0, -10), foot_L=(0.26, 0.14, 0.30), foot_R=(-0.16, 0.16, 0.16), toe_L=30, toe_R=44)), **{k: x for k, x in mod(drop, hand_L=(0.10, 0.80, 0.70), hand_R=(-0.10, 0.84, 0.60)).items() if k[:4] == "hand"}}

    def twister(first, wound, floor, last):
        def f(n):
            if n < 6:
                return tween(first, wound, ease(n / 3)) if n < 3 else tween(wound, spinning(n, floor), ease((n - 3) / 3))
            if n <= 31:
                return spinning(n, floor)
            return last((n - 31) / 27)
        return f
    on_foot = flow((0, spinning(31, True)), (5 / 27, dizzy1), (12 / 27, dizzy2), (19 / 27, dizzy3), (1, around(ready)))
    in_air = flow((0, spinning(31, False)), (7 / 27, whoa), (16 / 27, mod(whoa, hips=(4, -734, -4), spine=(2, 0, -4))), (1, around(drop)))

    # --- Top Rope ---
    # Off the mat with both fists, somebody's chin on the way. Up there he shows the elbow to the whole house, slaps it, and drops it.
    squat = mod(crouched, hip=(-0.06, 0, -0.62), hips=(34, 0, 0), spine=(30, 0, 0), head=(6, 0, 0), hand_L=(-0.40, 0.70, -0.20), hand_R=(-0.40, 0.70, -0.20), foot_L=(0.24, 0.26, 0), foot_R=(-0.24, 0.26, 0), **fists)
    burst = {**mod(drop, hip=(0.10, 0, 0.10), hips=(2, -10, 0), spine=(-4, 0, 0), head=(-10, 0, 0), foot_L=(0.40, 0.16, 0.50), foot_R=(-0.34, 0.16, 0.02), toe_L=16, toe_R=74, **fists), **both(128, 1.44, 0.30)}
    rising = {**mod(burst, hip=(0.06, 0, 0.14), hips=(-8, -10, 0), spine=(-14, 0, 0)), **both(170, 1.40, 0.34)}
    show = mod(drop, tilt=-6, hip=(0.0, 0, 0.18), hips=(-10, 10, 0), spine=(-10, 10, -6), head=(6, 0, 0), hand_R=(-0.16, 0.46, 0.46), pole_R=(0.9, 0.5, 1.0), arm_R=1.24, hand_L=(0.66, 0.44, 0.70), pole_L=(-0.2, 1, -0.4), foot_L=(0.36, 0.14, 0.74), foot_R=(-0.12, 0.16, 0.70), toe_L=10, toe_R=40, fist_R=1, fist_L=0)
    slap = mod(show, hip=(0.0, 0, 0.22), hips=(-6, 16, 0), spine=(-4, 14, -8), hand_L=(0.62, -0.44, 0.66), arm_L=1.1, foot_L=(0.40, 0.14, 0.84), foot_R=(-0.06, 0.16, 0.80))
    hoist = mod(show, tilt=-12, hip=(-0.06, 0, 0.32), hips=(-22, 0, 0), spine=(-22, 4, -8), hand_R=(-0.30, 0.50, 0.66), pole_R=(0.5, 0.6, 1.2), arm_R=1.34, hand_L=(0.80, 0.40, 0.0), foot_L=(0.44, 0.14, 0.94), foot_R=(0.0, 0.16, 0.90))

    def falling(n):
        """Elbow first, his whole weight on top of it, the legs up behind him."""
        s = math.sin(TAU * (n - 20) / 10)
        return mod(drop, hip=(-0.16, 0, 0.40), hips=(56, 40, 0), spine=(18, 18, 0), head=(20, 0, 0), hand_R=(0.18, 0.26, 0.40), pole_R=(1.0, 0.1, -0.1), arm_R=1.44, hand_L=(-0.50, 0.76, 0.60 + 0.05 * s), arm_L=1.1,
                   foot_L=leg(-96 + 6 * s, 1.10, 0.14), foot_R=leg(-70 - 6 * s, 1.0, 0.16), toe_L=80, toe_R=70, knee_L=(0.3, 0.4, -1), knee_R=(0.3, 0.4, -1), fist_R=1, fist_L=1)

    def elbow_drop(n):
        return wait_for_it(n / 18) if n < 18 else tween(hoist, falling(n), ease((n - 16.5) / 3)) if n < 20 else falling(n)
    wait_for_it = flow((0, drop), (5 / 18, show), (9 / 18, mod(show, hip=(0, 0, 0.20))), (12 / 18, slap), (16 / 18, hoist), (1, tween(hoist, falling(18), ease(0.5))))
    splat = mod(crouched, grounded=1, hip=(-0.10, 0, -0.66), hips=(78, 24, 0), spine=(14, 10, 0), head=(26, 0, 0), hand_R=(0.20, 0.30, 0.44), pole_R=(0.8, 0.5, 0.2), arm_R=1.20, hand_L=(-0.40, 0.80, 0.50), foot_L=leg(-100, 1.10, 0.18), foot_R=leg(-84, 1.10, 0.20), toe_L=80, toe_R=80, knee_L=(0.3, 0.4, -1), knee_R=(0.3, 0.4, -1), **fists)
    bounce = mod(splat, hip=(-0.08, 0, -0.56), hips=(66, 20, 0), foot_L=leg(-88, 1.06, 0.18), foot_R=leg(-72, 1.0, 0.20))
    flat = mod(splat, hips=(80, 14, 0), spine=(4, 4, 0), hand_L=(0.50, 0.80, 0.10), foot_L=leg(-78, 1.14, 0.18), foot_R=leg(-76, 1.12, 0.20))
    knee = mod(crouched, hip=(-0.08, 0, -0.56), hips=(36, -10, 0), spine=(26, 0, 0), head=(6, 0, 0), foot_L=(0.40, 0.26, 0), foot_R=(-0.42, 0.26, 0.10), toe_R=52, hand_L=(0.54, 0.50, -0.46), hand_R=(0.30, 0.60, -0.60), **fists)

    out = {
        "nspecial": written(34, winding(set_, ready, -0.30)),
        "nspecial_hit": cue(50, (0, {**windmill(12, set_), "big.R": 1.12}), (3, cocked), (6, cocked_on), (7.5, fly), (9, bang), (12, bang_on), (18, reel), (25, hop), (32, caught), (50, ready)),
        "sspecial": written(80, stampede),
        "sspecial_air": written(80, tackle),
        "sspecial_slam": written(68, powerbomb),
        "uspecial": written(58, twister(ready, coil, True, on_foot)),
        "uspecial_air": written(58, twister(drop, coil_up, False, in_air)),
        "dspecial": cue(40, (0, ready), (5, squat), (7, mod(squat, hip=(-0.04, 0, -0.66))), (9.5, burst), (13, rising), (19, show), (25, mod(show, hip=(0, 0, 0.20))), (40, mod(show, hip=(0, 0, 0.20)))),
        "dspecial_drop": written(80, elbow_drop),
        "dspecial_land": cue(52, (0, splat), (3, mod(splat, hip=(-0.10, 0, -0.68))), (8, bounce), (13, flat), (25, flat), (36, knee), (52, ready)),
    }
    return out
