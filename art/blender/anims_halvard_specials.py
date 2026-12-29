"""Halvard's special moves. Times are the exact frames in data/moves/halvard.json, and every cut is written
like his other ones (see anims_halvard.py): one long arc from the shoulder, told by hips, spine and legs first.

Each clip exists twice, on the ground and in the air. The one in the air is the same swing with the legs
let go: aloft() takes the feet off the floor and lets them trail."""
import math


def specials(h):
    """h holds the shared poses and helpers of anims_halvard.attacks()."""
    mod, pose, cut, cue, ease_out, lunge, free, ready, crouched, drop = h.mod, h.pose, h.cut, h.cue, h.ease_out, h.lunge, h.free, h.ready, h.crouched, h.drop
    turned = lambda p: mod(p, hips=(p["hips"][0], p["hips"][1] + 360, p["hips"][2]), head=(p["head"][0], p["head"][1] + 360, p["head"][2]), swing_yaw=360)
    ready_round, drop_round = mod(turned(ready), swing_at=-20, swing_follow=0), mod(turned(drop), swing_at=-20, swing_follow=0)

    def aloft(p):
        """A pose from the ground with nothing under the feet."""
        if p is ready:
            return drop
        if p.get("swing_yaw") == 360 and p.get("swing", 0) == 0:
            return drop_round
        x, _, z = p.get("hip", (0, 0, 0))
        out = dict(p)
        out["hip"] = (x * 0.4, 0, 0.10 + 0.35 * z)
        for side, back in (("L", 0.0), ("R", -0.10)):
            fx, fy, fz = p.get("foot." + side, (0, 0, 0))
            out["foot." + side] = (fx * 0.62 + back, fy * 0.7, 0.34 + 0.6 * fz - 0.15 * z)
            out["toe." + side] = 30 + 0.5 * p.get("toe." + side, 0)
        return out

    def pair(name, total, *steps):
        return {name: cue(total, *steps), name + "_air": cue(total, *[(f, aloft(p)) for f, p in steps])}

    def shaking(clip, first, much):
        """Muscles that hold something back tremble."""
        total, f, step = clip

        def g(t):
            p, n = dict(f(t)), t * total
            if first <= n < total:
                k = much * (1 if int(n) % 2 else -1)
                p["hip"] = (p["hip"][0] + k, p["hip"][1], p["hip"][2])
                p["swing_at"] = p["swing_at"] + k * 90
            return p
        return (total, g, step)

    # --- Gatebreaker: the sword drawn all the way back behind his head, the open hand on the target, all of him bent like a bow. ---
    heft = pose(ready, cut(140, 14, size=1.02), hip=(-0.24, 0, -0.32), hips=(-8, -50, 0), spine=(-12, -28, 0), head=(5, 0, 0), **free(0.90, 0.06, 0.12, 1.08),
                foot_L=(0.40, 0.14, 0), toe_L=0, foot_R=(-0.52, 0.22, 0), toe_R=6, knee_R=(1, 0.7, 0), tail=(-24, 10, 0))
    strain = mod(heft, hip=(-0.30, 0, -0.42), hips=(-10, -54, 0), spine=(-15, -30, 0), swing_at=150)
    top = mod(heft, hip=(-0.06, 0, -0.10), hips=(-14, -40, 0), spine=(-20, -22, 0), swing_at=138, foot_L=(0.34, 0.14, 0.02), toe_L=6, toe_R=40, foot_R=(-0.10, 0.14, 0.34))
    fall = pose(top, cut(66, 12, size=1.18), **lunge(0.32, 0.26, 0.60, 0.66, 0.12), hips=(4, -8, 0), spine=(-4, -4, 0), head=(6, 0, 0), **free(-0.05, 0.75, 0.40))
    fall_mid = pose(fall, cut(16, 12, size=1.18), **lunge(0.46, 0.46, 0.60, 0.98), hips=(18, 10, 0), spine=(12, 8, 0), **free(-0.55, 0.60, 0.40))
    broken = pose(fall, cut(-42, 12), **lunge(0.54, 0.68, 0.64, 1.12, stretch=1.16), hips=(34, 20, 0), spine=(28, 14, 0), head=(8, 0, 0), **free(-0.78, 0.22, 0.62), tail=(44, 0, 0))
    jolt = mod(broken, hip=(0.53, 0, -0.64), hips=(31, 20, 0), swing_at=-37)
    wrench = h.heave
    out = {}
    raise_ = pair("nspecial", 42, (0, ready), (6, mod(heft, hip=(-0.10, 0, -0.18), hips=(0, -24, 0), spine=(-4, -22, 0), swing_at=70, foot_L=(0.02, 0.16, 0.10), foot_R=(-0.10, 0.16, 0.04))), (12, heft), (27, strain), (42, heft))
    out.update({name: shaking(clip, 13, 0.010) for name, clip in raise_.items()})
    out.update(pair("nspecial_cut", 34, (0, heft), (2, top), (4, fall), (5, fall_mid), (7, broken), (11, jolt), (22, mod(jolt, swing_at=-40)), (28, wrench), (34, ready)))

    # --- Pack Hunt: every cut starts where the one before has carried the sword, so four of them are one dance. ---
    # First: over the top and down past his left hip, with a long step in.
    lurk = pose(ready, cut(136, 24, size=1.02), hip=(-0.16, 0, -0.20), hips=(-6, -44, 0), spine=(-10, -28, 0), head=(4, 0, 0), **free(0.85, 0.12, 0.05), foot_R=(0.24, 0.12, 0.16), toe_R=-8, foot_L=(-0.40, 0.18, 0), tail=(-10, 28, 0))
    bite = pose(lurk, cut(44, 26, size=1.18), **lunge(0.22, 0.28, 0.48, 0.78, 0.10), hips=(6, -4, 0), spine=(2, 2, 0), **free(-0.20, 0.80, 0.10))
    bitten = pose(bite, cut(-56, 38), **lunge(0.30, 0.38, 0.48, 0.92), hips=(16, 26, 0), spine=(12, 20, 0), **free(-0.80, 0.42, 0.35), tail=(20, -32, 0))
    bitten_end = {**ease_out(bitten, -84, hips=(16, 30, 0)), "swing_roll": 66}
    out.update(pair("sspecial", 30, (0, ready), (3, lurk), (6, bite), (7, mod(bite, swing_at=-6, hip=(0.27, 0, -0.34))), (8, bitten), (12, bitten_end), (20, mod(bitten_end, swing_at=-86)), (30, ready)))

    # Second: torn back the other way, level, his chest opening behind it like a gate.
    wring = pose(bitten, cut(-94, 76, size=1.02, twist=-170), hip=(0.06, 0, -0.44), hips=(16, 44, 0), spine=(16, 30, 0), **free(-0.70, 0.45, 0.10), foot_R=(0.44, 0.14, 0.04), foot_L=(-0.50, 0.20, 0.03), toe_L=16)
    back = pose(wring, cut(-26, 70, size=1.18, twist=-180), **lunge(0.22, 0.36, 0.48, 0.80, 0.12), hips=(8, 20, 0), spine=(6, 10, 0), **free(-0.60, 0.70, -0.05), tail=(0, 0, 0))
    backed = pose(back, cut(86, 66, twist=-180), **lunge(0.32, 0.36, 0.48, 0.94), hips=(0, -20, 0), spine=(-4, -28, 0), **free(-0.80, 0.42, -0.15), tail=(-16, 34, 0))
    out.update(pair("sspecial_2", 32, (0, bitten_end), (3, wring), (6, back), (7, mod(back, swing_at=16, hip=(0.27, 0, -0.36))), (9, backed), (13, ease_out(backed, 116, spine=(-4, -34, 0))), (22, ease_out(backed, 119, spine=(-4, -34, 0))), (32, ready)))
    # Second, up: from the floor at his left into the sky, right up onto his toes.
    stoop = pose(bitten, cut(-88, 74, size=1.02, twist=-170), tilt=6, hip=(0.04, 0, -0.58), hips=(20, 42, 0), spine=(22, 26, 0), head=(-6, 0, 0), **free(-0.72, 0.42, 0.20), foot_R=(0.40, 0.14, 0), foot_L=(-0.46, 0.20, 0), toe_L=16)
    pull = pose(stoop, cut(-10, 40, size=1.18, twist=-180), tilt=0, hip=(0.16, 0, -0.30), hips=(6, 16, 0), spine=(2, 8, 0), head=(-10, 0, 0), foot_R=(0.46, 0.13, 0), foot_L=(-0.46, 0.18, 0.08), toe_L=36, **free(-0.65, 0.60, -0.20))
    pulled = pose(pull, cut(112, 10, size=1.18, twist=-180), hip=(0.16, 0, 0.12), hips=(-10, -18, 0), spine=(-18, -28, 0), head=(-26, 0, 0), **free(-0.50, 0.50, -0.70), foot_R=(0.36, 0.13, 0.12), toe_R=44, foot_L=(-0.40, 0.16, 0.18), toe_L=60, leg_L=1.08, leg_R=1.08, tail=(-34, 20, 0))
    out.update(pair("sspecial_2_up", 32, (0, bitten_end), (3, stoop), (6, pull), (10, pulled), (15, ease_out(pulled, 126, hip=(0.14, 0, 0.04))), (22, mod(pulled, swing_at=128, hip=(0.12, 0, -0.06))), (32, ready)))

    # Third: the whole length of him behind one level cut, right to left, and the sword runs on until it is behind his back.
    reap_load = pose(backed, cut(132, 74, 4, size=1.02), hip=(-0.12, 0, -0.44), hips=(10, -52, 0), spine=(10, -30, 0), head=(4, 0, 0), **free(0.88, 0.05, -0.05), foot_R=(0.30, 0.13, 0.08), toe_R=-8, foot_L=(-0.50, 0.20, 0), toe_L=10, tail=(-10, 34, 0))
    reap = pose(reap_load, cut(28, 74, 6, size=1.18), **lunge(0.26, 0.46, 0.56, 0.88, 0.12), hips=(14, -4, 0), spine=(8, 2, 0), **free(-0.25, 0.85, 0.05))
    reaped = pose(reap, cut(-72, 76, 4), **lunge(0.40, 0.52, 0.58, 1.06, stretch=1.14), hips=(18, 36, 0), spine=(14, 28, 0), **free(-0.86, 0.35, 0.25), tail=(26, -36, 0))
    reap_end = ease_out(reaped, -112, hips=(18, 42, 0))
    out.update(pair("sspecial_3", 36, (0, ease_out(backed, 116)), (4, reap_load), (7, reap), (8, mod(reap, swing_at=-4, hip=(0.32, 0, -0.50))), (10, reaped), (14, reap_end), (25, mod(reap_end, swing_at=-115)), (36, ready)))
    # Third, up: drops under the sword and rips it out of the ground, off his feet.
    delve = pose(ready, cut(158, 118, size=1.0), hip=(-0.18, 0, -0.58), hips=(16, -46, 0), spine=(14, -26, 0), head=(-4, 0, 0), **free(0.86, 0.10, 0.0), foot_R=(0.34, 0.13, 0.03), foot_L=(-0.50, 0.20, 0), toe_L=8, tail=(-10, 34, 0))
    tear = pose(delve, cut(6, 124, size=1.18), **lunge(0.20, 0.36, 0.50, 0.76, 0.12), hips=(8, -4, 0), spine=(4, 2, 0), head=(-4, 0, 0), **free(-0.25, 0.82, -0.15))
    torn = pose(tear, cut(-112, 194, size=1.18), hip=(0.26, 0, 0.30), hips=(-10, -8, 0), spine=(-16, -24, 0), head=(-20, 0, 0), **free(-0.50, 0.55, -0.60), foot_R=(0.50, 0.12, 0.36), toe_R=40, knee_R=(1, 0.2, 0), foot_L=(-0.44, 0.14, 0.46), toe_L=70, leg_L=1.08, tail=(34, -34, 0))
    torn_end = ease_out(torn, -150, hip=(0.26, 0, 0.10), foot_R=(0.52, 0.12, 0.12), foot_L=(-0.46, 0.14, 0.24))
    out.update(pair("sspecial_3_up", 36, (0, ease_out(backed, 116)), (4, delve), (7, mod(tear, swing_at=38, hip=(0.12, 0, -0.42))), (8, tear), (11, torn), (15, torn_end), (22, pose(h.slash_end, {}, hip=(0.18, 0, -0.34))), (25, h.past(0, hip=(0.16, 0, -0.32))), (28, h.past(1)), (32, h.past(2, hip=(0.04, 0, -0.18), foot_R=(0.38, 0.12, 0.02))), (36, ready)))
    # Third, down: the flat cut along the floor.
    out.update(pair("sspecial_3_down", 36, (0, ease_out(backed, 116)), (4, h.draw), (7, mod(h.scythe, swing_at=28)), (8, mod(h.scythe, swing_at=8)), (10, h.scythed), (14, h.scythe_end), (24, mod(h.scythe_end, swing_at=-32)), (36, ready)))

    # Fourth: the kill. Spins once round behind the sword as it climbs, leaves the floor, and comes down on it from above.
    crouch_in = pose(crouched, cut(-70, 40, 0, 20, size=1.0), hip=(0.02, 0, -0.56), hips=(20, 60, 0), spine=(20, 20, 0), head=(2, 20, 0), **free(-0.5, 0.7, 0.0, 1.0), foot_R=(0.36, 0.14, 0), foot_L=(-0.40, 0.20, 0), toe_L=20)
    whirled = pose(ready, cut(10, 30, 0, 170, size=1.04), hip=(0.06, 0, -0.02), hips=(4, 210, 0), spine=(2, 10, 0), head=(4, 230, 0), hand_L=(-0.4, 0.8, 0.1), foot_R=(0.16, 0.12, 0.40), foot_L=(-0.18, 0.14, 0.10), toe_L=50, toe_R=40)
    pounce = pose(ready, cut(124, 14, 0, 360, size=1.08), hip=(0.0, 0, 0.44), hips=(-14, 324, 0), spine=(-18, -24, 0), head=(12, 360, 0), **free(0.84, 0.12, 0.25), foot_R=(0.30, 0.10, 0.86), toe_R=14, foot_L=(-0.44, 0.14, 0.56), toe_L=64, tail=(-30, 10, 0))
    gash = pose(pounce, cut(64, 14, 0, 360, size=1.18), hip=(0.32, 0, 0.20), hips=(2, 356, 0), spine=(-4, -2, 0), head=(12, 360, 0), **free(0.0, 0.75, 0.45), foot_R=(0.92, 0.12, 0.34), toe_R=0, foot_L=(-0.56, 0.16, 0.46), toe_L=60)
    gash_mid = pose(gash, cut(14, 14, 0, 360, size=1.18), **lunge(0.46, 0.34, 0.62, 0.98, 0.20), hips=(20, 370, 0), spine=(12, 8, 0), **free(-0.55, 0.60, 0.45))
    gashed = pose(gash, cut(-41, 14, 0, 360), **lunge(0.56, 0.70, 0.64, 1.14, stretch=1.18), hips=(34, 382, 0), spine=(28, 16, 0), head=(12, 360, 0), **free(-0.78, 0.22, 0.62), tail=(44, -10, 0))
    gash_end = mod(gashed, hip=(0.55, 0, -0.66), hips=(31, 382, 0), swing_at=-36)
    out.update(pair("sspecial_4", 48, (0, reap_end), (4, mod(crouch_in, swing_at=-52)), (7, whirled), (10, pounce), (12, gash), (13, gash_mid), (15, gashed), (20, gash_end), (33, mod(gash_end, swing_at=-37)), (40, mod(turned(h.heave), swing_at=-36)), (48, ready_round)))
    # Fourth, up: heaves it over himself from the floor in front to the floor behind, and it takes him along.
    out.update(pair("sspecial_4_up", 48, (0, reap_end), (4, h.fold), (7, mod(h.fold, hip=(-0.02, 0, -0.84), swing_at=-50)), (10, h.heave_up), (13, mod(h.zenith, hip=(0.06, 0, 0.52), foot_L=(-0.20, 0.14, 0.52), foot_R=(0.28, 0.12, 0.46), swing_at=68)),
                    (16, mod(h.topple, hip=(-0.02, 0, 0.12), foot_L=(-0.40, 0.20, 0.30), foot_R=(0.56, 0.12, 0.56))), (20, h.dragged), (33, mod(h.dragged, swing_at=181)), (39, h.gathers), (48, ready)))
    # Fourth, down: low and wild, from side to side, and the last one rips up out of it.
    def slash(at, yaw, **kw):
        return pose(crouched, cut(at, 80, 12), **{**lunge(0.16, 0.56, 0.52, 0.80, 0.10), **dict(hips=(20, yaw, 0), spine=(18, yaw * 0.8, 0), head=(-2, 0, 0), tail=(16, -yaw * 0.8, 0)), **free(-0.70, 0.55, 0.25), **kw})
    right, left = slash(26, -20), slash(-46, 30)
    out.update(pair("sspecial_4_down", 60, (0, reap_end), (5, slash(108, -46, size=1.04, hip=(-0.02, 0, -0.62))), (8, right), (9, left), (11, slash(-64, 36)), (13, left), (14, right), (16, slash(56, -28)), (18, right), (19, left), (21, slash(-64, 36)), (23, left), (24, right), (26, mod(right, swing_at=90)),
                    (28, mod(delve, hip=(-0.06, 0, -0.64), foot_R=(0.44, 0.13, 0))), (30, mod(tear, swing_at=30, hip=(0.20, 0, -0.42))), (31, tear), (33, torn),
                    (38, torn_end), (45, pose(h.slash_end, {}, hip=(0.20, 0, -0.36))), (48, h.past(0, hip=(0.18, 0, -0.34))), (51, h.past(1)), (55, h.past(2, hip=(0.04, 0, -0.18), foot_R=(0.38, 0.12, 0.02))), (60, ready)))

    # --- Moonrise: crouches over the sword, then goes up at the end of it, arm and blade one line into the sky. ---
    def climb(turn, at, look, **kw):
        return pose(ready, cut(at, 4, size=1.20), **{**dict(hip=(0.04, 0, 0.30), hips=(-8, turn, 0), spine=(-14, 0, 0), head=(-30, look, 0), hand_L=(-0.10, 0.60, -0.85), feet_follow=1, foot_L=(-0.10, 0.07, 0.04), foot_R=(0.24, 0.09, 0.34), toe_L=74, toe_R=60, leg_L=1.08, tail=(4, 0, 0)), **kw})
    def rising(first, squat):
        return cue(42, (0, first), (3, squat), (5, pose(h.heave_up, cut(-30, 4, size=1.18), hip=(0.16, 0, -0.26), foot_R=(0.34, 0.14, 0.06), foot_L=(-0.34, 0.18, 0.10), toe_L=44, toe_R=30)), (7, climb(-14, 50, 0)), (9, climb(30, 68, 20)),
                   (13, climb(160, 74, 180)), (18, climb(330, 80, 350)), (23, climb(366, 96, 360, hip=(0.02, 0, 0.20), foot_L=(-0.20, 0.08, 0.18), foot_R=(0.30, 0.10, 0.46), toe_L=50, toe_R=26, spine=(-20, 0, 0), size=1.10)),
                   (42, mod(turned(h.b.helpless(0)), swing_at=110, swing_follow=0)))
    dig = mod(h.fold, hip=(-0.02, 0, -0.80), swing_at=-52)
    out.update({"uspecial": rising(ready, dig), "uspecial_air": rising(drop, mod(aloft(dig), foot_L=(0.10, 0.10, 0.62), foot_R=(0.26, 0.12, 0.54)))})

    # --- Bite Back: the blade upright in front of him, and with the other hand he straightens his glasses. ---
    ward = mod(ready, hand_R=(0.88, -0.04, -0.12), pole_R=(0.0, 0.1, -1), aim_R=1, arm_R=1.16, hip=(-0.14, 0, -0.34), hips=(-8, 14, 0), spine=(-8, -4, 0), head=(6, 0, 0),
               hand_L=(0.56, 0.24, 0.50), aim_L=1, pole_L=(0.2, 0.9, -0.6), thumb_L=(-0.6, -0.8, 0), foot_L=(-0.50, 0.20, 0), foot_R=(0.42, 0.13, 0), toe_L=8, knee_L=(1, 0.6, 0), tail=(14, 10, 0))
    settle = mod(ward, hip=(-0.17, 0, -0.40), spine=(-6, -4, 0))
    out.update(pair("dspecial", 56, (0, ready), (4, ward), (17, settle), (30, ward), (38, mod(ward, hip=(-0.06, 0, -0.26), hand_L=(0.20, 0.40, -0.30))), (56, ready)))
    # Takes the blow with his whole body, and it comes out again through the sword.
    absorb = pose(ready, cut(126, 70, size=1.02), hip=(-0.24, 0, -0.44), hips=(4, -54, 0), spine=(2, -30, 0), head=(4, 0, 0), **free(0.88, 0.08, 0.0), foot_R=(0.30, 0.13, 0.06), toe_R=-8, foot_L=(-0.52, 0.20, 0), toe_L=8, tail=(-10, 34, 0))
    revenge = pose(absorb, cut(28, 70, 4, size=1.20), **lunge(0.32, 0.42, 0.58, 0.90, 0.12), hips=(10, -6, 0), spine=(6, 0, 0), **free(-0.25, 0.85, 0.05))
    avenged = pose(revenge, cut(-66, 70, 2, size=1.18), **lunge(0.46, 0.50, 0.60, 1.08, stretch=1.16), hips=(18, 40, 0), spine=(14, 30, 0), **free(-0.86, 0.35, 0.28), tail=(26, -40, 0))
    avenged_end = ease_out(avenged, -108, hips=(18, 46, 0))
    out.update(pair("dspecial_hit", 36, (0, ward), (2, absorb), (4, revenge), (6, pose(revenge, cut(-16, 70, 4, size=1.20), hip=(0.42, 0, -0.48), hips=(14, 18, 0), spine=(10, 14, 0))), (8, avenged), (12, avenged_end), (26, mod(avenged_end, swing_at=-111)), (36, ready)))
    return out
