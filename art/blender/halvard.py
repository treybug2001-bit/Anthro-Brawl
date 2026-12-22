"""Halvard: wolf, secret agent. Black suit, sunglasses and a longsword. The swordfighter."""
from parts import *
from rig import Rig

FUR, DARK, PALE = hexc("#8b95a1"), hexc("#3f4752"), hexc("#e9ecec")
SUIT, SUIT_D, SATIN, SHOE = hexc("#23252e"), hexc("#101117"), hexc("#363947"), hexc("#17171c")
SHIRT, SHIRT_D, VIOLET, VIOLET_D = hexc("#f4f5f8"), hexc("#a9b0c2"), hexc("#5b2c92"), hexc("#33175a")
GOLD, GRIP = hexc("#d8a83e"), hexc("#2c1c1a")

M = dict(hip=0.70, waist=0.79, chest=0.95, neck=1.16, head=1.26, top=1.72, sh_w=0.200, sh_z=1.105,
         upper=0.225, fore=0.215, hand=0.13, hip_w=0.102, knee=0.42, ankle=0.14, foot=0.17, skull=(0.03, 1.44), snout=(0.21, 1.40), lying=0.19)
BIG_HEAD = enlarge((0.0, 0, 1.24), 1.10, 1.20, 1.32)

BLADE = 1.02
LEAN = math.radians(36)  # between the forearm and the blade. The wrist is straight, so this never changes.
GUARD = 0.112            # from the middle of the fist to the guard, along the blade


def grip_at(r):
    """The middle of the sword hand's fist, which way its knuckles and the edge of the blade face, and which way the blade runs, at rest."""
    w, d, e, n = arm_frame(r, "R")
    return w + d * 0.122 + n * 0.046, d * math.sin(LEAN) - e * math.cos(LEAN), d * math.cos(LEAN) + e * math.sin(LEAN)


def equip(r):
    """Tells the rig about the sword, and where the game hangs hitboxes on it: the middle of the blade and its tip."""
    hold, _, h = grip_at(r)
    r.armed, r.hold = True, hold
    r.extra = {"blade": ("hand.R", hold + h * (GUARD + BLADE * 0.50)), "tip": ("hand.R", hold + h * (GUARD + BLADE))}


def sword_hand(r):
    """A fist closed round the grip of the sword: palm behind it, four fingers wrapped round it side by side, and the
    thumb laid over them. Everything is placed on the grip itself, so nothing can stand off it or cut through it."""
    w, d, e, n = arm_frame(r, "R")
    hold, x, h = grip_at(r)
    at = lambda a, b, c: hold + x * a + n * b + h * c
    rows = (-0.064, -0.0215, 0.0215, 0.064)
    palm = add(0.022, *[cap(at(-0.040, -0.044, c), at(0.006, -0.044, c), 0.028) for c in rows])
    palm = add(0.030, palm, path([w - d * 0.03, w + d * 0.035, at(-0.012, -0.044, 0.0)], [0.045, 0.046, 0.046]))
    fingers = []
    for i, c in enumerate(rows):
        t = (0.92, 1.0, 1.04, 1.0)[i]
        fingers.append(path([at(0.004, -0.047, c), at(0.036, -0.046, c), at(0.056 * t, -0.012, c), at(0.048 * t, 0.030, c), at(0.010, 0.048, c), at(-0.028, 0.034, c)], [0.0235, 0.0250, 0.0235, 0.0225, 0.0215, 0.0195]))
    thumb = path([at(-0.044, -0.030, 0.040), at(-0.056, 0.012, 0.074), at(-0.026, 0.062, 0.072), at(0.020, 0.072, 0.050)], [0.030, 0.026, 0.0235, 0.0205])
    return add(0.006, add(0.010, palm, add(0.0015, *fingers)), thumb), rows, hold, h


def outline(points, u, w):
    """An endless bar with this polygon as its cross-section. u and w turn points into the two coordinates of the polygon."""
    a = np.array(points, dtype=np.float64)
    b = np.roll(a, -1, axis=0)

    def f(p):
        q = np.stack([u(p), w(p)], axis=1)
        d, inside = np.full(len(q), 1e9), np.zeros(len(q), dtype=bool)
        for s, t in zip(a, b):
            k, m = t - s, q - s
            c = np.clip(m @ k / (k @ k), 0, 1)
            d = np.minimum(d, np.linalg.norm(m - c[:, None] * k, axis=1))
            if s[1] != t[1]:
                inside ^= ((s[1] > q[:, 1]) != (t[1] > q[:, 1])) & (q[:, 0] < k[0] * (q[:, 1] - s[1]) / k[1] + s[0])
        return np.where(inside, -d, d)
    return f


def make():
    r = Rig("Halvard", M)
    r.chain(["tail1", "tail2", "tail3"], [(-0.13, 0, 0.72), (-0.175, 0, 0.61), (-0.190, 0, 0.48), (-0.180, 0, 0.33)], "hips")
    r.chain(["coat1", "coat2"], [(-0.13, 0, 0.78), (-0.165, 0, 0.66), (-0.185, 0, 0.53)], "hips")
    r.build()
    mats = {
        "fur": material("Fur", 0.85), "suit": material("Suit", 0.62), "satin": material("Satin", 0.34, coat=0.2), "shirt": material("Shirt", 0.8),
        "shoe": material("Shoe", 0.16, coat=0.8), "lens": material("Lens", 0.07, coat=1.0), "steel": material("Steel", 0.27, 0.92), "gold": material("Gold", 0.28, 0.95),
        "leather": material("Leather", 0.6), "eye": material("Eye", 0.12), "nose": material("Nose", 0.22),
    }
    dim = lambda c, dark, much=0.8: lambda p, n: mix(np.tile(c, (len(p), 1)), dark, ramp(-n[:, 2], 0.0, 0.9) * much)
    X, Y, Z = lambda p: p[:, 0], lambda p: p[:, 1], lambda p: p[:, 2]
    in_front = plane((0.02, 0, 0), (-1, 0, 0))

    # --- Head ---
    skull = add(0.05, egg((-0.01, 0, 1.435), (0.170, 0.150, 0.150)), egg((0.05, 0, 1.385), (0.14, 0.135, 0.105)))
    muzzle = add(0.03, cap((0.11, 0, 1.375), (0.325, 0, 1.345), 0.080, 0.048), mirror(egg((0.27, 0.028, 1.325), (0.085, 0.034, 0.038))))
    jaw = cap((0.08, 0, 1.305), (0.270, 0, 1.282), 0.052, 0.030)
    brow = mirror(egg((0.115, 0.062, 1.492), (0.062, 0.045, 0.022), rot(0, 24, 20)))
    head = add(0.028, add(0.045, skull, muzzle), brow)
    head = add(0.010, head, jaw)
    head = cut(head, box((0.27, 0, 1.297), (0.14, 0.08, 0.004), rot(0, 6, 0)), 0.010)
    ears = add(0.02, cap((-0.035, 0.088, 1.525), (-0.055, 0.128, 1.735), 0.066, 0.008), cap((-0.02, 0.055, 1.54), (-0.055, 0.128, 1.72), 0.045, 0.006))
    ears = squash(ears, (-0.045, 0.1, 1.6), (0.62, 1, 1))
    ears = cut(ears, squash(cap((0.012, 0.092, 1.545), (-0.030, 0.126, 1.70), 0.044, 0.004), (0, 0.1, 1.6), (0.7, 1, 1)), 0.008)
    tufts = [((0.02, 0.125, 1.40), (-0.055, 0.215, 1.325), 0.050), ((0.02, 0.120, 1.36), (-0.020, 0.196, 1.268), 0.050), ((-0.03, 0.125, 1.44), (-0.115, 0.205, 1.400), 0.046),
             ((0.05, 0.085, 1.31), (0.030, 0.128, 1.238), 0.045)]
    ruff = add(0.018, *[cap(a, b, c, 0.006) for a, b, c in tufts])
    neck = add(0.03, cap((-0.01, 0, 1.12), (0.0, 0, 1.33), 0.082, 0.104), cap((-0.075, 0, 1.40), (-0.05, 0, 1.27), 0.095, 0.085), *[cap((0.06 * math.cos(t), 0.07 * math.sin(t), 1.32), (0.138 * math.cos(t), 0.150 * math.sin(t), 1.252), 0.05, 0.010) for t in np.linspace(0, 2 * math.pi, 11)[:-1]])
    fur = add(0.035, head, neck)
    fur = add(0.022, fur, mirror(ears))
    fur = add(0.020, fur, mirror(ruff))
    fur = rough(fur, 0.0022, 48)

    def fur_color(p, n):
        x, y, z = p.T
        a = np.abs(y)
        c = np.tile(FUR, (len(p), 1))
        c = mix(c, DARK, ramp(z - x * 0.35 - a * 0.25, 1.40, 1.50))
        c = mix(c, DARK, ramp(z, 1.35, 1.40) * ramp(-a, -0.040, -0.020) * ramp(x, 0.05, 0.12) * 0.7)
        c = mix(c, PALE, ramp((1.375 - z) + x * 0.16 + a * 0.15, 0.035, 0.085))
        c = mix(c, PALE, ramp(-np.linalg.norm(np.stack([x - 0.15, a - 0.052, z - 1.51], axis=1), axis=1), -0.034, -0.018))
        inner = ramp(z, 1.545, 1.57) * ramp(n[:, 0], 0.45, 0.75) * ramp(-np.abs(a - 0.108), -0.034, -0.016)
        c = mix(c, hexc("#a8797a"), inner)
        c = mix(c, INK, np.exp(-((z - 1.297 + (x - 0.27) * 0.105) / 0.006) ** 2) * ramp(x, 0.12, 0.155) * 0.9)
        return c
    r.attach(mesh("Head", fur, (-0.24, -0.27, 1.06), (0.42, 0.27, 1.78), 0.0092, fur_color), r.along(["chest", "neck", "head"], (0.03, 0.05)), mats["fur"])
    nose = add(0.010, egg((0.372, 0, 1.368), (0.026, 0.036, 0.025)), cap((0.365, 0, 1.36), (0.355, 0, 1.325), 0.007))
    r.attach(mesh("Nose", nose, (0.32, -0.06, 1.29), (0.42, 0.06, 1.41), 0.0045, INK * 1.3), "head", mats["nose"])
    for s, k in SIDES:
        fang = cap((0.292, 0.026 * k, 1.312), (0.294, 0.028 * k, 1.284), 0.008, 0.002)
        r.attach(mesh("Fang" + s, fang, (0.27, 0.028 * k - 0.02, 1.27), (0.32, 0.028 * k + 0.02, 1.33), 0.0025, v(0.98, 0.97, 0.92)), "head", mats["eye"])


    # --- Sunglasses. They sit on a curve round the skull; "a" runs along it, from the bridge to the ears. ---
    curve = egg((-0.010, 0, 1.44), (0.200, 0.176, 0.40))
    side = lambda p: np.arctan2(np.abs(p[:, 1]), p[:, 0] + 0.01) * 0.185
    pane = outline([(0.042, 1.476), (0.146, 1.486), (0.145, 1.428), (0.120, 1.404), (0.094, 1.406), (0.064, 1.440)], side, Z)
    lens = both(lambda p: np.abs(curve(p)) - 0.0045, grow(pane, 0.010), 0.002)
    rim = both(lambda p: np.abs(curve(p)) - 0.0090, lambda p: np.maximum(-(pane(p) - 0.006), pane(p) - 0.0175 - 0.006 * ramp(p[:, 2], 1.45, 1.49)), 0.003)
    arm = outline([(0.155, 1.490), (0.160, 1.470), (0.330, 1.474), (0.330, 1.487)], side, Z)
    bridge = outline([(-0.05, 1.476), (0.05, 1.476), (0.05, 1.462), (-0.05, 1.462)], side, Z)
    rim = add(0.004, rim, both(lambda p: np.abs(curve(p)) - 0.0065, add(0, grow(arm, 0.002), grow(bridge, 0.002)), 0.002))

    def lens_color(p, n):
        c = mix(np.tile(hexc("#07080d"), (len(p), 1)), hexc("#2b2747"), ramp(1.45 - p[:, 2], 0.0, 0.05))
        slant = side(p) + (p[:, 2] - 1.44) * 0.9
        return mix(c, hexc("#c3cdf0"), np.maximum(ramp(-np.abs(slant - 0.086), -0.0115, -0.0070), ramp(-np.abs(slant - 0.111), -0.0062, -0.0022)) * 0.7)
    r.attach(mesh("ShadesLens", lens, (0.0, -0.20, 1.38), (0.22, 0.20, 1.52), 0.0030, lens_color), "head", mats["lens"])
    r.attach(mesh("ShadesRim", rim, (-0.08, -0.20, 1.37), (0.22, 0.20, 1.53), 0.0036, hexc("#0c0c11")), "head", mats["shoe"])

    # An earpiece: its coiled wire runs from his right ear down into the collar.
    line = lambda t: v(-0.040 - 0.026 * t, -0.148 + 0.044 * t, 1.475 - 0.285 * t)
    coil = [line(t) + v(0.011 * math.cos(t * 62), 0.0, 0.0) + v(0, 0.011 * math.sin(t * 62), 0) for t in np.linspace(0, 1, 74)]
    r.attach(mesh("Shades" + "Wire", path(coil, [0.0045] * len(coil)), (-0.11, -0.19, 1.16), (0.0, -0.09, 1.50), 0.0040, hexc("#d7dbe6")), r.along(["chest", "neck", "head"], (0.03, 0.05)), mats["shirt"])

    # --- Suit. Jacket, sleeves and skirts are one piece. ---
    torso = add(0.08, egg((0.008, 0, 1.040), (0.172, 0.206, 0.175)), egg((0.0, 0, 0.86), (0.122, 0.142, 0.16)))
    torso = add(0.05, torso, mirror(egg((-0.006, 0.164, 1.124), (0.086, 0.088, 0.048), rot(-14, 0, 0))))
    sleeves, cuffs = [], []
    for s, k in SIDES:
        a, b, c, d = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s], r.dir("forearm." + s)
        sleeves.append(both(path([a + v(0, -0.02 * k, 0.006), b, c], [0.088, 0.071, 0.063]), plane(c - d * 0.030, d), 0.006))
        cuffs.append(both(cap(c - d * 0.08, c + d * 0.02, 0.0535), plane(c - d * 0.006, d), 0.005))
    arms = add(0, *sleeves)

    def skirt(p):
        z = p[:, 2]
        t = np.clip((0.86 - z) / 0.26, 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0] + 0.012)
        rad = np.hypot((p[:, 0] + 0.012) / 0.94, p[:, 1] / 1.08) - (0.139 + 0.046 * t + 0.006 * np.sin(np.pi * t) + 0.004 * t * np.cos(ang * 11))
        # Cut away in front, and slit behind where his tail comes out.
        front = (0.03 + 0.62 * t ** 1.4 - np.abs(ang)) * 0.16
        slit = (0.010 + 0.052 * ramp(0.82 - z, 0.0, 0.11) - np.abs(p[:, 1])) - 9.0 * (p[:, 0] > 0)
        hem = (0.585 + 0.030 * np.cos(ang)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.0095, np.maximum(front, slit)), np.maximum(z - 0.86, hem)) * 0.8
    vee = [(0.0, 0.888), (0.082, 1.150), (0.075, 1.24), (-0.075, 1.24), (-0.082, 1.150)]
    opening = both(outline(vee, Y, Z), in_front)
    solid = both(torso, plane((0, 0, 0.80), (0, 0, -1)), 0.02)
    jacket = add(0.034, add(0.050, rough(solid, 0.0016, 19), rough(arms, 0.0028, 27)), skirt)
    jacket = cut(jacket, opening, 0.003)

    def suit_color(p, n):
        c = mix(np.tile(SUIT, (len(p), 1)), SUIT_D, ramp(-n[:, 2], 0.0, 0.9) * 0.85)
        inside = ramp(-(n[:, 0] * (p[:, 0] + 0.012) + n[:, 1] * p[:, 1]) / np.maximum(np.hypot(p[:, 0] + 0.012, p[:, 1]), 0.02), 0.15, 0.45) * ramp(0.80 - p[:, 2], 0.0, 0.02) * (np.hypot(p[:, 0], p[:, 1]) < 0.24)
        return mix(c, VIOLET, inside)

    def suit_w(p):
        out = body_weights(r, torso, arms)(p)
        hips = out.pop("hips")
        t = ramp(0.79 - p[:, 2], 0.0, 0.19)
        back, left = ramp(-p[:, 0], -0.05, 0.12), ramp(p[:, 1], -0.05, 0.05)
        two = ramp(0.66 - p[:, 2], -0.05, 0.05)
        out["hips"] = hips * (1 - t)
        out["coat1"], out["coat2"] = hips * t * back * (1 - two), hips * t * back * two
        out["thigh.L"], out["thigh.R"] = hips * t * (1 - back) * left, hips * t * (1 - back) * (1 - left)
        return out
    r.attach(mesh("Jacket", jacket, (-0.24, -0.60, 0.54), (0.24, 0.60, 1.27), 0.0085, suit_color), suit_w, mats["suit"])
    r.attach(mesh("ShirtCuffs", add(0, *cuffs), *span(r.head["hand.L"], r.head["hand.R"], pad=0.13), 0.0070, dim(SHIRT, SHIRT_D)), arm_weights(r), mats["shirt"])

    upper = r.along(["spine", "chest"], (0.05,))
    on = lambda lo, hi, f=torso: lambda p: np.abs(f(p) - (lo + hi) / 2) - (hi - lo) / 2   # a layer on the chest, between two distances from it
    front = both(grow(torso, -0.010), both(outline([(0.0, 0.86), (0.092, 1.15), (0.085, 1.22), (-0.085, 1.22), (-0.092, 1.15)], Y, Z), in_front))
    r.attach(mesh("ShirtFront", front, (-0.02, -0.13, 0.84), (0.22, 0.13, 1.24), 0.0075, dim(SHIRT, SHIRT_D)), upper, mats["shirt"])
    out_y = lambda p: np.abs(p[:, 1])
    lapel = outline([(0.0, 0.884), (0.081, 1.146), (0.090, 1.178), (0.118, 1.160), (0.100, 1.112), (0.138, 1.122), (0.120, 1.070), (0.022, 0.884)], out_y, Z)
    r.attach(mesh("Lapels", both(both(on(-0.004, 0.0095), lapel, 0.003), in_front), (-0.02, -0.17, 0.86), (0.22, 0.17, 1.21), 0.0058, dim(SATIN, SUIT_D)), upper, mats["satin"])
    tie = outline([(-0.013, 1.125), (0.013, 1.125), (0.037, 0.955), (0.0, 0.860), (-0.037, 0.955)], Y, Z)
    r.attach(mesh("Tie", both(both(on(-0.012, 0.001), tie, 0.003), in_front), (0.02, -0.06, 0.84), (0.22, 0.06, 1.15), 0.0052, dim(VIOLET_D, INK)), upper, mats["satin"])
    knot = squash_local(both(both(box((0, 0, 0), (0.017, 0.030, 0.024), None, 0.010), plane((0, 0.022, 0), (0, 1, -0.45))), plane((0, -0.022, 0), (0, -1, -0.45)), 0.006), (0.142, 0, 1.142), rot(0, -28, 0))
    r.attach(mesh("Knot", knot, (0.09, -0.05, 1.09), (0.18, 0.05, 1.19), 0.0045, dim(VIOLET_D * 1.2, INK)), "chest", mats["satin"])
    clip = both(both(on(-0.004, 0.006), outline([(-0.030, 1.010), (0.030, 1.010), (0.030, 0.999), (-0.030, 0.999)], Y, Z), 0.002), in_front)
    r.attach(mesh("TieClip", clip, (0.05, -0.05, 0.98), (0.22, 0.05, 1.03), 0.0040, GOLD), upper, mats["gold"])

    # Collars: the white one stands round the neck and folds over in two points, the black one lies behind it.
    neck_r = lambda p: np.hypot(p[:, 0] + 0.010, p[:, 1])
    lean = lambda p: p[:, 2] + (p[:, 0] + 0.010) * 0.30
    stand = lambda p: np.maximum(np.abs(neck_r(p) - 0.112) - 0.0065, np.maximum(lean(p) - 1.222, 1.10 - p[:, 2]))
    flap = both(lambda p: np.abs(neck_r(p) - (0.131 - (p[:, 2] - 1.16) * 0.22)) - 0.0085, both(outline([(0.010, 1.170), (0.070, 1.204), (0.112, 1.178), (0.060, 1.112)], out_y, Z), in_front), 0.004)
    r.attach(mesh("Collar", add(0.006, stand, flap), (-0.16, -0.17, 1.08), (0.18, 0.17, 1.26), 0.0048, dim(SHIRT, SHIRT_D)), "chest", mats["shirt"])
    behind = lambda p: np.maximum(np.maximum(np.abs(neck_r(p) - (0.131 + (1.19 - p[:, 2]) * 0.25)) - 0.0080, np.maximum(lean(p) - 1.196, 1.12 - p[:, 2])), p[:, 0] - 0.045)
    r.attach(mesh("JacketCollar", behind, (-0.19, -0.19, 1.10), (0.08, 0.19, 1.24), 0.0062, dim(SATIN, SUIT_D)), "chest", mats["satin"])

    surface = lambda y, z: v(next(x for x in np.linspace(0.26, 0.02, 480) if torso(np.array([[x, y, z]]))[0] <= 0), y, z)
    o = surface(0.0, 0.872)
    r.attach(mesh("Button", squash(ball(o + v(0.006, 0, 0), 0.014), o, (0.6, 1, 1)), o - 0.03, o + 0.03, 0.0036, SATIN), "spine", mats["satin"])
    welt = outline([(0.094, 1.022), (0.150, 1.030), (0.150, 1.042), (0.094, 1.034)], Y, Z)
    r.attach(mesh("Pocket", both(both(on(-0.002, 0.007), welt, 0.002), in_front), (0.02, 0.07, 1.0), (0.22, 0.18, 1.07), 0.0042, SATIN), "chest", mats["satin"])
    square = outline([(0.099, 1.034), (0.145, 1.040), (0.143, 1.062), (0.131, 1.052), (0.122, 1.070), (0.112, 1.050), (0.102, 1.058)], Y, Z)
    r.attach(mesh("PocketSquare", both(both(on(-0.002, 0.005), square, 0.002), in_front), (0.02, 0.07, 1.01), (0.22, 0.18, 1.09), 0.0042, VIOLET * 1.25), "chest", mats["satin"])

    # --- Trousers with a crease, and polished shoes ---
    legs = []
    for s, k in SIDES:
        hp, kn, an = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        leg = both(path([hp, kn, an - v(0, 0, 0.04)], [0.096, 0.073, 0.062]), plane((0, 0, 0.098), (0.18, 0, -1)), 0.006)
        legs.append(lambda p, f=leg, y=(hp[1] + an[1]) / 2: f(p) - 0.0075 * np.exp(-((p[:, 1] - y) / 0.010) ** 2) * (np.abs(p[:, 0]) > 0.03))
    whole = add(0.035, egg((0, 0, 0.715), (0.122, 0.146, 0.115)), add(0, *legs))
    # Thinner where the skirts always cover them, so that a deep lunge doesn't push a thigh through the cloth.
    covered = lambda p: 0.034 * ramp(np.abs(np.arctan2(p[:, 1], p[:, 0] + 0.012)), 0.95, 1.6) * ramp(p[:, 2], 0.585, 0.665) * ramp(-p[:, 2], -0.86, -0.80)
    trousers = split_legs(lambda p: whole(p) + covered(p), r)
    r.attach(mesh("Trousers", rough(trousers, 0.0020, 23, 1.0), (-0.19, -0.25, 0.07), (0.19, 0.25, 0.85), 0.0092, dim(SUIT, SUIT_D)), leg_weights(r), mats["suit"])
    for s, k in SIDES:
        an = r.head["foot." + s]
        y = an[1]
        upper_ = add(0.040, egg((0.030, y, 0.066), (0.125, 0.062, 0.058)), cap((0.09, y, 0.046), (0.205, y + 0.006 * k, 0.036), 0.052, 0.030), ball((-0.022, y, 0.100), 0.060))
        welt_ = lambda p: 0.006 * ramp(0.026 - p[:, 2], -0.003, 0.003)
        shoe = both(lambda p, f=upper_: f(p) - welt_(p), plane((0, 0, 0.003), (0, 0, -1)), 0.006)
        shoe = cut(shoe, box((0.046, y, 0.004), (0.030, 0.09, 0.009)), 0.004)
        cap_line = lambda p: np.exp(-((p[:, 0] - 0.140) / 0.0045) ** 2) * ramp(p[:, 2], 0.03, 0.04)
        r.attach(mesh("Shoe" + s, lambda p, f=shoe: f(p) + 0.003 * cap_line(p), (-0.13, y - 0.11, -0.01), (0.27, y + 0.11, 0.18), 0.0070,
                      lambda p, n: mix(mix(np.tile(SHOE, (len(p), 1)), hexc("#3a3c48"), ramp(n[:, 2], 0.3, 1.0) * 0.6), INK * 0.6, ramp(0.027 - p[:, 2], -0.002, 0.002))), "foot." + s, mats["shoe"])

    # --- Hands. Bare fur, so that the grip shows between black sleeves and a dark hilt. ---
    HAND = mix(FUR[None], PALE, np.array([0.30]))[0]
    w = r.head["hand.L"]
    r.attach(mesh("HandL", hand(r, "L", 1.14), w + v(-0.18, -0.04, -0.27), w + v(0.18, 0.26, 0.08), 0.0070, dim(HAND, DARK, 0.7)), "hand.L", mats["fur"])
    fist, rows, hold, h = sword_hand(r)
    _, x, _ = grip_at(r)
    n_ = np.cross(h, x)
    n_ = n_ if n_ @ arm_frame(r, "R")[3] > 0 else -n_

    def fist_color(p, n):
        c = dim(HAND, DARK, 0.7)(p, n)
        along, out = (p - hold) @ h, (p - hold) @ x
        gaps = np.min([np.abs(along - (a + b) / 2) for a, b in zip(rows, rows[1:])], axis=0)
        return mix(c, DARK * 0.8, ramp(-gaps, -0.0085, -0.0030) * np.maximum(ramp(out, 0.004, 0.034), ramp((p - hold) @ n_, 0.020, 0.040)) * 0.9)
    w = r.head["hand.R"]
    r.attach(mesh("SwordHand", fist, *span(w, hold - h * 0.10, hold + h * 0.10, pad=0.11), 0.0046, fist_color), "hand.R", mats["fur"])

    # --- Sword. It runs on from the arm at the same angle always, and the fist above is closed round its grip. ---
    q = np.stack([x, np.cross(h, x), h], axis=1)  # local Z runs up the blade
    L, G = BLADE, GUARD
    # The blade is too thin for the field mesher, so it is built from flat facets.
    prof = []
    for z, hw, th in ((G - 0.01, 0.050, 0.0165), (G + L * 0.62, 0.042, 0.0135), (G + L * 0.88, 0.034, 0.0105), (G + L, 0.0008, 0.0008)):
        prof.append([(hw, 0, z), (hw * 0.25, th, z), (-hw * 0.25, th, z), (-hw, 0, z), (-hw * 0.25, -th, z), (hw * 0.25, -th, z)])
    verts, faces, cols = [], [], []
    for j in range(3):
        for i in range(6):
            i2 = (i + 1) % 6
            faces.append(tuple(range(len(verts), len(verts) + 4)))
            verts += [hold + q @ v(*c) for c in (prof[j][i], prof[j][i2], prof[j + 1][i2], prof[j + 1][i])]
            cols += [hexc("#8fa3b8") if i in (1, 4) else hexc("#eef3f8")] * 4
    blade = poly("Blade", verts, faces)
    paint(blade, np.array(cols))
    blade.data.polygons.foreach_set("use_smooth", [False] * len(blade.data.polygons))
    r.attach(blade, "hand.R", mats["steel"])
    guard = add(0.012, path([(-0.125, 0, G + 0.030), (-0.06, 0, G), (0.06, 0, G), (0.125, 0, G + 0.030)], [0.011, 0.016, 0.016, 0.011]), ball((0, 0, G + 0.002), 0.027))
    pommel = add(0.008, ball((0, 0, -0.140), 0.029), ring((0, 0, -0.110), 0.017, 0.008))
    r.attach(mesh("Hilt", squash_local(add(0, guard, pommel), hold, q), *span(hold - h * 0.18, hold + h * 0.18, pad=0.15), 0.0058, GOLD), "hand.R", mats["gold"])
    grip = lambda p: cap((0, 0, -0.115), (0, 0, G), 0.0205)(p) - 0.0022 * np.sin(p[:, 2] * 260 + np.arctan2(p[:, 1], p[:, 0]))
    r.attach(mesh("Grip", squash_local(grip, hold, q), *span(hold - h * 0.12, hold + h * 0.12, pad=0.03), 0.0050, GRIP), "hand.R", mats["leather"])

    # --- Tail ---
    pts = [r.head["tail1"] + v(0.05, 0, 0.0), r.head["tail2"], r.head["tail3"], r.tail["tail3"]]
    tail = rough(path(pts, [0.030, 0.046, 0.050, 0.010]), 0.006, 42)
    r.attach(mesh("Tail", tail, (-0.29, -0.11, 0.28), (-0.02, 0.11, 0.80), 0.0095, lambda p, n: mix(mix(np.tile(FUR, (len(p), 1)), DARK, ramp(n[:, 2], 0.0, 0.8)), PALE, ramp(0.43 - p[:, 2], 0.0, 0.04))),
             r.along(["hips", "tail1", "tail2", "tail3"], (0.02, 0.06, 0.06)), mats["fur"])
    bigger(BIG_HEAD, ("Head", "Nose", "Fang", "Shades"))
    return r
