"""Clockwork, a course for Break the Targets: the inside of a clock tower at night, cut open on the side of the camera. The
wheels are pieces of their own, TurnA and so on, and the hands of the clock are as well. What they turn round and how fast is
in data/stages/clock.json, and view/stage_view.gd turns them."""
from scenery import *
from stage_arena import ray
from stage_circus import facets

STONE, STONE_D, STONE_L = hexc("#8a8794"), hexc("#4d4a5c"), hexc("#aeaab4")
BRICK, BRICK_D = hexc("#6b4a48"), hexc("#3f2c34")
OAK, OAK_D, OAK_L = hexc("#9a6a3c"), hexc("#56361f"), hexc("#c08d54")
BRASS, BRASS_D, IRON, IRON_L, COPPER = hexc("#d9a23c"), hexc("#7d5820"), hexc("#3b3a44"), hexc("#6a6976"), hexc("#b5683a")
CREAM, NIGHT = hexc("#f2e4c0"), hexc("#1c2036")
BACK, DEEP = 4.6, 5.2


def boxes(parts, mat):
    """Many plain boxes in one: [(lo, hi, color)]. Only what can be seen from the front, the sides, and from above and below."""
    out = []
    for lo, hi, c in parts:
        a, b = v(*lo), v(*hi)
        q = lambda x, y, z: v((a, b)[x][0], (a, b)[y][1], (a, b)[z][2])
        out += [((q(0, 0, 0), q(1, 0, 0), q(1, 0, 1), q(0, 0, 1)), c), ((q(0, 1, 0), q(0, 0, 0), q(0, 0, 1), q(0, 1, 1)), c * 0.94),
                ((q(1, 0, 0), q(1, 1, 0), q(1, 1, 1), q(1, 0, 1)), c * 0.94), ((q(0, 0, 1), q(1, 0, 1), q(1, 1, 1), q(0, 1, 1)), c * 1.04), ((q(0, 1, 0), q(1, 1, 0), q(1, 0, 0), q(0, 0, 0)), c * 0.8)]
    facets(out, mat)


def courses(x0, x1, z0, z1, y0, y1, mat, seed, wide=1.35, high=0.72):
    """Big cut stones in rows, every one a little different, with worn edges towards the camera."""
    r = np.random.default_rng(seed)
    many = max(1, round((z1 - z0) / high))
    for j in range(many):
        lo, hi = z0 + (z1 - z0) * j / many, z0 + (z1 - z0) * (j + 1) / many
        cuts = [x0]
        while cuts[-1] < x1 - wide * 0.8:
            cuts.append(min(cuts[-1] + wide * (r.uniform(0.75, 1.25) if len(cuts) > 1 else (1.0 if j % 2 else 0.55)), x1))
        cuts[-1] = x1
        if len(cuts) < 2:
            cuts = [x0, x1]
        for a, b in zip(cuts, cuts[1:]):
            tone = mix(STONE[None], (STONE_L if r.random() < 0.4 else STONE_D)[None], np.array([r.uniform(0, 0.55)]))[0]
            block((a + 0.012, y0 + r.uniform(0, 0.035), lo + 0.012), (b - 0.012, y1, hi - 0.012), tone, mat, 0.035)


def wheel(name, cx, cz, y, r, teeth, thick, tone, mat, spokes=5, phase=0.0, dark=None):
    """A toothed wheel that turns by itself. phase: the angle at which one of its teeth points."""
    dark = tone * 0.55 if dark is None else dark
    tip, root, inner = r + 0.13, r - 0.13, r * 0.78
    each = 2 * math.pi / teeth
    at = lambda q, t, yy: v(cx + q * math.cos(t), yy, cz + q * math.sin(t))
    parts = []
    y0, y1 = y - thick / 2, y + thick / 2
    for i in range(teeth):
        m = phase + each * i
        prof = [(root, m - each * 0.5), (root, m - each * 0.30), (tip, m - each * 0.16), (tip, m + each * 0.16), (root, m + each * 0.30), (root, m + each * 0.5)]
        for (ra, ta), (rb, tb) in zip(prof, prof[1:]):
            parts.append(((at(ra, ta, y0), at(rb, tb, y0), at(inner, tb, y0), at(inner, ta, y0))[::-1], tone))
            parts.append(((at(ra, ta, y0), at(ra, ta, y1), at(rb, tb, y1), at(rb, tb, y0)), tone * 0.72))
            parts.append(((at(inner, ta, y0), at(inner, tb, y0), at(inner, tb, y1), at(inner, ta, y1)), dark))
    with part(name):
        facets(parts, mat)
        for i in range(spokes):
            t = phase + 2 * math.pi * i / spokes
            beam(at(r * 0.14, t, y), at(inner + 0.03, t, y), max(r * 0.13, 0.08), tone * 0.86, mat, 0.01, thick * 0.7)
        solid(disc((cx, y, cz), r * 0.22, thick * 0.62, rot(90, 0, 0), 0.03), (cx - r * 0.3, y - thick, cz - r * 0.3), (cx + r * 0.3, y + thick, cz + r * 0.3), max(r * 0.03, 0.03), tone * 1.1, mat)
        solid(disc((cx, y - thick * 0.6, cz), r * 0.09, thick * 0.3, rot(90, 0, 0), 0.02), (cx - r * 0.15, y - thick * 1.2, cz - r * 0.15), (cx + r * 0.15, y, cz + r * 0.15), max(r * 0.02, 0.025), IRON_L, mat)
    beam((cx, y, cz), (cx, BACK + 0.1, cz), max(r * 0.10, 0.09), IRON, mat)


def mesh_phase(a, b, phase_a, teeth_a, teeth_b):
    """How wheel b has to stand so that its teeth fall between those of a."""
    t = math.atan2(b[1] - a[1], b[0] - a[0])
    off = ((t - phase_a) * teeth_a / (2 * math.pi)) % 1.0
    return t + math.pi + (off + 0.5) * 2 * math.pi / teeth_b


def boards(l, r_, z, mat, thick=0.14, y0=-0.74, y1=1.0, seed=0, tone=OAK):
    rng = np.random.default_rng(seed + 3)
    n = max(3, int((r_ - l) / 0.42))
    for i in range(n):
        a, b = l + (r_ - l) * i / n, l + (r_ - l) * (i + 1) / n
        block((a + 0.008, y0 + rng.uniform(0, 0.03), z - thick), (b - 0.008, y1, z), tone * rng.uniform(0.84, 1.14), mat, 0.014)


def shelf(l, r_, z, wood, iron, seed):
    """Boards on two iron brackets that come out of the wall behind."""
    boards(l, r_, z, wood, 0.13, -0.74, 1.0, seed, OAK_L * 0.95)
    block((l, -0.79, z - 0.20), (r_, -0.70, z + 0.004), OAK_L * 1.16, wood, 0.015)
    for x in (l + 0.45, r_ - 0.45):
        block((x - 0.06, -0.55, z - 0.22), (x + 0.06, BACK, z - 0.13), IRON_L, iron, 0.01)
        beam((x, 0.45, z - 0.2), (x, BACK, z - 2.0), 0.10, IRON_L * 0.85, iron, 0.01)
        block((x - 0.13, BACK - 0.08, z - 2.2), (x + 0.13, BACK, z - 0.05), IRON, iron, 0.01)


def lantern(x, y, z, iron, glow, hang):
    beam((x, y, z + 0.8), (x, y, hang), 0.05, IRON_L, iron)
    solid(egg((x, y, z - 0.02), (0.20, 0.20, 0.29)), (x - 0.3, y - 0.3, z - 0.4), (x + 0.3, y + 0.3, z + 0.4), 0.05, hexc("#ffd28a"), glow)
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        beam((x + 0.42 * math.cos(t), y + 0.42 * math.sin(t), z - 0.44), (x + 0.42 * math.cos(t), y + 0.42 * math.sin(t), z + 0.44), 0.055, BRASS_D, iron)
    block((x - 0.38, y - 0.38, z - 0.54), (x + 0.38, y + 0.38, z - 0.43), BRASS_D, iron, 0.015)
    block((x - 0.42, y - 0.42, z + 0.43), (x + 0.42, y + 0.42, z + 0.54), BRASS_D, iron, 0.015)
    facets([((v(x + a * 0.42, y + b * 0.42, z + 0.54), v(x + c * 0.42, y + d * 0.42, z + 0.54), v(x, y, z + 0.86)), BRASS_D * 1.2) for a, b, c, d in ((-1, -1, 1, -1), (1, -1, 1, 1), (-1, 1, -1, -1))], iron)


def build(DATA):
    stone, wood, iron, brass = material("Stone", 0.92), material("Wood", 0.82), material("Iron", 0.55, 0.35), material("Brass", 0.38, 0.55)
    face, glow, far, window = material("FaceLight", 0.6, glow=(0.50, 0.40, 0.23)), material("LampGlow", 0.5, glow=(1.0, 0.60, 0.22)), material("Far", 0.95), material("WindowLight", 0.6, glow=(0.75, 0.48, 0.18))
    beamm = material("Ray", 0.95)
    s, p = DATA["solids"], DATA["platforms"]
    turning = {t["node"]: t for t in DATA["look"]["turning"]}
    FOOT, TOP = -14.0, 42.0
    r = np.random.default_rng(12)

    # --- The walls: as thick as they are drawn, and open towards us ---
    for k, q in ((-1, s[1]), (1, s[2])):
        l, r_ = q["left"] * S, q["right"] * S
        courses(l, r_, FOOT, TOP, NEAR, BACK, stone, 20 + k)
        block((l + 0.05, NEAR + 0.2, FOOT), (r_ - 0.05, DEEP, TOP), STONE_D * 0.6, stone, 0)
    # The floor, and what is under it.
    l, r_ = s[0]["left"] * S, s[0]["right"] * S
    courses(l, r_, FOOT, -0.26, NEAR + 0.06, BACK, stone, 40, 1.7, 0.86)
    for i in range(11):
        a, b = l + (r_ - l) * i / 11, l + (r_ - l) * (i + 1) / 11
        for y0, y1 in ((NEAR, 0.75), (0.75, 2.7), (2.7, BACK)):
            block((a + 0.014, y0 + 0.012, -0.26), (b - 0.014, y1 - 0.012, 0.0), STONE_L * r.uniform(0.80, 1.04), stone, 0.02)
    # Bricks behind. The clock has its place in them, and above them the tower is open.
    cx, cz, rad = turning["TurnM"]["at"][0], turning["TurnM"]["at"][1], 4.15
    parts = []
    belfry = 27.4
    for j in range(int((belfry - FOOT) / 0.43)):
        z = FOOT + j * 0.43
        for i in range(-13, 14):
            x = i * 0.98 + (j % 2) * 0.49
            a, b = max(x, -12.0), min(x + 0.95, 12.0)
            if a >= b or math.hypot((a + b) / 2 - cx, z + 0.2 - cz) < rad + 0.25:
                continue
            tone = mix(BRICK[None], BRICK_D[None], np.array([r.uniform(0, 0.8)]))[0] * (0.62 if z < 0 else 0.92)
            parts.append(((a, BACK + r.uniform(0, 0.05), z), (b, DEEP, z + 0.40), tone))
    boxes(parts, stone)
    for z0, z1 in ((FOOT, cz - rad), (cz + rad, belfry)):
        block((-12, BACK + 0.07, z0), (12, DEEP + 0.2, z1), BRICK_D * 0.35, stone, 0)
    for a, b in ((-12.0, cx - rad), (cx + rad, 12.0)):
        block((a, BACK + 0.07, cz - rad), (b, DEEP + 0.2, cz + rad), BRICK_D * 0.35, stone, 0)

    # --- The clock, seen from behind, with the light of the town in it ---
    n = 64
    rim = [v(cx + rad * 1.04 * math.cos(2 * math.pi * i / n), BACK + 0.25, cz + rad * 1.04 * math.sin(2 * math.pi * i / n)) for i in range(n)]
    facets([((v(cx, BACK + 0.25, cz), rim[i], rim[(i + 1) % n])[::-1], [hexc("#d9ae6c") * 0.80, hexc("#d9ae6c") * 0.80, CREAM]) for i in range(n)], face)
    for q, w, tone in ((rad + 0.22, 0.30, STONE_L), (rad - 0.10, 0.10, IRON), (rad * 0.60, 0.05, IRON), (0.55, 0.06, IRON)):
        ring_ = []
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            at = lambda t, e, y: v(cx + e * math.cos(t), y, cz + e * math.sin(t))
            y = BACK - (0.10 if w > 0.2 else 0.0)
            ring_ += [((at(a, q - w, y), at(b, q - w, y), at(b, q + w, y), at(a, q + w, y)), tone * (1.0 if w < 0.2 or i % 4 else 0.7)), ((at(a, q - w, y), at(a, q - w, y + 0.3), at(b, q - w, y + 0.3), at(b, q - w, y)), tone * 0.6)]
        facets(ring_, stone if w > 0.2 else iron)
    for i in range(60):
        t = 2 * math.pi * i / 60
        long_ = 0.95 if i % 15 == 0 else 0.70 if i % 5 == 0 else 0.16
        q = rad - 0.42
        beam((cx + q * math.cos(t), BACK + 0.16, cz + q * math.sin(t)), (cx + (q - long_) * math.cos(t), BACK + 0.16, cz + (q - long_) * math.sin(t)), 0.20 if i % 15 == 0 else 0.14 if i % 5 == 0 else 0.05, IRON * 0.6, iron, 0, 0.05)
    for i in range(8):
        t = 2 * math.pi * (i + 0.5) / 8
        beam((cx + 0.5 * math.cos(t), BACK + 0.02, cz + 0.5 * math.sin(t)), (cx + rad * math.cos(t), BACK + 0.02, cz + rad * math.sin(t)), 0.055, IRON * 0.8, iron)
    for name, long_, w in (("TurnM", 3.2, 0.16), ("TurnN", 2.1, 0.24)):
        with part(name):
            facets([((v(cx - w, BACK - 0.06, cz - 0.7), v(cx + w, BACK - 0.06, cz - 0.7), v(cx + w * 0.7, BACK - 0.06, cz + long_ * 0.75), v(cx, BACK - 0.06, cz + long_), v(cx - w * 0.7, BACK - 0.06, cz + long_ * 0.75)), IRON * 0.45)], iron)
    solid(ball((cx, BACK - 0.05, cz), 0.26), (cx - 0.35, BACK - 0.4, cz - 0.35), (cx + 0.35, BACK + 0.3, cz + 0.35), 0.05, BRASS, brass)

    # --- Wheels. Each turns the next. ---
    where = lambda t: (turning[t]["at"][0], turning[t]["at"][1])
    def train(names, y, sizes, tones):
        phase = 0.2
        for i, (name, teeth, tone) in enumerate(zip(names, sizes, tones)):
            if i:
                phase = mesh_phase(where(names[i - 1]), where(name), phase, sizes[i - 1], teeth)
                far_ = math.dist(where(names[i - 1]), where(name))
                assert abs(far_ - (sizes[i - 1] + teeth) * 0.1) < 0.03, (names[i - 1], name, far_, (sizes[i - 1] + teeth) * 0.1)
            wheel(name, *where(name), y + 0.0 * i, teeth * 0.1, teeth, 0.26, tone, brass if tone is not IRON_L else iron, 6 if teeth > 24 else 5, phase)
    train(["TurnA", "TurnB", "TurnC"], 3.9, [26, 14, 10], [BRASS * 0.58, COPPER * 0.62, BRASS * 0.62])
    train(["TurnD", "TurnE"], 3.9, [32, 12], [IRON_L, BRASS * 0.60])
    train(["TurnF", "TurnG"], 3.9, [20, 12], [COPPER * 0.60, BRASS * 0.60])
    train(["TurnH", "TurnI"], 3.9, [14, 9], [BRASS * 0.60, IRON_L])
    train(["TurnJ"], 3.6, [30], [COPPER * 0.45])

    # --- The two floors in between ---
    for i, q in enumerate(s[3:]):
        l, r_, t, f = q["left"] * S, q["right"] * S, q["top"] * S, q["bottom"] * S
        boards(l, r_, t, wood, 0.24, NEAR, BACK, 11 + i, OAK)
        for x in np.arange(l + 0.55, r_ - 0.2, 1.55):
            block((x - 0.17, NEAR + 0.12, f), (x + 0.17, BACK, t - 0.22), OAK_D, wood, 0.03)
        block((l, NEAR - 0.02, f + 0.30), (r_, NEAR + 0.16, t - 0.20), OAK_D * 1.5, wood, 0.03)
        block((l, NEAR + 0.02, f), (r_, NEAR + 0.14, f + 0.28), OAK_D * 1.1, wood, 0.02)
        for x in np.arange(l + 1.0, r_ - 0.3, 2.6):
            block((x - 0.16, NEAR - 0.05, f + 0.05), (x + 0.16, NEAR + 0.0, t - 0.02), IRON, iron, 0.01)
            for z in (f + 0.28, t - 0.26):
                solid(ball((x, NEAR - 0.05, z), 0.06), (x - 0.1, NEAR - 0.15, z - 0.1), (x + 0.1, NEAR + 0.05, z + 0.1), 0.025, IRON_L, iron)
        end = r_ if i == 0 else l
        block((end - 0.14, NEAR - 0.01, f), (end, BACK, t + 0.004), OAK_D * 1.3, wood, 0.03) if i == 0 else block((end, NEAR - 0.01, f), (end + 0.14, BACK, t + 0.004), OAK_D * 1.3, wood, 0.03)
    for i in (1, 2, 4, 6, 7):
        shelf(p[i]["left"] * S, p[i]["right"] * S, p[i]["y"] * S, wood, iron, i)

    # --- What moves: the lift, the pendulum, and the seat on the big wheel ---
    half = lambda i: (p[i]["right"] - p[i]["left"]) / 2 * S
    w = half(0)
    with platform(0):
        boards(-w, w, 0.0, wood, 0.14, -0.72, 1.0, 50, OAK_L)
        for y in (-0.70, 0.86):
            block((-w, y, -0.28), (w, y + 0.14, -0.13), IRON_L, iron, 0.015)
        for k in (-1, 1):
            block((k * (w - 0.10) - 0.10, 0.76, -0.2), (k * (w - 0.10) + 0.10, 1.0, 0.32), BRASS, brass, 0.02)
    w = half(3)
    with platform(3):
        boards(-w, w, 0.0, wood, 0.12, -0.72, 0.95, 51, OAK_L)
        block((-w, -0.75, -0.17), (w, -0.68, -0.02), BRASS, brass, 0.01)
        solid(disc((0, 0.55, -1.05), 1.0, 0.16, rot(90, 0, 0), 0.10), (-1.15, 0.3, -2.2), (1.15, 0.8, 0.1), 0.05, BRASS, brass)
        solid(ring((0, 0.36, -1.05), 0.80, 0.05, rot(90, 0, 0)), (-1.0, 0.2, -2.0), (1.0, 0.5, -0.1), 0.035, BRASS_D, brass)
        solid(ball((0, 0.38, -1.05), 0.22), (-0.3, 0.1, -1.4), (0.3, 0.7, -0.7), 0.04, COPPER, brass)
        block((-0.13, 0.50, -0.2), (0.13, 0.74, 0.5), BRASS_D, brass, 0.02)
    x, z = turning["TurnW"]["at"]
    wheel("TurnW", x, z, 1.28, p[5]["circle"]["radius"] * S, int(p[5]["circle"]["radius"]), 0.20, BRASS, brass, 6, math.pi / 2)
    w = half(5)
    with platform(5):
        boards(-w, w, 0.0, wood, 0.13, -0.72, 0.95, 52, OAK_L)
        block((-w, -0.75, -0.18), (w, -0.68, -0.02), COPPER, brass, 0.01)
        solid(disc((0, 1.02, -0.02), 0.20, 0.12, rot(90, 0, 0), 0.03), (-0.3, 0.8, -0.3), (0.3, 1.25, 0.3), 0.035, COPPER, brass)
        for k in (-1, 1):
            beam((k * 0.15, 1.0, -0.05), (k * (w - 0.2), 0.9, -0.15), 0.09, BRASS_D, brass)
    block((3.6, -0.2, 20.0), (5.0, 1.2, 20.25), IRON, iron, 0.02)

    # --- Under the roof: arches, and the bell ---
    for x in (-11.5, -5.9, 0.0, 5.9, 11.5):
        courses(x - 0.62, x + 0.62, belfry, 33.0, BACK - 0.2, DEEP + 0.5, stone, int(60 + x), 2.0, 0.78)
        block((x - 0.80, BACK - 0.3, belfry - 0.05), (x + 0.80, DEEP + 0.5, belfry + 0.32), STONE_L, stone, 0.03)
    block((-12, BACK - 0.34, belfry - 0.4), (12, DEEP + 0.5, belfry), STONE_L * 0.9, stone, 0.03)
    for a, b in ((-11.5, -5.9), (-5.9, 0.0), (0.0, 5.9), (5.9, 11.5)):
        m, half_ = (a + b) / 2, (b - a) / 2
        q = [(m + half_ * math.cos(t), 33.0 + half_ * 0.9 * math.sin(t)) for t in np.linspace(0, math.pi, 13)]
        for (xa, za), (xb, zb) in zip(q, q[1:]):
            facets([((v(xa, BACK - 0.2, za), v(xa, BACK - 0.2, 37.5), v(xb, BACK - 0.2, 37.5), v(xb, BACK - 0.2, zb)), STONE * r.uniform(0.75, 0.95)), ((v(xa, BACK - 0.2, za), v(xb, BACK - 0.2, zb), v(xb, DEEP + 0.5, zb), v(xa, DEEP + 0.5, za)), STONE_D)], stone)
    for x in (-8.8, -2.9, 2.9, 8.8):
        # A low railing of iron in every arch.
        for z in (belfry + 0.5, belfry + 1.5):
            beam((x - 2.4, BACK + 0.1, z), (x + 2.4, BACK + 0.1, z), 0.07, IRON, iron)
        for k in np.arange(-2.1, 2.2, 0.42):
            beam((x + k, BACK + 0.1, belfry), (x + k, BACK + 0.1, belfry + 1.5), 0.05, IRON, iron)
    for y in (0.9, 3.3):
        block((-12, y - 0.25, 37.0), (12, y + 0.25, 37.7), OAK_D, wood, 0.04)
    for x in np.arange(-11, 11.5, 2.2):
        block((x - 0.18, -0.9, 37.6), (x + 0.18, BACK, 38.0), OAK_D * 1.3, wood, 0.03)
    c = v(-2.6, 2.6, 34.4)
    prof = [(0.0, 0.55), (0.55, 0.50), (0.80, 0.20), (0.92, -0.6), (1.12, -1.5), (1.50, -2.25), (1.74, -2.6), (1.60, -2.66), (1.30, -2.3)]
    parts = []
    m = 40
    for (ra, za), (rb, zb) in zip(prof, prof[1:]):
        for i in range(m):
            a, b = 2 * math.pi * i / m, 2 * math.pi * (i + 1) / m
            at = lambda q, t, z: c + v(q * math.cos(t), q * math.sin(t), z)
            parts.append(((at(rb, a, zb), at(rb, b, zb), at(ra, b, za), at(ra, a, za)), BRASS * (0.95 if za > -2.0 else 1.1) * (0.8 if -1.75 < za < -1.2 else 1.0)))
    facets(parts, brass)
    solid(ball(c + v(0, 0, -2.75), 0.30), c + v(-0.4, -0.4, -3.2), c + v(0.4, 0.4, -2.3), 0.05, IRON_L, iron)
    block((c[0] - 1.5, 2.3, 34.9), (c[0] + 1.5, 2.9, 35.5), OAK_D * 1.2, wood, 0.05)
    for k in (-1, 1):
        beam((c[0] + 1.3 * k, 2.6, 35.3), (c[0] + 1.3 * k, 2.6, 37.1), 0.16, IRON, iron)
    beam((c[0] + 1.45, 2.6, 35.2), (c[0] + 1.6, 2.9, 22.0), 0.045, hexc("#b3a06a"), wood)

    # --- Lamps, weights, and what the keeper of the clock has left lying about ---
    for x, y, z, hang in ((-11.2, 2.6, 7.6, 9.9), (0.2, 3.0, 8.3, 9.9), (11.2, 2.9, 15.0, 20.3), (-10.9, 2.9, 24.6, 27.2), (11.0, 2.9, 29.0, 37.0)):
        lantern(x, y, z, iron, glow, hang)
    for x, z in ((6.0, 12.4), (6.6, 14.1), (10.9, 5.6)):
        beam((x, 3.4, z), (x, 3.4, 20.2), 0.05, IRON_L, iron)
        solid(disc((x, 3.4, z - 0.6), 0.30, 0.62, None, 0.05), (x - 0.4, 3.0, z - 1.3), (x + 0.4, 3.8, z + 0.1), 0.05, BRASS * 0.8, brass)
    for x, y, z, a in ((-10.9, 3.2, 0, 0.55), (-10.0, 3.5, 0, 0.42), (-10.6, 3.3, 0.9, 0.38), (3.3, 3.4, 0, 0.5), (-10.8, 3.4, 11.2, 0.5), (11.0, 3.4, 21.6, 0.5), (10.2, 3.6, 21.6, 0.36)):
        z0 = z if z != 0.9 else 1.1
        block((x - a, y - a, z0), (x + a, y + a, z0 + a * 1.9), OAK * 0.85, wood, 0.03)
        for t in (0.08, a * 1.9 - 0.2):
            block((x - a - 0.02, y - a - 0.02, z0 + t), (x + a + 0.02, y + a + 0.02, z0 + t + 0.13), OAK_D, wood, 0.01)
    for i, tone in enumerate((COPPER, BRASS, IRON_L)):
        solid(disc((1.9 + 0.5 * i, 3.9, 0.55 - 0.06 * i), 0.55 - 0.08 * i, 0.06, rot(78, 0, 14 * i), 0.02), (1.1 + 0.5 * i, 3.3, -0.1), (2.7 + 0.5 * i, 4.5, 1.3), 0.05, tone * 0.8, brass)
    ray((cx, BACK - 0.2, cz), (cx - 4.2, 0.4, 11.3), 2.6, 3.4, v(1.0, 0.82, 0.50) * 0.55, 0.0, beamm)

    # --- The town at night ---
    with part("StageFar"):
        for y, many, span, low, high, tone in ((24, 20, 52, -7.5, 1.5, 1.0), (40, 24, 76, -6.0, 4.0, 1.25), (62, 26, 110, -5.0, 7.0, 1.6)):
            for i in range(many):
                x = -span + 2 * span * (i + r.uniform(0.2, 0.8)) / many
                w, h = span / many * r.uniform(0.8, 1.2), r.uniform(low, high)
                c = mix(NIGHT[None], hexc("#4b4a78")[None], np.array([0.25 * tone]))[0]
                boxes([((x - w, y, -26), (x + w, y + 3, h), c)], far)
                up = h + w * r.uniform(0.7, 1.5)
                facets([((v(x - w * 1.08, y - 0.2, h), v(x + w * 1.08, y - 0.2, h), v(x, y + 0.5, up)), c * 0.7)], far)
                if r.random() < 0.4:
                    boxes([((x + w * 0.35, y + 0.2, h), (x + w * 0.6, y + 0.8, up * 1.0 + 0.4), c * 0.8)], far)
                for _ in range(int(r.integers(2, 6))):
                    a, z = x + w * r.uniform(-0.75, 0.55), h - r.uniform(0.8, 9.0)
                    facets([((v(a, y - 0.03, z), v(a + 0.36, y - 0.03, z), v(a + 0.36, y - 0.03, z + 0.56), v(a, y - 0.03, z + 0.56)), hexc("#ffcf7a"))], window)
