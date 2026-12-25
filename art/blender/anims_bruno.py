"""Bruno's attacks. Times are the exact frames in data/moves/bruno.json.

A wrestler twice as heavy as anybody needs to be. His arms are the longest in the game and his hands
stay open, ready to take hold (fist.L and fist.R close them). Everything starts slowly and lands with
the whole of him behind it. His eyes stay on the target (neck_limit in rig.py) in every attack but
the ones that go behind him or right over."""
import math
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
    slap_load = mod(ready, tilt=-8, hip=(-0.28, 0, -0.32), hips=(6, 40, 0), spine=(12, 26, 0), head=(4, 0, 0), hand_R=(0.62, -0.74, 0.16), arm_R=1.05, hand_L=(-0.20, 0.66, -0.30), aim_L=0, foot_L=(-0.32, 0.24, 0), foot_R=(0.24, 0.22, 0.16))
    slap = mod(ready, tilt=14, hip=(0.36, 0, -0.36), hips=(-2, 26, 0), spine=(-4, 10, 0), head=(6, 0, 0), hand_R=(1.0, 0.0, 0.10), arm_R=1.62, hand_L=(-0.55, 0.74, -0.10), aim_L=0, foot_L=(-0.62, 0.24, 0.12), toe_L=46, foot_R=(0.88, 0.20, 0))
    slapped = mod(slap, hip=(0.38, 0, -0.35), hips=(-4, 6, 0), spine=(-6, -4, 0), hand_R=(0.94, 0.34, 0.14), arm_R=1.62)
    slap_end = mod(slap, tilt=8, hip=(0.34, 0, -0.34), hips=(0, -44, 0), spine=(0, -36, 0), hand_R=(-0.10, 1.0, 0.16), arm_R=1.16, hand_L=(-0.10, 0.74, -0.30))

    # Up tilt: the great swat. One open hand goes right over him, floor to floor, and he goes up on his toes under it.
    def swat(degrees, size, **kw):
        return {**mod(ready, aim_L=0, arm_L=1, **kw), **arm("R", degrees, size, 0.0, (0, 1, 0.2)), "thumb.R": (0, 0.3, 1)}
    swat_load = swat(26, 0.98, hip=(-0.04, 0, -0.56), hips=(26, 20, 0), spine=(26, 16, 0), head=(-6, 0, 0), hand_L=(-0.30, 0.60, -0.50), foot_L=(-0.30, 0.26, 0), foot_R=(0.30, 0.24, 0))
    swat_front = swat(88, 1.52, hip=(0.12, 0, -0.18), hips=(6, 26, 0), spine=(0, 14, 0), head=(-14, 0, 0), hand_L=(-0.45, 0.70, -0.30), foot_L=(-0.30, 0.26, 0.02), foot_R=(0.30, 0.24, 0))
    swat_top = swat(180, 1.52, hip=(0.0, 0, 0.12), hips=(-6, 0, 0), spine=(-12, 0, 0), head=(-36, 0, 0), hand_L=(0.10, 0.85, -0.40), foot_L=(-0.20, 0.24, 0.10), foot_R=(0.20, 0.24, 0.10), toe_L=36, toe_R=36)
    swat_back = swat(272, 1.50, hip=(-0.10, 0, -0.16), hips=(-12, -30, 0), spine=(-14, -20, 0), head=(-20, 0, 0), hand_L=(0.60, 0.50, -0.20), foot_L=(-0.30, 0.26, 0), foot_R=(0.30, 0.24, 0.02))
    swat_end = swat(320, 1.10, hip=(-0.08, 0, -0.28), hips=(2, -34, 0), spine=(4, -16, 0), head=(-4, 0, 0), hand_L=(0.62, 0.36, -0.20), foot_L=(-0.20, 0.26, 0), foot_R=(0.20, 0.24, 0))

    # Down tilt: down on one knee, the arm mown across the floor.
    mow_load = mod(crouched, hip=(-0.24, 0, -0.56), hips=(20, 36, 0), spine=(24, 24, 0), head=(4, 0, 0), hand_R=(-0.40, 0.70, -0.20), foot_L=(-0.40, 0.26, 0.05), foot_R=(0.36, 0.26, 0))
    mow = mod(crouched, tilt=10, hip=(0.18, 0, -0.62), hips=(30, 24, 0), spine=(20, 26, 0), head=(14, 0, 0), hand_R=(1.0, 0.0, -0.36), aim_R=1, arm_R=1.60, thumb_R=(0, 1, 0.2), hand_L=(-0.50, 0.70, 0.10), foot_L=(-0.62, 0.26, 0.10), toe_L=46, foot_R=(0.66, 0.26, 0))
    mown = mod(mow, hips=(28, 0, 0), spine=(20, -4, 0), hand_R=(0.80, -0.56, -0.34), arm_R=1.36)

    # Dash attack: the running lariat. One arm straight out like a gate, the other fist pumping behind.
    gate_load = mod(b.push, hip=(0.0, 0, -0.32), hips=(16, 24, 0), spine=(14, 26, 0), head=(6, 0, 0), hand_R=(-0.30, 0.90, 0.20), hand_L=(0.40, 0.30, -0.30), fist_R=1, fist_L=1)
    gate = mod(b.push, tilt=16, hip=(0.40, 0, -0.16), hips=(4, 30, 0), spine=(0, 26, 0), head=(4, 0, 0), hand_R=(1.0, 0.0, 0.22), aim_R=1, arm_R=1.52, hand_L=(-0.60, 0.60, -0.20), foot_L=(-0.86, 0.14, 0.40), toe_L=72, foot_R=(0.46, 0.12, 0.10), toe_R=-6, fist_R=1, fist_L=1)
    gate_on = mod(gate, tilt=12, hip=(0.42, 0, -0.22), hips=(6, 18, 0), spine=(2, 14, 0), hand_R=(0.96, 0.24, 0.20), arm_R=1.46, foot_L=(0.36, 0.14, 0.20), toe_L=0, foot_R=(-0.66, 0.14, 0.24), toe_R=60)
    gate_stop = mod(crouched, hip=(0.12, 0, -0.44), hips=(10, -30, 0), spine=(18, -20, 0), head=(4, 0, 0), hand_R=(0.30, 0.90, -0.05), hand_L=(-0.40, 0.70, -0.20), foot_L=(0.66, 0.22, 0), foot_R=(-0.46, 0.24, 0.05), toe_R=26)

    # Forward smash: the dropkick. Sinks, springs, lies flat in the air and puts both boots through them. Then he has to get up.
    kick_load = mod(coil, hip=(-0.30, 0, -0.50), hips=(28, -10, 0), spine=(30, 0, 0), head=(-4, 0, 0), hand_L=(-0.55, 0.50, -0.30), hand_R=(-0.55, 0.50, -0.30), foot_L=(0.16, 0.18, 0), foot_R=(-0.16, 0.18, 0))
    kick_hold = mod(kick_load, hip=(-0.38, 0, -0.60), hips=(32, -10, 0), hand_L=(-0.74, 0.44, 0.0), hand_R=(-0.74, 0.44, 0.0))
    kick_up = mod(drop, hip=(-0.04, 0, 0.36), hips=(-46, 0, 0), spine=(34, 0, 0), head=(4, 0, 0), foot_L=(0.44, 0.08, 0.94), foot_R=(0.40, 0.08, 0.90), hand_L=(0.20, 0.80, 0.10), hand_R=(0.10, 0.84, 0.05))
    kick = mod(drop, hip=(0.18, 0, 0.62), hips=(-82, 0, 0), spine=(4, 0, 0), head=(26, 0, 0), foot_L=leg(88, 1.72, -0.02), foot_R=leg(84, 1.72, -0.02), toe_L=-84, toe_R=-80, leg_L=1.52, leg_R=1.52, knee_L=(1, 0.1, 0.4), knee_R=(1, 0.1, 0.4), hand_L=(-0.10, 0.92, 0.30), hand_R=(-0.20, 0.92, 0.26))
    kick_on = mod(kick, hip=(0.20, 0, 0.44), leg_L=1.40, leg_R=1.40)
    flat = mod(kick, grounded=1, hip=(0.10, 0, -0.60), hips=(-78, 0, 0), spine=(20, 0, 0), head=(20, 0, 0), foot_L=(1.10, 0.16, 0.50), foot_R=(1.00, 0.20, 0.30), toe_L=-40, toe_R=-30, leg_L=1.05, leg_R=1.05, hand_L=(-0.30, 0.90, -0.20), hand_R=(-0.30, 0.90, -0.20))
    sit_up = mod(crouched, grounded=1, hip=(0.02, 0, -0.62), hips=(-20, 0, 0), spine=(40, 0, 0), head=(6, 0, 0), foot_L=(0.56, 0.24, 0), foot_R=(0.30, 0.26, 0), hand_L=(0.40, 0.60, -0.40), hand_R=(-0.40, 0.70, -0.60))

    # Up smash: the toss. The horns go down to the floor in front of him, then everything he has throws them up and over his back.
    gore_load = mod(crouched, hip=(-0.10, 0, -0.58), hips=(58, -8, 0), spine=(40, 0, 0), head=(50, 0, 0), hand_L=(-0.40, 0.70, -0.10), hand_R=(-0.40, 0.70, -0.10), foot_L=(0.34, 0.28, 0), foot_R=(-0.40, 0.28, 0.04), **{"fist_L": 1, "fist_R": 1})
    gore_low = mod(gore_load, hip=(-0.16, 0, -0.66), hips=(66, -8, 0), head=(56, 0, 0))
    gore_front = mod(gore_load, hip=(0.24, 0, -0.20), hips=(30, -6, 0), spine=(16, 0, 0), head=(38, 0, 0), hand_L=(-0.70, 0.60, 0.0), hand_R=(-0.70, 0.60, 0.0), foot_L=(0.34, 0.26, 0), foot_R=(-0.40, 0.26, 0.08), toe_R=30)
    gore_top = mod(gore_load, hip=(0.08, 0, 0.42), hips=(-10, 0, 0), spine=(-18, 0, 0), head=(-6, 0, 0), hand_L=(-0.40, 0.80, -0.50), hand_R=(-0.40, 0.80, -0.50), foot_L=(0.14, 0.18, 0.36), foot_R=(-0.20, 0.18, 0.44), toe_L=60, toe_R=66)
    gore_back = mod(gore_top, hip=(0.20, 0, 0.30), hips=(-34, 0, 0), spine=(-34, 0, 0), head=(-44, 0, 0), hand_L=(0.10, 0.92, -0.30), hand_R=(0.10, 0.92, -0.30), foot_L=(0.34, 0.18, 0.40), foot_R=(0.0, 0.20, 0.40), toe_L=36, toe_R=50)
    gore_land = mod(coil, hip=(0.0, 0, -0.46), hips=(10, 0, 0), spine=(14, 0, 0), head=(0, 0, 0), hand_L=(0.10, 0.90, 0.0), hand_R=(0.10, 0.90, 0.0), foot_L=(0.28, 0.26, 0), foot_R=(-0.28, 0.26, 0))

    # Down smash: the splash. Up on his toes with both arms high, then flat on his belly, and the floor jumps on both sides of him.
    flop_load = {**mod(ready, hip=(-0.06, 0, -0.48), hips=(16, 0, 0), spine=(16, 0, 0), head=(0, 0, 0), foot_L=(0.20, 0.24, 0), foot_R=(-0.20, 0.24, 0)), **both(-30, 1.0, 0.40)}
    flop_high = {**mod(drop, hip=(-0.04, 0, 0.62), hips=(10, 0, 0), spine=(-14, 0, 0), head=(14, 0, 0), foot_L=(-0.10, 0.12, 0.40), foot_R=(-0.26, 0.14, 0.50), toe_L=60, toe_R=66), **both(160, 1.2, 0.36)}
    flop = mod(drop, grounded=1, hip=(0.0, 0, -0.60), hips=(88, 0, 0), spine=(-6, 0, 0), head=(30, 0, 0), feet_follow=1, hand_L=(0.98, 0.16, -0.14), aim_L=1, arm_L=1.62, hand_R=(0.98, 0.16, -0.14), aim_R=1, arm_R=1.62, foot_L=(0.02, 0.16, -0.62), foot_R=(0.06, 0.20, -0.60), toe_L=70, toe_R=70, leg_L=1.60, leg_R=1.60)
    flop_on = mod(flop, hip=(0.0, 0, -0.50), spine=(-14, 0, 0), arm_L=1.44, arm_R=1.44, leg_L=1.40, leg_R=1.40, foot_L=(0.02, 0.16, -0.42), foot_R=(0.06, 0.20, -0.40))
    flop_up = mod(b.press, leg_L=1.0, leg_R=1.0)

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
    mule = mod(drop, hip=(0.10, 0, 0.44), hips=(78, 0, 0), spine=(6, 0, 0), head=(4, -120, 0), foot_L=leg(-88, 1.66, -0.02), foot_R=leg(-94, 1.66, -0.02), toe_L=86, toe_R=92, leg_L=1.54, leg_R=1.54, knee_L=(0.2, 0.3, -1), knee_R=(0.2, 0.3, -1), hand_L=(0.80, 0.40, 0.10), hand_R=(0.76, 0.44, 0.0))
    mule_on = mod(mule, hip=(0.10, 0, 0.38), leg_L=1.36, leg_R=1.36)

    # Up air: the thunderclap. Both great hands swing up from his sides and meet over the horns. The same on both sides.
    def clap(degrees, size, **kw):
        return {**mod(drop, **kw), **spread(degrees, size)}
    clap_load = clap(30, 1.05, hip=(0, 0, -0.04), hips=(14, -40, 0), spine=(20, -14, 0), head=(-10, 0, 0), foot_L=(0.34, 0.12, 0.70), foot_R=(-0.10, 0.14, 0.64))
    clap_wide = clap(96, 1.52, hip=(0, 0, 0.10), hips=(0, -50, 0), spine=(0, -16, 0), head=(-20, 0, 0), foot_L=(0.24, 0.12, 0.50), foot_R=(-0.20, 0.14, 0.46))
    clap_top = clap(196, 1.50, hip=(0, 0, 0.26), hips=(-6, -44, 0), spine=(-14, -12, 0), head=(-40, 0, 0), foot_L=(0.12, 0.10, 0.20), foot_R=(-0.16, 0.12, 0.16), toe_L=60, toe_R=66)
    clap_end = clap(190, 1.24, hip=(0, 0, 0.16), hips=(0, -36, 0), spine=(-4, -8, 0), head=(-24, 0, 0), foot_L=(0.20, 0.10, 0.36), foot_R=(-0.20, 0.12, 0.30))

    # Down air: the double stomp. Pulls his knees up to the belt and drops both boots through whoever is there.
    stomp_load = mod(drop, hip=(0, 0, 0.30), hips=(4, -10, 0), spine=(26, 0, 0), head=(20, 0, 0), foot_L=(0.36, 0.14, 1.06), foot_R=(0.24, 0.14, 1.00), toe_L=-6, toe_R=-6, hand_L=(0.20, 0.86, 0.30), hand_R=(-0.10, 0.90, 0.30), fist_L=1, fist_R=1)
    stomp_high = mod(stomp_load, hip=(-0.02, 0, 0.40), hand_L=(0.20, 0.80, 0.56), hand_R=(-0.10, 0.84, 0.56), foot_L=(0.36, 0.14, 1.20), foot_R=(0.24, 0.14, 1.14))
    stomp = mod(drop, hip=(-0.02, 0, 0.56), hips=(-10, -10, 0), spine=(10, 0, 0), head=(34, 0, 0), foot_L=(0.14, 0.05, -0.52), foot_R=(0.04, 0.05, -0.50), toe_L=10, toe_R=10, leg_L=1.56, leg_R=1.56, hand_L=(-0.10, 0.80, 0.70), hand_R=(-0.20, 0.84, 0.66), fist_L=1, fist_R=1)
    stomp_on = mod(stomp, hip=(-0.02, 0, 0.44), foot_L=(0.14, 0.06, -0.34), foot_R=(0.04, 0.06, -0.30), leg_L=1.38, leg_R=1.38)

    # --- Grab, hold and throws: the left hand holds, always ---
    reach_back = mod(crouched, hip=(-0.20, 0, -0.40), hips=(10, 24, 0), spine=(10, 20, 0), head=(4, 0, 0), hand_L=(-0.20, 0.80, 0.05), hand_R=(-0.10, 0.86, 0.0), foot_L=(0.34, 0.22, 0.05), foot_R=(-0.40, 0.24, 0))
    snatch = mod(ready, hip=(0.34, 0, -0.36), hips=(18, -34, 0), spine=(16, -20, 0), head=(4, 0, 0), hand_L=(1.0, -0.05, 0.0), arm_L=1.62, thumb_L=(0, 0, 1), point_L=(0, 0, 0), hand_R=(0.90, 0.30, -0.10), arm_R=1.40, foot_L=(0.94, 0.20, 0), foot_R=(-0.60, 0.24, 0.12), toe_R=46)
    clutch = mod(snatch, hip=(0.18, 0, -0.30), hips=(16, -16, 0), spine=(18, -6, 0), hand_L=(0.66, -0.40, -0.05), arm_L=1.05, hand_R=(0.62, -0.36, -0.16), arm_R=1.05, fist_L=1, fist_R=1)
    grip = mod(ready, neck_limit=1, hip=(-0.02, 0, -0.16), hips=(0, -28, 0), spine=(4, -10, 0), head=(6, 0, 0), hand_L=(0.95, -0.08, 0.14), aim_L=1, arm_L=1.34, thumb_L=(0, 0, 1), point_L=(0, 0, 0), fist_L=1, hand_R=(-0.10, 0.60, -0.40), aim_R=0,
               foot_L=(0.46, 0.22, 0), foot_R=(-0.46, 0.26, 0))

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(-0.02, 0, -0.16 + 0.016 * s), hand_L=(0.95, -0.08, 0.14 + 0.04 * s), hand_R=(-0.10, 0.60, -0.40 + 0.05 * c))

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
    slam = {**mod(low, hip=(0.18, 0, -0.54), hips=(44, -10, 0), spine=(38, 0, 0), head=(20, 0, 0), foot_L=(0.54, 0.28, 0), foot_R=(-0.44, 0.28, 0.06), toe_R=30), **both(61, 1.44, 0.14), "thumb.L": (0.5, 0, 1), "thumb.R": (0.5, 0, 1)}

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

    # Only for show: both arms up, and then once more with everything he has.
    flex_load = mod(ready, hip=(-0.02, 0, -0.16), hips=(14, 0, 0), spine=(20, 0, 0), head=(-4, 0, 0), hand_L=(0.42, 0.10, -0.42), hand_R=(0.42, 0.10, -0.42), foot_L=(0.10, 0.30, 0), foot_R=(-0.06, 0.32, 0), fist_L=1, fist_R=1)
    flex = mod(flex_load, hip=(0.02, 0, 0.0), hips=(-6, 0, 0), spine=(-12, 0, 0), head=(-4, 0, 0), hand_L=(0.10, 0.62, 0.66), hand_R=(0.10, 0.62, 0.66))
    flex.update({"pole.L": (0, 1, -0.3), "pole.R": (0, 1, -0.3)})
    flex_more = mod(flex, hip=(0.02, 0, 0.03), spine=(-17, 0, 0), head=(4, 0, 0), hand_L=(0.06, 0.52, 0.62), hand_R=(0.06, 0.52, 0.62))
    return {
        "flex": cue(84, (0, ready), (10, flex_load), (20, flex), (32, mod(flex, hip=(0, 0, -0.05), spine=(-8, 0, 0))), (42, flex_more), (62, flex_more), (84, ready)),
        "jab": cue(24, (0, ready), (3, palm_load), (5, palm), (7, mod(palm, arm_L=1.40)), (13, palm_back), (24, ready)),
        "ftilt": cue(38, (0, ready), (5, slap_load), (8, slap), (11, slapped), (16, slap_end), (26, mod(ready, hip=(0.14, 0, -0.22), hips=(6, -40, 0))), (38, ready)),
        "utilt": cue(38, (0, ready), (4, swat_load), (6, swat_front), (9, swat_top), (12, swat_back), (17, swat_end), (28, mod(ready, hip=(0, 0, -0.26))), (38, ready)),
        "dtilt": cue(32, (0, crouched), (4, mow_load), (7, mow), (10, mown), (18, mod(mown, arm_R=1.0, hip=(0.04, 0, -0.56))), (32, crouched)),
        "dash_attack": cue(46, (0, b.push), (4, gate_load), (8, gate), (13, mod(gate, hip=(0.42, 0, -0.20))), (18, gate_on), (28, gate_stop), (46, ready)),
        "fsmash": cue(66, (0, ready), (8, kick_load), (13, kick_hold), (16, kick_up), (19, kick), (23, kick_on), (30, flat), (42, mod(flat, spine=(26, 0, 0))), (53, sit_up), (66, ready)),
        "usmash": cue(54, (0, ready), (7, gore_load), (10, gore_low), (12, gore_front), (15, gore_top), (19, gore_back), (29, gore_land), (38, crouched), (54, ready)),
        "dsmash": cue(60, (0, ready), (6, flop_load), (11, flop_high), (15, flop), (18, flop_on), (32, mod(flop_on, spine=(-6, 0, 0), arm_L=1.1, arm_R=1.1, leg_L=1.1, leg_R=1.1, foot_L=(0.02, 0.16, -0.10), foot_R=(0.06, 0.20, -0.08))), (42, flop_up), (51, crouched), (60, ready)),
        # He lingers where his arms reach out to both sides, and whips round where they point at the camera and away from it.
        "nair": cue(48, (0, drop), (4, whirl_load), (7, whirl(-58, 1.50)), (10, whirl(-118, 1.50)), (12, whirl(-238, 1.50)), (16, whirl(-302, 1.46)), (18, whirl(-418, 1.44)), (23, whirl(-486, 1.40)), (34, whirl_rest), (48, mod(drop, hips=(10, -740, 0), head_follows=1))),
        "fair": cue(48, (0, drop), (6, chop_load), (9, chop_high), (11, chop_up), (13, chopped), (16, chop_down), (24, mod(chop_down, arm_R=1.1)), (36, drop), (48, drop)),
        "bair": cue(44, (0, drop), (6, mule_load), (9, mule), (12, mod(mule, leg_L=1.48, leg_R=1.48)), (17, mule_on), (28, mod(drop, hips=(24, -10, 0), foot_L=(0.20, 0.12, 0.60), foot_R=(0.0, 0.14, 0.50))), (44, drop)),
        "uair": cue(38, (0, drop), (4, clap_load), (7, clap_wide), (10, clap_top), (13, clap_end), (24, mod(drop, hand_L=(0.46, 0.80, 0.20), hand_R=(-0.20, 0.90, 0.20))), (38, drop)),
        "dair": cue(50, (0, drop), (8, stomp_load), (13, stomp_high), (16, stomp), (20, stomp_on), (30, mod(drop, foot_L=(0.28, 0.12, 0.30), foot_R=(-0.10, 0.14, 0.20))), (50, drop)),
        "getup_attack": cue(48, (0, b.prone), (7, b.press), (14, sweep_load), (18, sweep), (22, sweep_on), (32, crouched), (48, ready)),
        "grab": cue(34, (0, ready), (5, reach_back), (8, snatch), (10, snatch), (15, clutch), (22, mod(clutch, hip=(0.10, 0, -0.26))), (34, ready)),
        "catch": cue(8, (0, {**snatch, "fist.L": 1}), (3, {**mod(snatch, hip=(0.24, 0, -0.30)), "fist.L": 1}), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(20, (0, hold(0)), (4, butt_load), (7, butt), (10, mod(butt, hip=(0.12, 0, -0.20))), (20, hold(0))),
        "fthrow": cue(18, (0, hold(0)), (6, under), (11, shoulder), (16, aloft), (18, aloft)),
        "bthrow": cue(50, (0, hold(0)), (6, hug), (12, hoist), (18, bridge), (23, laid), (34, laid), (42, mod(sit_up, hips=(-10, 0, 0))), (50, ready)),
        "uthrow": cue(48, (0, hold(0)), (4, under), (8, plane(0)), (16, plane(-280)), (24, plane(-720)), (28, {**plane(-720), **both(180, 1.60, 0.30), "hip": (0, 0, 0.10)}), (38, mod(ready, hips=(10, -735, 0), head_follows=1)), (48, mod(ready, hips=(10, -750, 0), head_follows=1))),
        "dthrow": cue(42, (0, hold(0)), (6, choke), (9, mod(choke, hip=(-0.04, 0, 0.14))), (13, choke_slam), (16, mod(choke_slam, hip=(0.24, 0, -0.61))), (24, choke_slam), (33, crouched), (42, ready)),
        "carry_stand": (64, carry_stand), "carry_walk": (52, carry_walk), "carry_fall": (44, carry_fall),
        "carry_squat": cue(6, (0, carry_stand(0)), (6, carry_squat)), "carry_jump": cue(24, (0, carry_squat), (6, carry_rise), (24, carry_fall(0))), "carry_land": cue(12, (0, carry_air), (4, carry_squat), (12, carry_stand(0))),
        "cfthrow": cue(34, (0, carry_stand(0)), (6, heave_load), (11, heave), (16, heaved), (34, ready)),
        "cbthrow": cue(34, (0, carry_stand(0)), (6, toss_load), (11, toss), (16, tossed), (34, ready)),
        "cuthrow": cue(34, (0, carry_stand(0)), (6, shove_load), (10, shove), (16, mod(shove, arm_L=1.4, arm_R=1.4, hip=(0, 0, 0.0))), (34, ready)),
        "cdthrow": cue(36, (0, carry_stand(0)), (6, slam_load), (12, slam), (18, slam), (36, ready)),
    }
