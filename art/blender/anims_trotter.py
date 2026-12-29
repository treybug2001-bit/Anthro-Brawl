"""Dr. Trotter's attacks. Times are the exact frames in data/moves/trotter.json.

A small round doctor with short limbs, a huge head and enormous shoes, and everything he does goes through those three.
Punches and kicks grow a long way out of the coat, his whole trunk goes with them, and he is always a little pleased
with himself afterwards. He starts and ends in his stance with both fists up. His eyes stay on the target (neck_limit
in rig.py) unless he spins."""
import math
from types import SimpleNamespace
from rig import flow, tween
from follow import ease             # this one stops at 0 and at 1


def attacks(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, crouched, coil, drop, ready = b.mod, b.low, b.coil, b.float_, b.idle0
    from anims import turned
    TAU = 2 * math.pi
    HOME = ready["hips"][1]                 # his stance is turned this far toward whoever is watching

    def cue(total, *steps):
        """Speed carries through the poses of a blow, so it never brakes half way."""
        return (total, flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in steps]), 1)

    def leg(degrees, reach=1.0, out=0.0, up=0.0):
        """Foot target for a straight leg. 0 is down, 90 straight ahead, -90 behind, 180 up."""
        a = math.radians(degrees)
        return (math.sin(a) * reach, out, 1 - math.cos(a) * reach + up)

    def arm(side, degrees, size=1.4, out=0.04, pole=(-0.3, 0.8, -0.4)):
        """One straight arm on a circle in the world. 0 is down, 90 straight ahead, 180 up, 270 behind."""
        a = math.radians(degrees)
        return {"hand." + side: (math.sin(a), out, -math.cos(a)), "aim." + side: 1, "arm." + side: size, "pole." + side: pole}

    def both(degrees, size=1.4, grip=0.0):
        """Both hands together on that circle."""
        return {**arm("L", degrees, size, grip, (-0.4, 0.9, -0.3)), **arm("R", degrees, size, grip, (-0.4, 0.9, -0.3))}

    fists = {"fist_L": 1, "fist_R": 1}
    open_ = {"fist_L": 0, "fist_R": 0}
    # Whatever a pose does not say stays as it is in his stance, so these take his aimed arms back.
    free = {"aim.L": 0, "aim.R": 0, "arm.L": 1, "arm.R": 1}
    # Fingers up and the palm to the front.
    PALM = {"point_R": (0.62, 0, 0.80), "thumb_R": (-0.2, -0.9, 0.2)}

    # --- On the ground ---
    # Jab: left, right, and a kick out of the hip for whoever is still there.
    left_load = mod(ready, hip=(-0.08, 0, -0.18), hips=(6, -16, 0), spine=(8, 4, 0), hand_L=(0.36, 0.40, -0.10))
    left = mod(ready, tilt=8, hip=(0.24, 0, -0.18), hips=(0, -56, 0), spine=(0, -26, 0), head=(4, -4, 0), hand_L=(1.0, -0.02, 0.10), aim_L=1, arm_L=1.72, thumb_L=(0, -0.3, 1), hand_R=(0.40, 0.46, -0.10), foot_L=(0.66, 0.18, 0), foot_R=(-0.48, 0.24, 0.08), toe_R=28)
    left_back = mod(left, tilt=4, hip=(0.16, 0, -0.17), hips=(4, -46, 0), spine=(4, -14, 0), hand_L=(0.86, 0.10, -0.02), arm_L=1.20)
    right_load = mod(left, tilt=2, hip=(0.10, 0, -0.18), hips=(4, -54, 0), spine=(4, -22, 0), hand_L=(0.80, 0.14, 0.0), arm_L=1.10, hand_R=(0.20, 0.52, -0.08))
    right = mod(ready, tilt=10, hip=(0.34, 0, -0.20), hips=(0, 26, 0), spine=(0, 26, 0), head=(4, -6, 0), hand_R=(1.0, -0.02, 0.10), aim_R=1, arm_R=1.74, thumb_R=(0, -0.3, 1), hand_L=(0.10, 0.70, -0.10), foot_L=(0.66, 0.18, 0), foot_R=(-0.44, 0.22, 0.14), toe_R=44)
    right_back = mod(right, tilt=4, hip=(0.24, 0, -0.18), hips=(4, 6, 0), spine=(4, 10, 0), hand_R=(0.80, 0.14, -0.02), arm_R=1.16)
    knee_up = mod(ready, tilt=-4, hip=(0.10, 0, -0.04), hips=(10, 10, 0), spine=(10, 0, 0), head=(4, -6, 0), hand_L=(0.50, 0.60, 0.0), hand_R=(0.20, 0.80, -0.20), foot_L=(0.24, 0.18, 0), foot_R=(0.66, 0.06, 0.64), toe_R=0, knee_R=(1, 0.3, 0.6))
    kick = mod(knee_up, tilt=0, hip=(0.24, 0, 0.02), hips=(-32, 20, 0), spine=(-12, -8, 0), head=(6, -8, 0), hand_L=(-0.10, 0.90, 0.30), hand_R=(-0.50, 0.76, -0.10), foot_L=(0.18, 0.18, 0.05), toe_L=16, foot_R=leg(92, 1.62, -0.02), toe_R=-74, leg_R=1.60, **fists)
    kicked = mod(kick, hips=(-26, 26, 0), foot_R=leg(80, 1.36, -0.02), leg_R=1.36, hand_L=(0.10, 0.90, 0.16))
    down_again = mod(ready, hip=(0.12, 0, -0.26), hips=(10, -20, 0), spine=(10, -4, 0), foot_L=(0.24, 0.18, 0), foot_R=(0.46, 0.22, 0.02), hand_L=(0.60, 0.60, -0.20), hand_R=(0.30, 0.76, -0.20))

    # Forward tilt: the wheel kick. The leg comes round from the side in a wide arc, higher or lower as he wants it.
    def wheel(degrees, lean, size=1.66):
        """The kick at this height, and what it is on its way there and past it."""
        load = mod(ready, tilt=-6, hip=(-0.02, 0, -0.08), hips=(6, -60, 0), spine=(8, 10, 0), head=(4, 0, 0), hand_L=(0.60, 0.50, 0.10), hand_R=(0.10, 0.84, 0.0), foot_L=(0.10, 0.18, 0), turn_L=0, foot_R=(0.16, 1.00, 0.70), toe_R=30, knee_R=(0.8, 1, 0.3), leg_R=1.10)
        hit = mod(ready, tilt=0, hip=(0.22, 0, 0.0), hips=(-lean, 44, 0), spine=(-10, -26, 0), head=(6, -14, 0), hand_L=(-0.20, 0.96, 0.26), hand_R=(-0.62, 0.66, -0.06), foot_L=(0.12, 0.18, 0.04), toe_L=16, turn_L=-20, foot_R=leg(degrees, size, -0.02), toe_R=-62, leg_R=size, knee_R=(0.6, 0.8, 0.4))
        past = mod(hit, hips=(-lean * 0.9, 62, 0), foot_R=leg(degrees - 5, size * 0.92, -0.34), leg_R=size * 0.92)
        return load, hit, past

    def ftilt(degrees, lean):
        load, hit, past = wheel(degrees, lean)
        return cue(29, (0, ready), (3, load), (5, hit), (8, past), (13, mod(knee_up, hips=(8, 30, 0), foot_R=(0.66, 0.0, 0.50))), (19, down_again), (29, ready))

    # Up tilt: down into his knees, and up again round his own axis behind one fist, like a cork.
    def beside(side, degrees, yaw, size, away, pole=(0.2, 0.8, -0.3)):
        """An arm on that circle, but leaning away from his head by so much, whichever way he has turned: it is far too big to get past otherwise."""
        a, y, k = math.radians(degrees), math.radians(yaw), 1 if side == "L" else -1
        return {"hand." + side: (math.sin(a) - k * math.sin(y) * away, math.cos(y) * away, -math.cos(a)), "aim." + side: 1, "arm." + side: size, "pole." + side: pole}

    def cork(degrees, yaw, size, away=0.06, **kw):
        return {**mod(ready, head_follows=0.6, turn_L=0, turn_R=0, feet_turn=0.8, **kw), "hips": (0, yaw, 0), **beside("R", degrees, yaw, size, away), "thumb.R": (0, 0.2, 1) if degrees < 120 else (-1, 0, 0.2)}
    cork_load = cork(-30, -78, 0.96, 0.55, tilt=10, hip=(-0.04, 0, -0.56), spine=(20, -20, 0), hand_L=(0.60, 0.40, 0.10), foot_L=(0.36, 0.24, 0), foot_R=(-0.30, 0.26, 0.02))
    cork_front = cork(92, -26, 1.62, tilt=6, hip=(0.06, 0, -0.26), spine=(2, 10, 0), hand_L=(0.10, 0.90, -0.10), foot_L=(0.30, 0.20, 0), foot_R=(-0.26, 0.22, 0.12), toe_R=34)
    cork_top = cork(172, 60, 1.92, 0.40, tilt=-6, hip=(0.02, 0, 0.22), spine=(-8, 8, 0), hand_L=(-0.10, 0.80, -0.50), foot_L=(0.12, 0.14, 0.16), foot_R=(-0.12, 0.16, 0.24), toe_L=52, toe_R=58)
    cork_back = cork(212, 170, 1.84, 0.42, tilt=-8, hip=(-0.02, 0, 0.24), spine=(-6, 6, 0), hand_L=(-0.10, 0.84, -0.40), foot_L=(0.12, 0.14, 0.20), foot_R=(-0.12, 0.16, 0.20), toe_L=54, toe_R=54)
    cork_end = cork(196, 262, 1.40, 0.50, tilt=-2, hip=(0, 0, -0.02), spine=(2, 0, 0), hand_L=(0.10, 0.88, -0.20), foot_L=(0.24, 0.18, 0.02), foot_R=(-0.24, 0.20, 0.04), toe_L=10, toe_R=20)
    ready_round = mod(ready, hips=(ready["hips"][0], HOME + 360, 0))

    # Down tilt: all the way round on one heel, the other leg mowing the floor.
    def mow(yaw, reach, high=0.10, lean=-14, **kw):
        """yaw is where the leg points: 0 ahead, -90 at those who are watching."""
        return mod(crouched, hip=(-0.10, 0, -0.60), hips=(lean, yaw + 10, 0), spine=(14, 0, 0), head=(4, 0, 0), head_follows=0.8, feet_turn=1, foot_R=(reach, -0.10, high), toe_R=-30, leg_R=max(1.0, reach * 1.02), knee_R=(1, 0.4, 0.4),
                   foot_L=(0.06, 0.26, 0), turn_L=0, turn_R=0, hand_L=(-0.10, 0.96, 0.20), hand_R=(-0.10, 0.96, 0.10), **kw)
    mow_load = mod(crouched, hip=(-0.10, 0, -0.62), hips=(16, -86, 0), spine=(18, -20, 0), foot_R=(0.10, 0.50, 0.08), hand_L=(0.50, 0.50, -0.20), hand_R=(0.20, 0.80, -0.20))
    crouched_round = mod(crouched, hips=(crouched["hips"][0], crouched["hips"][1] + 360, 0))

    # Dash attack: feet first along the floor, lying back on one hand, and up again at the end of it.
    slide_load = mod(b.push, hip=(0.0, 0, -0.44), hips=(4, -20, 0), spine=(6, 0, 0), foot_L=(0.66, 0.12, 0.10), foot_R=(0.10, 0.14, 0.20), hand_L=(0.20, 0.90, 0.10), hand_R=(-0.30, 0.86, -0.10), **open_)
    slide = mod(b.push, hip=(0.10, 0, -0.52), hips=(-66, -22, 0), spine=(12, 0, 0), head=(6, -6, 0), foot_R=(1.62, -0.02, 0.26), foot_L=(1.42, 0.10, 0.10), toe_R=-58, toe_L=-50, leg_R=1.46, leg_L=1.34, knee_L=(1, 0.3, 1), knee_R=(1, 0.3, 1), hand_L=(0.20, 0.92, 0.50), hand_R=(-0.80, 0.50, -0.46), aim_R=1, arm_R=1.08, **open_)
    slide_on = mod(slide, hip=(0.06, 0, -0.52), hips=(-58, -26, 0), foot_R=(1.44, -0.02, 0.18), leg_R=1.28, foot_L=(1.26, 0.10, 0.06), leg_L=1.20)
    slide_up = mod(crouched, hip=(0.10, 0, -0.50), hips=(6, -30, 0), spine=(18, 0, 0), foot_L=(0.62, 0.22, 0), foot_R=(-0.20, 0.26, 0.02), hand_L=(0.60, 0.70, 0.0), hand_R=(0.10, 0.92, 0.0))

    # Forward smash: he winds up as if to hit somebody, and then it is only his open palm, with the whole ward's electricity in it.
    def palm(up, lean, **kw):
        hit = mod(ready, tilt=16, hip=(0.62, 0, -0.34), hips=(lean, 40, 0), spine=(lean * 0.6, 40, 0), head=(4, -8, 0), hand_R=(1.0, -0.02, up), aim_R=1, arm_R=1.86, **PALM, hand_L=(-0.62, 0.70, 0.06), foot_L=(1.06, 0.20, 0), foot_R=(-0.80, 0.20, 0.26), toe_R=66, fist_L=1, fist_R=0, big_R=1.35)
        hit.update({k.replace("_R", ".R").replace("_L", ".L"): x for k, x in kw.items()})
        return hit
    palm_load = mod(ready, tilt=-6, hip=(-0.30, 0, -0.26), hips=(2, -78, 0), spine=(2, -44, 0), head=(4, 4, 0), hand_R=(-0.76, 0.56, 0.20), aim_R=0, arm_R=1.20, hand_L=(0.90, 0.10, 0.10), aim_L=1, arm_L=1.16, foot_L=(0.36, 0.18, 0.18), toe_L=-10, foot_R=(-0.42, 0.26, 0), fist_L=1, fist_R=0)
    palm_coil = mod(palm_load, tilt=-10, hip=(-0.40, 0, -0.30), hips=(0, -88, 0), spine=(0, -48, 0), hand_R=(-0.84, 0.50, 0.32), arm_R=1.28, big_R=1.2, foot_L=(0.50, 0.18, 0.36), toe_L=-16)
    palm_end = mod(ready, tilt=8, hip=(0.40, 0, -0.36), hips=(14, 14, 0), spine=(14, 14, 0), hand_R=(0.70, 0.40, -0.20), arm_R=1.20, hand_L=(-0.10, 0.86, -0.20), foot_L=(0.80, 0.22, 0), foot_R=(-0.36, 0.24, 0.0), toe_R=16, fist_R=0)

    def fsmash(up, lean):
        hit = palm(up, lean)
        return cue(47, (0, ready), (5, palm_load), (7, mod(palm_load, hip=(-0.32, 0, -0.27))), (12, palm_coil), (15, hit), (18, mod(hit, hip=(0.68, 0, -0.36), arm_R=1.78)), (25, mod(hit, tilt=12, hip=(0.60, 0, -0.35), arm_R=1.50, big_R=1.1, foot_R=(-0.66, 0.22, 0.10), toe_R=40)), (34, palm_end), (47, ready))

    # Up smash: down behind his fists, and then the biggest head in the game goes up through whoever is above it, from the front over to the back.
    def butt(tilt, up, **kw):
        return mod(ready, tilt=tilt, hip=(0.02, 0, up), hips=(0, -44, 0), head_follows=0.75, hand_L=(-0.40, 0.86, -0.30), hand_R=(-0.40, 0.86, -0.30), **kw)
    butt_load = mod(crouched, tilt=14, hip=(-0.06, 0, -0.68), hips=(18, -44, 0), spine=(26, 0, 0), head=(26, 0, 0), hand_L=(0.10, 0.90, -0.40), hand_R=(0.10, 0.90, -0.40))
    butt_deep = mod(butt_load, tilt=20, hip=(-0.08, 0, -0.76), head=(34, 0, 0), hand_L=(-0.10, 0.94, -0.20), hand_R=(-0.10, 0.94, -0.20))
    butt_front = butt(26, 0.02, spine=(16, 0, 0), head=(14, 0, 0), foot_L=(0.30, 0.20, 0), foot_R=(-0.34, 0.24, 0.08), toe_L=10, toe_R=30)
    butt_top = butt(0, 0.66, spine=(-4, 0, 0), head=(-10, 0, 0), foot_L=(0.12, 0.16, 0.46), foot_R=(-0.16, 0.18, 0.52), toe_L=56, toe_R=60)
    butt_back = butt(-24, 0.54, spine=(-20, 0, 0), head=(-20, 0, 0), foot_L=(0.24, 0.16, 0.36), foot_R=(-0.02, 0.18, 0.44), toe_L=40, toe_R=52)
    butt_land = mod(crouched, hip=(-0.02, 0, -0.52), hips=(14, -36, 0), spine=(18, 0, 0), head=(4, 0, 0), hand_L=(0.30, 0.92, 0.0), hand_R=(0.10, 0.94, 0.0))

    # Down smash: both hands on the floor and one enormous shoe all the way round, in front of him first and then behind.
    def spun(yaw, reach, high, **kw):
        return mod(crouched, hip=(-0.02, 0, -0.44), hips=(-46, yaw + 8, 0), spine=(-6, 0, 0), head=(20, 0, 0), head_follows=0.85, feet_turn=1, foot_R=(reach, -0.06, high), toe_R=-56, leg_R=max(1.0, reach * 1.04), knee_R=(1, 0.4, 0.5),
                   foot_L=(0.30, 0.20, 0.10), knee_L=(1, 0.5, 0.6), turn_L=0, turn_R=0, hand_L=(-0.62, 0.62, -0.62), hand_R=(-0.62, 0.62, -0.62), arm_L=1.12, arm_R=1.12, **{**open_, **kw})
    spun_load = mod(crouched, hip=(-0.08, 0, -0.60), hips=(20, -84, 0), spine=(22, -14, 0), foot_R=(0.14, 0.44, 0.10), toe_R=10, hand_L=(0.40, 0.70, -0.50), hand_R=(0.10, 0.86, -0.40), **open_)

    # --- In the air. The feet mark stays put; the body leans and turns around it. ---
    tucked = mod(drop, hip=(0, 0, 0.04), hips=(16, -20, 0), spine=(18, 0, 0), foot_L=(0.60, 0.18, 0.58), foot_R=(0.44, 0.20, 0.52), hand_L=(0.70, 0.54, -0.24), hand_R=(0.60, 0.60, -0.28))
    # Neutral air: the old flying kick, one boot out in front and everything else behind it, for as long as it takes.
    fly = mod(drop, hip=(0.18, 0, 0.12), hips=(-40, 12, 0), spine=(-4, -10, 0), head=(6, -12, 0), foot_R=leg(80, 1.56, -0.02, 0.10), toe_R=-62, leg_R=1.52, foot_L=(-0.06, 0.16, 0.72), toe_L=56, hand_L=(-0.10, 0.94, 0.34), hand_R=(-0.62, 0.74, 0.16))
    fly_on = mod(fly, hips=(-34, 8, 0), foot_R=leg(76, 1.46, -0.02, 0.10), leg_R=1.42, hand_L=(0.10, 0.96, 0.20), hand_R=(-0.50, 0.82, 0.04))

    # Forward air: a punch straight down. The fist waits behind his ear with the elbow high, the elbow comes over the top first,
    # and the forearm drives the fist down in front of him, still a little bent when it lands.
    def pound(degrees, size, bent, pole, **kw):
        """The fist on a circle round his shoulder. bent is how much of the arm's length is left between the two: 1 is a straight arm, 0.7 a right angle."""
        a = math.radians(degrees)
        return {**mod(drop, **kw), "hand.R": (math.sin(a) * bent, 0.04, -math.cos(a) * bent), "aim.R": 1, "arm.R": size, "pole.R": pole, "thumb.R": (0, 0.6, 0.8), "big.R": 1.0}
    pound_load = pound(206, 1.12, 0.62, (-0.9, 0.5, 0.3), hip=(-0.10, 0, 0.10), hips=(-10, -60, 0), spine=(-10, -26, 0), head=(6, 0, 0), hand_L=(0.84, 0.40, -0.12), foot_L=(0.48, 0.14, 0.62), foot_R=(-0.14, 0.18, 0.56))
    pound_high = pound(212, 1.26, 0.56, (-0.6, 0.4, 0.9), hip=(-0.18, 0, 0.16), hips=(-18, -72, 0), spine=(-18, -30, 0), head=(8, 0, 0), hand_L=(0.88, 0.40, -0.04), foot_L=(0.56, 0.14, 0.74), foot_R=(-0.10, 0.18, 0.62))
    pound_over = pound(140, 1.50, 0.68, (0.3, 0.25, 1.0), hip=(0.12, 0, 0.20), hips=(4, -10, 0), spine=(6, 4, 0), hand_L=(0.20, 0.86, 0.10), foot_L=(0.16, 0.14, 0.56), foot_R=(-0.28, 0.18, 0.60), toe_R=60)
    pound_hit = pound(80, 1.66, 0.77, (0.35, 0.25, 1.0), hip=(0.32, 0, 0.18), hips=(20, 24, 0), spine=(18, 20, 0), hand_L=(-0.40, 0.84, 0.10), foot_L=(-0.16, 0.14, 0.54), foot_R=(-0.44, 0.18, 0.62), toe_L=54, toe_R=66)
    pound_down = pound(44, 1.62, 0.86, (0.5, 0.35, 1.0), hip=(0.32, 0, 0.12), hips=(30, 40, 0), spine=(26, 24, 0), hand_L=(-0.56, 0.80, 0.20), foot_L=(-0.24, 0.14, 0.58), foot_R=(-0.52, 0.18, 0.66), toe_L=58, toe_R=70)
    pound_round = mod(drop, hip=(0.10, 0, 0.10), hips=(16, 70, 0), spine=(14, 20, 0), hand_R=(0.60, 0.10, -0.60), hand_L=(-0.30, 0.90, 0.20), foot_L=(-0.10, 0.16, 0.60), foot_R=(-0.20, 0.18, 0.50), toe_L=40, toe_R=50)

    # Back air: laid out flat with both soles behind him, looking over his shoulder at whoever gets them.
    kick_load = mod(drop, hip=(0.06, 0, 0.18), hips=(30, -30, 0), spine=(20, 0, 0), head=(4, -30, 0), foot_L=(0.44, 0.14, 0.84), foot_R=(0.36, 0.14, 0.80), hand_L=(0.70, 0.56, -0.10), hand_R=(0.62, 0.62, -0.14))
    drop_kick = mod(drop, hip=(0.12, 0, 0.16), hips=(82, -26, 0), spine=(-14, 0, 0), head=(4, -120, 0), foot_L=leg(-90, 1.70, 0.06), foot_R=leg(-100, 1.70, 0.06), toe_L=88, toe_R=98, leg_L=1.62, leg_R=1.62, knee_L=(0.2, 0.3, -1), knee_R=(0.2, 0.3, -1),
                    hand_L=(0.10, 0.92, 0.20), hand_R=(0.0, 0.84, -0.55), aim_L=1, aim_R=1, arm_L=1.12, arm_R=1.12)
    kick_on = mod(drop_kick, hips=(68, -26, 0), leg_L=1.42, leg_R=1.42, foot_L=leg(-86, 1.48, 0.06), foot_R=leg(-96, 1.48, 0.06), hand_L=(0.20, 0.92, 0.26), hand_R=(0.10, 0.88, -0.45))

    # Up air: head over heels backward, and both boots pedal through whoever is above him, front to back.
    def pedal(pitch, right_, left_, lift=0.62, **kw):
        p = mod(drop, hip=(0.0, 0, lift), hips=(-pitch, -18, 0), spine=(-6, 0, 0), head=(-4, 0, 0), head_follows=1, feet_follow=1, toe_L=30, toe_R=30, hand_L=(0.20, 0.96, 0.10), hand_R=(0.10, 0.98, 0.06), **kw)
        for side, (degrees, reach) in (("R", right_), ("L", left_)):
            p["foot." + side], p["leg." + side] = leg(degrees, reach, 0.04), max(1.0, reach)
        return p
    pedal_load = mod(tucked, feet_follow=1, head_follows=1, hips=(-10, -18, 0), hip=(0, 0, 0.10))
    pedal_front = pedal(96, (0, 1.56), (66, 0.70), 0.50)
    pedal_top = pedal(168, (0, 1.74), (40, 1.10), 0.74)
    pedal_back = pedal(232, (6, 1.60), (-24, 1.50), 0.66)
    pedal_end = mod(pedal(300, (30, 1.10), (12, 1.20), 0.30), spine=(20, 0, 0), toe_L=0, toe_R=0)
    drop_round = mod(drop, hips=(drop["hips"][0] - 360, drop["hips"][1], 0), feet_follow=1, head_follows=1)

    # Down air: up with his knees, and both soles down like a rubber stamp.
    stamp_load = mod(drop, hip=(0, 0, 0.26), hips=(4, -26, 0), spine=(20, 0, 0), head=(16, -6, 0), foot_L=(0.40, 0.18, 1.02), foot_R=(0.28, 0.18, 0.98), toe_L=-10, toe_R=-10, hand_L=(0.0, 0.98, 0.30), hand_R=(0.0, 0.98, 0.30))
    stamp_high = mod(stamp_load, hip=(-0.02, 0, 0.40), spine=(26, 0, 0), foot_L=(0.42, 0.18, 1.20), foot_R=(0.30, 0.18, 1.16), hand_L=(-0.16, 0.90, 0.58), hand_R=(-0.10, 0.88, 0.62))
    stamp = mod(drop, hip=(-0.08, 0, 0.62), hips=(16, -26, 0), spine=(24, 0, 0), head=(26, -4, 0), foot_L=(0.24, 0.10, -0.42), foot_R=(0.04, 0.10, -0.50), toe_L=-6, toe_R=2, leg_L=1.86, leg_R=1.90, hand_L=(-0.52, 0.86, 0.56), hand_R=(-0.40, 0.86, 0.62), arm_L=1.14, arm_R=1.14)
    stamp_on = mod(stamp, hip=(-0.04, 0, 0.50), hips=(12, -26, 0), foot_L=(0.24, 0.12, -0.24), foot_R=(0.0, 0.12, -0.32), leg_L=1.62, leg_R=1.66)

    # --- Grab, hold and throws: the left hand holds, always ---
    reach_back = mod(ready, hip=(-0.18, 0, -0.28), hips=(6, 18, 0), spine=(8, 16, 0), head=(4, 0, 0), hand_L=(-0.20, 0.84, 0.05), hand_R=(-0.10, 0.90, 0.0), foot_L=(0.34, 0.20, 0.05), foot_R=(-0.40, 0.24, 0), **open_)
    snatch = mod(ready, tilt=10, hip=(0.36, 0, -0.28), hips=(8, -30, 0), spine=(8, -18, 0), head=(4, 0, 0), hand_L=(1.0, -0.02, 0.06), aim_L=1, arm_L=1.76, thumb_L=(0, 0, 1), point_L=(0, 0, 0), hand_R=(0.92, 0.26, 0.0), aim_R=1, arm_R=1.44, thumb_R=(0, 0, 1), foot_L=(0.90, 0.18, 0), foot_R=(-0.56, 0.24, 0.12), toe_R=46, **open_)
    clutch = mod(snatch, tilt=4, hip=(0.20, 0, -0.24), hips=(10, -16, 0), spine=(12, -4, 0), hand_L=(0.86, 0.02, -0.06), arm_L=1.20, hand_R=(0.80, 0.24, -0.16), arm_R=1.12, pole_R=(-0.4, 1, -0.3), **fists)
    grip = mod(ready, hip=(-0.02, 0, -0.15), hips=(0, -30, 0), spine=(2, -8, 0), head=(6, 0, 0), hand_L=(0.96, 0.0, 0.18), aim_L=1, arm_L=1.62, thumb_L=(0, 0, 1), point_L=(0, 0, 0), hand_R=(0.20, 0.66, -0.50), aim_R=0, thumb_R=(1, -0.3, 0), foot_L=(0.46, 0.20, 0), foot_R=(-0.44, 0.26, 0), **fists)

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(-0.02, 0, -0.15 + 0.022 * s), hand_L=(0.96, 0.0, 0.18 + 0.04 * s), hand_R=(0.20, 0.66, -0.50 + 0.05 * c))

    # Pummel: takes his time over it. All the way back, and then his forehead.
    nod_back = mod(grip, tilt=-10, hip=(-0.14, 0, -0.12), hips=(-12, -24, 0), spine=(-14, -8, 0), head=(-18, 0, 0), arm_L=1.72, hand_R=(0.10, 0.80, -0.20))
    nod_in = mod(grip, tilt=16, hip=(0.24, 0, -0.18), hips=(14, -20, 0), spine=(20, -4, 0), head=(34, 0, 0), arm_L=1.18, hand_R=(-0.30, 0.84, -0.10), foot_R=(-0.44, 0.26, 0.10), toe_R=26)

    # Round and round with somebody by the collar. The arms are straight, he leans away from them, and small quick steps keep him under it all.
    def whirl(n, first, last, degrees, steps):
        at = turned(n, first, last, degrees)
        out_ = ease((n - first) / 7)
        y = math.radians(at)
        beat = at / 360 * steps
        up = lambda u: max(0.0, math.sin(TAU * u)) * 0.14 * out_
        spin = mod(ready, tilt=0, head_follows=1, feet_turn=1, turn_L=0, turn_R=0, hip=(-0.06 * math.cos(y), -0.06 * math.sin(y), -0.24), hips=(-16, 0, 0), spine=(-4, 0, 0), head=(10, 0, 0), hand_L=(math.cos(y), math.sin(y) - 0.10 * math.cos(y), 0.20), hand_R=(math.cos(y), -math.sin(y) - 0.10 * math.cos(y), 0.14),
                   aim_L=1, aim_R=1, arm_L=1.66, arm_R=1.62, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), foot_L=(0.20, 0.24, up(beat)), foot_R=(-0.14, 0.24, up(beat + 0.5)), **fists)
        p = tween(mod(hold(0), feet_turn=1, turn_L=0, turn_R=0), spin, out_)
        p["hips"] = (p["hips"][0], HOME * (1 - out_) + at, 0)
        # An aimed hand on its way there goes round with him, and not through him.
        p["hand.L"] = (0.96 * math.cos(y), 0.96 * math.sin(y), 0.18)
        return p

    fling = {**mod(ready, tilt=16, hip=(0.34, 0, -0.26), hips=(8, 380, 0), spine=(8, 14, 0), head=(4, 0, 0), foot_L=(0.76, 0.22, 0), foot_R=(-0.56, 0.24, 0.12), toe_R=46, turn_L=0, turn_R=0, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), **open_), **both(100, 1.70, 0.08)}
    flung = mod(fling, tilt=8, hip=(0.26, 0, -0.30), arm_L=1.30, arm_R=1.30, hand_L=(0.90, 0.20, -0.10), hand_R=(0.90, 0.20, -0.16))

    def fthrow(u):
        n = u * 40
        if n < 18:
            return whirl(n, 4, 20, 360, 2)
        return flow((0, whirl(18, 4, 20, 360, 2)), (2 / 22, fling), (6 / 22, flung), (14 / 22, mod(ready_round, hip=(0.12, 0, -0.26))), (1, ready_round))(min(1, (n - 18) / 22))
    # Three times and half of another, and behind him they go. He watches them, and then he finds the floor is still turning.
    loose_at = 1260
    away = mod(whirl(42, 5, 42, loose_at, 7), hip=(-0.30, 0, -0.24), hips=(-6, loose_at + 10, 0), spine=(-6, 10, 0), hand_L=(-1.0, 0.10, 0.30), hand_R=(-1.0, 0.10, 0.24), arm_L=1.74, arm_R=1.70, foot_L=(0.50, 0.24, 0), foot_R=(-0.40, 0.24, 0.10), **open_)
    watch = mod(ready, head_follows=0.8, feet_turn=1, turn_L=0, turn_R=0, hips=(-4, loose_at + 40, 0), hip=(0.0, 0, -0.24), spine=(0, 0, 0), hand_L=(0.40, 0.90, 0.10), hand_R=(0.20, 0.94, 0.0), foot_L=(0.30, 0.24, 0), foot_R=(-0.30, 0.26, 0), **open_)
    dizzy_ = mod(ready, hips=(8, HOME + 1440, 8), hip=(0.04, 0, -0.24), spine=(8, 0, -8), head=(4, -10, 12), hand_L=(0.40, 0.92, 0.0), hand_R=(0.0, 0.96, 0.10), foot_L=(0.36, 0.24, 0), foot_R=(-0.34, 0.28, 0), **open_)
    ready_three = mod(ready, hips=(ready["hips"][0], HOME + 1440, 0))

    def bthrow(u):
        n = u * 66
        if n < 41:
            return whirl(n, 5, 42, loose_at, 7)
        return flow((0, whirl(41, 5, 42, loose_at, 7)), (1.5 / 25, away), (6 / 25, mod(away, arm_L=1.30, arm_R=1.30, hip=(-0.24, 0, -0.26))), (12 / 25, watch), (18 / 25, dizzy_), (1, ready_three))(min(1, (n - 41) / 25))

    # Up throw: under them, up against his chest, and with a heave from the knees straight up.
    under = {**mod(crouched, hip=(0.10, 0, -0.56), hips=(16, -24, 0), spine=(14, 0, 0), head=(-4, 0, 0), foot_L=(0.36, 0.28, 0), foot_R=(-0.34, 0.30, 0), turn_L=0, turn_R=0, **fists), **both(84, 1.24, 0.04), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    chest_high = {**mod(under, hip=(0.02, 0, -0.44), hips=(-4, -48, 0), spine=(-6, 0, 0)), **both(104, 1.16, 0.06), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    # Turned right round to those who are watching, so that his arms pass his cheeks on both sides.
    heave = {**mod(ready, hip=(0.02, 0, 0.26), hips=(-8, -78, 0), spine=(-12, 0, 0), head=(-24, -30, 0), foot_L=(0.24, 0.22, 0.18), foot_R=(-0.22, 0.24, 0.20), toe_L=46, toe_R=52, **open_), **arm("L", 162, 1.90, 0.0, (0.6, 0.6, 0)), **arm("R", 202, 1.84, 0.0, (-0.6, 0.6, 0)), "thumb.L": (0, -1, 0), "thumb.R": (0, 1, 0)}
    heaved = {**mod(heave, hip=(0.02, 0, 0.02), foot_L=(0.26, 0.22, 0.0), foot_R=(-0.24, 0.24, 0.0), toe_L=4, toe_R=10), **arm("L", 158, 1.56, 0.0, (0.6, 0.6, 0)), **arm("R", 206, 1.52, 0.0, (-0.6, 0.6, 0))}

    # Down throw: one arm, up and over, flat on the floor in front of him.
    hoist = {**mod(grip, hip=(-0.06, 0, 0.04), hips=(-10, -26, 0), spine=(-10, -10, 0), head=(-16, 0, 0), foot_L=(0.36, 0.22, 0.10), toe_L=-6, foot_R=(-0.34, 0.26, 0.04), toe_R=24, hand_R=(-0.20, 0.90, 0.10)), **beside("L", 150, -26, 1.80, 0.36, (-0.4, 0.9, -0.3)), "thumb.L": (-1, 0, 0.4)}
    planted = {**mod(crouched, tilt=14, hip=(0.20, 0, -0.58), hips=(26, -38, 0), spine=(22, -14, 0), head=(16, 0, 0), foot_L=(0.66, 0.26, 0), foot_R=(-0.46, 0.28, 0.08), toe_R=36, hand_R=(-0.40, 0.84, 0.44), **fists), **arm("L", 62, 1.70, 0.0, (-0.4, 0.9, -0.3)), "thumb.L": (0.5, 0, 1)}

    # --- Getting up ---
    # Off the floor onto one heel, and the other leg goes round once: in front, and then behind.
    sweep_up = mod(b.press, hip=(-0.04, 0, -0.48), hips=(30, -70, 0), spine=(16, 0, 0), feet_follow=0, foot_L=(0.10, 0.26, 0.02), foot_R=(0.0, 0.50, 0.12), hand_L=(0.50, 0.60, -0.50), hand_R=(0.20, 0.80, -0.40))
    # Ledge attack: a somersault's worth of swing, boots first over the edge.
    vault = mod(b.over, hip=(-0.06, 0, -0.26), hips=(-6, -20, 0), spine=(20, 0, 0), head=(4, 0, 0), foot_L=(0.52, 0.16, 0.74), foot_R=(0.46, 0.18, 0.80), hand_L=(-0.10, 0.90, -0.40), hand_R=(-0.20, 0.90, -0.40))
    shoot = mod(b.push, hip=(0.30, 0, -0.20), hips=(-74, -20, 0), spine=(8, 0, 0), head=(6, -6, 0), foot_L=leg(80, 1.70, 0.04, -0.20), foot_R=leg(88, 1.70, 0.04, -0.20), toe_L=-74, toe_R=-80, leg_L=1.58, leg_R=1.58, knee_L=(1, 0.3, 1), knee_R=(1, 0.3, 1), hand_L=(-0.20, 0.92, 0.36), hand_R=(-0.40, 0.88, 0.24), **fists)
    sat = mod(crouched, hip=(0.24, 0, -0.60), hips=(-10, -26, 0), spine=(16, 0, 0), foot_L=(0.80, 0.22, 0.04), foot_R=(0.60, 0.26, 0.02), hand_L=(0.40, 0.90, 0.10), hand_R=(-0.10, 0.92, -0.20))
    # And when he is in no state for that: up on his elbows, one leg, the other, a breath, and a kick.
    elbow_up = mod(b.haul, hip=(0.04, 0, 0.04), hand_L=(0.70, 0.50, 0.10), hand_R=(0.70, 0.50, 0.10))
    on_knee = mod(crouched, hip=(-0.02, 0, -0.60), hips=(26, -30, 0), spine=(24, 0, 0), foot_L=(0.36, 0.24, 0), foot_R=(-0.44, 0.24, 0.10), toe_R=44, hand_L=(0.70, 0.40, -0.50), hand_R=(0.40, 0.70, -0.40))

    import anims_trotter_specials
    big_load, big_kick, big_past = wheel(88, 44, 1.76)
    return {
        **anims_trotter_specials.specials(b, SimpleNamespace(**locals())),
        "jab": cue(19, (0, ready), (1, left_load), (2, left), (3, left), (8, left_back), (19, ready)),
        "jab_2": cue(21, (0, left_back), (2, right_load), (3, right), (4, right), (9, right_back), (21, ready)),
        "jab_3": cue(33, (0, right_back), (3, knee_up), (5, kick), (7, kick), (11, kicked), (16, knee_up), (22, down_again), (33, ready)),
        "ftilt": ftilt(88, 40), "ftilt_up": ftilt(116, 56), "ftilt_down": ftilt(64, 24),
        "utilt": cue(30, (0, ready), (2.4, cork_load), (4, cork_front), (6, cork_top), (9, cork_back), (13, cork_end), (20, mod(ready_round, hip=(0, 0, -0.30))), (30, ready_round)),
        "dtilt": cue(29, (0, crouched), (3, mow_load), (5, mow(-22, 1.56)), (8, mow(26, 1.52)), (11, mow(120, 1.30)), (15, mow(226, 1.0, 0.08, 2)), (20, mod(crouched_round, hip=(-0.10, 0, -0.66))), (29, crouched_round)),
        "dash_attack": cue(38, (0, b.push), (3, slide_load), (5, slide), (9, slide), (20, slide_on), (28, slide_up), (38, ready)),
        "fsmash": fsmash(0.08, 4), "fsmash_up": fsmash(0.52, -14), "fsmash_down": fsmash(-0.34, 16),
        "usmash": cue(42, (0, ready), (4, butt_load), (5, butt_load), (7.6, butt_deep), (9, butt_front), (11, butt_top), (14, butt_back), (18, mod(butt_back, hip=(0.0, 0, 0.24), foot_L=(0.22, 0.18, 0.10), foot_R=(-0.14, 0.20, 0.14))), (23, butt_land), (42, ready)),
        "dsmash": cue(47, (0, ready), (3, spun_load), (4, spun_load), (6, spun(-20, 1.66, 0.30)), (8, spun(20, 1.66, 0.30)), (11, spun(100, 1.56, 0.26)), (14, spun(162, 1.66, 0.30)), (16, spun(200, 1.66, 0.30)), (20, spun(286, 1.20, 0.18)), (26, mod(crouched_round, hip=(-0.08, 0, -0.64))), (47, ready_round)),
        "nair": cue(45, (0, drop), (2, tucked), (3, fly), (8, fly), (17, fly_on), (27, mod(fly_on, hips=(-28, 2, 0), leg_R=1.34, foot_R=leg(72, 1.38, -0.02, 0.08))), (35, tucked), (45, drop)),
        "fair": cue(50, (0, drop), (6, pound_load), (11, pound_high), (13.2, pound_over), (15.6, pound_hit), (19, pound_down), (26, pound_round), (38, mod(drop, hips=(10, 6, 0))), (50, drop)),
        "bair": cue(32, (0, drop), (4, kick_load), (6, drop_kick), (9, drop_kick), (14, kick_on), (22, mod(drop, hips=(26, -26, 0), foot_L=(-0.04, 0.18, 0.44), foot_R=(-0.34, 0.20, 0.40))), (32, drop)),
        "uair": cue(32, (0, mod(drop, feet_follow=1, head_follows=1)), (2.4, pedal_load), (4, pedal_front), (6.4, pedal_top), (9, pedal_back), (14, pedal_end), (21, drop_round), (32, drop_round)),
        "dair": cue(42, (0, drop), (6, stamp_load), (11, stamp_high), (14, stamp), (17, stamp), (24, stamp_on), (32, mod(drop, foot_L=(0.34, 0.18, 0.30), foot_R=(-0.10, 0.20, 0.18))), (42, drop)),
        "grab": cue(30, (0, ready), (4, reach_back), (7, snatch), (9, snatch), (13, clutch), (20, mod(clutch, hip=(0.10, 0, -0.22))), (30, ready)),
        "catch": cue(8, (0, {**snatch, "fist.L": 1}), (3, {**mod(snatch, hip=(0.24, 0, -0.24)), "fist.L": 1}), (8, hold(0))),
        "hold": (60, lambda t: {**hold(t), "neck_limit": 1}),
        "pummel": cue(24, (0, hold(0)), (6, nod_back), (9, nod_in), (12, mod(nod_in, hip=(0.18, 0, -0.17), head=(26, 0, 0))), (24, hold(0))),
        "fthrow": (40, lambda u: {**fthrow(u), "neck_limit": 1}, 1),
        "bthrow": (66, lambda u: {**bthrow(u), "neck_limit": 1}, 1),
        "uthrow": cue(38, (0, hold(0)), (6, under), (13, chest_high), (18, heave), (23, heaved), (30, mod(ready, hip=(0, 0, -0.26), hand_L=(0.50, 0.90, 0.20), hand_R=(0.20, 0.94, 0.10), **open_)), (38, ready)),
        "dthrow": cue(38, (0, hold(0)), (7, hoist), (11, mod(hoist, hip=(-0.06, 0, 0.12))), (15, planted), (18, mod(planted, hip=(0.20, 0, -0.62))), (25, planted), (31, mod(crouched, hip=(0.04, 0, -0.44))), (38, ready)),
        "getup_attack": cue(46, (0, b.prone), (6, b.press), (12, sweep_up), (16, mow(-14, 1.56, 0.14)), (18, mow(14, 1.56, 0.14)), (22, mow(166, 1.56, 0.14)), (24, mow(196, 1.56, 0.14)), (29, mow(300, 1.0, 0.08, 4)), (34, crouched_round), (46, ready_round)),
        "ledge_attack": cue(46, (0, b.grab), (4, b.haul), (8, b.over), (13, vault), (17, shoot), (21, mod(shoot, hip=(0.34, 0, -0.28))), (28, sat), (36, crouched), (46, ready)),
        "ledge_attack_slow": cue(62, (0, b.grab), (8, elbow_up), (15, b.over), (23, on_knee), (28, big_load), (32, big_kick), (36, big_past), (42, mod(knee_up, hips=(8, 30, 0), foot_R=(0.66, 0.0, 0.50))), (50, down_again), (62, ready)),
    }
