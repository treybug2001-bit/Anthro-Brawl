"""Ringmaster Magnus's attacks and special moves. Times are the exact frames in data/moves/magnus.json.

He is fought, never played, so every blow of his is one big enough to be read from across the ring: first all of him goes
the other way, then it comes, and then he needs a moment. His right fist never lets go of the whip. Where its thong goes
while it strikes is written here as well (lash1 to lash3, see STAND in rig.py); the rest of the time the game lets it hang."""
import math
from rig import flow, tween
from follow import ease             # this one stops at 0 and at 1

TAU = 2 * math.pi
SHOULDERS = 1.30                    # how high the circles of his arms and his whip have their middle, in tens of game units


def lashed(pose, *points, much=1.0):
    """The thong runs through these three places: forward, left, up."""
    return {**pose, "lash": much, "lash1": points[0], "lash2": points[1], "lash3": points[2]}


def ring(pose, *turns, much=1.0, side=-0.10, lift=0.0):
    """The same on a circle round his shoulders: three times (degrees, how far). 0 is down, 90 ahead, 180 up, 270 behind."""
    at = lambda a, r: (math.sin(math.radians(a)) * r, side, SHOULDERS + lift - math.cos(math.radians(a)) * r)
    return lashed(pose, *[at(*t) for t in turns], much=much)


def flat(pose, heading, *spots, much=1.0):
    """The same level round him: three times (degrees behind the first, how far, how high). heading 0 is ahead, 90 to his left, 180 behind."""
    at = lambda lag, r, z: (math.cos(math.radians(heading - lag)) * r, math.sin(math.radians(heading - lag)) * r, z)
    return lashed(pose, *[at(*s) for s in spots], much=much)


def loose(pose, like=None):
    """The thong hangs from the handle. like is the pose it is coming from or going to, so that it knows the way."""
    return {**pose, **({k: x for k, x in like.items() if k.startswith("lash")} if like else {}), "lash": 0}


def attacks(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, low, drop, ready = b.mod, b.low0, b.float_, b.idle0

    def cue(total, *steps):
        """Speed carries through the poses of a blow, so it never brakes half way."""
        return (total, flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in steps]), 1)

    def written(total, f):
        return (total, lambda u: {**f(u * total), "neck_limit": 1}, 1)

    def arm(side, degrees, size=1.3, out=0.04, pole=(-0.3, 0.9, -0.4)):
        """One straight arm on a circle in the world. 0 is down, 90 straight ahead, 180 up, 270 behind."""
        a = math.radians(degrees)
        return {"hand." + side: (math.sin(a), out, -math.cos(a)), "aim." + side: 1, "arm." + side: size, "pole." + side: pole}

    def both(degrees, size=1.3, grip=-0.10):
        """Both fists together on that circle."""
        return {**arm("L", degrees, size, grip, (-0.4, 1.0, -0.3)), **arm("R", degrees, size, grip, (-0.4, 1.0, -0.3))}

    def whip_arm(degrees, size=1.3, out=0.10, ahead=30):
        """The whip arm on the circle. The handle points the way the arm does, a little further round."""
        a = math.radians(degrees + ahead)
        return {**arm("R", degrees, size, out, (-0.2, 1.0, 0.2)), "thumb.R": (math.sin(a), 0, -math.cos(a))}
    fists = {"fist_L": 1}
    claws = {"fist_L": 0, "point_L": (0, 0, 0), "thumb_L": (0, 0, 0)}
    crouched = low
    # Nothing of his stance that only holds while he stands there.
    plain = mod(ready, aim_L=0, point_L=(0, 0, 0), thumb_L=(0, 0, 0), thumb_R=(0, 0, 0))

    # --- On the ground ---
    # Jab: a paw. From wide behind his ear, across their face, and on to the other hip.
    paw_load = mod(plain, tilt=-5, hip=(-0.18, 0, -0.16), hips=(0, 16, 0), spine=(-4, 26, 0), head=(4, 0, 0), hand_L=(-0.20, 0.84, 0.52), arm_L=1.15, hand_R=(0.26, 0.60, -0.50), foot_L=(0.30, 0.22, 0.05), foot_R=(-0.42, 0.24, 0), **claws)
    paw = mod(plain, tilt=8, hip=(0.24, 0, -0.24), hips=(2, -50, 0), spine=(6, -30, 0), head=(4, 0, 0), aim_L=1, hand_L=(1.0, -0.04, 0.02), arm_L=1.46, pole_L=(-0.1, 0.9, 0.4), point_L=(0.5, -0.2, -0.5), thumb_L=(0, 0, 1), hand_R=(-0.34, 0.74, -0.34), foot_L=(0.74, 0.20, 0), foot_R=(-0.50, 0.24, 0.10), toe_R=34)
    paw_on = mod(paw, hip=(0.26, 0, -0.28), hips=(6, -62, 0), spine=(12, -40, 0), hand_L=(0.78, -0.50, -0.36), arm_L=1.34)
    paw_end = mod(paw, tilt=4, hip=(0.18, 0, -0.24), hips=(6, -58, 0), spine=(12, -30, 0), hand_L=(0.50, -0.40, -0.74), arm_L=1.05, point_L=(0, 0, 0))

    # Forward tilt: the crack of the whip. He leans right back behind an arm that shows them where, and the thong comes over his hat.
    show = dict(aim_L=1, hand_L=(0.96, 0.02, 0.10), arm_L=1.10, point_L=(0.9, 0, 0.3), thumb_L=(-0.3, 0.3, 0.9))
    crack_back = ring({**mod(plain, tilt=-4, hip=(-0.20, 0, -0.18), hips=(0, -60, 0), spine=(-2, -20, 0), head=(4, 0, 0), foot_L=(0.44, 0.20, 0.12), foot_R=(-0.44, 0.26, 0), **show), **whip_arm(266, 1.10)}, (270, 1.5), (262, 2.4), (256, 3.2), much=0.8)
    crack_load = ring({**mod(plain, tilt=-10, hip=(-0.34, 0, -0.24), hips=(-2, -74, 0), spine=(-4, -28, 0), head=(6, 0, 0), foot_L=(0.52, 0.20, 0.26), toe_L=-14, foot_R=(-0.46, 0.26, 0), **show), **whip_arm(240, 1.20)}, (244, 1.6), (236, 2.7), (230, 3.6))
    crack_over = ring({**mod(plain, tilt=2, hip=(0.02, 0, -0.20), hips=(2, -24, 0), spine=(2, 0, 0), head=(6, 0, 0), foot_L=(0.80, 0.20, 0.06), toe_L=-10, foot_R=(-0.48, 0.24, 0.06), toe_R=24, hand_L=(0.30, 0.70, 0.0)), **whip_arm(172, 1.35)}, (186, 1.8), (200, 2.6), (216, 3.3))
    crack = ring({**mod(plain, tilt=12, hip=(0.34, 0, -0.30), hips=(6, 14, 0), spine=(4, 22, 0), head=(4, 0, 0), foot_L=(0.90, 0.20, 0), foot_R=(-0.56, 0.24, 0.16), toe_R=52, hand_L=(-0.46, 0.74, 0.10)), **whip_arm(98, 1.50, 0.0, 0)}, (88, 2.0), (85, 3.2), (82, 4.4))
    crack_on = ring({**crack, **whip_arm(92, 1.44, 0.0, 0), "hip": (0.37, 0, -0.32)}, (84, 2.0), (82, 3.2), (80, 4.5))
    crack_drop = ring({**mod(crack, tilt=7, hip=(0.30, 0, -0.30), hips=(8, 6, 0), spine=(8, 12, 0)), **whip_arm(64, 1.18, 0.1, 0)}, (74, 1.7), (68, 2.6), (64, 3.3), much=0.6)

    # Up tilt: one great circle over the hat, from the floor in front of him to the floor behind. The same on both sides.
    over_load = ring({**mod(crouched, hip=(-0.06, 0, -0.44), hips=(26, 8, 0), spine=(26, 14, 0), head=(4, 0, 0), hand_L=(-0.30, 0.66, -0.30)), **whip_arm(24, 0.95, 0.2)}, (40, 1.0), (50, 1.7), (58, 2.3), much=0.5)
    over_front = ring({**mod(plain, tilt=8, hip=(0.08, 0, -0.26), hips=(10, 0, 0), spine=(4, 4, 0), head=(-6, 0, 0), hand_L=(-0.40, 0.70, -0.10), foot_L=(0.48, 0.22, 0), foot_R=(-0.44, 0.24, 0.08), toe_R=30), **whip_arm(104, 1.40)}, (100, 1.9), (90, 2.8), (80, 3.5))
    over_top = ring({**mod(plain, tilt=-4, hip=(0.04, 0, 0.04), hips=(-8, 0, 0), spine=(-10, 0, 0), head=(-20, 0, 0), hand_L=(-0.10, 0.86, 0.0), foot_L=(0.34, 0.20, 0.08), foot_R=(-0.32, 0.22, 0.10), toe_L=30, toe_R=44), **whip_arm(180, 1.60)}, (180, 2.0), (174, 3.0), (166, 3.8))
    over_back = ring({**mod(plain, tilt=-12, hip=(-0.06, 0, -0.14), hips=(-10, -24, 0), spine=(-12, -14, 0), head=(4, 0, 0), hand_L=(0.50, 0.66, 0.16), foot_L=(0.42, 0.22, 0.05), toe_L=-8, foot_R=(-0.42, 0.24, 0)), **whip_arm(258, 1.46)}, (258, 1.9), (256, 2.9), (252, 3.6))
    over_end = ring({**mod(plain, tilt=-4, hip=(-0.06, 0, -0.20), hips=(0, -36, 0), spine=(0, -12, 0), head=(4, 0, 0), hand_L=(0.56, 0.44, -0.10)), **whip_arm(300, 1.10)}, (286, 1.5), (284, 2.3), (288, 2.9), much=0.4)

    # Down tilt: down on one knee, and the thong mows the floor from behind him, past the crowd, to far out in front.
    mow_load = lashed(mod(crouched, hip=(-0.20, 0, -0.52), hips=(14, -60, 0), spine=(18, -22, 0), head=(4, 0, 0), hand_R=(-0.70, 0.70, -0.10), aim_R=1, arm_R=1.15, thumb_R=(-1, 0.2, 0), foot_L=(0.44, 0.24, 0), foot_R=(-0.40, 0.28, 0.05), **show), (-1.5, -0.5, 0.66), (-2.3, -0.7, 0.34), (-3.0, -0.6, 0.14), much=0.9)
    mow_side = lashed(mod(crouched, tilt=6, hip=(0.02, 0, -0.60), hips=(22, -30, 0), spine=(18, -8, 0), head=(6, 0, 0), hand_R=(0.20, 1.0, -0.30), aim_R=1, arm_R=1.30, thumb_R=(0, 1, 0), hand_L=(0.20, 0.66, -0.30), foot_L=(0.56, 0.24, 0), foot_R=(-0.48, 0.28, 0.08), toe_R=36), (0.5, -1.5, 0.40), (0.2, -2.4, 0.20), (-0.5, -3.1, 0.12))
    mow = lashed(mod(crouched, tilt=10, hip=(0.18, 0, -0.62), hips=(26, 22, 0), spine=(18, 24, 0), head=(12, 0, 0), hand_R=(1.0, 0.0, -0.42), aim_R=1, arm_R=1.50, thumb_R=(1, 0, -0.2), hand_L=(-0.50, 0.70, 0.10), foot_L=(0.70, 0.24, 0), foot_R=(-0.60, 0.26, 0.12), toe_R=48), (1.9, -0.2, 0.36), (3.1, -0.1, 0.16), (4.2, 0.0, 0.12))
    mown = lashed(mod(mow, hips=(24, 40, 0), spine=(16, 30, 0), hand_R=(0.84, -0.44, -0.36), arm_R=1.36), (1.7, 0.7, 0.34), (2.8, 1.2, 0.16), (3.8, 1.3, 0.12))

    # Dash attack: the whole lion behind one shoulder.
    ram_load = mod(b.push, hip=(-0.02, 0, -0.34), hips=(18, 10, 0), spine=(16, 16, 0), head=(6, 0, 0), hand_L=(0.30, 0.60, -0.20), hand_R=(-0.40, 0.76, -0.20), **fists)
    ram = mod(b.push, tilt=20, hip=(0.44, 0, -0.24), hips=(6, -76, 0), spine=(4, -26, 0), head=(6, 0, 0), aim_L=1, hand_L=(0.62, -0.50, -0.44), arm_L=1.0, pole_L=(1.0, 0.5, 0.3), hand_R=(-0.72, 0.60, 0.10), foot_L=(0.44, 0.14, 0.10), foot_R=(-0.92, 0.16, 0.34), toe_R=72, **fists)
    ram_on = mod(ram, tilt=16, hip=(0.46, 0, -0.28), foot_L=(-0.60, 0.14, 0.26), toe_L=60, foot_R=(0.40, 0.18, 0.16), toe_R=0)
    ram_stop = mod(crouched, tilt=-6, hip=(-0.10, 0, -0.42), hips=(4, -44, 0), spine=(10, -12, 0), head=(4, 0, 0), hand_L=(0.60, 0.50, -0.10), hand_R=(-0.50, 0.76, 0.10), foot_L=(0.76, 0.22, 0), toe_L=-16, foot_R=(-0.28, 0.26, 0), fist_L=0)

    # Forward smash: up on his toes with both fists over his hat, for all to see, and then the floor gives way.
    gather = {**mod(crouched, hip=(-0.14, 0, -0.50), hips=(24, -20, 0), spine=(26, -6, 0), head=(4, 0, 0), foot_L=(0.36, 0.24, 0), foot_R=(-0.38, 0.26, 0), **fists), **both(30, 0.95, 0.10)}
    tower = {**mod(plain, tilt=-8, hip=(-0.16, 0, 0.06), hips=(-10, -20, 0), spine=(-14, -6, 0), head=(2, 0, 0), foot_L=(0.30, 0.22, 0.12), foot_R=(-0.36, 0.24, 0.06), toe_L=20, toe_R=30, **fists), **both(198, 1.30, 0.06)}
    tower_on = {**mod(tower, tilt=-14, hip=(-0.24, 0, 0.08), hips=(-14, -20, 0), spine=(-18, -6, 0), foot_L=(0.38, 0.22, 0.30), toe_L=0), **both(214, 1.34, 0.06)}
    falling = {**mod(plain, tilt=8, hip=(0.16, 0, -0.10), hips=(8, -14, 0), spine=(6, -4, 0), head=(6, 0, 0), foot_L=(0.70, 0.22, 0.12), foot_R=(-0.44, 0.24, 0.10), toe_R=36, **fists), **both(138, 1.46, 0.06)}
    smash = {**mod(crouched, tilt=10, hip=(0.34, 0, -0.50), hips=(36, -10, 0), spine=(28, -4, 0), head=(16, 0, 0), foot_L=(0.84, 0.26, 0), foot_R=(-0.52, 0.28, 0.12), toe_R=48, **fists), **both(60, 1.42, 0.06)}
    smashed = {**mod(smash, hip=(0.34, 0, -0.56), hips=(40, -10, 0), spine=(32, -4, 0)), **both(54, 1.36, 0.06)}
    heave_up = {**mod(crouched, hip=(0.20, 0, -0.44), hips=(24, -16, 0), spine=(24, -4, 0), head=(4, 0, 0), foot_L=(0.66, 0.24, 0), foot_R=(-0.42, 0.26, 0.05), toe_R=20, **fists), **both(44, 1.10, 0.20)}

    # Up smash: the thong goes round over his hat like a lasso, three times, and then straight up.
    def lasso(n):
        whirl, high = min(1.0, max(0.0, (n - 8) / 8)), 2.72
        a = -140 + 60 * (n - 8)
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        p = {**mod(plain, tilt=-2, hip=(0.03 * c, 0.03 * s, -0.10 + 0.03 * math.sin(TAU * n / 12)), hips=(2 + 3 * c, -14 + 8 * s, 3 * s), spine=(-6, -4 + 8 * s, 3 * s), head=(-8, 0, 0), hand_L=(-0.10, 0.50, -0.66), pole_L=(-0.3, 1, 0), foot_L=(0.36, 0.22, 0), foot_R=(-0.36, 0.24, 0)),
             **whip_arm(178 + 9 * c, 1.34, 0.06 - 0.10 * s, 0)}
        at = lambda lag, r, z: (math.cos(math.radians(a - lag)) * r, math.sin(math.radians(a - lag)) * r - 0.2, z)
        return lashed(p, at(20, 1.0, high), at(52, 2.0, high + 0.06), at(90, 2.7, high), much=ease(whirl))
    spire_load = ring({**mod(plain, tilt=0, hip=(0, 0, -0.34), hips=(14, -10, 0), spine=(14, 0, 0), head=(-14, 0, 0), hand_L=(0.30, 0.66, -0.40)), **whip_arm(120, 1.0)}, (150, 1.4), (176, 2.0), (214, 2.3))
    spire = ring({**mod(plain, tilt=-4, hip=(0, 0, 0.10), hips=(-8, 0, 0), spine=(-12, 0, 0), head=(-28, 0, 0), hand_L=(-0.16, 0.66, -0.56), foot_L=(0.24, 0.20, 0.10), foot_R=(-0.26, 0.22, 0.12), toe_L=40, toe_R=46), **whip_arm(178, 1.66, 0.06, 0)}, (178, 2.1), (179, 3.2), (180, 4.3))
    spire_end = ring({**mod(spire, hip=(0, 0, -0.10), toe_L=0, toe_R=10, foot_L=(0.32, 0.22, 0), foot_R=(-0.32, 0.24, 0.03), head=(-10, 0, 0)), **whip_arm(160, 1.16)}, (172, 1.8), (184, 2.4), (200, 2.6), much=0.5)

    def rings(n):
        if n < 8:
            return tween(loose(ready, lasso(0)), {**lasso(8), "lash": 0}, ease(n / 8))
        if n < 35:
            return lasso(n)
        return flow((35, lasso(35)), (37.5, spire_load), (40, spire), (44, spire), (50, spire_end), (56, loose(mod(plain, hip=(0, 0, -0.18)), spire_end)), (70, loose(ready, spire_end)))(n)

    # Down smash: once round on his heel, with the thong level behind him: first those in front, then those behind.
    def turned_round(n):
        u = ease((n - 12) / 20) if n < 32 else 1.0
        return -150 + 474 * u           # where the whip points. 0 is ahead, 180 behind him
    def reaper(n):
        at = turned_round(n)
        k = at / 360
        p = mod(plain, tilt=0, hip=(-0.02, 0, -0.44), hips=(-6, at + 76, 0), spine=(6, 10, 0), head=(6, 0, 0), head_follows=1, feet_turn=1, foot_L=(0.26, 0.26, 0.10 * max(0.0, math.sin(TAU * k))), foot_R=(-0.26, 0.26, 0.10 * max(0.0, -math.sin(TAU * k))), hand_R=(0.16, 1.0, -0.16), arm_R=1.40, thumb_R=(0, 1, 0), hand_L=(-0.10, 0.86, 0.16))
        return flat(p, at, (8, 2.0, 0.92), (20, 3.1, 0.78), (34, 4.0, 0.62))
    reap_load = flat(mod(plain, tilt=-2, hip=(-0.10, 0, -0.34), hips=(6, -78, 0), spine=(6, -30, 0), head=(4, 0, 0), hand_L=(0.70, 0.10, 0.0), hand_R=(-0.50, 0.90, 0.10), arm_R=1.15, thumb_R=(-1, 0, 0), foot_L=(0.36, 0.24, 0), foot_R=(-0.38, 0.26, 0)), -165, (0, 1.6, 1.0), (4, 2.4, 0.7), (10, 3.1, 0.3), much=0.9)
    ready_round = mod(ready, hips=(ready["hips"][0], ready["hips"][1] + 360, ready["hips"][2]))

    def reap(n):
        first = reaper(13)
        if n < 13:
            # His feet and his face are still where they were when he starts to turn.
            p = flow((0, loose(ready, reap_load)), (8, reap_load), (13, {**reap_load, **{k: first[k] for k in ("lash1", "lash2", "lash3", "lash")}}))(n)
            return {**p, "head_follows": ease((n - 8) / 5), "feet_turn": ease((n - 8) / 5)}
        if n < 32:
            return tween({**reap_load, **{k: first[k] for k in ("lash1", "lash2", "lash3", "lash", "hips")}, "head_follows": 1, "feet_turn": 1}, reaper(n), ease((n - 13) / 3))
        end = reaper(32)
        rest = mod(ready_round, hip=(-0.02, 0, -0.30))
        p = flow((32, end), (38, flat(mod(end, hips=(4, 330, 0), spine=(10, 0, 0), arm_R=1.1, hand_R=(-0.10, 0.90, -0.50)), 330, (10, 1.5, 0.7), (24, 2.2, 0.4), (40, 2.8, 0.2), much=0.5)), (46, loose(rest, end)), (64, loose(ready_round, end)))(n)
        left = 1 - ease((n - 34) / 8)
        return {**p, "head_follows": left, "feet_turn": left}

    # Neutral air: the same ring of leather round him, in the air.
    def halo(n):
        u = ease((n - 5) / 22)
        at = -150 + 474 * u
        p = mod(drop, hip=(0, 0, 0.06), hips=(0, at + 76, 0), spine=(4, 8, 0), head=(4, 0, 0), head_follows=1, hand_R=(0.16, 1.0, 0.0), arm_R=1.36, thumb_R=(0, 1, 0), hand_L=(-0.10, 0.92, 0.20), foot_L=(0.20, 0.14, 0.50), foot_R=(-0.10, 0.14, 0.42), toe_L=36, toe_R=44)
        return flat(p, at, (8, 1.9, 1.16), (20, 2.8, 1.02), (34, 3.5, 0.90))
    drop_round = mod(drop, hips=(drop["hips"][0], drop["hips"][1] + 360, 0), head_follows=1)

    def round_about(n):
        if n < 7:
            return tween(loose(mod(drop, head_follows=1), halo(7)), halo(7), ease(n / 7))
        if n < 27:
            return halo(n)
        return flow((27, halo(27)), (34, loose(drop_round, halo(27))), (48, loose(drop_round, halo(27))))(n)

    # --- Grab, hold and throws: the left hand holds, always ---
    reach_back = mod(crouched, hip=(-0.24, 0, -0.38), hips=(4, 26, 0), spine=(8, 22, 0), head=(4, 0, 0), hand_L=(-0.20, 0.84, 0.20), arm_L=1.1, hand_R=(0.10, 0.70, -0.40), foot_L=(0.36, 0.22, 0.05), foot_R=(-0.42, 0.26, 0), **claws)
    snatch = mod(plain, tilt=8, hip=(0.34, 0, -0.34), hips=(12, -44, 0), spine=(12, -22, 0), head=(4, 0, 0), aim_L=1, hand_L=(1.0, -0.04, 0.0), arm_L=1.60, thumb_L=(0, 0, 1), hand_R=(-0.40, 0.72, -0.20), foot_L=(0.94, 0.22, 0), foot_R=(-0.60, 0.26, 0.14), toe_R=48)
    clutch = mod(snatch, hip=(0.18, 0, -0.30), hips=(12, -20, 0), spine=(18, -6, 0), hand_L=(0.84, -0.26, -0.16), arm_L=1.10, hand_R=(-0.20, 0.66, -0.50), fist_L=1)
    grip = mod(plain, hip=(-0.04, 0, -0.12), hips=(-2, -30, 0), spine=(-2, -10, 0), head=(6, 0, 0), aim_L=1, hand_L=(0.96, -0.06, 0.06), arm_L=1.26, thumb_L=(0, 0, 1), fist_L=1, hand_R=(-0.16, 0.56, -0.66), foot_L=(0.44, 0.22, 0), foot_R=(-0.44, 0.26, 0))

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(-0.04, 0, -0.12 + 0.016 * s), hand_L=(0.96, -0.06, 0.06 + 0.03 * s), hand_R=(-0.16, 0.56, -0.66 + 0.04 * c))
    # Pummel: he roars in their face, from as close as it gets.
    bite_load = mod(grip, tilt=-6, hip=(-0.14, 0, -0.12), hips=(-8, -26, 0), spine=(-12, -8, 0), head=(-12, 0, 0), arm_L=1.36)
    bite = mod(grip, tilt=8, hip=(0.18, 0, -0.20), hips=(14, -20, 0), spine=(20, -4, 0), head=(16, 0, 0), arm_L=1.04, hand_R=(-0.50, 0.70, -0.20))
    # Forward throw: once back past his ear like a sack, and off they go.
    hurl_load = {**mod(grip, tilt=-10, hip=(-0.24, 0, -0.20), hips=(-6, 20, 0), spine=(-8, 24, 0), head=(6, 0, 0), foot_L=(0.48, 0.22, 0.20), toe_L=-10, hand_R=(0.40, 0.66, -0.20)), **arm("L", 196, 1.20, 0.10), "thumb.L": (-1, 0, 0), "fist.L": 1}
    hurl = {**mod(grip, tilt=12, hip=(0.32, 0, -0.28), hips=(8, -56, 0), spine=(8, -30, 0), head=(4, 0, 0), foot_L=(0.86, 0.22, 0), foot_R=(-0.56, 0.26, 0.14), toe_R=48, hand_R=(-0.56, 0.70, 0.0)), **arm("L", 98, 1.50, 0.0), "thumb.L": (0, 0, 1), "fist.L": 0}
    hurled = {**mod(hurl, hip=(0.34, 0, -0.34), hips=(14, -66, 0), spine=(16, -34, 0)), **arm("L", 50, 1.20, -0.20)}
    # Back throw: round behind him without looking.
    toss = {**mod(grip, tilt=-12, hip=(-0.10, 0, -0.16), hips=(-10, 14, 0), spine=(-14, 20, 0), head=(0, 0, 0), foot_L=(0.38, 0.22, 0.06), toe_L=-12, foot_R=(-0.40, 0.26, 0), hand_R=(0.50, 0.60, -0.30)), **arm("L", 252, 1.44, 0.04), "thumb.L": (0, 0, -1), "fist.L": 1}
    toss_top = {**mod(grip, tilt=-2, hip=(0.0, 0, 0.0), hips=(-6, -4, 0), spine=(-8, 4, 0), head=(-10, 0, 0), hand_R=(0.20, 0.66, -0.50)), **arm("L", 178, 1.50, 0.02), "thumb.L": (-1, 0, 0), "fist.L": 1}
    # Up throw: up, like a hat.
    up_load = {**mod(crouched, hip=(0.04, 0, -0.52), hips=(18, -24, 0), spine=(18, -6, 0), head=(-6, 0, 0), foot_L=(0.40, 0.24, 0), foot_R=(-0.38, 0.26, 0)), **arm("L", 78, 1.20, -0.04), "thumb.L": (0, 0, 1), "fist.L": 1}
    up_go = {**mod(toss_top, tilt=0, hip=(0.02, 0, 0.12), head=(-30, 0, 0), foot_L=(0.28, 0.22, 0.12), foot_R=(-0.28, 0.24, 0.12), toe_L=36, toe_R=44), **arm("L", 174, 1.62, 0.0), "fist.L": 0}
    # Down throw: as high as it goes, and into the floor.
    choke = {**mod(grip, tilt=-4, hip=(-0.06, 0, 0.06), hips=(-8, -24, 0), spine=(-10, -10, 0), head=(-16, 0, 0), foot_L=(0.36, 0.24, 0.04), foot_R=(-0.36, 0.26, 0.05), toe_R=24, hand_R=(-0.30, 0.70, -0.20)), **arm("L", 156, 1.54, -0.04, (-0.4, 0.9, -0.3)), "thumb.L": (-1, 0, 0.4), "fist.L": 1}
    driven = {**mod(crouched, tilt=6, hip=(0.24, 0, -0.56), hips=(38, -36, 0), spine=(30, -16, 0), head=(20, 0, 0), foot_L=(0.66, 0.26, 0), foot_R=(-0.50, 0.28, 0.08), toe_R=36, hand_R=(-0.50, 0.70, 0.40)), **arm("L", 62, 1.46, -0.02, (-0.4, 0.9, -0.3)), "thumb.L": (0.5, 0, 1), "fist.L": 1}

    # --- Special moves ---
    # The roar. He fills himself up with air until nothing more goes in, and lets them have it.
    inhale = mod(plain, tilt=-8, hip=(-0.16, 0, -0.08), hips=(-6, -30, 0), spine=(-16, 0, 0), head=(-8, 0, 0), hand_L=(-0.30, 0.74, -0.30), hand_R=(-0.34, 0.72, -0.36), foot_L=(0.40, 0.22, 0), foot_R=(-0.40, 0.26, 0), fist_L=1)
    inhaled = mod(inhale, tilt=-14, hip=(-0.26, 0, -0.12), hips=(-8, -30, 0), spine=(-22, 0, 0), head=(-14, 0, 0), hand_L=(-0.44, 0.78, -0.16), hand_R=(-0.48, 0.76, -0.22), foot_L=(0.44, 0.22, 0.06), toe_L=-10)
    roar_ = mod(plain, tilt=14, hip=(0.20, 0, -0.32), hips=(10, -26, 0), spine=(14, 0, 0), head=(10, 0, 0), hand_L=(-0.06, 1.0, 0.30), arm_L=1.24, hand_R=(-0.16, 1.0, 0.22), arm_R=1.20, foot_L=(0.60, 0.26, 0), foot_R=(-0.54, 0.28, 0.06), toe_R=24, **claws)

    def roaring(n):
        shake = math.sin(n * 2.6)
        if n < 26:
            p = flow((0, ready), (11, inhale), (22, inhaled), (26, mod(inhaled, tilt=-16, hip=(-0.30, 0, -0.14))))(n)
            much = 0.5 * ease((n - 14) / 8)
        elif n < 52:
            p = flow((26, mod(inhaled, tilt=-16, hip=(-0.30, 0, -0.14))), (29, roar_), (40, mod(roar_, tilt=17, hip=(0.24, 0, -0.36), spine=(17, 0, 0))), (52, mod(roar_, tilt=10, hip=(0.16, 0, -0.30))))(n)
            much = 1.0 if n > 28 else 0.5
        else:
            p = flow((52, mod(roar_, tilt=10, hip=(0.16, 0, -0.30))), (62, mod(plain, hip=(0.02, 0, -0.24), hips=(8, -32, 0), spine=(14, 0, 0), hand_L=(0.40, 0.60, -0.50), hand_R=(0.10, 0.62, -0.62))), (76, ready))(n)
            much = 1.0 - ease((n - 50) / 6)
        s, h = p["spine"], p["head"]
        return {**p, "spine": (s[0] + 1.2 * shake * much, s[1], s[2] + 0.8 * shake * much), "head": (h[0] + 2.0 * shake * much, h[1], h[2] + 1.5 * math.sin(n * 1.9) * much)}

    # The pounce. Down on all he has like a cat in the grass, tail going, and then he is a lion and nothing else.
    stalk = mod(crouched, tilt=6, hip=(-0.24, 0, -0.60), hips=(40, -16, 0), spine=(30, -6, 0), head=(6, 0, 0), aim_L=1, hand_L=(0.72, 0.16, -0.66), arm_L=1.0, hand_R=(0.10, 0.72, -0.50), foot_L=(0.44, 0.26, 0), foot_R=(-0.44, 0.28, 0.06), toe_R=30, tail=(-20, 0, 0), **claws)

    def prowl(n):
        w = math.sin(TAU * n / 9)
        return mod(stalk, hip=(-0.24 - 0.10 * ease((n - 6) / 10), 0.02 * w, -0.60 - 0.02 * ease((n - 6) / 10)), hips=(40, -16 + 4 * w, 0), tail=(-20, 26 * w, 0))
    spring = {**mod(drop, tilt=30, hip=(0.10, 0, 0.10), hips=(24, -14, 0), spine=(-6, 0, 0), head=(6, 0, 0), foot_L=(-0.60, 0.16, 0.42), foot_R=(-0.90, 0.18, 0.34), toe_L=70, toe_R=76, tail=(-10, 0, 0)), **arm("L", 118, 1.40, 0.16, (-0.2, 1, 0)), **whip_arm(128, 1.36, 0.20), "fist.L": 0, "thumb.L": (0, 0, 1)}
    flight = {**mod(spring, tilt=38, hips=(30, -14, 0), foot_L=(-0.70, 0.16, 0.66), foot_R=(-0.96, 0.18, 0.56)), **arm("L", 104, 1.50, 0.12, (-0.2, 1, 0)), **whip_arm(112, 1.46, 0.16)}
    dive = {**mod(spring, tilt=44, hips=(30, -14, 0), head=(16, 0, 0), foot_L=(-0.40, 0.18, 0.80), foot_R=(-0.70, 0.20, 0.74)), **arm("L", 78, 1.50, 0.12, (-0.2, 1, 0)), **whip_arm(84, 1.44, 0.16)}
    pin = {**mod(crouched, tilt=12, hip=(0.20, 0, -0.60), hips=(40, -14, 0), spine=(30, -4, 0), head=(18, 0, 0), foot_L=(0.46, 0.26, 0), foot_R=(-0.56, 0.28, 0.12), toe_R=46), **arm("L", 58, 1.34, 0.10), **arm("R", 60, 1.30, 0.16), "fist.L": 0}
    pinned = {**mod(pin, hip=(0.18, 0, -0.64), spine=(34, -4, 0)), **arm("L", 52, 1.26, 0.12), **arm("R", 54, 1.24, 0.18)}

    # The high leap. A look at the lights, up among them, and down with both boots and everything above them.
    squat = mod(crouched, hip=(-0.08, 0, -0.62), hips=(22, -24, 0), spine=(26, -4, 0), head=(-20, 0, 0), hand_L=(-0.50, 0.70, -0.40), hand_R=(-0.54, 0.70, -0.36), foot_L=(0.30, 0.26, 0), foot_R=(-0.32, 0.28, 0), **fists)
    up_up = mod(drop, tilt=0, hip=(0, 0, 0.04), hips=(-4, -20, 0), spine=(-12, 0, 0), head=(-24, 0, 0), hand_L=(0.36, 0.56, 0.90), arm_L=1.2, hand_R=(-0.20, 0.66, -0.60), foot_L=(0.20, 0.10, 0.40), foot_R=(-0.20, 0.12, 0.02), toe_L=30, toe_R=68, **fists)
    hang = mod(drop, tilt=6, hip=(0, 0, 0.14), hips=(20, -20, 0), spine=(24, 0, 0), head=(20, 0, 0), hand_L=(0.10, 0.90, 0.40), hand_R=(-0.20, 0.94, 0.36), foot_L=(0.42, 0.22, 0.86), foot_R=(0.26, 0.24, 0.80), toe_L=4, toe_R=4, fist_L=0)
    plummet = mod(hang, tilt=0, hip=(-0.06, 0, 0.26), hips=(10, -20, 0), spine=(18, 0, 0), head=(26, 0, 0), hand_L=(-0.20, 0.86, 0.70), hand_R=(-0.34, 0.88, 0.62), foot_L=(0.40, 0.26, 0.10), foot_R=(-0.06, 0.26, -0.16), toe_L=-10, toe_R=10, leg_L=1.20, leg_R=1.30, knee_L=(1, 0.5, 0), knee_R=(1, 0.5, 0))
    crashed = {**mod(crouched, tilt=6, hip=(-0.02, 0, -0.68), hips=(32, -18, 0), spine=(32, -4, 0), head=(14, 0, 0), foot_L=(0.44, 0.34, 0), foot_R=(-0.42, 0.34, 0)), **arm("L", 40, 1.10, 0.30), **arm("R", 20, 1.05, 0.50), "fist.L": 1}

    # The whip up at whoever thinks he is safe up there. It holds on, and he hauls them in.
    hook_load = ring({**mod(crouched, tilt=-6, hip=(-0.22, 0, -0.42), hips=(8, -66, 0), spine=(4, -26, 0), head=(-10, 0, 0), foot_L=(0.46, 0.22, 0.08), foot_R=(-0.44, 0.26, 0), aim_L=1, hand_L=(0.80, 0.02, 0.56), arm_L=1.1), **whip_arm(284, 1.10)}, (282, 1.5), (288, 2.3), (296, 3.0), much=0.9)
    hook = ring({**mod(plain, tilt=4, hip=(0.24, 0, -0.10), hips=(-4, 10, 0), spine=(-6, 20, 0), head=(-14, 0, 0), foot_L=(0.66, 0.22, 0), foot_R=(-0.46, 0.24, 0.14), toe_R=48, hand_L=(-0.40, 0.72, -0.20)), **whip_arm(128, 1.52, 0.0, 0)}, (127, 2.0), (126, 3.2), (125, 4.4))
    hooked = ring({**mod(hook, hip=(0.20, 0, -0.14)), **whip_arm(122, 1.44, 0.0, 0)}, (120, 1.9), (118, 2.9), (117, 3.9))
    haul = ring({**mod(plain, tilt=-10, hip=(-0.26, 0, -0.32), hips=(2, -60, 0), spine=(-2, -26, 0), head=(4, 0, 0), foot_L=(0.60, 0.22, 0), toe_L=-10, foot_R=(-0.42, 0.26, 0), hand_L=(0.60, 0.30, -0.10)), **whip_arm(292, 0.95, 0.20)}, (84, 0.9), (92, 1.3), (96, 1.6), much=0.9)
    hauled = loose({**haul, **mod(plain, hip=(-0.14, 0, -0.24), hips=(2, -46, 0), spine=(0, -14, 0), hand_L=(0.64, 0.24, -0.10), hand_R=(-0.40, 0.66, -0.50)), "aim.R": 0, "arm.R": 1}, haul)

    rest = lambda like, f=0.0: loose(ready, like)
    return {
        "jab": cue(34, (0, ready), (6, paw_load), (8, mod(paw_load, hip=(-0.20, 0, -0.18))), (10, paw), (12, paw_on), (17, paw_end), (34, ready)),
        "ftilt": cue(50, (0, rest(crack_back)), (6, crack_back), (13, crack_load), (15.5, crack_over), (17, crack), (20, crack_on), (27, crack_drop), (34, loose(mod(plain, hip=(0.12, 0, -0.22), hips=(4, -24, 0)), crack_drop)), (50, rest(crack_drop))),
        "utilt": cue(48, (0, rest(over_load)), (8, over_load), (12, over_front), (15.5, over_top), (19, over_back), (26, over_end), (34, loose(mod(plain, hip=(-0.02, 0, -0.18)), over_end)), (48, rest(over_end))),
        "dtilt": cue(46, (0, loose(crouched, mow_load)), (10, mow_load), (13.5, mow_side), (16, mow), (20, mown), (27, loose(mod(crouched, hip=(0.04, 0, -0.52)), mown)), (46, loose(crouched, mown))),
        "dash_attack": cue(56, (0, b.push), (8, ram_load), (12, ram), (17, mod(ram, hip=(0.48, 0, -0.26))), (22, ram_on), (32, ram_stop), (42, mod(ram_stop, tilt=0, hip=(-0.06, 0, -0.30))), (56, ready)),
        "fsmash": cue(72, (0, ready), (8, gather), (16, tower), (23, tower_on), (25.5, falling), (27, smash), (30, smashed), (44, mod(smashed, hip=(0.33, 0, -0.55), spine=(30, -4, 0))), (54, heave_up), (72, ready)),
        "usmash": written(70, rings), "dsmash": written(64, reap), "nair": written(48, round_about),
        "grab": cue(44, (0, ready), (10, reach_back), (13, snatch), (15, snatch), (20, clutch), (30, mod(clutch, hip=(0.08, 0, -0.24))), (44, ready)),
        "catch": cue(8, (0, {**snatch, "fist.L": 1}), (3, {**mod(snatch, hip=(0.24, 0, -0.28)), "fist.L": 1}), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(24, (0, hold(0)), (5, bite_load), (8, bite), (12, mod(bite, hip=(0.14, 0, -0.18))), (24, hold(0))),
        "fthrow": cue(38, (0, hold(0)), (8, hurl_load), (12, hurl), (17, hurled), (38, ready)),
        "bthrow": cue(42, (0, hold(0)), (6, mod(grip, hip=(0.04, 0, -0.36), hips=(10, -40, 0))), (12, toss_top), (18, toss), (24, {**toss, "fist.L": 0}), (42, ready)),
        "uthrow": cue(36, (0, hold(0)), (7, up_load), (12, up_go), (18, mod(up_go, hip=(0, 0, 0.0), arm_L=1.36)), (36, ready)),
        "dthrow": cue(46, (0, hold(0)), (7, choke), (11, mod(choke, hip=(-0.06, 0, 0.13))), (15, driven), (19, mod(driven, hip=(0.24, 0, -0.60))), (28, mod(driven, hip=(0.18, 0, -0.52), fist_L=0)), (46, ready)),
        "nspecial": written(76, roaring),
        "sspecial": written(80, lambda n: tween(ready, prowl(n), ease(n / 9)) if n < 17 else flow((17, prowl(17)), (20, spring), (28, flight), (42, dive), (80, dive))(n)),
        "sspecial_land": cue(48, (0, dive), (2, pin), (6, pinned), (20, mod(pinned, spine=(30, -4, 0))), (32, crouched), (48, ready)),
        "dspecial": cue(100, (0, ready), (9, squat), (18, mod(squat, hip=(-0.10, 0, -0.66))), (22, up_up), (38, up_up), (48, hang), (54, hang), (59, plummet), (100, plummet)),
        "dspecial_land": cue(58, (0, plummet), (2, crashed), (8, mod(crashed, hip=(-0.02, 0, -0.71))), (28, crashed), (42, mod(crouched, hip=(-0.08, 0, -0.44))), (58, ready)),
        "uspecial": cue(60, (0, rest(hook_load)), (10, hook_load), (14, hook), (17, hook), (20, hooked), (30, haul), (36, hauled), (60, rest(haul))),
    }
