"""Ringmaster Magnus: a giant of a lion who took the whip away from his tamer. Owner of the whole show, and the boss at the end of the Arcade.
Nobody can play as him, so he has no other colours."""
from parts import *
from rig import Rig

FUR, GOLD_F, PALE, DARK = hexc("#c98538"), hexc("#dda14c"), hexc("#f0dcb4"), hexc("#5d3317")
# The mane, from the face outward.
MANE_I, MANE, MANE_O = hexc("#b5601f"), hexc("#7a3616"), hexc("#3a1b10")
NOSE, LIP, CLAW = hexc("#7d4038"), hexc("#2a1410"), hexc("#e9dcc0")
COAT, COAT_D, COAT_L = hexc("#9c1420"), hexc("#4f0912"), hexc("#c02a31")
LAPEL, LAPEL_E = hexc("#1c161d"), hexc("#433743")
BRAID, BRAID_D, GOLD = hexc("#dfae45"), hexc("#8c6220"), hexc("#e3b046")
VEST, VEST_S, SHIRT = hexc("#231c26"), hexc("#8f6a2c"), hexc("#ece4d4")
BREECH, BREECH_D = hexc("#e2d6bd"), hexc("#9f8f72")
BOOT, BOOT_L, BOOT_C, SOLE = hexc("#1d181b"), hexc("#4f434a"), hexc("#6b3d22"), hexc("#3a2a20")
HAT, HAT_L, BAND = hexc("#1b151b"), hexc("#3b303c"), hexc("#a3161f")
BELT, WHIP, WHIP_D = hexc("#241712"), hexc("#5a3019"), hexc("#25130b")
THREAD, SCAR = hexc("#d9a24a"), hexc("#e6b79a")

M = dict(hip=0.800, waist=0.920, chest=1.125, neck=1.385, head=1.46, top=1.97, sh_w=0.375, sh_z=1.300,
         upper=0.300, fore=0.285, hand=0.175, hip_w=0.142, knee=0.450, ankle=0.150, foot=0.20, skull=(0.05, 1.665), snout=(0.31, 1.575), lying=0.32)
BIG_HEAD = enlarge((0.02, 0, 1.45), 1.06, 1.33, 1.44)
HAND = 1.66
# All of him comes into the game this much bigger than he is built and animated here.
SIZE = 1.24
BALANCE = rot(0, -10, 0) @ rot(7, 0, 0)   # how his hat sits
HAT_AT = v(-0.030, 0, 1.800)


def whip_end(r):
    """Where the thong leaves the handle of the whip, which lies in his right fist."""
    w, d, e, n = arm_frame(r, "R")
    return w + (d * 0.086 + e * 0.165 + n * 0.036) * HAND


def equip(r):
    """Places for hitboxes that are no joint: his jaws, his claws, and the end of the whip's handle."""
    r.extra = {"jaws": ("head", BIG_HEAD(v(0.345, 0, 1.500))), "whip": ("hand.R", whip_end(r))}
    # Where the thong of the whip goes while he strikes with it. The animations say so, see rope() in rig.py.
    r.rope = ("lash1", "lash2", "lash3")


def claws_of(r, side, how):
    """Long claws on the ends of the fingers, bent like hooks."""
    out = []
    for i, (o, axes) in enumerate(nail_places(r, side, HAND, how)):
        along, across, down = axes.T
        long = (0.040 if i < 4 else 0.034) * HAND
        out.append(path([o - along * 0.010 * HAND + down * 0.004, o + along * long * 0.50 + down * 0.004, o + along * long * 0.92 + down * 0.030], [0.0125 * HAND, 0.0100 * HAND, 0.0016]))
    return add(0.0, *out)


# What others can have of him: {bone: (file, where it ends at the bottom, how it is turned)}. See write_loose() in export.py.
LOOSE = {"hat": ("magnus_hat", lambda: BIG_HEAD(HAT_AT), BALANCE)}


def make():
    r = Rig("Magnus", M)
    r.chain(["tail1", "tail2", "tail3"], [(-0.19, 0, 0.83), (-0.36, 0, 0.74), (-0.48, 0, 0.55), (-0.56, 0, 0.30)], "hips")
    r.chain(["coat1", "coat2"], [(-0.20, 0, 0.91), (-0.27, 0, 0.69), (-0.33, 0, 0.42)], "hips")
    EYE, GAZE = (0.163, 0.088, 1.668), (1, 0.34, 0.0)
    face_bones(r, BIG_HEAD, (0.085, 0, 1.522), EYE, (0.185, 0.082, 1.722), (0.172, 0.104, 1.498), (0.318, 0.070, 1.528), GAZE)
    for s, k in SIDES:
        r.bone("ear." + s, BIG_HEAD(v(-0.020, 0.150 * k, 1.745)), BIG_HEAD(v(-0.035, 0.225 * k, 1.840)), "head")
        for n in ("palm.", "fist."):
            r.bone(n + s, r.head["hand." + s], r.tail["hand." + s], "hand." + s)
    # Somebody may take it from him.
    r.bone("hat", BIG_HEAD(HAT_AT), BIG_HEAD(HAT_AT + BALANCE @ v(0, 0, 0.16)), "head")
    r.build()
    equip(r)
    COATF = fur((-0.35, 0, -1), (-1, 0, -0.25), 78.0, 26.0, 0.60, 0.70)
    mats = {
        "fur": stuff("Fur", COATF), "mane": stuff("Mane", fur((-0.6, 0, -1), (-0.3, 0, -1), 46.0, 10.0, 1.3, 1.1)), "cloth": stuff("Cloth", cloth(0.0115, 0.75, 0.85, 0.10)),
        "silk": stuff("Silk", cloth(0.0090, 0.45, 0.6, 0.05)), "braid": stuff("Braid", cloth(0.0100, 1.2, 0.5, 0.08)), "breech": stuff("Breeches", cloth(0.0125, 0.55, 0.9, 0.10, True)),
        "leather": stuff("Leather", leather(62.0, 0.9, BOOT_L, 0.50, 0.9)), "belt": stuff("Belt", leather(80.0, 0.8, BOOT_C, 0.5, 0.6)), "felt": stuff("Felt", cloth(0.0080, 0.9, 0.8, 0.12)),
        "gold": stuff("Gold", metal(1.3, 0.8, 0.45), 0.6, 0.4), "horn": stuff("Horn", plain(0.7)), "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)), "nose": stuff("Nose", hide(120.0)),
    }
    shade = lambda c, p, n, d=0.62: mix(np.tile(c, (len(p), 1)), c * d, ramp(-n[:, 2], 0.0, 0.9))

    def onto(f, o, way, far=0.8):
        """Where the surface of f is met, coming in from far away against way."""
        o, way = v(*o), v(*way) / np.linalg.norm(v(*way))
        t = np.arange(far, 0, -0.0015)
        return o + way * t[np.argmax(f(o + way * t[:, None]) <= 0)]

    def curved(points, n=8):
        """A smooth line through these points."""
        pts = [v(*q) for q in points]
        a = np.array([2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]])
        out = []
        for i in range(1, len(a) - 2):
            for t in np.linspace(0, 1, n, endpoint=False):
                out.append(0.5 * ((2 * a[i]) + (a[i + 1] - a[i - 1]) * t + (2 * a[i - 1] - 5 * a[i] + 4 * a[i + 1] - a[i + 2]) * t ** 2 + (3 * a[i] - a[i - 1] - 3 * a[i + 1] + a[i + 2]) * t ** 3))
        return np.array(out + [pts[-1]])
    even = lambda values, line: list(np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(values)), values))
    Y, Z = (lambda p: p[:, 1]), (lambda p: p[:, 2])

    # --- Head: a broad flat brow, a long heavy muzzle with round pads for the whiskers, and a chin like a hammer ---
    skull = add(0.05, egg((0.030, 0, 1.645), (0.170, 0.160, 0.150)), egg((0.075, 0, 1.590), (0.150, 0.158, 0.110)))
    cheeks = mirror(egg((0.085, 0.105, 1.560), (0.100, 0.066, 0.088)))
    bridge = add(0.03, cap((0.130, 0, 1.668), (0.318, 0, 1.604), 0.062, 0.052), mirror(cap((0.140, 0.040, 1.656), (0.312, 0.038, 1.604), 0.046, 0.040)))
    muzzle = add(0.035, bridge, cap((0.13, 0, 1.560), (0.285, 0, 1.556), 0.104, 0.084), mirror(egg((0.290, 0.060, 1.540), (0.082, 0.066, 0.062))))
    ridge = mirror(egg((0.146, 0.080, 1.722), (0.066, 0.064, 0.030), rot(0, 18, 14)))
    chin = add(0.035, cap((0.09, 0, 1.480), (0.262, 0, 1.462), 0.092, 0.070), egg((0.286, 0, 1.444), (0.066, 0.084, 0.056)))
    bare = add(0.045, add(0.05, skull, cheeks), muzzle)
    bare = add(0.028, add(0.022, bare, ridge), chin)
    head = cut(bare, mirror(ball(EYE, 0.046)), 0.012)
    # The line of the lips hangs down at the sides, as in all cats, and is drawn up under the nose.
    lips = lambda p: p[:, 2] - (1.492 - 0.012 * ramp(0.285 - p[:, 0], 0.0, 0.05) + 0.012 * ramp(0.215 - p[:, 0], 0.0, 0.05) + 0.022 * np.exp(-(p[:, 1] / 0.016) ** 2) * ramp(p[:, 0], 0.30, 0.35))
    hollow = squash(cap((0.150, 0, 1.490), (0.288, 0, 1.487), 0.080, 0.062), (0.23, 0, 1.488), (1, 1.0, 0.62))
    mouth = Mouth(head, (0.085, 0, 1.522), lips, 0.172, hollow, LIP)
    neck = cap((-0.040, 0, 1.28), (0.010, 0, 1.590), 0.200, 0.150)
    ears = mirror(cut(squash(path([(-0.020, 0.140, 1.745), (-0.030, 0.190, 1.800), (-0.034, 0.212, 1.828)], [0.046, 0.066, 0.050]), (-0.03, 0.19, 1.80), (0.52, 1, 1)),
                      egg((0.006, 0.196, 1.806), (0.022, 0.040, 0.044), rot(-36, 0, 0)), 0.010))
    whole = lambda p: smin(smin(mouth.head(p), neck(p), 0.05), ears(p), 0.016)
    whisker = dots([(0.262, 1.545), (0.285, 1.551), (0.309, 1.552), (0.272, 1.530), (0.297, 1.534), (0.321, 1.535), (0.284, 1.515), (0.308, 1.518)], 0.0056)

    def scar_of(p):
        """Three old claw marks across his left eye and brow, on the side that looks at whoever is watching."""
        y, z = -p[:, 1], p[:, 2]
        out = np.full(len(p), 1.0)
        for off in (0.0, 0.021, 0.042):
            line = np.abs((y - 0.070 - off) + (z - 1.690) * 0.30)
            out = np.minimum(out, line + ramp(np.abs(z - 1.680 + off * 0.5) - 0.085, 0, 0.018) * 0.02)
        return out

    def fur_color(p, n):
        p = mouth.closed(p)
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        rag = 0.011 * noise(p * v(34, 70, 70), 91) + 0.006 * noise(p * v(80, 160, 160), 92)
        c = mix(np.tile(FUR, (len(p), 1)), GOLD_F, ramp(x + rag, 0.10, 0.26) * ramp(z, 1.55, 1.62))
        # Pale round the mouth and on the chin, and a little under the eyes.
        far = np.linalg.norm(np.stack([(x - 0.355) * 0.72, a * 0.66, (z - 1.505) * 0.92], axis=1), axis=1)
        c = mix(c, PALE, ramp(-far + rag, -0.088, -0.060))
        c = mix(c, PALE, ramp(1.478 - z + rag, 0.0, 0.03) * ramp(x, 0.14, 0.22) * 0.9)
        low = np.linalg.norm(np.stack([(x - 0.186) * 0.8, a - 0.092, (z - 1.622) * 1.5], axis=1), axis=1)
        c = mix(c, PALE, ramp(-low + rag * 0.5, -0.050, -0.028) * 0.55)
        # Dark lines run from the eyes to the nose, and the brow is shaded.
        eyes = np.linalg.norm(np.stack([x - 0.180, a - 0.090, z - 1.668], axis=1), axis=1)
        c = mix(c, DARK * 0.55, ramp(-eyes, -0.070, -0.052) * 0.95)
        tear = np.abs(a - 0.060 + (x - 0.215) * 0.22) + 0.3 * np.abs(z - 1.642 + (x - 0.215) * 0.35)
        c = mix(c, DARK * 0.8, ramp(-tear, -0.014, -0.006) * ramp(x, 0.19, 0.21) * ramp(0.285 - x, 0, 0.03) * 0.8)
        frown = np.minimum(np.abs(a - 0.020 - 0.18 * np.maximum(z - 1.72, 0)), np.abs(a - 0.044 - 0.25 * np.maximum(z - 1.72, 0)))
        c = mix(c, DARK, ramp(-frown, -0.0085, -0.0030) * ramp(z, 1.700, 1.725) * ramp(x, 0.08, 0.13) * 0.55)
        inner = np.linalg.norm(np.stack([(x - 0.004) * 1.2, (a - 0.194) * 0.9, (z - 1.804) * 0.8], axis=1), axis=1)
        c = mix(c, DARK, ramp(-ears(p), -0.012, 0.0) * 0.35)
        c = mix(c, PALE * 0.8, ramp(-inner, -0.040, -0.020) * (a > 0.13) * (x > -0.03))
        dot = whisker(x, z) * ramp(a, 0.058, 0.070)
        c = mix(c, DARK * 0.55, dot * 0.85)
        k = ramp(-scar_of(p), -0.0078, -0.0040) * (x > 0.08) * (a > 0.045)
        c = mix(c, SCAR, k * 0.9)
        # The far back of the head lies under the mane.
        c = mix(c, MANE, ramp(-x + rag, 0.03, 0.10) * (1 - ramp(-ears(p), -0.012, 0.0)))
        return mouth.color(p, c), -0.0016 * dot - 0.0016 * k
    neck_w = r.along(["chest", "neck", "head"], (0.05, 0.06))

    def head_w(p):
        base = mouth.weights(neck_w(p), p, ((0.172, 0.104, 1.498), 0.056), ((0.318, 0.070, 1.526), 0.056))
        for s, k in SIDES:
            t = ramp(-ears(p), -0.014, 0.0) * ramp(p[:, 1] * k, 0.125, 0.155) * ramp(p[:, 2], 1.72, 1.76)
            for n in [b for b in base if not b.startswith("ear")]:
                base[n] = base[n] * (1 - t)
            base["ear." + s] = t
        return base
    r.attach(mouth.zones(mesh("Head", whole, (-0.27, -0.33, 1.24), (0.44, 0.33, 1.92), 0.0086, fur_color)), head_w, mats["fur"])
    nose = add(0.014, egg((0.374, 0, 1.606), (0.038, 0.070, 0.031)), egg((0.340, 0, 1.630), (0.052, 0.058, 0.020), rot(0, 20, 0)), cap((0.380, 0, 1.588), (0.362, 0, 1.530), 0.0105))
    nose = cut(nose, mirror(egg((0.404, 0.036, 1.600), (0.020, 0.0165, 0.0120), rot(14, 0, 34))), 0.007)
    nose = cut(nose, box((0.412, 0, 1.575), (0.024, 0.0020, 0.040)), 0.005)
    r.attach(mesh("Nose", nose, (0.27, -0.10, 1.50), (0.44, 0.10, 1.68), 0.0048, lambda p, n: mix(shade(NOSE, p, n, 0.55), INK * 0.8, ramp(-np.hypot(np.abs(p[:, 1]) - 0.036, p[:, 2] - 1.600), -0.020, -0.011) * ramp(p[:, 0], 0.380, 0.392))), "head", mats["nose"])
    for s, k in SIDES:
        eye(r, mats, s, EYE, 0.046, GAZE, DARK * 0.60)
        line = []
        for q in np.linspace(0, 1, 9):
            t = math.radians(8 + 46 * q)
            line.append(onto(bare, (0.02, 0, 1.706 + 0.066 * q - 0.046 * q * q), (math.cos(t), math.sin(t), 0)) + v(0.002, 0, 0))
        brow(r, mats, s, line, even([0.0120, 0.0190, 0.0190, 0.0150, 0.0045], line), MANE * 0.62, tufts=[(i, (-0.014, 0.016, 0.026)) for i in (3, 5, 7)])
    gum = lambda x, y: 1.492 - 0.012 * float(ramp(np.array([0.285 - x]), 0.0, 0.05)[0]) + 0.012 * float(ramp(np.array([0.215 - x]), 0.0, 0.05)[0])
    teeth(r, mats, mouth, "TeethUp", arch(0.340, 0.198, 0.066, 13), 0.0150, lambda x, y: gum(x, y) + 0.004, "head", {3: 0.052, 9: 0.052})
    teeth(r, mats, mouth, "TeethLow", arch(0.324, 0.196, 0.060, 11), 0.0140, lambda x, y: gum(x, y) - 0.004, "jaw", {3: 0.042, 7: 0.042})
    tongue(r, mats, mouth, (0.180, 0, 1.476), (0.300, 0, 1.474), 0.046)
    # A beard on his chin, and the waxed moustache of a man of the ring.
    beard = add(0.010, *[path([(0.336 - 0.35 * abs(y), y, 1.436), (0.374 - 0.6 * abs(y), y * 1.1, 1.436 - long * 0.45), (0.384 - 1.0 * abs(y), y * 0.95, 1.436 - long * 0.8), (0.372 - 1.3 * abs(y), y * 0.8, 1.436 - long)], [0.027, 0.024, 0.014, 0.003]) for y, long in ((0.0, 0.200), (0.026, 0.165), (-0.026, 0.170), (0.050, 0.115), (-0.050, 0.120))])
    strand = lambda p: 0.5 + 0.5 * np.sin(p[:, 1] * 380 + 7 * noise(p * 20, 95))
    beard_c = lambda p, n: (mix(shade(MANE_O * 1.25, p, n, 0.7), MANE, strand(p) * 0.5), 0.0018 * strand(p))
    r.attach(mouth.put(mesh("Beard", beard, (0.22, -0.12, 1.20), (0.44, 0.12, 1.48), 0.0056, beard_c)), "jaw", mats["mane"])
    for s, k in SIDES:
        pts = curved([(0.384, 0.006 * k, 1.560), (0.384, 0.048 * k, 1.552), (0.364, 0.100 * k, 1.540), (0.322, 0.146 * k, 1.550), (0.290, 0.172 * k, 1.588), (0.292, 0.168 * k, 1.626), (0.308, 0.148 * k, 1.630)], 6)
        tache = path(pts, even([0.0110, 0.0190, 0.0185, 0.0135, 0.0085, 0.0050, 0.0026], pts))
        r.attach(mesh("Moustache" + s, tache, *span(*pts, pad=0.04), 0.0046, lambda p, n: (mix(shade(MANE_O * 1.25, p, n, 0.7), MANE, 0.5 * ramp(np.sin((p[:, 1] * 0.4 + p[:, 2]) * 520), 0.0, 1.0)), 0.0012 * np.sin((p[:, 1] * 0.4 + p[:, 2]) * 520))), "head", mats["mane"])

    # --- The mane: a great cloud round his face that runs down over the chest and the shoulders, all of it in long locks ---
    cloud = add(0.07, egg((-0.090, 0, 1.655), (0.165, 0.262, 0.205)), egg((-0.055, 0, 1.500), (0.205, 0.300, 0.190)), egg((0.030, 0, 1.345), (0.190, 0.235, 0.130)), egg((-0.12, 0, 1.340), (0.155, 0.250, 0.140)))
    cloud = add(0.05, cloud, egg((0.125, 0, 1.270), (0.110, 0.130, 0.120)))
    face_ = add(0.03, egg((0.225, 0, 1.605), (0.215, 0.158, 0.165)), egg((0.300, 0, 1.485), (0.170, 0.115, 0.110)))
    hat_hole = cap((-0.03, 0, 1.800), (-0.05, 0, 1.96), 0.118)
    manef = cut(cut(cloud, face_, 0.035), hat_hole, 0.02)
    manef = cut(manef, mirror(ball((-0.020, 0.205, 1.845), 0.052)), 0.02)
    wave_ = lambda p: 0.010 * np.sin(np.arctan2(p[:, 1], p[:, 2] - 1.56) * 17 + 2.2 * np.sin(p[:, 0] * 22) + 3 * noise(p * 9, 77))
    thick_ = lambda p: manef(p) + wave_(p)

    def mane_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        t = np.linalg.norm(np.stack([(x - 0.19) * 0.95, a * 0.95, (z - 1.625) * 0.85], axis=1), axis=1) + 0.035 * noise(p * 14, 78)
        c = mix(mix(np.tile(MANE_I, (len(p), 1)), MANE, ramp(t, 0.155, 0.235)), MANE_O, ramp(t, 0.240, 0.360))
        s_ = np.sin(np.arctan2(p[:, 1], z - 1.56) * 52 + 5 * noise(p * 12, 79))
        c = c * (1 + 0.16 * s_)[:, None]
        return mix(c, c * 0.5, ramp(-n[:, 2], 0.0, 0.9) * 0.7), 0.0032 * s_

    def mane_w(p):
        """It belongs to his head, and what lies on the chest and the back stays there."""
        t = ramp(p[:, 2] + 0.25 * np.maximum(p[:, 0], 0) * 0, 1.300, 1.520)
        return {"head": t ** 1.5, "neck": (1 - t) * t * 1.6, "chest": (1 - t) ** 1.5}
    mane_ = r.attach(mesh("ManeCloud", thick_, (-0.34, -0.38, 1.10), (0.30, 0.38, 1.93), 0.0100, mane_color), mane_w, mats["mane"])

    def flows(p, n):
        """Away from the face, and then down."""
        out = p - v(0.20, 0, 1.63)
        out = out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        fall = ramp(1.72 - p[:, 2], 0.0, 0.25)[:, None]
        return out * (1.0 - 0.45 * fall) + v(-0.15, 0, -0.95) * fall
    grow_on(r, mane_, mane_w, lambda p, n: mane_color(p, n)[0] * 1.08, mats["mane"], lambda p, n: ramp(manef(p) + 0.03, -0.02, 0.0), flows, lambda p, n: 0.115 + 0.045 * ramp(1.50 - p[:, 2], 0.0, 0.15) - 0.045 * ramp(p[:, 2], 1.74, 1.82), 0.235, 0.0225, 27.0, 0.35, 41, wild=11.0)

    # --- His hat: tall, black, and bent from many years on the road ---
    at_hat = lambda f: squash_local(f, HAT_AT, BALANCE)
    tall = 0.275
    side_ = lambda p: 0.128 + 0.022 * ramp(p[:, 2], 0.10, tall) + 0.008 * np.cos(np.arctan2(p[:, 1], p[:, 0]) * 2 + 0.6) * ramp(p[:, 2], 0.08, 0.2)
    bent = lambda p: p - np.stack([-0.012 * np.sin(np.clip(p[:, 2] / tall, 0, 1) * math.pi), 0.010 * np.sin(np.clip(p[:, 2] / tall, 0, 1) * 2.4), np.zeros(len(p))], axis=1)
    crown_ = lambda p: (lambda q: smax(np.hypot(q[:, 0], q[:, 1]) - side_(q), np.abs(q[:, 2] - tall / 2) - tall / 2, 0.012))(bent(p))
    curl_ = lambda p: 0.030 * ramp(np.hypot(p[:, 0], p[:, 1]), 0.150, 0.225) * np.abs(np.sin(np.arctan2(p[:, 1], p[:, 0]))) ** 1.5 - 0.016 * ramp(np.hypot(p[:, 0], p[:, 1]), 0.14, 0.22) * np.abs(np.cos(np.arctan2(p[:, 1], p[:, 0]))) ** 2
    brim_ = lambda p: smax(np.hypot(p[:, 0] / 1.06, p[:, 1]) - 0.222, np.abs(p[:, 2] - curl_(p)) - 0.0090, 0.006)
    roll_ = lambda p: np.hypot(np.hypot(p[:, 0] / 1.06, p[:, 1]) - 0.221, p[:, 2] - curl_(p)) - 0.0125
    hatf = at_hat(add(0.010, crown_, brim_))
    hat_space = lambda p: (p - HAT_AT) @ BALANCE

    def hat_color(p, n):
        q = hat_space(p)
        c, h = shade(HAT, p, n, 0.6), np.zeros(len(p))
        c = mix(c, HAT_L, ramp(noise(q * 9, 83), 0.10, 0.45) * 0.45)
        # Worn along the top edge, and a patch sewn on behind it.
        far = np.hypot(q[:, 0], q[:, 1])
        c = mix(c, HAT_L * 1.25, ramp(q[:, 2], tall - 0.012, tall - 0.004) * ramp(far, 0.120, 0.138) * 0.7)
        ang = np.arctan2(q[:, 1], q[:, 0])
        patch = np.maximum(np.abs((ang + 1.05) * 0.145 + (q[:, 2] - 0.19) * 0.3) - 0.030, np.abs(q[:, 2] - 0.185) - 0.028)
        patch = np.where(far > 0.09, patch, 1.0)
        c = mix(c, hexc("#4a2b33"), ramp(-patch, -0.001, 0.001))
        k, up = stitches(patch + 0.006, ang * 0.145 + q[:, 2], 0.013, 0.0018)
        return mix(c, THREAD, k), h + up + 0.002 * ramp(-patch, -0.002, 0.001)
    lo, hi = HAT_AT - v(0.28, 0.27, 0.08), HAT_AT + v(0.28, 0.27, 0.34)
    r.attach(mesh("HatTop", hatf, lo, hi, 0.0086, hat_color), "hat", mats["felt"])
    r.attach(mesh("HatRim", at_hat(roll_), lo, hi, 0.0070, lambda p, n: shade(LAPEL_E * 0.9, p, n, 0.6)), "hat", mats["silk"])
    band_ = at_hat(lambda p: smax(crown_(p * v(1, 1, 1)) - 0.0065, np.abs(p[:, 2] - 0.045) - 0.032, 0.004))
    band_ = cut(band_, at_hat(lambda p: crown_(p) + 0.01))

    def band_color(p, n):
        q = hat_space(p)
        c = shade(BAND, p, n, 0.55)
        e = np.abs(np.abs(q[:, 2] - 0.045) - 0.027)
        return mix(c, BRAID, ramp(-e, -0.0042, -0.0030)), 0.0012 * np.sin(q[:, 2] * 700)
    r.attach(mesh("HatBand", band_, lo, hi, 0.0070, band_color), "hat", mats["silk"])
    bx = HAT_AT + BALANCE @ v(0.143, -0.012, 0.045)
    br = BALANCE @ rot(0, 90, 0)
    badge = lambda p: outline(star(8, 0.040, 0.024), lambda q: (q - bx) @ BALANCE[:, 1], lambda q: (q - bx) @ BALANCE[:, 2])(p)
    sun = add(0.004, both(badge, lambda p: np.abs((p - bx) @ BALANCE[:, 0]) - 0.008, 0.004), disc(bx, 0.021, 0.0135, br, 0.005))

    def sun_color(p, n):
        q = (p - bx) @ BALANCE
        d = np.hypot(q[:, 1], q[:, 2])
        return mix(mix(np.tile(GOLD, (len(p), 1)), GOLD * 0.45, ramp(-np.abs(d - 0.0205), -0.0035, -0.0012)), hexc("#c9202c"), ramp(-d, -0.0150, -0.0135))
    r.attach(mesh("HatSun", sun, bx - 0.07, bx + 0.07, 0.0046, sun_color), "hat", mats["gold"])

    # --- The tailcoat: trunk and sleeves in one piece, cut away in front ---
    chest = egg((0.004, 0, 1.205), (0.222, 0.335, 0.205))
    waist = egg((0.012, 0, 1.000), (0.178, 0.216, 0.180))
    torso = add(0.07, chest, waist)
    torso = add(0.04, torso, mirror(egg((0.132, 0.125, 1.230), (0.095, 0.140, 0.100), rot(0, 10, 10))), mirror(egg((-0.060, 0.215, 1.145), (0.120, 0.105, 0.165), rot(14, 0, 0))))
    torso = add(0.05, torso, mirror(cap((-0.020, 0.10, 1.365), (-0.005, 0.325, 1.305), 0.105, 0.105)))
    sleeves, cuffs = [], []
    for s, k in SIDES:
        a, b, c, d, e = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s], r.dir("upper_arm." + s), r.dir("forearm." + s)
        up_ = add(0.03, cap(a, b, 0.134, 0.104), egg(a + v(0, 0.010 * k, 0.010), (0.152, 0.142, 0.150)), ball(a + d * 0.15 + v(0.024, 0, 0), 0.118))
        fo_ = add(0.03, cap(b, c - e * 0.05, 0.104, 0.086), ball(b + e * 0.075 + v(0.010, 0, 0), 0.112))
        sleeves.append(both(add(0.022, up_, fo_), plane(c - e * 0.050, e), 0.008))
        cuffs.append(both(both(cap(b, c, 0.120, 0.102), plane(c - e * 0.044, e), 0.007), plane(c - e * 0.128, -e), 0.006))
    arms, cuff = add(0, *sleeves), add(0, *cuffs)
    LOW = lambda p: 0.935 + 0.050 * ramp(p[:, 0], 0.0, 0.16) - 0.030 * ramp(-p[:, 0], 0.0, 0.14)
    trunk = both(torso, lambda p: LOW(p) - p[:, 2], 0.010)
    folds = sleeve_folds(r, 0.0135, 0.0100, 0.105, 7)
    pulls = tension((0.2, 1, 0.4), 0.0060, 0.080, 6, lambda p: ramp(-p[:, 0], 0.0, 0.05) * ramp(arms(p) - torso(p), 0.0, 0.05))
    coatf = lambda p: add(0.035, grow(trunk, 0.016), arms)(p) + folds(p) + pulls(p)
    coatf = add(0.004, coatf, cuff)
    edge = outline([(0.050, 0.84), (0.072, 0.985), (0.118, 1.150), (0.142, 1.320), (0.120, 1.50), (-0.120, 1.50), (-0.142, 1.320), (-0.118, 1.150), (-0.072, 0.985), (-0.050, 0.84)], Y, Z)
    in_front = lambda p: 0.02 - p[:, 0]
    opening = both(edge, in_front)
    coatf = cut(coatf, opening, 0.004)
    braids = (1.000, 1.062, 1.124, 1.186)

    def coat_color(p, n):
        x, y, z = p.T
        a = np.abs(y)
        c, h = shade(COAT, p, n, 0.50), np.zeros(len(p))
        on_arm = ramp(torso(p) - arms(p) + 0.016, -0.004, 0.004)
        body = 1 - on_arm
        c = mix(c, COAT_L, ramp(noise(p * 7, 84), 0.10, 0.45) * 0.25)
        c, h = sewn(c, h, y, z, COAT_D, COAT_L, body * (x < 0), (0.0065,), 0.6)
        c, h = sewn(c, h, (np.abs(np.arctan2(y, x)) - 2.25) * 0.2, z, COAT_D, COAT_L, body, (0.0065,), 0.6)
        c, h = sewn(c, h, torso(p) - arms(p) + 0.030, y, COAT_D, COAT_L, ramp(z, 1.20, 1.24), (0.0065,), 0.6)
        # Cords of gold from the edge outward, each ending in a loop, as hussars wear them.
        e = edge(p)
        for zz in braids:
            d = np.minimum(np.abs(np.abs(z - zz + 0.10 * (a - 0.1)) - 0.0085), 1.0) + 1.0 * ((e < 0.0) | (e > 0.088))
            loop = np.abs(np.hypot(e - 0.096, z - zz + 0.10 * (a - 0.1)) - 0.0125)
            cord = np.minimum(d, loop)
            k = ramp(-cord, -0.0062, -0.0042) * body * (x > 0.03)
            twist = 0.5 + 0.5 * np.sin((a * 1.0 + z * 0.8) * 620)
            c, h = mix(c, mix(np.tile(BRAID, (len(p), 1)), BRAID_D, twist * 0.8), k), h + 0.0052 * k
        for d_, on in ((e - 0.0115, body * (x > 0.0)), (p[:, 2] - LOW(p) + 0.006, body)):
            k = ramp(-np.abs(d_), -0.0062, -0.0046) * on
            c, h = mix(c, BRAID, k), h + 0.0030 * k
        # The turned cuffs are black, with two rings of gold.
        for s in "LR":
            e_, w_ = r.dir("forearm." + s), r.head["hand." + s]
            t = (p - w_) @ e_
            mine = on_arm * ((y > 0) == (s == "L"))
            black = ramp(t, -0.1300, -0.1270) * mine
            c = mix(c, mix(shade(LAPEL, p, n, 0.7), LAPEL_E, ramp(noise(p * 12, 85), 0.1, 0.5) * 0.3), black)
            for at_, wide in ((-0.118, 0.0060), (-0.101, 0.0032), (-0.052, 0.0038)):
                k = ramp(-np.abs(t - at_), -wide - 0.001, -wide) * mine
                c, h = mix(c, mix(np.tile(BRAID, (len(p), 1)), BRAID_D, 0.5 + 0.5 * np.sin(np.arctan2(p[:, 0], z - w_[2] + t * 0.7) * 60)), k), h + 0.0030 * k
        return c, h
    coat_w = body_weights(r, torso, arms, 0.065)
    r.attach(mesh("Coat", coatf, (-0.36, -0.92, 0.84), (0.36, 0.92, 1.52), 0.0106, coat_color), coat_w, mats["cloth"])

    # Two long tails hang from it behind, lined with gold.
    HEM, TOPZ = 0.355, 0.990
    fall_ = drape((0.0, 0), TOPZ, HEM, 0.0150, 15, 4)

    def tails(p):
        z = p[:, 2]
        t = np.clip((TOPZ - z) / (TOPZ - HEM), 0, 1)
        ang = np.abs(np.arctan2(p[:, 1], -(p[:, 0] - 0.0)))     # 0 is straight behind him
        rad = np.hypot(p[:, 0] / 0.94, p[:, 1] / 1.06) - (0.200 + 0.090 * t + 0.022 * np.sin(np.pi * np.minimum(t * 1.6, 1))) + fall_(p)
        side = (ang - (1.62 - 0.92 * t ** 0.8)) * 0.24
        vent = np.where(z < 0.80, (0.010 + 0.10 * np.clip((0.80 - z) / 0.5, 0, 1)) * 0.24 - ang * 0.24, -1.0)
        tip = (HEM + 0.055 * np.clip(ang - 0.25, 0, 1)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.0115, np.maximum(side, vent)), np.maximum(z - TOPZ, tip)) * 0.80

    def tails_color(p, n):
        z = p[:, 2]
        t = np.clip((TOPZ - z) / (TOPZ - HEM), 0, 1)
        ang = np.abs(np.arctan2(p[:, 1], -p[:, 0]))
        rad = np.maximum(np.hypot(p[:, 0], p[:, 1]), 0.02)
        inside = ramp(-(n[:, 0] * p[:, 0] + n[:, 1] * p[:, 1]) / rad, 0.10, 0.40)
        c, h = shade(COAT, p, n, 0.55), np.zeros(len(p))
        side = ((1.62 - 0.92 * t ** 0.8) - ang) * 0.24
        vent = np.where(z < 0.80, ang * 0.24 - (0.010 + 0.10 * np.clip((0.80 - z) / 0.5, 0, 1)) * 0.24, 1.0)
        tip = z - (HEM + 0.055 * np.clip(ang - 0.25, 0, 1))
        for e in (side, vent, tip):
            k = ramp(-np.abs(e - 0.0135), -0.0070, -0.0052)
            c, h = mix(c, BRAID, k), h + 0.0030 * k * (1 - inside)
        # Two gold buttons where they begin.
        b = np.hypot((ang - 0.42) * 0.22, z - 0.900)
        c, h = mix(mix(c, GOLD, ramp(-b, -0.0185, -0.0170)), BRAID_D, ramp(-np.abs(b - 0.0125), -0.0025, -0.0010)), h + 0.0070 * ramp(-b, -0.0190, -0.0120)
        return mix(c, shade(hexc("#b07f2c"), p, n, 0.55), inside), h

    def tails_w(p):
        t = ramp(0.935 - p[:, 2], 0.0, 0.14)
        two = ramp(0.66 - p[:, 2], -0.06, 0.06)
        top = ramp(p[:, 2], 0.915, 0.995)
        return {"hips": (1 - t) * (1 - 0.5 * top), "spine": (1 - t) * 0.5 * top, "coat1": t * (1 - two), "coat2": t * two}
    r.attach(mesh("CoatTails", tails, (-0.36, -0.36, 0.30), (0.12, 0.36, 1.03), 0.0100, tails_color), tails_w, mats["cloth"])

    # Lapels, and under them a waistcoat in stripes with a white shirt.
    upper = r.along(["hips", "spine", "chest"], (0.06, 0.06))
    layer = lambda lo, hi, f=torso: lambda p: np.abs(f(p) - (lo + hi) / 2) - (hi - lo) / 2
    vest = both(both(grow(torso, 0.006), lambda p: 0.890 + 0.10 * np.abs(p[:, 1]) - p[:, 2], 0.006), in_front)
    vee = lambda p: (p[:, 2] - 1.170) * 0.50 - np.abs(p[:, 1])

    def vest_color(p, n):
        y, z = p[:, 1], p[:, 2]
        c, h = shade(VEST, p, n, 0.7), np.zeros(len(p))
        stripe = np.abs(((y / 0.034) % 1.0) - 0.5) * 0.034
        c = mix(c, VEST_S, ramp(-np.abs(stripe - 0.0), -0.0040, -0.0022))
        c, h = sewn(c, h, y - 0.004, z, VEST * 0.4, VEST_S, (z < 1.170) * 1.0, (0.0080,), 0.9)
        shirt = ramp(vee(p), -0.001, 0.001)
        c = mix(c, shade(SHIRT, p, n, 0.7), shirt)
        return mix(c, BRAID, ramp(-np.abs(vee(p) + 0.006), -0.0045, -0.0030)), h + 0.003 * ramp(-np.abs(vee(p) + 0.006), -0.005, -0.002)
    r.attach(mesh("Vest", vest, (-0.02, -0.22, 0.83), (0.28, 0.22, 1.42), 0.0086, vest_color), upper, mats["silk"])
    lapel = lambda p: smax(np.abs(edge(p) - 0.020) - 0.030 * ramp(p[:, 2], 0.96, 1.16), 1.030 - p[:, 2], 0.004)
    lap = both(both(layer(0.006, 0.0285), lapel, 0.005), in_front)

    def lapel_color(p, n):
        c = mix(shade(LAPEL, p, n, 0.7), LAPEL_E, ramp(n[:, 0], 0.5, 1.0) * 0.35)
        return mix(c, BRAID, ramp(lapel(p), -0.0065, -0.0050)), 0.002 * ramp(lapel(p), -0.0070, -0.0045)
    r.attach(mesh("Lapels", lap, (-0.02, -0.26, 1.00), (0.30, 0.26, 1.46), 0.0072, lapel_color), "chest", mats["silk"])
    for i, z in enumerate((0.950, 1.018, 1.086, 1.150)):
        o = onto(vest, (0, 0.004, z), (1, 0, 0))
        q = between_z((1, 0, 0.10))
        knob = add(0.003, disc(o, 0.0170, 0.0075, q, 0.005), ball(o + v(0.004, 0, 0), 0.0100))
        r.attach(mesh("VestButton%d" % i, knob, o - 0.035, o + 0.035, 0.0046, lambda p, n: shade(GOLD, p, n, 0.5)), upper, mats["gold"])
    # A chain for the watch that nobody has dared to look at.
    links = curved([onto(vest, (0, y, z), (1, 0, 0)) + v(0.007, 0, 0) for y, z in ((0.006, 1.018), (-0.030, 0.983), (-0.066, 0.973), (-0.098, 0.995))], 6)
    r.attach(mesh("WatchChain", add(0.001, *[ball(q, 0.0068 if i % 2 else 0.0052) for i, q in enumerate(links)]), *span(*links, pad=0.03), 0.0040, GOLD), upper, mats["gold"])

    # --- Epaulettes: a plate of gold on each shoulder, and a fringe of cords that hangs over the arm ---
    for s, k in SIDES:
        a = r.head["upper_arm." + s]
        c0 = a + v(0.000, 0.064 * k, 0.136)
        tilt_ = rot(-34 * k, 0, 0)
        plate = add(0.006, squash(disc(c0, 0.124, 0.0170, tilt_, 0.010), c0, (1, 0.92, 1)), ring(c0, 0.114, 0.0150, tilt_, (1, 0.92)))
        strap_ = box(c0 + tilt_ @ v(0, -0.100 * k, 0.006), (0.050, 0.100, 0.0130), tilt_, 0.008)
        whole_p = add(0.006, plate, strap_)

        def plate_color(p, n, c0=c0, tilt_=tilt_):
            q = (p - c0) @ tilt_
            far, ang = np.hypot(q[:, 0], q[:, 1] / 0.92), np.arctan2(q[:, 1], q[:, 0])
            c = shade(GOLD, p, n, 0.45)
            rope = 0.5 + 0.5 * np.sin(ang * 34 + far * 120)
            on = ramp(far, 0.088, 0.094)
            c = mix(c, BRAID_D, on * rope * 0.75)
            s_ = outline(star(5, 0.060, 0.026), lambda g: ((g - c0) @ tilt_)[:, 0], lambda g: ((g - c0) @ tilt_)[:, 1])(p)
            c = mix(c, COAT_D, ramp(-np.abs(s_), -0.0042, -0.0024) * (1 - on))
            return c, 0.0030 * rope * on + 0.0035 * ramp(-s_, -0.002, 0.002)
        shoulder_w = {"upper_arm." + s: 0.62, "chest": 0.14, "shoulder." + s: 0.24}
        ride = lambda p, w=shoulder_w: {n: np.full(len(p), x) for n, x in w.items()}
        r.attach(mesh("Epaulette" + s, whole_p, c0 - 0.24, c0 + 0.24, 0.0074, plate_color), ride, mats["gold"])
        cords = []
        for g in np.radians(np.linspace(-84, 84, 17)):
            o = c0 + tilt_ @ v(math.sin(g) * 0.112, math.cos(g) * 0.103 * k, -0.006)
            down = tilt_ @ v(math.sin(g) * 0.030, math.cos(g) * 0.022 * k, 0) + r.dir("upper_arm." + s) * (0.118 + 0.006 * math.cos(g * 7))
            cords.append(cap(o, o + down, 0.0122, 0.0135))
        r.attach(mesh("Fringe" + s, add(0.001, *cords), c0 - 0.24, c0 + 0.24, 0.0066, lambda p, n: (mix(shade(BRAID, p, n, 0.5), BRAID_D, 0.55 + 0.45 * np.sin((p[:, 2] * 1.0 + p[:, 0] * 0.35) * 560)), 0.0016 * np.sin((p[:, 2] + p[:, 0] * 0.35) * 560))), ride, mats["braid"])

    # --- Hands: bare paws with claws. In the right fist, always, the whip ---
    for s, k in SIDES:
        w, gd, ge, gn = arm_frame(r, s)
        wrist = cap(w - gd * 0.14, w + gd * 0.02, 0.068, 0.070)
        linen = both(cut(cap(w - gd * 0.16, w - gd * 0.012, 0.090, 0.088), cap(w - gd * 0.10, w + gd * 0.05, 0.074, 0.074), 0.004), plane(w - gd * 0.022, gd), 0.005)
        r.attach(mesh("Linen" + s, both(linen, plane(w - gd * 0.10, -gd), 0.004), w - 0.22, w + 0.22, 0.0076, lambda p, n: shade(SHIRT, p, n, 0.68)), "forearm." + s, mats["silk"])

        def hand_color(p, n, w=w, gd=gd, ge=ge, gn=gn):
            t = (p - w) @ gd / HAND
            c = mix(shade(FUR, p, n, 0.66), GOLD_F, ramp(-n @ gn, 0.2, 0.8) * 0.4)
            c = mix(c, DARK * 1.1, ramp(n @ gn, 0.25, 0.65) * 0.75)
            return mix(c, DARK, ramp(t, 0.10, 0.16) * 0.35), 0.0
        lo, hi = w + v(-0.30, -0.16 if k > 0 else -0.44, -0.44), w + v(0.38, 0.44 if k > 0 else 0.16, 0.16)
        for shape, kw in (("palm.", dict(spread=True)), ("fist.", dict(fist=True))):
            r.attach(mesh("Hand" + shape[:-1] + s, add(0.025, hand(r, s, HAND, **kw), wrist), lo, hi, 0.0086, lambda p, n, f=hand_color: f(p, n)[0]), shape + s, mats["fur"])
        r.attach(mesh("Handpalmclaws" + s, claws_of(r, s, "spread"), lo, hi, 0.0056, lambda p, n: shade(CLAW, p, n, 0.55)), "palm." + s, mats["horn"])
    w, gd, ge, gn = arm_frame(r, "R")
    at = lambda a, b, c: w + (gd * a + ge * b + gn * c) * HAND
    butt, end = at(0.086, -0.120, 0.036), whip_end(r)
    haft = add(0.004, cap(butt, end, 0.0270, 0.0200), ball(butt, 0.0340), cap(at(0.086, 0.125, 0.036), at(0.086, 0.140, 0.036), 0.0300))
    along_ = (end - butt) / np.linalg.norm(end - butt)

    def haft_color(p, n):
        t = (p - butt) @ along_
        turn_ = np.arctan2((p - butt) @ gd, (p - butt) @ gn)
        woven = 0.5 + 0.5 * np.sin(t * 360 + turn_ * 3) * np.sin(t * 360 - turn_ * 3)
        c = mix(np.tile(WHIP, (len(p), 1)), WHIP_D, woven * 0.9)
        brass = np.maximum(ramp(0.030 - t, 0, 0.003), ramp(-np.abs(t - 0.4185), -0.022, -0.019))
        return mix(c, GOLD, brass), 0.0022 * woven * (1 - brass)
    r.attach(mesh("WhipHandle", haft, *span(butt, end, pad=0.07), 0.0056, haft_color), "fist.R", mats["belt"])

    # --- Breeches, a belt with a lion on it, and riding boots up to the knee ---
    legs = []
    for s, k in SIDES:
        a, b, c = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        legs.append(add(0.030, path([a, b, c + v(0, 0, 0.05)], [0.146, 0.100, 0.078]), egg((a + b) / 2 + v(0.020, 0.010 * k, 0.020), (0.130, 0.136, 0.158))))
    pelvis = egg((0.006, 0, 0.842), (0.190, 0.224, 0.120))
    lower = split_legs(add(0.045, pelvis, add(0, *legs)), r)
    lw = leg_weights(r, (0.07, 0.05, 0.03))
    bends = leg_folds(r, 0.0110, 0.0090, 0.110, 5)
    seat = tension((0.3, 1, 0.5), 0.0055, 0.070, 3)

    def breech_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c, h = shade(BREECH, p, n, 0.62), np.zeros(len(p))
        c = mix(c, BREECH_D, ramp(noise(p * 8, 86), 0.15, 0.5) * 0.30)
        side = np.where(a > M["hip_w"] + 0.02, np.abs(x - 0.004), 1.0)
        k = ramp(-side, -0.0190, -0.0175)
        c = mix(c, COAT, k)
        k2 = ramp(-np.abs(side - 0.0165), -0.0042, -0.0030)
        c, h = mix(c, BRAID, k2), h + 0.002 * k2
        return sewn(c, h, p[:, 1], x + z, BREECH_D * 0.7, BREECH_D, 1.0 * (z > 0.60), (0.0065,), 0.6)
    breech = both(lambda p: lower(p) + bends(p) + seat(p), lambda p: 0.420 - p[:, 2], 0.004)
    r.attach(mesh("Breeches", breech, (-0.28, -0.34, 0.38), (0.30, 0.34, 0.99), 0.0104, breech_color), lw, mats["breech"])
    for s, k in SIDES:
        kn, an = r.head["shin." + s], r.head["foot." + s]
        ay = an[1]
        shaft = add(0.02, path([v(0.008, kn[1], 0.495), v(0.000, ay, 0.34), v(-0.010, ay, 0.22), v(-0.010, ay, 0.11)], [0.122, 0.110, 0.094, 0.090]), egg((-0.032, ay, 0.325), (0.102, 0.104, 0.095)))
        shaft = both(shaft, plane((0, ay, 0.495), (-0.20, 0, 1)), 0.010)
        foot = add(0.045, egg((0.050, ay, 0.088), (0.170, 0.096, 0.082)), egg((0.172, ay + 0.008 * k, 0.074), (0.118, 0.096, 0.068)))
        boot = both(add(0.045, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        boot = cut(boot, box((0.030, ay, 0.0), (0.030, 0.2, 0.022)), 0.006)
        wrinkles = creases((an[0] + 0.010, ay, 0.190), (0.15, 0, -1), (1, 0.2 * k, 0), 0.080, 0.0110, 3.4, 1 + k, 0.55)
        high = lambda p: p[:, 2] - p[:, 0] * 0.20

        def boot_color(p, n, ay=ay, high=high):
            x, y_, z = p[:, 0], p[:, 1] - ay, p[:, 2]
            c, h = shade(BOOT, p, n, 0.6), np.zeros(len(p))
            c = mix(c, BOOT_L, ramp(noise(p * 11, 87), 0.12, 0.45) * 0.35)
            top = ramp(high(p), 0.417, 0.420)
            c = mix(c, shade(BOOT_C, p, n, 0.6), top)
            kk, up = stitches(high(p) - 0.428, np.arctan2(y_, x) * 0.11, 0.0130, 0.0018)
            c, h = mix(c, THREAD, kk), h + up + 0.0035 * top
            kk, up = stitches(high(p) - 0.485, np.arctan2(y_, x) * 0.11, 0.0130, 0.0018)
            c, h = mix(c, THREAD, kk), h + up
            c, h = sewn(c, h, x - 0.190 + 3.5 * y_ ** 2, y_, BOOT * 0.4, BOOT_L, (z > 0.045) * (z < 0.16) * 1.0, (-0.0070, -0.0135))
            c = mix(c, SOLE, ramp(0.032 - z, -0.003, 0.003))
            kk, up = stitches(z - 0.0395, np.arctan2(y_, x - 0.05) * 0.14, 0.0120, 0.0019)
            return mix(c, BOOT_C, kk), h + up
        r.attach(mesh("Boot" + s, lambda p, b=boot, f=wrinkles: b(p) + f(p), (-0.20, ay - 0.19, -0.01), (0.34, ay + 0.19, 0.56), 0.0092, boot_color), r.along(["shin." + s, "foot." + s], (0.035,)), mats["leather"])
        # A strap round the ankle, and a spur.
        o = v(-0.010, ay, 0.150)
        turn_ = rot(0, 12, 0)
        r.attach(mesh("SpurStrap" + s, squash(ring(o, 0.099, 0.0125, turn_, (1.06, 1.0)), o, (1, 1, 1)), o - 0.16, o + 0.16, 0.0070, lambda p, n: shade(BOOT_C, p, n, 0.6)), "foot." + s, mats["belt"])
        e0 = v(-0.110, ay, 0.128)
        wheel = e0 + v(-0.078, 0, 0.010)
        spur = add(0.004, cap(e0, wheel, 0.0120, 0.0085), both(outline(star(7, 0.036, 0.017), lambda p: p[:, 0] - wheel[0], lambda p: p[:, 2] - wheel[2]), lambda p: np.abs(p[:, 1] - ay) - 0.0060, 0.003))
        r.attach(mesh("Spur" + s, spur, wheel - 0.06, e0 + 0.05, 0.0050, lambda p, n: shade(GOLD, p, n, 0.45)), "foot." + s, mats["gold"])
    girth = add(0.015, torso, pelvis)
    level = lambda p: p[:, 2] - 0.898 + 0.06 * p[:, 0]
    strap = both(cut(grow(girth, 0.020), grow(girth, -0.004)), lambda p: np.abs(level(p)) - 0.034, 0.005)

    def strap_color(p, n):
        c, h = shade(BELT, p, n, 0.7), np.zeros(len(p))
        kk, up = stitches(np.abs(level(p)) - 0.0255, np.arctan2(p[:, 1], p[:, 0]) * 0.2, 0.0130, 0.0018)
        return mix(c, THREAD, kk), h + up
    tw = r.along(["hips", "spine"], (0.07,))
    r.attach(mesh("BeltStrap", strap, (-0.28, -0.31, 0.81), (0.31, 0.31, 0.98), 0.0080, strap_color), tw, mats["belt"])
    o = onto(girth, (0.0, 0, 0.890), (1, 0, 0)) + v(0.020, 0, 0)
    q_ = rot(0, 90 - 4, 0)
    plate = add(0.003, squash(disc(o, 0.070, 0.0130, q_, 0.006), o, (1, 1, 0.92)), ring(o, 0.062, 0.0105, q_, (0.92, 1)))

    def buckle_color(p, n):
        """The head of a lion, seen from the front."""
        y, z = p[:, 1], p[:, 2] - o[2]
        far, ang = np.hypot(y, z), np.arctan2(z, y)
        c = shade(GOLD, p, n, 0.45)
        rays = ramp(-(far - 0.040 - 0.006 * np.cos(ang * 14)), -0.002, 0.001)
        c = mix(mix(c, GOLD * 0.40, ramp(far, 0.046, 0.050) * ramp(0.056 - far, 0, 0.003)), BRAID_D, rays * ramp(far, 0.021, 0.024))
        dots_ = np.minimum(np.hypot(np.abs(y) - 0.0090, z - 0.006) - 0.0034, np.maximum(np.abs(y) * 1.2 + (z + 0.004) * 0.9, -z - 0.009) - 0.0045)
        return mix(c, INK, ramp(-dots_, -0.0010, 0.0008)), 0.0040 * rays - 0.0015 * rays * ramp(far, 0.021, 0.024) * np.cos(ang * 14)
    r.attach(mesh("BeltLion", plate, o - 0.09, o + 0.09, 0.0056, buckle_color), tw, mats["gold"])

    # --- Tail with a tuft ---
    pts = curved([r.head["tail1"] + v(0.06, 0, 0.0), r.head["tail2"], r.head["tail3"], r.tail["tail3"]])
    tuft = add(0.014, *[cap(pts[-1] + v(0.015, 0, 0.07), pts[-1] + v(*q), 0.040, 0.004) for q in ((-0.02, 0, -0.13), (0.03, 0.03, -0.09), (0.02, -0.03, -0.10), (-0.05, 0.02, -0.07), (-0.045, -0.025, -0.08))])
    tailf = add(0.02, path(pts, even([0.046, 0.032, 0.026, 0.021], pts)), tuft)
    tail_color, tail_w = lambda p, n: mix(shade(FUR, p, n, 0.7), MANE_O * 1.3, ramp(-tuft(p), -0.012, 0.004)), r.along(["hips", "tail1", "tail2", "tail3"], (0.03, 0.05, 0.05))
    tail_ = r.attach(mesh("Tail", tailf, (-0.66, -0.10, 0.10), (-0.08, 0.10, 0.92), 0.0088, tail_color), tail_w, mats["fur"])
    grow_on(r, tail_, tail_w, lambda p, n: tail_color(p, n) * 1.2, mats["mane"], lambda p, n: ramp(-tuft(p), -0.004, 0.004), lambda p, n: v(-0.12, 0, -1) + n * v(0.25, 0.4, 0), 0.075, 0.24, 0.0150, 22.0, 0.1, 33)
    bigger(BIG_HEAD, ("Head", "Nose", "Mane", "Hat", "Beard", "Moustache"))
    return r
