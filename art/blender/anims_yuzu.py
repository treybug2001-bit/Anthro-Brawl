"""Yuzu's attacks. Times are the exact frames in data/moves/yuzu.json.

Fast, light and never still: kicks, one flat hand and three claws. He spins, folds and stands on his hands
to get there, and the ribbons draw the line behind him. His eyes stay on the target (neck_limit in rig.py)
in every attack but the ones that turn him upside down."""
import math
from rig import flow


def attacks(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, low, coil, float_, idle0 = b.mod, b.low, b.coil, b.float_, b.idle0
    TAU = 2 * math.pi

    def cue(total, *steps):
        """Speed carries through the poses of a blow, so it never brakes half way."""
        return (total, flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in steps]), 1)

    def leg(degrees, reach=1.0, out=0.0):
        """Foot target for a straight leg. 0 is down, 90 straight ahead, -90 behind, 180 up."""
        a = math.radians(degrees)
        return (math.sin(a) * reach, out, 1 - math.cos(a) * reach)

    ready, crouched, drop = idle0, low, float_
    fist = dict(thumb_R=(0, 0, 1))
    # Claws held back out of the way, and the flat hand guarding, for every kick.
    trail = dict(hand_R=(-0.80, 0.50, 0.10), aim_R=1, arm_R=1.05, hand_L=(0.30, 0.55, 0.05), aim_L=1)

    # --- On the ground ---
    # Jab: the guard hand darts out, edge first, and the whole side goes with it.
    chop_load = mod(ready, hip=(-0.30, 0, -0.32), hips=(8, -20, 0), spine=(8, 14, 0), hand_L=(0.40, 0.10, 0.20))
    chop = mod(ready, hip=(0.32, 0, -0.30), hips=(-2, -62, 0), spine=(-4, -26, 0), head=(4, 0, 0), hand_L=(1.0, -0.02, 0.12), arm_L=1.62, thumb_L=(-0.2, 0, 1), hand_R=(-0.90, 0.30, -0.10), foot_L=(0.74, 0.14, 0), foot_R=(-0.50, 0.20, 0.10), toe_R=40)
    chop_back = mod(chop, hip=(0.10, 0, -0.27), hips=(6, -52, 0), spine=(6, -12, 0), hand_L=(0.80, 0.0, 0.0), arm_L=1.10, foot_L=(0.56, 0.16, 0), foot_R=(-0.44, 0.18, 0.02), toe_R=10)

    # Forward tilt: a wheel kick. Winds up low, then the near leg wheels up in front of him as he lies back under it.
    wheel_load = mod(ready, hip=(-0.14, 0, -0.34), hips=(20, -64, 0), spine=(20, -20, 0), head=(4, 0, 0), foot_R=(-0.52, 0.10, 0.10), toe_R=40, foot_L=(0.24, 0.16, 0), hand_L=(0.50, 0.30, -0.20), hand_R=(-0.50, 0.60, -0.10))

    def wheel(lean, up, size, **kw):
        return mod(ready, tilt=-lean, hip=(0.10, 0, -0.04), hips=(0, 36, 0), spine=(-10, 0, 0), head=(6, 0, 0), foot_L=(0.02, 0.18, 0.04), toe_L=16, knee_L=(1, 0.5, 0), foot_R=leg(up, size * 1.35, -0.02), toe_R=-up + 14, leg_R=size, knee_R=(1, 0.1, 0.3),
                   hand_L=(-0.45, 0.70, 0.30), hand_R=(-0.80, 0.45, -0.10), **kw)
    wheel_end = mod(ready, hip=(0.02, 0, -0.18), hips=(4, 20, 0), spine=(4, 0, 0), foot_R=(0.50, 0.10, 0.42), toe_R=-10, foot_L=(-0.06, 0.18, 0), hand_L=(0.40, 0.40, 0.10), hand_R=(-0.60, 0.60, 0.0))

    # Up tilt: a standing split thrown right over his head, front to back, and the heel comes all the way back down like an axe.
    split_load = mod(crouched, hip=(-0.06, 0, -0.46), hips=(30, -30, 0), spine=(30, 0, 0), head=(0, 0, 0), foot_L=(0.04, 0.18, 0), toe_L=0, foot_R=(-0.34, 0.12, 0.08), toe_R=36, hand_L=(0.45, 0.45, -0.40), hand_R=(-0.60, 0.50, 0.0))

    def split(lean, up, size=1.55, fwd=0.0, **kw):
        """Stands on the left leg with the right one at this angle in the world."""
        return mod(ready, **{**dict(tilt=-lean, hip=(fwd, 0, 0.02), hips=(0, -10, 0), spine=(-10, 0, 0), head=(-6, 0, 0), foot_L=(0.02, 0.10, 0.06), toe_L=24, leg_L=1.10, knee_L=(1, 0.4, 0), foot_R=leg(up, size * 1.35, -0.02), toe_R=90 - up, leg_R=size, knee_R=(1, 0.1, 0.2),
                                   hand_L=(-0.30, 0.90, -0.20), hand_R=(-0.55, 0.80, -0.10), arm_R=1.0), **kw})
    axe_end = mod(ready, hip=(0.12, 0, -0.34), hips=(26, 10, 0), spine=(26, 0, 0), head=(4, 0, 0), foot_L=(-0.24, 0.18, 0.02), toe_L=14, foot_R=(0.72, 0.06, 0), hand_L=(0.10, 0.70, 0.10), hand_R=(-0.70, 0.55, 0.30))

    # Down tilt: drops onto the back hand and sweeps the ankles with a long flat leg.
    ankle_load = mod(crouched, hip=(-0.10, 0, -0.58), hips=(30, -70, 0), spine=(24, -10, 0), foot_R=(-0.52, 0.16, 0.06), toe_R=40, foot_L=(0.16, 0.22, 0), hand_L=(0.60, 0.10, -0.20))
    ankle = mod(crouched, hip=(-0.26, 0, -0.64), hips=(-34, 40, 0), spine=(-8, -10, 0), head=(8, 0, 0), foot_R=(1.80, -0.04, 0.05), toe_R=-24, leg_R=1.48, foot_L=(0.0, 0.26, 0), knee_L=(1, 0.9, 0), hand_L=(0.30, 0.60, 0.30), aim_L=1, hand_R=(-0.66, 0.30, -0.70), aim_R=1, arm_R=1.10)
    ankle_on = mod(ankle, hips=(-26, 62, 0), foot_R=(1.60, 0.50, 0.05), leg_R=1.42)
    ankle_end = mod(crouched, hip=(-0.06, 0, -0.58), hips=(20, 6, 0), foot_R=(0.50, 0.40, 0.03), foot_L=(-0.06, 0.24, 0))

    # Dash attack: dives in low and tears both hands up and apart in front of him.
    rend_load = mod(b.push, hip=(-0.04, 0, -0.44), hips=(40, -10, 0), spine=(30, 0, 0), head=(4, 0, 0), hand_L=(0.46, -0.02, -0.52), aim_L=1, hand_R=(0.40, 0.02, -0.62), aim_R=1, arm_R=1.0, **fist)
    rend = mod(b.push, tilt=8, hip=(0.42, 0, -0.30), hips=(12, 20, 0), spine=(4, 10, 0), head=(6, 0, 0), hand_R=(1.0, -0.12, -0.10), aim_R=1, arm_R=1.62, hand_L=(0.90, 0.10, 0.10), aim_L=1, arm_L=1.40, foot_L=(-0.70, 0.12, 0.18), toe_L=62, foot_R=(0.72, 0.10, 0.02), toe_R=-6, **fist)
    rend_up = mod(rend, tilt=2, hip=(0.44, 0, -0.18), hips=(-6, 26, 0), spine=(-10, 14, 0), hand_R=(0.88, 0.16, 0.46), arm_R=1.62, hand_L=(0.50, 0.70, 0.40), arm_L=1.3)
    rend_high = mod(rend_up, tilt=0, hips=(-8, 24, 0), hand_R=(0.50, 0.36, 0.86), arm_R=1.62)
    rend_open = mod(rend_up, tilt=0, hip=(0.40, 0, -0.16), hips=(-10, 16, 0), spine=(-14, 6, 0), hand_R=(-0.10, 0.78, 0.66), arm_R=1.35, hand_L=(0.05, 0.92, 0.35), arm_L=1.2, foot_L=(-0.52, 0.14, 0.08), toe_L=40)
    rend_end = mod(crouched, hip=(0.10, 0, -0.42), hips=(20, -14, 0), spine=(18, 0, 0), hand_L=(0.20, 0.80, 0.0), aim_L=1, hand_R=(-0.50, 0.75, 0.10), aim_R=1, foot_L=(-0.40, 0.20, 0.02), foot_R=(0.50, 0.18, 0))

    # Forward smash: two kicks in one turn. The first lifts them, he plants it and spins, and the other heel comes round and takes their head off.
    snap_load = mod(ready, hip=(-0.26, 0, -0.38), hips=(18, -74, 0), spine=(22, -24, 0), head=(4, 0, 0), foot_L=(0.18, 0.18, 0), foot_R=(-0.62, 0.14, 0.12), toe_R=46, hand_L=(0.70, 0.10, 0.10), hand_R=(-0.70, 0.45, 0.20))
    snap_hold = mod(snap_load, hip=(-0.32, 0, -0.42), hips=(20, -82, 0), foot_R=(-0.66, 0.14, 0.16))
    snap = mod(ready, tilt=-30, hip=(0.26, 0, -0.08), hips=(0, 34, 0), spine=(-10, 0, 0), head=(6, 0, 0), foot_L=(0.12, 0.18, 0.05), toe_L=20, foot_R=leg(94, 2.05, -0.03), toe_R=-76, leg_R=1.56, knee_R=(1, 0.1, 0.3), hand_L=(-0.40, 0.75, 0.20), hand_R=(-0.80, 0.40, 0.0))
    snap_on = mod(snap, tilt=-34, foot_R=leg(102, 2.0, -0.03), leg_R=1.50)
    planted = mod(ready, hip=(0.50, 0, -0.34), hips=(24, 96, 0), spine=(24, 20, 0), head=(4, 30, 0), foot_L=(0.06, 0.16, 0.12), toe_L=40, foot_R=(0.92, 0.04, 0), toe_R=0, hand_L=(0.10, 0.70, 0.10), aim_L=0, hand_R=(0.30, 0.60, 0.0), aim_R=0)
    heel_load = mod(planted, tilt=-14, hip=(0.76, 0, -0.16), hips=(18, 176, 0), spine=(24, 20, 0), head=(4, 210, 0), foot_L=(0.60, -0.20, 0.50), toe_L=30, foot_R=(0.92, -0.06, 0.02), toe_R=14, hand_L=(0.40, 0.55, 0.10), hand_R=(0.40, 0.50, 0.0))
    heel = mod(ready, tilt=-44, hip=(1.08, 0, 0.0), hips=(6, 224, 0), spine=(6, 24, 0), head=(6, 338, 0), foot_R=(0.92, -0.10, 0.06), toe_R=26, leg_R=1.06, foot_L=leg(94, 3.20, 0.02), toe_L=-80, leg_L=1.76, knee_L=(1, 0, 0.4), hand_L=(0.0, 0.92, 0.10), aim_L=0, hand_R=(-0.10, 0.94, 0.20), aim_R=0)
    heel_on = mod(heel, tilt=-40, hips=(6, 250, 0), foot_L=leg(96, 3.10, 0.10), leg_L=1.68, head=(6, 350, 0))
    heel_down = mod(crouched, hip=(0.80, 0, -0.40), hips=(24, 320, 0), spine=(20, 0, 0), head=(4, 358, 0), foot_L=(1.30, 0.16, 0), foot_R=(0.40, 0.18, 0.02), toe_R=14, hand_L=(0.40, 0.60, 0.0), aim_L=1, hand_R=(-0.55, 0.60, 0.10), aim_R=1)
    turned = mod(ready, hips=(12, 316, 0), head=(4, 358, 0))

    # Up smash: springs up on his toes with both hands crossed over his head, then cuts them down and apart on both sides at once.
    def arms(degrees, size, inside=0.02, **kw):
        """The flat hand in front and the claws behind. 0 is hanging, 90 level, 180 crossed overhead."""
        a = math.radians(degrees)
        p = {"hand.L": (math.sin(a), inside, -math.cos(a)), "hand.R": (-math.sin(a), inside, -math.cos(a)), "aim.L": 1, "aim.R": 1, "arm.L": size, "arm.R": size, "pole.L": (-0.2, 1, 0), "pole.R": (0.2, 1, 0), "thumb.L": (-1, 0, 0.2), "thumb.R": (1, 0, 0.2)}
        return {**mod(ready, **kw), **p}
    cross_load = arms(-24, 0.95, 0.10, hip=(0, 0, -0.62), hips=(26, -30, 0), spine=(34, 0, 0), head=(0, 0, 0), foot_L=(0.30, 0.20, 0), foot_R=(-0.30, 0.20, 0))
    cross_hold = arms(-30, 0.95, 0.10, hip=(0, 0, -0.68), hips=(30, -34, 0), spine=(38, 0, 0), head=(-2, 0, 0), foot_L=(0.30, 0.20, 0), foot_R=(-0.30, 0.20, 0))
    cross = arms(194, 1.50, hip=(0, 0, 0.34), hips=(-6, -56, 0), spine=(-10, -6, 0), head=(-30, 0, 0), foot_L=(0.10, 0.14, 0.32), foot_R=(-0.14, 0.14, 0.36), toe_L=62, toe_R=66, leg_L=1.10, leg_R=1.10)
    cross_open = arms(116, 1.72, hip=(0, 0, 0.26), hips=(0, -62, 0), spine=(4, -8, 0), head=(-6, 0, 0), foot_L=(0.24, 0.16, 0.26), foot_R=(-0.26, 0.16, 0.28), toe_L=50, toe_R=56)
    cross_down = arms(58, 1.50, hip=(0, 0, -0.16), hips=(12, -58, 0), spine=(16, -4, 0), head=(0, 0, 0), foot_L=(0.42, 0.18, 0), foot_R=(-0.42, 0.18, 0.02), toe_L=6, toe_R=10)
    cross_land = arms(50, 1.12, 0.30, hip=(0, 0, -0.54), hips=(22, -48, 0), spine=(24, 0, 0), head=(0, 0, 0), foot_L=(0.44, 0.20, 0), foot_R=(-0.42, 0.20, 0))

    # Down smash: a windmill. Drops onto his shoulders and spins on them with both legs thrown wide, two and a half times round.
    def windmill(turn, open_=78, height=-0.60, up=0.14, size=1.40, **kw):
        """turn 90, 270 and so on have one leg out in front and the other behind. The legs move with the body."""
        a = math.radians(open_)
        p = mod(ready, tilt=0, hip=(0, 0, height), hips=(-84, turn, 0), spine=(10, 0, 0), head=(10, 0, 0), feet_follow=1, head_follows=1, toe_L=50, toe_R=50, leg_L=size, leg_R=size, knee_L=(1, 0.4, 0), knee_R=(1, 0.4, 0),
                hand_L=(-0.30, 0.86, 0.30), aim_L=0, hand_R=(-0.30, 0.86, 0.30), aim_R=0, thumb_L=(0, 0, 0), thumb_R=(0, 0, 0), **kw)
        p["foot.L"] = (up, math.sin(a) * size * 1.3, 1 - math.cos(a) * size * 1.3)
        p["foot.R"] = (up, math.sin(a) * size * 1.3, 1 - math.cos(a) * size * 1.3)
        return p
    mill_load = mod(crouched, feet_follow=1, head_follows=1, hip=(0, 0, -0.50), hips=(-20, 0, 0), spine=(30, 0, 0), head=(0, 0, 0), foot_L=(0.30, 0.20, 0.40), foot_R=(0.10, 0.20, 0.36), hand_L=(-0.30, 0.70, 0.10), aim_L=0, hand_R=(-0.40, 0.70, 0.0), aim_R=0)
    mill_up = mod(crouched, hip=(0, 0, -0.34), hips=(20, 950, 0), spine=(30, 0, 0), head=(4, 1010, 0), feet_follow=1, head_follows=0, foot_L=(0.36, 0.20, 0.40), foot_R=(0.10, 0.24, 0.30), hand_L=(0.40, 0.70, -0.30), aim_L=0, hand_R=(-0.20, 0.80, -0.20), aim_R=0)
    mill_end = mod(crouched, hips=(30, 1046, 0), head=(4, 1080, 0))
    mill_ready = mod(ready, hips=(12, 1036, 0), head=(4, 1078, 0))

    # --- In the air. The feet mark stays put; the body leans and turns around it. ---
    # Neutral air: the flying kick. One leg out like a spear and it stays there; claws and flat hand spread behind him.
    spear_load = mod(drop, hip=(-0.06, 0, 0.14), hips=(18, -30, 0), spine=(30, 0, 0), head=(4, 0, 0), foot_R=(0.36, 0.06, 0.86), foot_L=(0.16, 0.08, 0.76), hand_L=(0.60, 0.20, 0.10), hand_R=(-0.50, 0.60, 0.10))
    spear = mod(drop, tilt=-24, hip=(0.18, 0, 0.16), hips=(0, 46, 0), spine=(-6, -14, 0), head=(8, 0, 0), foot_R=leg(80, 2.1, -0.03), toe_R=-64, leg_R=1.56, knee_R=(1, 0.1, 0.3), foot_L=(-0.10, 0.04, 0.80), toe_L=70, knee_L=(1, 0.2, 0.2),
                hand_L=(-0.10, 0.80, 0.50), hand_R=(-0.92, 0.30, 0.34), arm_R=1.15)
    spear_on = mod(spear, tilt=-18, foot_R=leg(78, 2.0, -0.03), leg_R=1.44, hand_L=(0.0, 0.90, 0.30))

    # Forward air: the claws. Arches right back with them over his shoulder, then folds and rakes them down through everything in front.
    rake_load = mod(drop, tilt=-16, hip=(-0.10, 0, 0.12), hips=(-6, -60, 0), spine=(-16, -30, 0), head=(6, 0, 0), hand_R=(-0.62, 0.30, 0.74), aim_R=1, arm_R=1.20, pole_R=(-0.3, 0.8, 0.4), hand_L=(0.86, 0.0, 0.20), foot_L=(0.22, 0.06, 0.56), foot_R=(-0.42, 0.10, 0.50), toe_R=60, **fist)
    rake = mod(drop, tilt=12, hip=(0.14, 0, 0.18), hips=(14, 12, 0), spine=(10, 14, 0), head=(6, 0, 0), hand_R=(0.94, -0.02, 0.44), aim_R=1, arm_R=1.72, pole_R=(-0.2, 1, 0.3), hand_L=(-0.40, 0.70, 0.10), foot_L=(-0.30, 0.08, 0.62), toe_L=70, foot_R=(-0.50, 0.10, 0.40), toe_R=76, **fist)
    raked = mod(rake, tilt=22, hips=(26, 30, 0), spine=(20, 24, 0), hand_R=(0.84, -0.30, -0.54), arm_R=1.70, hand_L=(-0.70, 0.55, 0.30))
    rake_end = mod(rake, tilt=16, hips=(28, 36, 0), spine=(24, 26, 0), hand_R=(-0.05, -0.40, -0.84), arm_R=1.25, hand_L=(-0.70, 0.55, 0.40))

    # Back air: turns his chest side on and shoots the near leg out behind him, body stretched away from it in one line.
    side_load = mod(drop, hip=(0.34, 0, -0.10), hips=(34, -50, 0), spine=(44, 0, 0), head=(4, -30, 0), foot_R=(0.18, 0.12, 0.74), toe_R=20, foot_L=(0.32, 0.10, 0.62), hand_L=(0.55, 0.30, -0.10), hand_R=(0.20, 0.50, 0.0))
    side = mod(drop, tilt=48, hip=(-0.14, 0, 0.22), hips=(0, -96, 0), spine=(0, -10, 0), head=(4, -168, 0), foot_R=(-2.50, -0.02, 1.24), toe_R=10, leg_R=1.78, knee_R=(-0.4, 1, 0.4), foot_L=(0.24, -0.02, 0.62), toe_L=40, knee_L=(1, 0.4, 0),
               hand_L=(0.86, 0.10, 0.40), aim_L=1, arm_L=1.1, hand_R=(0.10, 0.20, 0.62), aim_R=1, pole_R=(0.6, 0, 1))
    side_on = mod(side, tilt=46, leg_R=1.66, foot_R=(-2.40, -0.02, 1.20))

    # Up air: the corkscrew. Flips onto his head and drills straight up with both feet together, spinning like a top.
    def screw(pitch, turn, reach=1.5, size=1.50, lift=0.62, spread=0.0, **kw):
        p = mod(drop, **{**dict(tilt=0, hip=(0, 0, lift), hips=(-pitch, turn, 0), spine=(-4, 0, 0), head=(0, 0, 0), feet_follow=1, head_follows=1, toe_L=60, toe_R=60, leg_L=size, leg_R=size,
                                hand_L=(0.40, 0.10, -0.35), aim_L=0, hand_R=(0.40, 0.10, -0.42), aim_R=0, arm_R=0.95), **kw})
        p["foot.L"], p["foot.R"] = (0.02 + spread, -0.07, 1 - reach), (0.0 - spread, -0.07, 1 - reach)
        return p
    screw_load = mod(drop, feet_follow=1, head_follows=1, hip=(0, 0, 0.16), hips=(-60, 0, 0), spine=(44, 0, 0), head=(10, 0, 0), foot_L=(0.44, 0.04, 0.70), foot_R=(0.36, 0.04, 0.66), hand_L=(0.50, 0.30, -0.30), aim_L=0, hand_R=(0.45, 0.30, -0.35), aim_R=0)
    unscrew = mod(drop, feet_follow=1, head_follows=1, hip=(0, 0, 0.30), hips=(-262, 720, 0), spine=(44, 0, 0), head=(10, 0, 0), foot_L=(0.44, 0.04, 0.70), foot_R=(0.36, 0.04, 0.66), hand_L=(0.50, 0.30, -0.30), aim_L=0, hand_R=(0.45, 0.30, -0.35), aim_R=0)
    flipped = mod(drop, hips=(-350, 690, 0), head=(4, 720, 0), feet_follow=1, head_follows=1)
    flipped_end = mod(drop, hips=(-350, 690, 0), head=(4, 720, 0))

    # Down air: hangs for a moment with both knees at his chest and the claws high, then stabs one leg straight down and rides it.
    plunge_load = mod(drop, hip=(-0.02, 0, 0.40), hips=(16, -40, 0), spine=(36, 0, 0), head=(26, 0, 0), foot_L=(0.30, 0.06, 1.02), foot_R=(0.22, 0.06, 1.06), toe_L=20, toe_R=20, hand_L=(0.60, 0.30, 0.10), hand_R=(-0.50, 0.50, 0.40))
    plunge_high = mod(plunge_load, hip=(-0.04, 0, 0.52), hips=(22, -44, 0), spine=(40, 0, 0), foot_L=(0.32, 0.06, 1.18), foot_R=(0.24, 0.06, 1.26), hand_L=(0.40, 0.60, 0.50), hand_R=(-0.55, 0.40, 0.72))
    plunge = mod(drop, tilt=0, hip=(-0.06, 0, 0.66), hips=(10, -26, 0), spine=(20, 0, 0), head=(40, 0, 0), foot_R=(0.10, -0.02, -0.52), toe_R=52, leg_R=1.62, foot_L=(0.36, 0.06, 0.98), toe_L=40, knee_L=(1, 0.2, 0), hand_L=(0.20, 0.84, 0.50), hand_R=(-0.50, 0.40, 0.80), arm_R=1.1)
    plunge_on = mod(plunge, foot_R=(0.10, -0.02, -0.42), leg_R=1.52, hand_L=(0.10, 0.90, 0.40))

    # --- Grab, hold and throws: the flat hand holds, always ---
    reach_back = mod(crouched, hip=(-0.16, 0, -0.44), hips=(16, 10, 0), spine=(14, 14, 0), head=(4, 0, 0), hand_L=(-0.10, 0.40, 0.10), aim_L=1, hand_R=(-0.60, 0.50, -0.10), aim_R=1, foot_L=(0.30, 0.18, 0.05), foot_R=(-0.40, 0.18, 0), toe_R=0)
    snatch = mod(ready, hip=(0.36, 0, -0.38), hips=(10, -62, 0), spine=(6, -26, 0), head=(4, 0, 0), hand_L=(1.0, -0.03, 0.04), arm_L=1.64, thumb_L=(0, 0, 1), hand_R=(-0.90, 0.26, 0.10), foot_L=(0.96, 0.14, 0), foot_R=(-0.60, 0.18, 0.12), toe_R=50)
    clutch = mod(snatch, hip=(0.22, 0, -0.34), hips=(16, -40, 0), spine=(18, -10, 0), hand_L=(0.62, -0.36, -0.05), arm_L=1.05, hand_R=(-0.60, 0.50, -0.20))
    grip = mod(ready, hip=(0.02, 0, -0.20), hips=(2, -38, 0), spine=(2, -8, 0), head=(4, 0, 0), hand_L=(0.94, -0.08, 0.26), arm_L=1.50, pole_L=(-0.3, 0.6, -1), thumb_L=(0, 0, 1), hand_R=(-0.62, 0.48, -0.20))

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(0.02, 0, -0.20 + 0.02 * s), hand_L=(0.94, -0.08, 0.26 + 0.04 * s), hand_R=(-0.62 + 0.04 * c, 0.48, -0.20 + 0.06 * s))

    # Pummel: a quick rake across the stomach.
    nick_load = mod(grip, hip=(-0.06, 0, -0.22), hips=(4, -66, 0), spine=(6, -22, 0), hand_R=(-0.70, 0.50, 0.40), arm_R=1.05, thumb_R=(0, 0, 1))
    nick = mod(grip, hip=(0.12, 0, -0.26), hips=(8, 8, 0), spine=(8, 14, 0), hand_R=(0.92, 0.0, -0.10), arm_R=1.24, arm_L=1.34, thumb_R=(0, 0, 1), foot_R=(-0.46, 0.18, 0.08), toe_R=30)
    nicked = mod(nick, hips=(10, 20, 0), spine=(10, 20, 0), hand_R=(0.50, -0.50, -0.50), arm_R=1.15)

    # Forward throw: pulls them off their feet and drives his whole back and shoulder through them.
    lean_load = mod(grip, hip=(-0.28, 0, -0.34), hips=(6, -10, 0), spine=(8, 10, 0), hand_L=(0.90, -0.10, 0.16), arm_L=1.42, hand_R=(-0.40, 0.60, 0.10), foot_L=(0.30, 0.16, 0.0), foot_R=(-0.50, 0.18, 0), toe_R=0)
    ram = mod(ready, tilt=30, hip=(0.46, 0, -0.36), hips=(0, 74, 0), spine=(0, 14, 0), head=(6, 20, 0), hand_L=(0.60, 0.66, 0.30), aim_L=1, arm_L=1.20, thumb_L=(0, 0, 1), hand_R=(0.60, -0.20, -0.60), aim_R=1, arm_R=1.0, foot_R=(1.06, 0.02, 0), toe_R=0, foot_L=(-0.40, 0.20, 0.08), toe_L=46)
    rammed = mod(ram, tilt=22, hip=(0.44, 0, -0.38), hips=(0, 84, 0), hand_L=(-0.50, 0.60, 0.20), arm_L=1.1, thumb_L=(-1, 0, 0.3), hand_R=(0.50, 0.10, -0.66))
    ram_end = mod(ready, hip=(0.24, 0, -0.30), hips=(10, 10, 0), spine=(10, 0, 0), foot_R=(0.64, 0.14, 0), foot_L=(-0.24, 0.18, 0), hand_L=(0.20, 0.60, 0.0), hand_R=(-0.30, 0.70, -0.20))

    # Back throw: ducks under, pulls them over his head, and kicks them away behind with his heel.
    scoop = mod(crouched, hip=(0.14, 0, -0.50), hips=(24, -10, 0), spine=(18, 0, 0), head=(-6, 0, 0), hand_L=(0.96, -0.12, 0.06), aim_L=1, arm_L=1.22, thumb_L=(0, 0, 1), hand_R=(0.60, 0.10, -0.50), aim_R=1)
    over = mod(ready, hip=(0.04, 0, -0.04), hips=(-6, -10, 0), spine=(-10, 0, 0), head=(-20, 0, 0), hand_L=(0.02, -0.10, 1.0), arm_L=1.40, thumb_L=(-1, 0, 0), hand_R=(-0.20, 0.60, 0.60), foot_L=(0.16, 0.16, 0), foot_R=(-0.20, 0.18, 0.02), toe_R=10)
    back_kick = mod(ready, tilt=0, hip=(0.18, 0, -0.10), hips=(66, -10, 0), spine=(14, 0, 0), head=(20, -90, 0), hand_L=(-0.92, 0.10, 0.52), arm_L=1.40, thumb_L=(0, 0, -1), hand_R=(0.50, 0.60, -0.30), foot_L=(0.18, 0.16, 0), foot_R=(-1.95, 0.02, 1.02), toe_R=70, leg_R=1.58, knee_R=(1, 0.2, -0.4))
    back_kicked = mod(back_kick, hips=(58, -10, 0), hand_L=(0.10, 0.80, 0.20), arm_L=1.05, thumb_L=(-1, 0, 0.3), leg_R=1.36, foot_R=(-1.60, 0.04, 0.90))

    # Up throw: goes over onto his hands underneath them and pushes them at the sky with both feet.
    under = mod(crouched, hip=(0.02, 0, -0.58), hips=(-24, -10, 0), spine=(30, 0, 0), head=(-10, 0, 0), hand_L=(0.86, -0.06, 0.36), aim_L=1, arm_L=1.36, thumb_L=(0, 0, 1), hand_R=(-0.60, 0.40, -0.50), aim_R=1, foot_L=(0.36, 0.12, 0.10), foot_R=(0.20, 0.12, 0.10))
    under_low = mod(under, feet_follow=0, hip=(-0.02, 0, -0.60), hips=(-66, 0, 0), spine=(24, 0, 0), foot_L=(0.36, 0.05, 0.66), foot_R=(0.34, 0.05, 0.62), toe_L=-30, toe_R=-30, hand_L=(0.62, 0.0, 0.76), arm_L=1.50, hand_R=(-0.70, 0.40, -0.30))
    push_up = mod(ready, hip=(0.10, 0, -0.10), hips=(-146, 0, 0), spine=(34, 0, 0), head=(-60, 0, 0), feet_follow=0, foot_L=(0.36, 0.06, 2.90), foot_R=(0.26, 0.06, 2.94), toe_L=-130, toe_R=-130, leg_L=1.50, leg_R=1.52, knee_L=(1, 0.1, 0), knee_R=(1, 0.1, 0),
                  hand_L=(0.40, 0.10, 0.92), aim_L=1, arm_L=1.66, hand_R=(-0.30, 0.60, -0.40), aim_R=1, arm_R=1.05, thumb_L=(-1, 0, 0), thumb_R=(1, 0, 0))
    push_over = mod(push_up, hip=(-0.24, 0, 0.14), hips=(-262, 0, 0), spine=(40, 0, 0), head=(-300, 0, 0), arm_L=1.05, foot_L=(-0.70, 0.08, 0.90), foot_R=(-0.76, 0.08, 0.80), leg_L=1.0, leg_R=1.0, toe_L=-300, toe_R=-300, hand_L=(0.60, 0.20, -0.60), hand_R=(0.40, 0.30, -0.60))
    push_land = mod(crouched, hips=(-326, -34, 0), head=(-360, 0, 0), toe_L=-360, toe_R=-330)
    push_ready = mod(ready, hips=(-348, -44, 0), head=(-356, 0, 0), toe_L=-360, toe_R=-360)

    # Down throw: sweeps them flat with the flat hand and brings the heel down on top like an axe.
    hoist = mod(ready, hip=(-0.04, 0, -0.10), hips=(-8, -20, 0), spine=(-6, 0, 0), head=(0, 0, 0), hand_L=(0.50, -0.10, 0.86), arm_L=1.45, thumb_L=(-0.5, 0, 0.5), hand_R=(-0.60, 0.55, 0.10), foot_L=(0.26, 0.16, 0), foot_R=(-0.36, 0.18, 0.04), toe_R=20)
    pin = mod(ready, tilt=-10, hip=(0.02, 0, -0.10), hips=(6, 0, 0), spine=(16, 0, 0), head=(22, 0, 0), hand_L=(0.76, -0.02, -0.64), arm_L=1.56, thumb_L=(0.5, 0, 1), hand_R=(-0.70, 0.55, 0.30), foot_L=(0.02, 0.18, 0.02), toe_L=10, foot_R=leg(146, 1.95, -0.02), toe_R=-50, leg_R=1.46, knee_R=(1, 0.1, 0.3))
    axe = mod(ready, tilt=0, hip=(0.24, 0, -0.32), hips=(-14, 14, 0), spine=(24, 0, 0), head=(26, 0, 0), hand_L=(0.30, 0.70, 0.10), arm_L=1.10, hand_R=(-0.70, 0.60, 0.40), foot_L=(-0.12, 0.20, 0.02), toe_L=20, foot_R=(1.60, 0.0, 0.12), toe_R=-30, leg_R=1.44, knee_R=(1, 0.1, 0.4))

    # Getup attack: spins up off his hands with one long leg, once in front and once behind.
    perch = mod(crouched, hip=(0.0, 0, -0.52), hips=(30, -50, 0), spine=(20, 0, 0), hand_L=(0.50, 0.40, -0.60), aim_L=1, hand_R=(0.20, 0.60, -0.60), aim_R=1, foot_L=(0.10, 0.22, 0), foot_R=(-0.40, 0.14, 0.12))
    front = mod(ankle, hip=(-0.18, 0, -0.52), foot_R=(1.80, -0.04, 0.24), leg_R=1.46)
    swap = mod(crouched, hip=(0.0, 0, -0.48), hips=(40, 40, 0), spine=(24, 0, 0), head=(4, 0, 0), foot_L=(0.06, 0.20, 0), foot_R=(0.10, 0.26, 0.26), toe_R=20, hand_L=(0.60, 0.30, -0.60), aim_L=1, hand_R=(0.50, 0.50, -0.55), aim_R=1)
    behind = mod(crouched, hip=(-0.14, 0, -0.32), hips=(68, 0, 0), spine=(18, 0, 0), head=(6, -70, 0), foot_L=(0.20, 0.20, 0), foot_R=(-2.30, 0.02, 0.92), toe_R=84, leg_R=1.72, knee_R=(1, 0.3, -0.5), hand_L=(0.60, 0.36, -0.74), aim_L=1, hand_R=(0.50, 0.50, -0.60), aim_R=1)

    # --- Specials ---
    def aloft(p, lift=0.12, near=None, far=None):
        """The same pose with nothing under his feet: legs drawn up and trailing."""
        return mod(p, hip=(p["hip"][0] * 0.4, 0, lift), foot_L=far or (0.26, 0.08, 0.62), toe_L=24, foot_R=near or (-0.34, 0.08, 0.40), toe_R=58, leg_L=1.0, leg_R=1.0)

    def both(total, *steps, legs=None):
        """One clip for the ground and one for the air, frame for frame."""
        legs = legs or {}
        return cue(total, *steps), cue(total, *[(f, legs[f] if f in legs else aloft(p)) for f, p in steps])

    # Needle Storm: coils up side on, and draws needle after needle into the hand by his cheek. Then the whole coil
    # comes undone in one backhand, and the needles stream off his fingertips while the arm holds the line.
    gather = mod(ready, hip=(-0.20, 0, -0.40), hips=(12, -74, 0), spine=(14, -6, 0), head=(4, 0, 0), hand_L=(0.66, -0.52, -0.10), aim_L=1, arm_L=1.05, thumb_L=(-0.6, 0, 1), hand_R=(-0.86, 0.34, 0.06), aim_R=1, arm_R=1.05, foot_L=(0.40, 0.18, 0), foot_R=(-0.56, 0.20, 0.02), toe_R=16)

    # A small pull of the hand and a sink of the hips for every needle.
    gathering = [(8 * i + k, mod(gather, hip=(-0.20 - 0.04 * v, 0, -0.40 - 0.07 * v), spine=(14 + 5 * v, -6 - 8 * v, 0), hand_L=(0.66 - 0.16 * v, -0.52, -0.10 + 0.14 * v), hand_R=(-0.86, 0.34, 0.06 + 0.10 * v))) for i in range(1, 7) for k, v in ((0, 1.0), (4, 0.0))]
    charge = both(56, (0, ready), (4, mod(gather, hip=(-0.12, 0, -0.46), hand_L=(0.40, -0.40, -0.50))), *gathering, (56, gathering[0][1]))

    fling = mod(ready, hip=(0.36, 0, -0.38), hips=(8, -34, 0), spine=(6, 6, 0), head=(4, 0, 0), hand_L=(1.0, 0.02, 0.10), aim_L=1, arm_L=1.62, thumb_L=(0, 0, 1), hand_R=(-0.86, 0.44, 0.34), aim_R=1, arm_R=1.12, foot_L=(0.92, 0.14, 0), foot_R=(-0.62, 0.20, 0.12), toe_R=50)

    def streaming(p, low_, high, frames=(5, 8, 11, 14, 17, 20)):
        """The arm kicks with every needle that leaves it."""
        out = []
        for i, f in enumerate(frames):
            out += [(f, mod(p, hand_L=low_)), (f + 1.5, mod(p, hand_L=high, arm_L=1.44, spine=(p["spine"][0] - 5, p["spine"][1] - 6, 0)))]
        return out
    fling_end = mod(ready, hip=(0.18, 0, -0.32), hips=(14, -30, 0), hand_L=(0.60, 0.30, -0.30), hand_R=(-0.70, 0.40, 0.0), foot_L=(0.60, 0.16, 0), foot_R=(-0.46, 0.18, 0.02))
    throw = cue(38, (0, gather), (2, mod(gather, hip=(-0.28, 0, -0.46), hips=(16, -88, 0), spine=(18, -12, 0), hand_L=(0.34, -0.82, -0.12))), *streaming(fling, (1.0, 0.02, 0.06), (0.98, 0.02, 0.22)), (25, fling), (30, fling_end), (38, ready))

    # In the air he folds over and rakes them down at 45 degrees, heels kicked up behind.
    hail = mod(drop, tilt=26, hip=(0.02, 0, 0.26), hips=(20, -30, 0), spine=(14, 6, 0), head=(20, 0, 0), hand_L=(0.72, 0.02, -0.70), aim_L=1, arm_L=1.62, thumb_L=(0, 0, 1), hand_R=(-0.70, 0.50, 0.62), aim_R=1, arm_R=1.12, foot_L=(-0.20, 0.08, 0.66), toe_L=70, foot_R=(-0.66, 0.10, 0.62), toe_R=90)
    air_throw = cue(38, (0, aloft(gather)), (2, mod(aloft(gather, 0.24, (-0.10, 0.08, 0.86), (0.36, 0.08, 0.92)), hips=(10, -88, 0), spine=(10, -12, 0), hand_L=(0.40, -0.80, -0.16))), *streaming(hail, (0.72, 0.02, -0.70), (0.84, 0.02, -0.54)), (25, hail), (31, mod(drop, hip=(0, 0, 0.08), hips=(16, -20, 0))), (38, drop))

    # Chain: hauls it from behind his back and cracks it over his shoulder like a whip. After that it goes where the
    # stick goes, and his chest, hips and free hand answer every way it swings.
    def swing(degrees):
        a = math.radians(degrees)
        s, c = math.sin(a), math.cos(a)
        back = (1 - c) * 0.5
        return mod(ready, tilt=-9 * c, hip=(-0.10 * c, 0, -0.30 + 0.12 * s), hips=(6 - 4 * s, -46 + 56 * c, 0), spine=(6 - 16 * s, 12 * c, 0), head=(-13 * s, -168 * back ** 2.6, 0),
                   hand_R=(c, 0.10, s), aim_R=1, arm_R=1.34, pole_R=(-0.2, 1, -0.3), thumb_R=(0, 0, 1), hand_L=(-0.62 * c, 0.72, -0.10 - 0.36 * s), aim_L=1, arm_L=1.05,
                   foot_L=(0.44 + 0.06 * c, 0.20, 0), foot_R=(-0.46 + 0.06 * c, 0.20, 0), toe_L=0, toe_R=0, neck_limit=1)
    haul = mod(ready, tilt=0, hip=(-0.22, 0, -0.44), hips=(18, -104, 0), spine=(16, -26, 0), head=(4, 0, 0), hand_R=(-0.90, 0.10, -0.40), aim_R=1, arm_R=1.20, hand_L=(0.70, 0.10, 0.30), aim_L=1, foot_L=(0.40, 0.18, 0.04), foot_R=(-0.62, 0.20, 0), toe_R=10)
    overhead = mod(ready, tilt=-6, hip=(-0.04, 0, -0.16), hips=(-6, -60, 0), spine=(-14, -14, 0), head=(4, 0, 0), hand_R=(-0.30, 0.20, 0.96), aim_R=1, arm_R=1.40, pole_R=(-0.3, 0.8, 0.4), hand_L=(0.80, 0.20, 0.10), aim_L=1, foot_L=(0.46, 0.18, 0.08), foot_R=(-0.50, 0.20, 0.06), toe_R=34)
    crack = mod(swing(0), tilt=10, hip=(0.30, 0, -0.40), hips=(16, 24, 0), spine=(12, 14, 0), arm_R=1.56, hand_R=(1.0, 0.0, 0.06), hand_L=(-0.70, 0.60, 0.20), foot_L=(0.80, 0.16, 0), foot_R=(-0.56, 0.20, 0.10), toe_R=46)
    reel = mod(ready, tilt=-4, hip=(-0.18, 0, -0.30), hips=(-4, -84, 0), spine=(-6, -20, 0), hand_R=(-0.50, 0.50, 0.34), aim_R=1, arm_R=1.15, hand_L=(0.60, 0.30, 0.20), foot_L=(0.40, 0.18, 0.03), foot_R=(-0.46, 0.20, 0))
    chain = both(46, (0, ready), (5, haul), (9, overhead), (12, crack), (16, mod(crack, tilt=2, hip=(0.12, 0, -0.34))), (22, swing(0)), (26, mod(swing(20), hip=(-0.04, 0, -0.30))), (31, reel), (37, mod(reel, hand_R=(-0.70, 0.44, 0.0))), (46, ready))

    # Whoever the chain has caught is hauled in: he throws his whole weight back over the rear leg, both arms and hips
    # tearing round, and comes back up in his stance with the claws cocked as they arrive.
    grip = mod(swing(0), tilt=8, hip=(0.24, 0, -0.34), hips=(12, 10, 0), spine=(10, 10, 0), arm_R=1.46, hand_R=(1.0, 0.0, 0.0), hand_L=(0.86, -0.10, -0.04), aim_L=1, arm_L=1.30, foot_L=(0.66, 0.16, 0), foot_R=(-0.50, 0.20, 0.04), toe_R=30)
    yank = mod(grip, tilt=-26, hip=(-0.26, 0, -0.52), hips=(-6, -70, 0), spine=(-10, -26, 0), head=(4, 0, 0), arm_R=1.20, hand_R=(-0.46, 0.60, 0.16), hand_L=(-0.10, 0.62, 0.34), arm_L=1.10, foot_L=(0.74, 0.14, 0.02), toe_L=-22, foot_R=(-0.44, 0.24, 0), toe_R=0)
    hauled = mod(yank, tilt=-16, hip=(-0.32, 0, -0.56), hips=(4, -96, 0), spine=(6, -26, 0), hand_R=(-0.86, 0.40, 0.10), arm_R=1.12, hand_L=(0.62, 0.20, 0.10), arm_L=1.05, toe_L=-8)
    haul_in = both(26, (0, grip), (2, mod(grip, tilt=12, hip=(0.28, 0, -0.38))), (6, yank), (9, hauled), (13, mod(hauled, tilt=-4, hip=(-0.18, 0, -0.42), hips=(8, -76, 0))), (26, ready))

    # Vanish: gathers himself down over his own hands, spins up on his toes with both arms wound overhead and slams the
    # smoke at his feet. What comes back out of the flash lands on one knee, or flung wide open in the air.
    seal = mod(crouched, hip=(0, 0, -0.56), hips=(26, -90, 0), spine=(30, 0, 0), head=(10, -20, 0), hand_L=(0.10, -0.42, 0.06), aim_L=1, hand_R=(-0.02, 0.42, 0.02), aim_R=1, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), foot_L=(0.24, 0.22, 0), foot_R=(-0.26, 0.22, 0), turn_L=34, turn_R=34)
    sealed = mod(seal, hip=(0, 0, -0.62), spine=(36, 0, 0))
    wound = mod(ready, hip=(0, 0, 0.16), hips=(-8, 270, 0), spine=(-14, 10, 0), head=(-14, 360, 0), hand_L=(0.10, 0.20, 1.0), aim_L=0, arm_L=1.35, hand_R=(0.0, 0.24, 1.0), aim_R=0, arm_R=1.35, foot_L=(0.12, 0.12, 0.26), toe_L=56, foot_R=(-0.12, 0.12, 0.20), toe_R=60)
    slam = mod(crouched, hip=(0.06, 0, -0.60), hips=(56, 350, 0), spine=(40, 0, 0), head=(20, 362, 0), hand_L=(0.40, 0.44, -0.90), aim_L=0, arm_L=1.35, hand_R=(0.30, 0.50, -0.92), aim_R=0, arm_R=1.35, foot_L=(0.30, 0.24, 0), foot_R=(-0.34, 0.24, 0.04), toe_R=20)
    ball = mod(drop, hip=(0, 0, 0.10), hips=(40, 330, 0), spine=(50, 0, 0), head=(20, 360, 0), foot_L=(0.36, 0.08, 0.76), foot_R=(0.28, 0.08, 0.72), hand_L=(0.40, 0.40, -0.40), hand_R=(0.40, 0.40, -0.40), aim_L=0, aim_R=0)
    burst = mod(ready, tilt=-8, hip=(0, 0, 0.20), hips=(-10, 290, 0), spine=(-20, 0, 0), head=(4, 360, 0), hand_L=(0.62, 0.40, 0.74), aim_L=1, arm_L=1.35, hand_R=(-0.76, 0.40, 0.66), aim_R=1, arm_R=1.35, foot_L=(0.62, 0.16, 0.36), toe_L=30, leg_L=1.1, foot_R=(-0.62, 0.18, 0.40), toe_R=66, leg_R=1.1)
    kneel = mod(crouched, hip=(-0.04, 0, -0.68), hips=(30, 318, 0), spine=(30, 0, 0), head=(4, 360, 0), hand_L=(0.52, 0.10, -0.86), aim_L=1, arm_L=1.10, hand_R=(-0.80, 0.50, 0.40), aim_R=1, arm_R=1.10, foot_L=(0.44, 0.20, 0), foot_R=(-0.56, 0.20, 0.05), toe_R=46)
    risen = mod(ready, hips=(ready["hips"][0], 360 + ready["hips"][1], 0), head=(ready["head"][0], 360 + ready["head"][1], 0))
    # The arms go out wide on their way up, round his broad head.
    unfold = mod(ready, hip=(0, 0, -0.34), hips=(8, 50, 0), spine=(4, 4, 0), head=(-2, 130, 0), hand_L=(0.40, 0.95, 0.10), aim_L=0, arm_L=1.25, hand_R=(0.40, 0.95, 0.10), aim_R=0, arm_R=1.25, foot_L=(0.18, 0.18, 0.08), toe_L=30, foot_R=(-0.18, 0.18, 0.06), toe_R=34)
    act = [(0, ready), (8, seal), (20, sealed), (24, mod(sealed, hip=(0, 0, -0.66), hips=(30, -110, 0))), (27.5, unfold), (31, wound), (35, slam), (38, ball), (54, ball), (57, burst)]
    vanish = cue(94, *act, (63, kneel), (76, mod(kneel, hip=(-0.04, 0, -0.62), spine=(26, 0, 0))), (94, risen))
    adrift = mod(burst, tilt=0, hip=(0, 0, 0.12), hips=(4, 330, 0), spine=(0, 0, 0), hand_L=(0.40, 0.70, 0.40), arm_L=1.1, hand_R=(-0.50, 0.70, 0.40), arm_R=1.1, foot_L=(0.24, 0.10, 0.46), foot_R=(-0.36, 0.10, 0.30), leg_L=1.0, leg_R=1.0)
    fallen = mod(drop, hips=(drop["hips"][0], 360 + drop["hips"][1], 0), head=(drop["head"][0], 360 + drop["head"][1], 0))
    vanish_float = cue(94, *[(f, p if f in (31, 57) else aloft(p, 0.06, (-0.20, 0.10, 0.62), (0.32, 0.10, 0.70))) for f, p in act], (70, adrift), (94, fallen))

    # Bouncing Fish: dives off both feet into a tight somersault, opens out of it high with one leg cocked by his ear
    # and slaps it down through whoever is in front. Hitting them throws him back over himself.
    def tuck(pitch, height=0.34, open_=0.0):
        return mod(drop, hip=(0, 0, height), hips=(24 + pitch, -14, 0), spine=(50 - 30 * open_, 0, 0), head=(24, 0, 0), feet_follow=1, head_follows=1, foot_L=(0.40, 0.08, 0.72 - 0.3 * open_), foot_R=(0.32, 0.08, 0.68 - 0.3 * open_), toe_L=20, toe_R=20,
                   hand_L=(0.60, 0.24, -0.50), aim_L=0, hand_R=(0.56, 0.24, -0.54), aim_R=0)
    spring = mod(crouched, tilt=10, hip=(0.20, 0, -0.10), hips=(20, -20, 0), spine=(0, 0, 0), head=(0, 0, 0), hand_L=(0.76, 0.50, 0.66), aim_L=1, arm_L=1.2, hand_R=(-0.10, 0.70, 0.72), aim_R=1, arm_R=1.2, foot_L=(-0.20, 0.14, 0.02), toe_L=60, foot_R=(-0.44, 0.16, 0.04), toe_R=70)
    def poised(turned):
        """Out of the flip: leaning into it, the near knee up by his chest, the other leg folded behind him, one hand on whoever is next and the claws swept back."""
        return mod(drop, hip=(-0.02, 0, 0.30), hips=(turned + 18, -20, 0), spine=(22, -10, 0), head=(4, 0, 0), foot_R=(0.36, 0.06, 1.00), toe_R=10, foot_L=(-0.62, 0.10, 0.86), toe_L=80, hand_L=(0.86, 0.30, 0.24), aim_L=1, arm_L=1.1, hand_R=(-0.86, 0.42, -0.06), aim_R=1, arm_R=1.12)

    def falling(turned):
        """The same as he comes down again: the folded leg reaches for the floor and the arms float up."""
        return mod(poised(turned), hip=(-0.02, 0, 0.24), hips=(turned + 6, -26, 0), spine=(14, -8, 0), foot_R=(0.36, 0.08, 0.76), toe_R=22, foot_L=(-0.40, 0.10, 0.50), toe_L=62, hand_L=(0.64, 0.56, 0.50), hand_R=(-0.70, 0.56, 0.40))

    def slap(up, lean, size=1.62, **kw):
        """The near leg at this angle, the other folded under him, chest thrown the other way."""
        return mod(drop, **{**dict(tilt=-lean, hip=(0.10, 0, 0.26), hips=(0, 34, 0), spine=(-8, -10, 0), head=(8, 0, 0), foot_R=leg(up, size * 1.35, -0.03), toe_R=90 - up, leg_R=size, knee_R=(1, 0.1, 0.3), foot_L=(0.16, 0.06, 0.82), toe_L=40, knee_L=(1, 0.3, 0),
                                   hand_L=(-0.30, 0.86, 0.30), aim_L=1, hand_R=(-0.80, 0.50, 0.10), aim_R=1, arm_R=1.12), **kw})
    fish = cue(44, (0, crouched), (2, mod(crouched, hip=(-0.04, 0, -0.62), hand_L=(-0.50, 0.40, -0.40), aim_L=1, hand_R=(-0.70, 0.40, -0.30), aim_R=1)), (5, spring), (8, tuck(60)), (11, tuck(190)), (15, tuck(320)), (18, poised(360)), (28, mod(poised(360), hip=(-0.04, 0, 0.34), foot_R=(0.34, 0.06, 1.12), foot_L=(-0.68, 0.10, 0.96), hand_R=(-0.86, 0.42, 0.10))), (44, falling(360)))
    fish_kick = cue(50, (0, poised(0)), (1, slap(168, 26, 1.40)), (3, slap(140, 44)), (5, slap(104, 38, 1.68)), (7, slap(74, 20, 1.68)), (9, slap(48, 4, 1.62)), (14, slap(30, -10, 1.40, hand_L=(-0.10, 0.90, 0.40))), (28, mod(drop, hip=(0, 0, 0.12), hips=(20, 0, 0), foot_R=(0.30, 0.08, 0.40))), (50, drop))
    recoil = mod(tuck(0, 0.30), feet_follow=1, head_follows=1, hips=(-30, 10, 0), spine=(-16, 0, 0), head=(-10, 0, 0), foot_L=(0.30, 0.10, 0.36), foot_R=(0.46, 0.08, 0.30), hand_L=(-0.10, 0.70, 0.80), hand_R=(-0.20, 0.70, 0.80))
    fish_bounce = cue(60, (0, slap(48, 4, 1.62, hips=(-10, 20, 0))), (3, recoil), (7, tuck(-160, 0.36)), (12, tuck(-300, 0.36)), (16, tuck(-360, 0.32)), (20, poised(-360)), (30, falling(-360)), (42, mod(drop, hips=(-350, 0, 0))), (60, mod(drop, hips=(-360 + drop["hips"][0], drop["hips"][1], 0))))

    return {
        "nspecial": charge[0], "nspecial_float": charge[1], "nspecial_throw": throw, "nspecial_air": air_throw,
        "sspecial": chain[0], "sspecial_float": chain[1], "sspecial_pull": haul_in[0], "sspecial_pull_float": haul_in[1],
        "sspecial_aim": (36, lambda t: swing(360 * t - 180)), "sspecial_aim_float": (36, lambda t: aloft(swing(360 * t - 180))),
        "uspecial": vanish, "uspecial_float": vanish_float,
        "dspecial": fish, "dspecial_kick": fish_kick, "dspecial_bounce": fish_bounce,
        "jab": cue(17, (0, ready), (1, chop_load), (2, chop), (4, mod(chop, hip=(0.34, 0, -0.30), arm_L=1.50)), (8, chop_back), (17, ready)),
        "ftilt": cue(29, (0, ready), (3, wheel_load), (5, wheel(26, 66, 1.50)), (7, wheel(40, 98, 1.58)), (10, wheel(50, 136, 1.50)), (15, wheel_end), (29, ready)),
        "utilt": cue(33, (0, ready), (3, split_load), (5, split(20, 84, 1.58, -0.02)), (7, split(56, 160, 1.66, 0.0)), (10, split(86, 236, 1.66, 0.04)), (14, split(88, 238, 1.50, 0.04)), (19, split(86, 234, 1.66, 0.04)), (21, split(54, 162, 1.66, 0.0)),
                     (24, split(12, 92, 1.58, -0.02)), (27, axe_end), (33, ready)),
        "dtilt": cue(29, (0, crouched), (3, ankle_load), (5, ankle), (8, ankle_on), (15, ankle_end), (29, crouched)),
        "dash_attack": cue(37, (0, b.push), (1.6, mod(rend_load, hand_L=(-0.16, 0.86, -0.40), hand_R=(-0.16, 0.86, -0.40))), (3, rend_load), (6, rend), (8, rend_up), (11, rend_high), (15, rend_open), (22, rend_end), (37, ready)),
        "fsmash": cue(50, (0, ready), (5, snap_load), (9, snap_hold), (12, snap), (15, snap_on), (20, planted), (24, heel_load), (27, heel), (30, heel_on), (36, heel_down), (50, turned)),
        "usmash": cue(47, (0, ready), (6, cross_load), (10, cross_hold), (12, cross), (13, arms(160, 1.66, hip=(0, 0, 0.32), hips=(-4, -60, 0), spine=(-4, -8, 0), head=(-18, 0, 0), foot_L=(0.16, 0.15, 0.30), foot_R=(-0.20, 0.15, 0.33), toe_L=56, toe_R=60)), (14, cross_open), (15, arms(88, 1.68, hip=(0, 0, 0.12), hips=(4, -62, 0), spine=(8, -6, 0), head=(-2, 0, 0), foot_L=(0.32, 0.17, 0.14), foot_R=(-0.34, 0.17, 0.15), toe_L=30, toe_R=36)), (17, cross_down), (23, cross_land), (33, mod(crouched, hip=(-0.04, 0, -0.40))), (47, ready)),
        "dsmash": cue(49, (0, crouched), (2, mill_load), (5, windmill(28)), (9, windmill(156)), (13, windmill(292)), (18, windmill(464)), (23, windmill(634)), (28, windmill(780, 56, -0.54, 0.30, 1.1)), (34, mill_up), (41, mill_end), (49, mill_ready)),
        "nair": cue(48, (0, drop), (2, spear_load), (3, spear), (7, spear), (12, spear_on), (30, mod(spear_on, leg_R=1.34, foot_R=leg(74, 1.9, -0.03))), (39, mod(drop, foot_R=(0.30, 0.08, 0.46))), (48, drop)),
        "fair": cue(33, (0, drop), (3, rake_load), (5, rake), (7, raked), (11, rake_end), (22, mod(drop, hip=(0, 0, 0.04))), (33, drop)),
        "bair": cue(38, (0, drop), (2, side_load), (4, side), (7, side), (12, side_on), (19, mod(side_on, leg_R=1.52, foot_R=(-2.30, -0.02, 1.16))), (28, mod(drop, hips=(20, -50, 0), head=(4, -40, 0))), (38, drop)),
        "uair": cue(39, (0, mod(drop, feet_follow=1, head_follows=1)), (3, screw_load), (5, screw(166, 90, 1.5, 1.55)), (8, screw(178, 230, 1.5, 1.60, 0.70)), (13, screw(180, 450, 1.5, 1.52, 0.70)), (20, screw(182, 690, 1.45, 1.44, 0.66)), (27, unscrew), (33, flipped), (39, flipped_end)),
        "dair": cue(54, (0, drop), (7, plunge_load), (12, plunge_high), (15, plunge), (19, plunge), (24, plunge_on), (33, mod(plunge_on, leg_R=1.44, foot_R=(0.10, -0.02, -0.34))), (43, mod(drop, hip=(0, 0, 0.12))), (54, drop)),
        # Over the edge without a stop, and both hands tear up and apart as he comes.
        "ledge_attack": cue(42, (0, b.grab), (3, b.haul), (7, b.over), (11, rend_load), (15, mod(rend, hip=(0.30, 0, -0.32))), (17, mod(rend_up, hip=(0.34, 0, -0.20))), (20, mod(rend_high, hip=(0.36, 0, -0.18))), (24, mod(rend_open, hip=(0.32, 0, -0.18))), (31, rend_end), (42, ready)),
        "getup_attack": cue(46, (0, b.prone), (7, b.press), (13, perch), (16, front), (18, mod(front, leg_R=1.34, hips=(-26, 56, 0))), (20, swap), (23, behind), (25, mod(behind, leg_R=1.58)), (32, crouched), (46, ready)),
        "grab": cue(30, (0, ready), (4, reach_back), (7, snatch), (9, snatch), (14, clutch), (20, mod(clutch, hip=(0.12, 0, -0.30))), (30, ready)),
        "catch": cue(8, (0, snatch), (3, mod(snatch, hip=(0.24, 0, -0.30))), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(18, (0, hold(0)), (3, nick_load), (6, nick), (8, nicked), (18, hold(0))),
        "fthrow": cue(32, (0, hold(0)), (6, lean_load), (9, mod(lean_load, hip=(-0.32, 0, -0.38))), (12, ram), (16, rammed), (23, ram_end), (32, ready)),
        "bthrow": cue(40, (0, hold(0)), (5, scoop), (11, over), (18, back_kick), (23, back_kicked), (31, crouched), (40, ready)),
        "uthrow": cue(34, (0, hold(0)), (5, under), (9, under_low), (12, push_up), (15, mod(push_up, hip=(0.08, 0, 0.06), hips=(-160, 0, 0), hand_L=(0.10, 0.50, -0.20), arm_L=1.05, foot_L=(0.20, 0.06, 2.90), foot_R=(0.10, 0.06, 2.94))), (21, push_over), (27, push_land), (34, push_ready)),
        "dthrow": cue(36, (0, hold(0)), (6, hoist), (12, pin), (16, axe), (20, axe), (28, crouched), (36, ready)),
    }
