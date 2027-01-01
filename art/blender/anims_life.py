"""What everybody does while nobody hits him: a gesture of his own when he has stood around for a while and while the match counts down ("antic"),
and what he does when he has won ("win"). Both begin and end in his stance, so the game can go into them and out of them at any time."""
import math

from follow import ease
from rig import flow, tween


def gestures(t):
    """t is everything anims.py knows about this character. Returns his clips."""
    return {"Flak": flak, "Halvard": halvard, "Talon": talon, "Yuzu": yuzu, "Bruno": bruno, "Trotter": trotter, "Magnus": magnus}[t.name](t, t.mod, t.cue, t.idle0)


def lift(mod, base, up, **kw):
    """The same pose this much higher, feet and all."""
    h, a, b = base["hip"], base["foot.L"], base["foot.R"]
    return mod(base, **{"hip": (h[0], h[1], h[2] + up), "foot_L": (a[0], a[1], a[2] + up), "foot_R": (b[0], b[1], b[2] + up), **kw})


def flak(t, mod, cue, idle0):
    # Two hops on the balls of his feet, a thumb across the nose, and then the open hand: come on.
    x = idle0["hip"]
    dip = mod(idle0, hip=(x[0], 0, x[2] - 0.08), spine=(0, -12, 0))
    hop = lift(mod, idle0, 0.13, hip=(x[0], 0, x[2] + 0.20), toe_L=26, toe_R=30, hand_L=(0.92, 0.02, 0.22))
    nose = mod(idle0, hip=(x[0] - 0.03, 0, x[2] + 0.06), hips=(-6, -44, 0), spine=(-10, 6, 0), head=(-6, 6, 8), hand_R=(0.94, -0.36, 0.10), arm_R=1.12, pole_R=(-0.1, 1, -0.7), hand_L=(0.70, 0.10, -0.30))
    wiped = mod(nose, head=(-10, -12, -8), hand_R=(0.98, 0.04, 0.30))
    flicked = mod(idle0, hip=(x[0], 0, x[2] + 0.03), spine=(-2, -10, 0), head=(4, -6, 0), hand_R=(0.50, 0.30, -0.10), hand_L=(0.90, 0.02, 0.02), point_L=(1.0, 0, 0.10), thumb_L=(0.1, 1, 0.2))
    come = mod(flicked, hand_L=(0.86, 0.02, 0.05), point_L=(0.15, 0, 1.0), head=(-2, -6, 4))
    return {
        "antic": cue(100, (0, idle0), (6, dip), (12, hop), (18, dip), (24, hop), (30, dip), (42, nose), (47, nose), (53, wiped), (62, flicked), (67, flicked), (71, come), (76, flicked), (80, come), (86, flicked), (100, idle0)),
        # Straight up with the fist, and then the salute of somebody who has landed worse planes than this one.
        "win": _win_flak(t, mod, cue, idle0),
    }


def _win_flak(t, mod, cue, idle0):
    stand = mod(idle0, hip=(0, 0, -0.06), hips=(0, -24, 0), spine=(-4, 0, 0), head=(0, 0, 0), foot_L=(0.16, 0.14, 0), leg_L=1, foot_R=(-0.16, 0.16, 0), turn_R=20, knee_L=(1, 0.25, 0), knee_R=(1, 0.4, 0), hand_L=(0.16, 0.40, -0.72), pole_L=(-0.6, 0.8, 0), point_L=(0, 0, 0), thumb_L=(0, 0, 0))
    squat = mod(stand, hip=(-0.04, 0, -0.44), hips=(24, -24, 0), spine=(24, 0, 0), hand_L=(-0.40, 0.44, -0.50), hand_R=(0.10, 0.40, -0.70))
    up = {"hand_L": (-0.10, 0.60, -0.50), "hand_R": (0.46, 0.34, 1.0), "arm_R": 1.2, "pole_R": (0.3, 1, 0)}
    leap = mod(stand, hip=(0.02, 0, 0.42), hips=(-8, -34, 0), spine=(-12, 10, 0), head=(-16, 0, 0), foot_L=(0.26, 0.10, 0.86), foot_R=(-0.20, 0.12, 0.44), toe_L=20, toe_R=60, tail=(-20, 0, 0), **up)
    top = mod(leap, hip=(0.02, 0, 0.60), foot_L=(0.30, 0.10, 1.10), foot_R=(-0.24, 0.12, 0.66))
    caught = mod(stand, hip=(0, 0, -0.34), hips=(14, -24, 0), spine=(18, 0, 0), hand_R=(0.30, 0.50, -0.10), hand_L=(0.20, 0.60, -0.30))
    # Everybody who wins turns to those who are watching.
    proud = mod(stand, hip=(0, 0, 0.0), hips=(0, -52, 0), spine=(-8, 0, 0), head=(-4, -34, 0), foot_L=(0.14, 0.16, 0), foot_R=(-0.12, 0.18, 0), turn_R=44, turn_L=20, hand_L=(-0.02, 0.44, -0.66), pole_L=(-0.4, 1, 0.2))
    salute = mod(proud, hand_R=(0.40, 0.44, 0.46), arm_R=1.06, pole_R=(0.0, 1, 0.1), point_R=(0.35, -0.75, 0.55), thumb_R=(0, -0.4, -0.9))
    off = mod(proud, hand_R=(0.80, 0.40, 0.56), arm_R=1.12, pole_R=(0.1, 1, -0.4), point_R=(0.70, 0.0, 0.70), head=(-8, -34, 9), hip=(0.04, 0, 0.0))
    return cue(120, (0, idle0), (8, squat), (13, leap), (18, top), (23, leap), (28, caught), (40, proud), (48, salute), (72, mod(salute, spine=(-10, 0, 0))), (78, off), (94, off), (120, idle0))


def halvard(t, mod, cue, idle0):
    # Nothing is happening, so he sees to his tie.
    at_tie = mod(idle0, hip=(-0.03, 0, -0.10), spine=(-6, -16, 0), head=(-8, -4, 0), hand_L=(0.46, -0.30, -0.10), pole_L=(-0.1, 0.9, -0.8), thumb_L=(-0.2, 0, 1))
    left = mod(at_tie, head=(-12, -8, 9), hand_L=(0.46, -0.24, -0.12))
    right = mod(at_tie, head=(-12, 6, -9), hand_L=(0.46, -0.35, -0.10))
    down = mod(idle0, hip=(-0.02, 0, -0.12), spine=(-8, -20, 0), head=(6, -2, 0), hand_L=(0.10, 0.50, -0.70))
    # Shoulders back, a look over the glasses, and the arm falls behind him again.
    settled = mod(idle0, spine=(-9, -24, 0), head=(9, -2, 0), hand_L=(-0.10, 0.42, -0.78))
    # The blade up before his face, then out and down to the side, and it stays there.
    raised = mod(idle0, hip=(-0.02, 0, -0.06), hips=(0, 4, 0), spine=(-4, -10, 0), head=(0, 0, 0), foot_L=(-0.20, 0.16, 0), foot_R=(0.16, 0.12, 0), hand_R=(0.74, 0.04, 0.0), arm_R=1.18, pole_R=(0.1, 0.4, -1))
    out = mod(raised, hip=(-0.02, 0, -0.10), hips=(0, -8, 0), spine=(-2, -30, 0), hand_R=(0.34, 0.90, 0.10), arm_R=1.08, pole_R=(-0.3, 0.5, -0.8))
    low = mod(raised, hip=(-0.02, 0, -0.08), hips=(0, -6, 0), spine=(-6, -24, 0), head=(2, 2, 0), hand_R=(0.12, 0.66, -0.72), arm_R=1.0, pole_R=(-0.8, 0.6, 0), hand_L=(-0.16, 0.38, -0.80))
    tie = mod(low, spine=(-9, -20, 0), head=(-8, 4, 5), hand_L=(0.46, -0.30, -0.10), pole_L=(-0.1, 0.9, -0.8), thumb_L=(-0.2, 0, 1))
    done = mod(low, spine=(-10, -24, 0), head=(8, 4, 0), hand_L=(-0.06, 0.44, -0.76))
    return {
        "antic": cue(100, (0, idle0), (18, at_tie), (24, at_tie), (34, left), (44, right), (52, at_tie), (66, down), (74, settled), (84, settled), (100, idle0)),
        "win": cue(120, (0, idle0), (14, raised), (28, mod(raised, hip=(-0.02, 0, -0.04), spine=(-7, -10, 0))), (36, out), (44, low), (54, low), (66, tie), (73, mod(tie, head=(-10, -4, -6), hand_L=(0.46, -0.35, -0.10))), (80, tie), (90, done), (104, done), (120, idle0)),
    }


def talon(t, mod, cue, idle0):
    # Pulls the cap straight, then the coat, and shakes out his wings.
    cap = mod(idle0, spine=(-4, 2, 0), head=(8, 0, 0), hand_R=(0.52, -0.08, 0.60), arm_R=1.06, pole_R=(0.1, 1, -0.1))
    tug = mod(cap, head=(15, 0, 0), hand_R=(0.54, -0.08, 0.52))
    coat = mod(idle0, spine=(-6, 6, 0), head=(-2, -2, 0), hand_L=(0.56, -0.06, -0.36), hand_R=(0.56, -0.06, -0.36), pole_L=(-0.4, 1, -0.2), pole_R=(-0.4, 1, -0.2))
    straight = mod(coat, hip=(0, 0, -0.03), spine=(-10, 6, 0), head=(-6, -2, 0), hand_L=(0.50, 0.0, -0.56), hand_R=(0.50, 0.0, -0.56))
    open_ = mod(idle0, hip=(0, 0, -0.02), spine=(-9, 6, 0), head=(-4, -4, 0), hand_L=(0.10, 0.60, -0.60), hand_R=(0.06, 0.62, -0.62), wing=(0, 0, 58))
    shake = mod(open_, wing=(0, 0, 34))
    # Fists on his hips, chest out, both wings as wide as they go.
    gather = mod(idle0, hip=(0, 0, -0.22), hips=(10, -16, 0), spine=(18, 6, 0), head=(10, -4, 0), hand_L=(0.46, 0.10, -0.50), hand_R=(0.44, 0.10, -0.52), wing=(0, 0, 0))
    grand = mod(idle0, hip=(0, 0, 0.0), hips=(-4, -52, 0), spine=(-12, 0, 0), head=(-10, -26, 0), foot_L=(0.18, 0.26, 0), foot_R=(-0.12, 0.26, 0), turn_L=20, turn_R=44, hand_L=(0.02, 0.50, -0.58), hand_R=(-0.02, 0.50, -0.58), pole_L=(-0.4, 1, 0.1), pole_R=(-0.4, 1, 0.1), wing=(0, 0, 84))
    beat = mod(grand, wing=(0, 0, 60), spine=(-9, 6, 0))
    return {
        "antic": cue(100, (0, idle0), (14, cap), (20, tug), (27, tug), (38, coat), (46, straight), (54, straight), (64, open_), (69, shake), (74, open_), (79, shake), (84, mod(open_, wing=(0, 0, 48))), (100, idle0)),
        "win": cue(120, (0, idle0), (12, gather), (22, grand), (34, beat), (46, grand), (60, beat), (74, grand), (96, mod(grand, wing=(0, 0, 72), head=(-6, -50, 0))), (120, idle0)),
    }


def yuzu(t, mod, cue, idle0):
    # Cracks his neck on one side and the other, turns the claws in front of him once, and is gone into his stance again.
    x = idle0["hip"]
    left = mod(idle0, hip=(x[0], 0, x[2] + 0.08), hips=(6, -40, 0), spine=(4, -4, 0), head=(2, -4, 24), hand_L=(0.44, 0.24, -0.56), thumb_L=(0, 0, 0), hand_R=(-0.40, 0.44, -0.60))
    right = mod(left, head=(2, 4, -24))
    shown = mod(idle0, hip=(x[0], 0, x[2] + 0.04), hips=(8, -20, 0), spine=(6, 16, 0), head=(8, 6, 0), hand_L=(0.30, 0.34, -0.66), thumb_L=(0, 0, 0), hand_R=(0.66, 0.12, 0.10), arm_R=1.04, pole_R=(-0.2, 0.8, -0.8), thumb_R=(-0.2, 0.3, 1))
    turned = mod(shown, hand_R=(0.70, 0.10, 0.14), thumb_R=(0, -1, 0.1))
    cut = mod(idle0, hip=(x[0] + 0.06, 0, x[2] - 0.06), hips=(16, -30, 0), spine=(16, 6, 0), hand_L=(0.50, 0.26, -0.40), thumb_L=(0, 0, 0), hand_R=(0.56, 0.60, -0.50), thumb_R=(0, 0.2, 1))
    # Over his head once, down low, and two fingers' worth of silence.
    squat = mod(idle0, hip=(x[0], 0, x[2] - 0.22), hips=(26, -30, 0), spine=(24, 0, 0), hand_L=(-0.30, 0.50, -0.60), thumb_L=(0, 0, 0), hand_R=(-0.40, 0.50, -0.60))
    crouched = mod(idle0, hip=(-0.04, 0, -0.46), hips=(16, -52, 0), spine=(10, 0, 0), head=(2, -24, 0), foot_L=(0.50, 0.20, 0), foot_R=(-0.48, 0.24, 0), turn_R=30, hand_L=(0.84, -0.22, -0.16), arm_L=1.08, pole_L=(-0.2, 1, -0.6), point_L=(0.05, -0.05, 1.0), thumb_L=(-1, 0, 0), hand_R=(-0.40, 0.56, 0.56))
    held = mod(crouched, hip=(-0.04, 0, -0.42), spine=(6, 0, 0), head=(0, -24, 0))
    nod = mod(crouched, hip=(-0.04, 0, -0.36), hips=(24, -52, 0), spine=(18, 0, 0), head=(24, -20, 0), hand_L=(0.86, -0.22, -0.30))

    def flip(n):
        u = (n - 8) / 20
        a, shape = ease(u), math.sin(math.pi * u) ** 0.7
        p = tween(mod(squat if u < 0.5 else crouched, head_follows=1, point_L=(0, 0, 0)), {**t.tuck, "aim.L": 1, "aim.R": 1, "hand.L": (0.50, 0.10, -0.50), "hand.R": (0.36, 0.40, -0.56)}, shape)
        p["hip"] = (p["hip"][0], 0, p["hip"][2] + 0.95 * math.sin(math.pi * u))
        p["hips"] = (p["hips"][0] + 360 * a, p["hips"][1], 0)
        # His feet are the floor's until he has left it.
        p["feet_follow"] = ease(min(1, 6 * u)) * ease(min(1, 6 * (1 - u)))
        return p
    before = flow((0, idle0), (1, squat))
    after = flow((0, mod(crouched, hip=(-0.04, 0, -0.52), point_L=(0, 0, 0))), (8 / 92, crouched), (30 / 92, held), (46 / 92, held), (58 / 92, nod), (66 / 92, nod), (76 / 92, held), (1, idle0))

    def win(u):
        n = 120 * u
        return before(n / 8) if n < 8 else flip(n) if n < 28 else after((n - 28) / 92)
    return {
        "antic": cue(100, (0, idle0), (14, left), (24, left), (34, right), (44, right), (56, shown), (62, turned), (70, turned), (76, shown), (82, cut), (100, idle0)),
        "win": (120, win, 1),
    }


def bruno(t, mod, cue, idle0):
    # Rolls his head from one shoulder to the other, and lets them hear what they are about to run into.
    loose = mod(idle0, hip=(-0.02, 0, -0.12), hips=(4, -26, 0), spine=(6, 0, 0), head=(4, 0, 22), hand_L=(0.44, 0.56, -0.62), hand_R=(0.34, 0.60, -0.64), point_L=(0, 0, 0), point_R=(0, 0, 0), thumb_L=(0, 0, 0), thumb_R=(0, 0, 0), fist_L=1, fist_R=1)
    other = mod(loose, head=(4, 0, -22))
    out = {"pole_L": (-0.2, 1, 0.0), "pole_R": (-0.2, 1, 0.0)}
    drum_l = mod(loose, hip=(0, 0, -0.10), hips=(-2, -20, 0), spine=(-6, 6, 0), head=(-6, 0, 0), hand_L=(0.52, -0.02, -0.26), hand_R=(0.62, 0.44, -0.10), **out)
    drum_r = mod(drum_l, spine=(-6, -6, 0), hand_L=(0.62, 0.44, -0.10), hand_R=(0.52, -0.02, -0.26))
    shout = mod(loose, hip=(0.02, 0, -0.06), hips=(-6, -22, 0), spine=(-12, 0, 0), head=(-14, 0, 0), hand_L=(0.30, 0.86, -0.10), hand_R=(0.24, 0.90, -0.14))
    # Both arms up, once more with everything he has, and round to those at the back.
    ready = idle0
    load = mod(ready, aim_L=0, aim_R=0, point_L=(0, 0, 0), point_R=(0, 0, 0), thumb_L=(0, 0, 0), thumb_R=(0, 0, 0), hip=(-0.02, 0, -0.16), hips=(14, 0, 0), spine=(20, 0, 0), head=(-4, 0, 0), hand_L=(0.42, 0.10, -0.42), hand_R=(0.42, 0.10, -0.42), foot_L=(0.10, 0.30, 0), foot_R=(-0.06, 0.32, 0), fist_L=1, fist_R=1)
    flex = mod(load, hip=(0.02, 0, 0.0), hips=(-6, 0, 0), spine=(-12, 0, 0), head=(-4, 0, 0), hand_L=(0.10, 0.62, 0.66), hand_R=(0.10, 0.62, 0.66), pole_L=(0, 1, -0.3), pole_R=(0, 1, -0.3))
    more = mod(flex, hip=(0.02, 0, 0.03), hips=(-6, -26, 0), spine=(-17, -10, 0), head=(4, -10, 0), hand_L=(0.06, 0.52, 0.62), hand_R=(0.06, 0.52, 0.62))
    side = mod(more, hips=(-6, -62, 0), spine=(-13, -4, 0), head=(0, -42, 0), turn_L=20, turn_R=40)
    return {
        "antic": cue(100, (0, idle0), (14, loose), (24, loose), (36, other), (44, other), (52, drum_r), (57, drum_l), (62, drum_r), (67, drum_l), (72, drum_r), (80, shout), (88, shout), (100, idle0)),
        "win": cue(120, (0, ready), (10, load), (20, flex), (30, mod(flex, hip=(0, 0, -0.05), spine=(-8, 0, 0))), (40, more), (58, more), (70, side), (92, side), (100, flex), (120, ready)),
    }


def trotter(t, mod, cue, idle0):
    # Rubs the sole of one shoe clean on the floor, looks down whether it is, and pounds his shoulder with a fist: fit as a fiddle.
    x = idle0["hip"]
    scuff = mod(idle0, hip=(-0.08, 0, -0.10), hips=(6, -34, 0), spine=(10, 0, 0), head=(24, 0, 6), hand_L=(0.24, 0.70, -0.56), hand_R=(0.10, 0.74, -0.60), thumb_L=(0, 0, 0), thumb_R=(0, 0, 0), foot_L=(0.54, 0.18, 0.05), toe_L=-14, fist_L=0.6, fist_R=0.6)
    back = mod(scuff, hip=(-0.05, 0, -0.12), foot_L=(0.16, 0.18, 0.03), toe_L=10)
    roll = mod(idle0, hip=(0, 0, -0.10), hips=(0, -30, 0), spine=(-4, 0, 0), head=(2, 0, 16), hand_L=(0.20, 0.62, -0.66), hand_R=(0.24, 0.60, -0.62), thumb_L=(0, 0, 0), thumb_R=(0, 0, 0))
    thump = mod(roll, hip=(0, 0, -0.08), spine=(-8, 8, 0), head=(-4, 0, -8), hand_L=(0.52, -0.18, 0.0), pole_L=(0.0, 1.0, -0.5), arm_L=1.15, hand_R=(0.10, 0.60, -0.70))
    off = mod(thump, spine=(-4, 0, 0), head=(-2, 0, -4), hand_L=(0.78, 0.10, 0.10))
    # Dusts off his hands, one jump for joy with both fists in the air, and then a thumb for the patient: you will live.
    stand = mod(idle0, hip=(0, 0, -0.05), hips=(0, -44, 0), spine=(-2, 0, 0), head=(0, -20, 0), foot_L=(0.18, 0.18, 0), foot_R=(-0.18, 0.20, 0), fist_L=0, fist_R=0, thumb_L=(-0.4, 0.2, 1), thumb_R=(-0.4, 0.2, 1))
    clap = {"pole_L": (-0.3, 1, -0.3), "pole_R": (-0.3, 1, -0.3)}
    dust1 = mod(stand, hand_L=(0.86, 0.02, 0.06), hand_R=(0.86, 0.04, -0.12), **clap)
    dust2 = mod(stand, hand_L=(0.86, 0.02, -0.12), hand_R=(0.86, 0.04, 0.06), head=(0, -20, 5), **clap)
    squat = mod(stand, hip=(-0.04, 0, -0.44), hips=(18, -44, 0), spine=(18, 0, 0), hand_L=(-0.20, 0.80, -0.50), hand_R=(-0.20, 0.80, -0.50), fist_L=1, fist_R=1, thumb_L=(0, 0, 0), thumb_R=(0, 0, 0))
    joy = mod(squat, hip=(0, 0, 0.56), hips=(-6, -50, 0), spine=(-10, 0, 0), head=(-8, -16, 0), hand_L=(0.10, 0.84, 0.90), hand_R=(0.10, 0.84, 0.90), arm_L=1.4, arm_R=1.4, foot_L=(0.24, 0.34, 0.72), foot_R=(-0.24, 0.34, 0.72), toe_L=40, toe_R=50)
    thumb = mod(stand, hip=(0.04, 0, -0.10), hips=(4, -52, 0), spine=(2, 10, 4), head=(2, -24, 8), hand_R=(0.96, 0.10, 0.10), arm_R=1.24, thumb_R=(-0.1, 0, 1), fist_R=1, hand_L=(-0.10, 0.62, -0.50), thumb_L=(0, 0, 0), fist_L=1, foot_L=(0.36, 0.20, 0), foot_R=(-0.30, 0.22, 0))
    return {
        "antic": cue(100, (0, idle0), (10, scuff), (17, back), (24, scuff), (31, back), (38, scuff), (50, roll), (58, mod(roll, head=(2, 0, -16))), (65, off), (69, thump), (74, off), (78, thump), (86, thump), (100, idle0)),
        "win": cue(120, (0, idle0), (10, dust1), (15, dust2), (20, dust1), (25, dust2), (33, squat), (42, joy), (51, squat), (56, mod(squat, hip=(-0.02, 0, -0.30))), (68, thumb), (76, mod(thumb, arm_R=1.34, hip=(0.08, 0, -0.12))), (104, thumb), (120, idle0)),
    }


def magnus(t, mod, cue, idle0):
    # A hand through the moustache, first one side and then the other, and a finger to the brim of his hat.
    tall = mod(idle0, hip=(-0.02, 0, -0.06), hips=(0, -34, 0), spine=(-9, 0, 0), head=(2, -4, 0), point_L=(0, 0, 0), thumb_L=(-0.2, -0.5, 0.8))
    curl = mod(tall, hand_L=(0.86, -0.34, 0.22), pole_L=(-0.1, 1, -0.5), head=(0, -4, 7))
    curled = mod(curl, hand_L=(0.90, 0.10, 0.36), head=(-4, -6, -5))
    brim = mod(tall, hand_L=(0.62, 0.04, 0.96), arm_L=1.24, pole_L=(0.0, 1, 0), head=(8, -6, 6))
    tipped = mod(brim, hand_L=(0.86, 0.14, 0.86), head=(16, -6, 4), spine=(-2, 0, 0))
    # Thank you, thank you: a bow as deep as he is big, and then a roar for those at the back.
    stand = mod(idle0, hip=(0, 0, -0.05), hips=(0, -46, 0), spine=(-6, 0, 0), head=(2, -14, 0), aim_L=0, point_L=(0, 0, 0), thumb_L=(0, 0, 0), foot_L=(0.24, 0.18, 0), foot_R=(-0.22, 0.22, 0), hand_L=(0.20, 0.50, -0.70))
    wide = mod(stand, spine=(-10, 0, 0), hand_L=(0.10, 0.96, 0.10), hand_R=(0.0, 0.96, 0.06), arm_L=1.1, arm_R=1.1)
    bow = mod(stand, hip=(-0.20, 0, -0.16), hips=(34, -46, 0), spine=(34, 0, 0), head=(24, -10, 0), hand_L=(0.52, -0.10, -0.34), pole_L=(-0.2, 1, 0), hand_R=(-0.50, 0.86, 0.10), foot_L=(0.44, 0.18, 0), toe_L=-10, foot_R=(-0.24, 0.24, 0))
    chest = mod(stand, hip=(-0.04, 0, -0.08), spine=(-16, 0, 0), head=(-10, -14, 0), hand_L=(-0.20, 0.84, -0.20), hand_R=(-0.24, 0.84, -0.24), fist_L=1)
    roar = mod(stand, tilt=4, hip=(0.06, 0, -0.14), hips=(0, -46, 0), spine=(-10, 0, 0), head=(-14, -14, 0), hand_L=(0.16, 0.86, 0.72), hand_R=(0.06, 0.90, 0.66), arm_L=1.2, arm_R=1.2, foot_L=(0.36, 0.24, 0), foot_R=(-0.34, 0.26, 0), fist_L=0)
    return {
        "antic": cue(110, (0, idle0), (12, tall), (22, curl), (31, curled), (38, mod(curl, head=(0, -4, -6))), (47, curled), (62, brim), (70, tipped), (80, tipped), (92, tall), (110, idle0)),
        "win": cue(130, (0, idle0), (12, wide), (24, wide), (40, bow), (56, bow), (72, chest), (82, mod(chest, spine=(-20, 0, 0))), (89, roar), (100, mod(roar, tilt=7, spine=(-12, 0, 0))), (112, roar), (130, idle0)),
    }
