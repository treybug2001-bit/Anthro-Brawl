"""Marshal Talon's special moves. Times are the exact frames in data/moves/talon.json.

Everything he has goes into each of them. The wings rise for as long as he winds up, and come down
with the blow. b holds the shared poses and helpers of anims.clips(), t those of anims_talon.attacks()."""
import math
from rig import flow


def specials(b, t):
    mod, float_, brake, helpless = b.mod, b.float_, b.brake, b.helpless
    ready, crouched, cue, leg, wing = t.ready, t.crouched, t.cue, t.leg, t.wing
    TAU = 2 * math.pi

    def steps(total, *poses):
        return flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in poses])

    def trembling(total, f, first, last, most):
        """Strains harder and harder against his own strength from one frame to the other."""
        def g(u):
            n = u * total
            p = dict(f(u))
            if first < n < last:
                s = most * (n - first) / (last - first) * (1 if int(n) % 2 else -1)
                p["hip"] = (p["hip"][0] + s, p["hip"][1], p["hip"][2])
                p["spine"] = (p["spine"][0] + s * 40, p["spine"][1], p["spine"][2])
            return p
        return (total, g, 1)

    # --- War Eagle ---
    # Plants his boots, points at whoever it is meant for, and winds the right fist back until his whole back is behind it.
    # Then one enormous step, and all of it goes through the glove.
    point = mod(ready, hip=(-0.16, 0, -0.26), hips=(2, -52, 0), spine=(2, -14, 0), head=(4, 0, 0), hand_L=(0.98, -0.02, 0.06), aim_L=1, arm_L=1.30, hand_R=(-0.30, 0.55, -0.35), arm_R=1.0,
                foot_L=(0.52, 0.20, 0), foot_R=(-0.44, 0.24, 0), wing=wing(18))
    draw = mod(point, tilt=-6, hip=(-0.30, 0, -0.38), hips=(4, -62, 0), spine=(4, -26, 0), hand_L=(0.92, -0.06, 0.02), arm_L=1.22, hand_R=(-0.84, 0.42, 0.02), arm_R=1.10, pole_R=(-0.3, 0.8, 0.5), foot_L=(0.56, 0.20, 0.0), wing=wing(52))
    coil = mod(draw, tilt=-10, hip=(-0.40, 0, -0.52), hips=(8, -72, 0), spine=(8, -38, 0), head=(6, 0, 0), hand_L=(0.70, -0.30, 0.04), arm_L=1.06, hand_R=(-0.94, 0.26, 0.20), arm_R=1.18, foot_L=(0.60, 0.20, 0), toe_L=-6, wing=wing(92))
    stride = mod(ready, tilt=8, hip=(0.10, 0, -0.32), hips=(8, -20, 0), spine=(8, -30, 0), head=(4, 0, 0), hand_L=(0.40, 0.55, 0.0), hand_R=(-0.80, 0.40, 0.10), aim_R=1, arm_R=1.20, foot_L=(0.90, 0.18, 0.26), toe_L=-18, foot_R=(-0.52, 0.22, 0.04), toe_R=30, wing=wing(72))
    strike = mod(ready, tilt=18, hip=(0.66, 0, -0.42), hips=(4, 6, 0), spine=(-2, 10, 0), head=(6, 0, 0), hand_R=(1.0, -0.02, 0.02), aim_R=1, arm_R=1.84, hand_L=(-0.62, 0.62, 0.05), arm_L=1.15, foot_L=(0.96, 0.20, 0), foot_R=(-0.78, 0.20, 0.18), toe_R=60, wing=wing(14))
    through = mod(strike, hip=(0.72, 0, -0.44), hips=(2, 12, 0), arm_R=1.80, wing=wing(64))
    held = mod(strike, tilt=12, hip=(0.68, 0, -0.42), hips=(2, 8, 0), arm_R=1.62, foot_R=(-0.70, 0.20, 0.10), toe_R=44, wing=wing(78))
    rest = mod(ready, hip=(0.24, 0, -0.30), hips=(10, 14, 0), spine=(14, 10, 0), hand_R=(0.62, 0.30, -0.30), hand_L=(-0.10, 0.70, -0.20), foot_L=(0.62, 0.22, 0), foot_R=(-0.42, 0.24, 0.02), toe_R=12, wing=wing(36))

    def punch(first, shape):
        return trembling(98, steps(98, (0, first), (7, shape(point)), (22, shape(draw)), (40, shape(coil)), (46, shape(coil)), (49, shape(stride)), (52, shape(strike)), (55, shape(through)), (66, shape(held)), (82, shape(rest)), (98, first)), 14, 46, 0.026)
    # In the air the legs do without a floor: tucked under him while he winds up, then thrown out behind the blow.
    legs = {id(point): ((0.40, 0.06, 0.52), (-0.16, 0.10, 0.36), 20, 46), id(draw): ((0.42, 0.06, 0.66), (-0.22, 0.10, 0.46), 14, 50), id(coil): ((0.40, 0.06, 0.84), (-0.26, 0.10, 0.62), 10, 54),
            id(stride): ((0.62, 0.08, 0.70), (-0.40, 0.10, 0.44), 6, 60), id(strike): ((0.36, 0.08, 0.62), (-0.86, 0.10, 0.34), 30, 78), id(through): ((0.32, 0.08, 0.60), (-0.86, 0.10, 0.36), 34, 78),
            id(held): ((0.30, 0.08, 0.54), (-0.74, 0.10, 0.34), 34, 70), id(rest): ((0.28, 0.08, 0.44), (-0.40, 0.10, 0.28), 30, 54)}

    def aloft(p):
        left, right, toe_l, toe_r = legs[id(p)]
        return mod(p, hip=(p["hip"][0] * 0.5, 0, 0.06), foot_L=left, foot_R=right, toe_L=toe_l, toe_R=toe_r)

    # --- Shock Charge ---
    # Head down behind the left forearm, wings laid back, the right fist trailing low where nobody sees it.
    brace = mod(crouched, hip=(-0.36, 0, -0.54), hips=(20, -44, 0), spine=(26, -14, 0), head=(2, 0, 0), hand_L=(0.60, -0.40, 0.0), hand_R=(-0.62, 0.40, -0.40), foot_L=(0.44, 0.20, 0), foot_R=(-0.60, 0.22, 0.06), toe_R=30, wing=wing(84))
    shove = mod(brace, tilt=20, hip=(0.06, 0, -0.40), hips=(18, -36, 0), foot_L=(0.60, 0.14, 0.20), foot_R=(-0.90, 0.16, 0.10), toe_R=60, wing=wing(20))

    def charge(phase, up=0.0):
        """Long low strides, hardly touching the floor. One turn of phase is two of them."""
        s, c = math.sin(TAU * phase), math.cos(TAU * phase)
        p = mod(ready, neck_limit=1, tilt=30, hip=(0.16, 0, -0.30 + 0.05 * abs(c) + up), hips=(12, -40 + 8 * s, 0), spine=(16, -6 - 8 * s, 0), head=(2, 0, 0), hand_L=(0.66, -0.50, 0.12), aim_L=1, arm_L=1.10, pole_L=(0.8, 0.3, -0.5),
                hand_R=(-0.80, 0.32, -0.42 + 0.05 * c), arm_R=1.15, foot_L=(0.10 + 0.86 * s, 0.10, 0.12 + 0.34 * max(c, 0)), toe_L=26 - 40 * s, foot_R=(-0.10 - 0.86 * s, 0.10, 0.12 + 0.34 * max(-c, 0)), toe_R=26 + 40 * s, wing=wing(40 + 10 * c))
        return p
    glide = mod(charge(0.25), tilt=44, hip=(0.10, 0, 0.0), foot_L=(-0.10, 0.08, 0.56), toe_L=50, foot_R=(-0.74, 0.10, 0.44), toe_R=76, wing=wing(34))

    def rush(first, wound, go, on, out, last):
        before = flow(*[(f / 14, p) for f, p in ((0, first), (6, wound), (11, mod(wound, hip=(wound["hip"][0] - 0.06, 0, wound["hip"][2] - 0.05), wing=wing(92))), (14, go))])
        after = flow(*[((f - 34) / 30, p) for f, p in ((34, on(20)), (40, out), (48, out), (64, last))])

        def f(u):
            n = u * 64
            return before(n / 14) if n <= 14 else on(n - 14) if n < 34 else after((n - 34) / 30)
        return (64, f, 1)
    skid = mod(brake, neck_limit=1, hip=(-0.40, 0, -0.46), hips=(-16, -30, 0), spine=(-4, -6, 0), hand_L=(0.50, 0.70, 0.20), hand_R=(-0.10, 0.80, 0.10), wing=wing(88))
    hang = mod(brace, hip=(-0.12, 0, 0.04), foot_L=(0.40, 0.06, 0.70), toe_L=16, foot_R=(-0.10, 0.10, 0.56), toe_R=50)
    launch = mod(glide, tilt=26, wing=wing(16))
    open_ = mod(float_, neck_limit=1, hips=(-14, -24, 0), spine=(-8, 0, 0), hand_L=(0.40, 0.80, 0.30), hand_R=(-0.20, 0.90, 0.20), wing=wing(80))

    # The blow it was all for: up from his boots, off his toes, the glove right through their chin.
    scoop = mod(charge(0.2), tilt=14, hip=(0.10, 0, -0.58), hips=(20, -10, 0), spine=(24, -6, 0), hand_R=(0.10, 0.20, -0.95), arm_R=1.30, aim_R=1, foot_L=(0.60, 0.18, 0), toe_L=0, foot_R=(-0.44, 0.20, 0.10), toe_R=40, wing=wing(70))
    rising = mod(ready, tilt=4, hip=(0.34, 0, -0.16), hips=(-4, -14, 0), spine=(-4, 4, 0), head=(-6, 0, 0), hand_R=(0.96, -0.04, -0.10), aim_R=1, arm_R=1.66, hand_L=(-0.30, 0.70, -0.20), foot_L=(0.52, 0.18, 0), foot_R=(-0.26, 0.20, 0.14), toe_R=48, wing=wing(20))
    chin = mod(rising, tilt=-6, hip=(0.26, 0, 0.34), hips=(-16, -6, 0), spine=(-14, 8, 0), head=(-26, 0, 0), hand_R=(0.66, 0.02, 0.92), arm_R=1.74, hand_L=(-0.45, 0.70, -0.40), foot_L=(0.24, 0.12, 0.42), toe_L=64, foot_R=(0.30, 0.12, 0.76), toe_R=40, wing=wing(4))
    chin_on = mod(chin, hip=(0.24, 0, 0.30), hand_R=(0.50, 0.04, 0.96), arm_R=1.50, wing=wing(40))

    # In the air it goes the other way: over his head and down, with his whole back folding after it.
    raise_ = mod(glide, tilt=0, hip=(0.0, 0, 0.20), hips=(-24, -30, 0), spine=(-22, -14, 0), head=(16, 0, 0), hand_R=(-0.30, 0.20, 1.0), aim_R=1, arm_R=1.36, hand_L=(0.62, 0.40, 0.20), foot_L=(-0.06, 0.08, 0.80), foot_R=(-0.42, 0.10, 0.70), toe_R=70, wing=wing(90))
    crash = mod(raise_, tilt=16, hip=(0.12, 0, 0.26), hips=(14, -8, 0), spine=(10, 6, 0), head=(14, 0, 0), hand_R=(1.0, 0.0, 0.10), arm_R=1.80, hand_L=(-0.40, 0.70, 0.10), wing=wing(50))
    crashed = mod(crash, tilt=26, hip=(0.12, 0, 0.30), hips=(44, -2, 0), spine=(26, 8, 0), head=(26, 0, 0), hand_R=(0.62, 0.0, -0.80), arm_R=1.78, foot_L=(-0.40, 0.08, 1.00), foot_R=(-0.80, 0.10, 0.80), toe_L=70, toe_R=84, wing=wing(16))

    # --- Airlift ---
    # Sinks onto his haunches under raised wings, and one beat of them takes him off, arms wide open for whoever is up there.
    sink = mod(crouched, hip=(-0.04, 0, -0.62), hips=(18, -26, 0), spine=(22, -4, 0), head=(-12, 0, 0), hand_L=(-0.30, 0.62, -0.40), hand_R=(-0.50, 0.62, -0.36), foot_L=(0.28, 0.22, 0), foot_R=(-0.28, 0.24, 0), wing=wing(70))
    sunk = mod(sink, hip=(-0.04, 0, -0.78), hips=(26, -26, 0), spine=(28, -4, 0), head=(-20, 0, 0), hand_L=(-0.45, 0.66, -0.20), hand_R=(-0.62, 0.62, -0.16), wing=wing(96))
    soar = mod(float_, neck_limit=1, hip=(0.04, 0, 0.16), hips=(2, -24, 0), spine=(-10, -4, 0), head=(-18, 0, 0), hand_L=(0.62, 0.30, 0.76), aim_L=1, arm_L=1.30, hand_R=(0.50, 0.42, 0.72), aim_R=1, arm_R=1.30,
               foot_L=(-0.02, 0.06, 0.06), toe_L=66, foot_R=(-0.24, 0.08, -0.04), toe_R=76, wing=wing(2))
    climb = mod(soar, hip=(0.02, 0, 0.10), foot_L=(0.16, 0.06, 0.30), toe_L=44, foot_R=(-0.20, 0.08, 0.14), toe_R=66, wing=wing(82))
    beat = mod(soar, hip=(0.04, 0, 0.14), wing=wing(6))
    empty = mod(climb, spine=(6, 0, 0), head=(0, 0, 0), hand_L=(0.60, 0.40, 0.30), hand_R=(0.50, 0.50, 0.24), wing=wing(60))

    def lift(first, wound, deep):
        return cue(62, (0, first), (6, wound), (11, deep), (14, soar), (17, soar), (22, climb), (27, beat), (34, climb), (40, empty), (52, helpless(0)), (62, helpless(0)))
    off = {"foot_L": (0.34, 0.06, 0.72), "toe_L": 20, "foot_R": (0.0, 0.10, 0.62), "toe_R": 44}

    # Got them: by the collar with the left, one more beat to haul them up, then both boots in the chest.
    clasp = mod(float_, neck_limit=1, hip=(0.0, 0, 0.10), hips=(4, -30, 0), spine=(4, -10, 0), head=(6, 0, 0), hand_L=(0.95, -0.08, 0.16), aim_L=1, arm_L=1.36, thumb_L=(0, 0, 1), hand_R=(0.80, 0.10, 0.10), arm_R=1.15,
                foot_L=(0.06, 0.06, 0.26), toe_L=50, foot_R=(-0.20, 0.08, 0.14), toe_R=66, wing=wing(78))
    haul = mod(clasp, hip=(-0.04, 0, 0.16), hips=(-4, -24, 0), spine=(2, -8, 0), hand_L=(0.95, -0.08, 0.26), foot_L=(0.20, 0.06, 0.62), foot_R=(0.06, 0.08, 0.54), toe_L=30, toe_R=40, wing=wing(4))
    knees = mod(haul, hip=(-0.14, 0, 0.18), hips=(-20, -12, 0), spine=(24, -4, 0), head=(8, 0, 0), hand_L=(0.95, -0.06, 0.22), arm_L=1.28, foot_L=(0.34, 0.06, 1.12), foot_R=(0.28, 0.06, 1.04), toe_L=-20, toe_R=-16, wing=wing(90))
    kick = mod(float_, neck_limit=1, hip=(-0.10, 0, 0.22), hips=(-58, -6, 0), spine=(-6, 0, 0), head=(18, 0, 0), foot_L=leg(80, 1.66, -0.02), foot_R=leg(73, 1.66, -0.02), toe_L=-74, toe_R=-66, leg_L=1.52, leg_R=1.54, knee_L=(1, 0.1, 0.4), knee_R=(1, 0.1, 0.4),
               hand_L=(-0.10, 0.90, 0.40), hand_R=(-0.35, 0.90, 0.35), wing=wing(10))
    # The left keeps its grip until the boots have landed.
    planted = mod(kick, hand_L=(0.95, -0.06, 0.24), aim_L=1, arm_L=1.44, thumb_L=(0, 0, 1), hand_R=(0.10, 0.80, 0.40))
    kicked = mod(kick, hips=(-46, -8, 0), leg_L=1.20, leg_R=1.24, foot_L=leg(70, 1.30, 0.0), foot_R=leg(60, 1.30, 0.0), toe_L=-40, toe_R=-34, wing=wing(84))

    # --- Dive Bomb ---
    # Coils up under his wings, springs, and is nothing but the sole of one boot with an eagle behind it.
    gather = mod(crouched, hip=(-0.24, 0, -0.60), hips=(24, -34, 0), spine=(30, -12, 0), head=(0, 0, 0), hand_L=(0.36, 0.40, -0.40), hand_R=(-0.40, 0.56, -0.40), foot_L=(0.30, 0.20, 0), foot_R=(-0.42, 0.22, 0.04), toe_R=24, wing=wing(90))
    spring = mod(float_, hip=(-0.16, 0, 0.06), hips=(-20, 16, 0), spine=(26, 0, 0), head=(8, 0, 0), foot_R=(0.50, 0.04, 1.02), toe_R=-22, foot_L=(0.10, 0.08, 0.74), toe_L=20, hand_L=(0.30, 0.70, 0.40), hand_R=(-0.10, 0.80, 0.40), wing=wing(94))

    def boot(down, lift=0.0, reach=1.80):
        """Flies feet first, down degrees below level, his back in one line with the leg."""
        lean = -(56 - down * 0.36)
        return mod(float_, neck_limit=1, hip=(0.0, 0, lift), hips=(lean, 26, 0), spine=(14 - down * 0.24, -14, 0), head=(20, 0, 0), foot_R=leg(90 - down, reach), toe_R=-(88 - down), leg_R=1.62, knee_R=(1, 0.1, 0.4),
                   foot_L=(0.30 + 0.10 * math.sin(math.radians(down)), 0.06, 0.96 - down * 0.006), toe_L=10, knee_L=(1, 0.3, 0.5), hand_L=(-0.45, 0.62, 0.36), hand_R=(-0.62, 0.56, 0.20), wing=wing(22))
    flat = boot(6, -0.30)
    steep = boot(50, 0.10)
    plough = mod(crouched, hip=(0.02, 0, -0.56), hips=(-14, 20, 0), spine=(20, 0, 0), head=(6, 0, 0), foot_R=(0.96, 0.12, 0), toe_R=-6, foot_L=(-0.30, 0.22, 0.02), toe_L=30, hand_L=(0.20, 0.85, 0.20), hand_R=(-0.40, 0.85, 0.10), wing=wing(88))

    def dive(first, wound, on, out, last):
        """The boot trembles with speed all the way."""
        f = steps(60, (0, first), (6, wound), (10, mod(wound, hip=(wound["hip"][0] - 0.04, 0, wound["hip"][2] - 0.06), wing=wing(96))), (13, spring), (15, on), (18, on), (30, mod(on, wing=wing(30))), (35, on), (41, out), (47, out), (60, last))
        return trembling(60, f, 15, 35, 0.018)
    tuck = mod(gather, hip=(-0.08, 0, 0.06), foot_L=(0.40, 0.06, 0.84), foot_R=(0.10, 0.10, 0.74), toe_L=20, toe_R=40)

    # The floor gives before he does: one knee down, both fists and both wings flung wide.
    impact = mod(crouched, hip=(-0.06, 0, -0.80), hips=(22, 6, 0), spine=(26, 0, 0), head=(-4, 0, 0), foot_R=(0.52, 0.20, 0), toe_R=0, foot_L=(-0.56, 0.20, 0.08), toe_L=62, knee_L=(1, 0.4, -0.6), hand_L=(0.10, 1.0, -0.30), hand_R=(-0.10, 1.0, -0.26), arm_L=1.25, arm_R=1.25, wing=wing(8))
    flared = mod(impact, hip=(-0.06, 0, -0.74), hand_L=(0.05, 1.0, 0.10), hand_R=(-0.15, 1.0, 0.14), wing=wing(96))

    return {
        "nspecial": punch(ready, lambda p: p), "nspecial_air": punch(float_, aloft),
        "sspecial": rush(ready, brace, shove, lambda n: charge(0.05 + n / 13), skid, ready), "sspecial_air": rush(float_, hang, launch, lambda n: mod(glide, hip=(0.10, 0, 0.02 * math.sin(n * 0.9)), wing=wing(34 + 8 * math.sin(n * 0.9))), open_, helpless(0)),
        "sspecial_hit": cue(40, (0, charge(0.2)), (2, scoop), (4, rising), (6, chin), (9, chin), (15, chin_on), (24, mod(crouched, hip=(0.06, 0, -0.34), wing=wing(60))), (40, ready)),
        "sspecial_spike": cue(42, (0, glide), (3, raise_), (5, crash), (8, crashed), (12, crashed), (20, mod(crashed, tilt=10, hips=(30, -8, 0), arm_R=1.2, foot_L=(0.0, 0.08, 0.70), foot_R=(-0.40, 0.10, 0.50), wing=wing(60))), (32, float_), (42, float_)),
        "uspecial": lift(ready, sink, sunk), "uspecial_air": lift(float_, mod(sink, hip=(-0.04, 0, 0.0), **off), mod(sunk, hip=(-0.04, 0, -0.04), **off)),
        "uspecial_throw": cue(48, (0, clasp), (4, clasp), (9, haul), (14, knees), (17, planted), (18, planted), (21, kick), (25, kicked), (36, float_), (48, float_)),
        "dspecial": dive(ready, gather, flat, plough, ready), "dspecial_air": dive(float_, tuck, steep, mod(float_, hips=(-10, 10, 0), foot_R=(0.50, 0.08, 0.60), wing=wing(84)), float_),
        "dspecial_land": cue(34, (0, impact), (2, impact), (6, flared), (13, flared), (22, mod(crouched, wing=wing(50))), (34, ready)),
    }
