"""Big Top, a course for Break the Targets: high up in the tent where Ringmaster Magnus has his show. Three drums that stand
on the sand far below, trapezes, diving boards, and a car on the high wire. The people are built once each, as Fan0 and so
on, and view/audience.gd seats them. The ropes of the trapezes are drawn by view/stage_view.gd, because they swing."""
from scenery import *
from stage_arena import fan, truss, lamp, ray

RED, RED_D, CREAM, CREAM_D = hexc("#b8232b"), hexc("#6d141d"), hexc("#efe2c8"), hexc("#b7a384")
BLUE, BLUE_D, GOLD, GOLD_D, WOOD, WOOD_D = hexc("#24407e"), hexc("#16264e"), hexc("#f2b52e"), hexc("#a8741a"), hexc("#a8733f"), hexc("#5f3e22")
SAND, BLACK, STEEL_ = hexc("#b08a58"), hexc("#151218"), hexc("#8b929c")
FLOOR = -12.6


def facets(parts, mat):
    """Flat pieces that share nothing: [(corners, color)], or with a list of colors, one for every corner."""
    verts, faces, cols = [], [], []
    for corners, color in parts:
        k = len(verts)
        verts += [v(*c) for c in corners]
        faces.append(tuple(range(k, k + len(corners))))
        cols += color if isinstance(color, list) else [color] * len(corners)
    ob = poly("Facets", verts, faces)
    ob.data.polygons.foreach_set("use_smooth", [False] * len(faces))
    paint(ob, np.clip(np.array(cols), 0, 1))
    return put(ob, mat)


def bulbs(spots, r, mat, tone=CREAM):
    """Little glass bulbs, six-sided."""
    parts = []
    for c in spots:
        c = v(*c)
        rim = [c + v(r * math.cos(t), r * math.sin(t), 0) for t in np.linspace(0, 2 * math.pi, 7)[:-1]]
        for i in range(6):
            parts.append(((rim[i], rim[(i + 1) % 6], c + v(0, 0, r)), tone))
            parts.append(((rim[(i + 1) % 6], rim[i], c - v(0, 0, r)), tone))
    facets(parts, mat)


def star(place, size, color, mat):
    pts = [(size * (1.0 if i % 2 == 0 else 0.42) * math.sin(math.pi * i / 5), size * (1.0 if i % 2 == 0 else 0.42) * math.cos(math.pi * i / 5)) for i in range(10)]
    facets([((place(0, 0), place(*pts[(i + 1) % 10]), place(*pts[i])), color * (1.0 if i % 2 else 0.88)) for i in range(10)], mat)


def tub(cx, rx, ry, top, foot, mats, patterned, seed=0, lights=True):
    """A drum: round, with its top at the height fighters stand on. patterned(s, a, b) gives the rings of its side."""
    paintm, steel, glow, woodm = mats
    n = 56
    at = lambda s, z, k=1.0: v(cx + rx * k * math.cos(2 * math.pi * s / n), ry * k * math.sin(2 * math.pi * s / n), z)
    parts = []
    # The boards on top, and a broad rim round them.
    many = 15
    for i in range(many):
        a, b = -ry * 0.90 + 1.80 * ry * i / many, -ry * 0.90 + 1.80 * ry * (i + 1) / many - 0.012
        half = lambda y: rx * 0.90 * math.sqrt(max(0.0, 1 - (y / (ry * 0.901)) ** 2)) + rx * 0.02
        tone = WOOD * (0.86 + 0.09 * ((i * 7 + seed) % 4))
        parts.append(((v(cx - half(a), a, top), v(cx + half(a), a, top), v(cx + half(b), b, top), v(cx - half(b), b, top)), tone))
    for s in range(n):
        parts.append(((at(s, top + HAIR), at(s + 1, top + HAIR), at(s + 1, top + HAIR, 0.90), at(s, top + HAIR, 0.90)), RED))
        parts.append(((at(s, top - 0.02, 0.97), at(s + 1, top - 0.02, 0.97), v(cx, 0, top - 0.02)), WOOD_D))
        for z0, z1, color in patterned(s):
            if callable(color):
                parts += color(at, s, z0, z1)
            else:
                parts.append(((at(s, z0), at(s + 1, z0), at(s + 1, z1), at(s, z1)), color))
    facets(parts, paintm)
    for z, r, k in ((top - 0.05, 0.05, 1.0), (top - 0.95, 0.045, 1.0)):
        pts = [at(s, z, k) for s in range(n)]
        beams = [(pts[i], pts[(i + 1) % n]) for i in range(n)]
        facets([q for a, b in beams for q in (((a - v(0, 0, r), b - v(0, 0, r), b + (b - v(cx, 0, z)) * (r / rx), a + (a - v(cx, 0, z)) * (r / rx)), GOLD_D),
                                             ((a + (a - v(cx, 0, z)) * (r / rx), b + (b - v(cx, 0, z)) * (r / rx), b + v(0, 0, r), a + v(0, 0, r)), GOLD))], steel)
    if lights:
        bulbs([at(s + 0.5, top - 0.5, 1.012) for s in range(0, n, 2) if math.sin(2 * math.pi * (s + 0.5) / n) < 0.15], 0.075, glow)


def diamonds(a, b):
    def f(at, s, z0, z1):
        m = (z0 + z1) / 2
        return [((at(s, z0), at(s + 1, z0), at(s + 0.5, m)), a), ((at(s + 1, z0), at(s + 1, z1), at(s + 0.5, m)), b),
                ((at(s + 1, z1), at(s, z1), at(s + 0.5, m)), a), ((at(s, z1), at(s, z0), at(s + 0.5, m)), b)]
    return f


def pole(x, y, z0, z1, r, a, b, mat, each=0.9):
    """A striped pole. The stripe winds round it."""
    n, step = 12, each / 4
    parts = []
    for j in range(-8, int((z1 - z0) / step) + 1):
        for i in range(n):
            p = [v(x + r * math.cos(2 * math.pi * q / n), y + r * math.sin(2 * math.pi * q / n), 0) for q in (i, i + 1)]
            lo, hi = z0 + j * step, z0 + (j + 1) * step
            rise = each * 2 / n
            # Every piece leans with the stripe, and none goes past the ends.
            h = [min(max(z, z0), z1) for z in (lo + rise * i, lo + rise * (i + 1), hi + rise * (i + 1), hi + rise * i)]
            if h[2] > h[1] or h[3] > h[0]:
                parts.append(((p[0] + v(0, 0, h[0]), p[1] + v(0, 0, h[1]), p[1] + v(0, 0, h[2]), p[0] + v(0, 0, h[3])), a if j % 8 < 4 else b))
    facets(parts, mat)


def garland(a, b, sag, many, mat, bulbm=None, size=0.42):
    """Little flags on a string, or bulbs."""
    a, b = v(*a), v(*b)
    at = lambda t: a + (b - a) * t - v(0, 0, 4 * sag * t * (1 - t))
    parts = []
    for i in range(many):
        p, q = at(i / many), at((i + 1) / many)
        parts.append(((p - v(0, 0, 0.018), q - v(0, 0, 0.018), q + v(0, 0, 0.018), p + v(0, 0, 0.018)), BLACK * 2))
        if bulbm is None:
            w = (q - p) * 0.40
            m = (p + q) / 2
            parts.append(((m - w, m - v(0, 0, size) + v(0, 0.03 * math.sin(i * 2.0), 0), m + w), (RED, CREAM, GOLD, BLUE)[i % 4]))
    facets(parts, mat)
    if bulbm is not None:
        bulbs([at((i + 0.5) / many) - v(0, 0, 0.09) for i in range(many)], 0.085, bulbm)


def build(DATA):
    paintm, cloth, woodm, steel = material("Paint", 0.75), material("Canvas", 0.95), material("Wood", 0.8), material("Steel", 0.42, 0.45)
    glow, lampglow = material("GoldLight", 0.5, glow=(1.0, 0.58, 0.16)), material("FarLamp", 0.6, glow=(0.72, 0.56, 0.34))
    far, girder, fanm, beamm, rope = material("Far", 0.95), material("FarSteel", 0.7, 0.2), material("Fan", 0.95), material("Ray", 0.95), material("Rope", 0.9)
    s, p = DATA["solids"], DATA["platforms"]
    mats = (paintm, steel, glow, woodm)
    half = lambda q: ((q["left"] + q["right"]) / 2 * S, (q["right"] - q["left"]) / 2 * S)

    # --- The three drums, and the one that hangs in the middle ---
    def side(top, a, b, c):
        def rings(k):
            dark = lambda z: max(0.24, 1.0 + (z - top) * 0.062)
            out = [(top - 0.95, top, RED_D * 1.15), (top - 3.35, top - 0.95, diamonds(a, b)), (top - 3.60, top - 3.35, GOLD)]
            z, tone = top - 3.60, c if (k // 2) % 2 else CREAM
            return out + [(FLOOR, z, lambda at, q, z0, z1: [((at(q, z0), at(q + 1, z0), at(q + 1, z1), at(q, z1)), [tone * dark(z0)] * 2 + [tone * dark(z1)] * 2)])]
        return rings
    m, w = half(s[0])
    tub(m, w, 2.05, 0.0, FLOOR, mats, side(0.0, BLUE, CREAM, RED))
    star(lambda a, b: v(a, 0.10 + b * 0.42, HAIR * 2), 2.0, GOLD, paintm)
    for k in (-1, 1):
        star(lambda a, b: v(4.3 * k + a, 0.10 + b * 0.42, HAIR * 2), 0.85, CREAM, paintm)
    for i in (1, 2):
        m, w = half(s[i])
        t = s[i]["top"] * S
        tub(m, w, 1.55, t, FLOOR, mats, side(t, RED, CREAM, BLUE), i)
        star(lambda a, b: v(m + a, 0.05 + b * 0.45, t + HAIR * 2), 1.0, GOLD, paintm)
    m, w = half(s[3])
    t, f = s[3]["top"] * S, s[3]["bottom"] * S
    tub(m, w, 1.15, t, f, mats, lambda k: [(f, f + 0.35, GOLD), (f + 0.35, t - 0.95, RED), (t - 0.95, t, RED if k % 4 < 2 else CREAM)], 3)
    facets([((v(m, 0, f - 0.5), v(m + w * math.cos(b), 1.15 * math.sin(b), f), v(m + w * math.cos(a), 1.15 * math.sin(a), f)), RED_D if i % 2 else GOLD_D) for i in range(28) for a, b in ((2 * math.pi * i / 28, 2 * math.pi * (i + 1) / 28),)], paintm)
    for k in (-1, 1):
        beam((m + k * 2.05, 0.75, t - 0.1), (m + k * 2.05, 0.75, 27.4), 0.055, GOLD_D, steel)
        solid(ball((m + k * 2.05, 0.75, t + 0.10), 0.13), (m + k * 2.05 - 0.2, 0.5, t - 0.1), (m + k * 2.05 + 0.2, 1.0, t + 0.3), 0.04, GOLD, steel)

    # --- What swings, and the car on the wire ---
    for i in (0, 1):
        _, w = half(p[i])
        with platform(i):
            for k in range(5):
                block((-w + 0.12, -0.62 + 0.25 * k, -0.10), (w - 0.12, -0.62 + 0.25 * k + 0.235, 0.0), WOOD * (0.95 + 0.07 * (k % 3)), woodm, 0.015)
            for k in (-1, 1):
                block((k * (w - 0.13) - 0.13, -0.66, -0.13), (k * (w - 0.13) + 0.13, 0.68, 0.01), RED, paintm, 0.03)
                block((k * (w - 0.42) - 0.05, -0.64, -0.115), (k * (w - 0.42) + 0.05, 0.66, 0.006), GOLD, paintm, 0.01)
                solid(ball((k * (w - 0.15), 0.6, 0.06), 0.10), (k * (w - 0.15) - 0.15, 0.45, -0.1), (k * (w - 0.15) + 0.15, 0.75, 0.2), 0.03, GOLD, steel)
    _, w = half(p[4])
    wire = p[4]["y"] * S + 2.45
    with platform(4):
        block((-w, -0.72, -0.16), (w, 0.95, 0.0), BLUE, paintm, 0.04)
        block((-w + 0.05, -0.75, -0.11), (w - 0.05, -0.70, -0.05), GOLD, paintm, 0)
        star(lambda a, b: v(a, 0.1 + b * 0.5, HAIR * 2), 0.9, GOLD, paintm)
        bulbs([(-w + 0.2 + (2 * w - 0.4) * i / 8, -0.72, -0.24) for i in range(9)], 0.065, glow)
        for k in (-1, 1):
            beam((k * 1.25, 0.9, -0.05), (k * 0.85, 0.9, 2.45), 0.07, GOLD_D, steel)
            solid(disc((k * 0.85, 0.9, 2.60), 0.24, 0.07, rot(90, 0, 0), 0.03), (k * 0.85 - 0.35, 0.7, 2.25), (k * 0.85 + 0.35, 1.1, 2.95), 0.04, RED, paintm)
        beam((-0.95, 0.9, 2.2), (0.95, 0.9, 2.2), 0.09, GOLD, steel)
    beam((-21.5, 0.9, wire - 0.08), (21.5, 0.9, wire - 0.08), 0.045, STEEL_, steel)

    # --- The diving boards: two striped poles each, with a ladder between them ---
    for i in (2, 3):
        m, w = half(p[i])
        z, foot = p[i]["y"] * S, s[1]["top"] * S
        for k in range(5):
            block((m - w, -0.66 + 0.33 * k, z - 0.13), (m + w, -0.66 + 0.33 * k + 0.315, z), WOOD * (0.95 + 0.08 * (k * 3 % 4)), woodm, 0.015)
        for x in (m - w + 0.1, m + w - 0.1):
            block((x - 0.1, -0.69, z - 0.15), (x + 0.1, 1.01, z + 0.008), RED, paintm, 0.02)
        for x in (m - 0.72, m + 0.72):
            pole(x, 1.16, foot - 0.1, z + 1.55, 0.11, RED, CREAM, paintm, 0.7)
            solid(ball((x, 1.16, z + 2.05), 0.19), (x - 0.3, 0.9, z + 1.75), (x + 0.3, 1.45, z + 2.35), 0.05, GOLD, steel)
        for k in range(int((z - foot) / 0.42)):
            beam((m - 0.72, 1.16, foot + 0.35 + k * 0.42), (m + 0.72, 1.16, foot + 0.35 + k * 0.42), 0.055, CREAM_D, paintm)
        for k in (-1, 1):
            beam((m + k * 0.72, 1.1, z - 1.5), (m + k * (w - 0.3), 0.75, z - 0.12), 0.08, GOLD_D, steel)

    # --- The tent ---
    n, rx, ry, cy, wall, peak = 72, 44.0, 17.5, 2.0, 13.0, 35.0
    at = lambda q, z, k=1.0, out=0.0: v((rx * k + out) * math.cos(math.pi * q / n), cy + (ry * k + out) * math.sin(math.pi * q / n), z)
    parts = []
    for q in range(n):
        # Darker and a little bluer than what is in front, so that the targets, which have the same colors, stand out.
        tone = (RED * 0.56 if q % 2 else CREAM * 0.40) * v(0.92, 0.86, 1.06)
        fold = 0.35 * (q % 2)
        for z0, z1, a, b in ((FLOOR, -2.0, 0.16, 0.44), (-2.0, 6.0, 0.44, 0.88), (6.0, wall, 0.88, 0.80)):
            parts.append(((at(q + 1, z0, 1, fold), at(q, z0, 1, fold), at(q, z1, 1, fold), at(q + 1, z1, 1, fold)), [tone * a] * 2 + [tone * b] * 2))
        for j in range(8):
            # The roof hangs through a little between the wall and the top.
            k0, k1 = 1 - j / 8 * 0.97, 1 - (j + 1) / 8 * 0.97
            z = lambda k: peak - (peak - wall) * k ** 0.80 - 1.3 * math.sin(math.pi * k)
            parts.append(((at(q + 1, z(k0), k0), at(q, z(k0), k0), at(q, z(k1), k1), at(q + 1, z(k1), k1)), [tone * (1.0 - 0.55 * j / 8)] * 2 + [tone * (1.0 - 0.55 * (j + 1) / 8)] * 2))
        # The valance where the two meet.
        parts.append(((at(q, wall + 0.1, 0.985), at(q + 1, wall + 0.1, 0.985), at(q + 1, wall - 0.9, 0.985), at(q + 0.5, wall - 1.6, 0.985), at(q, wall - 0.9, 0.985)), (GOLD if q % 2 else BLUE) * 0.55))
    facets(parts, cloth)
    for k in (-1, 1):
        pole(21.5 * k, 4.2, FLOOR, 36.0, 0.42, RED * 0.9, CREAM * 0.9, paintm, 2.4)
        block((21.5 * k - 0.7, 3.5, FLOOR), (21.5 * k + 0.7, 4.9, FLOOR + 1.0), BLACK * 2, girder, 0.05)
    for a, b, sag in (((-21.5, 4.2, 23.0), (21.5, 4.2, 23.0), 3.4), ((-21.5, 4.2, 14.5), (-40, 9.0, 17.0), 1.5), ((40, 9.0, 17.0), (21.5, 4.2, 14.5), 1.5)):
        garland(a, b, sag, 44 if abs(a[0] - b[0]) > 30 else 20, paintm, None, 0.62)
    for a, b, sag in (((-21.5, 4.2, 20.0), (0.0, 13.5, 21.5), 3.0), ((0.0, 13.5, 21.5), (21.5, 4.2, 20.0), 3.0), ((-30, 12.0, 12.0), (0, 17.5, 13.0), 2.0), ((0, 17.5, 13.0), (30, 12.0, 12.0), 2.0)):
        garland(a, b, sag, 30, girder, glow)

    # --- The sand, the ring, and the people ---
    sheet([(-60, -12, FLOOR), (60, -12, FLOOR), (60, 30, FLOOR), (-60, 30, FLOOR)], SAND * 0.42, far)
    parts = []
    for q in range(64):
        a, b = 2 * math.pi * q / 64, 2 * math.pi * (q + 1) / 64
        ring_ = lambda t, k, z: v(24 * k * math.cos(t), 1.0 + 7.4 * k * math.sin(t), FLOOR + z)
        tone = (RED if q % 2 else CREAM) * 0.75
        parts += [((ring_(a, 0.97, 0), ring_(b, 0.97, 0), ring_(b, 0.97, 0.8), ring_(a, 0.97, 0.8))[::-1], tone), ((ring_(a, 0.97, 0.8), ring_(b, 0.97, 0.8), ring_(b, 1.03, 0.8), ring_(a, 1.03, 0.8))[::-1], GOLD_D)]
        parts.append(((v(0, 1.0, FLOOR + 0.01), ring_(a, 0.97, 0.01), ring_(b, 0.97, 0.01)), SAND * 0.72))
    facets(parts, paintm)
    for block_ in DATA["look"]["audience"]["blocks"]:
        for i in range(block_["rows"]):
            y, z, wide, gap = block_["behind"] + i * block_["deeper"], block_["high"] + i * block_["higher"], block_["wide"] + i * block_["wider"], block_["gap"]
            for a, b in ((-wide - 1.0, -gap + 0.35), (gap - 0.35, wide + 1.0)):
                block((a, y - block_["deeper"] / 2, FLOOR), (b, y + block_["deeper"] / 2, z), RED_D * 0.42, far, 0)
                block((a, y - block_["deeper"] / 2 - 0.02, z - 0.07), (b, y - block_["deeper"] / 2 + 0.03, z), GOLD_D * 0.45, far, 0)
    for i, (kind, pose, fur) in enumerate([("dog", "cheer", "#9a7048"), ("rabbit", "cheer", "#b9a79a"), ("bear", "clap", "#5f4434"), ("pig", "point", "#cf8a94"), ("bird", "clap", "#c9c2b4"), ("cat", "fist", "#b07c46")]):
        fan(i, kind, pose, hexc(fur), fanm)

    # --- Where the artists come in, with his name over it ---
    y = 14.6
    for k in (-1, 1):
        for i in range(7):
            a = k * (0.15 + 0.46 * i)
            block((min(a, a + k * 0.42), y + 0.06 * (i % 2), FLOOR + 2), (max(a, a + k * 0.42), y + 0.3 + 0.06 * (i % 2), 1.0), RED * (0.62 if i % 2 else 0.48), cloth, 0.05)
        pole(3.75 * k, y - 0.3, FLOOR, 2.2, 0.26, GOLD, RED, paintm, 1.4)
    block((-6.6, y - 0.5, 1.3), (6.6, y - 0.1, 4.7), BLUE_D, paintm, 0.06)
    block((-6.4, y - 0.56, 1.5), (6.4, y - 0.48, 4.5), RED * 0.85, paintm, 0.03)
    words("MAGNUS", (0, y - 0.62, 2.72), 1.50, GOLD, glow, 0.08, 0.05, 1.14)
    words("THE GREAT", (0, y - 0.60, 4.02), 0.46, CREAM, paintm, 0.05, 0.02, 1.2)
    edge = [(-6.5 + 13.0 * i / 20, z) for i in range(21) for z in (1.4, 4.6)] + [(x, 1.4 + 3.2 * i / 5) for i in range(1, 5) for x in (-6.5, 6.5)]
    bulbs([(x, y - 0.62, z) for x, z in edge], 0.11, glow)
    star(lambda a, b: v(a, y - 0.55, 5.85 + b), 1.25, GOLD, paintm)
    for k in (-1, 1):
        star(lambda a, b: v(8.4 * k + a, y - 0.4, 3.1 + b), 0.95, GOLD, paintm)

    # --- What hangs up there ---
    truss((-12.5, 0.6, 24.3), (12.5, 0.6, 24.3), 0.5, girder, GOLD_D * 0.8)
    truss((-26, 9.0, 19.4), (26, 9.0, 19.4), 0.6, girder, BLACK * 3)
    for x in (-12.0, 12.0):
        beam((x, 0.6, 24.5), (x * 0.7, 2.0, 36), 0.05, BLACK * 2, girder)
    for x in (-22, -8, 8, 22):
        beam((x, 9.0, 19.7), (x * 0.9, 9.0, 34), 0.05, BLACK * 2, girder)
    warm, cold, rose = v(1.0, 0.82, 0.52), v(0.55, 0.70, 1.0), v(1.0, 0.45, 0.42)
    for i, (x, to, tint) in enumerate(((-19, (-15.1, 1.6, 3.0), warm), (-11, (-4.0, 1.6, 0.0), warm), (11, (4.0, 1.6, 0.0), warm), (19, (15.1, 1.6, 3.0), warm), (-4.5, (-9.0, 11.0, -6.0), cold), (4.5, (9.0, 11.0, -6.0), cold))):
        lamp(x, 9.0, 19.0, (0, 0), girder, lampglow, CREAM)
        ray((x, 9.0, 18.4), to, 0.18, 1.9, tint, 0.0 if i < 4 else 1.0 + i * 0.6, beamm)
    for k in (-1, 1):
        # Hoops for those who fly.
        c = v(11.2 * k, 6.5, 15.2)
        solid(ring(c, 0.95, 0.07, rot(90, 0, 0)), c - v(1.2, 0.3, 1.2), c + v(1.2, 0.3, 1.2), 0.05, GOLD, steel)
        beam(c + v(0, 0, 0.95), c + v(0, 0, 9), 0.035, CREAM_D, girder)
