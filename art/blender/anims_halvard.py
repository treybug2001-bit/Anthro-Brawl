"""Halvard's attacks. Times are the exact frames in data/moves/halvard.json.

He fights after Marth in Melee. Every blow is told in three beats: he coils the other way with the sword far
behind him, sweeps it through in one long arc with the arm all the way out, and then holds the finish - a deep
lunge, the rear leg long and straight, the free arm flung out against the sword - until he may move again.
The arcs are written as swings (see STAND in rig.py): where on the circle the arm is, and how far the circle is
tipped over. The wrist never bends: the blade always runs on at the same angle from the arm, 36 degrees on.
So a cut that goes down (falling swing_at) drags the blade behind it, and so does one that goes up with
swing_twist 180, where the knuckles lead."""
import math
from types import SimpleNamespace
from rig import flow


def attacks(b):
    """b holds the shared poses and helpers of anims.clips()."""
    mod, low, coil, float_, idle0 = b.mod, b.low, b.coil, b.float_, b.idle0
    TAU = 2 * math.pi

    def cue(total, *steps):
        """Speed carries through the poses of a swing, so a cut never brakes half way."""
        return (total, flow(*[(f / total, {**p, "neck_limit": 1}) for f, p in steps]), 1)

    def cut(at, roll=0, pitch=0, yaw=0, size=1.14, reach=1.0, twist=0):
        """The sword arm somewhere on an arc in the world."""
        return {"swing": 1, "swing_at": at, "swing_roll": roll, "swing_pitch": pitch, "swing_yaw": yaw, "swing_follow": 0, "arm.R": size, "swing_reach": reach, "swing_twist": twist}

    def pose(base, arm, **kw):
        return {**mod(base, **kw), **arm}

    def ease_out(pose_, at, size=1.04, **kw):
        """The end of a follow-through: the arm drifts on a little and stops stretching."""
        return {**mod(pose_, **kw), "swing_at": at, "arm.R": size}

    def lunge(x, down, front=0.46, back=0.90, up=0.17, lead="R", stretch=1.10):
        """Weight far forward over a bent front leg, the rear leg one long line behind it."""
        rear = "L" if lead == "R" else "R"
        return {"hip": (x, 0, -down), "foot_" + lead: (x + front, 0.12, 0), "toe_" + lead: 0, "knee_" + lead: (1, 0.25, 0),
                "foot_" + rear: (x - back, 0.18, up), "toe_" + rear: 52, "leg_" + rear: stretch, "knee_" + rear: (1, 0.15, 0)}

    def free(x, y, z, size=1.06):
        """The free arm, aimed in the world: forward, outward, up."""
        return {"hand_L": (x, y, z), "aim_L": 1, "arm_L": size, "pole_L": (-0.3, 0.4, -0.8)}

    ready, crouched, drop = idle0, low, float_

    # --- On the ground ---
    # Jab: from low behind him the sword goes under and up through the front, over his shoulder and far back.
    cock = pose(ready, cut(146, 122, size=1.0), hip=(-0.14, 0, -0.26), hips=(6, -40, 0), spine=(6, -26, 0), head=(4, 0, 0), **free(0.80, 0.15, -0.10, 1.0), foot_R=(0.30, 0.12, 0.07), toe_R=-10, foot_L=(-0.40, 0.18, 0), tail=(-8, 20, 0))
    slash = pose(ready, cut(2, 126), **lunge(0.16, 0.30, 0.44, 0.72, 0.10), hips=(6, -2, 0), spine=(2, 4, 0), head=(5, 0, 0), **free(-0.10, 0.80, -0.30))
    slashed = pose(ready, cut(-112, 192), **lunge(0.24, 0.32, 0.44, 0.86), hips=(-6, -8, 0), spine=(-8, -20, 0), head=(2, 0, 0), **free(-0.55, 0.62, -0.35), tail=(20, -24, 0))
    # From up there the sword comes down past his right side: straight home it would go through his throat.
    aside = {"aim.R": 1, "pole.R": (-0.8, 0.6, 0.0), "arm.R": 1.0, "hand.R": (-0.82, 0.24, 0.48), "swing_roll": 192}
    slash_end = {**ease_out(slashed, -152, hip=(0.25, 0, -0.36), spine=(-6, -26, 0)), "aim.R": 1, "hand.R": aside["hand.R"], "pole.R": aside["pole.R"]}
    def past(share, **kw):
        at = ({}, {"hand.R": (-0.24, 0.92, 0.26), "swing_roll": 128}, {"hand.R": (0.36, 0.76, -0.30), "swing_roll": 52})[share]
        return {**mod(ready, **{**dict(hip=(0.12, 0, -0.26), hips=(0, -10, 0), spine=(-4, -20, 0), foot_R=(0.46, 0.12, 0.05)), **kw}), **aside, **at}

    # Forward tilt: winds the sword round to his left hip, then tears it up across the target until it stands high behind him.
    drag = pose(ready, cut(-96, 74, size=1.0, twist=-180), hip=(-0.16, 0, -0.42), hips=(12, 46, 0), spine=(12, 28, 0), head=(2, 0, 0), **free(-0.72, 0.35, -0.10), foot_R=(0.30, 0.12, 0.06), toe_R=-10, foot_L=(-0.46, 0.20, 0), tail=(-10, -30, 0))
    rip = pose(ready, cut(20, 50, twist=-180), **lunge(0.24, 0.40, 0.48, 0.80, 0.12), hips=(6, 12, 0), spine=(4, 4, 0), head=(4, 0, 0), **free(-0.50, 0.65, -0.20))
    ripped = pose(ready, cut(118, 14, twist=-180), **lunge(0.34, 0.42, 0.50, 0.98), hips=(-4, -14, 0), spine=(-10, -26, 0), head=(0, 0, 0), **free(-0.80, 0.40, -0.25), tail=(30, 26, 0))
    rip_end = ease_out(ripped, 146, hip=(0.35, 0, -0.46), spine=(-7, -30, 0))

    # Up tilt: folds down over his knees, then heaves the sword over himself with both legs. It ends as low behind him as it
    # began in front, and he stays there, turned after it, one long leg out in front.
    fold = pose(crouched, cut(-46, 0, size=1.0, reach=0.75), tilt=22, hip=(-0.04, 0, -0.72), hips=(14, 26, 0), spine=(24, 14, 0), head=(-10, 0, 0), **free(-0.80, 0.40, 0.20, 1.0),
                foot_L=(-0.36, 0.24, 0.05), toe_L=26, foot_R=(0.32, 0.20, 0), toe_R=0, tail=(36, 0, 0))
    heave_up = pose(fold, cut(-26, 0), tilt=0, hip=(0.02, 0, -0.42), hips=(10, 26, 0), spine=(4, 14, 0), head=(-18, 0, 0), **free(-0.70, 0.60, -0.10), toe_L=20)
    zenith = pose(fold, cut(66, 0, size=1.18), tilt=0, hip=(0.05, 0, 0.16), hips=(-10, -12, 0), spine=(-18, -10, 0), head=(-36, 0, 0), **free(-0.25, 0.50, -0.90), leg_L=1.10, leg_R=1.10,
                  foot_L=(-0.24, 0.16, 0.13), toe_L=48, foot_R=(0.22, 0.14, 0.13), toe_R=48, tail=(8, 0, 0))
    topple = pose(fold, cut(160, 0), tilt=-18, hip=(-0.04, 0, -0.26), hips=(-6, -48, 0), spine=(-14, -34, 0), head=(-10, -24, 0), **free(0.72, 0.50, 0.30),
                  foot_L=(-0.50, 0.22, 0), toe_L=0, knee_L=(1, 0.5, 0), foot_R=(0.50, 0.14, 0.10), toe_R=-10, tail=(10, -20, 0))
    dragged = pose(topple, cut(178, 16, size=1.04), tilt=-10, hip=(-0.14, 0, -0.48), hips=(0, -56, 0), spine=(-2, -26, 0), head=(2, -26, 0), **free(0.80, 0.45, 0.20), foot_L=(-0.52, 0.22, 0), foot_R=(0.62, 0.14, 0.0), toe_R=-6, leg_R=1.06)
    gathers = pose(crouched, cut(196, 60, size=1.0, reach=0.85), hip=(-0.04, 0, -0.32), hips=(10, -30, 0), spine=(8, -20, 0), head=(2, 0, 0), **free(0.30, 0.60, -0.50, 1.0), foot_L=(-0.40, 0.20, 0), foot_R=(0.36, 0.14, 0), toe_R=0)

    # Down tilt: a flat cut skimming the floor, and it stays there: arm, blade and rear leg in one low line.
    draw = pose(crouched, cut(128, 78, 14, size=1.0), hip=(-0.20, 0, -0.60), hips=(18, -46, 0), spine=(18, -26, 0), head=(2, 0, 0), **free(0.86, 0.10, -0.20, 1.0), foot_R=(0.30, 0.16, 0.03), foot_L=(-0.52, 0.22, 0.05), toe_L=26, tail=(0, 26, 0))
    scythe = pose(crouched, cut(22, 80, 22), **lunge(0.10, 0.70, 0.62, 0.86, 0.14), hips=(24, -2, 0), spine=(18, 4, 0), head=(2, 0, 0), **free(-0.40, 0.80, 0.10))
    scythed = pose(scythe, cut(-26, 82, 22), **lunge(0.18, 0.74, 0.66, 0.96, 0.15), hips=(26, 20, 0), spine=(20, 16, 0), head=(2, 0, 0), **free(-0.86, 0.36, 0.34), tail=(20, -26, 0))
    scythe_end = ease_out(scythed, -34, hip=(0.18, 0, -0.76))

    # Dash attack: drops under the run and lets it carry him. One rising cut from far behind, then a long slide on the bent front leg.
    charge = pose(b.push, cut(158, 118, size=1.0), hip=(-0.04, 0, -0.44), hips=(26, -44, 0), spine=(14, -26, 0), head=(4, 0, 0), **free(0.88, 0.05, -0.05), foot_R=(0.52, 0.10, 0.05), toe_R=-8, foot_L=(-0.70, 0.14, 0.06), toe_L=40, aim_R=0, tail=(-10, 30, 0))
    cross = pose(charge, cut(6, 124), **lunge(0.28, 0.50, 0.56, 0.98), hips=(20, -4, 0), spine=(8, 0, 0), head=(4, 0, 0), **free(-0.30, 0.80, 0.0))
    crossed = pose(cross, cut(-114, 194), **lunge(0.40, 0.56, 0.60, 1.10, 0.16, stretch=1.16), hips=(2, -12, 0), spine=(-6, -26, 0), head=(0, 0, 0), **free(-0.70, 0.50, -0.30), tail=(30, -26, 0))
    cross_end = ease_out(crossed, -156, hip=(0.41, 0, -0.62), spine=(-2, -30, 0))

    # Forward smash: rears back on one leg with the sword behind his head and the other hand on the target, hangs there, and
    # comes down with everything in the longest lunge he has. The blade stops flat, a hand above the floor.
    raised = pose(ready, cut(134, 12, size=1.02), hip=(-0.34, 0, 0.0), hips=(-14, -40, 0), spine=(-16, -26, 0), head=(6, 0, 0), **free(0.86, 0.10, 0.22), foot_R=(0.16, 0.08, 0.66), toe_R=10, foot_L=(-0.32, 0.16, 0.02), toe_L=8, tail=(-26, 10, 0))
    higher = mod(raised, hip=(-0.40, 0, 0.04), hips=(-20, -46, 0), spine=(-22, -28, 0), swing_at=148, foot_R=(0.14, 0.08, 0.74), foot_L=(-0.32, 0.16, 0.05), toe_L=18)
    cleave = pose(raised, cut(60, 12, size=1.18), **lunge(0.38, 0.20, 0.66, 0.86, 0.12), hips=(2, -6, 0), spine=(-4, -4, 0), head=(6, 0, 0), **free(-0.10, 0.75, 0.40), tail=(0, 0, 0))
    cleave_mid = pose(cleave, cut(12, 12, size=1.18), **lunge(0.48, 0.44, 0.60, 1.02), hips=(16, 10, 0), spine=(10, 8, 0), **free(-0.55, 0.60, 0.40))
    cleaved = pose(cleave, cut(-44, 12), **lunge(0.54, 0.64, 0.62, 1.12, stretch=1.16), hips=(32, 22, 0), spine=(26, 16, 0), head=(6, 0, 0), **free(-0.80, 0.22, 0.60), tail=(36, -16, 0))
    planted = mod(cleaved, hip=(0.54, 0, -0.60), hips=(29, 22, 0), swing_at=-39)
    heave = pose(crouched, cut(-52, 10, size=1.0), hip=(0.22, 0, -0.40), hips=(16, 14, 0), spine=(12, 0, 0), foot_R=(0.56, 0.14, 0), foot_L=(-0.36, 0.18, 0), toe_L=10)

    # Up smash: kneels with the sword held upright against him, then every joint opens at once and he stands in the air on the end of it.
    kneel = pose(crouched, cut(-62, 6, size=0.98, reach=0.62), hip=(-0.04, 0, -0.76), hips=(22, 10, 0), spine=(22, 0, 0), head=(-14, 0, 0), **free(0.62, 0.10, -0.20, 1.0), foot_L=(-0.40, 0.22, 0.10), toe_L=48, foot_R=(0.30, 0.16, 0), toe_R=0, tail=(20, 10, 0))
    spring = pose(ready, cut(-20, 5, size=1.16), hip=(0.06, 0, -0.10), hips=(6, 16, 0), spine=(-4, 6, 0), head=(-20, 0, 0), **free(-0.60, 0.60, -0.30), foot_L=(-0.30, 0.16, 0.14), foot_R=(0.28, 0.12, 0.10), toe_L=52, toe_R=44)
    sky = pose(spring, cut(48, 4, size=1.20), hip=(0.06, 0, 0.40), hips=(-6, -2, 0), spine=(-14, -6, 0), head=(-36, 0, 0), **free(-0.40, 0.45, -0.80), foot_L=(-0.40, 0.20, 0.46), foot_R=(0.34, 0.16, 0.44), toe_L=60, toe_R=56)
    sky_top = pose(sky, cut(74, 4, size=1.20), hip=(0.04, 0, 0.62), hips=(-8, -10, 0), spine=(-14, -12, 0), head=(-38, 0, 0), **free(-0.45, 0.50, -0.75), foot_L=(-0.66, 0.26, 0.70), foot_R=(0.52, 0.22, 0.62), toe_L=66, toe_R=60, leg_L=1.06, leg_R=1.06, tail=(6, 0, 0))
    sky_hold = mod(sky_top, hip=(0.04, 0, 0.46), swing_at=80)
    kneels = pose(crouched, cut(66, 4, size=1.04), hip=(0.02, 0, -0.60), hips=(12, 0, 0), spine=(10, -8, 0), head=(-6, 0, 0), **free(-0.50, 0.60, -0.40), foot_L=(-0.44, 0.22, 0.06), toe_L=36, foot_R=(0.40, 0.16, 0))

    # Down smash: one flat cut at the ankles in front, then he pivots, the sword foot stepping back past the other, and the sword goes with it.
    sweep_load = pose(crouched, cut(120, 80, 8, size=1.0), hip=(-0.14, 0, -0.50), hips=(14, -46, 0), spine=(16, -26, 0), head=(4, 0, 0), **free(0.84, 0.10, -0.20, 1.0), foot_R=(0.34, 0.16, 0.02), foot_L=(-0.44, 0.22, 0), tail=(0, 26, 0))
    sweep = pose(crouched, cut(30, 82, 20), **lunge(0.10, 0.62, 0.54, 0.74, 0.10), hips=(20, -4, 0), spine=(18, 2, 0), head=(4, 0, 0), **free(-0.30, 0.82, 0.05))
    swept = pose(sweep, cut(-52, 84, 18), **lunge(0.16, 0.64, 0.56, 0.80, 0.12), hips=(20, 32, 0), spine=(18, 24, 0), **free(-0.82, 0.45, 0.25), tail=(20, -30, 0))
    turn_load = pose(crouched, cut(-60, 84, 2, size=1.0, twist=150), hip=(-0.02, 0, -0.60), hips=(18, 26, 0), spine=(18, 18, 0), head=(4, -10, 0), **free(-0.60, 0.60, 0.10), foot_R=(0.52, 0.16, 0), foot_L=(-0.52, 0.22, 0), toe_L=0)
    back_sweep = pose(crouched, cut(92, 88, -2, twist=180), hip=(-0.16, 0, -0.62), hips=(16, -52, 0), spine=(16, -34, 0), head=(6, -96, 0), **free(0.60, 0.70, 0.10), foot_R=(-0.44, 0.18, 0.06), toe_R=20, foot_L=(0.44, 0.22, 0), toe_L=0, knee_L=(1, 0.4, 0), knee_R=(1, 0.4, 0))
    back_swept = pose(back_sweep, cut(198, 88, -14, twist=180), hip=(-0.26, 0, -0.64), hips=(12, -78, 0), spine=(12, -44, 0), head=(6, -138, 0), **free(0.82, 0.45, 0.25), foot_R=(-0.74, 0.20, 0), toe_R=0, foot_L=(0.56, 0.22, 0.05), toe_L=24, leg_L=1.06, tail=(20, 30, 0))
    back_end = ease_out(back_swept, 208, hip=(-0.27, 0, -0.66))

    # The turn in the middle of his neutral air: the body whips round with the sword arm trailing and then catching up.
    # He spots like a dancer: the eyes (look) stay on the target as long as the neck allows, then the head whips round.
    def spin(turned, at, tilt=0, look=0, size=1.14, **kw):
        p = {"hip": (0, 0, -0.52), "hips": (6, turned, 0), "spine": (26, 0, 0), "head": (6, look, 0), "feet_follow": 1, "tilt": tilt,
             "foot.L": (0.30, 0.20, 0.50), "foot.R": (-0.66, 0.40, 0.56), "toe.R": 16, "knee.L": (1, 0.5, 0), "knee.R": (1, 0.55, 0), "hand.L": (-0.55, 0.90, 0.15), "tail": (24, -30, 0)}
        return {**mod(p, **kw), **cut(at, 90, 14, size=size), "swing_follow": 1, "swing_bank": 11, "swing_tilt": 0, **{k: kw[k] for k in ("swing_pitch", "swing_bank", "swing_tilt") if k in kw}}

    # --- In the air. The feet mark stays put; the body leans and turns around it. ---
    # Neutral air: pitched forward into it the whole time. One cut across the front, then all the way round for a second.
    def whirl(turned, at, look, tilt=36, size=1.14, **kw):
        return spin(turned, at, tilt, look, size, **{**dict(hip=(0.02, 0, 0.12), hips=(0, turned, 0), spine=(-10, 0, 0), foot_L=(0.36, 0.12, 0.34), foot_R=(-0.60, 0.14, 0.24), toe_L=44, toe_R=64, hand_L=(-0.55, 0.90, 0.30),
                                                      swing_pitch=0, swing_bank=22, swing_tilt=0.52), **kw})
    tucked = dict(hip=(-0.02, 0, 0.10), spine=(22, 0, 0), foot_L=(0.36, 0.10, 0.84), foot_R=(0.10, 0.12, 0.74), hand_L=(0.55, 0.40, -0.20))
    still = mod(drop, hips=(4, 344, 0), head=(6, 360, 0))

    # Forward air: upright, the legs trailing out behind him. From behind his head over the top, and down past his own knees.
    axe = pose(drop, cut(142, 12, size=1.02), hip=(-0.04, 0, 0.10), hips=(-14, -40, 0), spine=(-18, -26, 0), head=(6, 0, 0), **free(0.80, 0.25, 0.25), foot_L=(0.16, 0.05, 0.50), toe_L=40, foot_R=(-0.42, 0.08, 0.46), toe_R=70, tail=(-24, 0, 0))
    chop = pose(axe, cut(66, 12, size=1.18), hips=(-2, -6, 0), spine=(-8, -2, 0), head=(6, 0, 0), foot_L=(-0.10, 0.05, 0.40), foot_R=(-0.52, 0.08, 0.46), **free(-0.10, 0.80, 0.35))
    chop_mid = pose(chop, cut(8, 12, size=1.18), hips=(10, 12, 0), spine=(4, 8, 0), foot_L=(-0.30, 0.05, 0.36), foot_R=(-0.64, 0.08, 0.50), toe_L=60, toe_R=78, **free(-0.60, 0.65, 0.35))
    chopped = pose(chop, cut(-66, 12), hips=(20, 26, 0), spine=(14, 18, 0), head=(8, 0, 0), **free(-0.80, 0.35, 0.50), foot_L=(-0.42, 0.05, 0.36), foot_R=(-0.76, 0.08, 0.56), toe_L=66, toe_R=84, tail=(34, -20, 0))
    chop_end = ease_out(chopped, -108, hips=(22, 30, 0))

    # Back air: turns right round to face it, and the sword comes up from under him until it stands over his head.
    glance = pose(drop, cut(-84, -40, 0, -70, size=1.0, twist=180), hip=(0.06, 0, 0.10), hips=(10, -84, 0), spine=(14, -24, 0), head=(6, -132, 0), **free(-0.50, 0.50, 0.30), foot_L=(0.36, 0.05, 0.60), foot_R=(0.06, 0.08, 0.66), toe_L=30, toe_R=40)
    behind = pose(drop, cut(-20, -14, 0, -180, twist=180, size=1.18), hip=(0.12, 0, 0.12), hips=(24, -162, 0), spine=(14, 6, 0), head=(4, -178, 0), **free(0.50, 0.75, 0.24), foot_L=(0.40, 0.08, 0.36), foot_R=(0.66, 0.08, 0.60), toe_L=60, toe_R=76)
    behind_mid = pose(behind, cut(30, -8, 0, -180, twist=180, size=1.18), hip=(0.09, 0, 0.12), hips=(8, -178, 0), spine=(-2, -8, 0), foot_L=(0.24, 0.08, 0.30), foot_R=(0.62, 0.08, 0.66), **free(0.70, 0.60, 0.0))
    cut_back = pose(behind, cut(102, -4, 0, -180, twist=180), hip=(0.02, 0, 0.12), hips=(-14, -198, 0), spine=(-20, -22, 0), head=(2, -184, 0), **free(0.75, 0.45, -0.35), foot_L=(-0.02, 0.08, 0.34), foot_R=(0.50, 0.08, 0.62), toe_L=50, toe_R=80, tail=(34, 20, 0))
    back_done = ease_out(cut_back, 122, hips=(-10, -200, 0))
    gather = mod(drop, swing_yaw=-60, swing_follow=0)

    # Up air: curls up, then throws himself over backward under the blade. It goes from level in front to level behind, and he
    # follows it all the way round.
    def flip(pitch, at, size=1.04, reach=1.0, **kw):
        return {**mod(drop, hips=(pitch, 0, 0), head_follows=1, feet_follow=1, **kw), **cut(at, 0, size=size, reach=reach)}
    curl = flip(46, -50, 1.0, 0.8, hip=(-0.04, 0, 0.0), spine=(44, 0, 0), head=(-30, 0, 0), foot_L=(0.42, 0.08, 0.86), foot_R=(0.22, 0.10, 0.76), hand_L=(-0.70, 0.60, 0.20), tail=(30, 0, 0))
    unfurl = flip(6, -31, 1.16, hip=(0.08, 0, 0.16), spine=(-6, 0, 0), head=(-24, 0, 0), foot_L=(0.36, 0.08, 0.44), foot_R=(0.06, 0.10, 0.30), hand_L=(-0.30, 0.85, 0.0))
    arched = flip(-38, 62, 1.20, hip=(0.26, 0, 0.36), spine=(-34, 0, 0), head=(-30, 0, 0), foot_L=(0.10, 0.08, 0.06), foot_R=(-0.20, 0.10, 0.10), toe_L=60, toe_R=70, leg_L=1.10, leg_R=1.10, hand_L=(-0.10, 0.70, -0.75), tail=(26, 0, 0))
    thrown = flip(-82, 155, 1.16, hip=(0.46, 0, 0.44), spine=(-38, 0, 0), head=(-26, 0, 0), foot_L=(-0.06, 0.08, 0.06), foot_R=(-0.40, 0.10, 0.18), toe_L=60, toe_R=70, leg_L=1.08, leg_R=1.08, hand_L=(0.20, 0.90, 0.30), tail=(26, 0, 0))
    over = flip(-165, 208, 1.08, 0.95, hip=(0.30, 0, 0.42), spine=(-6, 0, 0), head=(-10, 0, 0), foot_L=(0.20, 0.08, 0.50), foot_R=(-0.06, 0.10, 0.44), hand_L=(0.30, 0.85, 0.10))
    ball = flip(-268, 246, 1.0, 0.85, hip=(0.06, 0, 0.30), spine=(34, 0, 0), head=(6, 0, 0), foot_L=(0.44, 0.08, 0.84), foot_R=(0.22, 0.10, 0.74), hand_L=(0.50, 0.50, -0.10), tail=(30, 0, 0))
    upright = {**mod(drop, hips=(-356, -16, 0), feet_follow=1, head_follows=1, head=(0, 8, 0)), "swing_at": 270}
    landed_flip = mod(drop, hips=(-356, -16, 0))

    # Down air: gathers himself above it, then dives head first into a swipe right under him, front to back, legs thrown up behind.
    poise = pose(drop, cut(80, 10, size=1.02), hip=(-0.04, 0, 0.54), hips=(-14, -20, 0), spine=(-10, -12, 0), head=(26, 0, 0), hand_L=(0.70, 0.55, 0.50), foot_L=(0.34, 0.10, 0.96), foot_R=(0.04, 0.10, 0.84), toe_L=20, toe_R=30, tail=(-20, 0, 0))
    swipe = pose(poise, cut(8, 10, size=1.18), hip=(-0.06, 0, 0.44), hips=(48, -2, 0), spine=(16, 0, 0), head=(32, 0, 0), hand_L=(-0.30, 0.90, 0.40), foot_L=(-0.62, 0.10, 0.98), foot_R=(-0.94, 0.12, 0.80), toe_L=70, toe_R=80)
    swipe_low = pose(swipe, cut(-88, 10, size=1.20), hip=(-0.08, 0, 0.22), hips=(74, 14, 0), spine=(20, 4, 0), head=(52, 0, 0), foot_L=(-0.74, 0.10, 1.38), foot_R=(-1.04, 0.12, 1.16), toe_L=90, toe_R=100, hand_L=(-0.70, 0.75, 0.30), tail=(30, 0, 0))
    swiped = pose(swipe, cut(-150, 10, size=1.18), hip=(-0.10, 0, 0.32), hips=(84, 34, 0), spine=(24, 14, 0), head=(62, 0, 0), foot_L=(-0.66, 0.10, 1.50), foot_R=(-1.00, 0.12, 1.30), toe_L=100, toe_R=110, hand_L=(-0.80, 0.70, 0.40), tail=(36, 0, 0))

    # --- Grab, hold and throws: the left hand holds, the sword stays out of the way behind ---
    away = dict(hand_R=(-0.86, 0.36, 0.06), aim_R=1)
    reach_back = mod(low, hip=(-0.18, 0, -0.34), hips=(4, 40, 0), spine=(2, 26, 0), head=(2, 0, 0), hand_L=(-0.60, 0.55, 0.05), foot_L=(0.28, 0.14, 0.06), foot_R=(-0.38, 0.16, 0), **away)
    snatch = mod(idle0, hip=(0.36, 0, -0.30), hips=(12, -48, 0), spine=(8, -28, 0), head=(2, 0, 0), hand_L=(1.0, -0.05, 0.10), aim_L=1, arm_L=1.68, thumb_L=(0, 0, 1),
                 foot_L=(0.94, 0.12, 0), foot_R=(-0.62, 0.14, 0.16), toe_R=54, **away)
    clutch = mod(snatch, hip=(0.24, 0, -0.26), hips=(16, -20, 0), spine=(18, -10, 0), hand_L=(0.62, -0.45, -0.05), arm_L=1.05)
    grip = mod(idle0, neck_limit=1, hip=(0.0, 0, -0.14), hips=(-6, -34, 0), spine=(-2, -14, 0), head=(4, 0, 0), hand_L=(0.95, -0.08, 0.26), aim_L=1, arm_L=1.50, thumb_L=(0, 0, 1),
               foot_L=(0.44, 0.14, 0), foot_R=(-0.42, 0.18, 0), **{**away, "hand_R": (-0.76, 0.42, -0.20)})

    def hold(t):
        s, c = math.sin(TAU * t), math.sin(TAU * t * 2 + 0.6)
        return mod(grip, hip=(0.0, 0, -0.14 + 0.015 * s), hand_L=(0.95, -0.08, 0.26 + 0.04 * s), hand_R=(-0.76, 0.42, -0.20 + 0.05 * c), tail=(0, 12 * c, 0))

    # Pummel: hauls them in and cracks his forehead into their face.
    rear = mod(grip, hip=(-0.16, 0, -0.06), hips=(-26, -44, 0), spine=(-34, -14, 0), head=(-18, 0, 0), arm_L=1.58, foot_L=(0.44, 0.14, 0.06), toe_L=-14)
    butt = mod(grip, hip=(0.28, 0, -0.18), hips=(32, -8, 0), spine=(40, 0, 0), head=(72, 0, 0), arm_L=1.06, hand_L=(0.95, -0.14, 0.12), hand_R=(-0.86, 0.36, 0.14), foot_R=(-0.52, 0.18, 0.12), toe_R=40)

    def kick(degrees, reach):
        a = math.radians(degrees)
        return (math.sin(a) * reach, 0.0, 1 - math.cos(a) * reach)

    # Forward throw: plants a boot in the stomach and kicks them off the hand.
    chamber = mod(grip, hand_R=(-0.80, 0.42, -0.06), hip=(-0.20, 0, -0.10), hips=(14, -14, 0), spine=(22, -8, 0), head=(6, 0, 0), foot_R=(0.30, 0.0, 0.92), toe_R=0, foot_L=(-0.04, 0.14, 0), arm_L=1.30)
    boot = mod(chamber, hip=(0.14, 0, 0.02), hips=(-42, 40, 0), spine=(-20, -26, 0), head=(4, 0, 0), foot_R=kick(82, 1.42), toe_R=-64, leg_R=1.36, foot_L=(-0.06, 0.16, 0.05), toe_L=20, arm_L=1.24, hand_L=(0.92, 0.0, 0.25))
    recover = mod(low, hip=(0.20, 0, -0.34), hips=(18, 24, 0), spine=(16, 6, 0), foot_R=(0.52, 0.12, 0), foot_L=(-0.30, 0.18, 0.04), toe_L=20, toe_R=0)

    # Back throw: swings them up over his shoulder by one arm and hurls them down behind.
    scoop = mod(low, hip=(0.14, 0, -0.44), hips=(24, -34, 0), spine=(18, -14, 0), head=(0, 0, 0), hand_L=(0.98, -0.10, 0.06), aim_L=1, arm_L=1.24, thumb_L=(0, 0, 1), **away)
    aloft = mod(idle0, hip=(0.06, 0, 0.04), hips=(-22, 10, 0), spine=(-20, 10, 0), head=(-28, 0, 0), hand_L=(-0.02, 0.0, 1.0), aim_L=1, arm_L=1.50, thumb_L=(-1, 0, 0),
                foot_L=(0.26, 0.18, 0.04), foot_R=(-0.24, 0.18, 0.04), toe_L=16, toe_R=22, aim_R=1, hand_R=(-0.70, 0.60, -0.20))
    hurl = mod(aloft, hip=(0.20, 0, -0.34), hips=(-32, 74, 0), spine=(-28, 46, 0), head=(6, 128, 0), hand_L=(-1.0, 0.10, -0.06), arm_L=1.46, thumb_L=(0, 0, -1), hand_R=(0.80, 0.30, -0.10),
               foot_L=(0.40, 0.22, 0.02), foot_R=(-0.10, 0.22, 0.04), toe_L=0, toe_R=12, knee_L=(1, 0.4, 0.2), knee_R=(1, 0.4, 0.2))

    # Up throw: heaves them at the sky and sends the blade up after them.
    fling = pose(aloft, cut(-50, 0, size=1.05), hip=(0.04, 0, 0.34), hips=(-12, -10, 0), spine=(-22, -10, 0), head=(-38, 0, 0), arm_L=1.66, foot_L=(0.12, 0.10, 0.52), foot_R=(-0.24, 0.12, 0.30), toe_L=56, toe_R=60)
    salute = pose(fling, cut(72, 0, size=1.30), hip=(0.04, 0, 0.42), hips=(-18, 26, 0), hand_L=(-0.40, 0.80, 0.20), aim_L=0, arm_L=1.05, thumb_L=(0, 0, 0))

    # Down throw: slams them flat with one hand, then stamps on them.
    high = mod(aloft, hip=(-0.04, 0, 0.06), hips=(-18, -24, 0), hand_L=(0.36, 0.0, 0.94), arm_L=1.50)
    slam = mod(low, thumb_L=(0.5, 0, 1), hip=(0.16, 0, -0.50), hips=(40, -20, 0), spine=(34, -10, 0), head=(22, 0, 0), hand_L=(0.82, -0.06, -0.60), aim_L=1, arm_L=1.46, hand_R=(-0.80, 0.45, 0.30), aim_R=1,
               foot_L=(0.54, 0.22, 0), foot_R=(-0.46, 0.22, 0.10), toe_R=40)
    knee_up = mod(slam, hip=(0.10, 0, -0.28), hips=(16, 0, 0), spine=(30, 0, 0), foot_L=(0.10, 0.18, 0), foot_R=(0.62, 0.0, 0.84), toe_R=-10, leg_R=1.10)
    stamp = mod(knee_up, hip=(0.24, 0, -0.34), hips=(24, 10, 0), foot_R=(1.12, 0.0, 0.16), toe_R=4, leg_R=1.30)

    # Getup attack: up from the floor into two low cuts, one in front and one behind.
    press = mod(b.press, hand_R=(0.10, 0.95, -0.10), swing_roll=80, swing_at=120)

    moves = {
        "jab": cue(26, (0, ready), (2, cock), (4, pose(slash, cut(20, 124), hip=(0.11, 0, -0.30))), (5, mod(slash, swing_at=-22)), (7, slashed), (10, mod(slash_end, swing_at=-144)), (15, slash_end), (17, past(0, hip=(0.20, 0, -0.33))), (20, past(1)), (23, past(2, hip=(0.04, 0, -0.18), foot_R=(0.38, 0.12, 0.02))), (26, ready)),
        "ftilt": cue(35, (0, ready), (2, mod(drag, swing_at=-52, hip=(-0.10, 0, -0.24), hips=(6, 26, 0), spine=(4, 8, 0))), (4, drag), (7, mod(rip, swing_at=-24, hip=(0.16, 0, -0.40))), (8, rip), (10, ripped), (14, rip_end), (24, mod(rip_end, swing_at=150)), (35, ready)),
        "utilt": cue(38, (0, ready), (3, fold), (6, heave_up), (9, mod(zenith, swing_at=63)), (12, topple), (15, dragged), (23, mod(dragged, swing_at=180, hip=(-0.14, 0, -0.50))), (29, gathers), (38, ready)),
        "dtilt": cue(28, (0, crouched), (3, draw), (6, mod(scythe, swing_at=28)), (7, mod(scythe, swing_at=2)), (8, scythed), (11, scythe_end), (18, mod(scythe_end, swing_at=-32)), (28, crouched)),
        "dash_attack": cue(42, (0, b.push), (5, charge), (8, mod(cross, swing_at=40, hip=(0.20, 0, -0.50))), (9, cross), (12, crossed), (16, cross_end), (23, mod(cross_end, swing_at=-160, hip=(0.36, 0, -0.56), foot_R=(0.94, 0.12, 0))), (29, pose(slash_end, {}, hip=(0.26, 0, -0.42), foot_R=(0.76, 0.12, 0.02))), (32, past(0, hip=(0.20, 0, -0.36))), (35, past(1)), (39, past(2, hip=(0.04, 0, -0.18), foot_R=(0.38, 0.12, 0.02))), (42, ready)),
        "fsmash": cue(48, (0, ready), (6, raised), (8, higher), (11, cleave), (12, cleave_mid), (14, cleaved), (17, planted), (32, mod(planted, swing_at=-41, hip=(0.54, 0, -0.62))), (40, heave), (48, ready)),
        "usmash": cue(46, (0, ready), (5, kneel), (9, mod(kneel, hip=(-0.04, 0, -0.82))), (11, spring), (13, sky), (17, sky_top), (24, sky_hold), (32, kneels), (39, mod(kneels, hip=(0.0, 0, -0.40), swing_at=20)), (46, ready)),
        "dsmash": cue(52, (0, ready), (4, sweep_load), (6, mod(sweep, swing_at=28)), (7, mod(sweep, swing_at=4)), (9, swept), (11, mod(swept, swing_at=-58, hip=(0.08, 0, -0.60))), (13, turn_load), (17, mod(back_sweep, swing_at=138)), (18, mod(back_sweep, swing_at=160)), (20, back_swept), (24, back_end), (36, mod(back_end, swing_at=209)), (52, ready)),
        "nair": cue(46, (0, drop), (3, whirl(-70, 52, -12, **tucked)), (5, whirl(-8, 12, 0)), (8, whirl(52, -27, 8)), (13, whirl(130, 14, 84)), (14, whirl(178, 8, 150)), (16, whirl(232, 4, 262)), (17, whirl(344, 2, 340)), (20, whirl(417, -21, 368, swing_pitch=6)),
                    (24, whirl(420, -20, 367, 26, 1.08, swing_pitch=22)), (28, whirl(420, -14, 364, 12, 1.0, swing_pitch=40)), (38, still), (46, still)),
        "fair": cue(38, (0, drop), (3, axe), (5, chop), (6, chop_mid), (8, chopped), (11, chop_end), (22, mod(chop_end, swing_at=-112)), (32, drop), (38, drop)),
        "bair": cue(38, (0, drop), (4, glance), (7, behind), (8, behind_mid), (10, cut_back), (13, back_done), (21, back_done), (31, gather), (38, drop)),
        "uair": cue(36, (0, drop), (3, curl), (5, unfurl), (7, arched), (9, thrown), (12, over), (17, ball), (26, upright), (36, landed_flip)),
        "dair": cue(46, (0, drop), (6, poise), (9, swipe), (11, swipe_low), (13, swiped), (17, ease_out(swiped, -172, 1.08)), (24, ease_out(swiped, -174, 1.06)), (36, drop), (46, drop)),
        # Up over the edge on one arm, the sword drawn after him and torn up through whoever waits there.
        "ledge_attack": cue(46, (0, b.grab), (4, b.haul), (8, b.over), (13, drag), (16, mod(rip, swing_at=-24, hip=(0.16, 0, -0.40))), (17, rip), (19, ripped), (23, rip_end), (33, mod(rip_end, swing_at=150)), (46, ready)),
        "getup_attack": cue(46, (0, b.prone), (7, press), (13, sweep_load), (16, mod(sweep, swing_at=28)), (17, mod(sweep, swing_at=4)), (19, swept), (20, turn_load), (22, mod(back_sweep, swing_at=138)), (23, mod(back_sweep, swing_at=160)), (25, back_swept), (29, back_end), (34, back_end), (46, ready)),
        "grab": cue(30, (0, ready), (4, reach_back), (7, snatch), (9, snatch), (14, clutch), (20, mod(clutch, hip=(0.14, 0, -0.22))), (30, ready)),
        "catch": cue(8, (0, snatch), (3, mod(snatch, hip=(0.24, 0, -0.26))), (8, hold(0))),
        "hold": (60, hold),
        "pummel": cue(18, (0, hold(0)), (3, rear), (6, butt), (9, butt), (18, hold(0))),
        "fthrow": cue(32, (0, hold(0)), (6, chamber), (10, mod(chamber, hip=(-0.26, 0, -0.14))), (12, boot), (15, mod(boot, leg_R=1.25, aim_L=0, hand_L=(0.30, 0.70, 0.10), arm_L=1.05, thumb_L=(0, 0, 0))), (22, recover), (32, ready)),
        "bthrow": cue(40, (0, hold(0)), (5, scoop), (11, aloft), (18, hurl), (24, mod(hurl, hand_L=(-0.8, 0.5, -0.3), arm_L=1.1)), (40, ready)),
        "uthrow": cue(34, (0, hold(0)), (5, scoop), (9, aloft), (12, fling), (15, salute), (19, mod(salute, hip=(0.04, 0, 0.30))), (26, coil), (34, ready)),
        "dthrow": cue(36, (0, hold(0)), (6, high), (8, mod(high, hip=(-0.02, 0, 0.12))), (12, slam), (14, knee_up), (16, stamp), (20, stamp), (28, crouched), (36, ready)),
    }
    import anims_halvard_specials
    moves.update(anims_halvard_specials.specials(SimpleNamespace(**locals())))
    return moves
