"""Dr. Trotter: pig, family doctor. White coat, scrubs, stethoscope, a mirror on his forehead and very big shoes. The all-rounder who hits hard."""
from parts import *
from rig import Rig

PINK, PINK_D, SNOUT, BLUSH = hexc("#f59aa6"), hexc("#d8606f"), hexc("#f08593"), hexc("#ee7687")
COAT, COAT_D, COAT_L, BUTTON = hexc("#f1eff3"), hexc("#b7b3c3"), hexc("#f8f7fa"), hexc("#f6f3f1")
SCRUB, SCRUB_D, TUBE, TUBE_L = hexc("#5a9ae6"), hexc("#2f62ac"), hexc("#1c2746"), hexc("#3a4a78")
SHOE, SHOE_D, SOLE, STEEL = hexc("#7a3f1f"), hexc("#43200f"), hexc("#dfae6c"), hexc("#aeb4bd")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
THREAD, SCRUB_T, SHOE_RUB, SPOT, HOLES = hexc("#cfcbd8"), hexc("#a9cbf5"), hexc("#b06a3a"), hexc("#f59aa6"), hexc("#8a8496")
# The tuft on his head and his brows, and the strap of the mirror.
HAIR, STRAP = hexc("#8a4526"), hexc("#1c2746")
# The same as another colour, unless a set says otherwise.
SAME = {"STRAP": "TUBE", "LAPEL": "COAT_L", "TROUSERS": "SCRUB", "TROUSERS_D": "SCRUB_D", "SPOT": "PINK"}
LAPEL, TROUSERS, TROUSERS_D = COAT_L, SCRUB, SCRUB_D

M = dict(hip=0.515, waist=0.60, chest=0.71, neck=0.885, head=0.945, top=1.50, sh_w=0.200, sh_z=0.822,
         upper=0.190, fore=0.185, hand=0.135, hip_w=0.122, knee=0.325, ankle=0.135, foot=0.20, skull=(0.0, 1.197), snout=(0.294, 1.147), lying=0.25)
HAND, GUM = 1.30, hexc("#7c1f2c")
BIG_HEAD = enlarge((0.0, 0, 1.42), 1.09, 0.83, 0.94)
# All of him comes into the game this much smaller than he is built and animated here.
SIZE = 0.70
C = v(0.0, 0, 1.215)            # the middle of his head
EYE, GAZE, EYE_R, TALL = v(0.196, 0.100, 1.318), v(1, 0.40, 0.26), 0.045, 1.55
HINGE = (0.150, 0, 1.470)       # what the mirror on his forehead turns on


def equip(r):
    """The crown of his head, for the headbutts."""
    r.extra = {"crown": ("head", BIG_HEAD(v(0.09, 0, 1.455)))}


def mitt(rig, side, s, how):
    """A chubby hand with three thick fingers and a thumb: open and a little curled, spread to grab or strike with the palm, or clenched."""
    w, d, e, n = arm_frame(rig, side)
    at = lambda a, b, c: w + (d * a + e * b + n * c) * s
    rows = ((-0.046, 0.90, 1.22), (0.0, 1.04, 1.0), (0.046, 1.0, 0.82))
    palm = add(0.03 * s, cap(at(-0.012, 0, 0), at(0.040, 0, 0), 0.050 * s, 0.056 * s), cap(at(0.056, -0.030, 0.002), at(0.056, 0.030, 0.002), 0.043 * s))
    fingers = []
    for b, long, k in rows:
        if how == "fist":
            pts = [(0.060, b, -0.004), (0.106 * long, b * 0.98, 0.006), (0.108 * long, b * 0.95, 0.054), (0.066, b * 0.92, 0.070), (0.048, b * 0.92, 0.046)]
        elif how == "spread":
            pts = [(0.060, b * 0.95, 0), (0.102 * long, b * 1.32, 0.004 * k), (0.135 * long, b * 1.54, 0.024 * k), (0.147 * long, b * 1.62, 0.048 * k)]
        else:
            pts = [(0.064, b, 0), (0.112 * long, b * 1.04, 0.010 * k), (0.138 * long, b * 1.02, 0.040 * k), (0.130 * long, b * 0.98, 0.072)]
        fingers.append(path([at(*q) for q in pts], [q * s for q in (0.0325, 0.0320, 0.0310, 0.0290, 0.0260)[:len(pts)]]))
    f = add(0.022 * s, palm, add(0.004 * s, *fingers))
    thumb = {"fist": [(0.012, 0.046, 0.010), (0.050, 0.078, 0.046), (0.084, 0.044, 0.086), (0.086, 0.010, 0.092)],
             "spread": [(0.008, 0.040, 0.004), (0.040, 0.094, 0.018), (0.074, 0.120, 0.048)]}.get(how, [(0.012, 0.042, 0.002), (0.050, 0.086, 0.020), (0.086, 0.092, 0.050)])
    return add(0.018 * s, f, path([at(*q) for q in thumb], [q * s for q in (0.034, 0.031, 0.029, 0.026)[:len(thumb)]]))


def make():
    r = Rig("Trotter", M)
    face_bones(r, BIG_HEAD, (0.020, 0, 1.105), EYE, (0.205, 0.105, 1.420), (0.128, 0.232, 1.150), (0.225, 0.085, 1.080), tuple(GAZE), tall=True)
    # The ears stand up at the root and fold over. Only the part that hangs swings.
    A, B, T = v(-0.015, 0.175, 1.390), v(0.004, 0.270, 1.470), v(0.052, 0.402, 1.192)
    for s, k in SIDES:
        f = v(1, k, 1)
        r.bone("ear." + s, BIG_HEAD(A * f), BIG_HEAD(B * f), "head")
        r.chain(["ear1." + s, "ear2." + s], [BIG_HEAD(q * f) for q in (B, B * 0.55 + T * 0.45, T)], "ear." + s)
        for n in ("palm.", "fist."):
            r.bone(n + s, r.head["hand." + s], r.tail["hand." + s], "hand." + s)
    r.chain(["coat1", "coat2"], [(-0.165, 0, 0.53), (-0.205, 0, 0.42), (-0.235, 0, 0.30)], "hips")
    # His tail comes out where the slit in the coat ends. It hangs on him and not on the coat, which may fly up on both sides of it.
    r.chain(["curl1", "curl2"], [(-0.150, 0, 0.452), (-0.262, 0, 0.452), (-0.345, 0, 0.500)], "hips")
    r.chain(["tuft1", "tuft2"], [BIG_HEAD(v(*q)) for q in ((-0.030, 0, 1.480), (-0.040, 0, 1.535), (0.005, 0, 1.590))], "head")
    r.bone("mirror", BIG_HEAD(v(*HINGE)), BIG_HEAD(v(*HINGE) + v(0.05, 0, 0.03)), "head")
    r.build()
    equip(r)
    white = cloth(0.0130, 0.30, 0.7, 0.03)
    mats = {
        "fur": stuff("Skin", fur((-0.75, 0, -0.55), (0, 0, -1), 105.0, 40.0, 0.30, 0.26)), "coat": stuff("Coat", white), "scrub": stuff("Scrubs", cloth(0.0110, 0.6, 0.9, 0.06)), "tube": stuff("Tube", plain(0.5)),
        "leather": stuff("Leather", leather(58.0, 0.7, SHOE_RUB, 0.35, 0.5)), "sole": stuff("Sole", plain(1.0)), "steel": stuff("Steel", metal(1.25, 0.8, 0.30), 0.5, 0.45),
        "button": stuff("Button", plain(0.5)), "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)),
    }
    shade = lambda c, p, n, d=0.72: mix(np.tile(c, (len(p), 1)), c * d, ramp(-n[:, 2], 0.0, 0.95))

    def onto(f, o, way, far=0.8):
        """Where the surface of f is met, coming in from far away against way."""
        o, way = v(*o), v(*way) / np.linalg.norm(v(*way))
        t = np.arange(far, 0, -0.0010)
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

    # --- Head: one big round ball, a snout like a plug, and a smile from ear to ear, with round cheeks that it pushes up ---
    skull = add(0.07, egg(C, (0.262, 0.282, 0.283)), mirror(egg((0.035, 0.105, 1.115), (0.185, 0.165, 0.150))))
    APPLE = v(0.150, 0.186, 1.207)
    skull = add(0.030, skull, mirror(egg(APPLE, (0.068, 0.066, 0.056))))
    s0 = v(0.262, 0, 1.172)
    snoutf = squash(disc(s0, 0.121, 0.112, rot(0, 90 - 3, 0), 0.036), s0, (1, 1, 0.74))
    bare = add(0.036, skull, snoutf)
    g = GAZE / np.linalg.norm(GAZE)
    up = v(0, 0, 1) - g * g[2]
    up /= np.linalg.norm(up)
    axes = np.stack([g, np.cross(up, g), up], axis=1)
    head = cut(bare, mirror(egg(EYE, (EYE_R, EYE_R, EYE_R * TALL), axes)), 0.010)
    nostrils = mirror(egg((0.384, 0.044, 1.176), (0.034, 0.0185, 0.0290), rot(8, 0, 6)))
    head = cut(head, nostrils, 0.008)
    # The line of the lips lies close under the snout, and climbs high up into the cheeks.
    lips = lambda p: p[:, 2] - (1.066 + 0.098 * (np.clip(0.222 - p[:, 0], 0, 0.2) / 0.100) ** 1.55)
    hollow = egg((0.098, 0, 1.082), (0.112, 0.205, 0.080))
    mouth = Mouth(head, (0.020, 0, 1.105), lips, 0.126, hollow, PINK_D * 0.80, 0.011, thin=True)
    neck = cap((-0.012, 0, 0.78), (0.0, 0, 1.02), 0.108, 0.125)
    flap_z = (T - B) / np.linalg.norm(T - B)
    out_ = v(0.70, 0.66, 0.28)
    out_ = out_ - flap_z * (out_ @ flap_z)
    out_ /= np.linalg.norm(out_)
    flap = np.stack([out_, np.cross(flap_z, out_), flap_z], axis=1)
    root_z = (B - A) / np.linalg.norm(B - A)
    o2 = out_ - root_z * (out_ @ root_z)
    o2 /= np.linalg.norm(o2)
    root = np.stack([o2, np.cross(root_z, o2), root_z], axis=1)
    hang = squash_local(path([(0, 0, -0.005), (0, 0.006, 0.09), (0, 0.006, 0.185), (0.050, 0.004, 0.245), (0.110, 0.0, 0.284)], [0.088, 0.112, 0.090, 0.054, 0.020]), B, flap, (0.23, 1, 1))
    stand = squash_local(path([(0, 0, -0.03), (0, 0, 0.115)], [0.076, 0.086]), A, root, (0.34, 1, 1))
    ears = mirror(add(0.030, hang, stand))
    whole = lambda p: smin(smin(mouth.head(p), neck(p), 0.03), ears(p), 0.022)
    # A few freckles on each cheek, no two sides alike.
    rng = np.random.default_rng(5)
    freckles = on_skin(bare, [(0.176 + a + rng.uniform(-0.005, 0.005), k * (0.186 + b + rng.uniform(-0.005, 0.005)), 1.226 + c) for k in (-1, 1) for a, b, c in
                              ((0.004, -0.030, 0.012), (0.0, -0.004, 0.022), (-0.012, 0.022, 0.012), (0.008, -0.014, -0.010), (-0.006, 0.014, -0.014))])
    big_ = rng.uniform(0.0050, 0.0078, len(freckles))
    PALE = PINK * 0.68 + v(1.0, 0.90, 0.85) * 0.32
    patches = [((0.02, 0.20, 1.40), 0.085), ((-0.20, -0.05, 1.33), 0.10), ((0.13, -0.24, 1.13), 0.055), ((-0.16, 0.17, 1.12), 0.08), ((0.20, -0.02, 1.43), 0.045)]

    def skin_color(p, n):
        # The ears hang next to the jaw, but have nothing to do with it.
        e = ramp(-ears(p), -0.010, 0.004) * (np.abs(p[:, 1]) > 0.13)
        p = np.where(e[:, None] > 0, p, mouth.closed(p))
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c = shade(PINK, p, n, 0.86)
        # Spots, for pigs who have some.
        rag = 0.014 * noise(p * 26, 91) + 0.006 * noise(p * 70, 92)
        for o, big in patches:
            c = mix(c, SPOT, ramp(big - np.linalg.norm(p - v(*o), axis=1) + rag, -0.004, 0.004))
        # Lighter round the chin and the throat, and on the plate of the snout, which has a darker rim.
        c = mix(c, PALE, ramp(1.095 - z, 0.0, 0.07) * ramp(x, -0.02, 0.10) * (1 - e) * 0.45)
        c = mix(c, SNOUT, ramp(-snoutf(p), -0.020, 0.004) * 0.8)
        plate = np.hypot(p[:, 1] / 0.106, (z - 1.170) / 0.078)
        c = mix(c, PALE, ramp(-plate, -1.0, -0.78) * ramp(x, 0.335, 0.350) * 0.85)
        cheek = np.linalg.norm((np.stack([x, a, z], axis=1) - APPLE - v(0.02, 0.02, 0.004)) * v(1, 1, 1.15), axis=1)
        c = mix(c, BLUSH, ramp(-cheek, -0.088, -0.022) * 0.85)
        for o, big in zip(freckles, big_):
            c = mix(c, PINK_D * 0.82, ramp(-np.linalg.norm(p - v(*o), axis=1), -big, -big * 0.45) * 0.62)
        c = mix(c, PINK_D * 0.55, ramp(-nostrils(p), -0.0070, 0.004))
        # The side of the ears that faces him is darker.
        q = np.stack([x, a, z], axis=1)
        m = n * np.stack([np.ones(len(p)), np.where(p[:, 1] < 0, -1, 1), np.ones(len(p))], axis=1)
        inner = np.maximum(ramp(-(m @ out_), 0.15, 0.7) * ramp((q - B) @ flap_z, -0.03, 0.03), ramp(m @ o2, 0.2, 0.7) * ramp(0.02 - (q - B) @ flap_z, -0.02, 0.03))
        c = mix(c, BLUSH * 0.94, inner * e * 0.85)
        c = mix(c, PINK_D * 0.90, ramp((q - B) @ flap_z, 0.13, 0.29) * e * 0.60)
        # Two soft folds over the bridge of the snout, and a dimple at each corner of the smile.
        fold = np.minimum(np.abs(x - 0.232 + 0.9 * (z - 1.262)), np.abs(x - 0.262 + 0.9 * (z - 1.262))) + ramp(a - 0.055, 0, 0.03) * 0.02
        line = ramp(-fold, -0.0050, -0.0012) * (z > 1.235) * (z < 1.30) * ramp(-snoutf(p), -0.05, -0.02)
        c = mix(c, PINK_D, line * 0.35)
        c = mouth.color(p, c, GUM)
        return c, -0.0018 * line
    neck_w = r.along(["chest", "neck", "head"], (0.04, 0.04))

    def head_w(p):
        base = mouth.weights(neck_w(p), p, ((0.128, 0.232, 1.150), 0.075), ((0.225, 0.085, 1.080), 0.050))
        for s, k in SIDES:
            f = v(1, k, 1)
            t = ramp(-ears(p), -0.018, 0.004) * ramp(p[:, 1] * k, 0.13, 0.17) * ramp((p * f - A) @ root_z, 0.015, 0.075)
            one = ramp((p * f - B) @ flap_z, -0.03, 0.05)
            two = ramp((p * f - B) @ flap_z - 0.45 * np.linalg.norm(T - B), -0.06, 0.06)
            for q in [b for b in base if not b.startswith("ear")]:
                base[q] = base[q] * (1 - t)
            base["ear." + s], base["ear1." + s], base["ear2." + s] = t * (1 - one), t * one * (1 - two), t * one * two
        return base
    face = mouth.zones(mesh("Head", whole, (-0.32, -0.52, 0.70), (0.42, 0.52, 1.64), 0.0072, skin_color))
    # Ears are thin: their two sides are painted apart, or one would show through on the other.
    p = np.zeros(len(face.data.vertices) * 3, dtype=np.float32)
    face.data.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3).astype(np.float64)
    q = p * np.where(p[:, 1:2] < 0, -1, 1) ** np.array([0, 1, 0])
    down = (q - B) @ flap_z
    side = np.where(down > 0.0, (q - B) @ out_, (q - A) @ o2) > 0
    of = np.zeros(len(p), dtype=np.int32)
    face.data.attributes["zone"].data.foreach_get("value", of)
    on_ear = (ears(p) < 0.004) & (bare(p) > 0.012)
    of = np.where(on_ear, of.max() + 1 + 4 * (p[:, 1] > 0) + 2 * side + (down > 0.02), of).astype(np.int32)
    face.data.attributes["zone"].data.foreach_set("value", of)
    r.attach(face, head_w, mats["fur"])
    LID = PINK * 0.45 + BLUSH * 0.50
    side_ = np.cross(up, g)
    for s, k in SIDES:
        eye(r, mats, s, EYE, EYE_R, GAZE, lambda p, n: np.tile(LID, (len(p), 1)))
        # A soft fold of skin all round the eye, heavier above it. The ends of the lids hide in it.
        turn_e, fold_, thick_ = np.linspace(0, 2 * np.pi, 37), [], []
        for t in turn_e:
            o = onto(bare, EYE + side_ * math.cos(t) * EYE_R * 1.13 + up * math.sin(t) * EYE_R * TALL * 1.045, g, 0.12)
            fold_.append(o - g * 0.0015)
            thick_.append(0.0074 + 0.0034 * max(math.sin(t), 0) ** 0.7)
        fold_ = [q * v(1, k, 1) for q in fold_]

        def rim_color(p, n, k=k):
            q = p * v(1, k, 1) - EYE
            far = np.hypot(q @ side_ / (EYE_R * 1.13), q @ up / (EYE_R * TALL * 1.045))
            c = shade(LID, p, n, 0.80)
            # The line of the lashes, along the inner edge.
            return mix(c, INK * 1.4, ramp(-far, -0.985, -0.925) * (0.35 + 0.65 * ramp(q @ up, -0.02, 0.03)))
        r.attach(mesh("EyeRim" + s, path(fold_, thick_), *span(*fold_, pad=0.02), 0.0034, rim_color), "head", mats["fur"])
        line = []
        for q in np.linspace(0, 1, 7):
            t = math.radians(12 + 30 * q)
            line.append(onto(bare, (0, 0, 1.408 + 0.026 * q - 0.030 * q * q), (math.cos(t), math.sin(t), 0)) + v(-0.002, 0, 0))
        brow(r, mats, s, line, [0.0085, 0.0115, 0.0130, 0.0130, 0.0115, 0.0085, 0.0050], HAIR * 0.80 + PINK_D * 0.20)
    # One neat row of wide teeth, right behind the upper lip.
    row, high = [], {}
    for y in np.linspace(-0.174, 0.174, 10):
        z = 1.08
        for _ in range(6):
            x = onto(bare, (0, y, z), (1, 0, 0), 0.4)[0]
            z = 1.066 + 0.098 * (min(max(0.222 - x, 0), 0.2) / 0.100) ** 1.55
        x = min(x - 0.026, 0.098 + 0.112 * math.sqrt(1 - (y / 0.205) ** 2) - 0.010)
        row.append((x, y))
        high[round(y, 6)] = z + 0.004
    teeth(r, mats, mouth, "TeethUp", row, 0.0225, lambda x, y: high[round(y, 6)], "head", flat=True)
    tongue(r, mats, mouth, (0.030, 0, 1.054), (0.112, 0, 1.056), 0.098, 0.42)

    # --- On his head: a tuft of hair, and the round mirror of a doctor on its strap ---
    TOP = v(-0.030, 0, 1.480)
    locks_ = []
    for y, back, long, thick in ((0.002, 0.010, 1.0, 0.0165), (0.026, 0.002, 0.84, 0.0150), (-0.024, 0.000, 0.90, 0.0150), (0.014, -0.026, 0.92, 0.0150), (-0.012, -0.030, 0.80, 0.0150), (0.044, -0.022, 0.58, 0.0125), (-0.042, -0.024, 0.62, 0.0125)):
        pts_ = [TOP + v(back, y * 0.6, -0.010), TOP + v(back - 0.022 * long, y * 1.1, 0.045 * long), TOP + v(back - 0.010, y * 1.6, 0.090 * long), TOP + v(back + 0.030 * long, y * 1.8, 0.122 * long), TOP + v(back + 0.082 * long, y * 1.8, 0.130 * long)]
        bow = curved(pts_, 5)
        locks_.append(path(bow, list(np.interp(np.linspace(0, 1, len(bow)), (0, 0.35, 0.75, 1), (thick * 0.9, thick, thick * 0.62, 0.0022)))))

    def hair_color(p, n):
        strands = 0.5 + 0.5 * np.sin(p[:, 1] * 420 + 9 * noise(p * 22, 95))
        return mix(shade(HAIR, p, n, 0.70), np.minimum(HAIR * 1.35 + 0.05, 1), strands * 0.35 * ramp(p[:, 2], 1.49, 1.56)), 0.0016 * strands
    r.attach(mesh("HeadTuft", add(0.0025, *locks_), TOP - v(0.10, 0.12, 0.05), TOP + v(0.12, 0.12, 0.15), 0.0042, hair_color), lambda p: {"head": ramp(1.505 - p[:, 2], 0.0, 0.03), "tuft1": (1 - ramp(1.505 - p[:, 2], 0.0, 0.03)) * (1 - ramp(p[:, 2], 1.525, 1.560)), "tuft2": ramp(p[:, 2], 1.525, 1.560)}, mats["fur"])
    belt = v(-math.sin(math.radians(21)), 0, math.cos(math.radians(21)))
    high_ = lambda p: (p - v(0.150, 0, 1.450)) @ belt
    strap = both(both(grow(bare, 0.0085), lambda p: -bare(p) - 0.006, 0.003), lambda p: np.abs(high_(p)) - 0.0165, 0.004)

    def strap_color(p, n):
        c, h = shade(STRAP, p, n, 0.6), np.zeros(len(p))
        for o in (-0.0110, 0.0110):
            kk, up_ = stitches(high_(p) - o, np.arctan2(p[:, 1], p[:, 0]) * 0.22, 0.0125, 0.0015)
            c, h = mix(c, STRAP * 0.4 + 0.45, kk * 0.8), h + up_
        return c, h
    r.attach(mesh("HeadBand", strap, (-0.31, -0.33, 1.20), (0.24, 0.33, 1.52), 0.0066, strap_color), "head", mats["tube"])
    face_way = v(math.cos(math.radians(30)), 0, math.sin(math.radians(30)))
    look_ = between_z(face_way)
    mid = v(*HINGE) + v(0.022, 0, 0.034)
    plate_ = add(0.002, cut(disc(mid, 0.062, 0.0095, look_, 0.004), ball(mid + face_way * 0.215, 0.213), 0.002), ring(mid + face_way * 0.0050, 0.0590, 0.0062, look_))
    plate_ = cut(plate_, disc(mid, 0.0100, 0.05, look_), 0.002)
    joint = add(0.004, ball(v(*HINGE) + v(0.004, 0, 0.0), 0.0150), cap(v(*HINGE), mid - face_way * 0.008, 0.0085))

    def mirror_color(p, n):
        q = (p - mid) @ look_
        far, ang = np.hypot(q[:, 0], q[:, 1]), np.arctan2(q[:, 1], q[:, 0])
        c = shade(STEEL, p, n, 0.55)
        glass = ramp(-far, -0.0535, -0.0515) * ramp(q[:, 2], -0.006, -0.002)
        # A painted reflection: sky above, dark below, and two bright streaks across.
        streak = q[:, 0] * 0.55 + q[:, 1] * 0.83
        sky = mix(np.tile(STEEL * 0.62, (len(p), 1)), v(0.80, 0.92, 1.0), ramp(p[:, 2] - mid[2] + 0.012 * np.sin(ang * 2), -0.035, 0.030))
        sky = mix(sky, v(1, 1, 1), np.maximum(ramp(-np.abs(streak - 0.012), -0.0095, -0.0070), ramp(-np.abs(streak + 0.010), -0.0045, -0.0025)) * 0.9)
        c = mix(c, sky, glass)
        return mix(c, STEEL * 0.30, ramp(-far, -0.0135, -0.0110))
    r.attach(mesh("HeadMirror", add(0.003, plate_, joint), mid - 0.085, mid + 0.085, 0.0044, mirror_color), "mirror", mats["steel"])

    # --- The coat: trunk, sleeves and skirts are one piece ---
    torso = add(0.07, egg((-0.004, 0, 0.760), (0.162, 0.212, 0.140)), egg((0.012, 0, 0.605), (0.194, 0.228, 0.165)))
    torso = add(0.045, torso, mirror(egg((-0.008, 0.160, 0.822), (0.088, 0.086, 0.052), rot(-20, 0, 0))))
    sleeves, turned = [], []
    for s, k in SIDES:
        a, b, c, d = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s], r.dir("forearm." + s)
        sleeves.append(both(path([a + v(0, -0.02 * k, 0.004), b, c], [0.102, 0.094, 0.084]), plane(c - d * 0.040, d), 0.008))
        turned.append(both(both(cap(b, c, 0.107, 0.0955), plane(c - d * 0.036, d), 0.007), plane(c - d * 0.112, -d), 0.005))
    arms = add(0, *sleeves)
    cuffs = add(0, *turned)
    HEM = 0.302

    hung = drape((0.004, 0), 0.60, HEM, 0.0125, 13, 4)

    def skirt(p):
        z = p[:, 2]
        t = np.clip((0.60 - z) / (0.60 - HEM), 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0] - 0.004)
        rad = np.hypot((p[:, 0] - 0.004) / 0.90, p[:, 1] / 1.06) - (0.214 + 0.063 * t + 0.007 * np.sin(np.pi * t)) + hung(p)
        front = (0.004 + 0.24 * np.clip((0.455 - z) / (0.455 - HEM), 0, 1) ** 1.25 - np.abs(ang)) * 0.2
        front = np.where(z < 0.475, front, -1.0)
        vent = np.where((p[:, 0] < 0) & (z < 0.44), 0.006 + 0.030 * np.clip((0.44 - z) / 0.14, 0, 1) - np.abs(p[:, 1]), -1.0)
        hem = (HEM + 0.010 * np.cos(ang)) - z
        return np.maximum(np.maximum(np.abs(rad) - 0.0110, np.maximum(front, vent)), np.maximum(z - 0.60, hem)) * 0.85
    in_front = lambda p: 0.02 - p[:, 0]
    out_y = lambda p: np.abs(p[:, 1])
    Y, Z = (lambda p: p[:, 1]), (lambda p: p[:, 2])
    opening = both(outline([(0.0, 0.664), (0.086, 0.846), (0.080, 0.96), (-0.080, 0.96), (-0.086, 0.846)], Y, Z), in_front)
    solid = both(torso, plane((0, 0, 0.535), (0, 0, -1)), 0.02)
    whole_coat = add(0.030, add(0.045, rough(solid, 0.0016, 19), rough(arms, 0.0028, 25)), skirt)
    bends_ = sleeve_folds(r, 0.0125, 0.0095, 0.086, 2)
    across_ = tension((0.2, 1, 0.4), 0.0062, 0.070, 6, lambda p: ramp(-p[:, 0], 0.0, 0.05) * ramp(p[:, 2], 0.60, 0.66) * ramp(arms(p) - torso(p), 0.0, 0.05))
    elbow = lambda p: bends_(p) + across_(p)
    pull = lambda p: 0.0070 * np.exp(-(np.linalg.norm((p - v(0.19, 0, 0.625)) * v(1, 1, 1.4), axis=1) / 0.090) ** 2) * np.sin(np.arctan2(p[:, 2] - 0.625, np.abs(p[:, 1]) + 0.004) * 9)
    # Two patch pockets with rounded corners, open at the top.
    turn_ = lambda p: np.arctan2(np.abs(p[:, 1]), p[:, 0] - 0.004) * 0.222
    pocket_ = outline([(0.105, 0.545), (0.228, 0.545), (0.228, 0.440), (0.215, 0.425), (0.118, 0.425), (0.105, 0.440)], turn_, Z)
    bare_ = whole_coat
    coat = lambda p: add(0.002, lambda q: bare_(q) + elbow(q) + pull(q), both(both(pocket_, lambda q: 0.02 - q[:, 0], 0.003), grow(bare_, 0.0085), 0.004))(p)
    coat = add(0.004, coat, cuffs)
    coat = cut(coat, opening, 0.003)
    # A round hole for the tail, where the slit ends.
    tail_hole = cap((-0.14, 0, 0.452), (-0.40, 0, 0.452), 0.036)
    coat = cut(coat, tail_hole, 0.004)

    def coat_color(p, n):
        c, h = mix(np.tile(COAT, (len(p), 1)), COAT_D, ramp(-n[:, 2], 0.0, 0.95) * 0.70), np.zeros(len(p))
        x, y, z = p.T
        dark = COAT_D * 0.85
        on_arm = ramp(torso(p) - arms(p), -0.004, 0.004)
        body, ang = 1 - on_arm, np.arctan2(y, x - 0.004)
        # Where the panels were sewn: behind, along the sides, at the shoulders and down the sleeves.
        c, h = sewn(c, h, y, z, dark, THREAD, body * (x < 0) * ramp(z, 0.44, 0.46), (0.0065,), 0.7)
        c, h = sewn(c, h, (np.abs(ang) - 1.80) * 0.2, z, dark, THREAD, body, (0.0065,), 0.7)
        c, h = sewn(c, h, torso(p) - arms(p) + 0.020, y, dark, THREAD, ramp(z, 0.72, 0.76), (0.0065,), 0.8)
        # The front edge from the lapels down, on his left over his right.
        c, h = sewn(c, h, y + 0.026, z, dark, THREAD, body * (x > 0.05) * (z > 0.455) * ramp(0.665 - z, 0.0, 0.02), (0.0075,), 1.0)
        k, up_ = stitches(z - (HEM + 0.010 * np.cos(ang)) - 0.016, ang * 0.24, 0.012, 0.0015)
        c, h = mix(c, dark, k * (z < 0.36)), h + up_ * (z < 0.36)
        e = pocket_(p)
        near = body * (x > 0.02)
        c = mix(c, dark, np.exp(-((e - 0.0025) / 0.0035) ** 2) * near * 0.9)
        for d, on in ((e + 0.0075, 1.0), (z - 0.521, 1.0 * (e < -0.008))):
            k, up_ = stitches(d, turn_(p) + z, 0.012, 0.0015)
            c, h = mix(c, dark, k * near * on), h + up_ * near * on
        k, up_ = stitches(tail_hole(p) - 0.0085, np.arctan2(z - 0.452, y) * 0.045, 0.012, 0.0015)
        c, h = mix(c, dark, k * (x < -0.12) * (z > 0.425)), h + up_ * (x < -0.12) * (z > 0.425)
        # The turned cuffs have a dark edge where they lie on the sleeve.
        edge = np.minimum(np.abs(cuffs(p)), 0.02)
        for s in "LR":
            d_, w_ = r.dir("forearm." + s), r.head["hand." + s]
            t = (p - w_) @ d_
            mine = on_arm * ((y > 0) == (s == "L"))
            c = mix(c, dark, ramp(-np.abs(t + 0.1145), -0.0045, -0.0010) * mine * 0.9)
            for at_ in (0.103, 0.046):
                k, up_ = stitches(t + at_, np.arctan2(x, z - w_[2] + t * 0.7) * 0.09, 0.012, 0.0015)
                c, h = mix(c, dark, k * mine), h + up_ * mine
        inside = ramp(-(n[:, 0] * (x - 0.004) + n[:, 1] * y) / np.maximum(np.hypot(x - 0.004, y), 0.02), 0.15, 0.45) * ramp(0.54 - z, 0.0, 0.02) * (np.hypot(x, y) < 0.30)
        return mix(c, COAT_D * 0.92, inside), h

    def coat_w(p):
        # The skirt hangs from his hips however high his arms go.
        trunk = lambda q: np.minimum(torso(q), np.maximum(np.hypot((q[:, 0] - 0.004) / 0.90, q[:, 1] / 1.06) - 0.285, q[:, 2] - 0.62))
        out = body_weights(r, trunk, arms, 0.06)(p)
        hips = out.pop("hips")
        t = ramp(0.535 - p[:, 2], 0.0, 0.17)
        back, left = ramp(-p[:, 0], -0.03, 0.13), ramp(p[:, 1], -0.06, 0.06)
        two = ramp(0.42 - p[:, 2], -0.05, 0.05)
        out["hips"] = hips * (1 - t)
        out["coat1"], out["coat2"] = hips * t * back * (1 - two), hips * t * back * two
        out["thigh.L"], out["thigh.R"] = hips * t * (1 - back) * left, hips * t * (1 - back) * (1 - left)
        return out
    r.attach(mesh("Coat", coat, (-0.32, -0.62, 0.27), (0.32, 0.62, 0.99), 0.0092, coat_color), coat_w, mats["coat"])

    upper = r.along(["spine", "chest"], (0.05,))
    on = lambda lo, hi, f=torso: lambda p: np.abs(f(p) - (lo + hi) / 2) - (hi - lo) / 2   # a layer on the chest, between two distances from it
    vee = lambda p: (p[:, 2] - 0.742) * 0.60 - np.abs(p[:, 1])      # above 0 is his bare throat
    band = lambda p: ramp(-np.abs(vee(p) + 0.011), -0.0115, -0.0100)
    front = both(grow(torso, -0.008), both(outline([(0.0, 0.62), (0.100, 0.846), (0.094, 0.94), (-0.094, 0.94), (-0.100, 0.846)], Y, Z), in_front))

    def shirt_color(p, n):
        k, up_ = stitches(vee(p) + 0.0255, p[:, 2], 0.011, 0.0014)
        cross = ramp(-np.abs(p[:, 1] - (0.728 - p[:, 2]) * 0.8), -0.0016, -0.0006) * (p[:, 1] > 0) * (p[:, 2] > 0.704) * band(p)
        c = mix(shade(SCRUB, p, n), SCRUB_D, band(p) * 0.30 + cross * 0.4)
        c = mix(mix(c, SCRUB_T, k), SCRUB_D * 0.8, ramp(-np.abs(vee(p) + 0.0225), -0.0018, -0.0008) * 0.7)
        bare_t = ramp(vee(p), -0.001, 0.001)
        return mix(c, shade(PINK * 0.95, p, n, 0.86), bare_t), up_ + 0.0030 * band(p) - 0.004 * bare_t
    r.attach(mesh("ShirtFront", front, (-0.02, -0.14, 0.60), (0.24, 0.14, 0.95), 0.0070, shirt_color), upper, mats["scrub"])
    lapel = outline([(0.0, 0.650), (0.085, 0.838), (0.094, 0.884), (0.140, 0.862), (0.119, 0.822), (0.156, 0.822), (0.146, 0.786), (0.024, 0.640)], out_y, Z)

    def lapel_color(p, n):
        c, e = shade(LAPEL, p, n, 0.76), lapel(p)
        k, up_ = stitches(e + 0.0078, p[:, 2], 0.012, 0.0014)
        c = mix(c, COAT_D * 0.8, np.maximum(ramp(e, -0.0035, 0.0) * 0.7, k))
        hole = np.maximum(np.abs((p[:, 1] - 0.116) + (p[:, 2] - 0.797) * 0.35) - 0.011, np.abs((p[:, 2] - 0.797) - (p[:, 1] - 0.116) * 0.35) - 0.0018)
        return mix(c, HOLES, ramp(-hole, -0.0025, -0.0008)), up_ - 0.002 * ramp(-hole, -0.0015, 0.0)
    r.attach(mesh("Lapels", both(both(on(-0.004, 0.0120), lapel, 0.004), in_front), (-0.02, -0.19, 0.62), (0.26, 0.19, 0.91), 0.0056, lapel_color), upper, mats["coat"])
    neck_r = lambda p: np.hypot(p[:, 0] + 0.012, p[:, 1])
    # It lies on the shoulders and stands up a little at the neck, under the tube.
    lean = lambda p: p[:, 2] + (p[:, 0] + 0.012) * 0.22
    lies = add(0.030, bare_, lambda p: np.maximum(neck_r(p) - 0.138, lean(p) - 0.924))
    low_ = lambda p: 0.808 + 0.09 * np.abs(p[:, 1])
    behind = both(lambda p: np.abs(lies(p) - 0.0050) - 0.0080, lambda p: np.maximum(np.maximum(lean(p) - 0.914, low_(p) - lean(p)), p[:, 0] - 0.030), 0.005)

    def nape_color(p, n):
        k, up_ = stitches(lean(p) - low_(p) - 0.0080, p[:, 1] + p[:, 0], 0.012, 0.0014)
        return mix(shade(LAPEL, p, n, 0.76), COAT_D * 0.8, np.maximum(k, ramp(low_(p) - lean(p), -0.0035, 0.0) * 0.7)), up_
    r.attach(mesh("CoatCollar", behind, (-0.25, -0.24, 0.77), (0.07, 0.24, 0.96), 0.0062, nape_color), "chest", mats["coat"])

    def button(name, o, way, big, bone):
        """Round, with a raised rim and two holes."""
        q = between_z(way)
        f_ = add(0.003, disc(o, big, 0.0070, q, 0.004), ring(o + q @ v(0, 0, 0.0068), big * 0.80, 0.0042, q))
        eyes_ = lambda p: np.hypot(np.abs((p - o) @ q[:, 0]) - big * 0.26, (p - o) @ q[:, 1]) - big * 0.13
        color = lambda p, n: mix(mix(shade(BUTTON, p, n, 0.70), COAT_D, ramp(-np.abs(np.hypot((p - o) @ q[:, 0], (p - o) @ q[:, 1]) - big * 0.62), -0.003, -0.001) * 0.5), HOLES * 0.75, ramp(-eyes_(p), -0.0010, 0.0006) * ramp((p - o) @ q[:, 2], 0.0, 0.004))
        r.attach(mesh(name, f_, o - big * 1.5, o + big * 1.5, 0.0040, color), bone, mats["button"])
    for i, z in enumerate((0.612, 0.490)):
        o = onto(coat, (0, 0.004, z), (1, 0, 0.0))
        button("Button%d" % i, o + v(0.004, 0, 0), (1, 0.02, 0.10 if i == 0 else -0.10), 0.0275, r.along(["hips", "spine", "chest"], (0.06, 0.06)))
    for s, k in SIDES:
        c, d, e = r.head["hand." + s], r.dir("forearm." + s), v(-0.35, 0.60 * k, 0.70)
        e = e - d * (e @ d)
        e /= np.linalg.norm(e)
        button("CuffButton" + s, onto(coat, c - d * 0.074, e, 0.2) + e * 0.003, e, 0.0225, "forearm." + s)

    # --- Stethoscope: round his neck, the chest piece on his right breast ---
    R_ = 0.0148
    lay = lambda y, z, lift=0.0: onto(lambda p: np.minimum(coat(p), lapel_solid(p)), (0.0, y, z), (1, 0, 0)) + v(R_ * 0.82 + lift, 0, 0)
    lapel_solid = both(both(grow(torso, 0.0120), lapel), in_front)
    top_ = lambda t, z: v(-0.012 + 0.172 * math.cos(math.radians(t)), 0.172 * math.sin(math.radians(t)), z)
    over = [lay(0.140, 0.772), lay(0.142, 0.805), lay(0.143, 0.838), top_(62, 0.886), top_(95, 0.906), top_(130, 0.910), top_(180, 0.908), top_(230, 0.910), top_(265, 0.906), top_(298, 0.886), lay(-0.143, 0.838), lay(-0.140, 0.790), lay(-0.134, 0.740), lay(-0.128, 0.700)]
    line = curved(over, 7)
    tube_c = lambda p, n: mix(shade(TUBE, p, n, 0.6), TUBE_L, ramp(n[:, 2], 0.55, 1.0) * 0.6)
    r.attach(mesh("Tube", path(line, [R_] * len(line)), *span(*over, pad=0.05), 0.0058, tube_c), "chest", mats["tube"])
    r.attach(mesh("TubeEnd", cap(line[0] + v(0.001, 0, -0.004), line[0] + v(-0.001, 0, 0.020), R_ + 0.0045), line[0] - 0.05, line[0] + 0.06, 0.0052, TUBE * 0.8), "chest", mats["tube"])
    # Its other end on his left: the tube forks into two thin pipes of steel, bowed, with a soft plug for each ear.
    fork = v(0.002, 0, -0.008) + line[0]
    pipes, plugs = [], []
    for w_ in (-1, 1):
        pts_ = [fork, lay(0.140 + 0.013 * w_, 0.738, 0.000), lay(0.140 + 0.029 * w_, 0.702, 0.000), lay(0.140 + 0.030 * w_, 0.668, 0.001), lay(0.140 + 0.015 * w_, 0.643, 0.004)]
        bow = curved(pts_, 6)
        pipes.append(path(bow, [0.0068] * len(bow)))
        plugs.append(add(0.004, ball(bow[-1], 0.0125), cap(bow[-1], bow[-1] + (bow[-1] - bow[-3]) * 0.6, 0.0085, 0.0070)))
    r.attach(mesh("EarPipes", add(0.003, *pipes), fork - v(0.08, 0.08, 0.17), fork + v(0.08, 0.08, 0.04), 0.0040, lambda p, n: shade(STEEL, p, n, 0.55)), "chest", mats["steel"])
    r.attach(mesh("EarPlugs", add(0, *plugs), fork - v(0.08, 0.08, 0.19), fork + v(0.08, 0.08, 0.02), 0.0042, lambda p, n: shade(TUBE * 1.1, p, n, 0.6)), "chest", mats["tube"])
    low = lay(-0.126, 0.628, 0.008)
    stem = add(0.004, cap(line[-1] + v(0, 0, 0.016), line[-1] + v(0, 0, -0.012), R_ * 1.18), cap(line[-1], low + v(0.004, 0, 0.02), 0.0095))
    tilt = rot(0, 90 - 12, 0) @ rot(0, 0, 0)
    dish = add(0.003, disc(low + tilt @ v(0, 0, -0.004), 0.054, 0.0085, tilt, 0.005), disc(low + tilt @ v(0, 0, 0.018), 0.018, 0.018, tilt, 0.004), disc(low + tilt @ v(0, 0, 0.034), 0.040, 0.0110, tilt, 0.005))
    dish = add(0.002, cut(dish, disc(low + tilt @ v(0, 0, 0.050), 0.031, 0.0090, tilt, 0.003), 0.003), ball(low + tilt @ v(0, 0, 0.041), 0.0065))

    def steel_color(p, n):
        q = (p - low) @ tilt
        far = np.hypot(q[:, 0], q[:, 1])
        c = shade(STEEL, p, n, 0.55)
        c = mix(c, STEEL * 1.25, ramp(np.cos(np.arctan2(q[:, 1], q[:, 0]) * 2 + 0.8), 0.3, 1.0) * ramp(q[:, 2], 0.034, 0.038) * 0.8)
        return mix(c, STEEL * 0.45, ramp(-np.abs(far - 0.0315), -0.0026, -0.0010) * ramp(q[:, 2], 0.030, 0.036) * 0.8), 0.0
    r.attach(mesh("ChestPiece", add(0.003, dish, stem), low - 0.09, low + v(0.09, 0.08, 0.13), 0.0046, lambda p, n: steel_color(p, n)[0]), "chest", mats["steel"])

    # --- Hands ---
    for s, k in SIDES:
        w, gd, ge, gn = arm_frame(r, s)
        wrist = both(cap(w - gd * 0.10, w + gd * 0.01, 0.060, 0.062), plane(w - gd * 0.085, -gd))

        def hand_color(p, n, w=w, gn=gn, gd=gd):
            c = shade(PINK, p, n, 0.86)
            c = mix(c, SPOT, ramp(0.050 - np.linalg.norm(p - (w + gd * 0.05 - gn * 0.06), axis=1) + 0.010 * noise(p * 40, 93), -0.004, 0.004))
            return mix(c, BLUSH, ramp(n @ gn, 0.2, 0.7) * 0.45)
        for shape, how in (("palm.", "spread"), ("fist.", "fist")):
            r.attach(mesh("Hand" + shape[:-1] + s, add(0.025, mitt(r, s, HAND, how), wrist), w + v(-0.20, -0.14 if k > 0 else -0.32, -0.32), w + v(0.26, 0.32 if k > 0 else 0.14, 0.14), 0.0074, hand_color), shape + s, mats["fur"])

    # --- The tail: one loop, and a tip that points away ---
    loop = curved([(-0.095, 0, 0.452), (-0.180, 0, 0.452), (-0.250, 0, 0.448), (-0.305, 0.004, 0.440), (-0.356, 0.010, 0.462), (-0.372, 0.018, 0.510), (-0.340, 0.028, 0.548), (-0.296, 0.036, 0.532),
                   (-0.286, 0.042, 0.486), (-0.318, 0.046, 0.452), (-0.366, 0.044, 0.446), (-0.408, 0.036, 0.470)], 5)
    slim = list(np.interp(np.linspace(0, 1, len(loop)), (0, 0.25, 0.7, 1), (0.0270, 0.0235, 0.0165, 0.0070)))

    def tail_color(p, n):
        return mix(shade(PINK, p, n, 0.80), PINK_D * 0.95, ramp(p[:, 1], 0.026, 0.046) * 0.55)
    curly = mesh("CurlyTail", path(loop, slim), *span(*loop, pad=0.04), 0.0058, tail_color)
    # Painted in short pieces: flattened as a whole, the loop would lie across itself.
    q = np.zeros(len(curly.data.vertices) * 3)
    curly.data.vertices.foreach_get("co", q)
    skin.zone(curly, np.linalg.norm(q.reshape(-1, 1, 3) - loop[None], axis=2).argmin(axis=1) // 8)
    r.attach(curly, lambda p: {"curl1": 1 - ramp(-p[:, 0], 0.245, 0.285), "curl2": ramp(-p[:, 0], 0.245, 0.285)}, mats["fur"])

    # --- Trousers, short and wide, and the shoes ---
    legs = []
    for s, k in SIDES:
        hp, kn, an = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        tube = path([hp, kn, an + v(0, 0, 0.03), an - v(0, 0, 0.01)], [0.108, 0.098, 0.092, 0.080])
        hem = lambda p, a=an: 0.0085 * ramp(0.010 - np.abs(p[:, 2] - 0.222), -0.012, -0.004)
        legs.append(lambda p, f=tube, g=hem: f(p) - g(p))
    pelvis = egg((0.004, 0, 0.520), (0.160, 0.190, 0.105))
    whole_l = add(0.035, pelvis, add(0, *legs))
    # Thinner where the coat always covers them, so that a high kick doesn't push a thigh through the cloth.
    covered = lambda p: 0.022 * ramp(np.abs(np.arctan2(p[:, 1], p[:, 0] - 0.004)), 0.5, 1.2) * ramp(p[:, 2], 0.31, 0.38) * ramp(-p[:, 2], -0.60, -0.55)
    trousers = split_legs(lambda p: whole_l(p) + covered(p), r)
    knees = leg_folds(r, 0.0115, 0.0, 0.080, 5)
    pile = [creases(r.head["foot." + s] + v(0, 0, 0.125), (0, 0, -1), (1, 0.3 * k, 0), 0.050, 0.0090, 2.8, k, 0.7) for s, k in SIDES]
    bends = lambda p: knees(p) * ramp(0.39 - p[:, 2], 0.0, 0.05) + sum(f(p) for f in pile)

    def trouser_color(p, n):
        c, h = shade(TROUSERS, p, n, 0.66), np.zeros(len(p))
        for d in (0.234, 0.2095):
            k, up_ = stitches(p[:, 2] - d, p[:, 0] + np.abs(p[:, 1]), 0.012, 0.0015)
            c, h = mix(c, SCRUB_T, k * 0.9), h + up_
        c = mix(c, TROUSERS_D, ramp(-np.abs(p[:, 2] - 0.2385), -0.0040, -0.0010) * 0.7)
        return sewn(c, h, p[:, 0], p[:, 2], TROUSERS_D * 0.8, SCRUB_T, (np.abs(p[:, 1]) > M["hip_w"] + 0.03) * (p[:, 2] > 0.24), (0.0065,), 0.8)
    r.attach(mesh("Trousers", lambda p: trousers(p) + bends(p), (-0.22, -0.28, 0.08), (0.22, 0.28, 0.66), 0.0092, trouser_color), leg_weights(r, (0.05, 0.04, 0.02)), mats["scrub"])
    for s, k in SIDES:
        an = r.head["foot." + s]
        y = an[1] + 0.004 * k
        upper_ = add(0.055, egg((0.096, y + 0.006 * k, 0.096), (0.178, 0.120, 0.106)), egg((-0.022, y + 0.002 * k, 0.118), (0.124, 0.110, 0.108)))
        shoe = both(upper_, plane((0, 0, 0.026), (0, 0, -1)), 0.012)
        collar_ = lambda p, a=an: np.hypot(p[:, 0] - a[0], p[:, 1] - y)

        def shoe_color(p, n, y=y):
            x, u, z = p[:, 0], p[:, 1] - y, p[:, 2]
            c, h = mix(shade(SHOE, p, n, 0.62), SHOE_D, ramp(0.075 - z, 0.0, 0.045) * 0.55), np.zeros(len(p))
            # A toe cap, a seam round the heel, and one line of stitches above the sole.
            c, h = sewn(c, h, x - 0.150 + 4.0 * u ** 2, u, SHOE_D * 0.7, SHOE_RUB, 1.0 * (z > 0.040), (-0.0070, -0.0135), 0.8)
            c, h = sewn(c, h, x + 0.045 - 0.25 * (z - 0.1), z, SHOE_D * 0.7, SHOE_RUB, 1.0 * (z > 0.040), (0.0070,), 0.7)
            kk, up_ = stitches(z - 0.0385, np.arctan2(u, x - 0.05) * 0.14, 0.0125, 0.0017)
            return mix(c, SHOE_RUB, kk * 0.9), h + up_
        r.attach(mesh("Shoe" + s, shoe, (-0.18, y - 0.15, 0.0), (0.30, y + 0.15, 0.26), 0.0090, shoe_color), "foot." + s, mats["leather"])
        print_ = lambda p, f=upper_: f(np.stack([p[:, 0], p[:, 1], np.full(len(p), 0.046)], axis=1)) - 0.005
        sole = both(print_, lambda p: np.abs(p[:, 2] - 0.0155) - 0.0135, 0.005)
        # Cut away between the heel and the ball of the foot.
        sole = cut(sole, box((0.020, y, 0.000), (0.026, 0.2, 0.0125)), 0.004)
        r.attach(mesh("Sole" + s, sole, (-0.18, y - 0.15, -0.01), (0.30, y + 0.15, 0.05), 0.0068, lambda p, n: mix(shade(SOLE, p, n, 0.62), SOLE * 0.72, ramp(-np.abs(p[:, 2] - 0.0165), -0.0022, -0.0008) * 0.8)), "foot." + s, mats["sole"])
    bigger(BIG_HEAD, ("Head",))
    return r
