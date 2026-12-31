"""The roof of Trotter General on a clear morning. Two canopies are the platforms: they belong to the two houses
behind them, the way down to the emergency ward and the pharmacy. A pulse runs along the edge of the roof."""
from scenery import *

WALL, WALL_D, TRIM, MINT, MINT_D = hexc("#dfe7e6"), hexc("#a9b9bb"), hexc("#f3f6f4"), hexc("#7fc4b2"), hexc("#3f8f86")
DEEP, SCREEN, PULSE = hexc("#1f4a57"), hexc("#12303a"), hexc("#7dffcb")
FLOOR, FLOOR_L, SEAM = hexc("#8fa3a3"), hexc("#a7b8b5"), hexc("#6c7f82")
PINK, RED, WHITE, STEEL_, STEEL_D, BLUE = hexc("#f28ca0"), hexc("#d6424a"), hexc("#f7f8f6"), hexc("#b9c3c8"), hexc("#6d7a82"), hexc("#3d78c2")
WOOD, SOIL = hexc("#b98a5c"), hexc("#4d3a2c")


def heart(at, size, deep, color, mat):
    """A heart that faces the camera."""
    x, y, z = at
    pts = []
    for t in np.linspace(0, 2 * math.pi, 41)[:-1]:
        pts.append((x + size * 16 * math.sin(t) ** 3 / 32, z + size * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 32))
    n = len(pts)
    verts = [(a, y - deep / 2, b) for a, b in pts] + [(a, y + deep / 2, b) for a, b in pts]
    faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    ob = poly("Heart", [v(*p) for p in verts], faces)
    ob.data.polygons.foreach_set("use_smooth", [False] * len(faces))
    paint(ob, np.tile(v(*color), (len(verts), 1)))
    return put(ob, mat)


def beat(x0, y, z, high, wide, tube, color, mat):
    """One beat of a heart as a monitor draws it, wide long."""
    pts = [(0, 0), (0.26, 0), (0.31, 0.16), (0.36, 0), (0.41, 0), (0.45, -0.2), (0.50, 1.0), (0.56, -0.55), (0.60, 0), (0.69, 0), (0.75, 0.24), (0.81, 0), (1.0, 0)]
    pts = [(x0 + a * wide, z + b * high) for a, b in pts]
    for (a, b), (c, d) in zip(pts, pts[1:]):
        beam((a - 0.012, y, b), (c + 0.012, y, d), 0.02, color, mat, 0, tube)


def window(a, b, y, z0, z1, r, glass, dark, warm):
    """One window of a ward, seen from outside: curtains, and here and there somebody who looks up."""
    lit = r.random() < 0.16
    sheet([(a, y, z0), (b, y, z0), (b, y, z1), (a, y, z1)], hexc("#f0c98c") if lit else hexc("#5f93ac") * r.uniform(0.8, 1.2), warm if lit else glass)
    tone = [hexc("#bfe0d6"), hexc("#e8e2cf"), hexc("#c4d8ea")][r.integers(3)]
    drop = r.random()
    w = b - a
    if drop < 0.55:
        for k, s in ((0, r.uniform(0.12, 0.34)), (1, r.uniform(0.12, 0.34))):
            x0, x1 = (a, a + s * w) if k == 0 else (b - s * w, b)
            block((x0, y - 0.03, z0 + 0.02), (x1, y - 0.012, z1), tone, dark, 0)
    elif drop < 0.8:
        block((a, y - 0.03, z1 - r.uniform(0.2, 0.7) * (z1 - z0)), (b, y - 0.012, z1), tone, dark, 0)
    if r.random() < 0.14:
        m = a + w * r.uniform(0.4, 0.6)
        solid(add(0.03, ball((m, y - 0.02, z0 + 0.60), 0.10), cap((m - 0.05, y - 0.02, z0 + 0.66), (m - 0.10, y - 0.02, z0 + 0.76), 0.03), cap((m + 0.05, y - 0.02, z0 + 0.66), (m + 0.10, y - 0.02, z0 + 0.76), 0.03), egg((m, y - 0.02, z0 + 0.28), (0.18, 0.02, 0.26))), (m - 0.3, y - 0.07, z0), (m + 0.3, y + 0.05, z0 + 0.85), 0.03, hexc("#33505c"), dark)


def skyline(city, dark):
    r = np.random.default_rng(31)
    tones = [hexc(c) for c in ("#cdd8dc", "#b4c6d2", "#ddddd2", "#c9b9a6", "#a5b9c9", "#d8c6b4")]
    kind = 300
    for near, away, count, low, high, span in [(16, 25, 13, -8.5, -3.4, 32), (28, 40, 17, -6.0, 1.6, 54), (46, 60, 22, -3.0, 6.0, 86), (70, 90, 26, 0.0, 11.0, 126), (102, 126, 30, 2.0, 16.0, 172)]:
        for i in range(count):
            x = (i + 0.5) / count * span - span / 2 + r.uniform(-0.3, 0.3) * span / count
            y = r.uniform(near, away)
            rise = 0.3 + 0.7 * min(abs(x) / (span * 0.4), 1.0)
            top = low + (high - low) * r.uniform(0.3, 1.0) * rise
            w, d = r.uniform(0.62, 1.05) * span / count, r.uniform(3.0, 5.5)
            tone = tones[r.integers(len(tones))] * r.uniform(0.9, 1.05)
            kind += 1
            for a, b, t in [(1.0, 0.0, tone)] + ([(0.6, w * r.uniform(0.25, 0.7), tone * 0.96)] if r.random() < 0.4 else []):
                ob = block((x - w * a / 2, y - d * a / 2, -18 if b == 0 else top), (x + w * a / 2, y + d * a / 2, top + b), t, city, 0)
                for q in ob.data.uv_layers.new(name="UVMap").data:
                    q.uv = (kind, 0.0)
            if r.random() < 0.4:
                block((x - w * 0.2, y - 0.6, top), (x + w * 0.1, y + 0.6, top + w * 0.12), tone * 0.8, dark, 0)


def house(x0, x1, top, wallm, steel, glass, glow, sign, tone):
    """What stands under a canopy: walls, doors that swing both ways, and on its roof what is behind them."""
    y0, y1 = 1.62, 4.3
    m = (x0 + x1) / 2
    block((x0, y0, 0), (x1, y1, top), tone, wallm, 0.02)
    block((x0 - 0.03, y0 - 0.03, 0), (x1 + 0.03, y1 + 0.03, 0.22), DEEP, wallm, 0.01)
    block((x0 - 0.02, y0 - 0.025, 1.14), (x1 + 0.02, y1 + 0.02, 1.24), TRIM, wallm, 0.01)
    # Doors with portholes, and steel where the stretchers bump into them.
    block((m - 0.92, y0 - 0.05, 0), (m + 0.92, y0 + 0.02, 1.80), TRIM, wallm, 0.02)
    for k in (-1, 1):
        a, b = sorted((m + k * 0.02, m + k * 0.80))
        block((a, y0 - 0.075, 0.03), (b, y0 - 0.04, 1.70), hexc("#4f9d98"), wallm, 0.012)
        block((a + 0.05, y0 - 0.085, 0.08), (b - 0.05, y0 - 0.07, 0.42), STEEL_, steel, 0.008)
        block((a + 0.12, y0 - 0.095, 0.80), (b - 0.12, y0 - 0.075, 0.86), STEEL_, steel, 0.008)
        c = (m + k * 0.41, y0 - 0.078, 1.24)
        solid(cut(disc(c, 0.22, 0.018, rot(90, 0, 0), 0.006), disc(c, 0.175, 0.05, rot(90, 0, 0))), v(*c) - 0.26, v(*c) + 0.26, 0.018, STEEL_, steel)
        solid(disc(c, 0.18, 0.008, rot(90, 0, 0)), v(*c) - 0.22, v(*c) + 0.22, 0.018, hexc("#8fc3d6"), glass)
    # The sign stands on the roof: from up here nobody sees what hangs under it.
    text, color = sign
    words(text, (m, y0 + 0.30, top + 0.15 + 0.08 + 0.18), 0.36, color, wallm, 0.10, 0.010, 0.98)
    block((m - 1.30, y0 + 0.22, top + 0.15), (m + 1.30, y0 + 0.38, top + 0.15 + 0.07), STEEL_, steel, 0.01)
    for k in (-1, 1):
        # A lamp on either side.
        x = m + k * 1.20
        block((x - 0.05, y0 - 0.10, 1.32), (x + 0.05, y0, 1.60), WHITE, glow, 0.012)
        block((x - 0.065, y0 - 0.11, 1.58), (x + 0.065, y0, 1.63), STEEL_D, steel, 0.006)


def canopy(x0, x1, top, wallm, steel, pulse, glow):
    """The platform. It runs back into the roof of its house."""
    block((x0, -0.80, top - 0.15), (x1, 4.45, top), TRIM, wallm, 0.02)
    block((x0 + 0.08, -0.72, top - 0.004), (x1 - 0.08, 4.38, top + HAIR), hexc("#a9d3c8"), wallm, 0)
    for x in np.arange(x0 + 0.48, x1 - 0.2, 0.445):
        block((x - 0.010, -0.72, top), (x + 0.010, 4.38, top + HAIR * 2), hexc("#8dbcb1"), wallm, 0)
    for k, x in ((1, x0), (-1, x1)):
        a, b = sorted((x, x + 0.16 * k))
        block((a, -0.806, top - 0.156), (b, 4.0, top + HAIR * 2), PINK, wallm, 0)
    block((x0 + 0.22, -0.815, top - 0.105), (x1 - 0.22, -0.79, top - 0.05), PULSE, glow, 0)
    for x in (x0 + 0.42, (x0 + x1) / 2, x1 - 0.42):
        # Ribs under it, and the arms that hold it.
        block((x - 0.04, -0.62, top - 0.22), (x + 0.04, 1.62, top - 0.14), STEEL_, steel, 0.01)
    for x in (x0 + 0.42, x1 - 0.42):
        beam((x, 0.75, top - 0.20), (x, 1.62, top - 0.95), 0.055, STEEL_, steel, 0.008)
    for x in (x0 + 0.95, x1 - 0.95):
        solid(disc((x, 0.2, top - 0.155), 0.13, 0.012), (x - 0.2, 0.0, top - 0.2), (x + 0.2, 0.4, top - 0.12), 0.02, WHITE, glow)


def wheel(x, y, z, r, color, steel, rubber, turn=0):
    q = rot(90, 0, 0) if turn == 0 else rot(90, 0, turn)
    solid(ring((x, y, z), r, 0.028, q), v(x, y, z) - r - 0.06, v(x, y, z) + r + 0.06, 0.02, color, rubber)
    for a in (0, 60, 120):
        d = q @ v(math.cos(math.radians(a)), math.sin(math.radians(a)), 0) * r
        beam(v(x, y, z) - d, v(x, y, z) + d, 0.012, STEEL_, steel)


def stretcher(x, y, paintm, steel, rubber):
    for k in (-1, 1):
        for j in (-1, 1):
            solid(disc((x + k * 0.72, y + j * 0.26, 0.09), 0.085, 0.022, rot(90, 0, 0), 0.01), (x + k * 0.72 - 0.12, y + j * 0.26 - 0.05, 0), (x + k * 0.72 + 0.12, y + j * 0.26 + 0.05, 0.2), 0.02, STEEL_D, rubber)
        for j in (-1, 1):
            beam((x + k * 0.72, y + j * 0.26, 0.14), (x - k * 0.5, y + j * 0.26, 0.62), 0.032, STEEL_, steel)
    block((x - 0.95, y - 0.32, 0.62), (x + 0.95, y + 0.32, 0.68), STEEL_, steel, 0.02)
    solid(box((x, y, 0.76), (0.92, 0.30, 0.075), None, 0.06), (x - 1.0, y - 0.4, 0.62), (x + 1.0, y + 0.4, 0.9), 0.03, WHITE, paintm)
    solid(egg((x - 0.68, y, 0.88), (0.21, 0.25, 0.085)), (x - 1.0, y - 0.4, 0.75), (x - 0.4, y + 0.4, 1.0), 0.025, hexc("#e8f0f2"), paintm)
    # A blanket that hangs over the side.
    solid(cut(rough(box((x + 0.28, y, 0.70), (0.60, 0.345, 0.165), None, 0.05), 0.012, 9.0), box((x + 0.28, y, 0.50), (0.9, 0.30, 0.16))), (x - 0.45, y - 0.45, 0.45), (x + 1.0, y + 0.45, 0.95), 0.026, hexc("#6fb7d6"), paintm)
    for j in (-1, 1):
        beam((x - 0.55, y + j * 0.34, 0.95), (x + 0.45, y + j * 0.34, 0.95), 0.026, STEEL_, steel)
        for a in (-0.55, -0.05, 0.45):
            beam((x + a, y + j * 0.34, 0.64), (x + a, y + j * 0.34, 0.95), 0.022, STEEL_, steel)


def drip(x, y, steel, clear, rubber):
    """A stand with a bag of something pink."""
    beam((x, y, 0.10), (x, y, 1.72), 0.03, STEEL_, steel)
    for a in range(5):
        q = rot(0, 0, a * 72 + 20) @ v(0.26, 0, 0)
        beam((x, y, 0.11), v(x, y, 0.06) + q, 0.028, STEEL_, steel)
        block(v(x, y, 0) + q - v(0.03, 0.03, 0), v(x, y, 0.055) + q + v(0.03, 0.03, 0), STEEL_D, rubber, 0.01)
    beam((x - 0.17, y, 1.70), (x + 0.17, y, 1.70), 0.022, STEEL_, steel)
    solid(box((x + 0.15, y, 1.46), (0.085, 0.028, 0.15), None, 0.025), (x, y - 0.1, 1.2), (x + 0.3, y + 0.1, 1.7), 0.018, lambda p, n: mix(np.tile(hexc("#e9f4f4"), (len(p), 1)), PINK, 1 - ramp(p[:, 2], 1.50, 1.52)), clear)
    pts = [(x + 0.15, y, 1.31), (x + 0.16, y - 0.02, 1.0), (x + 0.10, y - 0.03, 0.75), (x + 0.03, y - 0.02, 0.9)]
    solid(path(pts, [0.009] * 4), (x - 0.05, y - 0.08, 0.7), (x + 0.22, y + 0.05, 1.35), 0.012, PINK, clear)


def planter(x, y, wide, seed, paintm, leafm):
    block((x - wide / 2, y - 0.28, 0), (x + wide / 2, y + 0.28, 0.46), TRIM, paintm, 0.02)
    block((x - wide / 2 - 0.02, y - 0.30, 0.38), (x + wide / 2 + 0.02, y + 0.30, 0.48), MINT, paintm, 0.015)
    r = np.random.default_rng(seed)
    n = max(2, int(wide / 0.42))
    leaves([(x - wide / 2 + (i + 0.5) * wide / n, y + r.uniform(-0.05, 0.05), 0.66 + r.uniform(-0.03, 0.12), 0.30) for i in range(n)], 1500, 0.052, [hexc(c) for c in ("#5f9a4c", "#7fb35a", "#4a8547", "#8fc06a")], leafm, seed, 0.85)
    leaves([(x - wide / 2 + (i + 0.5) * wide / n, y - 0.10, 0.80, 0.24) for i in range(n)], 170, 0.045, [PINK, WHITE, hexc("#f4c95d")], leafm, seed + 5, 0.85)


def laundry(x0, x1, y, steel, clothm):
    """Sheets, a gown, and two socks that do not match."""
    for x in (x0, x1):
        beam((x, y, 0), (x, y, 1.92), 0.05, STEEL_, steel)
        beam((x, y - 0.3, 1.84), (x, y + 0.3, 1.84), 0.04, STEEL_, steel)
    beam((x0, y, 1.85), (x1, y, 1.82), 0.012, STEEL_D, steel)
    at = x0 + 0.14
    for wide, high, tone in ((0.80, 1.12, WHITE), (0.62, 0.95, hexc("#bfe3d8")), (0.44, 0.80, hexc("#c9dcf4"))):
        if at + wide > x1 - 0.08:
            break
        nx, nz = 16, 10
        verts, faces = [], []
        for j in range(nz + 1):
            for i in range(nx + 1):
                s, t = i / nx, j / nz
                verts.append(v(at + s * wide, y + (0.035 + 0.075 * t) * math.sin(s * 15 + at * 7) - 0.10 * t * t, 1.84 - t * high - 0.03 * math.sin(s * 9)))
        for j in range(nz):
            for i in range(nx):
                q = j * (nx + 1) + i
                faces.append((q, q + nx + 1, q + nx + 2, q + 1))
        ob = poly("Cloth", verts, faces)
        paint(ob, np.array([tone * (0.86 + 0.14 * math.sin((p[0] - at) / wide * 15 + at * 7)) for p in verts]))
        put(ob, clothm)
        for s in (0.04, 0.96):
            block((at + s * wide - 0.02, y - 0.03, 1.78), (at + s * wide + 0.02, y + 0.03, 1.88), WOOD, clothm, 0)
        at += wide + 0.10


def capsule(x, y, z, r, half, paintm, gloss):
    """A vitamin as big as a barrel. The doctor throws smaller ones."""
    q = rot(0, 24, 0)
    d = q @ v(0, 0, half)
    c = v(x, y, z)

    def two(p, n):
        along = (p - c) @ (q @ v(0, 0, 1))
        out = mix(np.tile(WHITE, (len(p), 1)), PINK, ramp(along, -0.006, 0.006))
        out = mix(out, STEEL_D, 1 - ramp(np.abs(along), 0.010, 0.020))
        return mix(out, out * 0.75, ramp(-n[:, 2], 0, 1))
    solid(cap(c - d, c + d, r), c - half - r, c + half + r, 0.035, two, gloss)
    for k in (-1, 1):
        beam((x + k * 0.45, y + 0.1, z - half - r + 0.02), c + v(k * 0.20, 0.1, -half * 0.4), 0.06, STEEL_D, paintm)


def dish(x, y, z, paintm, steel):
    beam((x, y, z), (x, y, z + 0.55), 0.07, STEEL_D, steel)
    q = rot(48, 0, 24)
    c = v(x, y, z + 0.85)
    f = squash_local(both(shell(ball((0, 0, 0.70), 0.76), 0.045), plane((0, 0, 0.24), (0, 0, 1))), c, q)
    solid(f, c - 0.9, c + 0.9, 0.024, WHITE, paintm)
    beam(c + q @ v(0, 0, -0.02), c + q @ v(0, 0, 0.62), 0.025, STEEL_D, steel)
    solid(ball(c + q @ v(0, 0, 0.62), 0.06), c + q @ v(0, 0, 0.62) - 0.1, c + q @ v(0, 0, 0.62) + 0.1, 0.02, RED, paintm)


def build(DATA):
    paintm = material("RoofPaint", 0.78)
    wallm = material("Wall", 0.82)
    steel = material("Steel", 0.42, 0.35)
    glass = material("Glass", 0.14, 0.35)
    gloss = material("Capsule", 0.38)
    clear = material("DripBag", 0.30)
    rubber = material("Rubber", 0.85)
    clothm = material("Cloth", 0.95)
    leafm = material("Leaf", 0.9)
    warm = material("WarmWindow", 0.6, glow=(0.42, 0.27, 0.12))
    glow = material("Lamp", 0.5, glow=(0.62, 0.72, 0.66))
    signm = material("SignLight", 0.5, glow=(0.55, 0.55, 0.52))
    pulse = material("Pulse", 0.5, glow=(0.16, 0.9, 0.55))
    city = material("City", 0.9)
    dark = material("Far", 0.95)

    b, under = DATA["solids"]
    L, R, B = b["left"] * S, b["right"] * S, b["bottom"] * S
    TL, TR = under["left"] * S, under["right"] * S
    FAR = 5.2
    r = np.random.default_rng(8)

    # --- The roof: exactly the collision box below the plane of play ---
    block((L, NEAR, B + 0.10), (R, FAR, -0.18), WALL, wallm, 0.03)
    block((L + 0.10, NEAR + 0.12, B), (R - 0.10, FAR - 0.3, B + 0.12), WALL_D, wallm, 0.02)
    wide = 1.1
    for i in range(int(round((R - L) / wide))):
        for j in range(5):
            y0 = NEAR + j * (FAR - NEAR) / 5
            tone = (FLOOR if (i + j) % 2 else FLOOR_L) * r.uniform(0.95, 1.05)
            block((L + i * wide + 0.008, y0 + 0.008, -0.20), (L + (i + 1) * wide - 0.008, y0 + (FAR - NEAR) / 5 - 0.008, 0.0), tone, paintm, 0.010)
    block((L + 0.01, NEAR + 0.01, -0.19), (R - 0.01, FAR - 0.01, -0.012), SEAM, paintm, 0)
    # Lines on the floor that lead to the doors, as in every hospital: follow the pink one, follow the mint one.
    for y, tone, stop in ((0.98, PINK, -4.3), (1.14, MINT, 4.3)):
        a, z = sorted((stop, 0.0))
        block((a - 0.05, y - 0.045, -0.02), (z + 0.05, y + 0.045, HAIR), tone, paintm, 0)
        block((stop - 0.05, y - 0.045, -0.02), (stop + 0.05, 1.62, HAIR), tone, paintm, 0)
    # The front: a dark band like the screen of a monitor, with one long pulse on it.
    block((L + 0.02, NEAR - 0.05, -0.34), (R - 0.02, NEAR + 0.04, -0.18), TRIM, wallm, 0.02)
    block((L + 0.02, NEAR - 0.05, B + 0.10), (R - 0.02, NEAR + 0.04, B + 0.26), TRIM, wallm, 0.02)
    block((L + 0.16, NEAR - 0.02, B + 0.24), (R - 0.16, NEAR + 0.03, -0.32), SCREEN, glass, 0.01)
    for x in np.arange(L + 0.44, R - 0.2, 0.44):
        block((x - 0.005, NEAR - 0.025, B + 0.27), (x + 0.005, NEAR, -0.35), hexc("#1f5058"), dark, 0)
    for z in (-0.52, -0.74, -0.96):
        block((L + 0.18, NEAR - 0.025, z - 0.005), (R - 0.18, NEAR, z + 0.005), hexc("#1f5058"), dark, 0)
    beats = 8
    step = (R - L - 0.4) / beats
    for i in range(beats):
        beat(L + 0.2 + i * step, NEAR - 0.045, -0.80, 0.36, step, 0.034, PULSE, pulse)
    for k, x0 in ((1, L), (-1, R)):
        # Where the floor ends: pink and white, and a round corner in white.
        for i in range(14):
            w = (FAR - NEAR - 0.02) / 14
            y = NEAR + 0.01 + i * w
            a, z = sorted((x0, x0 + 0.26 * k))
            block((a, y, -0.19), (z, y + w, HAIR), PINK if i % 2 == 0 else WHITE, paintm, 0)
        a, z = sorted((x0, x0 + 0.18 * k))
        block((a, NEAR - 0.055, B + 0.08), (z, NEAR + 0.05, HAIR), WHITE, wallm, 0.018)

    # --- The building under it ---
    front_ = NEAR + 0.45
    block((TL + 0.03, front_ + 0.06, -12.6), (TR - 0.03, FAR - 0.8, B + 0.05), WALL_D, wallm, 0)
    columns, storey = 9, 1.46
    step = (TR - TL) / columns
    for j in range(8):
        z1 = B - 0.34 - j * storey
        z0 = z1 - 0.94
        for i in range(columns):
            if j == 1 and i in (3, 4, 5) or j == 2 and i in (3, 4, 5):
                continue
            window(TL + i * step + 0.10, TL + (i + 1) * step - 0.10, front_ + 0.05, z0, z1, r, glass, dark, warm)
        block((TL, front_ - 0.03, z0 - 0.42), (TR, front_ + 0.08, z0 - 0.02), WALL, wallm, 0.02)
        block((TL, front_ - 0.045, z0 - 0.26), (TR, front_ + 0.0, z0 - 0.18), MINT if j % 2 == 0 else hexc("#a9cfe2"), wallm, 0)
    block((TL, front_ - 0.03, B - 0.36), (TR, front_ + 0.08, B + 0.02), WALL, wallm, 0.02)
    for i in range(columns + 1):
        x = min(max(TL + i * step, TL + 0.07), TR - 0.07)
        block((x - 0.09, front_ - 0.04, -12.6), (x + 0.09, front_ + 0.08, B + 0.02), WALL * 0.97, wallm, 0.015)
    # The blue sign that every hospital has.
    z = B - 0.34 - 1.5 * storey - 0.24
    block((-1.28, front_ - 0.16, z - 1.20), (1.28, front_ + 0.02, z + 1.20), WHITE, wallm, 0.06)
    block((-1.16, front_ - 0.19, z - 1.08), (1.16, front_ - 0.02, z + 1.08), BLUE, wallm, 0.05)
    for x in (-0.52, 0.52):
        block((x - 0.17, front_ - 0.23, z - 0.74), (x + 0.17, front_ - 0.10, z + 0.74), WHITE, signm, 0.01)
    block((-0.50, front_ - 0.23, z - 0.16), (0.50, front_ - 0.10, z + 0.16), WHITE, signm, 0.01)
    for k, x0, x1 in ((1, TR, R), (-1, TL, L)):
        for y in (0.95, 3.4):
            beam((x0 - 0.05 * k, y, B - 1.7), (x1 - 0.55 * k, y, B - 0.02), 0.20, WALL_D, wallm, 0.02)
        for x in (x0 + 0.75 * k, x0 + 2.0 * k):
            block((x - 0.22, NEAR + 0.5, B - 0.05), (x + 0.22, NEAR + 0.75, B + 0.02), WHITE, glow, 0.01)

    # --- What stands on the roof, behind the fighters ---
    block((L + 0.05, FAR - 0.14, 0.0), (R - 0.05, FAR, 0.34), TRIM, wallm, 0.02)
    for x in np.arange(L + 0.2, R, 1.075):
        block((x - 0.03, FAR - 0.11, 0.34), (x + 0.03, FAR - 0.04, 1.02), STEEL_, steel, 0)
    block((L + 0.05, FAR - 0.12, 0.99), (R - 0.05, FAR - 0.03, 1.06), STEEL_, steel, 0.01)
    for z in (0.52, 0.68, 0.84):
        block((L + 0.05, FAR - 0.085, z - 0.012), (R - 0.05, FAR - 0.065, z + 0.012), STEEL_, steel, 0)
    left, right = DATA["platforms"]
    signs = (("EMERGENCY", RED), ("PHARMACY", hexc("#2f9468")))
    for p, sign, tone in zip((left, right), signs, (hexc("#86b7b4"), hexc("#8fb2c9"))):
        a, z, top = p["left"] * S, p["right"] * S, p["y"] * S
        house(a + 0.18, z - 0.18, top - 0.15, wallm, steel, glass, glow, sign, tone)
        canopy(a, z, top, wallm, steel, pulse, glow)
    top = left["y"] * S
    dish(-5.05, 3.7, top, paintm, steel)
    block((-4.15, 2.9, top), (-3.15, 4.0, top + 0.62), WALL, wallm, 0.03)
    for i in range(5):
        block((-4.07, 2.88, top + 0.10 + i * 0.09), (-3.23, 2.91, top + 0.14 + i * 0.09), STEEL_D, steel, 0)
    capsule(4.45, 3.5, top + 0.98, 0.42, 0.46, steel, gloss)

    # The name of the place, up on a frame between the houses.
    y = 4.75
    for x in (-1.9, -0.65, 0.65, 1.9):
        beam((x, y + 0.12, 0), (x, y + 0.12, 3.55), 0.07, STEEL_, steel)
        beam((x, y + 0.12, 1.9), (x, y + 0.42, 0.1), 0.05, STEEL_, steel)
    for z in (1.80, 2.50, 2.62, 3.32):
        beam((-2.1, y + 0.10, z), (2.1, y + 0.10, z), 0.05, STEEL_, steel)
    words("TROTTER", (0, y, 2.97), 0.58, hexc("#1c5f9c"), wallm, 0.16, 0.022, 1.02)
    words("GENERAL", (0, y, 2.15), 0.58, hexc("#1c5f9c"), wallm, 0.16, 0.022, 1.02)
    heart((0, y + 0.02, 4.14), 1.18, 0.16, hexc("#ee5f7e"), wallm)
    beat(-0.62, y - 0.10, 4.12, 0.36, 1.24, 0.055, WHITE, signm)
    beam((-0.30, y + 0.12, 3.3), (-0.30, y + 0.12, 4.0), 0.05, STEEL_, steel)
    beam((0.30, y + 0.12, 3.3), (0.30, y + 0.12, 4.0), 0.05, STEEL_, steel)

    stretcher(1.15, 3.1, paintm, steel, rubber)
    drip(2.30, 3.35, steel, clear, rubber)
    # A wheelchair, left in the sun.
    x, y = -1.45, 3.1
    for k in (-1, 1):
        wheel(x - 0.08, y + 0.27 * k, 0.33, 0.30, STEEL_D, steel, rubber)
        solid(disc((x + 0.36, y + 0.22 * k, 0.08), 0.075, 0.02, rot(90, 0, 0), 0.01), (x + 0.25, y + 0.22 * k - 0.05, 0), (x + 0.47, y + 0.22 * k + 0.05, 0.17), 0.018, STEEL_D, rubber)
        beam((x - 0.27, y + 0.24 * k, 0.33), (x - 0.27, y + 0.24 * k, 1.02), 0.03, STEEL_, steel)
        beam((x - 0.27, y + 0.24 * k, 1.02), (x - 0.42, y + 0.24 * k, 1.06), 0.034, STEEL_D, steel)
        beam((x - 0.27, y + 0.24 * k, 0.66), (x + 0.22, y + 0.24 * k, 0.66), 0.04, STEEL_D, steel)
        beam((x + 0.22, y + 0.20 * k, 0.45), (x + 0.44, y + 0.20 * k, 0.14), 0.028, STEEL_, steel)
        beam((x + 0.36, y + 0.22 * k, 0.12), (x + 0.24, y + 0.22 * k, 0.45), 0.026, STEEL_, steel)
    block((x - 0.27, y - 0.23, 0.42), (x + 0.25, y + 0.23, 0.48), BLUE, clothm, 0.015)
    block((x - 0.29, y - 0.23, 0.48), (x - 0.25, y + 0.23, 0.98), BLUE, clothm, 0.012)
    block((x + 0.36, y - 0.18, 0.10), (x + 0.56, y + 0.18, 0.125), STEEL_, steel, 0.006)
    planter(-6.85, 4.55, 1.5, 3, paintm, leafm)
    planter(7.5, 4.5, 1.7, 9, paintm, leafm)
    laundry(-8.45, -6.15, 3.2, steel, clothm)
    # Bottles of oxygen on a rack, and the machine that keeps the wards cool.
    for i in range(4):
        x, y = 6.45 + i * 0.27, 3.0
        solid(add(0.01, cap((x, y, 0.16), (x, y, 0.98), 0.105), disc((x, y, 0.09), 0.105, 0.09, None, 0.02), cap((x, y, 1.05), (x, y, 1.18), 0.03)), (x - 0.16, y - 0.16, 0), (x + 0.16, y + 0.16, 1.25), 0.026,
              lambda p, n: mix(mix(np.tile(hexc("#5aa38a"), (len(p), 1)), WHITE, ramp(p[:, 2], 0.80, 0.815)), STEEL_D, ramp(p[:, 2], 1.08, 1.09)), gloss)
    beam((6.28, 2.88, 0.62), (7.43, 2.88, 0.62), 0.035, STEEL_D, steel)
    beam((6.28, 3.12, 0.62), (7.43, 3.12, 0.62), 0.035, STEEL_D, steel)
    for x in (6.28, 7.43):
        beam((x, 3.0, 0), (x, 3.0, 0.66), 0.04, STEEL_D, steel)
    x, y = 8.02, 3.1
    block((x - 0.48, y - 0.40, 0.08), (x + 0.48, y + 0.40, 0.92), WALL, wallm, 0.03)
    solid(cut(disc((x, y - 0.40, 0.52), 0.33, 0.03, rot(90, 0, 0), 0.01), disc((x, y - 0.43, 0.52), 0.27, 0.03, rot(90, 0, 0))), (x - 0.4, y - 0.5, 0.1), (x + 0.4, y - 0.3, 0.95), 0.02, STEEL_D, steel)
    for t in range(5):
        beam(v(x, y - 0.42, 0.52), v(x, y - 0.42, 0.52) + rot(0, t * 72, 0) @ v(0, 0, 0.25), 0.09, STEEL_, steel, 0, 0.012)

    skyline(city, dark)
