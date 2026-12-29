"""Bruno's attacks. Times are the exact frames in data/moves/bruno.json.

A wrestler twice as heavy as anybody needs to be. His arms are the longest in the game and his hands
stay open, ready to take hold (fist.L and fist.R close them). Everything starts slowly and lands with
the whole of him behind it. His eyes stay on the target (neck_limit in rig.py) in every attack but
the ones that go behind him or right over."""
import math
from types import SimpleNamespace
from rig import flow


def attacks(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, low, coil, float_, idle0 = b.mod, b.low0, b.coil, b.float_, b.idle0
    from anims import gait
    TAU = 2 * math.pi

    def cue(total, *steps):
        """Speed carries through the poses of a blow, so it never brakes half way."""
        return (total, flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in steps]), 1)

    def leg(degrees, reach=1.0, out=0.0):
        """Foot target for a straight leg. 0 is down, 90 straight ahead, -90 behind, 180 up."""
        a = math.radians(degrees)
        return (math.sin(a) * reach, out, 1 - math.cos(a) * reach)

    def arm(side, degrees, size=1.4, out=0.04, pole=(-0.3, 0.8, -0.4)):
        """One straight arm on a circle in the world. 0 is down, 90 straight ahead, 180 up, 270 behind."""
        a = math.radians(degrees)
        return {"hand." + side: (math.sin(a), out, -math.cos(a)), "aim." + side: 1, "arm." + side: size, "pole." + side: pole}

    def both(degrees, size=1.4, grip=-0.20):
        """Both hands together on that circle."""
        return {**arm("L", degrees, size, grip, (-0.4, 0.9, -0.3)), **arm("R", degrees, size, grip, (-0.4, 0.9, -0.3))}

    def spread(degrees, size=1.4):
        """Arms on both sides of him. 0 is hanging, 90 level in front and behind, 180 together overhead."""
        a = math.radians(degrees)
        return {"hand.L": (math.sin(a), 0.02, -math.cos(a)), "hand.R": (-math.sin(a), 0.02, -math.cos(a)), "aim.L": 1, "aim.R": 1, "arm.L": size, "arm.R": size, "pole.L": (-0.2, 1, 0), "pole.R": (0.2, 1, 0)}

    fists = {"fist.L": 1, "fist.R": 1}
    ready, crouched, drop = idle0, low, float_

    # --- On the ground ---
    # Jab: an open palm shoved into their face from the front foot.
    palm_load = mod(ready, hip=(-0.18, 0, -0.24), hips=(8, 10, 0), spine=(10, 16, 0), head=(4, 0, 0), hand_L=(0.24, 0.40, -0.04), arm_L=1.0, hand_R=(0.62, 0.20, -0.10))
    palm = mod(ready, hip=(0.24, 0, -0.26), hips=(2, -42, 0), spine=(2, -30, 0), head=(4, 0, 0), hand_L=(1.0, -0.04, 0.10), arm_L=1.46, point_L=(0.30, 0, 0.95), thumb_L=(-0.2, -0.9, 0.2), hand_R=(-0.10, 0.50, -0.10), foot_L=(0.72, 0.20, 0), foot_R=(-0.52, 0.24, 0.08), toe_R=30)
    palm_back = mod(palm, hip=(0.10, 0, -0.22), hips=(6, -34, 0), spine=(8, -12, 0), hand_L=(0.84, 0.04, 0.0), arm_L=1.10)

    # Forward tilt: the backhand slap. The whole of the longest arm in the game swung flat across.
    slap_load = mod(ready, tilt=-8, hip=(-0.28, 0, -0.32), hips=(6, 40, 0), spine=(12, 26, 0), head=(4, 0, 0), hand_R=(0.62, -0.74, 0.16), arm_R=1.05, hand_L=(0.16, 0.86, -0.36), aim_L=0, foot_L=(-0.32, 0.24, 0), foot_R=(0.24, 0.22, 0.16))
    slap = mod(ready, tilt=14, hip=(0.36, 0, -0.36), hips=(-2, 26, 0), spine=(-4, 10, 0), head=(6, 0, 0), hand_R=(1.0, 0.0, 0.10), arm_R=1.62, hand_L=(-0.55, 0.74, -0.10), aim_L=0, foot_L=(-0.62, 0.24, 0.12), toe_L=46, foot_R=(0.88, 0.20, 0))
    slapped = mod(slap, hip=(0.38, 0, -0.35), hips=(-4, 6, 0), spine=(-6, -4, 0), hand_R=(0.94, 0.34, 0.14), arm_R=1.62)
    slap_end = mod(slap, tilt=8, hip=(0.34, 0, -0.34), hips=(0, -44, 0), spine=(0, -36, 0), hand_R=(-0.10, 1.0, 0.16), arm_R=1.16, hand_L=(-0.10, 0.74, -0.30))

    # Up tilt: the great swat. He stays down like a gorilla, bent over his front knee, and one long arm goes over his head from the front to the back.
    # bend is how far the elbow folds over him: the hand comes that much closer while the elbow stays high.
    def swat(degrees, size, bend=0.0, **kw):
        a, far = math.radians(degrees), 1 - bend
        return {**mod(ready, aim_L=1, arm_L=1, foot_L=(-0.44, 0.30, 0), foot_R=(0.44, 0.28, 0), **kw), **arm("R", degrees, size, 0.0, (0, 0.5, 1)), "hand.R": (math.sin(a) * far, 0.06, -math.cos(a) * far), "thumb.R": (0, 0.3, 1), "point.R": (0, 0, 0), "wrist.R": (0, 0, 0)}
    swat_load = swat(40, 0.94, hip=(-0.10, 0, -0.50), hips=(34, 26, 0), spine=(30, 20, 0), head=(4, 0, 0), hand_L=(0.10, 0.50, -0.60))
    swat_front = swat(99, 1.60, hip=(-0.10, 0, -0.36), hips=(26, 24, 0), spine=(18, 16, 0), head=(2, 0, 0), hand_L=(0.24, 0.40, -0.66))
    swat_top = swat(180, 2.02, 0.12, hip=(-0.16, 0, -0.18), hips=(24, 0, 0), spine=(20, -6, 0), head=(4, 0, 0), hand_L=(0.40, 0.30, -0.60))
    swat_back = swat(254, 1.92, 0.10, hip=(-0.24, 0, -0.36), hips=(30, -24, 0), spine=(28, -18, 0), head=(6, 0, 0), hand_L=(0.44, 0.26, -0.56))
    swat_end = swat(292, 1.34, 0.20, hip=(-0.18, 0, -0.42), hips=(28, -34, 0), spine=(22, -18, 0), head=(4, 0, 0), hand_L=(0.50, 0.26, -0.60))

    # Down tilt: down on one knee, the arm mown across the floor.
    mow_load = mod(crouched, hip=(-0.24, 0, -0.56), hips=(20, 36, 0), spine=(24, 24, 0), head=(4, 0, 0), hand_R=(-0.40, 0.70, -0.20), foot_L=(-0.40, 0.26, 0.05), foot_R=(0.36, 0.26, 0))
    mow = mod(crouched, tilt=10, hip=(0.18, 0, -0.62), hips=(30, 24, 0), spine=(20, 26, 0), head=(14, 0, 0), hand_R=(1.0, 0.0, -0.36), aim_R=1, arm_R=1.60, thumb_R=(0, 1, 0.2), hand_L=(-0.50, 0.70, 0.10), foot_L=(-0.62, 0.26, 0.10), toe_L=46, foot_R=(0.66, 0.26, 0))
    mown = mod(mow, hips=(28, 0, 0), spine=(20, -4, 0), hand_R=(0.80, -0.56, -0.34), arm_R=1.36)

    # Dash attack: the running lariat. One arm straight out like a gate, the other fist pumping behind.
    gate_load = mod(b.push, hip=(0.0, 0, -0.32), hips=(16, 24, 0), spine=(14, 26, 0), head=(6, 0, 0), hand_R=(-0.30, 0.90, 0.20), hand_L=(0.40, 0.30, -0.30), fist_R=1, fist_L=1)
    gate = mod(b.push, tilt=16, hip=(0.40, 0, -0.16), hips=(4, 30, 0), spine=(0, 26, 0), head=(4, 0, 0), hand_R=(1.0, 0.0, 0.22), aim_R=1, arm_R=1.52, hand_L=(-0.60, 0.60, -0.20), foot_L=(-0.86, 0.14, 0.40), toe_L=72, foot_R=(0.46, 0.12, 0.10), toe_R=-6, fist_R=1, fist_L=1)
    gate_on = mod(gate, tilt=12, hip=(0.42, 0, -0.22), hips=(6, 18, 0), spine=(2, 14, 0), hand_R=(0.96, 0.24, 0.20), arm_R=1.46, foot_L=(0.36, 0.14, 0.20), toe_L=0, foot_R=(-0.66, 0.14, 0.24), toe_R=60)
    gate_stop = mod(crouched, hip=(0.12, 0, -0.44), hips=(10, -30, 0), spine=(18, -20, 0), head=(4, 0, 0), hand_R=(0.30, 0.90, -0.05), hand_L=(-0.40, 0.70, -0.20), foot_L=(0.66, 0.22, 0), foot_R=(-0.46, 0.24, 0.05), toe_R=26)

    # What he brings to his smashes (props.py) leads, and both fists follow it. on is where his hands are on a circle round his shoulders,
    # point where the thing points: 0 down, 90 ahead, 180 up, 270 behind. The point runs ahead of the hands on the way up and stays behind them on the way down.
    BAT, CHAIR, HAMMER = 0, 1, 2

    def wield(which, pose, on, point, reach=0.9, size=1.0, hold=1, **kw):
        return {**pose, "aim.L": 0, "aim.R": 0, "fist.L": 1, "fist.R": 1, "pole.L": (-0.2, 1.0, -0.5), "pole.R": (-0.2, 1.0, -0.5), "tool": hold, "tool_is": which, "tool_size": size,
                "tool_on": on, "tool_point": point, "tool_reach": reach, **{"tool_" + k: x for k, x in kw.items()}}

    def bare(which, pose, like):
        """The same with empty hands, before he has it and after he has let it go."""
        return {**pose, **{k: x for k, x in like.items() if k.startswith("tool")}, "tool": 0, "tool_size": 0}

    # Forward smash: the steel chair. Up over his head with the flat of it turned to the crowd, a long step, and down on them with his whole back.
    chair_take = wield(CHAIR, mod(ready, hip=(-0.10, 0, -0.34), hips=(10, -34, 0), spine=(14, -10, 0), head=(4, 0, 0), foot_L=(0.24, 0.24, 0), foot_R=(-0.34, 0.26, 0)), 80, 146, 1.16, roll=-30)
    chair_up = wield(CHAIR, mod(ready, hip=(-0.18, 0, -0.18), hips=(0, -34, 0), spine=(0, -12, 0), head=(6, 0, 0), foot_L=(0.30, 0.22, 0.04), foot_R=(-0.40, 0.26, 0)), 140, 184, 1.58, roll=-40)
    chair_load = wield(CHAIR, mod(ready, hip=(-0.26, 0, -0.18), hips=(-10, -34, 0), spine=(-8, -12, 0), head=(10, 0, 0), foot_L=(0.36, 0.22, 0.14), toe_L=-12, foot_R=(-0.42, 0.26, 0)), 204, 230, 1.42, roll=-46)
    chair_back = wield(CHAIR, mod(chair_load, hip=(-0.34, 0, -0.20), hips=(-18, -38, 0), spine=(-16, -14, 0), head=(10, 0, 0), foot_L=(0.42, 0.22, 0.34), toe_L=-20), 214, 252, 1.40, roll=-42)
    chair_over = wield(CHAIR, mod(ready, hip=(0.10, 0, -0.10), hips=(-2, -16, 0), spine=(-6, -6, 0), head=(12, 0, 0), foot_L=(0.80, 0.22, 0.10), toe_L=-14, foot_R=(-0.44, 0.24, 0.10), toe_R=34), 168, 204, 1.56, roll=-36)
    chair_hit = wield(CHAIR, mod(ready, hip=(0.36, 0, -0.34), hips=(20, -4, 0), spine=(18, -2, 0), head=(6, 0, 0), foot_L=(0.92, 0.22, 0), foot_R=(-0.52, 0.24, 0.16), toe_R=50), 104, 124, 1.34, roll=-32)
    chair_down = wield(CHAIR, mod(chair_hit, hip=(0.38, 0, -0.46), hips=(34, 0, 0), spine=(30, 0, 0), head=(12, 0, 0)), 60, 80, 1.22, roll=-30)
    chair_floor = wield(CHAIR, mod(chair_down, hip=(0.36, 0, -0.50), hips=(38, 0, 0), spine=(34, 0, 0)), 52, 78, 1.16, roll=-28)
    chair_ring = wield(CHAIR, mod(chair_down, hip=(0.32, 0, -0.46), hips=(32, -4, 0), spine=(28, -2, 0)), 56, 86, 1.12, roll=-30)
    chair_drop = wield(CHAIR, mod(ready, hip=(0.14, 0, -0.28), hips=(12, -12, 0), spine=(14, -6, 0), head=(4, 0, 0), foot_L=(0.60, 0.22, 0), foot_R=(-0.40, 0.24, 0.04), toe_R=18), 60, 84, 1.16, roll=-40)
    sit_up = mod(crouched, grounded=1, hip=(0.02, 0, -0.62), hips=(-20, 0, 0), spine=(40, 0, 0), head=(6, 0, 0), foot_L=(0.56, 0.24, 0), foot_R=(0.30, 0.26, 0), hand_L=(0.40, 0.60, -0.40), hand_R=(-0.40, 0.70, -0.60))

    # Up smash: the baseball bat. A batter's stance with the front knee up, then a home run straight into the sky: from low in front of him,
    # over his horns, and down behind his back. The same on both sides.
    def batter(on, point, reach, lean, size=1.0, off=(0, 0, 0), pole=(-0.2, 1.0, -0.5), **kw):
        return {**wield(BAT, mod(ready, **kw), on, point, reach, size, lean=lean, off=off), "pole.R": pole}
    under = (-0.3, 0.6, -1.0)
    bat_take = batter(-94, -154, 1.20, 32, off=(0.06, -0.34, 0), pole=under, hip=(-0.10, 0, -0.22), hips=(6, -58, 0), spine=(6, -14, 0), head=(0, 0, 0), foot_L=(0.28, 0.20, 0.04), foot_R=(-0.34, 0.22, 0))
    bat_load = batter(-96, -158, 1.20, 30, off=(0.06, -0.34, 0), pole=under, hip=(-0.20, 0, -0.26), hips=(4, -76, 0), spine=(2, -22, 0), head=(-4, 0, 0), foot_L=(0.24, 0.12, 0.40), toe_L=20, foot_R=(-0.32, 0.22, 0))
    bat_drop = batter(-50, -88, 1.12, 58, off=(0, -0.20, 0), hip=(-0.06, 0, -0.44), hips=(12, -56, 0), spine=(12, -20, 0), head=(-6, 0, 0), foot_L=(0.46, 0.22, 0.04), foot_R=(-0.36, 0.22, 0))
    bat_low = batter(8, -14, 1.02, 58, hip=(0.04, 0, -0.44), hips=(12, -34, 0), spine=(10, -10, 0), head=(-10, 0, 0), foot_L=(0.46, 0.22, 0), foot_R=(-0.36, 0.22, 0.06), toe_R=24)
    bat_front = batter(66, 74, 1.24, 24, hip=(0.10, 0, -0.24), hips=(2, -8, 0), spine=(-2, 2, 0), head=(-22, 0, 0), foot_L=(0.42, 0.22, 0), foot_R=(-0.36, 0.22, 0.12), toe_R=42)
    bat_top = batter(172, 190, 1.56, 2, hip=(0.04, 0, 0.10), hips=(-10, 14, 0), spine=(-14, 10, 0), head=(-26, 0, 0), foot_L=(0.28, 0.20, 0.10), foot_R=(-0.24, 0.20, 0.16), toe_L=34, toe_R=54)
    bat_behind = batter(204, 274, 1.62, 6, hip=(0.08, 0, -0.02), hips=(-20, 24, 0), spine=(-20, 14, 0), head=(-14, 0, 0), foot_L=(0.36, 0.22, 0.04), foot_R=(-0.26, 0.20, 0.14), toe_L=8, toe_R=50)
    bat_round = batter(208, 298, 1.60, 8, hip=(0.08, 0, -0.10), hips=(-18, 26, 0), spine=(-18, 16, 0), head=(-14, 0, 0), foot_L=(0.38, 0.22, 0), foot_R=(-0.28, 0.20, 0.12), toe_R=46)
    # Back past his right horn onto the shoulder. He stays and watches it go.
    bat_past = batter(176, 262, 1.52, 0, off=(0, -0.55, 0), hip=(0.05, 0, -0.10), hips=(-10, 2, 0), spine=(-12, -2, 0), head=(-20, 0, 0), foot_L=(0.38, 0.22, 0), foot_R=(-0.28, 0.20, 0.10), toe_R=36)
    bat_down = batter(126, 238, 1.10, -20, off=(0, -0.80, 0), hip=(0.02, 0, -0.10), hips=(-8, -14, 0), spine=(-10, -8, 0), head=(-24, 0, 0), foot_L=(0.37, 0.22, 0), foot_R=(-0.29, 0.21, 0.07), toe_R=28)
    bat_watch = batter(86, 218, 0.74, -30, off=(0, -0.62, -0.10), pole=under, hip=(0.0, 0, -0.10), hips=(-6, -30, 0), spine=(-8, -14, 0), head=(-26, 0, 0), foot_L=(0.36, 0.22, 0), foot_R=(-0.30, 0.22, 0.04), toe_R=20)

    # Down smash: the sledgehammer. It lies on the floor behind him, he heaves it round, and then it pulls him: two whole turns, low and wide.
    # He leans away from it all the while, and in the end its head stops on the floor in front of him.
    def heft(round_, lead, on=70, point=80, reach=1.56, size=1.0, **kw):
        """round_ is where the hammer is, in degrees to the left of straight ahead. His hips are lead degrees further."""
        pose = dict(hip=(-0.04, 0, -0.50), spine=(2, 0, 0), head=(14, 0, 0), head_follows=1, feet_turn=1, foot_L=(0.24, 0.26, 0), foot_R=(-0.24, 0.26, 0))
        pose.update(kw)
        lean_ = pose.pop("lean", -24)
        return wield(HAMMER, mod(ready, hips=(lean_, round_ + lead, 0), **pose), on, point, reach, size, follow=1, yaw=-lead, roll=90)
    still = dict(head_follows=0, feet_turn=0, foot_L=(0.48, 0.26, 0), foot_R=(-0.14, 0.24, 0))
    heave_take = heft(-126, 78, 46, 70, 1.28, lean=14, hip=(-0.06, 0, -0.34), spine=(18, -20, 0), head=(4, 0, 0), **still)
    heave_low = heft(-146, 74, 46, 71, 1.40, lean=18, hip=(-0.10, 0, -0.42), spine=(20, -30, 0), head=(4, 0, 0), **still)
    heave_pull = heft(-128, 88, 52, 76, 1.50, lean=6, hip=(0.04, 0, -0.42), spine=(14, -18, 0), head=(6, 0, 0), **{**still, "feet_turn": 0.4})
    turning = lambda at, lead=14, lift=0.0, **kw: heft(at, lead, foot_L=(0.26, 0.26, 0.10 * (1 - lift)), foot_R=(-0.26, 0.26, 0.10 * lift), toe_L=16 * (1 - lift), toe_R=16 * lift, **kw)
    planted = heft(702, -14, 56, 68, 1.20, lean=20, hip=(0.0, 0, -0.40), spine=(24, 0, 0), head=(16, 0, 0), foot_L=(0.36, 0.26, 0), foot_R=(-0.36, 0.26, 0), head_follows=0, feet_turn=0)
    leaning = heft(702, -12, 58, 62, 1.12, lean=16, hip=(0.0, 0, -0.30), spine=(18, 0, 0), head=(10, 0, 0), foot_L=(0.36, 0.26, 0), foot_R=(-0.36, 0.26, 0), head_follows=0, feet_turn=0)
    ready_round = mod(ready, hips=(ready["hips"][0], ready["hips"][1] + 720, ready["hips"][2]))

    # --- In the air. The feet mark stays put; the body leans and turns around it. ---
    # Neutral air: the double lariat. Both arms straight out, one whole turn.
    def whirl(turn, size=1.0, **kw):
        return mod(drop, hip=(0, 0, 0.10), hips=(0, turn, 0), spine=(0, 0, 0), head_follows=1, hand_L=(0.10, 0.98, 0.10), hand_R=(0.10, 0.98, 0.10), arm_L=size, arm_R=size, foot_L=(0.16, 0.12, 0.44), foot_R=(-0.10, 0.12, 0.40), toe_L=40, toe_R=46, fist_L=1, fist_R=1, **kw)
    whirl_load = mod(drop, hip=(0, 0, 0.04), hips=(8, 40, 0), spine=(14, 24, 0), hand_L=(0.50, -0.10, 0.0), hand_R=(-0.40, 0.70, 0.10), foot_L=(0.36, 0.10, 0.66), foot_R=(0.06, 0.12, 0.56), fist_L=1, fist_R=1)
    whirl_rest = mod(drop, hips=(4, -736, 0), head_follows=1)

    # Forward air: the big chop. The arm comes from behind his back, over the horns, and down in front of him.
    def chop(degrees, size, **kw):
        return {**mod(drop, aim_L=0, **kw), **arm("R", degrees, size, 0.02, (-0.2, 1, 0.3)), "thumb.R": (0, 1, 0.3)}
    chop_load = chop(214, 1.10, hip=(-0.14, 0, 0.12), hips=(-16, -34, 0), spine=(-14, -24, 0), head=(8, 0, 0), hand_L=(0.70, 0.30, 0.10), foot_L=(0.36, 0.10, 0.60), foot_R=(-0.10, 0.12, 0.60))
    chop_high = chop(236, 1.20, hip=(-0.20, 0, 0.16), hips=(-22, -44, 0), spine=(-20, -30, 0), head=(10, 0, 0), hand_L=(0.80, 0.24, 0.20), foot_L=(0.40, 0.10, 0.70), foot_R=(-0.06, 0.12, 0.66))
    chop_up = chop(140, 1.60, hip=(0.06, 0, 0.16), hips=(2, 4, 0), spine=(4, 6, 0), head=(6, 0, 0), hand_L=(0.10, 0.70, 0.0), foot_L=(0.10, 0.10, 0.56), foot_R=(-0.24, 0.12, 0.60))
    chopped = chop(84, 1.68, hip=(0.18, 0, 0.18), hips=(16, 24, 0), spine=(12, 20, 0), head=(6, 0, 0), hand_L=(-0.40, 0.74, 0.0), foot_L=(-0.20, 0.10, 0.50), foot_R=(-0.40, 0.12, 0.60), toe_L=54, toe_R=66)
    chop_down = chop(36, 1.56, hip=(0.20, 0, 0.16), hips=(26, 34, 0), spine=(22, 26, 0), head=(10, 0, 0), hand_L=(-0.55, 0.70, 0.10), foot_L=(-0.30, 0.10, 0.56), foot_R=(-0.50, 0.12, 0.66), toe_L=60, toe_R=70)

    # Back air: the mule kick. Knees to his chest, then both boots straight out behind.
    mule_load = mod(drop, hip=(0.06, 0, 0.20), hips=(34, 0, 0), spine=(30, 0, 0), head=(4, -30, 0), foot_L=(0.44, 0.10, 0.80), foot_R=(0.36, 0.10, 0.76), hand_L=(0.60, 0.40, -0.20), hand_R=(0.56, 0.44, -0.24))
    # Body and legs are one long bow, the arms thrown out in front of him, and he looks back over his shoulder at whoever gets it.
    mule = mod(drop, hip=(0.10, 0, 0.18), hips=(80, 0, 0), spine=(-14, 0, 0), head=(4, -120, 0), foot_L=leg(-92, 1.66, 0.06), foot_R=leg(-102, 1.66, 0.06), toe_L=88, toe_R=98, leg_L=1.54, leg_R=1.54, knee_L=(0.2, 0.3, -1), knee_R=(0.2, 0.3, -1),
               hand_L=(0.86, 0.46, 0.30), aim_L=1, hand_R=(0.70, 0.66, 0.10), aim_R=1, arm_L=1.10, arm_R=1.10)
    mule_on = mod(mule, hip=(0.10, 0, 0.16), hips=(66, 0, 0), leg_L=1.36, leg_R=1.36, hand_L=(0.80, 0.56, 0.36), hand_R=(0.60, 0.74, 0.20))

    # Up air: the thunderclap. His belly and boots swing up until he lies on his back in the air, his hands grow, open wide in front of him
    # and behind him, and clap together above. The same on both sides.
    def clap(degrees, size, big, middle=0.0, **kw):
        # The palms face each other, one from the front and one from behind. middle 1 brings both in front of his nose.
        a = math.radians(degrees)
        hands = {"hand.L": (math.sin(a) + 0.12 * middle, 0.02 - 0.33 * middle, -math.cos(a)), "hand.R": (-math.sin(a) + 0.12 * middle, 0.02 - 0.33 * middle, -math.cos(a))}
        return {**mod(drop, feet_follow=1, **kw), **spread(degrees, size), **hands, "big.L": big, "big.R": big, "thumb.L": (0, 1, 0), "thumb.R": (0, -1, 0), "point.L": (0, 0, 0), "point.R": (0, 0, 0), "wrist.L": (0, 0, 0), "wrist.R": (0, 0, 0)}
    clap_load = clap(28, 1.05, 1.1, tilt=10, hip=(-0.06, 0, -0.04), hips=(8, -24, 0), spine=(18, -8, 0), head=(-4, 0, 0), foot_L=(0.20, 0.10, 0.50), foot_R=(-0.04, 0.12, 0.44))
    clap_wide = clap(100, 1.48, 1.5, tilt=-44, hip=(0.42, 0, 0.10), hips=(0, -30, 0), spine=(4, -8, 0), head=(-40, 0, 0), foot_L=(0.40, 0.12, 0.40), foot_R=(0.20, 0.14, 0.30))
    clap_top = clap(174, 1.46, 1.7, 1, tilt=-82, hip=(0.56, 0, 0.30), hips=(0, -26, 0), spine=(10, -6, 0), head=(-66, 0, 0), foot_L=(0.52, 0.12, 0.44), foot_R=(0.40, 0.14, 0.34))
    clap_end = clap(174, 1.36, 1.5, 1, tilt=-70, hip=(0.48, 0, 0.24), hips=(0, -24, 0), spine=(10, -6, 0), head=(-56, 0, 0), foot_L=(0.46, 0.12, 0.44), foot_R=(0.32, 0.14, 0.34))

    # Down air: the double stomp. Pulls his knees up to the belt and drops both boots through whoever is there.
    stomp_load = mod(drop, hip=(0, 0, 0.30), hips=(4, -10, 0), spine=(26, 0, 0), head=(20, 0, 0), foot_L=(0.36, 0.14, 1.06), foot_R=(0.24, 0.14, 1.00), toe_L=-6, toe_R=-6, hand_L=(0.20, 0.86, 0.30), hand_R=(-0.10, 0.90, 0.30), fist_L=1, fist_R=1)
    stomp_high = mod(stomp_load, hip=(-0.02, 0, 0.40), hand_L=(0.20, 0.80, 0.56), hand_R=(-0.10, 0.84, 0.56), foot_L=(0.36, 0.14, 1.20), foot_R=(0.24, 0.14, 1.14))
    # Bent over his own boots, fists flung up behind his back, one boot deeper than the other: nobody stands like that.
    stomp = mod(drop, hip=(-0.18, 0, 0.56), hips=(34, -16, 0), spine=(30, 0, 0), head=(34, 0, 0), foot_L=(0.36, 0.22, -0.30), foot_R=(-0.02, 0.18, -0.54), toe_L=-14, toe_R=8, leg_L=1.56, leg_R=1.60, knee_L=(1, 0.8, 0.3), knee_R=(1, 0.5, 0), hand_L=(-0.46, 0.70, 0.62), hand_R=(-0.60, 0.72, 0.50), arm_L=1.14, arm_R=1.14, fist_L=1, fist_R=1)
    stomp_on = mod(stomp, hip=(-0.12, 0, 0.44), hips=(26, -14, 0), spine=(24, 0, 0), foot_L=(0.34, 0.22, -0.14), foot_R=(-0.02, 0.18, -0.34), leg_L=1.38, leg_R=1.42)

    # --- Grab, hold and throws: the left hand holds, always ---
    reach_back = mod(crouched, hip=(-0.20, 0, -0.40), hips=(10, 24, 0), spine=(10, 20, 0), head=(4, 0, 0), hand_L=(-0.20, 0.80, 0.05), hand_R=(-0.10, 0.86, 0.0), foot_L=(0.34, 0.22, 0.05), foot_R=(-0.40, 0.24, 0))
    snatch = mod(ready, hip=(0.34, 0, -0.36), hips=(18, -34, 0), spine=(16, -20, 0), head=(4, 0, 0), hand_L=(1.0, -0.05, 0.0), arm_L=1.62, thumb_L=(0, 0, 1), point_L=(0, 0, 0), hand_R=(0.90, 0.30, -0.10), arm_R=1.40, foot_L=(0.94, 0.20, 0), foot_R=(-0.60, 0.24, 0.12), toe_R=46)
    clutch = mod(snatch, hip=(0.18, 0, -0.30), hips=(16, -16, 0), spine=(18, -6, 0), hand_L=(0.84, -0.30, -0.12), arm_L=1.12, hand_R=(0.72, 0.06, -0.34), arm_R=1.10, pole_R=(-0.4, 1, -0.3), fist_L=1, fist_R=1)
    grip = mod(ready, neck_limit=1, hip=(-0.02, 0, -0.16), hips=(0, -28, 0), spine=(4, -10, 0), head=(6, 0, 0), hand_L=(0.95, -0.08, 0.14), aim_L=1, arm_L=1.34, thumb_L=(0, 0, 1), point_L=(0, 0, 0), fist_L=1, hand_R=(0.06, 0.62, -0.62), aim_R=0, pole_R=(-0.7, 0.9, 0), point_R=(0, 0, 0), thumb_R=(1, -0.3, 0), fist_R=1,
               foot_L=(0.46, 0.22, 0), foot_R=(-0.46, 0.26, 0))

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(-0.02, 0, -0.16 + 0.016 * s), hand_L=(0.95, -0.08, 0.14 + 0.04 * s), hand_R=(0.06, 0.62, -0.62 + 0.04 * c))

    # Pummel: his forehead, against theirs.
    butt_load = mod(grip, hip=(-0.12, 0, -0.14), hips=(-14, -20, 0), spine=(-16, -8, 0), head=(-16, 0, 0), arm_L=1.44)
    butt = mod(grip, hip=(0.16, 0, -0.22), hips=(22, -16, 0), spine=(26, -4, 0), head=(34, 0, 0), arm_L=1.10, hand_R=(-0.40, 0.66, -0.20))

    # Overhead, flat on both palms: how he carries people about.
    def press_up(size=1.30, **kw):
        return {**mod(ready, hips=(0, -14, 0), spine=(-6, 0, 0), head=(-6, 0, 0), foot_L=(0.32, 0.24, 0), foot_R=(-0.32, 0.26, 0), **kw), **both(180, size, 0.30), "thumb.L": (0, 0, 0), "thumb.R": (0, 0, 0), "point.L": (-0.55, 0.65, 0.42), "point.R": (-0.55, 0.65, 0.42)}
    under = {**mod(low, hip=(0.12, 0, -0.52), hips=(24, 0, 0), spine=(18, 0, 0), head=(-6, 0, 0), foot_L=(0.34, 0.26, 0), foot_R=(-0.34, 0.26, 0)), **both(86, 1.26, 0.06), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    shoulder = {**mod(under, hip=(0.04, 0, -0.44), hips=(4, 0, 0), spine=(4, 0, 0)), **both(146, 1.06, 0.20), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    aloft = press_up(1.36, hip=(0, 0, 0.0))

    def carry_stand(t):
        s, c = math.sin(TAU * t), math.cos(TAU * t)
        return {**press_up(1.30 + 0.015 * s, hip=(0.02 * c, 0, -0.16 + 0.018 * s)), "neck_limit": 1}

    def carry_walk(t):
        fl, tl = gait(t, 0.36, 0.14, 0.62, -12, 26)
        fr, tr = gait(t + 0.5, 0.36, 0.14, 0.62, -12, 26)
        sway = math.sin(TAU * t + 0.6)
        return {**press_up(1.30, hip=(0, 0.05 * sway, -0.18 + 0.030 * math.cos(2 * TAU * t + 0.8))), "hips": (4, -8 * math.cos(TAU * t), 5 * sway), "spine": (-6, 8 * math.cos(TAU * t), -7 * sway), "neck_limit": 1,
                "foot.L": (fl[0], 0.20, fl[2]), "foot.R": (fr[0], 0.20, fr[2]), "toe.L": tl, "toe.R": tr}
    carry_squat = {**press_up(1.10, hip=(0, 0, -0.52)), "hips": (12, -10, 0)}
    carry_rise = {**press_up(1.24, hip=(0, 0, 0.0)), "foot.L": (0.24, 0.14, 0.30), "foot.R": (-0.26, 0.16, 0.06), "toe.L": 30, "toe.R": 60}
    carry_air = {**press_up(1.30, hip=(0, 0, 0.0)), "foot.L": (0.28, 0.16, 0.40), "foot.R": (-0.26, 0.18, 0.24), "toe.L": 26, "toe.R": 46}

    def carry_fall(t):
        s = math.sin(TAU * t)
        return {**carry_air, "arm.L": 1.32 + 0.02 * s, "arm.R": 1.32 + 0.02 * s, "foot.L": (0.28, 0.16, 0.38 + 0.03 * s), "foot.R": (-0.26, 0.18, 0.24 - 0.03 * s), "neck_limit": 1}

    # Off his hands: hurled ahead, dropped behind, shoved up, or driven into the floor. The same on the ground and in the air.
    heave_load = {**press_up(1.16, hip=(-0.18, 0, -0.26)), "hips": (-14, -10, 0), "spine": (-16, 0, 0), **both(204, 1.14, 0.26)}
    heave = {**press_up(1.5, hip=(0.24, 0, -0.18)), "hips": (22, -10, 0), "spine": (18, 0, 0), "head": (4, 0, 0), **both(116, 1.56, 0.22), "foot.L": (0.70, 0.22, 0), "foot.R": (-0.56, 0.24, 0.12), "toe.R": 46}
    heaved = {**mod(heave, hip=(0.24, 0, -0.30), hips=(28, -10, 0)), **both(70, 1.24, 0.26)}
    toss_load = {**press_up(1.14, hip=(0.12, 0, -0.30)), "hips": (12, 0, 0), "spine": (10, 0, 0), **both(166, 1.14, 0.26)}
    toss = {**press_up(1.5, hip=(-0.02, 0, -0.10)), "hips": (-20, 0, 0), "spine": (-24, 0, 0), "head": (-30, 0, 0), **both(236, 1.50, 0.26), "foot.L": (0.40, 0.24, 0.04), "toe.L": -14}
    tossed = mod(toss, hip=(-0.02, 0, -0.16), hips=(-12, 0, 0), spine=(-14, 0, 0), arm_L=1.2, arm_R=1.2)
    shove_load = {**press_up(0.96, hip=(0, 0, -0.56)), "hips": (12, -10, 0)}
    shove = {**press_up(1.62, hip=(0, 0, 0.14)), "head": (-34, 0, 0), "foot.L": (0.26, 0.24, 0.12), "foot.R": (-0.26, 0.26, 0.12), "toe.L": 40, "toe.R": 40}
    slam_load = {**press_up(1.44, hip=(-0.04, 0, 0.04)), "hips": (-10, -10, 0), "spine": (-12, 0, 0)}
    slam = {**mod(low, hip=(0.18, 0, -0.54), hips=(44, -10, 0), spine=(38, 0, 0), head=(20, 0, 0), foot_L=(0.54, 0.28, 0), foot_R=(-0.44, 0.28, 0.06), toe_R=30), **both(71, 1.44, 0.14), "thumb.L": (0.5, 0, 1), "thumb.R": (0.5, 0, 1)}

    # Back throw: the suplex. Arms round them, over backward in one great arch, and they land first.
    hug = {**mod(low, hip=(0.24, 0, -0.44), hips=(10, 0, 0), spine=(10, 0, 0), head=(0, 0, 0), foot_L=(0.40, 0.26, 0), foot_R=(-0.26, 0.26, 0)), **both(92, 1.12, -0.10), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1), **fists}
    hoist = {**mod(hug, hip=(0.10, 0, 0.04), hips=(-30, 0, 0), spine=(-26, 0, 0), head=(-20, 0, 0), foot_L=(0.28, 0.26, 0), foot_R=(-0.10, 0.26, 0), toe_L=10, toe_R=10), **both(176, 1.26, -0.06), "thumb.L": (-1, 0, 0), "thumb.R": (-1, 0, 0)}
    bridge = {**mod(hoist, hip=(0.20, 0, -0.36), hips=(-88, 0, 0), spine=(-40, 0, 0), head=(-20, 0, 0), foot_L=(0.46, 0.28, 0), foot_R=(0.30, 0.28, 0), toe_L=20, toe_R=20), **both(262, 1.34, -0.04), "thumb.L": (0, 0, -1), "thumb.R": (0, 0, -1)}
    laid = mod(bridge, grounded=1, hip=(0.16, 0, -0.60), hips=(-86, 0, 0), spine=(-4, 0, 0), head=(14, 0, 0), hand_L=(-0.70, 0.70, -0.10), hand_R=(-0.70, 0.70, -0.10), arm_L=1.0, arm_R=1.0, foot_L=(0.80, 0.24, 0.0), foot_R=(0.66, 0.26, 0.0), fist_L=0, fist_R=0)

    # Up throw: the airplane spin. Two turns with them over his head, then away they go.
    def plane(turn, **kw):
        return {**press_up(1.36, hip=(0, 0, -0.10), **kw), "hips": (0, turn, 0), "head_follows": 1, "feet_follow": 1, "foot.L": (0.20, 0.22, 0), "foot.R": (-0.20, 0.24, 0)}

    # Down throw: the chokeslam. One arm lifts them as high as it goes and puts them through the floor.
    choke = {**mod(grip, hip=(-0.04, 0, 0.06), hips=(-10, -20, 0), spine=(-8, -10, 0), head=(-20, 0, 0), foot_L=(0.36, 0.24, 0), foot_R=(-0.36, 0.26, 0.04), toe_R=24, hand_R=(-0.30, 0.80, 0.10)), **arm("L", 152, 1.60, -0.04, (-0.4, 0.9, -0.3)), "thumb.L": (-1, 0, 0.4), "fist.L": 1}
    choke_slam = {**mod(low, hip=(0.24, 0, -0.56), hips=(44, -34, 0), spine=(34, -14, 0), head=(24, 0, 0), foot_L=(0.66, 0.28, 0), foot_R=(-0.50, 0.28, 0.08), toe_R=36, hand_R=(-0.50, 0.70, 0.50)), **arm("L", 66, 1.52, -0.02, (-0.4, 0.9, -0.3)), "thumb.L": (0.5, 0, 1), "fist.L": 1}

    # Getup attack: rolls up onto one knee and sweeps both arms round him, front and back.
    sweep_load = mod(crouched, hip=(-0.04, 0, -0.58), hips=(30, 30, 0), spine=(24, 20, 0), head=(4, 0, 0), hand_L=(0.40, -0.20, -0.30), hand_R=(-0.30, 0.60, -0.20))
    sweep = {**mod(crouched, hip=(0.04, 0, -0.56), hips=(18, -50, 0), spine=(14, -16, 0), head=(6, 0, 0), foot_L=(0.44, 0.28, 0), foot_R=(-0.44, 0.28, 0)), **spread(68, 1.62)}
    sweep_on = {**mod(sweep, hips=(18, -66, 0)), **spread(64, 1.36)}

    import anims_bruno_specials
    # Ledge attack: heaves himself up, and shoves whoever stands there back across the stage with both hands.
    ledge_load = mod(ready, hip=(-0.16, 0, -0.44), hips=(16, -14, 0), spine=(22, -4, 0), head=(2, 0, 0), hand_L=(0.62, 0.26, 0.02), arm_L=0.90, hand_R=(0.60, 0.26, 0.02), arm_R=0.90, point_L=(0.30, 0, 0.95), point_R=(0.30, 0, 0.95), foot_L=(0.36, 0.24, 0), foot_R=(-0.42, 0.26, 0.04), toe_R=20)
    ledge_shove = mod(ledge_load, hip=(0.30, 0, -0.36), hips=(18, -8, 0), spine=(10, -2, 0), head=(2, 0, 0), hand_L=(1.0, 0.10, 0.04), arm_L=1.52, hand_R=(1.0, 0.12, 0.0), arm_R=1.52, point_L=(0.25, 0, 0.97), point_R=(0.25, 0, 0.97), foot_L=(0.80, 0.22, 0), foot_R=(-0.62, 0.24, 0.12), toe_R=46)
    return {
        **anims_bruno_specials.specials(b, SimpleNamespace(**locals())),
        "jab": cue(24, (0, ready), (3, palm_load), (5, palm), (7, mod(palm, arm_L=1.40)), (13, palm_back), (24, ready)),
        "ftilt": cue(38, (0, ready), (5, slap_load), (8, slap), (11, slapped), (16, slap_end), (26, mod(ready, hip=(0.14, 0, -0.22), hips=(6, -40, 0))), (38, ready)),
        "utilt": cue(38, (0, ready), (4, swat_load), (6, swat_front), (9, swat_top), (12, swat_back), (17, swat_end), (22, mod(ready, hip=(-0.02, 0, -0.30), hips=(4, -34, 0), hand_R=(-0.62, 0.86, -0.12), aim_R=1, arm_R=1.12)), (28, mod(ready, hip=(0, 0, -0.26))), (38, ready)),
        "dtilt": cue(32, (0, crouched), (4, mow_load), (7, mow), (10, mown), (18, mod(mown, arm_R=1.0, hip=(0.04, 0, -0.56))), (32, crouched)),
        "dash_attack": cue(46, (0, b.push), (4, gate_load), (8, gate), (13, mod(gate, hip=(0.42, 0, -0.20))), (18, gate_on), (28, gate_stop), (46, ready)),
        "fsmash": cue(66, (0, bare(CHAIR, ready, chair_take)), (2, bare(CHAIR, mod(ready, hip=(-0.06, 0, -0.28)), chair_take)), (5, chair_take), (7, chair_up), (9, chair_load), (15, chair_back), (17, chair_over), (19, chair_hit), (22, chair_down), (24, chair_floor), (28, chair_ring), (40, mod(chair_ring, hip=(0.30, 0, -0.42))), (52, chair_drop), (56, bare(CHAIR, mod(ready, hip=(0.10, 0, -0.24), foot_L=(0.52, 0.22, 0), foot_R=(-0.36, 0.24, 0)), chair_drop)), (66, bare(CHAIR, ready, chair_drop))),
        "usmash": cue(54, (0, bare(BAT, ready, bat_take)), (2, bare(BAT, mod(ready, hip=(-0.05, 0, -0.22), hand_L=(0.74, -0.36, 0.16), hand_R=(0.10, 0.90, 0.20)), bat_take)), (5, bat_take), (8, bat_load), (10, bat_drop), (11, bat_low), (12.5, bat_front), (15, bat_top), (18, bat_behind), (22, bat_round), (26, bat_past), (30, bat_down), (34, bat_watch), (42, mod(bat_watch, hip=(0.0, 0, -0.16), hips=(0, -30, 0), spine=(0, -12, 0), head=(-10, 0, 0))), (46, bare(BAT, mod(ready, hip=(0.0, 0, -0.22)), bat_watch)), (54, bare(BAT, ready, bat_watch))),
        # Like the lariat in the air, it lingers where it points to both sides of him, and whips round in between.
        "dsmash": cue(60, (0, bare(HAMMER, ready, heave_take)), (2, bare(HAMMER, mod(ready, hip=(-0.04, 0, -0.30)), heave_take)), (4, heave_take), (7, heave_low), (10, heave_pull), (13, turning(-32, 22)), (16, turning(34, 14, 1)), (18, turning(146, 14, 0.5)), (21, turning(214, 14, 0)), (23, turning(326, 14, 0.5)), (26, turning(394, 14, 1)), (28, turning(506, 12, 0.5)), (31, turning(572, 10, 0)), (36, heft(672, 0, 62, 74, 1.34, lean=2)), (41, planted), (50, leaning), (54, bare(HAMMER, mod(ready_round, hip=(0, 0, -0.26)), leaning)), (60, bare(HAMMER, ready_round, leaning))),
        # He lingers where his arms reach out to both sides, and whips round where they point at the camera and away from it.
        "nair": cue(48, (0, drop), (4, whirl_load), (7, whirl(-58, 1.50)), (10, whirl(-118, 1.50)), (12, whirl(-238, 1.50)), (16, whirl(-302, 1.46)), (18, whirl(-418, 1.44)), (23, whirl(-486, 1.40)), (34, whirl_rest), (48, mod(drop, hips=(10, -740, 0), head_follows=1))),
        "fair": cue(48, (0, drop), (6, chop_load), (9, chop_high), (11, chop_up), (13, chopped), (16, chop_down), (24, mod(chop_down, arm_R=1.1)), (36, drop), (48, drop)),
        "bair": cue(44, (0, drop), (6, mule_load), (9, mule), (12, mod(mule, leg_L=1.48, leg_R=1.48)), (17, mule_on), (28, mod(drop, hips=(24, -10, 0), foot_L=(0.20, 0.12, 0.60), foot_R=(0.0, 0.14, 0.50))), (44, drop)),
        "uair": cue(38, (0, drop), (4, clap_load), (7, clap_wide), (10, clap_top), (13, clap_end), (24, mod(drop, hand_L=(0.46, 0.80, 0.20), hand_R=(-0.20, 0.90, 0.20))), (38, drop)),
        "dair": cue(50, (0, drop), (8, stomp_load), (13, stomp_high), (16, stomp), (20, stomp_on), (30, mod(drop, foot_L=(0.28, 0.12, 0.30), foot_R=(-0.10, 0.14, 0.20))), (50, drop)),
        "ledge_attack": cue(52, (0, b.grab), (5, b.haul), (9, b.over), (14, ledge_load), (18, ledge_shove), (22, mod(ledge_shove, hip=(0.34, 0, -0.38), arm_L=1.42, arm_R=1.42)), (32, mod(crouched, hip=(0.10, 0, -0.40))), (52, ready)),
        "getup_attack": cue(48, (0, b.prone), (7, b.press), (14, sweep_load), (18, sweep), (22, sweep_on), (32, crouched), (48, ready)),
        "grab": cue(34, (0, ready), (5, reach_back), (8, snatch), (10, snatch), (15, clutch), (22, mod(clutch, hip=(0.10, 0, -0.26))), (34, ready)),
        "catch": cue(8, (0, {**snatch, "fist.L": 1}), (3, {**mod(snatch, hip=(0.24, 0, -0.30)), "fist.L": 1}), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(20, (0, hold(0)), (4, butt_load), (7, butt), (10, mod(butt, hip=(0.12, 0, -0.20))), (20, hold(0))),
        "fthrow": cue(18, (0, hold(0)), (6, under), (11, shoulder), (16, aloft), (18, aloft)),
        "bthrow": cue(50, (0, hold(0)), (6, hug), (12, hoist), (18, bridge), (23, laid), (34, laid), (42, mod(sit_up, hips=(-10, 0, 0))), (50, ready)),
        "uthrow": cue(48, (0, hold(0)), (4, under), (8, plane(0)), (16, plane(-280)), (24, plane(-720)), (28, {**plane(-720), **both(180, 1.60, 0.30), "hip": (0, 0, 0.10)}), (38, mod(ready, hips=(10, -735, 0), head_follows=1)), (48, mod(ready, hips=(10, -750, 0), head_follows=1))),
        "dthrow": cue(42, (0, hold(0)), (6, choke), (9, mod(choke, hip=(-0.04, 0, 0.14))), (13, choke_slam), (16, mod(choke_slam, hip=(0.24, 0, -0.61))), (23, choke_slam), (28, {**mod(choke_slam, hip=(0.16, 0, -0.52), hips=(30, -30, 0), spine=(24, -12, 0)), **arm("L", 78, 1.14, 0.04, (-0.4, 0.9, -0.3))}), (34, crouched), (42, ready)),
        "carry_stand": (64, carry_stand), "carry_walk": (52, carry_walk), "carry_fall": (44, carry_fall),
        "carry_squat": cue(6, (0, carry_stand(0)), (6, carry_squat)), "carry_jump": cue(24, (0, carry_squat), (6, carry_rise), (24, carry_fall(0))), "carry_land": cue(12, (0, carry_air), (4, carry_squat), (12, carry_stand(0))),
        "cfthrow": cue(34, (0, carry_stand(0)), (6, heave_load), (11, heave), (16, heaved), (34, ready)),
        "cbthrow": cue(34, (0, carry_stand(0)), (6, toss_load), (11, toss), (16, tossed), (34, ready)),
        "cuthrow": cue(34, (0, carry_stand(0)), (6, shove_load), (10, shove), (16, mod(shove, arm_L=1.4, arm_R=1.4, hip=(0, 0, 0.0))), (34, ready)),
        "cdthrow": cue(36, (0, carry_stand(0)), (6, slam_load), (12, slam), (18, slam), (36, ready)),
    }
