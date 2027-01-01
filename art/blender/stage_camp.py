"""Boot Camp, a course for Break the Targets: the yard where Marshal Talon drills his recruits. A trench with a lift in it,
a climbing wall, containers, and decks on posts. Behind it tents, a flag, a fence and the hills."""
from scenery import *

EARTH, EARTH_D, EARTH_L, SAND, GRASS, GRASS_D = hexc("#7a5638"), hexc("#4a3222"), hexc("#a07a50"), hexc("#c9a873"), hexc("#7c9440"), hexc("#4f6a30")
WOOD, WOOD_D, WOOD_L = hexc("#a87743"), hexc("#5d3f26"), hexc("#cf9f63")
OLIVE, OLIVE_D, KHAKI, STEEL_, STEEL_D = hexc("#6b7442"), hexc("#444b2b"), hexc("#b3a06a"), hexc("#8b929a"), hexc("#4a505a")
RED, WHITE, YELLOW, BLACK, NAVY, GOLD = hexc("#b8382c"), hexc("#efe9da"), hexc("#eab02e"), hexc("#26262a"), hexc("#2c3f63"), hexc("#e9b949")
DEEP = 4.4


def soil(seed):
    """Earth in layers with stones in it, and grass hanging over the top."""
    def c(p, n):
        big, fine = lumps(p * v(0.5, 0.5, 1.6), seed), lumps(p * 5.0, seed + 1)
        out = mix(np.tile(EARTH, (len(p), 1)), EARTH_D, ramp(-p[:, 2], 0.2, 3.5) * 0.7)
        out = mix(out, EARTH_L, ramp(np.sin(p[:, 2] * 5.2 + 3.5 * big), 0.5, 0.9) * 0.45)
        crack, who = stones(p * 1.9, seed + 2)
        out = mix(out, hexc("#9a8f80") * 0.9, (who > 0.80) * ramp(crack, 0.10, 0.18))
        out = mix(out, out * 0.8, ramp(fine, 0.5, 0.8))
        hang = ramp(p[:, 2], -0.34 - 0.30 * lumps(p * v(4.0, 4.0, 0.2), seed + 5), -0.10)
        return mix(out, mix(np.tile(GRASS, (len(p), 1)), GRASS_D, ramp(lumps(p * 3.0, seed + 6), 0.3, 0.7)), np.clip(hang + ramp(n[:, 2], 0.6, 0.9) * (p[:, 2] > -0.3), 0, 1))
    return c


def planks(x0, x1, y0, y1, top, thick, mat, tone=WOOD, along=False, seed=0):
    """A deck of boards, its top at top."""
    r = np.random.default_rng(seed + int(x0 * 7 + 400))
    many = max(int((y1 - y0 if along else x1 - x0) / 0.26), 2)
    for i in range(many):
        t = tone * r.uniform(0.82, 1.12)
        if along:
            a, b = y0 + (y1 - y0) * i / many, y0 + (y1 - y0) * (i + 1) / many
            block((x0 + r.uniform(0, 0.03), a + 0.008, top - thick), (x1 - r.uniform(0, 0.03), b - 0.008, top), t, mat, 0.012)
        else:
            a, b = x0 + (x1 - x0) * i / many, x0 + (x1 - x0) * (i + 1) / many
            block((a + 0.008, y0 + r.uniform(0, 0.05), top - thick), (b - 0.008, y1 - r.uniform(0, 0.05), top), t, mat, 0.012)


def deck(l, r_, z, mat, rope, foot=0.0, brace=True):
    """Boards on four posts that stand behind the way of play and a little in front of it."""
    planks(l, r_, -0.72, 1.05, z, 0.09, mat)
    for y in (-0.60, 0.92):
        block((l + 0.02, y - 0.06, z - 0.22), (r_ - 0.02, y + 0.06, z - 0.085), WOOD_D, mat, 0.015)
    for x in (l + 0.16, r_ - 0.16):
        beam((x, 0.92, foot - 0.3), (x, 0.92, z - 0.05), 0.17, WOOD * 0.8, mat, 0.03)
        beam((x, 1.9, foot - 0.3), (x, 1.02, z - 0.2), 0.12, WOOD_D, mat, 0.02)
        for k in (0.10, 0.20):
            solid(disc((x, 0.92, z - 0.22 - k), 0.115, 0.03, None, 0.02), (x - 0.2, 0.7, z - 0.52), (x + 0.2, 1.14, z - 0.2), 0.03, KHAKI, rope)
    if brace and z - foot > 1.4:
        for a, b in ((l + 0.16, r_ - 0.16), (r_ - 0.16, l + 0.16)):
            beam((a, 0.99, foot + 0.15), (b, 0.99, min(z - 0.3, foot + 2.6)), 0.085, WOOD_D * 1.15, mat, 0.01)


def tyre(x, y, z, size, mat, turn=None, tone=BLACK):
    def f(p):
        q = p - v(x, y, z)
        q = q @ turn if turn is not None else q
        ring_ = np.hypot(q[:, 0], q[:, 1])
        return np.hypot(np.maximum(np.abs(ring_ - size * 0.78) - size * 0.10, 0), np.maximum(np.abs(q[:, 2]) - size * 0.14, 0)) - size * 0.12 + 0.012 * np.sin(np.arctan2(q[:, 1], q[:, 0]) * 26)
    solid(f, (x - size * 1.1, y - size * 1.1, z - size * 1.1), (x + size * 1.1, y + size * 1.1, z + size * 1.1), 0.045, tone, mat)


def sandbags(x0, x1, y, mat, rows=3, seed=3, foot=0.0):
    r = np.random.default_rng(seed)
    for k in range(rows):
        x = x0 + 0.24 * (k % 2) + 0.1 * k
        while x < x1 - 0.1 * k:
            o = v(x + 0.24, y + r.uniform(-0.04, 0.04), foot + 0.11 + k * 0.19)
            solid(box(o, (0.25, 0.17, 0.10), rot(r.uniform(-5, 5), r.uniform(-4, 4), r.uniform(-7, 7)), 0.09), o - 0.38, o + 0.38, 0.05, KHAKI * r.uniform(0.8, 1.05), mat)
            x += 0.48


def container(x0, x1, y0, y1, z0, z1, tone, paintm, steel, text, number):
    """A shipping container: a frame with corrugated sheet in it."""
    block((x0 + 0.05, y0 + 0.06, z0 + 0.03), (x1 - 0.05, y1 - 0.05, z1 - 0.03), tone * 0.72, paintm, 0)
    n = int((x1 - x0 - 0.3) / 0.16)
    for i in range(n):
        a = x0 + 0.16 + (x1 - x0 - 0.32) * (i + 0.18) / n
        block((a, y0 + 0.015, z0 + 0.14), (a + (x1 - x0 - 0.32) / n * 0.62, y0 + 0.08, z1 - 0.14), tone, paintm, 0.012)
    for z in (z0, z1 - 0.13):
        block((x0, y0, z), (x1, y0 + 0.12, z + 0.13), tone * 1.12, paintm, 0.015)
    for x in (x0, x1 - 0.14):
        block((x, y0, z0), (x + 0.14, y0 + 0.12, z1), tone * 1.12, paintm, 0.015)
        for z in (z0, z1 - 0.15):
            block((x - 0.0, y0 - 0.012, z), (x + 0.15, y0 + 0.14, z + 0.15), STEEL_D, steel, 0.015)
    block((x0, y0, z1 - 0.06), (x1, y1, z1), tone * 1.05, paintm, 0.012)
    words(text, ((x0 + x1) / 2, y0 - 0.004, (z0 + z1) / 2 + 0.10), 0.40, WHITE * 0.94, paintm, 0.03, 0.01, 0.9)
    words(number, ((x0 + x1) / 2, y0 - 0.004, (z0 + z1) / 2 - 0.42), 0.17, WHITE * 0.8, paintm, 0.03)


def tent(x, y, wide, long_, high, tone, cloth, mat, foot=0.0):
    """A ridge tent with its door towards the camera."""
    pts = [(-wide / 2, 0.0), (-wide / 2, high * 0.42), (0.0, high), (wide / 2, high * 0.42), (wide / 2, 0.0)]
    a = [v(x + p, y, foot + q) for p, q in pts]
    b = [v(x + p, y + long_, foot + q) for p, q in pts]
    for i in range(4):
        sheet([a[i], a[i + 1], b[i + 1], b[i]] if i < 2 else [a[i], b[i], b[i + 1], a[i + 1]], tone * (0.9 if i in (0, 3) else 1.08), cloth)
        sheet([b[i], b[i + 1], a[i + 1], a[i]] if i < 2 else [a[i + 1], b[i + 1], b[i], a[i]], tone * 0.8, cloth)
    for k in (-1, 1):
        sheet([v(x + k * wide / 2, y, foot), v(x + k * wide * 0.14, y, foot), v(x + k * 0.02, y, foot + high * 0.96), v(x + k * wide / 2, y, foot + high * 0.42)][::-k], tone * 0.86, cloth)
    block((x - wide * 0.3, y + 0.5, foot), (x + wide * 0.3, y + 0.52, foot + high * 0.9), OLIVE_D * 0.35, mat, 0)
    for k in (-1, 1):
        for d in (0.1, long_ - 0.1):
            beam((x + k * wide / 2, y + d, foot + high * 0.42), (x + k * (wide / 2 + high * 0.36), y + d, foot), 0.022, KHAKI, mat)


def eagle_flag(x, y, z0, z1, mat, steel):
    """The flag of the Marshal: a golden bird on navy blue."""
    beam((x, y, z0), (x, y, z1), 0.09, WHITE * 0.85, steel, 0.02)
    solid(ball((x, y, z1 + 0.06), 0.10), (x - 0.15, y - 0.15, z1 - 0.1), (x + 0.15, y + 0.15, z1 + 0.2), 0.03, GOLD, steel)
    w, h, n = 2.5, 1.45, 14
    at = lambda s, t: v(x + 0.05 + s * w, y + 0.16 * math.sin(s * 6.0) * s, z1 - 0.1 - h + t * h - 0.18 * s * s + 0.05 * math.sin(s * 7.0))
    for i in range(n):
        for a, b in ((0, 1), (1, 0)):
            q = [at((i + a) / n, 0), at((i + b) / n, 0), at((i + b) / n, 1), at((i + a) / n, 1)]
            sheet(q, NAVY * (1.0 + 0.16 * math.cos(i / n * 6.0)), mat)
            for lo, hi in ((0.0, 0.07), (0.93, 1.0)):
                g = [at((i + a) / n, lo), at((i + b) / n, lo), at((i + b) / n, hi), at((i + a) / n, hi)]
                sheet([p - v(0, 0.012 * (1 if a == 0 else -1), 0) for p in g], GOLD * 0.95, mat)
    bird = [(0.0, 0.62), (0.10, 0.78), (0.22, 0.70), (0.55, 0.92), (1.0, 0.80), (0.62, 0.52), (0.40, 0.44), (0.24, 0.42), (0.16, 0.10), (0.0, 0.02)]
    for k in (1, -1):
        pts = [at(0.52 + k * a * 0.36, 0.14 + b * 0.72) - v(0, 0.03, 0) for a, b in bird]
        ob = poly("Bird", pts, [tuple(range(len(pts)))[::k]])
        ob.data.polygons.foreach_set("use_smooth", [False])
        paint(ob, np.tile(GOLD, (len(pts), 1)))
        put(ob, mat)


def fir(x, y, z, high, mat, seed, fade):
    r = np.random.default_rng(seed)
    block((x - high * 0.03, y - high * 0.03, z - 0.3), (x + high * 0.03, y + high * 0.03, z + high * 0.3), WOOD_D * 0.8 * (1 - fade[1]) + fade[0] * fade[1], mat, 0)
    n = 9
    verts, faces, cols = [], [], []
    for k in range(5):
        z0, z1, rad = z + high * (0.14 + 0.17 * k), z + high * min(0.42 + 0.19 * k, 1.0), high * (0.22 - 0.036 * k)
        o = len(verts)
        for i in range(n):
            t = 2 * math.pi * i / n + k
            q = rad * (1.0 if i % 2 else 0.78) * r.uniform(0.9, 1.1)
            verts.append(v(x + q * math.cos(t), y + q * math.sin(t), z0 - 0.05 * high * (i % 2)))
            cols.append(hexc("#33502c") * r.uniform(0.8, 1.0))
        verts.append(v(x, y, z1))
        cols.append(hexc("#6d8a44") * r.uniform(0.9, 1.1))
        faces += [(o + i, o + (i + 1) % n, o + n) for i in range(n)]
    ob = poly("Fir", verts, faces)
    ob.data.polygons.foreach_set("use_smooth", [False] * len(faces))
    paint(ob, np.array(cols) * (1 - fade[1]) + fade[0] * fade[1])
    put(ob, mat)


def hills(mat):
    """Three ranges, each paler than the one before it."""
    for y, base, high, tone, seed, span in ((46, -1.0, 7.0, "#6f8a5a", 3, 70), (70, -1.0, 13.0, "#8aa08a", 8, 100), (105, -1.0, 22.0, "#a9b7b4", 15, 150)):
        xs = np.linspace(-span, span, 60)
        top = base + high * (0.25 + 0.75 * lumps(np.stack([xs * 7.0 / span, 0 * xs, 0 * xs], axis=1), seed)) * (0.55 + 0.45 * lumps(np.stack([xs * 22.0 / span, 0 * xs, 0 * xs], axis=1), seed + 1))
        verts = [v(x, y, -12) for x in xs] + [v(x, y + 3, t) for x, t in zip(xs, top)]
        n = len(xs)
        ob = poly("Hills", verts, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)])
        paint(ob, np.concatenate([np.tile(hexc(tone) * 0.92, (n, 1)), np.tile(hexc(tone) * 1.08, (n, 1))]))
        put(ob, mat)


def build(DATA):
    wood, cloth, paintm, steel = material("Wood", 0.85), material("Cloth", 0.9), material("CampPaint", 0.6), material("Steel", 0.45, 0.4)
    earth, rubber, rope = material("Earth", 0.95), material("Rubber", 0.8), material("Rope", 0.9)
    glow = material("LampGlow", 0.4, glow=(1.0, 0.62, 0.2))
    s, p = DATA["solids"], DATA["platforms"]
    at = lambda q: (q["left"] * S, q["right"] * S)
    FAR = -DATA["blast"]["bottom"] * S + 4.0

    # --- The two banks, and the ground behind them. The trench goes on a little way to the back. ---
    for k, q in enumerate(s[:2]):
        l, r_ = at(q)
        for a, b in ((l, r_),):
            m = (a + b) / 2
            solid(box((m, (NEAR + DEEP) / 2, -7.0), ((b - a) / 2, (DEEP - NEAR) / 2, 7.0), None, 0.05), (a - 0.1, NEAR - 0.1, -12.5), (b + 0.1, DEEP + 0.1, 0.1), 0.13, soil(30 + 9 * k), earth)
        r = np.random.default_rng(5 + k)
        for _ in range(90):
            # Tufts along the edge, and a few on the yard.
            x, y = r.uniform(l + 0.1, r_ - 0.1), NEAR + 0.03 + abs(r.normal()) * 0.10 if r.random() < 0.6 else r.uniform(0.9, DEEP)
            for j in range(4):
                lean, h = r.uniform(-0.12, 0.12), r.uniform(0.07, 0.16)
                sheet([(x + j * 0.03 - 0.018, y, -0.01), (x + j * 0.03 + 0.018, y, -0.01), (x + j * 0.03 + lean + 0.004, y, h), (x + j * 0.03 + lean - 0.004, y, h)], mix(GRASS[None], hexc("#b9b55a"), np.array([r.random() * 0.6]))[0], cloth)
        # A worn path where everybody runs.
        solid(box((m, 0.0, -0.06), ((r_ - l) / 2 - 0.25, 0.50, 0.066), None, 0.05), (l + 0.1, -0.7, -0.14), (r_ - 0.1, 0.7, 0.05), 0.07, lambda p_, n: mix(np.tile(SAND * 0.82, (len(p_), 1)), EARTH_L * 0.8, lumps(p_ * 2.4, 3)), earth)
        # Logs hold the bank up where the trench is.
        x = r_ if k == 0 else l
        w = -1 if k == 0 else 1
        for y in np.arange(NEAR + 0.14, DEEP, 0.34):
            solid(cap((x + w * 0.13, y, -4.5), (x + w * 0.13, y, -0.10 + 0.05 * math.sin(y * 9)), 0.13), (x + w * 0.13 - 0.2, y - 0.2, -4.7), (x + w * 0.13 + 0.2, y + 0.2, 0.1), 0.07, lambda p_, n: mix(np.tile(WOOD, (len(p_), 1)), WOOD_D, lumps(p_ * v(6, 6, 0.8), 2)), wood)
    # Behind: the same yard goes on, and the back of the trench.
    sheet([(-60, DEEP - 0.1, -0.03), (60, DEEP - 0.1, -0.03), (90, 46, -0.9), (-90, 46, -0.9)], GRASS * 1.02, earth, (40, 20))
    block((-5.2, DEEP - 0.2, -14), (3.2, DEEP + 0.3, -0.02), EARTH_D * 0.85, earth, 0.02)
    for x in np.arange(-4.4, 2.5, 0.36):
        solid(cap((x, DEEP - 0.26, -6), (x, DEEP - 0.26, 0.05), 0.15), (x - 0.2, DEEP - 0.5, -6.2), (x + 0.2, DEEP, 0.25), 0.09, WOOD * 0.55, wood)
    # Muddy water at the bottom, deep below.
    block((-4.6, NEAR, -12), (2.6, DEEP, -7.2), hexc("#6a5a40"), steel, 0)
    for k in (-1, 1):
        # What lies past the yard, left and right, as far as the picture goes. It stands well back: nobody can stand there.
        a, b = (-36.0, s[0]["left"] * S) if k < 0 else (s[1]["right"] * S, 36.0)
        wall = soil(60 + k)
        solid(box(((a + b) / 2, 4.1, -7.04), ((b - a) / 2, 1.3, 7.0), None, 0.05), (a - 0.1, 2.7, -12.5), (b + 0.1, 5.5, 0.1), 0.17, lambda p_, n: wall(p_, n) * 0.62, earth)

    # --- The climbing wall ---
    l, r_ = at(s[2])
    t = s[2]["top"] * S
    planks(l, r_, NEAR + 0.12, 1.30, t, 0.14, wood, WOOD_L)
    n = 7
    for i in range(n):
        a = NEAR + 0.14 + (1.30 - NEAR - 0.16) * i / n
        block((l + 0.02, a, 0), (r_ - 0.02, a + (1.30 - NEAR - 0.16) / n - 0.015, t - 0.12), WOOD * (0.86 + 0.07 * (i * 5 % 4)), wood, 0.012)
    for i in range(6):
        block((l + 0.04 + i * (r_ - l - 0.08) / 6, NEAR + 0.08, 0.0), (l + 0.02 + (i + 1) * (r_ - l - 0.08) / 6, NEAR + 0.15, t - 0.13), WOOD * (0.9 + 0.08 * (i * 3 % 4)), wood, 0.01)
    for z in (0.35, t - 0.5):
        block((l + 0.02, NEAR + 0.045, z), (r_ - 0.02, NEAR + 0.10, z + 0.16), WOOD_D, wood, 0.01)
    words("1", ((l + r_) / 2, NEAR + 0.07, t * 0.50), 0.72, WHITE * 0.95, paintm, 0.03, 0.02)
    for x in (l + 0.5, r_ - 0.5):
        solid(path([(x, NEAR + 0.02, t + 0.01), (x, NEAR - 0.03, t - 0.3), (x + 0.03, NEAR - 0.02, 0.35)], [0.035] * 3), (x - 0.15, NEAR - 0.15, 0.2), (x + 0.15, NEAR + 0.15, t + 0.1), 0.025, KHAKI, rope)

    # --- The containers ---
    l, r_ = at(s[3])
    t = s[3]["top"] * S
    container(l, r_, NEAR, 1.5, 0.0, t / 2, OLIVE, paintm, steel, "CAMP TALON", "NO. 07")
    container(l, r_, NEAR, 1.5, t / 2, t, RED * 0.92, paintm, steel, "KEEP OUT", "THIS MEANS YOU")

    # --- Decks ---
    for i in (0, 1, 2, 3, 5):
        l, r_ = at(p[i])
        deck(l, r_, p[i]["y"] * S, wood, rope, 0.0 if i != 5 else 0.0)
    # A roof over the highest one, and a net to climb it.
    l, r_ = at(p[5])
    z = p[5]["y"] * S
    for x in (l + 0.16, r_ - 0.16):
        beam((x, 0.92, z), (x, 0.92, z + 3.5), 0.12, WOOD * 0.8, wood, 0.02)
    for i in range(7):
        a = l - 0.15 + i * (r_ - l + 0.3) / 7
        block((a, 0.55, z + 3.45 + 0.02 * (i % 2)), (a + (r_ - l + 0.3) / 7 + 0.02, 2.2, z + 3.53 + 0.02 * (i % 2)), OLIVE * (0.9 + 0.1 * (i % 2)), paintm, 0.01)
    for i in range(7):
        x = l + 0.32 + i * (r_ - l - 0.64) / 6
        beam((x, 1.0, z - 0.2), (x, 1.15, z - 5.2), 0.03, KHAKI, rope)
    for k in range(15):
        beam((l + 0.32, 1.0 + 0.01 * k, z - 0.4 - k * 0.33), (r_ - 0.32, 1.0 + 0.01 * k, z - 0.4 - k * 0.33), 0.03, KHAKI, rope)
    for i, text in ((0, "2"), (2, "3"), (3, "4")):
        l, r_ = at(p[i])
        z = p[i]["y"] * S
        block((l + 0.1, -0.80, z - 0.34), (l + 0.56, -0.74, z + 0.0 - 0.02), YELLOW, paintm, 0.01)
        words(text, (l + 0.33, -0.81, z - 0.18), 0.22, BLACK, paintm, 0.02, 0.006)

    # --- The lift: a steel plate that climbs a mast out of the trench ---
    l, r_ = at(p[4])
    m = (l + r_) / 2
    high = (p[4]["y"] + max(q[1] for q in p[4]["route"])) * S + 1.1
    for a in (-0.26, 0.26):
        for y in (1.25, 1.75):
            beam((m + a, y, -8), (m + a, y, high), 0.07, YELLOW * 0.85, steel)
    for i in range(int((high + 6) / 0.5)):
        z = -6 + i * 0.5
        w = 0.26 if i % 2 else -0.26
        beam((m - w, 1.25, z), (m + w, 1.25, z + 0.5), 0.035, YELLOW * 0.65, steel)
        beam((m - 0.26, 1.25, z), (m + 0.26, 1.25, z), 0.04, YELLOW * 0.7, steel)
    block((m - 0.42, 1.1, high), (m + 0.42, 1.9, high + 0.22), STEEL_D, steel, 0.03)
    solid(ball((m, 1.5, high + 0.3), 0.10), (m - 0.2, 1.3, high + 0.1), (m + 0.2, 1.7, high + 0.5), 0.03, hexc("#ffb454"), glow)
    with platform(4):
        w = (r_ - l) / 2
        block((-w, -0.75, -0.13), (w, 1.05, 0), STEEL_, steel, 0.02)
        for x in np.arange(-w + 0.2, w - 0.1, 0.24):
            for y in np.arange(-0.6, 1.0, 0.24):
                block((x - 0.05, y - 0.014, -0.004), (x + 0.05, y + 0.014, 0.006), STEEL_ * 1.15, steel, 0)
        for i in range(10):
            a = -w + 2 * w * i / 10
            block((a, -0.765, -0.135), (a + 2 * w / 10, -0.745, -0.005), YELLOW if i % 2 else BLACK, paintm, 0)
        block((-0.5, 0.95, -0.5), (0.5, 1.2, 0.9), STEEL_D, steel, 0.03)
        for k in (-1, 1):
            beam((k * 0.45, 1.1, -0.45), (k * (w - 0.15), 0.9, -0.12), 0.07, STEEL_D, steel)

    # --- The yard behind ---
    for x, y, tone in ((-15.5, 9.5, OLIVE), (-10.6, 10.2, OLIVE * 0.92), (8.2, 10.0, OLIVE), (13.0, 9.4, KHAKI * 0.85), (17.9, 10.4, OLIVE * 0.95)):
        tent(x, y, 3.5, 4.6, 2.7, tone, cloth, earth, -0.15)
    eagle_flag(-5.2, 7.6, -0.2, 8.6, cloth, steel)
    sandbags(-14.2, -11.8, 2.7, cloth, 3, 3)
    sandbags(4.0, 6.4, 3.0, cloth, 3, 8)
    sandbags(13.8, 15.6, 3.2, cloth, 2, 9)
    for i, x in enumerate((-8.0, -7.3, -6.6)):
        tyre(x, 2.6 + 0.3 * (i % 2), 0.14, 0.42, rubber)
    for k in range(3):
        tyre(16.9, 2.5, 0.14 + 0.25 * k, 0.44, rubber, None, (BLACK, WHITE * 0.7, BLACK)[k])
    for x, y in ((-19.2, 3.0), (-18.6, 3.5)):
        block((x - 0.34, y - 0.34, 0), (x + 0.34, y + 0.34, 0.62), WOOD * 0.9, wood, 0.02)
        for z in (0.06, 0.48):
            block((x - 0.36, y - 0.36, z), (x + 0.36, y + 0.36, z + 0.09), WOOD_D, wood, 0.01)
    # A watch tower with a lamp.
    for x in (-21.0, -19.0):
        for y in (8.0, 10.0):
            beam((x, y, -0.3), (x * 0.985 - 0.3, y, 6.4), 0.18, WOOD * 0.75, wood)
    for z in (1.8, 3.8):
        beam((-21.0, 8.0, z), (-19.1, 8.0, z + 1.9), 0.09, WOOD_D, wood)
        beam((-19.0, 8.0, z), (-21.1, 8.0, z + 1.9), 0.09, WOOD_D, wood)
    planks(-21.5, -18.5, 7.6, 10.4, 6.5, 0.14, wood)
    for z in (6.95, 7.35):
        block((-21.5, 7.6, z), (-18.5, 7.68, z + 0.12), WOOD * 0.9, wood, 0.01)
    for x in (-21.4, -18.6):
        beam((x, 7.7, 6.4), (x, 7.7, 8.6), 0.11, WOOD * 0.8, wood)
    sheet([(-22.0, 7.2, 8.4), (-18.0, 7.2, 8.4), (-20.0, 9.0, 9.8), (-20.0, 9.0, 9.8)], OLIVE_D * 1.3, cloth)
    solid(disc((-20.0, 7.45, 7.75), 0.34, 0.10, rot(90, 0, 0), 0.04), (-20.5, 7.0, 7.2), (-19.5, 7.9, 8.3), 0.05, WHITE, glow)
    # The fence, and the woods.
    for x in np.arange(-44, 45, 2.2):
        beam((x, 17.0, -0.5), (x, 17.0, 2.0), 0.09, WOOD_D * 1.2, wood)
    for z in (0.5, 1.1, 1.7):
        beam((-45, 16.94, z), (45, 16.94, z), 0.03, STEEL_ * 0.8, steel)
    with part("StageFar"):
        r = np.random.default_rng(21)
        haze = hexc("#c9c4a8")
        for y, many, span, big in ((21, 34, 44, 4.6), (28, 40, 56, 5.8), (37, 44, 72, 7.0)):
            for i in range(many):
                fir(-span + 2 * span * (i + r.uniform(0.1, 0.9)) / many, y + r.uniform(-2, 2), -0.6, big * r.uniform(0.75, 1.2), earth, int(r.integers(9999)), (haze, (y - 16) / 60))
        hills(earth)
