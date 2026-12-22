"""Flak: hound fighter pilot. The fast-faller."""
from parts import *
from rig import Rig

FUR, DARK, CREAM = hexc("#c98a4b"), hexc("#5b3520"), hexc("#f3dfbd")
LEATHER, LEATHER_D = hexc("#7a4526"), hexc("#4f2a17")
FLEECE, OLIVE, OLIVE_D = hexc("#efe2c4"), hexc("#6a7044"), hexc("#474c2e")
BOOT, SCARF, TAN = hexc("#33241d"), hexc("#d2322c"), hexc("#b98548")
BRASS, STEEL = hexc("#d9a441"), hexc("#9aa3ad")

M = dict(hip=0.62, waist=0.70, chest=0.84, neck=1.02, head=1.12, top=1.50, sh_w=0.175, sh_z=0.975,
         upper=0.20, fore=0.19, hand=0.12, hip_w=0.092, knee=0.37, ankle=0.13, foot=0.16, skull=(0.02, 1.26), snout=(0.17, 1.22), lying=0.16)


BIG_HEAD = enlarge((0.0, 0, 1.10), 1.16, 1.06, 1.18)


def equip(r):
    """Where the bullets come out."""
    w, d, e, n = arm_frame(r, "R")
    r.extra = {"muzzle": ("hand.R", w + d * 0.40 + e * 0.124 + n * 0.045)}


def pistol(r, mats):
    """A fat signal pistol, held in the right fist with the barrel along the forearm."""
    w, d, e, n = arm_frame(r, "R")
    at = lambda a, b, c: w + d * a + e * b + n * c
    turn = np.stack([d, e, n], axis=1)
    grip = cap(at(0.085, -0.085, 0.045), at(0.095, 0.075, 0.045), 0.027, 0.030)
    frame = box(at(0.115, 0.098, 0.045), (0.085, 0.030, 0.024), turn, 0.010)
    drum = cap(at(0.075, 0.120, 0.045), at(0.140, 0.120, 0.045), 0.047)
    barrel = add(0.010, cap(at(0.15, 0.124, 0.045), at(0.36, 0.124, 0.045), 0.033), cap(at(0.345, 0.124, 0.045), at(0.375, 0.124, 0.045), 0.045))
    barrel = cut(barrel, cap(at(0.33, 0.124, 0.045), at(0.46, 0.124, 0.045), 0.026), 0.004)
    hammer = cap(at(0.045, 0.135, 0.045), at(0.015, 0.170, 0.045), 0.014)
    whole = add(0.012, grip, frame, drum, hammer)
    whole = add(0.006, whole, barrel)

    def color(p, _):
        a, b = (p - w) @ d, (p - w) @ e
        c = mix(np.tile(hexc("#4b525c"), (len(p), 1)), BRASS, ramp(0.05 - np.abs(a - 0.108), 0.0, 0.004) * ramp(b, 0.070, 0.076))
        c = mix(c, SCARF, ramp(0.016 - np.abs(a - 0.262), 0.0, 0.004) * ramp(b, 0.070, 0.076))
        c = mix(c, BRASS, ramp(a, 0.338, 0.343))
        c = mix(c, LEATHER, ramp(0.062 - b, 0.0, 0.006))
        return mix(c, INK, ramp(0.027 - np.linalg.norm((p - at(0.38, 0.124, 0.045)) @ np.stack([e, n], axis=1), axis=1), 0.0, 0.003) * ramp(a, 0.325, 0.335))
    pts = np.array([at(a, b, c) for a in (-0.05, 0.45) for b in (-0.14, 0.21) for c in (-0.05, 0.13)])
    r.attach(mesh("Pistol", whole, pts.min(axis=0), pts.max(axis=0), 0.0060, color), "gun.R", mats["metal"])


def make():
    r = Rig("Flak", M)
    r.chain(["tail1", "tail2", "tail3"], [(-0.12, 0, 0.66), (-0.22, 0, 0.70), (-0.31, 0, 0.78), (-0.37, 0, 0.89)], "hips")
    for s, k in SIDES:
        r.chain(["ear1." + s, "ear2." + s], [BIG_HEAD(v(*q)) for q in ((-0.03, 0.15 * k, 1.38), (-0.05, 0.215 * k, 1.27), (-0.04, 0.225 * k, 1.12))], "head")
    r.chain(["scarf1", "scarf2", "scarf3"], [(-0.13, 0.03, 1.06), (-0.25, 0.04, 1.03), (-0.37, 0.045, 0.99), (-0.50, 0.05, 0.94)], "chest")
    # Two shapes for each hand, and a pistol in the right one. The pose picks which of them shows.
    for s, _ in SIDES:
        for n in ("palm.", "fist.") + (("gun.",) if s == "R" else ()):
            r.bone(n + s, r.head["hand." + s], r.tail["hand." + s], "hand." + s)
    r.build()
    mats = {
        "fur": material("Fur", 0.85), "leather": material("Leather", 0.48, coat=0.15), "cloth": material("Cloth", 0.9),
        "fleece": material("Fleece", 1.0), "boot": material("Boot", 0.42), "metal": material("Metal", 0.3, 0.9),
        "eye": material("Eye", 0.12), "glint": material("Glint", 0.2, glow=(1, 1, 1)), "nose": material("Nose", 0.22),
        "glass": material("Glass", 0.06, 0.35),
    }

    # --- Head: skull, muzzle, jaw, ears and neck as one piece ---
    skull = add(0.05, egg((0.0, 0, 1.285), (0.178, 0.168, 0.172)), egg((0.05, 0, 1.225), (0.15, 0.155, 0.12)))
    muzzle = add(0.035, cap((0.12, 0, 1.205), (0.285, 0, 1.192), 0.088, 0.062),
                 mirror(egg((0.235, 0.036, 1.165), (0.085, 0.045, 0.05))))
    jaw = cap((0.08, 0, 1.135), (0.235, 0, 1.118), 0.058, 0.04)
    brow = mirror(egg((0.125, 0.068, 1.352), (0.05, 0.055, 0.026), rot(0, 18, 14)))
    head = add(0.045, skull, muzzle)
    head = add(0.03, head, brow)
    head = add(0.012, head, jaw)
    head = cut(head, box((0.24, 0, 1.128), (0.13, 0.09, 0.004), rot(0, 4, 0)), 0.012)
    head = cut(head, mirror(ball((0.148, 0.074, 1.292), 0.050)), 0.012)
    neck = cap((-0.01, 0, 0.98), (0.0, 0, 1.18), 0.092, 0.105)
    ear = squash(path([(-0.02, 0.135, 1.385), (-0.045, 0.200, 1.32), (-0.05, 0.215, 1.20), (-0.035, 0.212, 1.09)], [0.045, 0.062, 0.082, 0.056]), (-0.04, 0.2, 1.2), (1, 0.48, 1))
    ear = mirror(rough(ear, 0.003, 22))
    fur = add(0.04, head, neck)
    fur = add(0.018, fur, ear)

    def fur_color(p, n):
        x, y, z = p.T
        c = mix(np.tile(FUR, (len(p), 1)), DARK, ramp(-(ear(p) - 0.012), -0.02, 0.012))
        c = mix(c, DARK, ramp(z + x * 0.25, 1.40, 1.46) * 0.55)
        blaze = ramp(0.034 + 0.02 * ramp(z, 1.40, 1.30) - np.abs(y), -0.008, 0.012) * ramp(x, 0.08, 0.13)
        c = mix(c, CREAM, np.maximum(blaze, ramp(x + (1.20 - z) * 0.55, 0.165, 0.215)) * (1 - ramp(-(ear(p) - 0.012), -0.02, 0.012)))
        c = mix(c, CREAM, ramp(1.13 - z, -0.02, 0.05) * ramp(x, -0.02, 0.05))
        mouth = np.exp(-((z - 1.128 + (x - 0.24) * 0.07) / 0.0065) ** 2) * ramp(x, 0.115, 0.15)
        c = mix(c, INK, mouth * 0.9)
        eyes = np.linalg.norm(np.stack([x - 0.158, np.abs(y) - 0.074, z - 1.292], axis=1), axis=1)
        return mix(c, DARK * 0.7, ramp(-eyes, -0.066, -0.052) * 0.85)
    w = r.along(["chest", "neck", "head"], (0.04, 0.05))

    def head_w(p):
        base = w(p)
        for s, k in SIDES:
            t = ramp(-(ear(p) - 0.01), -0.01, 0.01) * (p[:, 1] * k > 0.12)
            e2 = ramp(1.27 - p[:, 2], -0.05, 0.05)
            hang = ramp(1.40 - p[:, 2], 0.0, 0.07)
            t = t * hang
            for n in ("chest", "neck", "head"):
                base[n] = base[n] * (1 - t)
            base["ear1." + s] = t * (1 - e2)
            base["ear2." + s] = t * e2
        return base
    r.attach(mesh("Head", fur, (-0.24, -0.30, 0.90), (0.40, 0.30, 1.52), 0.0095, fur_color), head_w, mats["fur"])
    nose = add(0.012, egg((0.338, 0, 1.226), (0.032, 0.046, 0.032)), cap((0.335, 0, 1.21), (0.325, 0, 1.17), 0.009))
    nose = cut(nose, mirror(ball((0.368, 0.021, 1.222), 0.010)), 0.006)
    r.attach(mesh("Nose", nose, (0.28, -0.07, 1.13), (0.40, 0.07, 1.28), 0.005, INK * 1.3), "head", mats["nose"])
    for s, k in SIDES:
        eye("Eye", r, mats, (0.132, 0.074 * k, 1.292), 0.050, (1, 0.16 * k, 0.0), hexc("#7a4a1c"), s, 40,
            (0.13, 0.074 * k, 1.322), (-0.22, 0.34 * k, -1), DARK)

    # --- Leather flight cap and goggles ---
    capf = both(cut(grow(add(0.05, skull, egg((-0.02, 0, 1.30), (0.17, 0.17, 0.17))), 0.016), grow(skull, -0.01)), plane((0.085, 0, 1.36), (0.80, 0, -0.62)), 0.012)
    capf = both(capf, plane((-0.02, 0, 1.20), (0.1, 0, -1)), 0.012)
    seam = lambda p: np.exp(-(p[:, 1] / 0.004) ** 2) + np.exp(-((np.abs(p[:, 1]) - 0.085) / 0.004) ** 2)
    capm = lambda p: capf(p) + 0.004 * seam(p)
    r.attach(mesh("FlightCap", capm, (-0.24, -0.23, 1.14), (0.22, 0.23, 1.53), 0.008, lambda p, n: mix(np.tile(LEATHER_D, (len(p), 1)), LEATHER_D * 0.55, seam(p) * 0.8)), "head", mats["leather"])
    tilt = rot(0, -24, 0)
    strap = both(ring((-0.005, 0, 1.392), 0.176, 0.013, tilt, (1.0, 0.985)), plane((0.12, 0, 1.4), (1, 0, 0)))
    strap = squash(strap, (0, 0, 1.392), (1, 1, 1.0))
    r.attach(mesh("GoggleStrap", strap, (-0.24, -0.23, 1.25), (0.2, 0.23, 1.56), 0.007, INK * 1.6), "head", mats["leather"])
    for s, k in SIDES:
        o = v(0.142, 0.066 * k, 1.452)
        a = rot(0, 56, 0) @ rot(0, 0, 0) @ rot(-10 * k, 0, 0)
        r.attach(mesh("GoggleRim" + s, cut(disc(o, 0.064, 0.026, a, 0.008), disc(o + a @ v(0, 0, 0.02), 0.047, 0.02, a), 0.003), o - 0.09, o + 0.09, 0.005, BRASS), "head", mats["metal"])
        r.attach(mesh("GoggleLens" + s, squash(ball(o + a @ v(0, 0, -0.012), 0.05), o, (1, 1, 1)), o - 0.08, o + 0.08, 0.005,
                      lambda p, n, o=o: mix(np.tile(hexc("#2b6f96"), (len(p), 1)), hexc("#a9e6f5"), ramp(p[:, 2] - o[2], -0.02, 0.05))), "head", mats["glass"])
    r.attach(mesh("GoggleBridge", cap((0.165, -0.02, 1.462), (0.165, 0.02, 1.462), 0.011), (0.13, -0.05, 1.43), (0.2, 0.05, 1.49), 0.005, BRASS), "head", mats["metal"])

    # --- Bomber jacket: torso and sleeves in one piece ---
    torso = add(0.06, egg((0.0, 0, 0.92), (0.150, 0.185, 0.16)), egg((0.005, 0, 0.78), (0.146, 0.165, 0.13)))
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        sleeves.append(path([a + v(0, -0.02 * k, 0), b, c - r.dir("forearm." + s) * 0.02], [0.092, 0.080, 0.070]))
    arms = add(0, *sleeves)
    jacket = add(0.05, torso, arms)
    jacket = rough(jacket, 0.0055, 17)
    zipper = lambda p: np.exp(-((p[:, 1] - 0.012) / 0.007) ** 2) * (p[:, 0] > 0.05)
    pocket = add(0, *[box((0.135, 0.085 * k, 0.80), (0.05, 0.045, 0.036), rot(0, -4, 28 * k), 0.012) for _, k in SIDES])
    jacket = add(0.008, jacket, both(pocket, grow(jacket, 0.010)))

    def jacket_color(p, n):
        c = mix(np.tile(LEATHER, (len(p), 1)), LEATHER_D, ramp(n[:, 2] * -1, -0.1, 0.9) * 0.6)
        worn = ramp(np.sin(p[:, 0] * 31 + 2 * np.sin(p[:, 2] * 23)) * np.sin(p[:, 1] * 27 + p[:, 2] * 19), 0.55, 1.0)
        c = mix(c, LEATHER * 1.35, worn * 0.35)
        for s, k in SIDES:
            o = r.head["upper_arm." + s] + r.dir("upper_arm." + s) * 0.075
            d = np.linalg.norm(p - o - v(-0.02, 0.06 * k, 0.06), axis=1)
            c = mix(c, hexc("#1f4a80"), ramp(-d, -0.054, -0.047))
            c = mix(c, hexc("#f0c24b"), ramp(-np.abs(d - 0.046), -0.010, -0.004))
            c = mix(c, hexc("#f0c24b"), ramp(-d, -0.024, -0.017))
        return mix(c, STEEL, zipper(p) * ramp(p[:, 2], 0.70, 0.72))
    jw = body_weights(r, torso, arms)
    r.attach(mesh("Jacket", jacket, (-0.26, -0.56, 0.60), (0.26, 0.56, 1.13), 0.0098, jacket_color), jw, mats["leather"])
    knit = lambda c, d: (lambda p, n: mix(np.tile(c, (len(p), 1)), d, 0.5 + 0.5 * np.sin(np.arctan2(p[:, 1], p[:, 0]) * 46)))
    band = rough(squash(ring((0.004, 0, 0.0), 0.150, 0.026, None, (0.93, 1.08)), (0, 0, 0), (1, 1, 1.35)), 0, 1)
    hem = lambda p: band(p - v(0, 0, 0.672))
    r.attach(mesh("Hem", hem, (-0.22, -0.22, 0.60), (0.22, 0.22, 0.75), 0.008, knit(LEATHER_D, LEATHER_D * 0.6)), torso_weights(r), mats["cloth"])
    collar = rough(add(0.03, ring((-0.012, 0, 1.045), 0.130, 0.040, rot(0, 12, 0), (0.95, 1.12)), mirror(egg((0.105, 0.062, 1.005), (0.036, 0.055, 0.055), rot(25, 0, 0)))), 0.0062, 58)
    r.attach(mesh("Collar", collar, (-0.21, -0.23, 0.90), (0.21, 0.23, 1.16), 0.008,
                  lambda p, n: mix(np.tile(FLEECE, (len(p), 1)), FLEECE * 0.78, 0.5 + 0.5 * np.sin(p[:, 0] * 71 + 2 * np.sin(p[:, 2] * 53)) * np.sin(p[:, 1] * 67))), "chest", mats["fleece"])
    for s, k in SIDES:
        c, d = r.head["hand." + s], r.dir("forearm." + s)
        q = between_z(d)
        cuff = rough(squash_local(ring((0, 0, 0), 0.058, 0.026), c - d * 0.022, q), 0.004, 60)
        r.attach(mesh("Cuff" + s, cuff, c - 0.12, c + 0.12, 0.007, FLEECE), "forearm." + s, mats["fleece"])
        w0 = r.head["hand." + s]
        for shape, kind, size in (("palm.", {"spread": True}, 1.22), ("fist.", {"fist": True}, 1.24)):
            r.attach(mesh("Glove" + shape[:-1] + s, hand(r, s, size, **kind), w0 + v(-0.18, -0.09 if k > 0 else -0.28, -0.28), w0 + v(0.24, 0.28 if k > 0 else 0.09, 0.09), 0.0070,
                          lambda p, n: mix(np.tile(TAN, (len(p), 1)), TAN * 0.62, ramp(-n[:, 2], 0.0, 1.0))), shape + s, mats["leather"])
    pistol(r, mats)
    # --- Trousers, belt and harness ---
    pelvis = egg((0, 0, 0.625), (0.135, 0.158, 0.095))
    legs = []
    for s, k in SIDES:
        a, b, c = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        legs.append(path([a, b, c + v(0, 0, 0.07)], [0.094, 0.082, 0.078]))
    trousers = rough(split_legs(add(0.035, pelvis, add(0, *legs)), r), 0.005, 21, 2.0)
    cargo = mirror(box((0.0, M["hip_w"] + 0.092, 0.47), (0.052, 0.022, 0.05), None, 0.014))
    trousers = add(0.010, trousers, cargo)
    r.attach(mesh("Trousers", trousers, (-0.2, -0.27, 0.12), (0.2, 0.27, 0.76), 0.0105,
                  lambda p, n: mix(np.tile(OLIVE, (len(p), 1)), OLIVE_D, np.maximum(ramp(-n[:, 2], 0.1, 0.9), ramp(-np.abs(cargo(p)), -0.004, 0.0) * 0.5) * 0.8)), leg_weights(r), mats["cloth"])
    for s, k in SIDES:
        hp = r.head["thigh." + s]
        st = ring(hp + v(0, 0.003 * k, -0.075), 0.093, 0.013, rot(12 * k, 0, 0))
        r.attach(mesh("LegStrap" + s, st, hp + v(-0.14, -0.14, -0.14), hp + v(0.14, 0.14, 0.0), 0.007, hexc("#c9b27a")), "thigh." + s, mats["cloth"])

    # --- Boots ---
    for s, k in SIDES:
        a = r.head["foot." + s]
        y = a[1]
        shaft = add(0.02, cap((a[0], y, 0.12), (a[0], y, 0.235), 0.078, 0.086), ring((a[0], y, 0.245), 0.074, 0.018))
        foot = add(0.045, egg((0.035, y, 0.075), (0.13, 0.078, 0.068)), egg((0.125, y + 0.008 * k, 0.066), (0.088, 0.084, 0.062)))
        boot = both(add(0.04, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        sole = lambda p: ramp(0.034 - p[:, 2], -0.003, 0.003)
        full = lambda p, b=boot, so=sole: b(p) - 0.007 * so(p)
        r.attach(mesh("Boot" + s, full, (-0.16, y - 0.13, -0.01), (0.26, y + 0.13, 0.29), 0.0085,
                      lambda p, n, so=sole: mix(mix(np.tile(BOOT, (len(p), 1)), LEATHER_D, ramp(p[:, 2], 0.225, 0.24)), INK, so(p))),
                 r.along(["shin." + s, "foot." + s], (0.035,)), mats["boot"])

    # --- Scarf ---
    wrap = rough(add(0.02, ring((0.0, 0, 1.095), 0.112, 0.036, rot(0, 9, 0)), ring((0.012, 0, 1.062), 0.120, 0.028, rot(4, 15, 0))), 0.005, 40)
    r.attach(mesh("Scarf", wrap, (-0.2, -0.2, 0.98), (0.2, 0.2, 1.18), 0.008, lambda p, n: mix(np.tile(SCARF, (len(p), 1)), SCARF * 0.6, ramp(-n[:, 2], 0, 1))), "chest", mats["cloth"])
    pts = [r.head["scarf1"], r.head["scarf2"], r.head["scarf3"], r.tail["scarf3"]]
    tail = squash(path(pts, [0.035, 0.046, 0.054, 0.060]), (-0.3, 0.04, 1.0), (1, 0.30, 1))
    tail = rough(tail, 0.004, 26)
    r.attach(mesh("ScarfTail", tail, (-0.62, -0.06, 0.82), (-0.06, 0.14, 1.14), 0.0075,
                  lambda p, n: mix(np.tile(SCARF, (len(p), 1)), FLEECE, ramp(-np.abs(p[:, 0] + 0.46), -0.018, -0.013))), r.along(["chest", "scarf1", "scarf2", "scarf3"], (0.02, 0.05, 0.05)), mats["cloth"])

    # --- Tail ---
    pts = [r.head["tail1"] + v(0.04, 0, -0.01), r.head["tail2"], r.head["tail3"], r.tail["tail3"]]
    tl = rough(path(pts, [0.036, 0.034, 0.030, 0.016]), 0.003, 40)
    r.attach(mesh("Tail", tl, (-0.45, -0.07, 0.58), (-0.04, 0.07, 0.96), 0.008,
                  lambda p, n: mix(mix(np.tile(FUR, (len(p), 1)), DARK, ramp(p[:, 2], 0.70, 0.76)), CREAM, ramp(p[:, 2], 0.82, 0.85))), r.along(["hips", "tail1", "tail2", "tail3"], (0.02, 0.05, 0.05)), mats["fur"])
    bigger(BIG_HEAD, ("Head", "Nose", "Eye", "FlightCap", "Goggle"))
    return r
