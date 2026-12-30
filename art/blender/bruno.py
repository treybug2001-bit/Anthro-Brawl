"""Bruno: a bull of a man, or the other way round. Masked wrestler and champion of the ring. The heavy grappler."""
import sys
import props
from parts import *
from rig import Rig

FUR, DARK, PALE = hexc("#96542f"), hexc("#48281a"), hexc("#dcb48c")
HIDE, NAIL, MANE = hexc("#4a3a38"), hexc("#241c1a"), hexc("#33201a")
HORN, HORN_D = hexc("#eadcbc"), hexc("#3f3029")
MASK, MASK_D, FLAME, TRIM = hexc("#128a93"), hexc("#0a4a55"), hexc("#f2b52e"), hexc("#f6efdc")
TRUNK, TRUNK_D, STAR = hexc("#128a93"), hexc("#0a4a55"), hexc("#f2b52e")
BOOT, BOOT_D, SOLE, LACE = hexc("#efe6d2"), hexc("#a99b82"), hexc("#2a2426"), hexc("#128a93")
PAD, PAD_E = hexc("#26262e"), hexc("#565966")
STRAP, GOLD, GEM = hexc("#2b1d18"), hexc("#e6b340"), hexc("#c22a35")
TAPE, TAPE_D, DIRT = hexc("#ebe3d2"), hexc("#a79a82"), hexc("#8a6a4c")
# What he hits people with (props.py).
WOOD, WOOD_D, HAFT = hexc("#d9a765"), hexc("#7d4d24"), hexc("#b98a55")
STEEL, STEEL_L, RUST = hexc("#5f6670"), hexc("#b4bac2"), hexc("#7a4427")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
THREAD, STRAP_T, BOOT_T, RUB = hexc("#7fd0d2"), hexc("#a87f55"), hexc("#b8a682"), hexc("#c7b797")

M = dict(hip=0.70, waist=0.84, chest=1.06, neck=1.36, head=1.46, top=1.94, sh_w=0.365, sh_z=1.275,
         upper=0.295, fore=0.285, hand=0.185, hip_w=0.152, knee=0.405, ankle=0.14, foot=0.21, skull=(0.07, 1.63), snout=(0.31, 1.54), lying=0.30)
BIG_HEAD = enlarge((0.02, 0, 1.44), 1.10, 1.30, 1.42)
HAND = 1.78
# The fist that holds something: its size, and the angle between the forearm and what it holds while the wrist is straight.
GRIP, LEAN = 1.46, math.radians(62)
TOOLS = ("bat", "chair", "hammer")


def grip_at(r, side):
    """The middle of a fist closed round a handle, at rest, and three directions: along the handle past his thumb, out over the knuckles, and out of the palm."""
    w, d, e, n = arm_frame(r, side)
    return w + d * 0.158 + n * 0.066, d * math.cos(LEAN) + e * math.sin(LEAN), d * math.sin(LEAN) - e * math.cos(LEAN), n


def equip(r):
    """The front of his horns, where the game hangs the hitboxes of his headbutts, and everything about his tools: how his fists
    hold them, and the places on them that hit."""
    r.grip = {s: grip_at(r, s) for s in "LR"}
    hold, h, x, n = r.grip["R"]
    # A tool lies in the right fist: its length along h, the way it strikes along the palm.
    r.tool_rest = np.stack([h, np.cross(n, h), n], axis=1)
    r.tools = [(name + ".R", props.GRIPS[name]) for name in TOOLS]
    r.lay = lambda name, p: hold + (np.asarray(p) - v(*props.GRIPS[name][0], 0)) @ r.tool_rest.T
    r.extra = {"horns": ("head", BIG_HEAD(v(0.115, 0, 1.900)))}
    r.extra.update({point: (name + ".R", r.lay(name, v(far, 0, 0))) for point, (name, far) in props.POINTS.items()})


def tool_hand(r, side):
    """A fist closed round a handle: palm behind it, four fingers wrapped round it side by side, and the thumb laid over them.
    Everything is placed on the handle itself, so nothing can stand off it or cut through it."""
    w, d, e, _ = arm_frame(r, side)
    hold, h, x, n = grip_at(r, side)
    at = lambda a, b, c: hold + (x * a + n * b + h * c) * GRIP
    rows = (-0.066, -0.0222, 0.0222, 0.066)
    palm = add(0.022 * GRIP, *[cap(at(-0.036, -0.045, c), at(0.006, -0.045, c), 0.028 * GRIP) for c in rows])
    palm = add(0.030 * GRIP, palm, path([w - d * 0.02, w + d * 0.045, at(-0.010, -0.044, 0.0)], [0.074, 0.072, 0.066]))
    fingers = []
    for i, c in enumerate(rows):
        t = (0.92, 1.0, 1.04, 1.0)[i]
        fingers.append(path([at(0.004, -0.048, c), at(0.036, -0.046, c), at(0.055 * t, -0.012, c), at(0.046 * t, 0.030, c), at(0.010, 0.047, c), at(-0.026, 0.035, c)], [q * GRIP for q in (0.0240, 0.0255, 0.0240, 0.0230, 0.0220, 0.0200)]))
    thumb = path([at(-0.040, -0.030, 0.042), at(-0.054, 0.012, 0.076), at(-0.026, 0.060, 0.074), at(0.020, 0.071, 0.052)], [q * GRIP for q in (0.030, 0.027, 0.0245, 0.0215)])
    return add(0.006, add(0.012, palm, add(0.002, *fingers)), thumb)


def make():
    r = Rig("Bruno", M)
    r.chain(["tail1", "tail2", "tail3"], [(-0.20, 0, 0.77), (-0.36, 0, 0.72), (-0.47, 0, 0.56), (-0.53, 0, 0.32)], "hips")
    face_bones(r, BIG_HEAD, (0.118, 0, 1.502), (0.150, 0.100, 1.648), (0.180, 0.095, 1.702), (0.205, 0.100, 1.470), (0.335, 0.070, 1.490), (1, 0.42, 0))
    for s, k in SIDES:
        r.bone("ear." + s, BIG_HEAD(v(0.005, 0.150 * k, 1.665)), BIG_HEAD(v(-0.045, 0.300 * k, 1.625)), "head")
        # Two shapes for each hand: open to grab and to slap, and clenched.
        for n in ("palm.", "fist.", "grip."):
            r.bone(n + s, r.head["hand." + s], r.tail["hand." + s], "hand." + s)
    hold, h, _, _ = grip_at(r, "R")
    for n in TOOLS:
        r.bone(n + ".R", hold, hold + h * 0.2, "hand.R")
    r.build()
    equip(r)
    COAT = fur((-0.12, 0, -1), (-1, 0, -0.25), 78.0, 25.0, 0.55, 0.75)
    mats = {
        "fur": stuff("Fur", COAT), "mane": stuff("Mane", fleece(38.0, 1.5)), "mask": stuff("Mask", cloth(0.0105, 0.7, 0.7, 0.08, True)), "cloth": stuff("Cloth", cloth(0.0120, 0.6, 0.8, 0.08)),
        "tape": stuff("Tape", cloth(0.0110, 1.0, 0.8)), "leather": stuff("Leather", leather(60.0, 0.9, RUB, 0.45, 0.8)), "pad": stuff("Pad", leather(85.0, 0.6, PAD_E, 0.6, 0.5)),
        "wood": stuff("Wood", plain(0.8)), "steel": stuff("Steel", metal(1.25, 1.0, 0.45), 0.5, 0.45),
        "gold": stuff("Gold", metal(1.3, 0.8, 0.45), 0.6, 0.4), "horn": stuff("Horn", horn((0.2, 0, 1))), "hide": stuff("Hide", hide(95.0)), "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)), "nose": stuff("Nose", hide(105.0)),
    }
    shade = lambda c, p, n, d=0.6: mix(np.tile(c, (len(p), 1)), c * d, ramp(-n[:, 2], 0.0, 0.9))

    def onto(f, o, way, far=0.8):
        """Where the surface of f is met, coming in from far away against way."""
        o, way = v(*o), v(*way) / np.linalg.norm(v(*way))
        t = np.arange(far, 0, -0.0015)
        inside = f(o + way * t[:, None]) <= 0
        return o + way * t[np.argmax(inside)]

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

    # --- Head: flat brow, long blunt muzzle, jaw like an anvil, and a neck as thick as the head ---
    skull = add(0.05, egg((0.045, 0, 1.620), (0.168, 0.160, 0.150)), box((0.075, 0, 1.690), (0.110, 0.105, 0.062), rot(0, 14, 0), 0.055))
    cheeks = mirror(egg((0.085, 0.082, 1.540), (0.125, 0.082, 0.112)))
    muzzle = add(0.045, cap((0.13, 0, 1.590), (0.325, 0, 1.530), 0.112, 0.094), squash(egg((0.335, 0, 1.512), (0.082, 0.122, 0.080)), (0.335, 0, 1.512), (1, 1, 1)))
    ridge = mirror(egg((0.150, 0.080, 1.706), (0.072, 0.066, 0.034), rot(0, 18, 14)))
    chin = add(0.04, cap((0.08, 0, 1.455), (0.285, 0, 1.432), 0.092, 0.070), egg((0.295, 0, 1.420), (0.070, 0.082, 0.050)))
    bare = add(0.045, add(0.05, skull, cheeks), muzzle)
    bare = add(0.03, add(0.025, bare, ridge), chin)
    head = cut(bare, mirror(ball((0.150, 0.100, 1.648), 0.045)), 0.012)
    # The line of the lips runs back from under the nose and turns up a little at the corners.
    lips = lambda p: p[:, 2] - (1.458 + 0.10 * (0.36 - p[:, 0]) + 0.008 * ramp(0.255 - p[:, 0], 0.0, 0.06) + 0.010 * np.exp(-(p[:, 1] / 0.020) ** 2) * ramp(p[:, 0], 0.34, 0.39))
    hollow = squash(cap((0.175, 0, 1.462), (0.314, 0, 1.456), 0.074, 0.064), (0.25, 0, 1.460), (1, 1.0, 0.60))
    mouth = Mouth(head, (0.118, 0, 1.502), lips, 0.205, hollow, hexc("#2a1a18"))
    neck = cap((-0.045, 0, 1.28), (0.020, 0, 1.590), 0.214, 0.158)
    ears = mirror(cut(squash(path([(0.010, 0.140, 1.668), (-0.020, 0.225, 1.655), (-0.050, 0.310, 1.618)], [0.030, 0.052, 0.010]), (-0.02, 0.22, 1.65), (0.62, 1, 1)),
                      egg((0.012, 0.232, 1.650), (0.022, 0.070, 0.030), rot(-16, 0, 14)), 0.010))
    whole = lambda p: smin(smin(mouth.head(p), neck(p), 0.05), ears(p), 0.016)

    whisker = dots([(0.302, 1.511), (0.327, 1.517), (0.354, 1.518), (0.314, 1.494), (0.341, 1.499), (0.329, 1.481)], 0.0056)

    def fur_color(p, n):
        p = mouth.closed(p)
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        rag = 0.013 * noise(p * v(34, 70, 70), 91) + 0.006 * noise(p * v(80, 160, 160), 92)
        c = mix(np.tile(DARK * 1.15, (len(p), 1)), FUR, ramp(x + rag, 0.16, 0.24) * 0.55)
        # A pale ring round the muzzle, as such cattle have it.
        far = np.linalg.norm(np.stack([(x - 0.385) * 0.85, a * 0.62, (z - 1.500) * 0.80], axis=1), axis=1)
        c = mix(c, PALE, ramp(-far + rag, -0.105, -0.070))
        c = mix(c, PALE * 0.9, ramp(1.445 - z + rag, 0.0, 0.03) * ramp(x, 0.12, 0.20) * 0.8)
        eyes = np.linalg.norm(np.stack([x - 0.172, a - 0.104, z - 1.648], axis=1), axis=1)
        c = mix(c, DARK * 0.45, ramp(-eyes, -0.085, -0.055) * 0.95)
        inner = np.linalg.norm(np.stack([(x - 0.010) * 1.4, (a - 0.232) * 0.5, z - 1.650], axis=1), axis=1)
        c = mix(c, PALE * 0.92, ramp(-inner, -0.036, -0.018) * (a > 0.17))
        c = mix(c, DARK * 0.8, whisker(x, z) * ramp(a, 0.060, 0.070) * 0.65)
        c = mix(c, INK * 0.6, ramp(-np.hypot(a - 0.050, z - 1.556), -0.046, -0.036) * ramp(x, 0.36, 0.38))
        return mouth.color(p, c)
    neck_w = r.along(["chest", "neck", "head"], (0.05, 0.06))

    def head_w(p):
        base = mouth.weights(neck_w(p), p, ((0.210, 0.100, 1.476), 0.056), ((0.340, 0.070, 1.488), 0.050))
        for s, k in SIDES:
            t = ramp(-ears(p), -0.016, 0.0) * ramp(p[:, 1] * k, 0.155, 0.185)
            for n in [b for b in base if not b.startswith("ear")]:
                base[n] = base[n] * (1 - t)
            base["ear." + s] = t
        return base
    head_ = r.attach(mouth.zones(mesh("Head", whole, (-0.28, -0.36, 1.22), (0.44, 0.36, 1.78), 0.0088, fur_color)), head_w, mats["fur"])
    # Hair hangs from his ears.
    grow_on(r, head_, head_w, fur_color, mats["fur"], lambda p, n: ramp(-ears(p), -0.006, 0.0) * ramp(np.abs(p[:, 1]), 0.185, 0.205) * ramp(-n[:, 2], -0.35, 0.10), lambda p, n: np.sign(p[:, 1:2]) * v(0, 0.75, 0) + v(-0.25, 0, -0.75), 0.040, 0.32, 0.0125, 16.0, 0.0, 31)
    pad = both(grow(bare, 0.011), add(0.03, egg((0.415, 0, 1.560), (0.066, 0.092, 0.050)), egg((0.360, 0, 1.592), (0.060, 0.062, 0.034))), 0.014)
    pad = cut(pad, mirror(egg((0.418, 0.050, 1.556), (0.030, 0.021, 0.021), rot(20, 0, 26))), 0.010)
    pad = cut(pad, box((0.44, 0, 1.52), (0.05, 0.0028, 0.034)), 0.006)
    r.attach(mesh("Nose", pad, (0.26, -0.14, 1.46), (0.46, 0.14, 1.66), 0.0058, lambda p, n: mix(shade(HIDE, p, n), INK * 0.8, ramp(-np.hypot(np.abs(p[:, 1]) - 0.050, p[:, 2] - 1.556), -0.030, -0.016) * ramp(p[:, 0], 0.360, 0.385))), "head", mats["nose"])
    # The ring through it.
    at = v(0.424, 0, 1.488)
    r.attach(mesh("NoseRing", ring(at, 0.043, 0.0098, rot(0, 78, 0)), at - 0.07, at + 0.07, 0.0046, GOLD), "head", mats["gold"])
    for s, k in SIDES:
        eye(r, mats, s, (0.150, 0.100, 1.648), 0.045, (1, 0.42, 0.0), DARK * 0.75)
    gum = lambda x, y: 1.458 + 0.10 * (0.36 - x) + 0.008 * float(ramp(np.array([0.255 - x]), 0.0, 0.06)[0])
    teeth(r, mats, mouth, "TeethUp", arch(0.366, 0.262, 0.064, 11), 0.0185, lambda x, y: gum(x, y) + 0.004, "head")
    teeth(r, mats, mouth, "TeethLow", arch(0.352, 0.256, 0.058, 10), 0.0170, lambda x, y: gum(x, y) - 0.005, "jaw")
    tongue(r, mats, mouth, (0.205, 0, 1.442), (0.318, 0, 1.440), 0.046)

    # --- The mask: laced up behind, open round the eyes, the muzzle and the ears ---
    under = add(0.05, bare, neck)
    hole = mirror(add(0.020, egg((0.170, 0.104, 1.650), (0.090, 0.062, 0.050), rot(0, 0, 24)), egg((0.120, 0.160, 1.672), (0.060, 0.050, 0.026), rot(0, 0, 40))))
    # It closes again under the chin, round the throat.
    front = lambda p: smin(p[:, 0] - 0.205 - 0.55 * np.maximum(p[:, 2] - 1.555, 0) + 0.30 * np.maximum(1.47 - p[:, 2], 0) + 1.2 * p[:, 1] ** 2, np.maximum(p[:, 2] - 1.372, p[:, 0] - 0.215), 0.012)
    ear_hole = mirror(egg((0.0, 0.165, 1.668), (0.040, 0.05, 0.046)))
    maskf = cut(grow(under, 0.0125), grow(under, -0.008))
    maskf = both(maskf, front, 0.006)
    maskf = cut(cut(maskf, hole, 0.006), ear_hole, 0.006)
    split = lambda p: np.where(p[:, 0] < 0, np.abs(p[:, 1]) - 0.026, 1.0)

    def mask_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        c, h = shade(MASK, p, n, 0.62), np.zeros(len(p))
        e = hole(p)
        ang = np.arctan2(z - 1.650, a * 0.9 - (x - 0.10) * 0.5)
        # Flames lick back and up from the eyes, white at the edge and gold inside.
        q = v(1, 0, 0)
        lick = 0.018 + 0.052 * ramp(-x, -0.17, 0.02) * (0.5 + 0.5 * np.cos((z - 1.60) * 95 + 7.0 * (0.12 - x))) * ramp(np.abs(z - 1.64), 0.17, 0.05)
        c = mix(c, TRIM, ramp(lick + 0.012 - e, -0.001, 0.001) * (x > -0.10))
        c = mix(c, FLAME, ramp(lick - e, -0.001, 0.001) * (x > -0.10))
        c = mix(c, FLAME * 0.55, ramp(-np.abs(lick - e), -0.0032, -0.0012) * 0.6 * (x > -0.10))
        # A star on the forehead.
        s_ = outline(star(5, 0.046, 0.020), lambda q: q[:, 1], lambda q: q[:, 2] - 1.728)(p)
        s_ = np.where(x > 0.05, s_, 1.0)
        c = mix(c, TRIM, ramp(-s_, -0.009, -0.007))
        c = mix(c, FLAME, ramp(-s_, -0.001, 0.001))
        h = h + 0.0022 * ramp(-s_, -0.009, -0.006)
        # Piping along every edge, sewn twice.
        for d in (e, -front(p), ear_hole(p)):
            c = mix(c, TRIM, ramp(-d, -0.0110, -0.0095))
            h = h + 0.0022 * ramp(-d, -0.0115, -0.0085)
            k, up = stitches(d - 0.0165, x + a + z, 0.0125, 0.0015)
            c, h = mix(c, THREAD, k * 0.9), h + up
        # Seams over the crown and down from the ears.
        c, h = sewn(c, h, a - 0.070 + 0.05 * (x < -0.05), x + z, MASK_D, THREAD, (z > 1.66) * (x > -0.10) * (s_ > 0.02) * (e > 0.05) * 1.0, (0.0060, -0.0060), 0.7)
        c, h = sewn(c, h, x + 0.055 + 0.25 * (z - 1.6), z, MASK_D, THREAD, (z < 1.61) * 1.0, (0.0060, -0.0060), 0.7)
        # Laced up at the back: a dark gap with cord across it.
        gap = split(p)
        c = mix(c, MASK_D * 0.6, ramp(-gap, -0.001, 0.001))
        zig = np.abs(((z / 0.045) % 1.0) - 0.5) * 2
        cord = np.minimum(np.abs(p[:, 1] - 0.030 * (zig * 2 - 1)), np.abs(p[:, 1] + 0.030 * (zig * 2 - 1)))
        k = ramp(-cord, -0.0072, -0.0046) * ramp(-gap, -0.010, -0.008) * (x < 0)
        c, h = mix(c, TRIM, k), h + 0.0040 * k
        c = mix(c, TRIM, ramp(-np.abs(gap - 0.012), -0.0045, -0.0030) * (x < 0) * 0.9)
        return c, h

    def mask_w(p):
        base = neck_w(p)
        return base
    r.attach(mesh("Mask", maskf, (-0.30, -0.26, 1.26), (0.36, 0.26, 1.80), 0.0082, mask_color), mask_w, mats["mask"])
    masked = lambda p: np.minimum(maskf(p), bare(p))
    for s, k in SIDES:
        line = []
        for q in np.linspace(0, 1, 9):
            t = math.radians(9 + 47 * q)
            line.append(onto(masked, (0.02, 0, 1.690 + 0.075 * q - 0.055 * q * q), (math.cos(t), math.sin(t), 0)) + v(0.003, 0, 0))
        brow(r, mats, s, line, even([0.0130, 0.0195, 0.0205, 0.0165, 0.0050], line), TRIM, mat="mask")

    # --- Horns, and the curly mop between them ---
    for s, k in SIDES:
        pts = [v(0.005, 0.085 * k, 1.735), v(0.000, 0.190 * k, 1.765), v(0.030, 0.290 * k, 1.825), v(0.085, 0.330 * k, 1.920), v(0.140, 0.315 * k, 2.020)]
        line = curved(pts)
        hornf = path(line, even([0.058, 0.056, 0.046, 0.030, 0.006], line))
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])

        def horn_color(p, n, line=line, far=far):
            t = np.interp(np.argmin(np.linalg.norm(p[:, None] - line[None], axis=2), axis=1), np.arange(len(far)), far) / far[-1]
            t = t + 0.05 * noise(p * 30, 96)
            c = mix(np.tile(HORN, (len(p), 1)), HORN_D, ramp(t, 0.62, 0.90))
            c = mix(c, HORN * 0.62, ramp(0.42 - t, 0.0, 0.25) * 0.6)
            rings = np.sin(t * 150) * ramp(0.55 - t, 0.0, 0.2)
            return mix(c, HORN * 0.5, ramp(rings, 0.5, 1.0) * 0.5), 0.0020 * rings
        r.attach(mesh("Horn" + s, hornf, *span(*pts, pad=0.08), 0.0070, horn_color), "head", mats["horn"])
        o, way = v(-0.001, 0.178 * k, 1.760), v(0.0, 0.93 * k, 0.32)
        r.attach(mesh("HornBand" + s, add(0.004, ring(o, 0.0600, 0.0130, between_z(way)), ring(o + way * 0.022, 0.0580, 0.0070, between_z(way))), o - 0.10, o + 0.10, 0.0060, GOLD), "head", mats["gold"])
    curls = []
    rnd = np.random.default_rng(5)
    for i in range(46):
        t, q = rnd.uniform(-1, 1), rnd.uniform(0, 1)
        o = onto(under, (0.02, 0, 1.60), (math.sin(math.radians(-55 + 112 * q)), 0.62 * t * (1 - 0.35 * q), math.cos(math.radians(-55 + 112 * q))))
        curls.append(egg(o + v(0.004, 0, 0.012 + 0.006 * rnd.uniform()), v(0.034, 0.034, 0.030) * rnd.uniform(0.75, 1.15)))
    # One long lock falls over the star.
    curls += [ball((0.182, 0.018, 1.775), 0.027), ball((0.205, 0.030, 1.752), 0.022), ball((0.214, 0.026, 1.730), 0.015)]
    mop = add(0.010, *curls)
    r.attach(mesh("Mop", rough(mop, 0.0035, 75), (-0.24, -0.20, 1.58), (0.27, 0.20, 1.88), 0.0085, lambda p, n: mix(np.tile(MANE * 1.5, (len(p), 1)), MANE * 0.6, ramp(-n[:, 2], -0.4, 0.8))), "head", mats["mane"])

    # --- Trunk and arms, in one piece ---
    chest = egg((0.010, 0, 1.180), (0.250, 0.345, 0.225))
    belly = egg((0.050, 0, 0.945), (0.235, 0.262, 0.205))
    hump = egg((-0.095, 0, 1.340), (0.175, 0.230, 0.125))
    traps = mirror(cap((-0.030, 0.10, 1.385), (-0.010, 0.315, 1.300), 0.115, 0.100))
    pecs = mirror(egg((0.180, 0.128, 1.205), (0.098, 0.136, 0.098), rot(0, 10, 10)))
    lats = mirror(egg((-0.080, 0.215, 1.090), (0.130, 0.110, 0.190), rot(14, 0, 0)))
    torso = add(0.05, add(0.08, chest, belly), hump, traps, lats, cap((-0.055, 0, 1.17), (-0.045, 0, 1.335), 0.262, 0.196))
    torso = add(0.018, torso, pecs)
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        d, e = r.dir("upper_arm." + s), r.dir("forearm." + s)
        upper = add(0.030, cap(a, b, 0.118, 0.092), egg(a + v(0, 0.012 * k, 0.012), (0.146, 0.136, 0.146)), ball(a + d * 0.165 + v(0.034, 0, 0), 0.104), ball(a + d * 0.170 + v(-0.040, 0, 0), 0.098))
        fore = add(0.030, cap(b, c, 0.090, 0.078), ball(b + e * 0.085 + v(0.018, 0, 0), 0.108), ball(b + e * 0.075 + v(-0.028, 0, 0), 0.098))
        sleeves.append(add(0.022, upper, fore))
    arms = add(0, *sleeves)
    body = add(0.040, torso, arms)

    def body_color(p, n):
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        rag = 0.030 * noise(p * v(18, 18, 18), 97) + 0.014 * noise(p * v(60, 60, 24), 98)
        c = np.tile(FUR, (len(p), 1))
        # Dark over the neck, the hump and the shoulders, and again down the forearms.
        c = mix(c, DARK, ramp(z + rag * 1.6 - 0.10 * x, 1.215, 1.390) * 0.85)
        side = arms(p) < torso(p)
        c = mix(c, DARK, ramp(1.035 - z + rag, 0.0, 0.12) * side * 0.8)
        c = mix(c, PALE, ramp(x + rag, 0.10, 0.25) * ramp(1.16 - z, 0.0, 0.14) * ~side * 0.42)
        # Hair on his chest.
        t = np.hypot(a * 0.80, (z - 1.225) * 0.75) + rag * 0.9
        c = mix(c, DARK * 0.9, ramp(-t, -0.085, -0.035) * (x > 0.12) * 0.75)
        c = mix(c, c * 0.62, ramp(-n[:, 2], 0.2, 1.0))
        # An old scar over the ribs, on the side one sees.
        scar = np.abs((p[:, 1] + 0.165) * 0.94 + (z - 1.055) * 0.34) + ramp(np.abs(z - 1.055) - 0.050, 0, 0.012) * 0.02
        k = ramp(-scar, -0.0055, -0.0025) * (x > 0.10) * (p[:, 1] < 0)
        return mix(c, PALE * 1.02, k * 0.85), 0.0022 * k
    bw = body_weights(r, torso, arms, 0.07)
    body_ = r.attach(mesh("Body", body, (-0.32, -0.96, 0.70), (0.34, 0.96, 1.54), 0.0100, body_color), bw, mats["fur"])
    # A thick cord lies where the mask meets the shoulders.
    high = np.arange(1.60, 1.24, -0.004)
    loop = []
    for t in np.linspace(0, 2 * math.pi, 49)[:-1]:
        way = v(math.cos(t), math.sin(t), 0)
        down = next(q for q in (BIG_HEAD(onto(under, (-0.03, 0, z), way, 0.40)) for z in high) if body((q + way * 0.0125)[None])[0] < 0)
        loop.append(down + way * 0.012)
    for _ in range(3):
        loop = [(loop[i - 1] + loop[i] * 2 + loop[(i + 1) % 48]) / 4 for i in range(48)]
    loop = np.array(loop + loop[:1])
    long_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(loop, axis=0), axis=1))])

    def cord_color(p, n):
        d = np.linalg.norm(p[:, None] - loop[None], axis=2)
        i = np.clip(np.argmin(d, axis=1), 0, 47)
        a, b = loop[i], loop[i + 1]
        t = np.clip(np.einsum("ij,ij->i", p - a, b - a) / np.einsum("ij,ij->i", b - a, b - a), -1, 1)
        q = p - (a + (b - a) * t[:, None])
        turn_ = np.arctan2(q[:, 2], np.hypot(p[:, 0] + 0.03, p[:, 1]) - np.hypot(a[:, 0] + 0.03, a[:, 1]))
        twist = np.sin((long_[i] + (long_[i + 1] - long_[i]) * t) * 2 * math.pi / 0.030 + 2 * turn_)
        return mix(np.tile(FLAME, (len(p), 1)), FLAME * 0.42, ramp(-twist, 0.45, 0.98) * 0.85), 0.0036 * twist
    r.attach(mesh("Cord", path(loop, [0.0185] * 49), *span(*loop, pad=0.05), 0.0066, cord_color), "chest", mats["cloth"])

    # A mane over the hump, shorter over the shoulders, tufts at the elbows and down the forearms, and a mat of hair on his chest.
    ring_ = loop[::3]
    turned_ = np.arctan2(loop[:-1, 1], loop[:-1, 0] + 0.03) % (2 * math.pi)
    inside_ = lambda p: np.interp(np.arctan2(p[:, 1], p[:, 0] + 0.03) % (2 * math.pi), turned_, np.hypot(loop[:-1, 0] + 0.03, loop[:-1, 1]), period=2 * math.pi) - np.hypot(p[:, 0] + 0.03, p[:, 1])
    limb = [(r.head["upper_arm." + s], r.dir("upper_arm." + s), r.head["forearm." + s], r.dir("forearm." + s)) for s in "LR"]

    def where(p):
        """How much hair and how long it is."""
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        clear = ramp(np.min(np.linalg.norm(p[:, None] - ring_[None], axis=2), axis=1), 0.036, 0.048) * ramp(-inside_(p), 0.010, 0.022)
        hump_ = ramp(z + 0.25 * -x, 1.21, 1.27) * ramp(0.06 - x, 0.0, 0.04) * ramp(0.30 - a, 0.0, 0.10)
        mat_ = ramp(-np.hypot(a * 0.80, (z - 1.215) * 0.70), -0.085, -0.050) * (x > 0.14)
        much, long_ = np.maximum(hump_ * clear, mat_ * 0.8), 0.036 + 0.036 * hump_
        for s, (sh, d, el, e) in zip("LR", limb):
            t = (p - el) @ e
            on = (arms(p) < torso(p) + 0.01) * (p[:, 1] * (1 if s == "L" else -1) > 0)
            fore_ = ramp(t, 0.075 if s == "R" else -0.02, 0.095 if s == "R" else 0.02) * ramp(0.150 - t, 0.0, 0.02) * ramp(0.03 - x, 0.0, 0.03)
            much = np.maximum(much, fore_ * on)
        return much, long_

    def lies(p, n):
        on = (arms(p) < torso(p))[:, None] * np.ones(3)
        s = np.sign(p[:, 1:2])
        down = np.where(((np.abs(p[:, 1]) - limb[0][2][1]) > 0)[:, None], limb[0][3] * (1, 0, 1) + s * v(0, limb[0][3][1], 0), limb[0][1] * (1, 0, 1) + s * v(0, limb[0][1][1], 0))
        return np.where(on > 0, down + v(-0.25, 0, -0.25), v(-0.40, 0, -0.95))
    grow_on(r, body_, bw, lambda p, n: body_color(p, n)[0], mats["fur"], lambda p, n: where(p)[0], lies, lambda p, n: where(p)[1], 0.30, lambda p, n: 0.0195 + 0.0045 * (where(p)[1] > 0.05), 19.0, 0.2, 32)

    # --- Tape on his wrists and fingers, a pad on the right elbow ---
    for s, k in SIDES:
        b, w0, e = r.head["forearm." + s], r.head["hand." + s], r.dir("forearm." + s)
        along = lambda p, w0=w0, e=e: (p - w0) @ e
        turns = lambda p, along=along: np.sin(along(p) * 190 + p[:, 0] * 26)
        tape = both(cut(lambda p, t=turns: grow(arms, 0.010)(p) + 0.0022 * t(p), grow(arms, -0.006)), lambda p, al=along: np.abs(al(p) + 0.046) - 0.062, 0.006)

        def tape_color(p, n, turns=turns):
            c = mix(shade(TAPE, p, n, 0.68), TAPE_D, ramp(-turns(p), 0.4, 1.0) * 0.7)
            return mix(c, DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.25)
        # On the forearm alone, so that the hand can turn inside it without wringing it out.
        r.attach(mesh("Tape" + s, tape, w0 - 0.20, w0 + 0.20, 0.0072, tape_color), "forearm." + s, mats["tape"])
        if s == "R":
            q = b + v(0, 0, 0)
            elbow = both(cut(grow(arms, 0.016), grow(arms, -0.006)), lambda p, b=b, e=e: np.abs((p - b) @ e) - 0.074, 0.010)

            def elbow_color(p, n, b=b, e=e):
                t = (p - b) @ e
                c = shade(PAD, p, n, 0.7)
                for d in (0.052, 0.060):
                    kk, up = stitches(np.abs(t) - d, p[:, 0] + p[:, 1], 0.0125, 0.0015)
                    c = mix(c, PAD_E * 1.2, kk)
                return c, 0.0025 * ramp(0.046 - np.abs(t), 0, 0.006)
            r.attach(mesh("ElbowPad", elbow, q - 0.22, q + 0.22, 0.0080, elbow_color), bw, mats["pad"])
        w, gd, ge, gn = arm_frame(r, s)

        def hand_color(p, n, w=w, gd=gd, ge=ge, gn=gn):
            t, b_ = (p - w) @ gd / HAND, (p - w) @ ge / HAND
            c = mix(shade(DARK * 1.05, p, n, 0.7), HIDE * 1.25, ramp(n @ gn, 0.1, 0.5))
            # Tape round the palm, dark nails, and wrinkles over the knuckles.
            c = mix(c, mix(np.tile(TAPE, (len(p), 1)), TAPE_D, ramp(np.sin(t * 330 + b_ * 40), 0.4, 1.0) * 0.6), ramp(0.054 - t, 0, 0.003) * ramp(t, -0.010, 0.0))
            return c, 0.0012 * np.sin(t * 420) * ramp(-n @ gn, 0.3, 0.6) * (t > 0.06) * (t < 0.12)
        for shape, f in (("palm.", hand(r, s, HAND, spread=True)), ("fist.", hand(r, s, HAND, fist=True)), ("grip.", tool_hand(r, s))):
            r.attach(mesh("Hand" + shape[:-1] + s, f, w + v(-0.27, -0.14 if k > 0 else -0.42, -0.42), w + v(0.36, 0.42 if k > 0 else 0.14, 0.14), 0.0086, hand_color), shape + s, mats["fur"])
        sizes = [v(0.018, 0.0125, 0.0085)] * 4 + [v(0.017, 0.015, 0.0105)]
        nails = [egg(o, size * HAND, axes) for size, (o, axes) in zip(sizes, nail_places(r, s, HAND, "spread"))]
        r.attach(mesh("Handpalmnails" + s, add(0.001, *nails), w + v(-0.27, -0.14 if k > 0 else -0.42, -0.42), w + v(0.36, 0.42 if k > 0 else 0.14, 0.14), 0.0060, NAIL * 1.6), "palm." + s, mats["horn"])

    # --- Legs, trunks and knee pads: each one cut from the shape under it ---
    legs = []
    for s, k in SIDES:
        a, b, c = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        legs.append(add(0.030, path([a, b, c + v(0, 0, 0.05)], [0.150, 0.104, 0.084]), egg((a + b) / 2 + v(0.028, 0.006 * k, 0.012), (0.132, 0.136, 0.150)), egg((b * 0.62 + c * 0.38) + v(-0.026, 0, 0), (0.108, 0.102, 0.110))))
    pelvis = egg((0.012, 0, 0.745), (0.215, 0.258, 0.125))
    lower = split_legs(add(0.045, pelvis, add(0, *legs)), r)
    lw = leg_weights(r, (0.07, 0.05, 0.03))

    def leg_color(p, n):
        rag = 0.024 * noise(p * 20, 97)
        c = mix(shade(FUR, p, n, 0.6), DARK, ramp(0.46 - p[:, 2] + rag, 0.0, 0.12) * 0.7)
        return mix(c, DARK, ramp(-p[:, 0] + rag, 0.06, 0.16) * 0.35)

    def bare(p):
        """The skin ends a little way inside the pads and the boots, so that nothing can come through them when he bends."""
        z = p[:, 2]
        return np.maximum(0.050 - np.abs(z - r.head["shin.L"][2] - 0.004), 0.276 + p[:, 0] * 0.22 - z)
    r.attach(mesh("Legs", both(lower, bare, 0.004), (-0.28, -0.36, 0.12), (0.30, 0.36, 0.90), 0.0112, leg_color), lw, mats["fur"])
    # Cut high at the side.
    cutline = lambda p: 0.535 + 0.20 * ramp(np.abs(p[:, 1]), 0.10, 0.30) - 0.02 * ramp(-p[:, 0], 0, 0.1) - p[:, 2]
    tight = leg_folds(r, 0.0, 0.0100, 0.115, 2)
    seat = tension((0.3, 1, 0.5), 0.0060, 0.070, 3)
    trunks = both(cut(lambda p: grow(lower, 0.0125)(p) + tight(p) + seat(p), grow(lower, -0.008)), cutline, 0.006)
    trunks = both(trunks, plane((0, 0, 0.845), (0, 0, 1)), 0.006)

    def trunk_color(p, n):
        x, y, a, z = p[:, 0], p[:, 1], np.abs(p[:, 1]), p[:, 2]
        c, h = shade(TRUNK, p, n, 0.55), np.zeros(len(p))
        e = -cutline(p)
        c = mix(c, TRIM, ramp(-e, -0.022, -0.0205))
        c = mix(c, STAR, ramp(-e, -0.0125, -0.0110))
        k, up = stitches(e - 0.0265, x + a, 0.0125, 0.0015)
        c, h = mix(c, THREAD, k), h + up
        # A star on each cheek and flames at the hips.
        for way, size, high in ((1, 0.0, 0.0), (-1, 0.050, 0.700)):
            if size:
                s_ = outline(star(5, size, size * 0.44), lambda q: np.abs(q[:, 1]) - 0.120, lambda q: q[:, 2] - high)(p)
                s_ = np.where(x * way > 0.05, s_, 1.0)
                c = mix(c, TRIM, ramp(-s_, -0.009, -0.007))
                c = mix(c, STAR, ramp(-s_, -0.001, 0.001))
        s_ = outline(star(5, 0.044, 0.0195), lambda q: q[:, 0] - 0.010, lambda q: q[:, 2] - 0.752)(p)
        s_ = np.where(a > 0.17, s_, 1.0)
        c = mix(c, TRIM, ramp(-s_, -0.008, -0.006))
        c = mix(c, STAR, ramp(-s_, -0.001, 0.001))
        return sewn(c, h, y, z + x, TRUNK_D, THREAD, 1.0, (0.0060, -0.0060), 0.8)
    r.attach(mesh("Trunks", trunks, (-0.30, -0.36, 0.46), (0.32, 0.36, 0.90), 0.0098, trunk_color), lw, mats["cloth"])
    for s, k in SIDES:
        kn, an = r.head["shin." + s], r.head["foot." + s]
        y = kn[1]
        kneepad = both(cut(add(0.02, grow(lower, 0.0150), egg((0.086, y, kn[2] + 0.005), (0.050, 0.072, 0.070))), grow(lower, -0.006)), lambda p, z=kn[2]: np.abs(p[:, 2] - z - 0.004) - 0.076, 0.010)
        kneepad = both(kneepad, lambda p, k=k: 0.012 - p[:, 1] * k, 0.004)

        def knee_color(p, n, y=y, z0=kn[2]):
            c, z = shade(PAD, p, n, 0.7), p[:, 2] - z0 - 0.004
            s_ = outline(star(5, 0.040, 0.0175), lambda q: q[:, 1] - y, lambda q: q[:, 2] - z0 - 0.006)(p)
            s_ = np.where(p[:, 0] > 0.04, s_, 1.0)
            c = mix(c, TRIM, ramp(-s_, -0.001, 0.001))
            h = 0.0016 * ramp(-s_, -0.002, 0.001)
            for d in (0.054, 0.062):
                kk, up = stitches(np.abs(z) - d, p[:, 0] + p[:, 1], 0.0125, 0.0015)
                c, h = mix(c, PAD_E * 1.2, kk), h + up
            return c, h
        r.attach(mesh("KneePad" + s, kneepad, (-0.20, y - 0.17, 0.28), (0.24, y + 0.17, 0.54), 0.0082, knee_color), lw, mats["pad"])
        # Tall boots, laced to the top.
        ay = an[1]
        shaft = add(0.02, path([v(-0.004, ay, 0.300), v(-0.012, ay, 0.21), v(-0.012, ay, 0.11)], [0.112, 0.102, 0.092]), egg((-0.036, ay, 0.265), (0.100, 0.106, 0.085)))
        shaft = both(shaft, plane((0, ay, 0.318), (-0.22, 0, 1)), 0.008)
        foot = add(0.045, egg((0.050, ay, 0.086), (0.176, 0.104, 0.082)), egg((0.178, ay + 0.010 * k, 0.074), (0.112, 0.108, 0.072)))
        boot = both(add(0.045, shaft, foot), plane((0, 0, 0.004), (0, 0, -1)), 0.01)
        so = lambda p: ramp(0.040 - p[:, 2], -0.003, 0.003)
        wrinkles = creases((an[0] + 0.010, ay, 0.170), (0.15, 0, -1), (1, 0.2 * k, 0), 0.066, 0.0100, 3.2, 1 + k, 0.45)

        def boot_color(p, n, so=so, ay=ay, k=k):
            x, y_, z = p[:, 0], p[:, 1] - ay, p[:, 2]
            c, h, up_ = shade(BOOT, p, n, 0.62), np.zeros(len(p)), ramp(z, 0.042, 0.046)
            top = z - x * 0.22
            # The tongue, eyelets and laces run from the top of the shaft down over the instep.
            along_ = np.where(z > 0.165, z, 0.165 - (x - 0.085) * 0.85)
            on = ((x > 0.03) & (x < 0.215) & (np.abs(y_) < 0.060) & (top < 0.292) & (n[:, 0] + n[:, 2] > 0.15)) * up_
            c = mix(c, BOOT_D * 0.8, ramp(0.022 - np.abs(y_), 0, 0.003) * on)
            zig = np.abs(((along_ / 0.040) % 1.0) - 0.5) * 2
            cord = np.minimum(np.abs(y_ - 0.030 * (zig * 2 - 1)), np.abs(y_ + 0.030 * (zig * 2 - 1)))
            kk = ramp(-cord, -0.0075, -0.0050) * ramp(0.034 - np.abs(y_), 0, 0.003) * on
            c, h = mix(c, LACE, kk), h + 0.0042 * kk
            c, h = sewn(c, h, np.abs(y_) - 0.044, along_, BOOT_D * 0.6, BOOT_T, on, (0.0065,), 0.7)
            # Toe cap, heel and a star at the ankle.
            c = mix(c, LACE, ramp(x - 0.205 + 4.0 * y_ ** 2, -0.001, 0.001) * up_)
            c, h = sewn(c, h, x - 0.205 + 4.0 * y_ ** 2, y_, BOOT_D * 0.5, BOOT_T, up_ * (z < 0.18), (-0.0070, -0.0135))
            c = mix(c, LACE, ramp(-x - 0.055 - 0.10 * ramp(z, 0.10, 0.16), -0.001, 0.001) * up_ * (z < 0.150))
            s_ = outline(star(5, 0.042, 0.0185), lambda q: q[:, 0] + 0.012, lambda q: q[:, 2] - 0.215)(p)
            s_ = np.where(y_ * k > 0.03, s_, 1.0)
            c = mix(c, STAR * 0.55, ramp(-s_, -0.0055, -0.0040))
            c = mix(c, STAR, ramp(-s_, -0.001, 0.001))
            h = h + 0.0018 * ramp(-s_, -0.005, -0.002)
            c = mix(c, SOLE, so(p))
            kk, up = stitches(z - 0.0385, np.arctan2(y_, x - 0.05) * 0.14, 0.0115, 0.0020)
            c, h = mix(c, BOOT_T, kk), h + up
            c = mix(c, LACE, ramp(top, 0.283, 0.286))
            return mix(c, STAR, ramp(-np.abs(top - 0.281), -0.0045, -0.0030)), h
        r.attach(mesh("Boot" + s, lambda p, b=boot, so=so: b(p) - 0.008 * so(p) + wrinkles(p), (-0.20, ay - 0.18, -0.01), (0.34, ay + 0.18, 0.38), 0.0092, boot_color), r.along(["shin." + s, "foot." + s], (0.035,)), mats["leather"])

    # --- The champion's belt: a strap of leather, a great plate in front and smaller ones round the sides ---
    girth = add(0.015, torso, pelvis)
    level = lambda p: p[:, 2] - 0.862 + 0.10 * p[:, 0]
    turn = lambda p: np.arctan2(p[:, 1], p[:, 0] - 0.02)
    tw = r.along(["hips", "spine", "chest"], (0.07, 0.08))

    def strap_color(p, n):
        c, h = shade(STRAP, p, n, 0.7), np.zeros(len(p))
        for d in (0.045, 0.036):
            k, up = stitches(np.abs(level(p)) - d, turn(p) * 0.25, 0.0125, 0.0016)
            c, h = mix(c, STRAP_T, k), h + up
        return c, h
    strap = both(cut(grow(girth, 0.024), grow(girth, -0.004)), lambda p: np.abs(level(p)) - 0.054, 0.006)
    r.attach(mesh("BeltStrap", strap, (-0.36, -0.38, 0.74), (0.38, 0.38, 0.98), 0.0088, strap_color), tw, mats["leather"])

    def plate(name, at_, wide, tall, thick, color, step):
        """Follows the round of his belly, like the strap under it."""
        def shape_(p):
            u, w = (turn(p) - at_) * 0.275, level(p)
            q = np.hypot(u / wide, w / tall)
            t = np.arctan2(w / tall, u / wide)
            edge = (q - 1 - 0.035 * np.cos(t * 12)) * min(wide, tall)
            return smax(smax(girth(p) - thick - 0.010 * ramp(1 - q, 0.05, 0.5), -girth(p) - 0.002, 0.003), edge * 0.8, 0.005)
        t = at_
        o = onto(girth, (0.02, 0, 0.862), (math.cos(t), math.sin(t), 0))
        big = max(wide, tall) + 0.07
        r.attach(mesh(name, shape_, o - big, o + big, step, color), tw, mats["gold"])

    def main_color(p, n):
        u, w = turn(p) * 0.275, level(p)
        q, t = np.hypot(u / 0.135, w / 0.098), np.arctan2(w / 0.098, u / 0.135)
        c, h = np.tile(GOLD, (len(p), 1)), np.zeros(len(p))
        # Rays, a rim of beads, a ring of enamel with stones in it, and the head of a bull.
        ray = np.cos(t * 28)
        inner_ = ramp(0.60 - q, 0, 0.02)
        c = mix(c, GOLD * 0.62, ramp(-ray, 0.0, 0.8) * inner_ * 0.7)
        h = h + 0.0024 * ray * inner_
        band_ = ramp(q, 0.62, 0.64) * ramp(0.82 - q, 0, 0.02)
        c, h = mix(c, MASK * 0.9, band_), h - 0.0030 * band_
        for i in range(10):
            g = 2 * math.pi * (i + 0.5) / 10
            d = np.hypot(u - 0.72 * 0.135 * math.cos(g), w - 0.72 * 0.098 * math.sin(g))
            c = mix(c, GOLD, ramp(-d, -0.0105, -0.0090))
            c = mix(c, GEM, ramp(-d, -0.0075, -0.0062))
            c = mix(c, GEM * 0.3 + 0.7, ramp(-np.hypot(u - 0.72 * 0.135 * math.cos(g) - 0.002, w - 0.72 * 0.098 * math.sin(g) - 0.002), -0.0028, -0.0014))
            h = h + 0.0046 * ramp(-d, -0.0110, -0.0050)
        beads = np.cos(t * 40)
        rim_ = ramp(q, 0.84, 0.86)
        c, h = mix(c, GOLD * 0.5, rim_ * ramp(-beads, 0.2, 0.9)), h + 0.0030 * beads * rim_
        face = np.minimum(np.hypot(u / 0.70, (w + 0.004) / 1.15) - 0.024, np.hypot(u / 1.0, (w + 0.026) / 0.75) - 0.017)
        x_ = np.abs(u)
        horns_ = np.abs(np.hypot(x_ - 0.022, w - 0.036) - 0.022) - 0.0058 * ramp(0.062 - w, 0.0, 0.03)
        horns_ = np.where((w < 0.040) & (x_ > 0.010), horns_, 1.0)
        bull = np.minimum(face, horns_)
        c = mix(c, GOLD * 0.35, ramp(-bull, -0.0045, -0.0030))
        c = mix(c, np.minimum(GOLD * 1.15 + 0.05, 1), ramp(-bull, -0.0008, 0.0008))
        h = h + 0.0060 * ramp(-bull, -0.003, 0.003)
        dots = np.minimum(np.hypot(x_ - 0.0095, w - 0.006) - 0.0034, np.hypot(x_ - 0.0070, w + 0.028) - 0.0030)
        return mix(c, INK * 1.4, ramp(-dots, -0.0008, 0.0006)), h
    plate("BeltPlate", 0.0, 0.135, 0.098, 0.036, main_color, 0.0074)

    def side_color(at_, wide, tall):
        def g(p, n):
            u, w = (turn(p) - at_) * 0.275, level(p)
            q = np.hypot(u / wide, w / tall)
            c, h = np.tile(GOLD, (len(p), 1)), np.zeros(len(p))
            band_ = ramp(0.72 - q, 0, 0.03)
            c, h = mix(c, MASK * 0.9, band_), h - 0.0026 * band_
            s_ = outline(star(5, 0.029, 0.0125), lambda q_: (turn(q_) - at_) * 0.275, level)(p)
            c = mix(c, GOLD * 1.05, ramp(-s_, -0.001, 0.001))
            h = h + 0.0048 * ramp(-s_, -0.002, 0.002)
            ropes = np.cos(np.arctan2(w / tall, u / wide) * 24)
            rim_ = ramp(q, 0.76, 0.80)
            return mix(c, GOLD * 0.5, rim_ * ramp(-ropes, 0.3, 0.9)), h + 0.0022 * ropes * rim_
        return g
    for s, k in SIDES:
        for i, at_ in enumerate((0.88, 1.62)):
            plate("BeltSide%d%s" % (i, s), at_ * k, 0.056, 0.054, 0.031, side_color(at_ * k, 0.056, 0.054), 0.0072)

    # --- A bat, a chair and a sledgehammer ---
    for n, kinds in (("bat", ("wood",)), ("chair", ("steel",)), ("hammer", ("wood", "steel"))):
        for o, mat in zip(getattr(props, n)(sys.modules[__name__]), kinds):
            # Painted as they lie in props.py, then put into his fist.
            r.attach(move(o, lambda p, n=n: r.lay(n, p)), n + ".R", mats[mat])
            skin.PARTS[o["paint"]]["dense"] = 0.85

    # --- Tail with a tuft ---
    pts = curved([r.head["tail1"] + v(0.05, 0, 0.0), r.head["tail2"], r.head["tail3"], r.tail["tail3"]])
    tuft = add(0.014, *[cap(pts[-1] + v(0.015, 0, 0.07), pts[-1] + v(*q), 0.036, 0.004) for q in ((-0.02, 0, -0.11), (0.03, 0.03, -0.08), (0.02, -0.03, -0.09), (-0.05, 0.02, -0.06), (-0.045, -0.025, -0.07))])
    tailf = add(0.02, path(pts, even([0.044, 0.028, 0.021, 0.018], pts)), tuft)
    tail_color, tail_w = lambda p, n: mix(shade(FUR, p, n, 0.7), MANE * 1.2, ramp(-tuft(p), -0.012, 0.004)), r.along(["hips", "tail1", "tail2", "tail3"], (0.03, 0.05, 0.05))
    whip = r.attach(mesh("Tail", tailf, (-0.62, -0.10, 0.14), (-0.10, 0.10, 0.86), 0.0085, tail_color), tail_w, mats["fur"])
    grow_on(r, whip, tail_w, lambda p, n: tail_color(p, n) * 1.25, mats["fur"], lambda p, n: ramp(-tuft(p), -0.004, 0.004), lambda p, n: v(-0.12, 0, -1) + n * v(0.25, 0.4, 0), 0.062, 0.24, 0.0140, 22.0, 0.1, 33)
    bigger(BIG_HEAD, ("Head", "Nose", "Mask", "Horn", "Mop"))
    return r
