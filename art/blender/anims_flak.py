"""Flak's special moves. Times are the exact frames in data/moves/flak.json.

A pilot who fights: every one of them starts from his stance and lets go with the whole body."""
import math
from rig import flow, tween, ease


def specials(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, idle0, low, float_, helpless = b.mod, b.idle0, b.low, b.float_, b.helpless
    TAU = 2 * math.pi

    def cue(total, *steps):
        return (total, flow(*[(f / total, p) for f, p in steps]), 1)

    # --- Tracer ---
    # Snatches the pistol off his hip, drops behind it with both hands and lets the kick throw his arms and chest back.
    def pistol(stand, up):
        """stand is the pose of the legs. up lifts the body, for the air."""
        reach = mod(stand, hip=(-0.20, 0, up - 0.36), hips=(8, -46, 0), spine=(10, -30, 0), hand_R=(-0.06, 0.34, -0.72), aim_R=1, point_R=(0, 0, 0), thumb_R=(0.4, 0, 0.6), hand_L=(0.80, 0.0, 0.10), arm_L=1.0)
        aim = mod(stand, hip=(0.04, 0, up - 0.34), hips=(8, -30, 0), spine=(4, 6, 0), head=(4, -4, 0), hand_R=(1.0, -0.20, -0.08), aim_R=1, arm_R=1.26, pole_R=(-0.2, 0.7, -0.8), point_R=(1, 0, 0.02), thumb_R=(0, 0, 1),
                  hand_L=(0.92, -0.34, -0.18), arm_L=1.14, pole_L=(-0.2, 0.7, -0.8), point_L=(0.9, 0, 0.2), thumb_L=(0, 0, 1), tail=(20, 0, 0))
        kick = mod(aim, hip=(-0.20, 0, up - 0.40), hips=(-14, -34, 0), spine=(-14, 4, 0), head=(-4, -4, 0), hand_R=(1.0, 0.10, 0.46), arm_R=1.34, point_R=(0.60, 0, 0.80), hand_L=(0.86, -0.10, 0.20), arm_L=1.10, point_L=(0.8, 0, 0.5), tail=(-24, 0, 0))
        settle = mod(aim, hip=(-0.06, 0, up - 0.36), hips=(0, -32, 0), spine=(-2, 6, 0), hand_R=(0.96, -0.16, 0.12), arm_R=1.10, point_R=(0.95, 0, 0.25))
        away = mod(reach, hip=(-0.16, 0, up - 0.34), hips=(4, -46, 0), spine=(4, -18, 0))
        return reach, aim, kick, settle, away
    stance = mod(idle0, foot_L=(0.80, 0.10, 0), foot_R=(-0.52, 0.18, 0))
    reach, aim, kick, settle, away = pistol(stance, 0.0)
    shoot = cue(34, (0, idle0), (2, reach), (5, aim), (7, aim), (9, kick), (12, settle), (15, aim), (20, aim), (26, away), (34, idle0))
    # In the air he sits back on a tucked leg with the other stretched out ahead, a flying kick with a gun in front of it.
    leap = mod(float_, neck_limit=1, foot_L=(0.62, 0.04, 0.40), toe_L=10, foot_R=(-0.10, 0.10, 0.52), toe_R=50, knee_R=(1, 0.5, 0), aim_L=1)
    reach, aim, kick, settle, away = pistol(leap, 0.30)
    air_kick = mod(kick, foot_L=(0.78, 0.04, 0.54), foot_R=(0.04, 0.10, 0.62), hips=(-26, -34, 0))
    air_shoot = cue(34, (0, float_), (2, reach), (5, aim), (7, aim), (9, air_kick), (12, settle), (15, aim), (20, aim), (26, away), (34, float_))

    # --- Barrel Roll ---
    # Winds his whole body back over the rear leg, then shoots off flat as an arrow, arms out like wings, rolling twice.
    wind = mod(idle0, hip=(-0.40, 0, -0.52), hips=(12, -60, 0), spine=(14, -22, 0), head=(2, 0, 0), hand_L=(0.42, -0.42, -0.10), arm_L=1.0, point_L=(-0.3, 0, 0.9), hand_R=(-0.72, 0.30, -0.10), aim_R=1, thumb_R=(0, 0, 1), pole_R=(-0.4, 0.6, 0.4),
               foot_L=(0.66, 0.10, 0), foot_R=(-0.54, 0.20, 0), tail=(40, 0, 0))
    deep = mod(wind, hip=(-0.50, 0, -0.61), hips=(18, -64, 0), spine=(20, -28, 0), head=(0, 4, 0), hand_L=(0.30, -0.50, -0.16), hand_R=(-0.86, 0.30, 0.10), tail=(50, 20, 0))
    spring = mod(wind, hip=(0.10, 0, -0.44), hips=(40, -40, 0), spine=(24, -10, 0), hand_L=(-0.20, 0.60, 0.10), hand_R=(-0.70, 0.60, 0.10), foot_L=(0.50, 0.08, 0.04), foot_R=(-0.90, 0.10, 0.06), toe_R=56)

    def wing(turned, tilt=84):
        return {"tilt": tilt, "hip": (0, 0, 0.12), "hips": (0, turned, 0), "spine": (-6, 0, 0), "head": (-46, 0, 0), "head_follows": 1, "feet_follow": 1, "foot.L": (-0.06, 0.02, 0), "foot.R": (0.02, 0.02, 0.04), "toe.L": 66, "toe.R": 66,
                "leg.L": 1.10, "leg.R": 1.10, "hand.L": (-0.16, 0.96, 0.06), "hand.R": (-0.16, 0.96, 0.06), "arm.L": 1.2, "arm.R": 1.2, "tail": (-50, 0, 0)}
    # The way out: he lands in the stance, sliding on the long front leg with the palm held out.
    brace = mod(b.brake, hip=(-0.46, 0, -0.56), hips=(-20, -48, 0), spine=(-8, -10, 0), hand_L=(0.96, 0.02, 0.22), arm_L=1.2, hand_R=(-0.10, 0.50, -0.05), tail=(30, 0, 0))
    open_ = mod(float_, neck_limit=1, hip=(0, 0, 0.06), hips=(-20, -40, 0), spine=(-14, 0, 0), hand_L=(0.90, 0.10, 0.30), aim_L=1, hand_R=(-0.70, 0.60, 0.20), aim_R=1, foot_L=(0.60, 0.06, 0.34), foot_R=(-0.40, 0.10, 0.40), toe_R=60)

    def roll(start, coil, deeper, out, last):
        before = flow(*[(f / 21, p) for f, p in ((0, start), (6, coil), (15, deeper), (19, deeper), (21, spring))])
        after = flow(*[((f - 27) / 23, p) for f, p in ((27, mod(out, hip=(out["hip"][0] + 0.16, 0, out["hip"][2] + 0.10))), (31, out), (38, out), (50, last))])

        def f(t):
            n = t * 50
            if n <= 21:
                p = dict(before(n / 21))
                if 7 < n <= 19:
                    # Strains against the spring he has become.
                    shake = 0.012 * (n - 7) / 12 * (1 if int(n) % 2 else -1)
                    p["hip"] = (p["hip"][0] + shake, p["hip"][1], p["hip"][2])
                return p
            if n < 27:
                return wing(-20 + 720 * (n - 22) / 5)
            return after((n - 27) / 23)
        return (50, f, 1)
    hang = mod(wind, hip=(-0.10, 0, 0.0), foot_L=(0.50, 0.04, 0.50), foot_R=(-0.20, 0.12, 0.40), toe_L=10, toe_R=50, knee_R=(1, 0.5, 0))
    hang_deep = mod(hang, hip=(-0.16, 0, -0.04), hips=(20, -64, 0), spine=(26, -28, 0), head=(0, 4, 0), hand_L=(0.30, -0.50, -0.16), hand_R=(-0.86, 0.30, 0.10), foot_L=(0.44, 0.04, 0.66), foot_R=(-0.06, 0.12, 0.62), tail=(50, 20, 0))

    # --- Afterburner ---
    # Horse stance, fists at the hips, shaking harder and harder as the fire builds, then he is his own rocket.
    ride = mod(idle0, hip=(-0.02, 0, -0.44), hips=(10, -66, 0), spine=(16, -6, 0), head=(10, -6, 0), hand_L=(0.16, 0.42, -0.42), aim_L=0, arm_L=1.0, point_L=(0, 0, 0), pole_L=(-1, 0.4, -0.3), thumb_L=(0, 1, 0.3),
               hand_R=(0.16, 0.42, -0.42), pole_R=(-1, 0.4, -0.3), thumb_R=(0, 1, 0.3), foot_L=(0.56, 0.16, 0), foot_R=(-0.56, 0.18, 0), knee_L=(1, 0.6, 0), knee_R=(0.4, 1, 0), tail=(30, 0, 0))
    build = mod(ride, hip=(-0.02, 0, -0.52), hips=(16, -66, 0), spine=(26, -6, 0), head=(4, -6, 0), hand_L=(0.10, 0.52, -0.44), hand_R=(0.10, 0.52, -0.44))
    ignite = mod(ride, hip=(-0.02, 0, -0.62), hips=(22, -60, 0), spine=(34, -6, 0), head=(-18, -6, 0), hand_L=(-0.30, 0.50, -0.50), hand_R=(-0.10, 0.44, -0.30), tail=(60, 0, 0))
    off = {"foot_L": (0.30, 0.10, 0.56), "foot_R": (-0.10, 0.12, 0.44), "toe_L": 20, "toe_R": 50, "knee_R": (1, 0.6, 0)}
    in_air = lambda p, up: mod(p, hip=(0, 0, up), **off)

    def fly(t):
        """One pose for every way he can fly: the clip goes from straight back over straight down and ahead to straight up and back."""
        angle = -180 + 360 * t
        a = math.radians(angle)
        # The fist leads where he is going, raised from the shoulder into the line of his spine, and the legs trail in it too.
        return {"tilt": 90 - angle, "hip": (0, 0, 0.06), "hips": (0, -48, 0), "spine": (0, -12, 0), "head": (-58, 30, 0), "head_follows": 1, "feet_follow": 1,
                "hand.L": (math.cos(a) - 0.28 * math.sin(a), 0, math.sin(a) + 0.28 * math.cos(a)), "aim.L": 1, "arm.L": 1.57, "pole.L": (0.2, 0.6, 0.4), "thumb.L": (0, 0, 0), "hand.R": (-0.36, 0.56, -0.66), "arm.R": 1.10,
                "foot.R": (0.36, 0.04, 0.46), "toe.R": 40, "foot.L": (-0.14, 0.02, -0.12), "toe.L": 74, "leg.L": 1.18, "tail": (-40, 0, 0)}

    def burner(poses, out, last, first):
        before = flow(*[(f / 42, p) for f, p in ((0, first), (6, poses[0]), (18, poses[0]), (30, poses[1]), (38, poses[2]), (42, poses[2]))])
        after = flow(*[((f - 73) / 13, p) for f, p in ((73, mod(out, hip=(out["hip"][0], 0, out["hip"][2] + 0.08))), (77, out), (86, last))])

        def f(t):
            n = t * 86
            if n <= 42:
                p = dict(before(n / 42))
                shake = 0.034 * max(0.0, min((n - 8) / 26, 1.0)) * (1 if int(n) % 2 else -1)
                p["hip"] = (p["hip"][0] + shake, p["hip"][1], p["hip"][2] - abs(shake) * 0.4)
                p["spine"] = (p["spine"][0] + shake * 60, p["spine"][1], p["spine"][2])
                return p
            if n < 73:
                return fly(0.75)
            return after((n - 73) / 13)
        return (86, f, 1)

    return {
        "nspecial": shoot, "nspecial_air": air_shoot,
        "sspecial": roll(idle0, wind, deep, brace, idle0), "sspecial_air": roll(float_, hang, hang_deep, open_, helpless(0)),
        "uspecial": burner((ride, build, ignite), brace, idle0, idle0),
        "uspecial_air": burner((in_air(ride, 0.04), in_air(build, 0.0), in_air(ignite, -0.06)), open_, helpless(0), float_), "uspecial_fly": (72, fly, 1),
    }
