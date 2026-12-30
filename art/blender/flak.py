"""Flak: hound fighter pilot. The fast-faller."""
from parts import *
from rig import Rig

FUR, DARK, CREAM = hexc("#cf9150"), hexc("#5b3520"), hexc("#f6e5c6")
LEATHER, LEATHER_D = hexc("#7d4526"), hexc("#4c2917")
FLEECE, OLIVE, OLIVE_D = hexc("#efe2c4"), hexc("#6a7044"), hexc("#474c2e")
BOOT, SCARF, TAN = hexc("#33241d"), hexc("#d2322c"), hexc("#b98548")
BRASS, STEEL = hexc("#d9a441"), hexc("#9aa3ad")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
THREAD, WINGS, PATCH, EMBLEM, BADGE = hexc("#d9a468"), hexc("#e8b94a"), hexc("#2c1a12"), hexc("#b3262a"), hexc("#1f4a80")
CAP_T, STRAP, STRAP_T, GLOVE_T, SEAM = hexc("#a57c51"), hexc("#3a2a22"), hexc("#b98f5c"), hexc("#f0d5a3"), hexc("#c3c48e")
WEB, BOOT_T, SOLE_T, LACE = hexc("#c9b27a"), hexc("#a88560"), hexc("#c9a878"), hexc("#cbb48c")
LENS, LENS_L, LENS_D = hexc("#1d5674"), hexc("#79c6dd"), hexc("#0f2f42")
# What shows where the leather is worn.
RUB, CAP_RUB, GLOVE_RUB, BOOT_RUB = hexc("#b87a4c"), hexc("#5d3c2b"), hexc("#d8ab6e"), hexc("#6d5140")
# The same as another colour, unless a set says otherwise.
SAME = {"CAP": "LEATHER_D", "HEM": "LEATHER_D", "BOOT_TOP": "LEATHER_D", "SCARF_S": "FLEECE", "EAR": "DARK"}
CAP, HEM, BOOT_TOP, SCARF_S, EAR = hexc("#3b261e"), LEATHER_D, LEATHER_D, FLEECE, hexc("#b27238")

M = dict(hip=0.62, waist=0.70, chest=0.84, neck=1.02, head=1.12, top=1.50, sh_w=0.175, sh_z=0.975,
         upper=0.20, fore=0.19, hand=0.12, hip_w=0.092, knee=0.37, ankle=0.13, foot=0.16, skull=(0.02, 1.26), snout=(0.17, 1.22), lying=0.16)


BIG_HEAD = enlarge((0.0, 0, 1.10), 1.16, 0.91, 0.99)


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
    face_bones(r, BIG_HEAD, (0.045, 0, 1.150), (0.132, 0.074, 1.292), (0.155, 0.070, 1.350), (0.135, 0.085, 1.140), (0.235, 0.055, 1.165), (1, 0.16, 0))
    for s, k in SIDES:
        r.chain(["ear1." + s, "ear2." + s], [BIG_HEAD(v(*q)) for q in ((-0.03, 0.15 * k, 1.38), (-0.05, 0.215 * k, 1.27), (-0.04, 0.225 * k, 1.12))], "head")
    r.chain(["scarf1", "scarf2", "scarf3"], [(-0.13, 0.03, 1.06), (-0.25, 0.04, 1.03), (-0.37, 0.045, 0.99), (-0.50, 0.05, 0.94)], "chest")
    # Two shapes for each hand, and a pistol in the right one. The pose picks which of them shows.
    for s, _ in SIDES:
        for n in ("palm.", "fist.") + (("gun.",) if s == "R" else ()):
            r.bone(n + s, r.head["hand." + s], r.tail["hand." + s], "hand." + s)
    r.build()
    mats = {
        "fur": stuff("Fur", fur((-0.80, 0, -0.60), (-0.2, 0, -1))), "leather": stuff("Leather", leather(64.0, 1.0, RUB, 0.60, 0.6)), "cap": stuff("CapLeather", leather(84.0, 0.8, CAP_RUB, 0.5)),
        "glove": stuff("GloveLeather", leather(95.0, 0.6, GLOVE_RUB, 0.45, 0.4)), "cloth": stuff("Cloth", cloth(0.0115, 1.0)), "scarf": stuff("Knit", cloth(0.0135, 1.3, 0.7)),
        "fleece": stuff("Fleece", fleece()), "boot": stuff("Boot", leather(58.0, 1.0, BOOT_RUB, 0.55)), "metal": stuff("Metal", metal(), 0.62, 0.45),
        "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)), "nose": stuff("Nose", hide(150.0)), "glass": stuff("Glass", plain(0.3), 0.7),
    }

    # --- Head: skull, muzzle, jaw, ears and neck as one piece ---
    skull = add(0.05, egg((0.0, 0, 1.285), (0.178, 0.168, 0.172)), egg((0.05, 0, 1.225), (0.15, 0.155, 0.12)))
    muzzle = add(0.035, cap((0.12, 0, 1.205), (0.285, 0, 1.192), 0.088, 0.062),
                 mirror(egg((0.235, 0.036, 1.165), (0.085, 0.045, 0.05))))
    jaw = cap((0.08, 0, 1.135), (0.235, 0, 1.118), 0.058, 0.04)
    ridge = mirror(egg((0.125, 0.068, 1.352), (0.05, 0.055, 0.026), rot(0, 18, 14)))
    head = add(0.045, skull, muzzle)
    head = add(0.03, head, ridge)
    chin = add(0.03, jaw, egg((0.222, 0, 1.100), (0.062, 0.046, 0.034)))
    head = add(0.026, head, chin)
    head = cut(head, mirror(ball((0.148, 0.074, 1.292), 0.050)), 0.012)
    # The line of the lips: up at the corners, and under the nose.
    lips = lambda p: p[:, 2] - (1.126 - (p[:, 0] - 0.24) * 0.10 + 0.016 * ramp(0.175 - p[:, 0], 0.0, 0.06) + 0.013 * np.exp(-(p[:, 1] / 0.014) ** 2) * ramp(p[:, 0], 0.24, 0.28))
    hollow = squash(cap((0.105, 0, 1.128), (0.232, 0, 1.124), 0.046, 0.026), (0.2, 0, 1.126), (1, 1.0, 0.62))
    mouth = Mouth(head, (0.045, 0, 1.150), lips, 0.128, hollow, hexc("#2a1814"))
    neck = cap((-0.01, 0, 0.98), (0.0, 0, 1.18), 0.092, 0.105)
    ear = squash(path([(-0.02, 0.135, 1.385), (-0.045, 0.200, 1.32), (-0.05, 0.215, 1.20), (-0.035, 0.212, 1.09)], [0.045, 0.062, 0.082, 0.056]), (-0.04, 0.2, 1.2), (1, 0.48, 1))
    ear = mirror(rough(ear, 0.002, 18))
    # A few tufts on the cheeks, and one that falls over the forehead from under the cap.
    tufts = mirror(add(0.008, *[cap(a, b, c, 0.003) for a, b, c in (((0.045, 0.135, 1.215), (-0.005, 0.176, 1.165), 0.030), ((0.060, 0.125, 1.180), (0.015, 0.165, 1.120), 0.028), ((0.075, 0.105, 1.150), (0.035, 0.140, 1.082), 0.024))]))
    whole = lambda p: add(0.018, lambda q: smin(smin(mouth.head(q), neck(q), 0.03), tufts(q), 0.016), ear)(p)
    whisker = dots([(0.222, 1.182), (0.246, 1.187), (0.271, 1.184), (0.232, 1.170), (0.257, 1.172), (0.283, 1.171), (0.246, 1.157), (0.271, 1.158)], 0.0052)

    def fur_color(p, n):
        open_ = p
        p = mouth.closed(p)
        x, y, z = p.T
        # Colours meet in ragged tufts, not along a clean line.
        rag = 0.011 * noise(p * v(34, 80, 80), 91) + 0.006 * noise(p * v(80, 170, 170), 92)
        y, x, z = y + rag, x + rag, z + rag
        hangs = ramp(-(ear(p) - 0.012), -0.02, 0.012)
        c = mix(np.tile(FUR, (len(p), 1)), mix(np.tile(EAR, (len(p), 1)), EAR * 0.62, ramp(1.20 - z, 0.0, 0.12)), hangs)
        c = mix(c, DARK, ramp(z + x * 0.25, 1.40, 1.46) * 0.55)
        blaze = ramp(0.034 + 0.02 * ramp(z, 1.40, 1.30) - np.abs(y), -0.008, 0.012) * ramp(x, 0.08, 0.13)
        c = mix(c, CREAM, np.maximum(blaze, ramp(x + (1.20 - z) * 0.55, 0.175, 0.205)) * (1 - ramp(-(ear(p) - 0.012), -0.02, 0.012)))
        c = mix(c, CREAM, ramp(1.13 - z, -0.02, 0.05) * ramp(x, -0.02, 0.05))
        c = mix(c, FUR * 0.80, ramp(-np.abs(z - 1.235 + (x - 0.10) * 0.5), -0.020, -0.004) * ramp(0.15 - x, 0, 0.04) * ramp(x, 0.02, 0.06) * 0.5)
        c = mix(c, DARK * 1.1, ramp(0.045 - np.linalg.norm(np.stack([x - 0.300, y * 0.8, z - 1.225], axis=1), axis=1), 0.0, 0.03) * 0.45)
        dot = whisker(open_[:, 0], open_[:, 2]) * ramp(np.abs(open_[:, 1]), 0.020, 0.030)
        c = mix(c, DARK * 0.9, dot * 0.75)
        eyes = np.linalg.norm(np.stack([x - 0.158, np.abs(y) - 0.074, z - 1.292], axis=1), axis=1)
        c = mix(c, DARK * 0.55, ramp(-eyes, -0.070, -0.054) * 0.9)
        return mouth.color(p, c), -0.0016 * dot

    w = r.along(["chest", "neck", "head"], (0.04, 0.05))

    def head_w(p):
        base = mouth.weights(w(p), p, ((0.142, 0.085, 1.140), 0.048), ((0.238, 0.052, 1.160), 0.040))
        for s, k in SIDES:
            t = ramp(-(ear(p) - 0.01), -0.01, 0.01) * (p[:, 1] * k > 0.12)
            e2 = ramp(1.27 - p[:, 2], -0.05, 0.05)
            hang = ramp(1.40 - p[:, 2], 0.0, 0.07)
            t = t * hang
            for n in [b for b in base if not b.startswith("ear")]:
                base[n] = base[n] * (1 - t)
            base["ear1." + s] = t * (1 - e2)
            base["ear2." + s] = t * e2
        return base
    face_ = r.attach(mouth.zones(mesh("Head", whole, (-0.24, -0.30, 0.86), (0.40, 0.30, 1.52), 0.0080, fur_color)), head_w, mats["fur"])
    # Shaggy cheeks, and long hair on the ears, longest at their ends.
    on_ear = lambda p: ramp(-(ear(p) - 0.004), -0.004, 0.004)
    cheek = lambda p: ramp(0.115 - p[:, 0], 0.0, 0.03) * ramp(1.27 - p[:, 2], 0.0, 0.03) * ramp(p[:, 2], 1.06, 1.08) * ramp(p[:, 0], -0.06, -0.03) * ramp(np.abs(p[:, 1]), 0.06, 0.09)
    end = lambda p: ramp(1.22 - p[:, 2], 0.0, 0.12) * on_ear(p)
    grow_on(r, face_, head_w, lambda p, n: fur_color(p, n)[0], mats["fur"], lambda p, n: np.maximum(cheek(p) * (1 - on_ear(p)), on_ear(p) * ramp(1.36 - p[:, 2], 0.0, 0.05)), lambda p, n: v(-0.55, 0, -0.85) * (1 - on_ear(p))[:, None] + v(-0.10, 0, -1.0) * on_ear(p)[:, None],
            lambda p, n: 0.040 - 0.006 * on_ear(p) + 0.020 * end(p), 0.36, 0.0185, 18.0, 0.3, 5)
    nose = add(0.012, egg((0.338, 0, 1.226), (0.032, 0.046, 0.032)), cap((0.335, 0, 1.21), (0.322, 0, 1.165), 0.008))
    nose = cut(nose, mirror(egg((0.366, 0.022, 1.220), (0.014, 0.010, 0.008), rot(0, 0, 30))), 0.005)
    nose = cut(nose, box((0.372, 0, 1.205), (0.02, 0.0016, 0.03)), 0.005)
    r.attach(mesh("Nose", nose, (0.28, -0.07, 1.13), (0.40, 0.07, 1.28), 0.0042, lambda p, n: mix(np.tile(INK * 2.0, (len(p), 1)), INK * 0.5, ramp(-np.hypot(np.abs(p[:, 1]) - 0.022, p[:, 2] - 1.220), -0.014, -0.007) * ramp(p[:, 0], 0.345, 0.355))), "head", mats["nose"])
    for s, k in SIDES:
        eye(r, mats, s, (0.132, 0.074, 1.292), 0.050, (1, 0.16, 0.0), lambda p, n: mix(np.tile(DARK, (len(p), 1)), FUR, ramp(np.abs(p[:, 1]), 0.10, 0.12) * 0.4))
        brow(r, mats, s, ((0.176, 0.034, 1.340), (0.176, 0.062, 1.356), (0.158, 0.096, 1.360), (0.124, 0.122, 1.344)), [0.013, 0.017, 0.015, 0.005], DARK * 0.72,
             tufts=[(i, (-0.012, 0.012, 0.028 - 0.004 * i)) for i in range(3)])
    gum = lambda x, y: 1.126 - (x - 0.24) * 0.10 + 0.016 * float(ramp(np.array([0.175 - x]), 0.0, 0.06)[0])
    teeth(r, mats, mouth, "TeethUp", arch(0.268, 0.150, 0.036, 13), 0.0135, lambda x, y: gum(x, y) + 0.004, "head", {4: 0.028, 8: 0.028})
    teeth(r, mats, mouth, "TeethLow", arch(0.256, 0.150, 0.031, 11), 0.0120, lambda x, y: gum(x, y) - 0.004, "jaw", {3: 0.022, 7: 0.022})
    tongue(r, mats, mouth, (0.130, 0, 1.118), (0.232, 0, 1.114), 0.030)

    # --- Leather flight cap and goggles ---
    capf = both(cut(grow(add(0.05, skull, egg((-0.02, 0, 1.30), (0.17, 0.17, 0.17))), 0.016), grow(skull, -0.01)), plane((0.085, 0, 1.36), (0.80, 0, -0.62)), 0.012)
    capf = both(capf, plane((-0.02, 0, 1.20), (0.1, 0, -1)), 0.012)
    ribs = lambda p: np.exp(-(p[:, 1] / 0.004) ** 2) + np.exp(-((np.abs(p[:, 1]) - 0.085) / 0.004) ** 2)
    capm = lambda p: capf(p) + 0.004 * ribs(p)
    edge = lambda p: -((p - v(0.085, 0, 1.36)) @ (v(0.80, 0, -0.62) / np.linalg.norm(v(0.80, 0, -0.62))))

    def cap_color(p, n):
        y, along = p[:, 1], np.arctan2(p[:, 0], p[:, 2] - 1.25) * 0.19
        c = mix(np.tile(CAP * 1.12, (len(p), 1)), CAP * 0.45, ribs(p) * 0.8)
        c = mix(c, CAP * 0.72, ramp(-edge(p), -0.022, -0.020))
        h = np.zeros(len(p))
        around_ = np.arctan2(p[:, 1], p[:, 2] - 1.25) * 0.18
        for d, t in ((np.abs(y) - 0.0085, along), (np.abs(np.abs(y) - 0.085) - 0.0085, along), (edge(p) - 0.0165, around_), (edge(p) - 0.0265, around_)):
            k, up = stitches(d, t)
            c, h = mix(c, CAP_T, k), h + up
        return c, h
    r.attach(mesh("FlightCap", capm, (-0.24, -0.23, 1.14), (0.22, 0.23, 1.53), 0.008, cap_color), "head", mats["cap"])
    # Sheepskin shows along the edge of the cap.
    trim = both(both(grow(add(0.05, skull, egg((-0.02, 0, 1.30), (0.17, 0.17, 0.17))), 0.013), lambda p: np.abs(edge(p) - 0.001) - 0.011), lambda p: -skull(p) - 0.01, 0.004)
    r.attach(mesh("FlightCapTrim", grow(trim, 0.004), (-0.20, -0.23, 1.14), (0.22, 0.23, 1.53), 0.0070, FLEECE * 0.97), "head", mats["fleece"])
    tilt = rot(0, -24, 0)
    strap = both(ring((-0.005, 0, 1.392), 0.176, 0.013, tilt, (1.0, 0.985)), plane((0.12, 0, 1.4), (1, 0, 0)))
    strap = squash(strap, (0, 0, 1.392), (1, 1, 1.0))

    def strap_color(p, n):
        high = (p - v(-0.005, 0, 1.392)) @ tilt[:, 2]
        k, up = stitches(np.abs(high) - 0.0065, np.arctan2(p[:, 1], p[:, 0]) * 0.176)
        return mix(np.tile(STRAP, (len(p), 1)), STRAP_T, k), up
    r.attach(mesh("GoggleStrap", strap, (-0.24, -0.23, 1.25), (0.2, 0.23, 1.56), 0.0062, strap_color), "head", mats["cap"])
    for s, k in SIDES:
        o, q = v(0.010, 0.174 * k, 1.398), rot(0, -24, 0) @ rot(0, 0, -4 * k)
        r.attach(mesh("GoggleBuckle" + s, cut(box(o, (0.026, 0.009, 0.021), q, 0.004), box(o, (0.016, 0.03, 0.012), q, 0.002), 0.002), o - 0.05, o + 0.05, 0.0044, BRASS), "head", mats["metal"])
    for s, k in SIDES:
        o = v(0.142, 0.066 * k, 1.452)
        a = rot(0, 56, 0) @ rot(0, 0, 0) @ rot(-10 * k, 0, 0)
        rim_ = cut(disc(o, 0.064, 0.026, a, 0.008), disc(o + a @ v(0, 0, 0.02), 0.047, 0.02, a), 0.003)
        rim_ = cut(rim_, ring(o + a @ v(0, 0, 0.004), 0.0655, 0.0035, a), 0.002)
        screws = [ball(o + a @ v(0.0555 * math.cos(t), 0.0555 * math.sin(t), 0.0255), 0.0062) for t in np.radians((45, 135, 225, 315))]
        r.attach(mesh("GoggleRim" + s, add(0.001, rim_, *screws), o - 0.09, o + 0.09, 0.0046, BRASS), "head", mats["metal"])
        pad_ = add(0.004, disc(o + a @ v(0, 0, -0.022), 0.069, 0.012, a, 0.010))
        r.attach(mesh("GogglePad" + s, pad_, o - 0.10, o + 0.10, 0.0056, STRAP), "head", mats["cap"])

        def glass(p, n, o=o, a=a):
            q = (p - o) @ a
            slant = q[:, 0] * 0.55 + q[:, 1]
            c = mix(np.tile(LENS, (len(p), 1)), LENS_L, ramp(-q[:, 0], -0.035, 0.045))
            c = mix(c, hexc("#e4f8fb"), np.maximum(ramp(-np.abs(slant - 0.012), -0.0085, -0.0065), ramp(-np.abs(slant + 0.007), -0.0040, -0.0022)) * 0.85)
            return mix(c, LENS_D, ramp(np.hypot(q[:, 0], q[:, 1]), 0.036, 0.047) * 0.75)
        r.attach(mesh("GoggleLens" + s, squash(ball(o + a @ v(0, 0, -0.012), 0.05), o, (1, 1, 1)), o - 0.08, o + 0.08, 0.005, glass), "head", mats["glass"])
    r.attach(mesh("GoggleBridge", cap((0.165, -0.02, 1.462), (0.165, 0.02, 1.462), 0.011), (0.13, -0.05, 1.43), (0.2, 0.05, 1.49), 0.005, BRASS), "head", mats["metal"])

    # --- Bomber jacket: torso and sleeves in one piece ---
    torso = add(0.06, egg((0.0, 0, 0.92), (0.150, 0.185, 0.16)), egg((0.005, 0, 0.78), (0.146, 0.165, 0.13)))
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        sleeves.append(path([a + v(0, -0.02 * k, 0), b, c - r.dir("forearm." + s) * 0.02], [0.092, 0.080, 0.070]))
    arms = add(0, *sleeves)
    jacket = add(0.05, torso, arms)
    jacket = rough(jacket, 0.0050, 17)
    pockets = [box((0.135, 0.085 * k, 0.790), (0.05, 0.043, 0.034), rot(0, -4, 28 * k), 0.012) for _, k in SIDES]
    flaps = [box((0.135, 0.085 * k, 0.826), (0.05, 0.049, 0.017), rot(0, -4, 28 * k), 0.006) for _, k in SIDES]
    plain_ = jacket
    jacket = add(0.006, plain_, both(add(0, *pockets), grow(plain_, 0.009)))
    jacket = add(0.002, jacket, both(add(0, *flaps), grow(plain_, 0.016), 0.004))
    # Folds where the sleeves bend and where the body meets the belt.
    roll = lambda p: np.abs(np.sin(p[:, 2] * 46 + 1.6 * np.sin(p[:, 1] * 11 + p[:, 0] * 8) + 0.7 * np.sin(p[:, 1] * 27))) ** 0.75
    folds = lambda p: 0.0095 * (0.62 - roll(p)) * ramp(0.86 - p[:, 2], 0.0, 0.12) * (torso(p) < arms(p))
    bent = sleeve_folds(r, 0.0130, 0.0100, 0.092, 3)
    before = jacket
    jacket = lambda p: before(p) + folds(p) + bent(p)

    def sleeve_at(p):
        """How far down the sleeve and which way round it, for the nearer arm."""
        q = np.stack([p[:, 0], np.abs(p[:, 1]), p[:, 2]], axis=1)
        d = r.dir("upper_arm.L")
        t = (q - r.head["upper_arm.L"]) @ d
        side = q - r.head["upper_arm.L"] - t[:, None] * d
        return t, np.arctan2(side @ np.cross(d, v(1, 0, 0)), side[:, 0])
    thread, wings = THREAD, WINGS
    wing_shape = [outline([(0.010, 0.006), (0.030, 0.016), (0.062, 0.017), (0.056, 0.010), (0.050, 0.009), (0.046, 0.002), (0.038, 0.001), (0.032, -0.006), (0.012, -0.007)], lambda p, k=k: (p[:, 1] - 0.092) * k, lambda p: p[:, 2] - 0.925) for k in (1, -1)]

    def jacket_color(p, n):
        x, y, z = p.T
        c = mix(np.tile(LEATHER, (len(p), 1)), LEATHER_D, ramp(-n[:, 2], -0.1, 0.9) * 0.55)
        h = np.zeros(len(p))
        on_arm = ramp(torso(p) - arms(p), -0.004, 0.004)
        front, body = x > 0.03, 1 - on_arm
        t, turn = sleeve_at(p)

        line = lambda c, h, d, along, on=1.0: sewn(c, h, d, along, LEATHER_D * 0.45, thread, on, (-0.0075, 0.0075))
        # Panels: a yoke across chest and back, the side seams, the shoulders, and one seam down each sleeve.
        c, h = line(c, h, z - 0.955 + 0.25 * np.abs(y) * (x < 0), y, body * (np.abs(y) > 0.045) * (1 - ramp(-np.abs(y - 0.092), -0.075, -0.068) * front))
        c, h = line(c, h, (np.abs(np.arctan2(y, x)) - 1.75) * 0.16, z, body * (z < 0.955))
        c, h = line(c, h, torso(p) - arms(p) + 0.020, turn * 0.09, ramp(z, 0.80, 0.84))
        c, h = line(c, h, (np.abs(turn) - 2.4) * 0.08, t, on_arm * (t > 0.03))
        c, h = line(c, h, t - 0.305, turn * 0.07, on_arm)
        # Elbow patches in suede.
        patch = np.hypot((t - 0.195) / 0.052, (np.abs(np.abs(turn) - math.pi) - 0.0) * 0.075 / 0.040)
        c = mix(c, LEATHER_D * 0.85, ramp(1 - patch, 0.0, 0.05) * on_arm)
        k, up = stitches((patch - 0.88) * 0.045, np.arctan2(t - 0.195, turn) * 0.045)
        c, h = mix(c, thread, k * on_arm), h + up * on_arm + 0.0015 * ramp(1 - patch, 0.0, 0.06) * on_arm
        # The zip: tape, teeth and a row of stitches on each side.
        d = y - 0.012
        c = mix(c, LEATHER_D * 0.40, ramp(-np.abs(d), -0.0125, -0.0110) * front * body)
        tooth = ramp(-np.abs(np.abs(d) - 0.0022), -0.0034, -0.0020) * (np.sin(z * 2 * math.pi / 0.0085 + (d > 0) * math.pi) > -0.2) * front * body
        c, h = mix(c, STEEL * 1.15, tooth), h + 0.0022 * tooth
        for o in (-0.021, 0.021):
            k, up = stitches(d - o, z)
            c, h = mix(c, thread, k * front * body), h + up * front * body
        # Pockets and their flaps.
        for f, rim in [(q, 0.0) for q in pockets] + [(q, 1.0) for q in flaps]:
            e = f(p) + 0.0
            near = front * body * ramp(0.02 - np.abs(plain_(p) - 0.012), 0, 0.004)
            k = np.exp(-((e - 0.001) / 0.0030) ** 2) * near
            c = mix(c, LEATHER_D * 0.45, k * 0.75)
            k, up = stitches(e + 0.0085, y * 0.8 + z)
            c, h = mix(c, thread, k * near), h + up * near
        # A pilot's wings over the heart, and a name in thread on the other side.
        d = np.minimum(np.minimum(wing_shape[0](p), wing_shape[1](p)), np.hypot(y - 0.092, z - 0.925) - 0.0125)
        on = front * body
        c, h = mix(c, PATCH, ramp(-d, -0.0065, -0.0045) * on), h + 0.0016 * ramp(-d, -0.006, -0.003) * on
        feather_ = 0.80 + 0.28 * np.sin((np.abs(y - 0.092) * 1.0 + (z - 0.925) * 0.4) * 900)
        c, h = mix(c, wings * feather_[:, None], ramp(-d, -0.0010, 0.0006) * on), h + 0.0018 * ramp(-d, -0.001, 0.002) * on
        c = mix(c, EMBLEM, ramp(-np.hypot(y - 0.092, z - 0.925), -0.0072, -0.0056) * on)
        tag = np.maximum(np.abs(y + 0.088) - 0.036, np.abs(z - 0.925) - 0.0125)
        c = mix(c, PATCH, ramp(-tag, -0.001, 0.0005) * on)
        c, h = mix(c, wings, ramp(-np.abs(tag + 0.0022), -0.0014, -0.0006) * on), h + 0.0018 * ramp(-tag, -0.002, 0.001) * on
        letters = ramp(np.sin((y + 0.088) * 760) + 0.55 * np.sin((y + 0.088) * 1270 + np.floor((z - 0.925) / 0.0042) * 2.1), 0.0, 0.5) * ramp(0.0058 - np.abs(z - 0.925), 0, 0.001) * ramp(0.027 - np.abs(y + 0.088), 0, 0.002)
        c = mix(c, wings, letters * on)
        # His squadron on both shoulders: a brass star on blue.
        for s, k in SIDES:
            o = r.head["upper_arm." + s] + r.dir("upper_arm." + s) * 0.075 + v(-0.02, 0.06 * k, 0.06)
            d_ = np.linalg.norm(p - o, axis=1)
            out = v(0, 0.62 * k, 0.78)
            q = p - o
            a, b = q[:, 0], q @ np.cross(out, v(1, 0, 0)) * k
            inside = outline(star(5, 0.033, 0.0135), lambda _: a, lambda _: b)(p)
            here = ramp(q @ out + 0.05, 0, 0.004)
            c = mix(c, BADGE, ramp(-d_, -0.0535, -0.0520) * here)
            c = mix(c, wings, ramp(-np.abs(d_ - 0.0480), -0.0042, -0.0030) * here)
            c = mix(c, wings, ramp(-inside, -0.0006, 0.0006) * here * (d_ < 0.045))
            k2, up = stitches(d_ - 0.0555, np.arctan2(a, b) * 0.055)
            c, h = mix(c, thread, k2 * here), h + (up + 0.0016 * ramp(-d_, -0.054, -0.051)) * here
        return c, h
    jw = body_weights(r, torso, arms)
    r.attach(mesh("Jacket", jacket, (-0.26, -0.56, 0.60), (0.26, 0.56, 1.13), 0.0088, jacket_color), jw, mats["leather"])
    for s, k in SIDES:
        o = next(q for q in (v(x, 0.085 * k, 0.820) for x in np.linspace(0.24, 0.05, 380)) if jacket(q[None])[0] <= 0)
        r.attach(mesh("Snap" + s, squash(ball(o, 0.0095), o, (0.6, 1, 1)), o - 0.02, o + 0.02, 0.0030, BRASS), "spine", mats["metal"])
        # Straps on the shoulders, with a button at the neck end.
        a0, a1 = v(0.0, 0.105 * k, 1.075), v(0.0, 0.195 * k, 1.045)
        lie = both(both(grow(jacket, 0.009), lambda p: -(jacket(p) + 0.004)), box((a0 + a1) / 2, (0.024, 0.058, 0.09), None, 0.004), 0.002)

        def strap_c(p, n, k=k):
            e = np.minimum(0.024 - np.abs(p[:, 0]), 0.058 - np.abs(p[:, 1] - 0.150 * k))
            m, up = stitches(e - 0.0055, p[:, 0] + p[:, 1])
            return mix(np.tile(LEATHER_D * 1.15, (len(p), 1)), thread, m), up
        r.attach(mesh("ShoulderStrap" + s, lie, (a0 + a1) / 2 - v(0.05, 0.08, 0.10), (a0 + a1) / 2 + v(0.05, 0.08, 0.08), 0.0052, strap_c), r.along(["chest", "shoulder." + s, "upper_arm." + s], (0.03, 0.05)), mats["leather"])
    zip_x = next(x for x in np.linspace(0.24, 0.05, 380) if jacket(np.array([[x, 0.012, 0.930]]))[0] <= 0)
    pull = add(0.001, cap((zip_x + 0.004, 0.012, 0.932), (zip_x + 0.006, 0.012, 0.920), 0.0062), ring((zip_x + 0.007, 0.012, 0.906), 0.0075, 0.0026, rot(0, 90, 0), (1.6, 1)))
    r.attach(mesh("ZipPull", pull, (zip_x - 0.03, -0.02, 0.87), (zip_x + 0.04, 0.04, 0.96), 0.0032, BRASS), "chest", mats["metal"])
    knit = lambda c, d: (lambda p, n: (mix(np.tile(c, (len(p), 1)), d, 0.5 + 0.5 * np.sin(np.arctan2(p[:, 1], p[:, 0]) * 60)), 0.0040 * np.sin(np.arctan2(p[:, 1], p[:, 0]) * 60)))
    band = rough(squash(ring((0.004, 0, 0.0), 0.150, 0.026, None, (0.93, 1.08)), (0, 0, 0), (1, 1, 1.35)), 0, 1)
    hem = lambda p: band(p - v(0, 0, 0.672))
    r.attach(mesh("Hem", hem, (-0.22, -0.22, 0.60), (0.22, 0.22, 0.75), 0.008, knit(HEM, HEM * 0.6)), torso_weights(r), mats["cloth"])
    collar = rough(add(0.03, ring((-0.012, 0, 1.045), 0.130, 0.040, rot(0, 12, 0), (0.95, 1.12)), mirror(egg((0.105, 0.062, 1.005), (0.036, 0.055, 0.055), rot(25, 0, 0)))), 0.0050, 58)
    r.attach(mesh("Collar", collar, (-0.21, -0.23, 0.90), (0.21, 0.23, 1.16), 0.008,
                  lambda p, n: mix(np.tile(FLEECE, (len(p), 1)), FLEECE * 0.84, ramp(noise(p * 16, 5), 0, 0.3))), "chest", mats["fleece"])
    for s, k in SIDES:
        c, d = r.head["hand." + s], r.dir("forearm." + s)
        q = between_z(d)
        cuff = rough(squash_local(ring((0, 0, 0), 0.058, 0.026), c - d * 0.022, q), 0.0035, 60)
        _, fd, fe, fn = arm_frame(r, s)

        def glove_color(p, n, c=c, fd=fd, fe=fe, fn=fn):
            a, b, deep = (p - c) @ fd / 1.22, (p - c) @ fe / 1.22, (p - c) @ fn / 1.22
            col = mix(np.tile(TAN, (len(p), 1)), TAN * 0.70, ramp(deep, -0.005, 0.035) * 0.6)
            h = np.zeros(len(p))
            back = ramp(-n @ fn, 0.15, 0.45)
            for o in (-0.036, 0.0, 0.036):
                k, deep_ = seam(b - o * (0.6 + a * 6), 0.0026)
                on = back * ramp(a, 0.008, 0.014) * ramp(0.064 - a, 0, 0.004)
                col, h = mix(col, TAN * 0.35, k * on * 0.9), h + deep_ * on
                for e in (-0.0055, 0.0055):
                    k, up = stitches(b - o * (0.6 + a * 6) - e, a)
                    col, h = mix(col, GLOVE_T, k * on), h + up * on
            # Padding over the knuckles.
            pad = ramp(0.0135 - np.abs(a - 0.078), 0, 0.003) * back * ramp(0.066 - np.abs(b), 0, 0.004)
            col, h = mix(col, TAN * 0.84, pad), h + 0.0030 * pad
            for o in (0.0655, 0.0905):
                k, deep_ = seam(a - o, 0.0022)
                col, h = mix(col, TAN * 0.4, k * back * 0.7), h + deep_ * back
            return col, h
        r.attach(mesh("Cuff" + s, cuff, c - 0.12, c + 0.12, 0.007, FLEECE), "forearm." + s, mats["fleece"])
        w0 = r.head["hand." + s]
        for shape, kind, size in (("palm.", {"spread": True}, 1.22), ("fist.", {"fist": True}, 1.24)):
            r.attach(mesh("Glove" + shape[:-1] + s, hand(r, s, size, **kind), w0 + v(-0.18, -0.09 if k > 0 else -0.28, -0.28), w0 + v(0.24, 0.28 if k > 0 else 0.09, 0.09), 0.0070,
                          glove_color), shape + s, mats["glove"])
    pistol(r, mats)
    # --- Trousers, belt and harness ---
    pelvis = egg((0, 0, 0.625), (0.135, 0.158, 0.095))
    legs = []
    for s, k in SIDES:
        a, b, c = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        legs.append(path([a, b, c + v(0, 0, 0.07)], [0.094, 0.082, 0.078]))
    trousers = rough(split_legs(add(0.035, pelvis, add(0, *legs)), r), 0.005, 21, 2.0)
    cargo = mirror(box((0.0, M["hip_w"] + 0.092, 0.47), (0.052, 0.022, 0.05), None, 0.014))
    lid_ = mirror(box((0.0, M["hip_w"] + 0.096, 0.512), (0.058, 0.024, 0.018), None, 0.006))
    knees = leg_folds(r, 0.0120, 0.0095, 0.090, 4)
    # And where they are stuffed into the boots.
    stuffed = [creases(v(r.head["foot." + s][0], r.head["foot." + s][1], 0.262), (0, 0, -1), (1, 0.3 * k, 0), 0.062, 0.0100, 3.2, 2 + k, 0.7) for s, k in SIDES]
    creases_ = lambda p: knees(p) + sum(f(p) for f in stuffed)
    legs_ = trousers
    trousers = lambda p: add(0.003, add(0.008, lambda q: legs_(q) + creases_(q), cargo), lid_)(p)

    def trouser_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c = mix(np.tile(OLIVE, (len(p), 1)), OLIVE_D, ramp(-n[:, 2], 0.1, 0.9) * 0.7)
        h = np.zeros(len(p))
        hand_ = SEAM

        line = lambda c, h, d, along, on: sewn(c, h, d, along, OLIVE_D * 0.55, hand_, on)
        outer = (a > M["hip_w"] + 0.02)
        clear = 1 - ramp(0.006 - np.minimum(cargo(p), lid_(p)), 0, 0.003)
        c, h = line(c, h, x + 0.012, z, outer * clear)
        for f in (cargo, lid_):
            k = np.exp(-((f(p) - 0.0015) / 0.003) ** 2) * ramp(a, M["hip_w"] + 0.06, M["hip_w"] + 0.08)
            c = mix(c, OLIVE_D * 0.5, k * 0.7)
        for lo, hi, half in ((0.42, 0.494, 0.052), (0.494, 0.530, 0.058)):
            e = np.minimum(np.minimum(z - lo, hi - z), half - np.abs(x))
            k, up = stitches(e - 0.0060, x + z)
            on = ramp(a, M["hip_w"] + 0.095, M["hip_w"] + 0.105) * (e > 0)
            c, h = mix(c, hand_, k * on), h + up * on
        # Knees made double.
        knee = np.maximum(np.abs(a - M["hip_w"] - 0.005) - 0.052, np.abs(z - 0.375) - 0.058)
        on = ramp(x, 0.02, 0.03)
        c, h = mix(c, OLIVE * 0.88, ramp(-knee, 0, 0.002) * on), h + 0.0016 * ramp(-knee, -0.001, 0.002) * on
        for o in (0.005, 0.012):
            k, up = stitches(-knee - o, a + z)
            c, h = mix(c, hand_, k * on), h + up * on
        c, h = line(c, h, z - 0.655, np.arctan2(p[:, 1], x) * 0.14, 1.0)
        return c, h
    r.attach(mesh("Trousers", trousers, (-0.2, -0.27, 0.12), (0.2, 0.27, 0.76), 0.0096, trouser_color), leg_weights(r), mats["cloth"])
    for s, k in SIDES:
        hp = r.head["thigh." + s]
        st = ring(hp + v(0, 0.003 * k, -0.075), 0.093, 0.013, rot(12 * k, 0, 0))
        web = WEB

        def web_color(p, n, o=hp):
            k, up = stitches(np.abs((p - o - v(0, 0.003 * (1 if o[1] > 0 else -1), -0.075))[:, 2]) - 0.0085, np.arctan2(p[:, 1] - o[1], p[:, 0]) * 0.09)
            return mix(np.tile(web, (len(p), 1)), web * 0.45, k), up
        r.attach(mesh("LegStrap" + s, squash(st, hp + v(0, 0, -0.075), (1, 1, 1.35)), hp + v(-0.14, -0.14, -0.14), hp + v(0.14, 0.14, 0.0), 0.0062, web_color), "thigh." + s, mats["cloth"])
        o = hp + v(0.098, 0.0, -0.075)
        r.attach(mesh("LegBuckle" + s, cut(box(o, (0.008, 0.020, 0.023), rot(12 * k, 0, 0), 0.003), box(o, (0.03, 0.011, 0.013), rot(12 * k, 0, 0), 0.002), 0.002), o - 0.04, o + 0.04, 0.0040, STEEL), "thigh." + s, mats["metal"])

    # --- Boots ---
    for s, k in SIDES:
        a = r.head["foot." + s]
        y = a[1]
        shaft = add(0.02, cap((a[0], y, 0.12), (a[0], y, 0.235), 0.078, 0.086), ring((a[0], y, 0.245), 0.074, 0.018))
        foot = add(0.045, egg((0.035, y, 0.075), (0.13, 0.078, 0.068)), egg((0.125, y + 0.008 * k, 0.066), (0.088, 0.084, 0.062)))
        boot = both(add(0.04, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        sole = lambda p: ramp(0.034 - p[:, 2], -0.003, 0.003)
        tread = lambda p: ramp(np.sin(p[:, 0] * 250), 0.2, 0.7) * ramp(0.022 - p[:, 2], 0, 0.003)
        full = lambda p, b=boot, so=sole: b(p) - 0.008 * so(p) + 0.005 * tread(p) * ramp(np.abs(b(p)), 0.02, 0.0)
        toe_ = lambda p, y=y: p[:, 0] - 0.108 + 7.0 * (p[:, 1] - y) ** 2
        tongue_ = lambda p, y=y: np.abs(p[:, 1] - y) - 0.026 - 0.10 * np.maximum(p[:, 0] - 0.02, 0)

        def boot_color(p, n, so=sole, y=y, toe_=toe_, tongue_=tongue_):
            x, z = p[:, 0], p[:, 2]
            c = mix(np.tile(BOOT * 1.15, (len(p), 1)), BOOT_TOP, ramp(z, 0.228, 0.231))
            h = np.zeros(len(p))
            up_ = ramp(z, 0.040, 0.043)
            for d, along, on in ((toe_(p), p[:, 1], up_), (z - 0.228, np.arctan2(p[:, 1] - y, x) * 0.08, 1.0), (x + 0.060, z, up_ * (z < 0.225)), (tongue_(p), z + x, up_ * (x > 0.0) * (toe_(p) < -0.012) * (z < 0.225))):
                k, deep = seam(d, 0.0028)
                c, h = mix(c, INK * 0.8, k * on * 0.9), h + deep * on
                for o in (-0.0065, -0.0125):
                    k, up = stitches(d - o, along)
                    c, h = mix(c, BOOT_T, k * on), h + up * on
            inner = ramp(-tongue_(p), 0.001, 0.003) * up_ * ramp(x, 0.0, 0.01) * ramp(-toe_(p), 0.012, 0.016) * ramp(0.225 - z, 0, 0.003)
            c, h = mix(c, BOOT * 0.7, inner), h - 0.0020 * inner
            c = mix(c, INK * 1.1, so(p))
            k, up = stitches(z - 0.0365, np.arctan2(p[:, 1] - y, x - 0.04) * 0.10, 0.012, 0.0022)
            return mix(c, SOLE_T, k), h + up
        r.attach(mesh("Boot" + s, full, (-0.16, y - 0.13, -0.01), (0.26, y + 0.13, 0.29), 0.0080, boot_color), r.along(["shin." + s, "foot." + s], (0.035,)), mats["boot"])
        # Laces, crossed over the tongue, and a buckled strap round the ankle.
        front_ = lambda z, dy: next(v(x, y + dy, z) for x in np.linspace(0.20, 0.0, 500) if boot(np.array([[x, y + dy, z]]))[0] <= -0.001)
        rungs = [front_(z, 0.0)[0] for z in (0.135, 0.160, 0.185, 0.210)]
        laces = []
        for i, z in enumerate((0.128, 0.150, 0.172, 0.194, 0.214)):
            for d in (-1, 1):
                a_, b_ = front_(z, -0.030 * d), front_(min(z + 0.016, 0.224), 0.030 * d)
                m_ = front_(z + 0.008, 0.0)
                laces.append(path([a_, m_ + v(0.003, 0, 0), b_], [0.0050, 0.0050, 0.0050]))
        knot_ = front_(0.224, 0.0) + v(0.006, 0, 0)
        for d in (-1, 1):
            laces.append(path([knot_, knot_ + v(0.012, 0.026 * d, 0.010), knot_ + v(0.014, 0.034 * d, -0.010), knot_ + v(0.004, 0.006 * d, -0.002)], [0.0046] * 4))
            laces.append(path([knot_, knot_ + v(0.012, 0.012 * d, -0.022), knot_ + v(0.014, 0.018 * d, -0.040)], [0.0044, 0.0042, 0.0050]))
        r.attach(mesh("Laces" + s, add(0.0008, *laces), (0.0, y - 0.06, 0.10), (0.18, y + 0.06, 0.26), 0.0038, LACE), r.along(["shin." + s, "foot." + s], (0.035,)), mats["scarf"])

    # --- Scarf ---
    wrap = rough(add(0.02, ring((0.0, 0, 1.095), 0.112, 0.036, rot(0, 9, 0)), ring((0.012, 0, 1.062), 0.120, 0.028, rot(4, 15, 0))), 0.005, 40)
    r.attach(mesh("Scarf", wrap, (-0.2, -0.2, 0.98), (0.2, 0.2, 1.18), 0.0075, lambda p, n: mix(np.tile(SCARF, (len(p), 1)), SCARF * 0.6, ramp(-n[:, 2], 0, 1))), "chest", mats["scarf"])
    pts = [r.head["scarf1"], r.head["scarf2"], r.head["scarf3"], r.tail["scarf3"]]
    tail = squash(path(pts, [0.035, 0.046, 0.054, 0.060]), (-0.3, 0.04, 1.0), (1, 0.30, 1))
    tail = rough(tail, 0.004, 26)
    end_, way_ = pts[3], (pts[3] - pts[2]) / np.linalg.norm(pts[3] - pts[2])
    across = np.cross(way_, v(0, 1, 0))
    fringe = add(0.002, *[path([end_ + way_ * 0.040 + across * d, end_ + way_ * 0.075 + across * d * 1.08 + v(0, 0.004 * (i % 2), 0), end_ + way_ * 0.108 + across * d * 1.14], [0.0075, 0.0068, 0.0082]) for i, d in enumerate(np.linspace(-0.046, 0.046, 8))])
    tail_ = tail
    tail = add(0.003, both(tail_, plane(end_ + way_ * 0.046, way_), 0.004), fringe)
    stripe = lambda p: np.maximum(ramp(-np.abs((p - end_) @ way_ + 0.055), -0.0155, -0.0145), ramp(-np.abs((p - end_) @ way_ + 0.088), -0.0065, -0.0055))
    r.attach(mesh("ScarfTail", tail, (-0.66, -0.06, 0.78), (-0.06, 0.14, 1.14), 0.0066,
                  lambda p, n: mix(np.tile(SCARF, (len(p), 1)), SCARF_S, stripe(p))), r.along(["chest", "scarf1", "scarf2", "scarf3"], (0.02, 0.05, 0.05)), mats["scarf"])

    # --- Tail ---
    pts = [r.head["tail1"] + v(0.04, 0, -0.01), r.head["tail2"], r.head["tail3"], r.tail["tail3"]]
    tl = path(pts, [0.036, 0.034, 0.030, 0.016])
    tail_color = lambda p, n: mix(mix(np.tile(FUR, (len(p), 1)), DARK, ramp(p[:, 2], 0.70, 0.76)), CREAM, ramp(p[:, 2], 0.82, 0.85))
    tail_w = r.along(["hips", "tail1", "tail2", "tail3"], (0.02, 0.05, 0.05))
    brush = r.attach(mesh("Tail", tl, (-0.45, -0.07, 0.58), (-0.04, 0.07, 0.96), 0.008, tail_color), tail_w, mats["fur"])
    grow_on(r, brush, tail_w, tail_color, mats["fur"], lambda p, n: ramp(-p[:, 0], 0.16, 0.22), lambda p, n: mix(np.tile(pts[2] - pts[1], (len(p), 1)), pts[3] - pts[2], ramp(p[:, 2], 0.70, 0.80)), lambda p, n: 0.036 + 0.022 * ramp(p[:, 2], 0.76, 0.86), 0.36, 0.0170, 22.0, 0.2, 6)
    bigger(BIG_HEAD, ("Head", "Nose", "Eye", "FlightCap", "Goggle"))
    return r
