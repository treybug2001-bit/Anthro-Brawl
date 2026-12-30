"""Halvard: wolf, secret agent. Black suit, sunglasses and a longsword. The swordfighter."""
from parts import *
from rig import Rig

FUR, DARK, PALE = hexc("#8b95a1"), hexc("#3f4752"), hexc("#e9ecec")
SUIT, SUIT_D, SATIN, SHOE = hexc("#2d303c"), hexc("#14151c"), hexc("#50556a"), hexc("#17171c")
SHIRT, SHIRT_D, VIOLET, VIOLET_D = hexc("#f4f5f8"), hexc("#a9b0c2"), hexc("#5b2c92"), hexc("#33175a")
GOLD, GRIP = hexc("#d8a83e"), hexc("#2c1c1a")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
THREAD, STRIPE, GLINT, WELT = hexc("#4f5368"), hexc("#b9a4e6"), hexc("#d9c4ff"), hexc("#a08a68")
RIM, RIM_L, SHOE_L, SHOE_RUB = hexc("#16161d"), hexc("#c9ccd8"), hexc("#3a3c48"), hexc("#4a4a55")
# The same as another colour, unless a set says otherwise.
SAME = {"TROUSERS": "SUIT", "TROUSERS_D": "SUIT_D", "LAPEL": "SATIN", "LINING": "VIOLET", "TIE": "VIOLET", "TIE_D": "VIOLET_D", "SQUARE": "VIOLET", "GEM": "VIOLET"}
TROUSERS, TROUSERS_D, LAPEL = SUIT, SUIT_D, SATIN
LINING, TIE, TIE_D, SQUARE, GEM = VIOLET, VIOLET, VIOLET_D, VIOLET, VIOLET

M = dict(hip=0.70, waist=0.79, chest=0.95, neck=1.16, head=1.26, top=1.72, sh_w=0.200, sh_z=1.105,
         upper=0.225, fore=0.215, hand=0.13, hip_w=0.102, knee=0.42, ankle=0.14, foot=0.17, skull=(0.03, 1.44), snout=(0.21, 1.40), lying=0.19)
BIG_HEAD = enlarge((0.0, 0, 1.24), 1.10, 1.05, 1.12)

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


def make():
    r = Rig("Halvard", M)
    r.chain(["tail1", "tail2", "tail3"], [(-0.13, 0, 0.72), (-0.175, 0, 0.61), (-0.190, 0, 0.48), (-0.180, 0, 0.33)], "hips")
    r.chain(["coat1", "coat2"], [(-0.13, 0, 0.78), (-0.165, 0, 0.66), (-0.185, 0, 0.53)], "hips")
    face_bones(r, BIG_HEAD, (0.045, 0, 1.325), (0.112, 0.067, 1.446), (0.110, 0.066, 1.525), (0.160, 0.072, 1.312), (0.285, 0.045, 1.325), (1, 0.22, 0))
    r.bone("shades", BIG_HEAD(v(0.10, 0, 1.45)), BIG_HEAD(v(0.16, 0, 1.45)), "head")
    for s, k in SIDES:
        r.bone("ear." + s, BIG_HEAD(v(-0.035, 0.085 * k, 1.545)), BIG_HEAD(v(-0.050, 0.125 * k, 1.70)), "head")
    r.build()
    mats = {
        "fur": stuff("Fur", fur((-0.80, 0, -0.60), (-0.2, 0, -1))), "coat": stuff("Coat", fur((-0.25, 0, -1), (-1, 0, -0.3), 50.0, 15.0, 1.2, 1.2)), "suit": stuff("Suit", cloth(0.0150, 0.4, 0.8, 0.10, True)),
        "satin": stuff("Satin", cloth(0.0060, 0.5, 0.5)), "shirt": stuff("Shirt", cloth(0.0070, 0.35, 0.8, 0.05)), "shoe": stuff("Shoe", leather(80.0, 0.45, SHOE_RUB, 0.40, 0.5)),
        "rim": stuff("Rim", plain(0.5)), "lens": stuff("Lens", plain(0.3), 0.7), "steel": stuff("Steel", metal(1.12, 0.8, 0.30), 0.5, 0.45), "gold": stuff("Gold", metal(), 0.6, 0.4),
        "leather": stuff("Leather", leather(120.0)), "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)), "nose": stuff("Nose", hide(170.0)),
    }
    dim = lambda c, dark, much=0.8: lambda p, n: mix(np.tile(c, (len(p), 1)), dark, ramp(-n[:, 2], 0.0, 0.9) * much)
    X, Y, Z = lambda p: p[:, 0], lambda p: p[:, 1], lambda p: p[:, 2]
    in_front = plane((0.02, 0, 0), (-1, 0, 0))

    # --- Head ---
    skull = add(0.05, egg((-0.01, 0, 1.435), (0.170, 0.150, 0.150)), egg((0.05, 0, 1.385), (0.14, 0.135, 0.105)))
    muzzle = add(0.03, cap((0.11, 0, 1.375), (0.325, 0, 1.345), 0.080, 0.048), mirror(egg((0.27, 0.028, 1.325), (0.085, 0.034, 0.038))))
    jaw = add(0.03, cap((0.08, 0, 1.305), (0.262, 0, 1.280), 0.052, 0.034), egg((0.262, 0, 1.268), (0.058, 0.040, 0.032)))
    ridge = mirror(egg((0.115, 0.062, 1.492), (0.062, 0.045, 0.022), rot(0, 24, 20)))
    head = add(0.028, add(0.045, skull, muzzle), ridge)
    head = add(0.026, head, jaw)
    head = cut(head, mirror(ball((0.126, 0.067, 1.446), 0.040)), 0.010)
    line_z = lambda x: 1.301 - (x - 0.27) * 0.12 + 0.016 * ramp(0.205 - x, 0.0, 0.06)
    lips = lambda p: p[:, 2] - line_z(p[:, 0]) - 0.012 * np.exp(-(p[:, 1] / 0.012) ** 2) * ramp(p[:, 0], 0.28, 0.32)
    hollow = squash(cap((0.130, 0, 1.305), (0.268, 0, 1.296), 0.037, 0.019), (0.2, 0, 1.300), (1, 1.0, 0.72))
    mouth = Mouth(head, (0.045, 0, 1.325), lips, 0.152, hollow, hexc("#1d1719"))
    head = mouth.head
    ears = add(0.02, cap((-0.035, 0.088, 1.525), (-0.055, 0.128, 1.735), 0.066, 0.008), cap((-0.02, 0.055, 1.54), (-0.055, 0.128, 1.72), 0.045, 0.006))
    ears = squash(ears, (-0.045, 0.1, 1.6), (0.62, 1, 1))
    ears = cut(ears, squash(cap((0.012, 0.092, 1.545), (-0.030, 0.126, 1.70), 0.044, 0.004), (0, 0.1, 1.6), (0.7, 1, 1)), 0.008)
    tufts = [((0.02, 0.125, 1.40), (-0.055, 0.215, 1.325), 0.050), ((0.02, 0.120, 1.36), (-0.020, 0.196, 1.268), 0.050), ((-0.03, 0.125, 1.44), (-0.115, 0.205, 1.400), 0.046),
             ((0.05, 0.085, 1.31), (0.030, 0.128, 1.238), 0.045)]
    ruff = add(0.018, *[cap(a, b, c, 0.006) for a, b, c in tufts])
    neck = add(0.03, cap((-0.01, 0, 1.12), (0.0, 0, 1.33), 0.082, 0.104), cap((-0.075, 0, 1.40), (-0.05, 0, 1.27), 0.095, 0.085), *[cap((0.06 * math.cos(t), 0.07 * math.sin(t), 1.32), ((0.138 - 0.026 * max(math.cos(t), 0) ** 4) * math.cos(t), 0.150 * math.sin(t), 1.252), 0.05, 0.010) for t in np.linspace(0, 2 * math.pi, 11)[:-1]])
    whole_ = add(0.030, head, neck)
    whole_ = add(0.022, whole_, mirror(ears))
    whole_ = add(0.018, whole_, mirror(ruff))

    whisker = dots([(0.236, 1.341), (0.262, 1.337), (0.287, 1.336), (0.249, 1.350), (0.277, 1.348), (0.302, 1.343)], 0.0046)

    def fur_color(p, n):
        p = mouth.closed(p)
        # Colours meet in ragged tufts.
        q = p + (0.011 * noise(p * v(34, 80, 80), 91) + 0.006 * noise(p * v(80, 170, 170), 92))[:, None]
        x, y, z = q.T
        a = np.abs(y)
        c = np.tile(FUR, (len(p), 1))
        c = mix(c, DARK, ramp(z - x * 0.35 - a * 0.25, 1.40, 1.50))
        c = mix(c, DARK, ramp(z, 1.35, 1.40) * ramp(-a, -0.040, -0.020) * ramp(x, 0.05, 0.12) * 0.7)
        c = mix(c, PALE, ramp((1.375 - z) + x * 0.16 + a * 0.15, 0.035, 0.085))
        inner = ramp(z, 1.545, 1.57) * ramp(n[:, 0], 0.45, 0.75) * ramp(-np.abs(a - 0.108), -0.034, -0.016)
        c = mix(c, hexc("#a8797a"), inner)
        # A darker mask round the eyes, a stripe along the cheek, and pepper on the muzzle.
        eyes = np.linalg.norm(np.stack([p[:, 0] - 0.13, np.abs(p[:, 1]) - 0.067, p[:, 2] - 1.446], axis=1), axis=1)
        c = mix(c, DARK * 0.45, ramp(-eyes, -0.062, -0.044) * 0.9)
        c = mix(c, DARK, ramp(-np.abs(z - 1.405 + (0.08 - x) * 0.55), -0.016, -0.004) * ramp(0.07 - x, 0, 0.04) * ramp(x, -0.08, -0.03) * 0.6)
        c = mix(c, DARK * 0.8, whisker(p[:, 0], p[:, 2]) * ramp(np.abs(p[:, 1]), 0.012, 0.022) * 0.75)
        return mouth.color(p, c)
    neck_w = r.along(["chest", "neck", "head"], (0.03, 0.05))

    def head_w(p):
        base = mouth.weights(neck_w(p), p, ((0.160, 0.072, 1.312), 0.046), ((0.285, 0.045, 1.325), 0.040))
        for s, k in SIDES:
            t = ramp(p[:, 2] + 0.25 * p[:, 0], 1.548, 1.625) * ramp(p[:, 1] * k, 0.02, 0.05)
            for n in [b for b in base if not b.startswith("ear")]:
                base[n] = base[n] * (1 - t)
            base["ear." + s] = t
        return base
    face_ = r.attach(mouth.zones(mesh("Head", whole_, (-0.24, -0.27, 1.06), (0.42, 0.27, 1.78), 0.0082, fur_color)), head_w, mats["fur"])
    # Shaggy cheeks and neck, shorter over the skull. Nothing grows on the muzzle, under the glasses, on the ears or in the collar.
    ear_ = mirror(ears)
    bare_face = lambda p: ramp(p[:, 0] + 0.35 * np.abs(p[:, 2] - 1.36), 0.090, 0.125)
    glasses = lambda p: ramp(-np.abs(p[:, 2] - 1.478 + 0.03 * p[:, 0]), -0.030, -0.016) * (p[:, 0] > -0.12)
    shaggy = lambda p, n: ramp(p[:, 2], 1.215, 1.235) * (1 - bare_face(p)) * (1 - glasses(p)) * ramp(ear_(p), 0.004, 0.012)
    low = lambda p: ramp(1.42 - p[:, 2], 0.0, 0.06)
    grow_on(r, face_, head_w, fur_color, mats["fur"], shaggy, lambda p, n: v(-0.75, 0, -0.50) + v(0.45, 0, -0.65) * low(p)[:, None] + n * v(0, 0.6, 0) * low(p)[:, None],
            lambda p, n: 0.026 + 0.036 * low(p), 0.34, lambda p, n: 0.0150 + 0.0060 * low(p), 24.0, 0.25, 11)
    nose = add(0.010, egg((0.372, 0, 1.368), (0.026, 0.036, 0.025)), cap((0.365, 0, 1.36), (0.353, 0, 1.325), 0.007))
    nose = cut(cut(nose, mirror(egg((0.392, 0.018, 1.364), (0.012, 0.009, 0.007), rot(0, 0, 30))), 0.004), box((0.398, 0, 1.352), (0.02, 0.0014, 0.026)), 0.004)
    r.attach(mesh("Nose", nose, (0.32, -0.06, 1.29), (0.42, 0.06, 1.41), 0.0038, hexc("#2b292f")), "head", mats["nose"])
    for s, k in SIDES:
        eye(r, mats, s, (0.112, 0.067, 1.446), 0.040, (1, 0.22, 0.0), DARK * 0.8)
        # They lie on the skull behind the glasses, and their hairs lie along them.
        hair = mix(FUR[None], PALE, np.array([0.55]))[0]
        root = brow(r, mats, s, on_skin(whole_, ((0.140, 0.018, 1.512), (0.138, 0.048, 1.525), (0.118, 0.080, 1.529), (0.084, 0.106, 1.521)), -0.002), [0.0080, 0.0125, 0.0115, 0.004], hair)
        grow_on(r, root, "brow." + s, hair, mats["fur"], lambda p, n: np.ones(len(p)), lambda p, n, k=k: np.tile(v(-0.35, 0.85 * k, 0.30), (len(p), 1)), 0.027, 0.34, 0.0080, 16.0, 0.35, 21, wild=12.0)
    gum = lambda x, y: float(line_z(np.array([x]))[0])
    teeth(r, mats, mouth, "TeethUp", arch(0.318, 0.190, 0.034, 13), 0.0130, lambda x, y: gum(x, y) + 0.004, "head", {4: 0.031, 8: 0.031})
    teeth(r, mats, mouth, "TeethLow", arch(0.290, 0.190, 0.027, 11), 0.0115, lambda x, y: gum(x, y) - 0.004, "jaw", {3: 0.025, 7: 0.025})
    tongue(r, mats, mouth, (0.150, 0, 1.296), (0.262, 0, 1.288), 0.027)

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
    r.attach(mesh("ShadesLens", lens, (0.0, -0.20, 1.38), (0.22, 0.20, 1.52), 0.0030, lens_color), "shades", mats["lens"])
    r.attach(mesh("ShadesRim", rim, (-0.08, -0.20, 1.37), (0.22, 0.20, 1.53), 0.0036, lambda p, n: mix(np.tile(RIM, (len(p), 1)), RIM_L, ramp(-np.hypot(side(p) - 0.172, p[:, 2] - 1.479), -0.0050, -0.0036))), "shades", mats["rim"])

    # --- Suit. Jacket, sleeves and skirts are one piece. ---
    torso = add(0.08, egg((0.008, 0, 1.040), (0.172, 0.206, 0.175)), egg((0.0, 0, 0.86), (0.122, 0.142, 0.16)))
    torso = add(0.05, torso, mirror(egg((-0.006, 0.164, 1.124), (0.086, 0.088, 0.048), rot(-14, 0, 0))))
    sleeves, cuffs = [], []
    for s, k in SIDES:
        a, b, c, d = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s], r.dir("forearm." + s)
        sleeves.append(both(path([a + v(0, -0.02 * k, 0.006), b, c], [0.088, 0.071, 0.063]), plane(c - d * 0.030, d), 0.006))
        cuffs.append(both(cap(c - d * 0.08, c + d * 0.02, 0.0535), plane(c - d * 0.006, d), 0.005))
    arms = add(0, *sleeves)

    hang = drape((-0.012, 0), 0.84, 0.585, 0.011, 13, 2)

    def skirt(p):
        z = p[:, 2]
        t = np.clip((0.86 - z) / 0.26, 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0] + 0.012)
        rad = np.hypot((p[:, 0] + 0.012) / 0.94, p[:, 1] / 1.08) - (0.139 + 0.054 * t + 0.008 * np.sin(np.pi * t)) + hang(p)
        # Cut away in front, and slit behind where his tail comes out.
        front = (0.03 + 0.62 * t ** 1.4 - np.abs(ang)) * 0.16
        slit = (0.010 + 0.052 * ramp(0.82 - z, 0.0, 0.11) - np.abs(p[:, 1])) - 9.0 * (p[:, 0] > 0)
        hem = (0.585 + 0.030 * np.cos(ang)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.0095, np.maximum(front, slit)), np.maximum(z - 0.86, hem)) * 0.8
    vee = [(0.0, 0.888), (0.082, 1.150), (0.075, 1.24), (-0.075, 1.24), (-0.082, 1.150)]
    opening = both(outline(vee, Y, Z), in_front)
    solid = both(torso, plane((0, 0, 0.80), (0, 0, -1)), 0.02)
    jacket = add(0.034, add(0.050, rough(solid, 0.0016, 19), rough(arms, 0.0028, 27)), skirt)
    # Folds at the elbows and round the button, and flaps over the side pockets.
    bends_ = sleeve_folds(r, 0.0125, 0.0090, 0.090, 1)
    across_ = tension((0.25, 1, -0.35), 0.0050, 0.060, 4, lambda p: ramp(1.02 - p[:, 2], 0.0, 0.10) * ramp(p[:, 2], 0.74, 0.82) * ramp(arms(p) - torso(p), 0.0, 0.04))
    elbow = lambda p: bends_(p) + across_(p)
    pull = lambda p: 0.0075 * np.exp(-(np.linalg.norm((p - v(0.14, 0, 0.872)) * v(1, 1, 1.5), axis=1) / 0.085) ** 2) * np.sin(np.arctan2(p[:, 2] - 0.872, np.abs(p[:, 1]) + 0.004) * 9)
    pockets = mirror(box((0.060, 0.150, 0.760), (0.060, 0.050, 0.020), rot(0, 6, -28), 0.004))
    bare_ = jacket
    jacket = lambda p: add(0.002, lambda q: bare_(q) + elbow(q) + pull(q), both(pockets, grow(bare_, 0.0075), 0.003))(p)
    jacket = cut(jacket, opening, 0.003)

    def suit_color(p, n):
        c = mix(np.tile(SUIT, (len(p), 1)), SUIT_D, ramp(-n[:, 2], 0.0, 0.9) * 0.85)
        h = np.zeros(len(p))
        x, y, z = p.T
        on_arm = ramp(torso(p) - arms(p), -0.004, 0.004)
        body = 1 - on_arm
        ang = np.arctan2(y, x + 0.012)
        dark = SUIT_D * 0.6
        # Where the panels were sewn: behind, along the sides, at the shoulders and down the sleeves.
        c, h = sewn(c, h, y, z, dark, THREAD, body * (x < 0) * ramp(z, 0.82, 0.84), ())
        c, h = sewn(c, h, (np.abs(ang) - 1.95) * 0.16, z, dark, THREAD, body, ())
        c, h = sewn(c, h, (np.abs(ang) - 0.95) * 0.16, z, dark, THREAD, body * (z < 1.02), ())
        c, h = sewn(c, h, torso(p) - arms(p) + 0.020, y, dark, THREAD, ramp(z, 0.95, 0.99), (0.0060,))
        q = np.stack([x, np.abs(y), z], axis=1)
        d = r.dir("upper_arm.L")
        t = (q - r.head["upper_arm.L"]) @ d
        out = q - r.head["upper_arm.L"] - t[:, None] * d
        turn = np.arctan2(out @ np.cross(d, v(1, 0, 0)), out[:, 0])
        c, h = sewn(c, h, (np.abs(turn) - 2.5) * 0.08, t, dark, THREAD, on_arm * (t > 0.03), ())
        # Hems are stitched by hand, in thread that is a little lighter.
        k, up = stitches(z - (0.585 + 0.030 * np.cos(ang)) - 0.010, ang * 0.17, 0.011, 0.0014)
        c, h = mix(c, THREAD, k * (z < 0.66)), h + up * (z < 0.66)
        edge = np.minimum((np.abs(ang) - (0.03 + 0.62 * np.clip((0.86 - z) / 0.26, 0, 1) ** 1.4)) * 0.16, 1)
        k, up = stitches(edge - 0.009, z, 0.011, 0.0014)
        c, h = mix(c, THREAD, k * (z < 0.845) * body), h + up * (z < 0.845) * body
        e = pockets(p)
        near = body * ramp(np.abs(y), 0.08, 0.10) * ramp(x, -0.02, 0.0)
        c = mix(c, dark, np.exp(-((e - 0.002) / 0.003) ** 2) * near * 0.9)
        k, up = stitches(e + 0.0065, y + z, 0.011, 0.0014)
        c, h = mix(c, THREAD, k * near), h + up * near
        inside = ramp(-(n[:, 0] * (p[:, 0] + 0.012) + n[:, 1] * p[:, 1]) / np.maximum(np.hypot(p[:, 0] + 0.012, p[:, 1]), 0.02), 0.15, 0.45) * ramp(0.80 - p[:, 2], 0.0, 0.02) * (np.hypot(p[:, 0], p[:, 1]) < 0.24)
        # The lining, with a fine pattern.
        dots = ramp(np.sin((ang * 0.16 + z) * 330) * np.sin((ang * 0.16 - z) * 330), 0.55, 0.8)
        return mix(c, mix(np.tile(LINING, (len(p), 1)), LINING * 1.5, dots * 0.6), inside), h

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
    r.attach(mesh("Jacket", jacket, (-0.24, -0.60, 0.54), (0.24, 0.60, 1.27), 0.0082, suit_color), suit_w, mats["suit"])
    for s, k in SIDES:
        # Four buttons on each sleeve, and a gold link in each cuff.
        c, d, e = r.head["hand." + s], r.dir("forearm." + s), v(-0.80, 0, 0.60)
        e = e - d * (e @ d)
        e /= np.linalg.norm(e)
        spots = []
        for i in range(4):
            o = c - d * (0.048 + 0.020 * i)
            spots.append(o + e * next(x for x in np.linspace(0.12, 0.03, 300) if jacket((o + e * x)[None])[0] <= 0))
        r.attach(mesh("SleeveButtons" + s, add(0, *[egg(o, (0.0078, 0.0078, 0.0045), between_z(e)) for o in spots]), *span(*spots, pad=0.02), 0.0030, SATIN * 1.5), "forearm." + s, mats["satin"])
        o = c - d * 0.017 + e * 0.0545
        r.attach(mesh("CuffLink" + s, egg(o, (0.0085, 0.0085, 0.0050), between_z(e)), o - 0.02, o + 0.02, 0.0030, GOLD), "forearm." + s, mats["gold"])
    r.attach(mesh("ShirtCuffs", add(0, *cuffs), *span(r.head["hand.L"], r.head["hand.R"], pad=0.13), 0.0070, dim(SHIRT, SHIRT_D)), arm_weights(r), mats["shirt"])

    upper = r.along(["spine", "chest"], (0.05,))
    on = lambda lo, hi, f=torso: lambda p: np.abs(f(p) - (lo + hi) / 2) - (hi - lo) / 2   # a layer on the chest, between two distances from it
    front = both(grow(torso, -0.010), both(outline([(0.0, 0.86), (0.092, 1.15), (0.085, 1.22), (-0.085, 1.22), (-0.092, 1.15)], Y, Z), in_front))
    r.attach(mesh("ShirtFront", front, (-0.02, -0.13, 0.84), (0.22, 0.13, 1.24), 0.0075, dim(SHIRT, SHIRT_D)), upper, mats["shirt"])
    out_y = lambda p: np.abs(p[:, 1])
    lapel = outline([(0.0, 0.884), (0.081, 1.146), (0.090, 1.178), (0.118, 1.160), (0.100, 1.112), (0.138, 1.122), (0.120, 1.070), (0.022, 0.884)], out_y, Z)

    def lapel_color(p, n):
        c = dim(LAPEL, SUIT_D)(p, n)
        e = lapel(p)
        k, up = stitches(e + 0.0070, p[:, 2], 0.010, 0.0013)
        c = mix(c, SUIT_D, ramp(e, -0.003, 0.0) * 0.6)
        # The buttonhole, on his left.
        hole = np.maximum(np.abs((p[:, 1] - 0.112) + (p[:, 2] - 1.098) * 0.35) - 0.011, np.abs((p[:, 2] - 1.098) - (p[:, 1] - 0.112) * 0.35) - 0.0016)
        return mix(mix(c, THREAD * 1.1, k), INK, ramp(-hole, -0.001, 0.0006)), up
    r.attach(mesh("Lapels", both(both(on(-0.004, 0.0095), lapel, 0.003), in_front), (-0.02, -0.17, 0.86), (0.22, 0.17, 1.21), 0.0054, lapel_color), upper, mats["satin"])
    tie = outline([(-0.013, 1.125), (0.013, 1.125), (0.037, 0.955), (0.0, 0.860), (-0.037, 0.955)], Y, Z)

    def tie_color(p, n):
        c = dim(TIE_D * 1.15, INK)(p, n)
        k = ((p[:, 1] * 0.8 + p[:, 2]) / 0.034) % 1.0
        c = mix(c, TIE * 1.15, ramp(-np.abs(k - 0.5), -0.17, -0.13))
        c = mix(c, STRIPE, ramp(-np.abs(k - 0.80), -0.050, -0.030) * 0.8)
        return c, 0.0006 * np.sin((p[:, 1] - p[:, 2]) * 900)
    r.attach(mesh("Tie", both(both(on(-0.012, 0.001), tie, 0.003), in_front), (0.02, -0.06, 0.84), (0.22, 0.06, 1.15), 0.0048, tie_color), upper, mats["satin"])
    knot = squash_local(both(both(box((0, 0, 0), (0.017, 0.030, 0.024), None, 0.010), plane((0, 0.022, 0), (0, 1, -0.45))), plane((0, -0.022, 0), (0, -1, -0.45)), 0.006), (0.142, 0, 1.142), rot(0, -28, 0))
    r.attach(mesh("Knot", knot, (0.09, -0.05, 1.09), (0.18, 0.05, 1.19), 0.0045, dim(TIE_D * 1.2, INK)), "chest", mats["satin"])
    clip = both(both(on(-0.004, 0.006), outline([(-0.030, 1.010), (0.030, 1.010), (0.030, 0.999), (-0.030, 0.999)], Y, Z), 0.002), in_front)
    r.attach(mesh("TieClip", clip, (0.05, -0.05, 0.98), (0.22, 0.05, 1.03), 0.0040, GOLD), upper, mats["gold"])

    # Collars: the white one stands round the neck and folds over in two points, the black one lies behind it.
    neck_r = lambda p: np.hypot(p[:, 0] + 0.010, p[:, 1])
    lean = lambda p: p[:, 2] + (p[:, 0] + 0.010) * 0.30
    stand = lambda p: np.maximum(np.abs(neck_r(p) - 0.112) - 0.0065, np.maximum(lean(p) - 1.222, 1.10 - p[:, 2]))
    flap = both(lambda p: np.abs(neck_r(p) - (0.131 - (p[:, 2] - 1.16) * 0.22)) - 0.0085, both(outline([(0.010, 1.170), (0.070, 1.204), (0.112, 1.178), (0.060, 1.112)], out_y, Z), in_front), 0.004)

    def collar_color(p, n):
        k, up = stitches(flap(p) + 0.0050, p[:, 1] + p[:, 2], 0.009, 0.0012)
        on_ = ramp(p[:, 0], 0.03, 0.05)
        return mix(dim(SHIRT, SHIRT_D)(p, n), SHIRT_D * 0.85, k * on_), up * on_
    r.attach(mesh("Collar", add(0.006, stand, flap), (-0.16, -0.17, 1.08), (0.18, 0.17, 1.26), 0.0048, collar_color), "chest", mats["shirt"])
    low_ = lambda p: 1.106 + 0.10 * np.abs(p[:, 1])
    # It lies on the shoulders and stands up only at the neck, where the shirt shows above it.
    lies = add(0.030, bare_, lambda p: np.maximum(neck_r(p) - 0.119, lean(p) - 1.230))
    behind = both(lambda p: np.abs(lies(p) - 0.0045) - 0.0070, lambda p: np.maximum(np.maximum(lean(p) - 1.206, low_(p) - lean(p)), p[:, 0] - 0.045), 0.005)

    def nape_color(p, n):
        k, up = stitches(lean(p) - low_(p) - 0.0075, p[:, 1] + p[:, 0], 0.010, 0.0013)
        return mix(dim(LAPEL, SUIT_D)(p, n), THREAD * 1.1, k), up
    r.attach(mesh("JacketCollar", behind, (-0.22, -0.22, 1.08), (0.08, 0.22, 1.27), 0.0056, nape_color), "chest", mats["satin"])

    surface = lambda y, z: v(next(x for x in np.linspace(0.26, 0.02, 480) if torso(np.array([[x, y, z]]))[0] <= 0), y, z)
    o = surface(0.0, 0.872)
    button = add(0.001, squash(ball(o + v(0.006, 0, 0), 0.014), o, (0.6, 1, 1)), ring(o + v(0.0125, 0, 0), 0.0105, 0.0024, rot(0, 90, 0)))
    r.attach(mesh("Button", button, o - 0.03, o + 0.03, 0.0030, lambda p, n: mix(np.tile(SATIN * 1.4, (len(p), 1)), INK, ramp(-np.abs(np.hypot(p[:, 1], p[:, 2] - 0.872) - 0.0035), -0.0022, -0.0012) * ramp(np.abs(np.sin(2 * np.arctan2(p[:, 1], p[:, 2] - 0.872))), 0.6, 0.8))), "spine", mats["satin"])
    welt = outline([(0.094, 1.022), (0.150, 1.030), (0.150, 1.042), (0.094, 1.034)], Y, Z)
    r.attach(mesh("Pocket", both(both(on(-0.002, 0.007), welt, 0.002), in_front), (0.02, 0.07, 1.0), (0.22, 0.18, 1.07), 0.0042, SATIN), "chest", mats["satin"])
    square = outline([(0.099, 1.034), (0.145, 1.040), (0.143, 1.062), (0.131, 1.052), (0.122, 1.070), (0.112, 1.050), (0.102, 1.058)], Y, Z)
    r.attach(mesh("PocketSquare", both(both(on(-0.002, 0.005), square, 0.002), in_front), (0.02, 0.07, 1.01), (0.22, 0.18, 1.09), 0.0042, SQUARE * 1.25), "chest", mats["satin"])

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
    knees = leg_folds(r, 0.0120, 0.0080, 0.095, 2)
    # Trousers break over the shoes.
    breaks = [creases(r.head["foot." + s] + v(0.0, 0, 0.030), (0, 0, -1), (1, 0, 0), 0.060, 0.0110, 3.0, k, 0.5) for s, k in SIDES]
    bends = lambda p: knees(p) + sum(f(p) for f in breaks)
    pressed = trousers

    def trouser_color(p, n):
        c, h = dim(TROUSERS, TROUSERS_D)(p, n), np.zeros(len(p))
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c, h = sewn(c, h, x, z, TROUSERS_D * 0.6, THREAD, (a > M["hip_w"] + 0.02), ())
        k, up = stitches(z - (0.122 + 0.18 * x), x + a, 0.011, 0.0014)
        c = mix(c, TROUSERS * 1.45, np.exp(-((a - M["hip_w"] - 0.005) / 0.0032) ** 2) * (np.abs(x) > 0.03) * 0.5)
        return mix(c, THREAD, k), h + up
    r.attach(mesh("Trousers", lambda p: pressed(p) + bends(p), (-0.19, -0.25, 0.07), (0.19, 0.25, 0.85), 0.0088, trouser_color), leg_weights(r), mats["suit"])
    for s, k in SIDES:
        an = r.head["foot." + s]
        y = an[1]
        upper_ = add(0.040, egg((0.030, y, 0.066), (0.125, 0.062, 0.058)), cap((0.09, y, 0.046), (0.205, y + 0.006 * k, 0.036), 0.052, 0.030), ball((-0.022, y, 0.100), 0.060))
        welt_ = lambda p: 0.006 * ramp(0.026 - p[:, 2], -0.003, 0.003)
        shoe = both(lambda p, f=upper_: f(p) - welt_(p), plane((0, 0, 0.003), (0, 0, -1)), 0.006)
        shoe = cut(shoe, box((0.046, y, 0.004), (0.030, 0.09, 0.009)), 0.004)
        cap_line = lambda p: np.exp(-((p[:, 0] - 0.140) / 0.0045) ** 2) * ramp(p[:, 2], 0.03, 0.04)

        def shoe_color(p, n, y=y, k=k):
            x, side_, z = p[:, 0], (p[:, 1] - y) * k, p[:, 2]
            c = mix(np.tile(SHOE * 1.35, (len(p), 1)), SHOE_L, ramp(n[:, 2], 0.3, 1.0) * 0.45)
            h = np.zeros(len(p))
            on_ = ramp(z, 0.028, 0.031)
            wing = x - 0.140 + 6.5 * (p[:, 1] - y) ** 2
            for d, along in ((wing, p[:, 1]), (x + 0.028, z), (np.abs(side_) - 0.020 - 0.16 * np.maximum(0.10 - x, 0), x)):
                keep = on_ * ((x > 0.015) & (x < 0.105) & (n[:, 2] > 0.2) if d is not wing and along is x else 1.0)
                c, h = sewn(c, h, d, along, INK * 0.6, THREAD, keep, (-0.0050,))
            # Punched holes behind the toe cap.
            hole = np.hypot(wing + 0.0125, ((p[:, 1] / 0.0105) % 1.0 - 0.5) * 0.0105)
            c, h = mix(c, INK * 0.3, ramp(-hole, -0.0032, -0.0020) * on_), h - 0.0025 * ramp(-hole, -0.0032, -0.0020) * on_
            c = mix(c, INK * 0.7, ramp(0.027 - z, -0.002, 0.002))
            m, up = stitches(z - 0.0245, np.arctan2(p[:, 1] - y, x - 0.04) * 0.10, 0.0085, 0.0014)
            return mix(c, WELT, m * 0.8), h + up
        r.attach(mesh("Shoe" + s, lambda p, f=shoe: f(p) + 0.003 * cap_line(p), (-0.13, y - 0.11, -0.01), (0.27, y + 0.11, 0.18), 0.0066, shoe_color), "foot." + s, mats["shoe"])
        lie = lambda x, dy: next(v(x, y + dy, z) for z in np.linspace(0.20, 0.02, 600) if shoe(np.array([[x, y + dy, z]]))[0] <= -0.0012)
        rungs = [path([lie(x, -0.020), lie(x + 0.002, 0.0) + v(0, 0, 0.002), lie(x, 0.020)], [0.0038, 0.0042, 0.0038]) for x in (0.046, 0.062, 0.078, 0.094)]
        o = lie(0.036, 0.0)
        bow = [path([o, o + v(-0.004, 0.020 * d, 0.010), o + v(0.004, 0.030 * d, -0.002), o + v(0.004, 0.008 * d, 0.0)], [0.0034] * 4) for d in (-1, 1)]
        r.attach(mesh("ShoeLaces" + s, add(0.0006, *rungs, *bow), o - v(0.03, 0.05, 0.07), o + v(0.08, 0.05, 0.04), 0.0032, SATIN * 1.25), "foot." + s, mats["satin"])

    # --- Hands. Bare fur, so that the grip shows between black sleeves and a dark hilt. ---
    HAND = mix(FUR[None], PALE, np.array([0.30]))[0]
    w = r.head["hand.L"]
    r.attach(mesh("HandL", hand(r, "L", 1.14), w + v(-0.18, -0.04, -0.27), w + v(0.18, 0.26, 0.08), 0.0070, dim(HAND, DARK, 0.7)), "hand.L", mats["coat"])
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
    r.attach(mesh("SwordHand", fist, *span(w, hold - h * 0.10, hold + h * 0.10, pad=0.11), 0.0046, fist_color), "hand.R", mats["coat"])

    # --- Sword. It runs on from the arm at the same angle always, and the fist above is closed round its grip. ---
    q = np.stack([x, np.cross(h, x), h], axis=1)  # local Z runs up the blade
    L, G = BLADE, GUARD
    # The blade is too thin for the field mesher, so it is built from flat facets.
    prof = []
    marks = np.array([(G - 0.01, 0.050, 0.0165), (G + L * 0.62, 0.042, 0.0135), (G + L * 0.88, 0.034, 0.0105), (G + L, 0.0008, 0.0008)])
    for z in np.concatenate([np.linspace(marks[i, 0], marks[i + 1, 0], n, endpoint=False) for i, n in enumerate((24, 9, 5))] + [marks[-1:, 0]]):
        hw, th = np.interp(z, marks[:, 0], marks[:, 1]), np.interp(z, marks[:, 0], marks[:, 2])
        prof.append([(hw, 0, z), (hw * 0.25, th, z), (-hw * 0.25, th, z), (-hw, 0, z), (-hw * 0.25, -th, z), (hw * 0.25, -th, z)])
    verts, faces, ns = [], [], []
    for j in range(len(prof) - 1):
        for i in range(6):
            i2 = (i + 1) % 6
            faces.append(tuple(range(len(verts), len(verts) + 4)))
            c = [v(*c) for c in (prof[j][i], prof[j][i2], prof[j + 1][i2], prof[j + 1][i])]
            verts += [hold + q @ a for a in c]
            n = np.cross(c[1] - c[0], c[3] - c[0])
            ns += [q @ (n / np.linalg.norm(n))] * 4

    def blade_color(p, n):
        """Bright edges, a dark fuller down the middle, and a line of old letters in it near the guard."""
        a, _, z = ((p - hold) @ q).T
        z = (z - G) / L
        wide = 0.050 - 0.012 * ramp(z, 0.0, 0.88)
        c = mix(np.tile(hexc("#b3c0ce"), (len(p), 1)), hexc("#f6f9fc"), ramp(np.abs(a) / wide, 0.62, 0.80))
        fuller = ramp(0.0125 - np.abs(a), 0.0, 0.0025) * ramp(0.66 - z, 0.0, 0.05)
        c, h = mix(c, hexc("#66788e"), fuller), -0.0035 * fuller
        c = mix(c, hexc("#dfe7ef"), ramp(-np.abs(np.abs(a) - 0.0145), -0.0020, -0.0008) * ramp(0.67 - z, 0.0, 0.05) * 0.8)
        cell, s, t = np.floor(z / 0.030), (z / 0.030) % 1.0 - 0.5, a / 0.0085
        way = np.sin(cell * 12.99) * 1.3
        rune = np.minimum(np.abs(t * 0.8), np.minimum(np.abs(s * 2.2 - t * way), np.abs(s * 2.2 + 0.5 - t * np.cos(cell * 7.7))))
        letters = ramp(-rune, -0.26, -0.12) * (np.abs(t) < 0.85) * (np.abs(s) < 0.40) * ramp(z, 0.035, 0.045) * ramp(0.42 - z, 0, 0.01)
        c = mix(c, hexc("#9d6bff"), letters * 0.95)
        # Small nicks along the edges.
        nick = ramp(noise(np.stack([z * 60, np.sign(a) * 7.0, z * 0], axis=1), 77), 0.26, 0.34) * ramp(np.abs(a) / wide, 0.86, 0.97)
        return mix(c, hexc("#7d8da0"), nick * 0.8), h
    blade = painted("Blade", verts, faces, blade_color, np.array(ns))
    blade.data.polygons.foreach_set("use_smooth", [False] * len(blade.data.polygons))
    r.attach(blade, "hand.R", mats["steel"])
    guard = add(0.012, path([(-0.125, 0, G + 0.030), (-0.06, 0, G), (0.06, 0, G), (0.125, 0, G + 0.030)], [0.011, 0.016, 0.016, 0.011]), ball((0, 0, G + 0.002), 0.027))
    pommel = add(0.008, ball((0, 0, -0.140), 0.029), ring((0, 0, -0.110), 0.017, 0.008))
    guard = add(0.003, guard, *[ring((x, 0, G + 0.030 * (abs(x) / 0.125) ** 2), 0.0165, 0.0035, rot(0, 90, 0)) for x in (-0.075, -0.050, 0.050, 0.075)], *[ball((x, 0, G + 0.032), 0.0145) for x in (-0.125, 0.125)])

    def hilt_color(p, n):
        a, b, z = ((p - hold) @ q).T
        gem = np.hypot(a, z - G - 0.002)
        c = mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.55, ramp(-np.abs(gem - 0.0165), -0.0030, -0.0015))
        c = mix(c, GEM * 1.25, ramp(-gem, -0.0155, -0.0140) * (np.abs(b) > 0.012))
        return mix(c, GLINT, ramp(-np.hypot(a + 0.005, z - G - 0.008), -0.0045, -0.0030) * (np.abs(b) > 0.012))
    r.attach(mesh("Hilt", squash_local(add(0, guard, pommel), hold, q), *span(hold - h * 0.18, hold + h * 0.18, pad=0.15), 0.0050, hilt_color), "hand.R", mats["gold"])
    grip = lambda p: cap((0, 0, -0.115), (0, 0, G), 0.0205)(p) - 0.0022 * np.sin(p[:, 2] * 260 + np.arctan2(p[:, 1], p[:, 0]))
    r.attach(mesh("Grip", squash_local(grip, hold, q), *span(hold - h * 0.12, hold + h * 0.12, pad=0.03), 0.0042, lambda p, n: mix(np.tile(GRIP * 1.3, (len(p), 1)), GOLD * 0.8, ramp(np.sin(((p - hold) @ q)[:, 2] * 260 + np.arctan2(((p - hold) @ q)[:, 1], ((p - hold) @ q)[:, 0]) + 2.4), 0.80, 0.93))), "hand.R", mats["leather"])

    # --- Tail ---
    pts = [r.head["tail1"] + v(0.05, 0, 0.0), r.head["tail2"], r.head["tail3"], r.tail["tail3"]]
    # Locks of fur along it, so that its outline is not a sausage.
    locks = []
    for i in range(18):
        t = 0.12 + 0.80 * i / 18
        a = pts[min(int(t * 3), 2)] + (pts[min(int(t * 3), 2) + 1] - pts[min(int(t * 3), 2)]) * (t * 3 - min(int(t * 3), 2))
        out = v(math.cos(i * 2.4), math.sin(i * 2.4), 0) * (0.052 + 0.010 * math.sin(math.pi * t))
        locks.append(cap(a + out * 0.35, a + out * 1.05 + v(0, 0, -0.050), 0.026, 0.003))
    tail = add(0.012, path(pts, [0.030, 0.044, 0.046, 0.008]), *locks)
    ragged = lambda p: p[:, 2] + 0.045 * noise(p * v(60, 60, 14), 93)
    r.attach(mesh("Tail", tail, (-0.31, -0.12, 0.26), (-0.02, 0.12, 0.80), 0.0088, lambda p, n: mix(mix(np.tile(FUR, (len(p), 1)), DARK, ramp(n[:, 2], 0.0, 0.8)), PALE, ramp(0.43 - ragged(p), -0.01, 0.02))),
             r.along(["hips", "tail1", "tail2", "tail3"], (0.02, 0.06, 0.06)), mats["coat"])
    bigger(BIG_HEAD, ("Head", "Nose", "Shades"))
    return r
