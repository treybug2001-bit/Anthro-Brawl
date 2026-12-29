"""Marshal Talon's attacks. Times are the exact frames in data/moves/talon.json.

A heavy who never stops coming: gloves, elbows and big boots, each with all of his weight behind it.
The wings tell the story. They rise as he winds up and snap open on the hit. His eyes stay on the
target (neck_limit in rig.py) in every attack but the ones that go behind him or right over."""
import math
from types import SimpleNamespace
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

    def fists(degrees, size=1.5, grip=-0.36):
        """Both hands clasped, on a circle in the world. 0 is down, 90 straight ahead, 180 up."""
        a = math.radians(degrees)
        at = (math.sin(a), grip, -math.cos(a))
        return {"hand.L": at, "hand.R": at, "aim.L": 1, "aim.R": 1, "arm.L": size, "arm.R": size, "pole.L": (-0.4, 0.9, -0.3), "pole.R": (-0.4, 0.9, -0.3)}

    def wing(amount):
        return (0, 0, amount)

    ready, crouched, drop = idle0, low, float_

    # --- On the ground ---
    # Jab: a stiff left, thrown from the back foot.
    jab_load = mod(ready, hip=(-0.18, 0, -0.16), hips=(4, 18, 0), spine=(6, 16, 0), head=(4, 0, 0), hand_L=(0.10, 0.34, -0.10), hand_R=(0.52, 0.10, 0.02), foot_L=(0.24, 0.20, 0.06), toe_L=-10, wing=wing(22))
    jab = mod(ready, hip=(0.32, 0, -0.18), hips=(-4, -40, 0), spine=(-6, -30, 0), head=(4, 0, 0), hand_L=(1.0, -0.04, 0.10), aim_L=1, arm_L=1.62, hand_R=(-0.05, 0.42, 0.10), foot_L=(0.66, 0.18, 0), foot_R=(-0.42, 0.20, 0.12), toe_R=42, wing=wing(40))
    jab_back = mod(jab, hip=(0.14, 0, -0.14), hips=(0, -26, 0), spine=(2, -10, 0), hand_L=(0.60, 0.10, -0.10), arm_L=1.1, foot_L=(0.44, 0.20, 0), foot_R=(-0.30, 0.22, 0.04), toe_R=16, wing=wing(16))

    # Forward tilt: the backhand. Winds the right fist up over his left shoulder and whips it across with the whole back.
    slap_load = mod(ready, tilt=-10, hip=(-0.30, 0, -0.30), hips=(6, 42, 0), spine=(10, 22, 0), head=(4, 0, 0), hand_R=(0.62, -0.72, 0.34), arm_R=1.05, hand_L=(-0.30, 0.60, -0.30), foot_L=(-0.30, 0.24, 0), toe_L=0, foot_R=(0.20, 0.18, 0.24), toe_R=-6, wing=wing(8))
    slap = mod(ready, tilt=16, hip=(0.46, 0, -0.34), hips=(-4, 22, 0), spine=(-6, 6, 0), head=(6, 0, 0), hand_R=(1.0, 0.02, 0.16), aim_R=1, arm_R=1.66, hand_L=(-0.55, 0.70, -0.10), foot_L=(-0.62, 0.22, 0.16), toe_L=56, foot_R=(0.94, 0.16, 0), wing=wing(46))
    slapped = mod(slap, hip=(0.44, 0, -0.24), hips=(-8, -20, 0), spine=(-8, -22, 0), hand_R=(0.88, 0.62, 0.24), arm_R=1.60, wing=wing(58))
    slap_end = mod(slap, tilt=10, hip=(0.48, 0, -0.36), hips=(-2, -44, 0), spine=(-4, -36, 0), hand_R=(-0.10, 1.0, 0.30), arm_R=1.20, hand_L=(-0.20, 0.70, -0.30), wing=wing(50))
    slap_rest = mod(ready, hip=(0.18, 0, -0.16), hips=(2, -22, 0), hand_R=(0.10, 0.72, -0.50), foot_L=(-0.20, 0.24, 0.02), foot_R=(0.36, 0.20, 0), toe_L=10, wing=wing(16))

    # Up tilt: the thunderclap. Up from a crouch onto his toes, one arm sweeping up in front and the other behind, until the fists crash
    # together over his cap. The same on both sides.
    def clap(degrees, size, **kw):
        """Arms on both sides of him. 0 is hanging, 90 level in front and behind, 180 clapped overhead."""
        a = math.radians(degrees)
        p = {"hand.L": (math.sin(a), 0.02, -math.cos(a)), "hand.R": (-math.sin(a), 0.02, -math.cos(a)), "aim.L": 1, "aim.R": 1, "arm.L": size, "arm.R": size, "pole.L": (-0.2, 1, 0), "pole.R": (0.2, 1, 0)}
        return {**mod(ready, **kw), **p}
    clap_load = clap(24, 1.0, hip=(0, 0, -0.62), hips=(12, -50, 0), spine=(30, -16, 0), head=(-8, 0, 0), foot_L=(0.28, 0.24, 0), foot_R=(-0.28, 0.24, 0), wing=wing(4))
    clap_wide = clap(92, 1.56, hip=(0, 0, -0.26), hips=(2, -56, 0), spine=(0, -16, 0), head=(-12, 0, 0), foot_L=(0.34, 0.24, 0), foot_R=(-0.34, 0.24, 0.05), toe_R=22, wing=wing(34))
    clap_top = clap(201, 1.42, hip=(0, 0, 0.26), hips=(-4, -52, 0), spine=(-12, -12, 0), head=(-34, 0, 0), foot_L=(0.24, 0.20, 0.46), foot_R=(-0.36, 0.20, 0.36), toe_L=44, toe_R=66, knee_L=(1, 0.5, 0), knee_R=(1, 0.5, 0), wing=wing(42))
    clap_end = clap(200, 1.22, hip=(0, 0, -0.14), hips=(0, -44, 0), spine=(-6, -10, 0), head=(-22, 0, 0), foot_L=(0.28, 0.22, 0), foot_R=(-0.34, 0.22, 0.03), toe_R=18, wing=wing(40))

    # Down tilt: a parade ground stamp. The knee comes up to his chest and the boot comes down on their toes.
    stamp_load = mod(crouched, hip=(-0.26, 0, -0.12), hips=(-20, 24, 0), spine=(10, 10, 0), head=(12, 0, 0), foot_L=(-0.14, 0.18, 0), toe_L=0, foot_R=(0.46, -0.02, 1.06), toe_R=-22, knee_R=(1, 0.2, 0), hand_L=(0.50, 0.50, 0.10), hand_R=(-0.30, 0.75, 0.10), wing=wing(40))
    stamp = mod(crouched, hip=(0.10, 0, -0.50), hips=(-34, 34, 0), spine=(0, -4, 0), head=(18, 0, 0), foot_L=(-0.30, 0.22, 0.04), toe_L=30, foot_R=(1.46, -0.02, 0.10), toe_R=-10, leg_R=1.48, knee_R=(1, 0.3, 0), hand_L=(-0.10, 0.80, 0.35), hand_R=(-0.55, 0.70, 0.20), wing=wing(58))
    stamp_in = mod(stamp, hip=(0.16, 0, -0.58), hips=(-24, 32, 0), foot_R=(1.42, 0.0, 0.02), toe_R=0, leg_R=1.36, wing=wing(46))

    # Dash attack: the battering ram. Off the ground behind a raised elbow, wings swept back.
    ram_load = mod(b.push, tilt=12, hip=(0.0, 0, -0.40), hips=(12, 20, 0), spine=(12, 10, 0), head=(6, 0, 0), hand_R=(0.30, 0.30, 0.0), hand_L=(-0.10, 0.60, -0.40), wing=wing(20))
    ram = mod(b.push, tilt=38, hip=(0.44, 0, -0.10), hips=(0, 34, 0), spine=(-4, 10, 0), head=(4, 0, 0), hand_R=(0.22, -0.42, 0.10), aim_R=1, arm_R=1.34, pole_R=(1, 0.8, 0.1), hand_L=(-0.55, 0.62, -0.10),
              foot_L=(-0.82, 0.12, 0.44), toe_L=76, foot_R=(-0.20, 0.04, 0.40), toe_R=60, wing=wing(46))
    ram_on = mod(ram, tilt=28, hip=(0.46, 0, -0.22), foot_L=(-0.56, 0.12, 0.30), foot_R=(0.34, 0.06, 0.16), toe_R=6, arm_R=1.28, wing=wing(52))
    ram_land = mod(crouched, hip=(0.20, 0, -0.48), hips=(14, 20, 0), spine=(20, 10, 0), head=(4, 0, 0), foot_L=(-0.46, 0.20, 0.04), toe_L=40, foot_R=(0.62, 0.16, 0), toe_R=0, hand_L=(-0.10, 0.90, 0.0), hand_R=(0.30, 0.70, 0.05), wing=wing(56))

    # Forward smash: the door breaker. Knee to the chest, wings right up, then the hips and one enormous boot go straight through.
    breach_load = mod(ready, hip=(-0.34, 0, -0.10), hips=(-18, -14, 0), spine=(14, -8, 0), head=(4, 0, 0), foot_R=(0.30, 0.02, 0.86), toe_R=-16, knee_R=(1, 0.1, 0.4), foot_L=(-0.20, 0.20, 0), hand_L=(0.45, 0.55, 0.40), hand_R=(-0.05, 0.75, 0.30), wing=wing(64))
    breach_hold = mod(breach_load, hip=(-0.44, 0, -0.16), hips=(-24, -18, 0), spine=(10, -10, 0), foot_R=(0.18, 0.02, 0.98), hand_L=(0.40, 0.65, 0.60), hand_R=(-0.15, 0.80, 0.55), wing=wing(84))
    breach = mod(ready, hip=(0.46, 0, -0.06), hips=(-52, 34, 0), spine=(-14, -18, 0), head=(10, 0, 0), foot_R=leg(90, 1.95), toe_R=-84, leg_R=1.62, knee_R=(1, 0.1, 0.4), foot_L=(0.24, 0.18, 0.06), toe_L=24, leg_L=1.08,
                 hand_L=(-0.35, 0.80, -0.10), hand_R=(-0.60, 0.70, -0.20), wing=wing(66))
    breach_on = mod(breach, hip=(0.52, 0, -0.10), hips=(-46, 32, 0), leg_R=1.50, wing=wing(70))
    breach_step = mod(crouched, hip=(0.46, 0, -0.44), hips=(18, 24, 0), spine=(24, 8, 0), head=(6, 0, 0), foot_L=(-0.10, 0.20, 0.02), toe_L=30, foot_R=(1.06, 0.14, 0), toe_R=0, hand_L=(0.40, 0.60, -0.30), hand_R=(-0.40, 0.70, 0.0), wing=wing(50))

    # Up smash: the bell ringer. Both fists swung up from the floor in one half circle over his head, and he takes off after them.
    def bell(degrees, size, **kw):
        return {**mod(ready, **kw), **fists(degrees, size)}
    # The fists swing back between his knees, so those point well out.
    apart = dict(foot_L=(0.16, 0.42, 0), foot_R=(-0.16, 0.42, 0), knee_L=(1, 1.1, 0), knee_R=(1, 1.1, 0), turn_L=34, turn_R=34)
    bell_load = bell(-8, 1.0, hip=(-0.10, 0, -0.66), hips=(28, 0, 0), spine=(24, 0, 0), head=(-6, 0, 0), wing=wing(66), **apart)
    bell_low = bell(-20, 1.05, hip=(-0.12, 0, -0.70), hips=(32, 0, 0), spine=(26, 0, 0), head=(-8, 0, 0), wing=wing(78), **apart)
    bell_front = bell(82, 1.72, hip=(0.20, 0, -0.10), hips=(8, 0, 0), spine=(-4, 0, 0), head=(-16, 0, 0), foot_L=(0.22, 0.22, 0.10), foot_R=(-0.22, 0.22, 0.12), toe_L=40, toe_R=50, wing=wing(30))
    bell_top = bell(178, 1.66, hip=(0.06, 0, 0.50), hips=(-14, 0, 0), spine=(-22, 0, 0), head=(-44, 0, 0), foot_L=(0.12, 0.12, 0.46), foot_R=(-0.18, 0.14, 0.60), toe_L=62, toe_R=74, wing=wing(6))
    bell_back = bell(268, 1.42, hip=(0.24, 0, 0.36), hips=(-34, 0, 0), spine=(-38, 0, 0), head=(-40, 0, 0), foot_L=(0.42, 0.14, 0.60), foot_R=(0.10, 0.16, 0.50), toe_L=30, toe_R=50, wing=wing(20))
    bell_land = mod(coil, hip=(0.0, 0, -0.50), hips=(14, 0, 0), spine=(18, 0, 0), head=(0, 0, 0), hand_L=(-0.30, 0.80, 0.30), hand_R=(-0.30, 0.80, 0.30), foot_L=(0.24, 0.24, 0), foot_R=(-0.22, 0.24, 0), wing=wing(60))

    # Down smash: the quake. A hop with both fists high, then he drops into a wide stance and slams one down on each side.
    quake_load = clap(150, 1.15, hip=(0, 0, 0.10), hips=(-6, -60, 0), spine=(-10, -20, 0), head=(6, 0, 0), foot_L=(0.24, 0.16, 0.34), foot_R=(-0.24, 0.16, 0.34), toe_L=30, toe_R=30, wing=wing(70))
    quake_high = clap(164, 1.25, hip=(0, 0, 0.30), hips=(-10, -66, 0), spine=(-14, -22, 0), head=(10, 0, 0), foot_L=(0.24, 0.16, 0.60), foot_R=(-0.24, 0.16, 0.60), toe_L=34, toe_R=34, wing=wing(90))
    quake = clap(56, 1.86, hip=(0, 0, -0.60), hips=(14, -68, 0), spine=(24, -18, 0), head=(8, 0, 0), foot_L=(0.52, 0.10, 0), foot_R=(-0.52, 0.10, 0), knee_L=(1, 0.8, 0), knee_R=(-0.6, 1, 0), wing=wing(14))
    quake_on = clap(56, 1.74, hip=(0, 0, -0.65), hips=(18, -68, 0), spine=(28, -18, 0), head=(6, 0, 0), foot_L=(0.52, 0.10, 0), foot_R=(-0.52, 0.10, 0), knee_L=(1, 0.8, 0), knee_R=(-0.6, 1, 0), wing=wing(30))

    # --- In the air. The feet mark stays put; the body leans and turns around it. ---
    # Neutral air: a one-two, diving into it. The left opens them up, the right finishes.
    one_load = mod(drop, hip=(-0.14, 0, 0.06), hips=(18, 26, 0), spine=(14, 18, 0), head=(6, 0, 0), hand_L=(0.05, 0.36, -0.05), hand_R=(0.55, 0.10, 0.05), foot_L=(0.34, 0.08, 0.62), foot_R=(-0.10, 0.10, 0.52), wing=wing(56))
    one = mod(drop, hip=(0.22, 0, 0.12), hips=(36, -36, 0), spine=(8, -30, 0), head=(6, 0, 0), hand_L=(0.90, -0.04, -0.46), aim_L=1, arm_L=1.62, hand_R=(-0.10, 0.40, 0.20), foot_L=(-0.10, 0.08, 0.46), toe_L=60, foot_R=(-0.52, 0.10, 0.44), toe_R=70, wing=wing(30))
    two_load = mod(one, hip=(-0.04, 0, 0.12), hips=(28, -56, 0), spine=(14, -40, 0), hand_L=(0.60, 0.20, 0.10), arm_L=1.1, hand_R=(-0.45, 0.50, 0.20), arm_R=1.1, foot_L=(0.30, 0.08, 0.60), foot_R=(-0.20, 0.10, 0.60), wing=wing(70))
    two = mod(one, hip=(0.30, 0, 0.12), hips=(40, 40, 0), spine=(6, 38, 0), hand_R=(0.88, -0.04, -0.50), aim_R=1, arm_R=1.72, hand_L=(-0.45, 0.60, 0.10), aim_L=0, arm_L=1, foot_L=(-0.54, 0.10, 0.50), toe_L=74, foot_R=(-0.06, 0.08, 0.44), toe_R=60, wing=wing(24))

    # Forward air: the talon strike, as an eagle takes a fish. Knees up under spread wings, then both boots go out in front.
    prey_load = mod(drop, hip=(-0.06, 0, 0.16), hips=(6, -10, 0), spine=(34, 0, 0), head=(4, 0, 0), foot_L=(0.36, 0.06, 0.94), foot_R=(0.28, 0.06, 0.88), toe_L=0, toe_R=4, hand_L=(0.30, 0.75, 0.40), hand_R=(-0.05, 0.85, 0.40), wing=wing(62))
    prey_high = mod(prey_load, hip=(-0.16, 0, 0.20), hips=(-10, -10, 0), spine=(40, 0, 0), foot_L=(0.28, 0.06, 1.02), foot_R=(0.20, 0.06, 0.96), wing=wing(88))
    prey = mod(drop, hip=(0.10, 0, 0.20), hips=(-62, 6, 0), spine=(6, 0, 0), head=(12, 0, 0), foot_L=leg(80, 1.62, -0.03), foot_R=leg(72, 1.62, -0.03), toe_L=-70, toe_R=-62, leg_L=1.50, leg_R=1.52, knee_L=(1, 0.1, 0.4), knee_R=(1, 0.1, 0.4),
               hand_L=(-0.10, 0.95, 0.35), hand_R=(-0.35, 0.90, 0.30), wing=wing(66))
    prey_on = mod(prey, hips=(-54, 4, 0), leg_L=1.30, leg_R=1.34, wing=wing(52))

    # Back air: the back fist. Hugs himself, then throws the whole back and the right arm round behind him.
    turn_load = mod(drop, hip=(0.06, 0, 0.08), hips=(10, 22, 0), spine=(18, 30, 0), head=(4, -40, 0), hand_R=(0.60, -0.66, 0.20), hand_L=(0.45, 0.10, -0.30), foot_L=(0.38, 0.06, 0.72), foot_R=(0.20, 0.08, 0.62), wing=wing(10))
    turn = mod(drop, tilt=-26, hip=(0.10, 0, 0.14), hips=(0, -62, 0), spine=(-10, -46, 0), head=(4, -150, 0), hand_R=(-0.98, 0.06, -0.20), aim_R=1, arm_R=1.72, pole_R=(0.2, 0.4, -1), hand_L=(0.50, 0.75, 0.0), foot_L=(0.74, 0.06, 0.62), foot_R=(0.52, 0.10, 0.34), toe_L=10, toe_R=30, wing=wing(40))
    turn_on = mod(turn, tilt=-20, hips=(0, -76, 0), spine=(-8, -54, 0), hand_R=(-0.94, -0.16, 0.0), arm_R=1.50, wing=wing(54))

    # Up air: the crescent. Thrown over backward, one long leg draws a half circle over him, front to back.
    def over(pitch, right, size=1.0, reach=1.0, left=(64, 0.62), **kw):
        """Legs in the world like leg(), whichever way the body lies."""
        p = {**mod(drop, hips=(-pitch, 0, 0), feet_follow=1, head_follows=1, **kw), "foot.R": leg(right - pitch, reach), "leg.R": size, "foot.L": leg(left[0], left[1], 0.04), "toe.L": 30}
        return p
    curl = over(-26, 30, reach=0.62, hip=(-0.04, 0, 0.04), spine=(36, 0, 0), head=(-10, 0, 0), toe_R=20, hand_L=(0.50, 0.50, -0.20), hand_R=(0.40, 0.55, -0.25), wing=wing(66))
    rise_ = over(34, 92, 1.50, 1.5, hip=(0.0, 0, 0.26), spine=(-4, 0, 0), head=(0, 0, 0), toe_R=20, hand_L=(-0.20, 0.90, 0.10), hand_R=(-0.35, 0.90, 0.05), wing=wing(40))
    crest = over(88, 180, 1.58, 1.5, hip=(0.04, 0, 0.60), spine=(-12, 0, 0), head=(-4, 0, 0), toe_R=30, hand_L=(-0.10, 0.95, 0.30), hand_R=(-0.25, 0.95, 0.20), wing=wing(30))
    past = over(158, 268, 1.50, 1.5, hip=(0.0, 0, 0.50), spine=(-10, 0, 0), head=(-6, 0, 0), toe_R=30, hand_L=(0.05, 0.95, 0.30), hand_R=(-0.10, 0.95, 0.25), wing=wing(36))
    round_ = over(268, 320, reach=0.70, hip=(0.0, 0, 0.30), spine=(30, 0, 0), head=(4, 0, 0), toe_R=20, hand_L=(0.45, 0.60, -0.10), hand_R=(0.40, 0.60, -0.10), wing=wing(20))
    flipped = mod(drop, hips=(-356, -16, 0), feet_follow=1, head_follows=1)
    flipped_end = mod(drop, hips=(-356, -16, 0))

    # Down air: the hammer. Hangs under raised wings with both fists over his head, then folds in half and drives them straight down.
    hammer_load = {**mod(drop, hip=(-0.02, 0, 0.40), hips=(-16, 0, 0), spine=(-22, 0, 0), head=(18, 0, 0), foot_L=(0.22, 0.10, 0.88), foot_R=(0.02, 0.12, 0.80), toe_L=30, toe_R=40, wing=wing(70)), **fists(190, 1.20)}
    hammer_high = {**hammer_load, **mod({}, hip=(-0.06, 0, 0.50), hips=(-24, 0, 0), spine=(-30, 0, 0), foot_L=(0.06, 0.10, 0.92), foot_R=(-0.16, 0.12, 0.86), wing=wing(92)), **fists(204, 1.25)}
    hammer = {**mod(drop, hip=(-0.14, 0, 0.60), hips=(92, 0, 0), spine=(40, 0, 0), head=(74, 0, 0), foot_L=(-0.66, 0.10, 1.86), foot_R=(-1.02, 0.12, 1.56), toe_L=80, toe_R=90, wing=wing(36)), **fists(2, 1.86)}
    hammer_on = {**hammer, **mod({}, hip=(-0.14, 0, 0.56), hips=(98, 0, 0), foot_L=(-0.58, 0.10, 1.90), foot_R=(-0.96, 0.12, 1.64), wing=wing(52)), **fists(-6, 1.74)}

    # --- Grab, hold and throws: the left hand holds, always ---
    reach_back = mod(low, hip=(-0.18, 0, -0.32), hips=(6, 30, 0), spine=(4, 22, 0), head=(4, 0, 0), hand_L=(-0.45, 0.55, 0.0), hand_R=(0.40, 0.40, -0.10), foot_L=(0.28, 0.18, 0.06), foot_R=(-0.36, 0.20, 0), wing=wing(30))
    snatch = mod(ready, hip=(0.36, 0, -0.32), hips=(12, -44, 0), spine=(8, -28, 0), head=(4, 0, 0), hand_L=(1.0, -0.05, 0.02), aim_L=1, arm_L=1.62, thumb_L=(0, 0, 1), hand_R=(-0.55, 0.55, 0.10), foot_L=(0.94, 0.16, 0), foot_R=(-0.60, 0.18, 0.14), toe_R=52, wing=wing(50))
    clutch = mod(snatch, hip=(0.24, 0, -0.28), hips=(16, -20, 0), spine=(18, -10, 0), hand_L=(0.62, -0.42, -0.05), arm_L=1.05, hand_R=(0.20, 0.50, -0.30), wing=wing(26))
    grip = mod(ready, neck_limit=1, hip=(0.0, 0, -0.12), hips=(-4, -30, 0), spine=(-2, -14, 0), head=(6, 0, 0), hand_L=(0.95, -0.08, 0.12), aim_L=1, arm_L=1.40, thumb_L=(0, 0, 1), hand_R=(-0.30, 0.50, -0.30),
               foot_L=(0.44, 0.18, 0), foot_R=(-0.42, 0.22, 0), wing=wing(14))

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(0.0, 0, -0.12 + 0.015 * s), hand_L=(0.95, -0.08, 0.12 + 0.04 * s), hand_R=(-0.30, 0.50, -0.30 + 0.05 * c), wing=wing(14 + 5 * s))

    # Pummel: a short right to the stomach.
    gut_load = mod(grip, hip=(-0.08, 0, -0.20), hips=(6, -46, 0), spine=(8, -24, 0), hand_R=(-0.70, 0.30, -0.30), wing=wing(30))
    gut = mod(grip, hip=(0.16, 0, -0.24), hips=(10, 12, 0), spine=(10, 18, 0), hand_R=(0.95, -0.10, -0.24), aim_R=1, arm_R=1.30, arm_L=1.22, foot_R=(-0.46, 0.20, 0.10), toe_R=36, wing=wing(8))

    # Forward throw: holds them still and backhands them off his fist.
    cuff_load = mod(slap_load, tilt=0, hip=(-0.14, 0, -0.20), hips=(-4, 26, 0), spine=(4, 24, 0), hand_R=(0.60, -0.76, 0.52), hand_L=(0.95, -0.08, 0.12), aim_L=1, arm_L=1.40, thumb_L=(0, 0, 1), foot_L=(0.30, 0.20, 0), foot_R=(-0.30, 0.22, 0.05), wing=wing(50))
    cuff = mod(slap, hip=(0.34, 0, -0.24), hips=(-4, 10, 0), hand_L=(0.90, -0.05, 0.05), aim_L=1, arm_L=1.15, thumb_L=(0, 0, 1), foot_L=(-0.30, 0.22, 0.04), toe_L=30, wing=wing(40))
    cuffed = mod(slap_end, hand_L=(-0.20, 0.70, -0.30), aim_L=0, arm_L=1, thumb_L=(0, 0, 0))

    # Back throw: heaves them up on both hands, turns right round under them and hurls them away behind.
    under = {**mod(low, hip=(0.14, 0, -0.44), hips=(22, 0, 0), spine=(16, 0, 0), head=(-6, 0, 0), wing=wing(20)), **fists(88, 1.22, -0.20), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    aloft = {**mod(ready, hip=(0.04, 0, 0.02), hips=(-16, 0, 0), spine=(-18, 0, 0), head=(-26, 0, 0), foot_L=(0.24, 0.22, 0), foot_R=(-0.22, 0.22, 0), wing=wing(10)), **fists(178, 1.40, -0.20), "thumb.L": (-1, 0, 0), "thumb.R": (-1, 0, 0)}
    hurl = {**mod(aloft, hip=(-0.16, 0, -0.30), hips=(34, 172, 0), spine=(30, 0, 0), head=(4, 180, 0), feet_turn=1, foot_L=(0.34, 0.20, 0), foot_R=(-0.42, 0.22, 0), wing=wing(44)), **fists(-84, 1.42, 0.24)}
    hurled = mod(hurl, hip=(-0.12, 0, -0.26), hips=(10, 220, 0), head=(4, 270, 0), aim_L=0, aim_R=0, arm_L=1, arm_R=1, hand_L=(0.20, 0.80, 0.10), hand_R=(0.30, 0.75, 0.0), foot_L=(0.24, 0.16, 0.10), foot_R=(-0.30, 0.16, 0.06), wing=wing(64))
    about = mod(ready, hips=(0, 344, 0), head=(3, 356, 0))

    # Up throw: squats under them and launches them with both arms and one great beat of the wings.
    squat = {**mod(low, hip=(0.08, 0, -0.60), hips=(24, 0, 0), spine=(16, 0, 0), head=(-14, 0, 0), foot_L=(0.30, 0.24, 0), foot_R=(-0.28, 0.24, 0), toe_R=0, wing=wing(84)), **fists(94, 1.20, -0.20), "thumb.L": (0, 0, 1), "thumb.R": (0, 0, 1)}
    launch = {**mod(aloft, hip=(0.04, 0, 0.36), hips=(-6, 0, 0), spine=(-14, 0, 0), head=(-40, 0, 0), foot_L=(0.12, 0.14, 0.44), foot_R=(-0.20, 0.14, 0.40), toe_L=60, toe_R=64, wing=wing(4)), **fists(178, 1.46, -0.10), "thumb.L": (-1, 0, 0), "thumb.R": (-1, 0, 0)}

    # Down throw: hoists them, plants them on the floor, and drops his elbow on top.
    hoist = {**mod(aloft, hip=(-0.02, 0, 0.06), hips=(-12, -20, 0), wing=wing(70)), **fists(160, 1.42, -0.15), "thumb.L": (-1, 0, 0), "thumb.R": (-1, 0, 0)}
    plant = mod(low, thumb_L=(0.5, 0, 1), hip=(0.16, 0, -0.44), hips=(34, -26, 0), spine=(30, -14, 0), head=(26, 0, 0), hand_L=(0.86, -0.06, -0.58), aim_L=1, arm_L=1.50, hand_R=(-0.20, 0.60, 0.80), foot_L=(0.54, 0.24, 0), foot_R=(-0.44, 0.24, 0.08), toe_R=36, wing=wing(80))
    elbow = mod(plant, hip=(0.34, 0, -0.60), hips=(42, 26, 0), spine=(34, 18, 0), head=(34, 0, 0), hand_L=(0.70, -0.10, -0.66), arm_L=1.24, hand_R=(0.50, -0.10, 0.20), aim_R=1, arm_R=1.40, pole_R=(1, 0.2, -1), wing=wing(26))

    # Getup attack: springs off his hands into a low right hook in front, and kicks out behind on the way round.
    press = mod(b.press, wing=wing(30))
    perch = mod(crouched, hip=(-0.04, 0, -0.56), hips=(26, -34, 0), spine=(24, -20, 0), head=(4, 0, 0), hand_R=(-0.60, 0.60, 0.0), hand_L=(0.50, 0.30, -0.40), wing=wing(50))
    low_hook = mod(crouched, hip=(0.24, 0, -0.54), hips=(20, 30, 0), spine=(14, 30, 0), head=(6, 0, 0), hand_R=(1.0, -0.05, -0.28), aim_R=1, arm_R=1.66, hand_L=(-0.50, 0.70, 0.0), foot_L=(0.56, 0.22, 0), foot_R=(-0.50, 0.22, 0.10), toe_R=40, wing=wing(34))
    tuck_in = mod(crouched, hip=(0.10, 0, -0.44), hips=(46, 10, 0), spine=(22, 0, 0), head=(4, -30, 0), foot_L=(0.24, 0.20, 0), foot_R=(-0.10, 0.10, 0.50), toe_R=50, hand_L=(0.55, 0.40, -0.50), hand_R=(0.50, 0.50, -0.45), wing=wing(20))
    mule = mod(crouched, hip=(-0.14, 0, -0.34), hips=(74, -14, 0), spine=(16, -10, 0), head=(6, -60, 0), foot_L=(0.26, 0.22, 0), foot_R=(-1.98, 0.04, 0.52), toe_R=60, leg_R=1.62, knee_R=(1, 0.3, -0.5), hand_L=(0.62, 0.40, -0.70), hand_R=(0.60, 0.60, -0.40), wing=wing(44))

    import anims_talon_specials
    return {
        **anims_talon_specials.specials(b, SimpleNamespace(ready=ready, crouched=crouched, cue=cue, leg=leg, wing=wing)),
        "jab": cue(20, (0, ready), (2, jab_load), (3, jab), (5, mod(jab, hip=(0.32, 0, -0.18), arm_L=1.54)), (10, jab_back), (20, ready)),
        "ftilt": cue(32, (0, ready), (4, slap_load), (7, slap), (10, slapped), (14, slap_end), (22, slap_rest), (32, ready)),
        "utilt": cue(34, (0, ready), (3, clap_load), (6, clap_wide), (10, clap_top), (15, clap_end), (24, mod(crouched, hip=(0, 0, -0.24), spine=(10, 0, 0), wing=wing(24))), (34, ready)),
        "dtilt": cue(30, (0, crouched), (4, stamp_load), (7, stamp), (10, stamp_in), (17, mod(stamp_in, hip=(0.0, 0, -0.52), foot_R=(0.60, 0.10, 0.10), leg_R=1.05, wing=wing(20))), (30, crouched)),
        "dash_attack": cue(42, (0, b.push), (2, ram_load), (5, ram), (9, mod(ram, hip=(0.46, 0, -0.16))), (15, ram_on), (23, ram_land), (42, ready)),
        "fsmash": cue(54, (0, ready), (7, breach_load), (12, breach_hold), (15, breach), (18, breach_on), (23, mod(breach_on, hips=(-24, 28, 0), foot_R=(1.20, 0.06, 0.44), toe_R=-30, leg_R=1.20)), (30, breach_step), (40, mod(breach_step, hip=(0.40, 0, -0.38))), (54, ready)),
        "usmash": cue(46, (0, ready), (5, bell_load), (8, bell_low), (10, bell_front), (13, bell_top), (16, bell_back), (18, mod(bell_back, hip=(0.12, 0, 0.16), foot_L=(0.36, 0.16, 0.36), foot_R=(0.02, 0.18, 0.28))), (24, bell_land), (32, crouched), (46, ready)),
        "dsmash": cue(50, (0, ready), (6, quake_load), (9, quake_high), (12, quake), (15, quake_on), (26, mod(quake_on, hip=(0, 0, -0.62), arm_L=1.35, arm_R=1.35)), (36, crouched), (50, ready)),
        "nair": cue(42, (0, drop), (3, one_load), (5, one), (8, mod(one, arm_L=1.50)), (10, two_load), (12, two), (16, mod(two, arm_R=1.54)), (28, drop), (42, drop)),
        "fair": cue(44, (0, drop), (5, prey_load), (8, prey_high), (10, prey), (13, prey), (20, prey_on), (30, mod(drop, foot_L=(0.36, 0.06, 0.60), foot_R=(0.16, 0.08, 0.50))), (44, drop)),
        "bair": cue(36, (0, drop), (4, turn_load), (7, turn), (10, mod(turn, arm_R=1.64, hips=(4, -68, 0))), (14, turn_on), (26, mod(drop, head=(4, -30, 0))), (36, drop)),
        "uair": cue(36, (0, mod(drop, feet_follow=1, head_follows=1)), (4, curl), (6, rise_), (9, crest), (13, past), (19, round_), (27, flipped), (36, flipped_end)),
        "dair": cue(46, (0, drop), (7, hammer_load), (11, hammer_high), (14, hammer), (17, hammer_on), (24, mod(hammer_on, hips=(60, 0, 0), arm_L=1.1, arm_R=1.1, foot_L=(-0.30, 0.10, 0.90), foot_R=(-0.56, 0.12, 0.76))), (36, drop), (46, drop)),
        # Hauls himself up, and the first boot he sets down on the stage goes through somebody's toes.
        "ledge_attack": cue(48, (0, b.grab), (4, b.haul), (8, mod(b.over, wing=wing(16))), (13, stamp_load), (17, stamp), (21, stamp_in), (30, mod(stamp_in, hip=(0.0, 0, -0.52), foot_R=(0.60, 0.10, 0.10), leg_R=1.05, wing=wing(20))), (48, ready)),
        "getup_attack": cue(46, (0, b.prone), (7, press), (13, perch), (16, low_hook), (18, mod(low_hook, arm_R=1.52)), (20, tuck_in), (23, mule), (25, mod(mule, leg_R=1.36)), (32, crouched), (46, ready)),
        "grab": cue(30, (0, ready), (4, reach_back), (7, snatch), (9, snatch), (14, clutch), (20, mod(clutch, hip=(0.14, 0, -0.22))), (30, ready)),
        "catch": cue(8, (0, snatch), (3, mod(snatch, hip=(0.24, 0, -0.26))), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(18, (0, hold(0)), (3, gut_load), (6, gut), (9, mod(gut, arm_R=1.20)), (18, hold(0))),
        "fthrow": cue(32, (0, hold(0)), (6, cuff_load), (9, mod(cuff_load, hip=(-0.20, 0, -0.24), hips=(-6, 32, 0))), (12, cuff), (16, cuffed), (23, slap_rest), (32, ready)),
        "bthrow": cue(42, (0, hold(0)), (5, under), (11, aloft), (18, hurl), (25, hurled), (42, about)),
        "uthrow": cue(34, (0, hold(0)), (6, squat), (8, mod(squat, hip=(0.08, 0, -0.66))), (12, launch), (17, mod(launch, hip=(0.04, 0, 0.42), arm_L=1.40, arm_R=1.40, wing=wing(30))), (25, coil), (34, ready)),
        "dthrow": cue(36, (0, hold(0)), (6, hoist), (8, mod(hoist, hip=(-0.02, 0, 0.12))), (12, plant), (16, elbow), (21, elbow), (28, crouched), (36, ready)),
    }
