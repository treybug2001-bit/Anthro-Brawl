"""Marshal Talon: high ranking eagle officer. The heavy rushdown."""
from parts import *
from rig import Rig

WHITE, SHADE, BEAK, BEAK_D = hexc("#f4f1ea"), hexc("#c9c3b8"), hexc("#f3b323"), hexc("#c57a12")
NAVY, NAVY_D, GOLD, RED = hexc("#22366b"), hexc("#141f40"), hexc("#e0ae3d"), hexc("#b3222c")
CREAM, BLACK, GLOVE = hexc("#e6dfcc"), hexc("#1b1a1f"), hexc("#f3efe6")
PLUME, PLUME_D, PLUME_L = hexc("#6b4428"), hexc("#38220f"), hexc("#a37647")

M = dict(hip=0.72, waist=0.83, chest=1.02, neck=1.29, head=1.38, top=1.80, sh_w=0.265, sh_z=1.205,
         upper=0.245, fore=0.235, hand=0.15, hip_w=0.118, knee=0.43, ankle=0.14, foot=0.19, skull=(0.02, 1.54), snout=(0.20, 1.50), lying=0.23)
BIG_HEAD = enlarge((0.0, 0, 1.34), 1.12, 1.32, 1.42)


def make():
    r = Rig("Talon", M)
    r.chain(["tail1", "tail2"], [(-0.17, 0, 0.72), (-0.30, 0, 0.56), (-0.42, 0, 0.40)], "hips")
    r.chain(["coat1", "coat2"], [(-0.15, 0, 0.80), (-0.20, 0, 0.62), (-0.235, 0, 0.44)], "hips")
    for s, k in SIDES:
        r.chain(["wing1." + s, "wing2." + s], [(-0.18, 0.10 * k, 1.16), (-0.27, 0.235 * k, 1.34), (-0.33, 0.27 * k, 0.62)], "chest")
    r.build()
    mats = {
        "fur": material("Feathers", 0.82), "cloth": material("Cloth", 0.85), "gold": material("Gold", 0.3, 0.9), "leather": material("Leather", 0.3, coat=0.3),
        "eye": material("Eye", 0.12), "glint": material("Glint", 0.2, glow=(1, 1, 1)), "beak": material("Beak", 0.35, coat=0.2),
    }

    # --- Head: feathered skull with a ragged collar of feathers ---
    skull = add(0.04, egg((-0.005, 0, 1.530), (0.165, 0.148, 0.150)), egg((0.04, 0, 1.480), (0.130, 0.130, 0.105)))
    brow = mirror(egg((0.112, 0.068, 1.578), (0.072, 0.040, 0.024), rot(0, 20, 16)))
    spikes = []
    for row, (z, rad, drop, n) in enumerate(((1.44, 0.085, 0.105, 11), (1.385, 0.105, 0.075, 13))):
        for t in np.linspace(0, 2 * math.pi, n + 1)[:-1] + row * 0.2:
            c, s_ = math.cos(t), math.sin(t)
            spikes.append(cap((rad * c, rad * s_, z), ((rad + 0.075) * c, (rad + 0.080) * s_, z - drop), 0.046, 0.008))
    crest = [cap((-0.10, y, z), (-0.235, y * 1.5, z - 0.045), 0.050, 0.008) for y, z in ((0, 1.60), (0.06, 1.555), (-0.06, 1.555), (0.03, 1.50), (-0.03, 1.50), (0.10, 1.49), (-0.10, 1.49))]
    fur = add(0.03, skull, cap((-0.01, 0, 1.28), (0, 0, 1.46), 0.115, 0.115))
    fur = add(0.014, fur, *spikes)
    fur = add(0.016, fur, *crest)
    fur = add(0.022, fur, brow)
    fur = cut(fur, mirror(ball((0.140, 0.074, 1.520), 0.042)), 0.012)
    fur = rough(fur, 0.0020, 50)

    def fur_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c = mix(np.tile(WHITE, (len(p), 1)), SHADE, ramp(-n[:, 2], 0.0, 0.8) * 0.8)
        streak = ramp(np.sin(np.arctan2(p[:, 1], x) * 26 + np.sin(z * 60)), 0.6, 1.0) * ramp(1.45 - z, 0, 0.05)
        c = mix(c, SHADE * 0.92, streak * 0.6)
        eyes = np.linalg.norm(np.stack([x - 0.146, a - 0.074, z - 1.520], axis=1), axis=1)
        return mix(c, INK * 1.5, ramp(-eyes, -0.060, -0.046) * 0.92)
    r.attach(mesh("Head", fur, (-0.30, -0.26, 1.18), (0.28, 0.26, 1.72), 0.0090, fur_color), r.along(["chest", "neck", "head"], (0.03, 0.05)), mats["fur"])
    upper = squash(add(0.02, path([(0.08, 0, 1.505), (0.20, 0, 1.512), (0.285, 0, 1.482), (0.318, 0, 1.425), (0.312, 0, 1.385)], [0.082, 0.066, 0.045, 0.022, 0.005]), egg((0.12, 0, 1.50), (0.07, 0.08, 0.062))), (0.2, 0, 1.5), (1, 0.80, 1))
    upper = cut(upper, box((0.17, 0, 1.425), (0.125, 0.12, 0.030), rot(0, 4, 0)), 0.008)
    upper = cut(upper, mirror(egg((0.185, 0.052, 1.535), (0.016, 0.010, 0.008))), 0.004)
    lower = squash(path([(0.06, 0, 1.440), (0.18, 0, 1.436), (0.258, 0, 1.430)], [0.056, 0.038, 0.012]), (0.15, 0, 1.44), (1, 0.85, 0.75))
    tint = lambda p, n: mix(mix(np.tile(BEAK, (len(p), 1)), BEAK_D, ramp(p[:, 0] - (p[:, 2] - 1.45) * 0.6, 0.27, 0.33)), hexc("#ffd257"), ramp(0.155 - p[:, 0], 0.0, 0.03) * 0.8)
    r.attach(mesh("BeakUpper", upper, (0.0, -0.12, 1.34), (0.37, 0.12, 1.62), 0.0065, tint), "head", mats["beak"])
    r.attach(mesh("BeakLower", lower, (0.0, -0.1, 1.37), (0.32, 0.1, 1.5), 0.0065, lambda p, n: tint(p, n) * 0.82), "head", mats["beak"])
    for s, k in SIDES:
        eye("Eye", r, mats, (0.128, 0.076 * k, 1.520), 0.041, (1, 0.30 * k, 0.0), hexc("#f7c51d"), s, 42, (0.13, 0.076 * k, 1.534), (-0.30, 0.55 * k, -1), WHITE * 0.95)

    # --- Peaked cap ---
    tilt = rot(0, -7, 0)
    top = v(-0.012, 0, 1.640)
    band = squash_local(disc((0, 0, 0.012), 0.158, 0.034, None, 0.008), top, tilt, (1.03, 0.94, 1))
    crown = squash_local(add(0.03, disc((0.0, 0, 0.095), 0.212, 0.026, rot(0, -7, 0), 0.022), disc((0, 0, 0.062), 0.146, 0.034, None, 0.01)), top, tilt, (1.03, 0.97, 1))
    r.attach(mesh("CapCrown", crown, (-0.27, -0.25, 1.60), (0.27, 0.25, 1.82), 0.0080, lambda p, n: mix(np.tile(WHITE, (len(p), 1)), SHADE, ramp(-n[:, 2], 0, 0.8))), "head", mats["cloth"])
    r.attach(mesh("CapBand", band, (-0.22, -0.2, 1.55), (0.22, 0.2, 1.72), 0.0070, lambda p, n: mix(np.tile(NAVY, (len(p), 1)), GOLD, ramp(-np.abs((p - top) @ tilt[:, 2] + 0.006), -0.011, -0.007))), "head", mats["cloth"])
    visor = squash_local(disc((0, 0, 0), 0.178, 0.0075, None, 0.006), top + v(0.062, 0, -0.010), rot(0, 13, 0), (1.05, 0.90, 1))
    visor = both(visor, plane((0.085, 0, 0), (-1, 0, 0)), 0.006)
    r.attach(mesh("CapVisor", visor, (0.05, -0.24, 1.52), (0.31, 0.24, 1.70), 0.0065, lambda p, n: mix(np.tile(BLACK, (len(p), 1)), GOLD, ramp(np.hypot((p[:, 0] - 0.05) / 1.05, p[:, 1] / 0.90), 0.160, 0.165))), "head", mats["leather"])
    badge = add(0.006, ball((0, 0, 0), 0.022), *[cap((0, 0, 0.0), (0, 0.075 * k, 0.026 - i * 0.017), 0.011, 0.003) for i in range(3) for _, k in SIDES], cap((0, 0, 0), (0, 0, 0.040), 0.012, 0.004))
    o = top + tilt @ v(0.172, 0, 0.055)
    r.attach(mesh("CapBadge", squash_local(badge, o, tilt), o - 0.09, o + 0.09, 0.0050, GOLD), "head", mats["gold"])

    # --- Greatcoat ---
    torso = add(0.07, egg((0.012, 0, 1.125), (0.218, 0.270, 0.200)), egg((0, 0, 0.90), (0.170, 0.195, 0.16)))
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        sleeves.append(path([a + v(0, -0.02 * k, 0), b, c - r.dir("forearm." + s) * 0.01], [0.118, 0.100, 0.082]))
    arms = add(0, *sleeves)
    flap = both(grow(torso, 0.012), box((0.2, 0, 1.03), (0.2, 0.105, 0.21), None, 0.02), 0.006)
    coat = rough(add(0.012, add(0.06, torso, arms), flap), 0.0045, 15)

    def sash(p):
        return (p - v(0, 0, 1.06)) @ (v(0, 0.62, 0.78))

    def coat_color(p, n):
        c = mix(np.tile(NAVY, (len(p), 1)), NAVY_D, ramp(-n[:, 2], 0.0, 0.9) * 0.8)
        side = torso(p) < arms(p)
        for s, k in SIDES:
            t = (p - r.head["hand." + s]) @ r.dir("forearm." + s)
            for q in (-0.075, -0.045):
                c = mix(c, GOLD, ramp(-np.abs(t - q), -0.011, -0.007) * ~side)
        edge = np.abs(np.abs(p[:, 1]) - 0.112)
        c = mix(c, GOLD, ramp(-edge, -0.008, -0.004) * (p[:, 0] > 0.08) * side * ramp(p[:, 2], 0.80, 0.82))
        return c
    r.attach(mesh("Coat", coat, (-0.30, -0.70, 0.74), (0.32, 0.70, 1.40), 0.0098, coat_color), body_weights(r, torso, arms, 0.06), mats["cloth"])
    band = both(cut(grow(torso, 0.020), grow(torso, 0.002)), lambda p: np.abs(sash(p)) - 0.036, 0.006)
    r.attach(mesh("Sash", band, (-0.32, -0.34, 0.78), (0.32, 0.34, 1.38), 0.0100, lambda p, n: mix(np.tile(RED, (len(p), 1)), GOLD, ramp(np.abs(sash(p)), 0.024, 0.029))), torso_weights(r), mats["cloth"])

    def on_chest(y, z):
        """Front surface point of the coat at this height and side."""
        x = np.linspace(0.05, 0.34, 400)
        d = coat(np.stack([x, np.full(400, y), np.full(400, z)], axis=1))
        return v(x[np.argmin(np.abs(d))], y, z)
    for z in (0.90, 0.985, 1.07, 1.155):
        for s, k in SIDES:
            o = on_chest(0.070 * k, z)
            r.attach(mesh("Button", squash(ball(o, 0.018), o, (0.6, 1, 1)), o - 0.03, o + 0.03, 0.0042, GOLD), "chest" if z > 1.0 else "spine", mats["gold"])
    for i, c in enumerate((hexc("#b3222c"), hexc("#2f7d4f"), hexc("#d9d4c7"), hexc("#3c6cc4"))):
        o = on_chest(0.145 + 0.046 * (i % 2), 1.215 - 0.034 * (i // 2))
        r.attach(mesh("Ribbon", box(o, (0.012, 0.021, 0.014), None, 0.003), o - 0.03, o + 0.03, 0.0042, lambda p, n, c=c, o=o: mix(np.tile(c, (len(p), 1)), GOLD, ramp(-np.abs(p[:, 1] - o[1]), -0.006, -0.003))), "chest", mats["cloth"])
    for i in range(2):
        o = on_chest(0.145 + 0.046 * i, 1.128)
        star = add(0.004, *[cap((0, 0, 0), (0, 0.024 * math.sin(t), 0.024 * math.cos(t)), 0.009, 0.003) for t in np.linspace(0, 2 * math.pi, 6)[:-1]])
        r.attach(mesh("Medal", squash_local(star, o + v(0.006, 0, 0), np.eye(3)), o - 0.04, o + 0.04, 0.0040, GOLD), "chest", mats["gold"])
    collar = both(shell(cap((-0.005, 0, 1.27), (-0.005, 0, 1.36), 0.172, 0.150), 0.013), plane((0, 0, 1.345), (-0.22, 0, 1)), 0.006)
    collar = cut(both(collar, plane((0, 0, 1.25), (0, 0, -1))), box((0.2, 0, 1.33), (0.12, 0.030, 0.12)), 0.004)
    r.attach(mesh("Collar", collar, (-0.22, -0.22, 1.22), (0.22, 0.22, 1.42), 0.0075, lambda p, n: mix(np.tile(NAVY_D, (len(p), 1)), GOLD, ramp(p[:, 2] - p[:, 0] * 0.22, 1.325, 1.331))), "chest", mats["cloth"])

    for s, k in SIDES:
        # Epaulettes with a fringe
        o = r.head["upper_arm." + s] + v(0, 0.010 * k, 0.118)
        q = between_z(v(0, 0.36 * k, 0.93))
        pad = squash_local(add(0.01, disc((0, 0.0, 0), 0.090, 0.015, None, 0.010), box((0, -0.075 * k, 0.004), (0.050, 0.075, 0.011), None, 0.008)), o, np.eye(3) @ rot(-21 * k, 0, 0))
        r.attach(mesh("Epaulette" + s, pad, o - v(0.12, 0.19, 0.12), o + v(0.12, 0.19, 0.12), 0.0068, GOLD), "shoulder." + s, mats["gold"])
        fringe = add(0.002, *[cap(o + rot(-21 * k, 0, 0) @ v(0.086 * math.cos(t), 0.086 * math.sin(t) * k, -0.004), o + rot(-21 * k, 0, 0) @ v(0.099 * math.cos(t), 0.099 * math.sin(t) * k, 0) + v(0, 0, -0.062), 0.0105, 0.0085) for t in np.linspace(-0.45, math.pi + 0.45, 19)])
        r.attach(mesh("Fringe" + s, fringe, o - v(0.14, 0.14, 0.16), o + v(0.14, 0.14, 0.08), 0.0068, lambda p, n: mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.55, ramp(-n[:, 2], -0.2, 0.8))), "shoulder." + s, mats["gold"])
        w0 = r.head["hand." + s]
        r.attach(mesh("Glove" + s, add(0.012, hand(r, s, 1.5, fist=True), ring(w0 - r.dir("hand." + s) * 0.004, 0.060, 0.021, between_z(r.dir("hand." + s)))), w0 + v(-0.21, -0.09 if k > 0 else -0.31, -0.31), w0 + v(0.21, 0.31 if k > 0 else 0.09, 0.10), 0.0088, flat(GLOVE)), "hand." + s, mats["cloth"])

    belt = squash(ring((0, 0, 0.865), 0.192, 0.026), (0, 0, 0.865), (0.96, 1.10, 1.2))
    r.attach(mesh("Belt", belt, (-0.25, -0.28, 0.80), (0.25, 0.28, 0.93), 0.0078, BLACK), r.along(["hips", "spine"], (0.04,)), mats["leather"])
    r.attach(mesh("Buckle", box((0.205, 0, 0.865), (0.016, 0.046, 0.036), None, 0.010), (0.16, -0.07, 0.81), (0.25, 0.07, 0.92), 0.0055, GOLD), "hips", mats["gold"])

    def skirt(p):
        z = p[:, 2]
        t = np.clip((0.86 - z) / 0.40, 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0] + 0.02)
        rad = np.hypot((p[:, 0] + 0.02) / 0.95, p[:, 1] / 1.08) - (0.192 + 0.085 * t + 0.010 * t * np.cos(ang * 9))
        front = (0.42 + 0.35 * t) - np.abs(ang)
        hem = (0.47 + 0.05 * np.cos(ang)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.011, front * 0.2), np.maximum(z - 0.87, hem)) * 0.8

    def skirt_w(p):
        t = ramp(0.80 - p[:, 2], 0.0, 0.30)
        back = ramp(-p[:, 0], 0.02, 0.12)
        out = {"hips": 1 - t}
        two = ramp(0.62 - p[:, 2], -0.06, 0.06)
        out["coat1"], out["coat2"] = t * back * (1 - two), t * back * two
        left = ramp(p[:, 1], -0.06, 0.06)
        out["thigh.L"], out["thigh.R"] = t * (1 - back) * left, t * (1 - back) * (1 - left)
        return out
    r.attach(mesh("Skirt", skirt, (-0.34, -0.34, 0.40), (0.30, 0.34, 0.90), 0.0105, lambda p, n: mix(mix(np.tile(NAVY, (len(p), 1)), NAVY_D, ramp(-n[:, 2], 0, 0.8)), GOLD, ramp(-np.abs(p[:, 2] - (0.492 + 0.05 * np.cos(np.arctan2(p[:, 1], p[:, 0] + 0.02)))), -0.010, -0.006))), skirt_w, mats["cloth"])

    # --- Trousers and tall boots ---
    legs = [path([r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s] + v(0, 0, 0.12)], [0.102, 0.088, 0.080]) for s, _ in SIDES]
    r.attach(mesh("Trousers", rough(split_legs(add(0.035, egg((0, 0, 0.735), (0.142, 0.165, 0.10)), add(0, *legs)), r), 0.003, 17), (-0.22, -0.30, 0.20), (0.22, 0.30, 0.88), 0.0115,
                  lambda p, n: mix(mix(np.tile(CREAM, (len(p), 1)), CREAM * 0.65, ramp(-n[:, 2], 0, 0.9)), RED, ramp(-np.abs(p[:, 0]), -0.014, -0.010) * (np.abs(p[:, 1]) > M["hip_w"] + 0.04))), leg_weights(r), mats["cloth"])
    for s, k in SIDES:
        a, kn = r.head["foot." + s], r.head["shin." + s]
        y = a[1]
        shaft = both(add(0.02, path([kn, v(a[0], y, 0.24), v(a[0], y, 0.11)], [0.112, 0.092, 0.080]), egg((-0.030, y, 0.31), (0.080, 0.086, 0.11))), plane(kn + v(0, 0, -0.03), (-0.35, 0, 1)), 0.008)
        foot = add(0.045, egg((0.045, y, 0.080), (0.155, 0.085, 0.074)), egg((0.155, y + 0.008 * k, 0.066), (0.095, 0.088, 0.062)))
        boot = both(add(0.045, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        so = lambda p: ramp(0.034 - p[:, 2], -0.003, 0.003)
        r.attach(mesh("Boot" + s, lambda p, b=boot, so=so: b(p) - 0.007 * so(p), (-0.17, y - 0.15, -0.01), (0.30, y + 0.15, 0.50), 0.0095,
                      lambda p, n, so=so, q=kn: mix(mix(np.tile(BLACK * 1.3, (len(p), 1)), INK, so(p)), GOLD, ramp(p[:, 2] - p[:, 0] * 0.35, q[2] - 0.062, q[2] - 0.057))), r.along(["shin." + s, "foot." + s], (0.035,)), mats["leather"])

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
        r.attach(mesh("Wing" + s, wing, *span(W, E_, T, v(-0.44, 0.31 * k, 0.45), v(-0.10, 0.2 * k, 1.42), pad=0.05), 0.0105, wing_color), wing_w, mats["fur"])
    fan = [feather((-0.15, 0.03 * i, 0.72), (-0.43 + 0.012 * abs(i), 0.075 * i, 0.36 + 0.02 * abs(i)), 0.050, 0.014, (0, 1, 0)) for i in range(-2, 3)]
    r.attach(mesh("TailFan", add(0.004, *fan), (-0.52, -0.26, 0.26), (-0.08, 0.26, 0.80), 0.0100, lambda p, n: mix(np.tile(WHITE, (len(p), 1)), SHADE * 0.9, ramp(np.sin(p[:, 1] * 85), 0.3, 1.0) * 0.6)), r.along(["hips", "tail1", "tail2"], (0.02, 0.05)), mats["fur"])
    bigger(BIG_HEAD, ("Head", "Beak", "Eye", "Cap"))
    return r
