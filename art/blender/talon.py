"""Marshal Talon: high ranking eagle officer. The heavy rushdown."""
from parts import *
from rig import Rig

WHITE, SHADE, BEAK, BEAK_D = hexc("#f4f1ea"), hexc("#c9c3b8"), hexc("#f3b323"), hexc("#c57a12")
NAVY, NAVY_D, GOLD, RED = hexc("#22366b"), hexc("#141f40"), hexc("#e0ae3d"), hexc("#b3222c")
CREAM, BLACK, GLOVE = hexc("#e6dfcc"), hexc("#1b1a1f"), hexc("#f3efe6")
PLUME, PLUME_D, PLUME_L = hexc("#6b4428"), hexc("#38220f"), hexc("#a37647")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
THREAD, STREAK, BROW, LID = hexc("#5f77b8"), hexc("#8d8578"), hexc("#8b806e"), hexc("#c9bda6")
BEAK_L, CROWN_T, BELT_T, BOOT_T, SOLE_T, RUB = hexc("#ffd257"), hexc("#a9a08e"), hexc("#8a8078"), hexc("#7d736c"), hexc("#a99a80"), hexc("#5a5560")
# The same as another colour, unless a set says otherwise.
SAME = {"CROWN": "WHITE", "CROWN_D": "SHADE", "TAIL": "WHITE", "TAIL_D": "SHADE", "BAND": "NAVY", "SASH": "RED", "LINING": "RED", "STRIPE": "RED", "BOOT": "BLACK", "BRAID": "GOLD"}
CROWN, CROWN_D, TAIL, TAIL_D, BAND, SASH, LINING, STRIPE, BOOT, BRAID = WHITE, SHADE, WHITE, SHADE, NAVY, RED, RED, RED, BLACK, GOLD

M = dict(hip=0.72, waist=0.83, chest=1.02, neck=1.29, head=1.38, top=1.80, sh_w=0.265, sh_z=1.205,
         upper=0.245, fore=0.235, hand=0.15, hip_w=0.118, knee=0.43, ankle=0.14, foot=0.19, skull=(0.02, 1.54), snout=(0.20, 1.50), lying=0.23)
BIG_HEAD = enlarge((0.0, 0, 1.34), 1.12, 1.24, 1.32)
HINGE = (0.075, 0, 1.455)


def make():
    r = Rig("Talon", M)
    r.chain(["tail1", "tail2"], [(-0.17, 0, 0.72), (-0.30, 0, 0.56), (-0.42, 0, 0.40)], "hips")
    r.chain(["coat1", "coat2"], [(-0.15, 0, 0.80), (-0.20, 0, 0.62), (-0.235, 0, 0.44)], "hips")
    for s, k in SIDES:
        r.chain(["wing1." + s, "wing2." + s], [(-0.18, 0.10 * k, 1.16), (-0.27, 0.235 * k, 1.34), (-0.33, 0.27 * k, 0.62)], "chest")
    face_bones(r, BIG_HEAD, HINGE, (0.128, 0.076, 1.520), (0.150, 0.074, 1.566), None, None, (1, 0.30, 0))
    r.bone("cap", BIG_HEAD(v(-0.02, 0, 1.620)), BIG_HEAD(v(-0.02, 0, 1.720)), "head")
    r.bone("crest", BIG_HEAD(v(-0.115, 0, 1.530)), BIG_HEAD(v(-0.235, 0, 1.500)), "head")
    r.build()
    mats = {
        "fur": stuff("Feathers", feathers((-0.62, 0, -0.78), 25.0, 27.0, 1.0, 0.9)), "plume": stuff("Plume", feathers((-0.16, 0, -1.0), 17.0, 13.0, 1.0, 1.0, 2.6, 2.2)), "cloth": stuff("Cloth", cloth(0.0150, 0.5, 1.0, 0.12, True)),
        "linen": stuff("Linen", cloth(0.0130, 0.45, 0.9, 0.08)), "gold": stuff("Gold", metal(), 0.6, 0.4), "leather": stuff("Leather", leather(62.0, 0.9, RUB, 0.50, 0.7)),
        "eye": stuff("Eye"), "beak": stuff("Beak", horn((1, 0, -0.35))), "tooth": stuff("Tooth", plain(0.6)),
    }
    LINE = NAVY_D * 0.7

    # --- Head: feathered skull with a ragged collar of feathers ---
    skull = add(0.04, egg((-0.005, 0, 1.530), (0.165, 0.148, 0.150)), egg((0.04, 0, 1.480), (0.130, 0.130, 0.105)))
    ridge = mirror(egg((0.106, 0.068, 1.572), (0.066, 0.040, 0.022), rot(0, 20, 16)))
    spikes = []
    for row, (z, rad, drop, n) in enumerate(((1.44, 0.085, 0.105, 11), (1.385, 0.105, 0.075, 13))):
        for t in np.linspace(0, 2 * math.pi, n + 1)[:-1] + row * 0.2:
            c, s_ = math.cos(t), math.sin(t)
            out = 1.0 - 0.45 * max(c, 0.0) ** 3
            spikes.append(cap((rad * c, rad * s_, z), ((rad + 0.075 * out) * c, (rad + 0.080 * out) * s_, z - drop), 0.046, 0.008))
    crest = [cap((-0.10, y, z), (-0.235, y * 1.5, z - 0.045), 0.050, 0.008) for y, z in ((0, 1.60), (0.06, 1.555), (-0.06, 1.555), (0.03, 1.50), (-0.03, 1.50), (0.10, 1.49), (-0.10, 1.49))]
    fur = add(0.03, skull, cap((-0.01, 0, 1.28), (0, 0, 1.46), 0.115, 0.115))
    fur = add(0.014, fur, *spikes)
    fur = add(0.016, fur, *crest)
    fur = add(0.022, fur, ridge)
    fur = cut(fur, mirror(ball((0.140, 0.074, 1.520), 0.042)), 0.012)

    def fur_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c = mix(np.tile(WHITE, (len(p), 1)), SHADE, ramp(-n[:, 2], 0.0, 0.8) * 0.8)
        # Tips of the ruff and of the crest are a little darker, and a grey stripe runs back from the eye.
        c = mix(c, SHADE * 0.86, np.maximum(ramp(1.375 - z, 0.0, 0.07), ramp(-x, 0.15, 0.23)) * 0.8)
        rag = 0.012 * noise(p * 60, 94)
        c = mix(c, STREAK, ramp(-np.abs(z - 1.515 + (0.10 - x) * 0.18 + rag), -0.020, -0.006) * ramp(0.11 - x, 0, 0.03) * ramp(x, -0.09, 0.0) * 0.75)
        eyes = np.linalg.norm(np.stack([x - 0.146, a - 0.074, z - 1.520], axis=1), axis=1)
        return mix(c, INK * 1.5, ramp(-eyes, -0.058, -0.046) * 0.92)
    neck_w = r.along(["chest", "neck", "head"], (0.03, 0.05))
    # The feathers under the beak go down with it.
    throat = lambda p: 0.75 * ramp(p[:, 0], 0.075, 0.135) * ramp(1.450 - p[:, 2], 0.0, 0.03) * ramp(p[:, 2], 1.33, 1.40)

    def head_w(p):
        base = neck_w(p)
        t, up_ = throat(p), 0.9 * ramp(-p[:, 0], 0.105, 0.150) * ramp(p[:, 2], 1.40, 1.45)
        base["jaw"], base["crest"] = base["head"] * t, base["head"] * up_
        base["head"] = base["head"] * (1 - t - up_)
        return base
    head_ = open_with(r.attach(mesh("Head", fur, (-0.30, -0.26, 1.18), (0.28, 0.26, 1.72), 0.0084, fur_color), head_w, mats["fur"]), HINGE, throat)
    # Loose feathers over the back of his head and the ruff: small ones above, long ones below. None in his face, on his throat or under the cap.
    face_ = lambda p: ramp(p[:, 0] + 0.30 * np.abs(p[:, 2] - 1.50), 0.030, 0.070)
    long_ = lambda p: np.maximum(ramp(1.45 - p[:, 2], 0.0, 0.06), ramp(-p[:, 0], 0.11, 0.16))
    grow_on(r, head_, head_w, fur_color, mats["fur"], lambda p, n: (1 - face_(p)) * (throat(p) < 0.01) * ramp(p[:, 2], 1.345, 1.365) * ramp(1.605 - p[:, 2], 0.0, 0.015),
            lambda p, n: v(-0.80, 0, -0.42) + n * v(0, 0.45, 0) + v(0.35, 0, -0.75) * ramp(1.45 - p[:, 2], 0.0, 0.06)[:, None], lambda p, n: 0.036 + 0.024 * long_(p), 0.42, lambda p, n: 0.0185 + 0.0065 * long_(p), 15.0, -0.1, 12, FEATHERY, 11.0)
    upper = squash(add(0.02, path([(0.08, 0, 1.505), (0.20, 0, 1.512), (0.285, 0, 1.482), (0.318, 0, 1.425), (0.312, 0, 1.385)], [0.082, 0.066, 0.045, 0.022, 0.005]), egg((0.12, 0, 1.50), (0.07, 0.08, 0.062))), (0.2, 0, 1.5), (1, 0.80, 1))
    upper = cut(upper, box((0.17, 0, 1.425), (0.125, 0.12, 0.030), rot(0, 4, 0)), 0.008)
    upper = cut(upper, mirror(egg((0.185, 0.052, 1.535), (0.016, 0.010, 0.008))), 0.004)
    # The mouth inside both halves of the beak.
    palate = squash(cap((0.10, 0, 1.452), (0.245, 0, 1.456), 0.042, 0.022), (0.2, 0, 1.455), (1, 0.85, 0.7))
    upper = cut(upper, palate, 0.004)
    lower = squash(path([(0.06, 0, 1.440), (0.18, 0, 1.436), (0.272, 0, 1.428)], [0.056, 0.040, 0.012]), (0.15, 0, 1.44), (1, 0.85, 0.75))
    lower = cut(lower, squash(cap((0.10, 0, 1.464), (0.235, 0, 1.458), 0.040, 0.018), (0.2, 0, 1.46), (1, 0.80, 0.8)), 0.004)
    GUM = hexc("#8a2f34")
    tint = lambda p, n: mix(mix(np.tile(BEAK, (len(p), 1)), BEAK_D, ramp(p[:, 0] - (p[:, 2] - 1.45) * 0.6, 0.27, 0.33)), BEAK_L, ramp(0.155 - p[:, 0], 0.0, 0.03) * 0.8)

    def upper_color(p, n):
        # Bare yellow skin where the beak grows out of the face, and a darker line along its edge.
        c, h = sewn(tint(p, n), np.zeros(len(p)), p[:, 0] - 0.168 - 0.35 * (p[:, 2] - 1.50) + 2.0 * p[:, 1] ** 2, p[:, 1], BEAK_D * 0.6, BEAK_D, 1.0, (), 0.6)
        c = mix(c, BEAK_D * 0.75, ramp(1.462 - p[:, 2], 0.0, 0.008) * (p[:, 0] < 0.28) * 0.7)
        return mix(c, GUM, ramp(-palate(p), -0.0022, -0.0004)), h
    r.attach(mesh("BeakUpper", upper, (0.0, -0.12, 1.34), (0.37, 0.12, 1.62), 0.0056, upper_color), "head", mats["beak"])
    low_color = lambda p, n: mix(tint(p, n) * 0.86, GUM, ramp(n[:, 2], 0.35, 0.6) * ramp(0.030 - np.abs(p[:, 1]) - 0.12 * np.maximum(p[:, 0] - 0.18, 0), 0, 0.004) * (p[:, 0] < 0.250))
    opened = lambda ob: move(ob, lambda p: swing(p, HINGE))
    r.attach(opened(mesh("BeakLower", lower, (0.0, -0.1, 1.37), (0.32, 0.1, 1.5), 0.0056, low_color)), "jaw", mats["beak"])
    # What one sees behind it: a red gullet that stretches between head and jaw.
    gullet = egg((0.135, 0, 1.446), (0.046, 0.044, 0.030))
    half = lambda p: ramp(1.462 - p[:, 2], 0.0, 0.032)
    open_with(r.attach(mesh("BeakGullet", gullet, (0.07, -0.06, 1.40), (0.20, 0.06, 1.50), 0.0056, GUM * 0.62), lambda p: {"head": 1 - half(p), "jaw": half(p)}, mats["tooth"]), HINGE, half)
    tongue_ = squash(path([(0.120, 0, 1.446), (0.190, 0, 1.446), (0.238, 0, 1.444)], [0.022, 0.018, 0.005]), (0.18, 0, 1.446), (1, 1, 0.5))
    ob = mesh("Tongue", tongue_, (0.08, -0.04, 1.41), (0.27, 0.04, 1.48), 0.0046, hexc("#d9686c"))
    skin.PARTS[ob["paint"]]["lit"] = 0.5
    r.attach(opened(ob), "jaw", mats["tooth"])
    for s, k in SIDES:
        eye(r, mats, s, (0.128, 0.076, 1.520), 0.041, (1, 0.30, 0.0), LID)
        brow(r, mats, s, ((0.180, 0.022, 1.548), (0.176, 0.052, 1.566), (0.152, 0.092, 1.573), (0.108, 0.120, 1.566)), [0.0105, 0.0150, 0.0140, 0.0070], BROW,
             tufts=[(i, (-0.024, 0.012, 0.004)) for i in (1, 2, 3)])

    # --- Peaked cap ---
    tilt = rot(0, -7, 0)
    top = v(-0.012, 0, 1.640)
    band = squash_local(disc((0, 0, 0.012), 0.158, 0.034, None, 0.008), top, tilt, (1.03, 0.94, 1))
    crown = squash_local(add(0.03, disc((0.0, 0, 0.095), 0.212, 0.026, rot(0, -7, 0), 0.022), disc((0, 0, 0.062), 0.146, 0.034, None, 0.01)), top, tilt, (1.03, 0.97, 1))

    def crown_color(p, n):
        q = (p - top) @ tilt
        ang = np.arctan2(q[:, 1], q[:, 0])
        c = mix(np.tile(CROWN, (len(p), 1)), CROWN_D, ramp(-n[:, 2], 0, 0.8))
        c, h = sewn(c, np.zeros(len(p)), np.hypot(q[:, 0], q[:, 1]) - 0.198, ang * 0.2, CROWN_D * 0.6, CROWN_T, ramp(n[:, 2], 0.1, 0.3), (-0.0075,))

        return c, h
    r.attach(mesh("CapCrown", crown, (-0.27, -0.25, 1.60), (0.27, 0.25, 1.82), 0.0076, crown_color), "cap", mats["linen"])

    def band_color(p, n):
        q = (p - top) @ tilt
        ang, high = np.arctan2(q[:, 1], q[:, 0]) * 0.158, q[:, 2] + 0.004
        c = np.tile(BAND, (len(p), 1))
        # A gold cord twisted of two strands, and a wreath of leaves above it.
        cord = ramp(-np.abs(high + 0.006), -0.0085, -0.0065)
        twist = np.sin((ang + high * 0.9) * 620)
        c = mix(c, GOLD, cord)
        c = mix(c, GOLD * 0.45, cord * ramp(-twist, 0.45, 0.9))
        cell = ang / 0.024
        a, b = ((cell % 1.0) - 0.5) * 0.024, high - 0.0205
        leaf = np.minimum(np.hypot((a - b * 0.6) / 1.0, b * 0.9 - 0.0) - 0.0068, np.abs(b) - 0.0009)
        c = mix(c, GOLD * 1.05, ramp(-leaf, -0.0008, 0.0006) * (np.abs(b) < 0.0085))
        c = mix(c, GOLD * 0.5, ramp(-np.abs(a - b * 0.6), -0.0013, -0.0005) * (np.abs(b) < 0.006))
        return c, 0.0022 * cord * (0.6 + 0.4 * twist) + 0.0016 * ramp(-leaf, -0.001, 0.001) * (np.abs(b) < 0.0085)
    r.attach(mesh("CapBand", band, (-0.22, -0.2, 1.55), (0.22, 0.2, 1.72), 0.0066, band_color), "cap", mats["cloth"])
    visor = squash_local(disc((0, 0, 0), 0.178, 0.0075, None, 0.006), top + v(0.062, 0, -0.010), rot(0, 13, 0), (1.05, 0.90, 1))
    visor = both(visor, plane((0.085, 0, 0), (-1, 0, 0)), 0.006)

    def visor_color(p, n):
        far, turn = np.hypot((p[:, 0] - 0.05) / 1.05, p[:, 1] / 0.90), np.arctan2(p[:, 1] / 0.90, (p[:, 0] - 0.05) / 1.05)
        c = mix(np.tile(BLACK * 1.2, (len(p), 1)), GOLD, ramp(far, 0.163, 0.166))
        # Oak leaves for a man of his rank.
        a, b = ((turn / 0.17) % 1.0 - 0.5) * 0.17 * 0.142, far - 0.142
        lobes = 0.0075 + 0.0018 * np.cos(a * 900)
        leaf = np.abs(b + a * 0.35) - lobes * np.sqrt(np.clip(1 - (a / 0.0108) ** 2, 0, 1))
        on_ = ramp(-leaf, -0.0008, 0.0006) * (n[:, 2] > 0.2) * (np.abs(turn) < 1.15) * (np.abs(turn) > 0.10)
        c = mix(c, GOLD, on_)
        return mix(c, GOLD * 0.45, on_ * ramp(-np.abs(b + a * 0.35), -0.0014, -0.0006)), 0.0016 * on_
    r.attach(mesh("CapVisor", visor, (0.05, -0.24, 1.52), (0.31, 0.24, 1.70), 0.0060, visor_color), "cap", mats["leather"])
    badge = add(0.006, ball((0, 0, 0), 0.022), *[cap((0, 0, 0.0), (0, 0.075 * k, 0.026 - i * 0.017), 0.011, 0.003) for i in range(3) for _, k in SIDES], cap((0, 0, 0), (0, 0, 0.040), 0.012, 0.004))
    o = top + tilt @ v(0.172, 0, 0.055)
    r.attach(mesh("CapBadge", squash_local(badge, o, tilt), o - 0.09, o + 0.09, 0.0042, lambda p, n: mix(np.tile(GOLD, (len(p), 1)), RED, ramp(-np.linalg.norm((p - o) - v(0.018, 0, 0), axis=1), -0.0125, -0.0105))), "cap", mats["gold"])

    # --- Greatcoat ---
    torso = add(0.07, egg((0.012, 0, 1.125), (0.218, 0.270, 0.200)), egg((0, 0, 0.90), (0.170, 0.195, 0.16)))
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        sleeves.append(path([a + v(0, -0.02 * k, 0), b, c - r.dir("forearm." + s) * 0.01], [0.118, 0.100, 0.082]))
    arms = add(0, *sleeves)
    flap = both(grow(torso, 0.012), box((0.2, 0, 1.03), (0.2, 0.105, 0.21), None, 0.02), 0.006)
    bends_ = sleeve_folds(r, 0.0145, 0.0110, 0.108, 2)
    # Across his back, and where the belt gathers the coat in.
    across_ = tension((0.2, 1, 0.4), 0.0068, 0.074, 7, lambda p: ramp(-p[:, 0], 0.0, 0.05) * ramp(p[:, 2], 0.92, 0.98) * ramp(arms(p) - torso(p), 0.0, 0.05))
    tied = lambda p: 0.0080 * (0.62 - np.abs(np.sin(np.arctan2(p[:, 1], p[:, 0]) * 7.5 + 1.2 * np.sin(p[:, 2] * 30))) ** 0.75) * np.exp(-((p[:, 2] - 0.92) / 0.055) ** 2) * (torso(p) < arms(p)) * ramp(np.maximum(np.abs(p[:, 1]) - 0.115, -p[:, 0]), 0.0, 0.02)
    creased = lambda p: bends_(p) + across_(p) + tied(p)
    smooth_ = rough(add(0.012, add(0.06, torso, arms), flap), 0.0030, 15)
    coat = lambda p: smooth_(p) + creased(p)

    def sash(p):
        return (p - v(0, 0, 1.06)) @ (v(0, 0.62, 0.78))

    def coat_color(p, n):
        c = mix(np.tile(NAVY, (len(p), 1)), NAVY_D, ramp(-n[:, 2], 0.0, 0.9) * 0.8)
        side = torso(p) < arms(p)
        h, (x, y, z) = np.zeros(len(p)), p.T
        ang = np.arctan2(y, x)
        c, h = sewn(c, h, y, z, LINE, THREAD, side * (x < 0) * 1.0, (-0.0070, 0.0070))
        c, h = sewn(c, h, (np.abs(ang) - 1.9) * 0.2, z, LINE, THREAD, side * (z < 1.12), ())
        c, h = sewn(c, h, (np.abs(ang) - 1.05) * 0.2, z, LINE, THREAD, side * (z < 1.12), ())
        c, h = sewn(c, h, torso(p) - arms(p) + 0.022, y + z, LINE, THREAD, ramp(z, 0.98, 1.02), (0.0065,))
        k, up = stitches(np.abs(y) - 0.0995, z, 0.0135, 0.0016)
        front_ = side * (x > 0.08) * ramp(z, 0.81, 0.83)
        c, h = mix(c, THREAD, k * front_), h + up * front_
        for s, k in SIDES:
            # The sleeve seam, and embroidery between the rings of his rank.
            d = r.dir("forearm." + s)
            t = (p - r.head["hand." + s]) @ d
            out = p - r.head["hand." + s] - t[:, None] * d
            a = np.arctan2(out @ np.cross(d, v(1, 0, 0)), out[:, 0])
            loop = np.abs(np.hypot(t + 0.115, (np.abs((a + math.pi / 2 + math.pi) % (2 * math.pi) - math.pi)) * 0.085) - 0.016)
            c = mix(c, GOLD, ramp(-loop, -0.0052, -0.0038) * ~side * (t < -0.09))
        for s, k in SIDES:
            t = (p - r.head["hand." + s]) @ r.dir("forearm." + s)
            for q in (-0.075, -0.045):
                c = mix(c, GOLD, ramp(-np.abs(t - q), -0.011, -0.007) * ~side)
        edge = np.abs(np.abs(p[:, 1]) - 0.112)
        c = mix(c, GOLD, ramp(-edge, -0.0068, -0.0052) * (p[:, 0] > 0.08) * side * ramp(p[:, 2], 0.80, 0.82))
        return c, h
    r.attach(mesh("Coat", coat, (-0.30, -0.70, 0.74), (0.32, 0.70, 1.40), 0.0092, coat_color), body_weights(r, torso, arms, 0.06), mats["cloth"])
    band = both(cut(grow(torso, 0.020), grow(torso, 0.002)), lambda p: np.abs(sash(p)) - 0.036, 0.006)
    r.attach(mesh("Sash", band, (-0.32, -0.34, 0.78), (0.32, 0.34, 1.38), 0.0092, lambda p, n: mix(mix(np.tile(SASH, (len(p), 1)), SASH * 0.7, ramp(np.sin(sash(p) * 420), 0.2, 0.8) * 0.5), BRAID, ramp(np.abs(sash(p)), 0.0255, 0.0275))), torso_weights(r), mats["linen"])

    def on_chest(y, z):
        """Front surface point of the coat at this height and side."""
        x = np.linspace(0.05, 0.34, 400)
        d = coat(np.stack([x, np.full(400, y), np.full(400, z)], axis=1))
        return v(x[np.argmin(np.abs(d))], y, z)
    for z in (0.90, 0.985, 1.07, 1.155):
        for s, k in SIDES:
            o = on_chest(0.070 * k, z)
            o = o + v(0.004, 0, 0)
            r.attach(mesh("Button", add(0.001, squash(ball(o, 0.017), o, (0.55, 1, 1)), ring(o + v(0.0035, 0, 0), 0.0145, 0.0030, rot(0, 90, 0))), o - 0.03, o + 0.03, 0.0036, GOLD), "chest" if z > 1.0 else "spine", mats["gold"])
    for i, c in enumerate((hexc("#b3222c"), hexc("#2f7d4f"), hexc("#d9d4c7"), hexc("#3c6cc4"))):
        o = on_chest(0.145 + 0.046 * (i % 2), 1.215 - 0.034 * (i // 2))
        r.attach(mesh("Ribbon", box(o, (0.012, 0.021, 0.014), None, 0.003), o - 0.03, o + 0.03, 0.0042, lambda p, n, c=c, o=o: mix(np.tile(c, (len(p), 1)), GOLD, ramp(-np.abs(p[:, 1] - o[1]), -0.006, -0.003))), "chest", mats["cloth"])
    for i in range(2):
        o = on_chest(0.145 + 0.046 * i, 1.128)
        star = add(0.004, *[cap((0, 0, 0), (0, 0.024 * math.sin(t), 0.024 * math.cos(t)), 0.009, 0.003) for t in np.linspace(0, 2 * math.pi, 6)[:-1]])
        r.attach(mesh("Medal", squash_local(star, o + v(0.006, 0, 0), np.eye(3)), o - 0.04, o + 0.04, 0.0040, GOLD), "chest", mats["gold"])
    # A braided cord from his shoulder to the second button.
    hang = [on_chest(0.225, 1.215), on_chest(0.185, 1.105) + v(0.012, 0, 0), on_chest(0.130, 1.055) + v(0.014, 0, 0), on_chest(0.078, 1.085) + v(0.012, 0, 0)]
    hang2 = [on_chest(0.225, 1.215), on_chest(0.200, 1.045) + v(0.012, 0, 0), on_chest(0.135, 0.985) + v(0.014, 0, 0), on_chest(0.078, 1.085) + v(0.012, 0, 0)]

    def curve_(pts, n=26):
        """A smooth line through these points."""
        a = np.array([2 * pts[0] - pts[1]] + list(pts) + [2 * pts[-1] - pts[-2]])
        out = []
        for i in range(1, len(a) - 2):
            for t in np.linspace(0, 1, n, endpoint=False):
                out.append(0.5 * ((2 * a[i]) + (a[i + 1] - a[i - 1]) * t + (2 * a[i - 1] - 5 * a[i] + 4 * a[i + 1] - a[i + 2]) * t ** 2 + (3 * a[i] - a[i - 1] - 3 * a[i + 1] + a[i + 2]) * t ** 3))
        return out + [pts[-1]]
    cords = []
    for line in (curve_(hang), curve_(hang2)):
        beads = []
        for i, o in enumerate(line):
            a = line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]
            side_ = np.cross(a / np.linalg.norm(a), v(1, 0, 0))
            beads.append(o + side_ * 0.0042 * math.sin(i * 1.05))
        cords.append(path(beads, [0.0072 + 0.0012 * math.sin(i * 2.1) for i in range(len(beads))]))
    r.attach(mesh("Cord", add(0.001, *cords), *span(*hang, *hang2, pad=0.03), 0.0044, lambda p, n: mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.5, ramp(np.sin((p[:, 1] + p[:, 2] * 1.6) * 560), 0.3, 0.9) * 0.8)), "chest", mats["linen"])
    collar = both(shell(cap((-0.005, 0, 1.27), (-0.005, 0, 1.36), 0.172, 0.150), 0.013), plane((0, 0, 1.345), (-0.22, 0, 1)), 0.006)
    collar = cut(both(collar, plane((0, 0, 1.25), (0, 0, -1))), box((0.2, 0, 1.33), (0.12, 0.030, 0.12)), 0.004)

    def collar_color(p, n):
        turn, high = np.abs(np.arctan2(p[:, 1], p[:, 0])), p[:, 2] - p[:, 0] * 0.22
        c = mix(np.tile(NAVY_D, (len(p), 1)), GOLD, ramp(high, 1.326, 1.329))
        # Three gold leaves on each side of the opening.
        a, b = (((turn - 0.22) / 0.20) % 1.0 - 0.5) * 0.030, high - 1.294
        leaf = np.abs(a) - 0.0088 * np.clip(1 - (b / 0.0185) ** 2, 0, 1)
        on_ = ramp(-leaf, -0.0008, 0.0006) * (np.abs(b) < 0.0185) * (turn > 0.22) * (turn < 0.82)
        c = mix(c, GOLD, on_)
        return mix(c, GOLD * 0.45, on_ * ramp(-np.minimum(np.abs(a), np.abs((np.abs(a) + b * 0.8) % 0.008 - 0.004)), -0.0011, -0.0004)), 0.0018 * on_
    r.attach(mesh("Collar", collar, (-0.22, -0.22, 1.22), (0.22, 0.22, 1.42), 0.0068, collar_color), "chest", mats["cloth"])

    for s, k in SIDES:
        # Epaulettes with a fringe
        o = r.head["upper_arm." + s] + v(0, 0.010 * k, 0.118)
        q = between_z(v(0, 0.36 * k, 0.93))
        pad = squash_local(add(0.01, disc((0, 0.0, 0), 0.090, 0.015, None, 0.010), box((0, -0.075 * k, 0.004), (0.050, 0.075, 0.011), None, 0.008)), o, np.eye(3) @ rot(-21 * k, 0, 0))
        r.attach(mesh("Epaulette" + s, pad, o - v(0.12, 0.19, 0.12), o + v(0.12, 0.19, 0.12), 0.0060, lambda p, n, o=o: mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.5, np.maximum(ramp(-np.abs(np.linalg.norm(p - o, axis=1) - 0.066), -0.0045, -0.0025), ramp(-np.abs(np.linalg.norm(p - o, axis=1) - 0.046), -0.0035, -0.0020)) * 0.9)), "shoulder." + s, mats["gold"])
        fringe = add(0.002, *[cap(o + rot(-21 * k, 0, 0) @ v(0.086 * math.cos(t), 0.086 * math.sin(t) * k, -0.004), o + rot(-21 * k, 0, 0) @ v(0.099 * math.cos(t), 0.099 * math.sin(t) * k, 0) + v(0, 0, -0.062), 0.0105, 0.0085) for t in np.linspace(-0.45, math.pi + 0.45, 19)])
        r.attach(mesh("Fringe" + s, fringe, o - v(0.14, 0.14, 0.16), o + v(0.14, 0.14, 0.08), 0.0068, lambda p, n: mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.55, ramp(-n[:, 2], -0.2, 0.8))), "shoulder." + s, mats["gold"])
        w0 = r.head["hand." + s]
        _, gd, ge, gn = arm_frame(r, s)

        def glove_color(p, n, w0=w0, gd=gd, ge=ge, gn=gn):
            a, b = (p - w0) @ gd / 1.5, (p - w0) @ ge / 1.5
            c, h, back = flat(GLOVE)(p, n), np.zeros(len(p)), ramp(-n @ gn, 0.15, 0.45)
            for o in (-0.030, 0.0, 0.030):
                c, h = sewn(c, h, b - o * (0.6 + a * 6), a, GLOVE * 0.45, GLOVE * 0.7, back * ramp(a, 0.012, 0.018) * ramp(0.062 - a, 0, 0.004), ())
            return c, h
        r.attach(mesh("Glove" + s, add(0.012, hand(r, s, 1.5, fist=True), ring(w0 + r.dir("hand." + s) * 0.004, 0.047, 0.019, between_z(r.dir("hand." + s)))), w0 + v(-0.21, -0.09 if k > 0 else -0.31, -0.31), w0 + v(0.21, 0.31 if k > 0 else 0.09, 0.10), 0.0080, glove_color), "hand." + s, mats["linen"])

    belt = squash(ring((0, 0, 0.865), 0.192, 0.026), (0, 0, 0.865), (0.96, 1.10, 1.2))

    def belt_color(p, n):
        k, up = stitches(np.abs(p[:, 2] - 0.865) - 0.0205, np.arctan2(p[:, 1], p[:, 0]) * 0.2)
        return mix(np.tile(BLACK * 1.25, (len(p), 1)), BELT_T, k * 0.8), up
    r.attach(mesh("Belt", belt, (-0.25, -0.28, 0.80), (0.25, 0.28, 0.93), 0.0070, belt_color), r.along(["hips", "spine"], (0.04,)), mats["leather"])
    wreath = add(0.001, cut(box((0.205, 0, 0.865), (0.016, 0.046, 0.036), None, 0.010), box((0.222, 0, 0.865), (0.006, 0.039, 0.029), None, 0.006), 0.002), squash_local(add(0.002, *[cap((0, 0, 0), (0, 0.021 * math.sin(t), 0.021 * math.cos(t)), 0.0085, 0.0030) for t in np.linspace(0, 2 * math.pi, 6)[:-1]]), v(0.217, 0, 0.865), np.eye(3)))
    r.attach(mesh("Buckle", wreath, (0.16, -0.07, 0.81), (0.25, 0.07, 0.92), 0.0046, GOLD), "hips", mats["gold"])

    hang_ = drape((-0.02, 0), 0.86, 0.46, 0.0145, 13, 1)

    def skirt(p):
        z = p[:, 2]
        t = np.clip((0.86 - z) / 0.40, 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0] + 0.02)
        rad = np.hypot((p[:, 0] + 0.02) / 0.95, p[:, 1] / 1.08) - (0.192 + 0.094 * t) + hang_(p)
        front = (0.42 + 0.35 * t) - np.abs(ang)
        hem = (0.47 + 0.05 * np.cos(ang)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.011, front * 0.2), np.maximum(z - 0.87, hem)) * 0.8

    def skirt_w(p):
        t = ramp(0.80 - p[:, 2], 0.0, 0.30)
        back = ramp(-p[:, 0], 0.02, 0.12)
        two = ramp(0.62 - p[:, 2], -0.06, 0.06)
        out = {"coat1": t * back * (1 - two), "coat2": t * back * two}
        left = ramp(p[:, 1], -0.06, 0.06)
        # In front it goes along with a lifted leg from higher up, or the thigh comes through its side.
        lap = ramp(0.82 - p[:, 2], 0.0, 0.17) * (1 - back)
        out["thigh.L"], out["thigh.R"] = lap * left, lap * (1 - left)
        out["hips"] = 1 - t * back - lap
        return out

    def skirt_color(p, n):
        ang = np.arctan2(p[:, 1], p[:, 0] + 0.02)
        high = p[:, 2] - (0.492 + 0.05 * np.cos(ang))
        c = mix(np.tile(NAVY, (len(p), 1)), NAVY_D, ramp(-n[:, 2], 0, 0.8))
        out = n[:, 0] * (p[:, 0] + 0.02) + n[:, 1] * p[:, 1]
        c = mix(c, LINING * 0.75, ramp(-out, 0.02, 0.06))
        h = np.zeros(len(p))
        for a in (1.15, 2.2):
            c, h = sewn(c, h, (np.abs(ang) - a) * 0.23, p[:, 2], LINE, THREAD, (out > 0) * (high > 0.012), (0.0070,))
        k, up = stitches(high - 0.0165, ang * 0.24)
        c, h = mix(c, THREAD, k * (out > 0)), h + up
        return mix(c, GOLD, ramp(-np.abs(high), -0.0090, -0.0072)), h
    r.attach(mesh("Skirt", skirt, (-0.34, -0.34, 0.40), (0.30, 0.34, 0.90), 0.0098, skirt_color), skirt_w, mats["cloth"])

    # --- Trousers and tall boots ---
    legs = [path([r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s] + v(0, 0, 0.12)], [0.102, 0.088, 0.080]) for s, _ in SIDES]

    def trouser_color(p, n):
        c, h, a = mix(np.tile(CREAM, (len(p), 1)), CREAM * 0.65, ramp(-n[:, 2], 0, 0.9)), np.zeros(len(p)), np.abs(p[:, 1])
        outer = a > M["hip_w"] + 0.04
        c = mix(c, STRIPE, ramp(-np.abs(p[:, 0]), -0.0125, -0.0110) * outer)
        c = mix(c, GOLD, ramp(-np.abs(np.abs(p[:, 0]) - 0.0145), -0.0028, -0.0018) * outer)
        c, h = sewn(c, h, p[:, 0], p[:, 2], CREAM * 0.5, CREAM * 0.7, a < M["hip_w"] - 0.02, (0.0065,))
        return c, h
    # Slimmer where the coat always hangs over them, so that a high kick doesn't push a thigh through the cloth.
    whole = add(0.035, egg((0, 0, 0.735), (0.142, 0.165, 0.10)), add(0, *legs))
    covered = lambda p: 0.030 * ramp(np.abs(np.arctan2(p[:, 1], p[:, 0] + 0.02)), 0.85, 1.35) * ramp(p[:, 2], 0.56, 0.66) * ramp(-p[:, 2], -0.86, -0.80)
    knees = leg_folds(r, 0.0110, 0.0, 0.095, 3)
    r.attach(mesh("Trousers", rough(split_legs(lambda p: whole(p) + covered(p) + knees(p) * ramp(0.58 - p[:, 2], 0.0, 0.06), r), 0.003, 17), (-0.22, -0.30, 0.20), (0.22, 0.30, 0.88), 0.0108, trouser_color), leg_weights(r), mats["linen"])
    for s, k in SIDES:
        a, kn = r.head["foot." + s], r.head["shin." + s]
        y = a[1]
        shaft = both(add(0.02, path([kn, v(a[0], y, 0.24), v(a[0], y, 0.11)], [0.112, 0.092, 0.080]), egg((-0.030, y, 0.31), (0.080, 0.086, 0.11))), plane(kn + v(0, 0, -0.03), (-0.35, 0, 1)), 0.008)
        foot = add(0.045, egg((0.045, y, 0.080), (0.155, 0.085, 0.074)), egg((0.155, y + 0.008 * k, 0.066), (0.095, 0.088, 0.062)))
        boot = both(add(0.045, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        so = lambda p: ramp(0.034 - p[:, 2], -0.003, 0.003)
        wrinkles = creases((a[0] + 0.010, y, 0.158), (0.15, 0, -1), (1, 0.2 * k, 0), 0.062, 0.0095, 3.2, 1 + k, 0.45)

        def boot_color(p, n, so=so, q=kn, y=y):
            x, z = p[:, 0], p[:, 2]
            c, h, up_ = np.tile(BOOT * 1.35, (len(p), 1)), np.zeros(len(p)), ramp(z, 0.036, 0.040)
            c, h = sewn(c, h, x - 0.150 + 5.0 * (p[:, 1] - y) ** 2, p[:, 1], INK * 0.6, BOOT_T, up_ * (z < 0.16), (-0.0065, -0.0125))
            c, h = sewn(c, h, x + 0.045 - 0.12 * np.maximum(0.2 - z, 0), z, INK * 0.6, BOOT_T, up_ * (z < 0.36), (0.0065,))
            c = mix(c, INK, so(p))
            k, up = stitches(z - 0.0325, np.arctan2(p[:, 1] - y, x - 0.05) * 0.12, 0.0115, 0.0020)
            c, h = mix(c, SOLE_T, k), h + up
            return mix(c, GOLD, ramp(z - x * 0.35, q[2] - 0.062, q[2] - 0.058)), h
        r.attach(mesh("Boot" + s, lambda p, b=boot, so=so: b(p) - 0.007 * so(p) + wrinkles(p), (-0.17, y - 0.15, -0.01), (0.30, y + 0.15, 0.50), 0.0088, boot_color), r.along(["shin." + s, "foot." + s], (0.035,)), mats["leather"])
        # A strap with a buckle over the instep.
        band_ = both(grow(boot, 0.008), box((0.055, y, 0.135), (0.017, 0.14, 0.12), rot(0, 38, 0), 0.003), 0.003)
        r.attach(mesh("BootStrap" + s, both(band_, plane((0, 0, 0.045), (0, 0, -1))), (-0.12, y - 0.13, 0.03), (0.18, y + 0.13, 0.24), 0.0062, BOOT * 1.7), r.along(["shin." + s, "foot." + s], (0.035,)), mats["leather"])
        a_ = rot(0, 38, 0)[:, 2]
        o = v(0.055, y, 0.135) + a_ * next(x for x in np.linspace(0.12, -0.10, 500) if boot((v(0.055, y, 0.135) + a_ * x)[None])[0] <= 0.0085)
        o = o + v(0, 0.030 * k, 0) + a_ * -0.006
        r.attach(mesh("BootBuckle" + s, cut(box(o, (0.021, 0.015, 0.006), rot(0, 38, 0) @ rot(-22 * k, 0, 0), 0.003), box(o, (0.013, 0.008, 0.02), rot(0, 38, 0) @ rot(-22 * k, 0, 0), 0.002), 0.002), o - 0.035, o + 0.035, 0.0038, GOLD), r.along(["shin." + s, "foot." + s], (0.035,)), mats["gold"])

    # --- Folded wings and tail feathers ---
    def feather(a, b, wide, thin, side):
        a, b, side = v(*a), v(*b), v(*side)
        z = (b - a) / np.linalg.norm(b - a)
        y = np.cross(z, side)
        y /= np.linalg.norm(y)
        q = np.stack([np.cross(y, z), y, z], axis=1)
        L = np.linalg.norm(b - a) / 2
        return egg((a + b) / 2, (wide, thin, L * 1.05), q)
    for s, k in SIDES:
        W, E_, T = r.head["wing1." + s], r.head["wing2." + s], r.tail["wing2." + s]
        quills, coverts = [], []
        for i in range(7):
            f = i / 6
            a = E_ + v(0.075 - 0.15 * f, -0.012 * k * (i % 2), -0.03 - 0.02 * f)
            b = v(-0.13 - 0.265 * f, (0.215 + 0.055 * f) * k, 0.80 - 0.32 * f ** 0.8)
            quills.append(feather(a, b, 0.052, 0.014, (1, 0, 0)))
        for i in range(6):
            f = i / 5
            a = E_ + v(0.075 - 0.14 * f, 0.022 * k, 0.03 - 0.02 * f)
            coverts.append(feather(a, a + v(-0.025 - 0.045 * f, 0.016 * k, -0.27 - 0.08 * f), 0.050, 0.018, (1, 0, 0)))
        arm = add(0.03, cap(W, E_, 0.050, 0.060), cap(E_ + v(0.05, 0, 0.0), E_ + v(-0.07, 0, -0.01), 0.056, 0.050))
        low, mid = add(0.004, *quills), add(0.005, *coverts)
        wing = add(0.010, add(0.008, low, mid), arm)

        def wing_color(p, n, low=low, mid=mid, arm=arm, E_=E_):
            a, b, c = low(p), mid(p), arm(p)
            tip = ramp(E_[2] - p[:, 2], 0.40, 0.72)
            q = mix(np.tile(PLUME, (len(p), 1)), PLUME_D, tip)
            q = mix(q, PLUME_L, ramp(a - np.minimum(b, c), -0.002, 0.010) * 0.55)
            edge = ramp(np.sin((p[:, 0] * 1.0 + p[:, 2] * 0.12) * 145), 0.45, 1.0)
            return mix(mix(q, PLUME_D * 0.8, edge * 0.45), PLUME, ramp(b - c, 0.0, 0.02) * 0.7)
        def wing_w(p, s=s, low=low, mid=mid, arm=arm):
            # Every feather hangs from the outer bone. Only the arm bends at the joint.
            feathers = ramp(arm(p) - np.minimum(low(p), mid(p)), -0.015, 0.02)
            joint = ramp((p - r.head["wing2." + s]) @ r.dir("wing1." + s), -0.09, 0.0)
            outer = np.maximum(feathers, joint)
            return {"wing1." + s: 1 - outer, "wing2." + s: outer}
        r.attach(mesh("Wing" + s, wing, *span(W, E_, T, v(-0.44, 0.31 * k, 0.45), v(-0.10, 0.2 * k, 1.42), pad=0.05), 0.0100, wing_color), wing_w, mats["plume"])
    # The feathers hang under the coat and move with it, so they can only come out below its hem.
    fan = [feather((-0.130, 0.026 * i, 0.66), (-0.285 + 0.010 * abs(i), 0.064 * i, 0.265 + 0.022 * abs(i)), 0.046, 0.013, (0, 1, 0)) for i in range(-2, 3)]
    r.attach(mesh("TailFan", add(0.004, *fan), (-0.40, -0.24, 0.18), (-0.06, 0.24, 0.76), 0.0100, lambda p, n: mix(np.tile(TAIL, (len(p), 1)), TAIL_D * 0.9, ramp(np.sin(p[:, 1] * 85), 0.3, 1.0) * 0.6)), skirt_w, mats["plume"])
    bigger(BIG_HEAD, ("Head", "Beak", "Eye", "Cap"))
    return r
