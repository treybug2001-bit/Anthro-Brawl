"""Dr. Trotter's special moves. Times are the exact frames in data/moves/trotter.json.

A capsule for everybody, a clean sheet, one good uppercut, and the doctor himself as a spinning top. The capsule and
the sheet are not in here: the game puts them in his right hand (view/gear.gd). b holds the shared poses and helpers of
anims.clips(), t those of anims_trotter.attacks()."""
import math
from rig import flow, tween
from follow import ease             # this one stops at 0 and at 1


def specials(b, t):
    mod, ready, crouched, drop, cue, arm, both, leg = b.mod, t.ready, t.crouched, t.drop, t.cue, t.arm, t.both, t.leg
    fists, open_, HOME = t.fists, t.open_, t.HOME

    def written(total, f):
        return (total, lambda u: {**f(u * total), "neck_limit": 1}, 1)

    def hung(pose, up=0.30, **kw):
        """The same thing in the air: everything above his belt stays, and the feet hang."""
        return mod(pose, hip=(pose["hip"][0] * 0.4, 0, 0.06), foot_L=(0.34, 0.16, 0.16 + up), foot_R=(-0.28, 0.20, 0.06 + up), toe_L=24, toe_R=50, turn_L=0, turn_R=0, **kw)

    # --- Megavitamins ---
    # Out of the coat pocket, a look at it between two fingers, back behind his ear, and away with a snap of the wrist: twice a day, after meals.
    pocket = mod(ready, hip=(-0.04, 0, -0.18), hips=(6, -50, 0), spine=(8, -12, 0), head=(6, 0, 0), hand_R=(0.20, 0.42, -0.72), pole_R=(-0.8, 0.8, 0), thumb_R=(0, 0, 0), hand_L=(0.80, 0.24, 0.0), fist_R=0.7)
    behind = {**mod(ready, tilt=-6, hip=(-0.20, 0, -0.20), hips=(-2, -70, 0), spine=(-4, -30, 0), head=(4, 0, 0), hand_L=(0.92, 0.06, 0.14), aim_L=1, arm_L=1.12, foot_L=(0.44, 0.18, 0.16), toe_L=-10, foot_R=(-0.42, 0.26, 0), fist_L=0.4, fist_R=0.7), **arm("R", 236, 1.24, 0.36, (-0.4, 0.9, 0.4))}
    toss = {**mod(ready, tilt=10, hip=(0.30, 0, -0.26), hips=(6, 26, 0), spine=(8, 26, 0), head=(4, -4, 0), hand_L=(-0.40, 0.84, 0.10), foot_L=(0.74, 0.18, 0), foot_R=(-0.52, 0.24, 0.16), toe_R=46, fist_L=0.6, fist_R=0), **arm("R", 98, 1.60, 0.02), "point.R": (1, 0, 0.2), "thumb.R": (0, 0.6, 1)}
    tossed = {**mod(toss, tilt=12, hip=(0.34, 0, -0.30), hips=(12, 36, 0), spine=(12, 28, 0)), **arm("R", 66, 1.44, -0.10), "point.R": (0.8, 0, -0.5)}
    pleased = mod(ready, hip=(0.12, 0, -0.18), hips=(4, 0, 0), spine=(2, 6, 0), head=(0, -20, 6), hand_L=(0.20, 0.78, -0.40), hand_R=(0.62, 0.46, -0.10), foot_L=(0.58, 0.20, 0), fist_L=0.6, fist_R=0.3)

    def pill(first, on):
        return cue(44, (0, first), (5, on(pocket)), (11, on(behind)), (13, on(mod(behind, arm_R=1.32))), (16, on(toss)), (20, on(tossed)), (30, on(pleased)), (44, first))

    # --- Super Sheet ---
    # Whips it out from behind him low, up and all the way across like a bullfighter, and lets it settle.
    def sweep(degrees, size, out, yaw, **kw):
        return {**mod(ready, hips=(kw.pop("lean", 2), yaw, 0), **kw), **arm("R", degrees, size, out, (-0.2, 0.9, -0.4)), "thumb.R": (0, 0.3, 1), "fist.R": 1}
    fetch = sweep(-64, 1.06, 0.34, -76, hip=(-0.18, 0, -0.34), lean=14, spine=(16, -26, 0), head=(4, 0, 0), hand_L=(0.84, 0.10, 0.10), foot_L=(0.34, 0.20, 0.06), foot_R=(-0.42, 0.26, 0))
    whip = sweep(70, 1.66, 0.10, 6, hip=(0.24, 0, -0.30), lean=6, spine=(6, 18, 0), head=(4, 0, 0), hand_L=(-0.20, 0.86, 0.10), foot_L=(0.76, 0.20, 0), foot_R=(-0.52, 0.24, 0.14), toe_R=40)
    lifted = sweep(112, 1.62, 0.0, 26, hip=(0.24, 0, -0.18), lean=-4, spine=(-2, 26, 0), head=(2, 0, 0), hand_L=(-0.46, 0.80, 0.06), foot_L=(0.76, 0.20, 0), foot_R=(-0.48, 0.24, 0.16), toe_R=44)
    across = sweep(128, 1.40, -0.34, 44, hip=(0.18, 0, -0.16), lean=-6, spine=(-4, 28, 0), head=(2, -10, 0), hand_L=(-0.50, 0.78, -0.10), foot_L=(0.70, 0.20, 0), foot_R=(-0.44, 0.24, 0.08), toe_R=26)
    bow = sweep(60, 1.06, 0.10, 10, hip=(0.10, 0, -0.20), lean=14, spine=(12, 10, 0), head=(6, -14, 0), hand_L=(-0.20, 0.66, -0.40), foot_L=(0.58, 0.20, 0), foot_R=(-0.42, 0.24, 0))

    def sheet(first, on):
        return cue(38, (0, first), (6, on(fetch)), (9, on(mod(fetch, hip=(-0.20, 0, -0.36)))), (12, on(whip)), (16, on(lifted)), (21, on(across)), (28, on(bow)), (38, first))

    # --- Super Jump Punch ---
    # Down for two frames, and then he is nothing but a fist with a doctor hanging from it.
    load = {**mod(crouched, hip=(-0.02, 0, -0.60), hips=(16, -80, 0), spine=(18, -22, 0), head=(-4, 0, 0), hand_L=(0.70, 0.36, 0.10), **fists), **t.beside("R", -24, -80, 0.96, 0.70)}
    load_air = mod(load, hip=(0, 0, 0.04), foot_L=(0.44, 0.16, 0.70), foot_R=(0.10, 0.18, 0.62), toe_L=20, toe_R=40)

    def soar(yaw, size, **kw):
        up = mod(drop, hip=(0, 0, 0.18), hips=(-6, yaw, 0), spine=(-8, 10, 0), head=(-10, 0, 0), hand_L=(-0.20, 0.72, -0.66), foot_L=(0.36, 0.10, 0.80), foot_R=(-0.16, 0.14, -0.04), toe_L=22, toe_R=72, leg_R=1.10, **fists)
        return {**mod(up, **kw), **t.beside("R", 174, yaw, size, 0.42, (0.2, 1, 0)), "thumb.R": (-1, 0, 0.2), "big.R": 1.2}
    burst = {**soar(-10, 1.66), **t.beside("R", 120, -10, 1.66, 0.20, (0.2, 0.9, -0.2)), "thumb.R": (-0.3, 0.2, 1)}
    top = soar(28, 2.0)
    held_ = soar(40, 1.90, foot_L=(0.32, 0.12, 0.62), foot_R=(-0.20, 0.14, 0.06))
    last = soar(56, 2.04, spine=(-14, 14, 0), foot_L=(0.24, 0.12, 0.40), foot_R=(-0.26, 0.14, 0.16), toe_L=44)
    slack = mod(drop, hips=(4, 20, 0), hand_R=(0.20, 0.80, 0.70), arm_R=1.25, hand_L=(0.10, 0.94, 0.10))

    def punch(first, wound):
        return cue(44, (0, first), (2, wound), (4, burst), (7, top), (13, held_), (17, last), (22, mod(last, arm_R=1.70)), (32, slack), (44, drop))

    # --- Tornado ---
    # Arms out and round, seven times, faster and faster. Then he stops dead with everything he has stretched out, and the floor goes on without him.
    TURNS = 7

    def about(n):
        """How far round he is. A little more than a turn in five frames at its fastest."""
        u = max(0.0, min(1.0, (n - 5) / 35))
        slow = 0.24
        return HOME + 360 * TURNS * (u * u / (2 * slow) if u < slow else u - slow / 2) / (1 - slow / 2)

    def top_(n, floor):
        """Upright and round. The arms lag behind him as far as they can, and the shoes patter."""
        y = about(n)
        out_ = ease((n - 5) / 6)
        s = math.sin(math.radians(y))
        step = max(0.0, math.sin(math.radians(y * 2))) * 0.10
        p = mod(ready, hips=(0, y, 0), spine=(0, 0, 0), head=(2, 0, 0), head_follows=1, feet_turn=1, turn_L=0, turn_R=0, hip=(0, 0, -0.20 + 0.03 * s), hand_L=(-0.22, 1.0, 0.10 + 0.06 * s), hand_R=(-0.22, 1.0, 0.10 - 0.06 * s), arm_L=1.0 + 0.58 * out_, arm_R=1.0 + 0.58 * out_,
                foot_L=(0.10, 0.20, step), foot_R=(-0.10, 0.20, 0.10 - step), toe_L=12, toe_R=12, thumb_L=(0, 0, 1), thumb_R=(0, 0, 1), **fists)
        if not floor:
            p.update({"hip": (0, 0, 0.10), "feet_turn": 0, "feet_follow": 1, "foot.L": (0.10, 0.10, 0.34), "foot.R": (-0.10, 0.10, 0.26), "toe.L": 56, "toe.R": 60})
        return p
    END = HOME + 360 * TURNS
    star = mod(ready, hip=(0.02, 0, 0.02), hips=(-4, END - 20, 0), spine=(-12, 0, 0), head=(2, 0, 0), head_follows=0.5, feet_turn=1, turn_L=0, turn_R=0, hand_L=(0.0, 1.0, 0.36), hand_R=(0.0, 1.0, 0.36), arm_L=1.86, arm_R=1.86, foot_L=(0.10, 0.62, 0), foot_R=(-0.10, 0.62, 0), leg_L=1.10, leg_R=1.10, **open_, big_L=1.25, big_R=1.25)
    star_air = mod(star, hip=(0.02, 0, 0.16), feet_turn=0, feet_follow=1, foot_L=(0.10, 0.62, 0.16), foot_R=(-0.10, 0.62, 0.16), toe_L=30, toe_R=30)
    sway1 = mod(ready, hip=(0.04, 0, -0.26), hips=(8, END + 10, 9), spine=(10, 0, -10), head=(6, -6, 14), hand_L=(0.40, 0.92, 0.04), hand_R=(0.0, 0.96, 0.14), foot_L=(0.40, 0.26, 0), foot_R=(-0.36, 0.28, 0), turn_L=0, turn_R=0, **open_)
    sway2 = mod(sway1, hip=(-0.04, 0, -0.24), hips=(4, END - 6, -9), spine=(4, 0, 10), head=(4, -10, -14), hand_L=(0.20, 0.96, 0.16), hand_R=(0.30, 0.94, 0.0), foot_R=(-0.42, 0.28, 0))
    flop1 = mod(drop, hips=(10, END + 6, 8), spine=(12, 0, -8), head=(6, -6, 12), hand_L=(0.30, 0.94, 0.30), hand_R=(0.0, 0.96, 0.34), **open_)
    flop2 = mod(flop1, hips=(6, END, -8), spine=(8, 0, 8), head=(6, -10, -12), foot_L=(0.24, 0.18, 0.36), foot_R=(-0.20, 0.22, 0.40))

    def tornado(first, wound, floor, spread, woozy1, woozy2, last_):
        end = {**last_, "hips": (last_["hips"][0], last_["hips"][1] + 360 * TURNS, last_["hips"][2])}
        after = flow((0, spread), (2 / 34, mod(spread, arm_L=1.76, arm_R=1.76)), (12 / 34, woozy1), (22 / 34, woozy2), (1, end))

        def f(n):
            if n < 5:
                return tween(first, wound, ease(n / 4))
            if n < 11:
                return tween(mod(wound, hips=(wound["hips"][0], about(n), 0)), top_(n, floor), ease((n - 5) / 5))
            if n <= 38:
                return top_(n, floor)
            if n < 40:
                return tween(top_(38, floor), spread, ease((n - 38) / 2))
            return after((n - 40) / 34)
        return f
    wound = mod(crouched, hip=(-0.02, 0, -0.50), hips=(16, HOME - 26, 0), spine=(16, -20, 0), hand_L=(0.66, 0.10, -0.20), hand_R=(0.10, 0.90, -0.10), **fists)
    wound_air = mod(wound, hip=(0, 0, 0.06), foot_L=(0.34, 0.16, 0.56), foot_R=(0.10, 0.18, 0.50), toe_L=24, toe_R=36)
    same = lambda p: p
    return {
        "nspecial": pill(ready, same), "nspecial_air": pill(drop, hung),
        "sspecial": sheet(ready, same), "sspecial_air": sheet(drop, hung),
        "uspecial": punch(ready, load), "uspecial_air": punch(drop, load_air),
        "dspecial": written(74, tornado(ready, wound, True, star, sway1, sway2, ready)),
        "dspecial_air": written(74, tornado(drop, wound_air, False, star_air, flop1, flop2, drop)),
    }
