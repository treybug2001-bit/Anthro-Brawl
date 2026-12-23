"""The hidden springs: a wooden deck on a cliff above the mist, with a hot spring, a bath house and maples
behind it. Needles of rock and snowy mountains stand far off."""
from scenery import *

WOOD, WOOD_L, WOOD_D = hexc("#a8713f"), hexc("#c08a52"), hexc("#5d3a22")
RED, GOLD, INK = hexc("#b8392b"), hexc("#d9a441"), hexc("#26304a")
STONE, STONE_D = hexc("#8f918a"), hexc("#5d625f")
MAPLE = [hexc(c) for c in ("#c93f22", "#e0662a", "#b32c24", "#e88a35", "#d44a26")]
FERN = [hexc(c) for c in ("#5f8a3a", "#7ba548", "#47722f", "#8fae52")]


def grain(color, seed=0):
    """Wood that runs along Y, a little different for each board."""
    def c(p, n):
        line = lumps(p * v(22, 0.9, 22), seed) * 0.6 + lumps(p * v(60, 2.0, 60), seed + 1) * 0.4
        out = mix(np.tile(color, (len(p), 1)), color * 0.66, ramp(line, 0.45, 0.8))
        return mix(out, out * 0.7, ramp(-n[:, 2], 0, 1))
    return c


def curved_roof(x, y, z, wide, deep, rise, tile, wood):
    """A tiled hip roof whose corners sweep up."""
    rings, side = 13, 14
    verts, cols, faces = [], [], []
    ridge = wide * 0.30
    for j in range(rings):
        t = j / (rings - 1)
        hx, hy = ridge + (wide / 2 - ridge) * t, 0.03 + (deep / 2 - 0.03) * t
        high = z + rise * (1 - t) ** 1.45
        edge = [(-hx + 2 * hx * i / side, -hy, i / side) for i in range(side)] + [(hx, -hy + 2 * hy * i / side, i / side) for i in range(side)]
        edge += [(hx - 2 * hx * i / side, hy, i / side) for i in range(side)] + [(-hx, hy - 2 * hy * i / side, i / side) for i in range(side)]
        for n, (px, py, s) in enumerate(edge):
            up = 0.24 * t ** 3 * abs(2 * s - 1) ** 3
            verts.append((x + px, y + py, high + up))
            cols.append(hexc("#49555c") * (0.80 + 0.30 * (n % 2)) * (1.12 - 0.25 * (j % 2)))
    n = side * 4
    for j in range(rings - 1):
        for i in range(n):
            k = (i + 1) % n
            faces.append((j * n + i, (j + 1) * n + i, (j + 1) * n + k, j * n + k))
    ob = poly("Roof", verts, faces)
    ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
    paint(ob, np.array(cols))
    m = ob.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = 0.09, -1
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="s")
    put(ob, tile)
    solid(path([(x - ridge - 0.1, y, z + rise + 0.09), (x - ridge * 0.5, y, z + rise + 0.03), (x + ridge * 0.5, y, z + rise + 0.03), (x + ridge + 0.1, y, z + rise + 0.09)], [0.085, 0.07, 0.07, 0.085]),
          (x - ridge - 0.3, y - 0.2, z + rise - 0.2), (x + ridge + 0.3, y + 0.2, z + rise + 0.3), 0.03, hexc("#3b454c"), tile)
    block((x - wide * 0.42, y - deep * 0.40, z - 0.10), (x + wide * 0.42, y + deep * 0.40, z + 0.06), WOOD_D, wood, 0.01)


def bath_house(x, y, wood, tile, cloth, glow):
    w, d, h = 2.7, 1.7, 1.75
    f = y - d / 2
    block((x - w / 2 - 0.15, f - 0.30, 0.0), (x + w / 2 + 0.15, y + d / 2, 0.16), STONE, tile, 0.03)
    block((x - w / 2 + 0.06, f + 0.06, 0.14), (x + w / 2 - 0.06, y + d / 2, h), hexc("#d8c7a4"), wood, 0)
    for px in (x - w / 2, x - 0.52, x + 0.52, x + w / 2):
        block((px - 0.07, f - 0.05, 0.14), (px + 0.07, f + 0.12, h + 0.06), WOOD_D, wood, 0.012)
    for z in (0.24, h - 0.10):
        block((x - w / 2, f - 0.03, z - 0.05), (x + w / 2, f + 0.10, z + 0.05), WOOD_D, wood, 0.01)
    for side in (-1, 1):
        # Paper windows with the light on behind them.
        a, b = sorted((x + side * 0.60, x + side * (w / 2 - 0.09)))
        block((a, f + 0.01, 0.62), (b, f + 0.05, 1.42), hexc("#ffdfa0"), glow, 0)
        for t in np.linspace(a, b, 5):
            block((t - 0.014, f - 0.015, 0.60), (t + 0.014, f + 0.03, 1.44), WOOD_D, wood, 0)
        for t in (0.62, 0.89, 1.16, 1.42):
            block((a, f - 0.015, t - 0.014), (b, f + 0.03, t + 0.014), WOOD_D, wood, 0)
        block((a - 0.02, f - 0.06, 0.30), (b + 0.02, f + 0.02, 0.58), WOOD * 0.85, wood, 0.01)
    block((x - 0.46, f + 0.03, 0.16), (x + 0.46, f + 0.05, 1.62), hexc("#33231a"), wood, 0)
    # The curtain in the door, with a yuzu on it.
    for i in range(3):
        a = x - 0.45 + i * 0.30
        block((a + 0.012, f - 0.075, 0.98), (a + 0.288, f - 0.055, 1.62), INK, cloth, 0)
    solid(disc((x, f - 0.08, 1.30), 0.155, 0.012, rot(90, 0, 0), 0.004), (x - 0.2, f - 0.12, 1.1), (x + 0.2, f - 0.04, 1.5), 0.012, hexc("#f0b93a"), cloth)
    solid(squash_local(egg((0, 0, 0), (0.085, 0.012, 0.04)), (x + 0.08, f - 0.085, 1.475), rot(0, -25, 0)), (x - 0.05, f - 0.12, 1.4), (x + 0.2, f - 0.05, 1.56), 0.009, hexc("#6fa045"), cloth)
    curved_roof(x, y - 0.05, h + 0.10, w + 1.15, d + 1.2, 1.05, tile, wood)
    for side in (-1, 1):
        # Red lanterns under the eaves.
        c = (x + side * (w / 2 + 0.08), f - 0.36, 1.42)
        solid(egg(c, (0.135, 0.135, 0.18)), v(*c) - 0.25, v(*c) + 0.25, 0.022, lambda p, n: mix(np.tile(hexc("#e2492f"), (len(p), 1)), hexc("#ffb27a"), ramp(np.sin(p[:, 2] * 75), 0.2, 0.9) * 0.4), glow)
        for z in (-0.19, 0.19):
            solid(disc((c[0], c[1], c[2] + z), 0.065, 0.022, None, 0.008), (c[0] - 0.1, c[1] - 0.1, c[2] + z - 0.05), (c[0] + 0.1, c[1] + 0.1, c[2] + z + 0.05), 0.014, INK, cloth)
        beam((c[0], c[1], c[2] + 0.2), (c[0], c[1], h + 0.12), 0.014, INK, cloth)


def stone_lantern(x, y, stone, glow, high=1.0):
    s = high
    parts = add(0.015 * s, disc((0, 0, 0.05 * s), 0.24 * s, 0.05 * s, None, 0.02), cap((0, 0, 0.08 * s), (0, 0, 0.52 * s), 0.095 * s, 0.075 * s), disc((0, 0, 0.55 * s), 0.20 * s, 0.04 * s, None, 0.015),
                *[box((0.105 * s * a, 0.105 * s * b, 0.69 * s), (0.028 * s, 0.028 * s, 0.11 * s), None, 0.006) for a in (-1, 1) for b in (-1, 1)],
                cut(ball((0, 0, 0.66 * s), 0.31 * s), plane((0, 0, 0.80 * s), (0, 0, 1)), 0.02), cap((0, 0, 0.94 * s), (0, 0, 1.03 * s), 0.055 * s, 0.03 * s))

    def col(p, n):
        out = mix(np.tile(STONE, (len(p), 1)), STONE_D, ramp(lumps(p * 14, 3), 0.4, 0.75))
        out = mix(out, MOSS, ramp(n[:, 2], 0.5, 0.95) * ramp(lumps(p * 9, 4), 0.45, 0.6))
        return mix(out, out * 0.6, ramp(-n[:, 2], 0, 1))
    front(lambda p: rough(parts, 0.006, 14)(p - v(x, y, 0)), (x - 0.4 * s, y - 0.4 * s, -0.05), (x + 0.4 * s, y + 0.4 * s, 1.15 * s), 0.022 * s, col, stone)
    block((x - 0.085 * s, y - 0.085 * s, 0.60 * s), (x + 0.085 * s, y + 0.085 * s, 0.78 * s), hexc("#ffcf87"), glow, 0)


def stone_capybara(x, y, z, stone, paintm):
    """Somebody carved this one long ago. The fruit on its head is fresh."""
    q = rot(0, 0, 215)
    f = add(0.07, egg((-0.06, 0, 0.32), (0.40, 0.27, 0.32)), cap((0.22, 0, 0.52), (0.42, 0, 0.62), 0.17, 0.165), box((0.60, 0, 0.60), (0.13, 0.115, 0.12), None, 0.07),
            ball((0.26, 0.17, 0.10), 0.11), ball((0.26, -0.17, 0.10), 0.11), egg((-0.22, 0.2, 0.10), (0.2, 0.12, 0.12)), egg((-0.22, -0.2, 0.10), (0.2, 0.12, 0.12)))
    f = add(0.025, f, ball((0.30, 0.13, 0.79), 0.045), ball((0.30, -0.13, 0.79), 0.045))
    f = cut(f, add(0, *[cap((0.47, 0.158 * k, 0.665), (0.54, 0.150 * k, 0.662), 0.016) for k in (1, -1)]), 0.01)
    f = cut(f, cap((0.72, 0.06, 0.54), (0.72, -0.06, 0.54), 0.014), 0.012)

    def col(p, n):
        out = mix(np.tile(STONE * 1.04, (len(p), 1)), STONE_D, ramp(lumps(p * 13, 5), 0.45, 0.8) * 0.8)
        out = mix(out, MOSS, ramp(n[:, 2], 0.3, 0.9) * ramp(lumps(p * 7, 6), 0.5, 0.62))
        return mix(out, out * 0.6, ramp(-n[:, 2], 0, 1))
    front(squash_local(rough(f, 0.006, 16), (x, y, z), q, (1.25, 1.25, 1.25)), (x - 1.1, y - 1.1, z - 0.05), (x + 1.1, y + 1.1, z + 1.25), 0.026, col, stone)
    top = v(x, y, z) + q @ v(0.33, 0, 0.88) * 1.25
    yuzu_fruit(*top, 0.115, paintm)
    solid(squash_local(egg((0.07, 0, 0), (0.08, 0.04, 0.012)), top + v(0, 0, 0.12), rot(0, -20, 200)), top - 0.05 + v(-0.15, -0.1, 0.05), top + 0.25, 0.012, hexc("#5e9440"), paintm)


def yuzu_fruit(x, y, z, r, mat):
    front(rough(egg((x, y, z), (r, r, r * 0.9)), r * 0.04, 55), (x - r * 1.3, y - r * 1.3, z - r * 1.3), (x + r * 1.3, y + r * 1.3, z + r * 1.3), r * 0.2,
          lambda p, n: mix(np.tile(hexc("#f3c02e"), (len(p), 1)), hexc("#d48f1f"), ramp(-n[:, 2], -0.2, 1)), mat)


def maple(x, y, z, high, wood, leaf, seed, lean=0.2):
    pts = [(x, y, z - 0.1), (x + 0.10 * lean * high, y, z + high * 0.22), (x - 0.10 * lean * high, y + 0.05, z + high * 0.42), (x + 0.3 * lean * high, y, z + high * 0.66)]
    limbs = [path(pts, [high * 0.050, high * 0.038, high * 0.030, high * 0.018])]
    crowns = [(pts[3][0], y, z + high * 0.80, high * 0.27)]
    for a, b, t in ((-0.34, 0.66, 0.24), (0.42, 0.62, 0.22), (-0.16, 0.86, 0.22), (0.24, 0.90, 0.20), (0.05, 0.60, 0.20)):
        at = (x + a * high, y + (0.10 if a > 0 else -0.10) * high, z + b * high)
        limbs.append(cap(pts[2], at, high * 0.022, high * 0.010))
        crowns.append((*at, high * t))
    front(rough(add(0.04, *limbs), 0.012, 12), (x - high * 0.6, y - high * 0.35, z - 0.15), (x + high * 0.65, y + high * 0.35, z + high * 0.95), 0.035,
          lambda p, n: mix(np.tile(hexc("#5b4637"), (len(p), 1)), hexc("#3a2c24"), ramp(lumps(p * v(16, 16, 3), 2), 0.4, 0.7)), wood)
    leaves(crowns, 620, 0.075, MAPLE, leaf, seed, 0.70, 0.12)


def torii(x, y, z, high, mat):
    w = high * 0.52
    for k in (-1, 1):
        beam((x + k * w * 1.08, y, z), (x + k * w, y, z + high * 0.92), high * 0.075, RED, mat, 0.02)
        block((x + k * w * 1.08 - high * 0.055, y - high * 0.055, z - 0.05), (x + k * w * 1.08 + high * 0.055, y + high * 0.055, z + high * 0.07), INK, mat, 0.01)
    block((x - w * 1.35, y - high * 0.03, z + high * 0.68), (x + w * 1.35, y + high * 0.03, z + high * 0.75), RED, mat, 0.01)
    block((x - high * 0.04, y - high * 0.035, z + high * 0.75), (x + high * 0.04, y + high * 0.035, z + high * 0.90), INK, mat, 0.01)
    last = None
    for t in np.linspace(-1, 1, 9):
        at = (x + t * w * 1.62, y, z + high * (0.95 + 0.06 * t * t))
        if last:
            beam(last, at, high * 0.085, RED, mat, 0.0, high * 0.07)
            beam(v(*last) + v(0, 0, high * 0.05), v(*at) + v(0, 0, high * 0.05), high * 0.11, INK, mat, 0.0, high * 0.04)
        last = at


def needle(x, y, top, r, seed, far, leaf, wood, trees=2):
    """A needle of rock that comes up out of the mist, with pines on it."""
    low = -15.0
    f = squash_local(cap((0, 0, low), (0, 0, top - r * 0.25), r * 1.12, r * 0.80), (x, y, 0), rot(0, 0, seed * 40), (1.0, 0.8, 1.0))
    f = both(f, plane((x, y, top + r * 0.08), (0.05, 0, 1)), r * 0.28)
    size = (r * 0.80, r * 0.80, r * 1.25)
    front(rock(f, size, r * 0.12, seed), (x - r * 1.35, y - r * 1.2, low), (x + r * 1.35, y + r * 0.4, top + 0.4), r * 0.085, rock_paint(size, seed, top, r * 1.1), far)
    g = np.random.default_rng(seed)
    for i in range(trees):
        pine(x + g.uniform(-0.45, 0.45) * r, y - 0.25 * r + 0.1 * i, top - 0.12 * r, r * g.uniform(0.85, 1.25), leaf, wood, seed * 7 + i, lean=g.uniform(-0.25, 0.25))
    leaves([(x + g.uniform(-0.6, 0.6) * r, y - 0.35 * r, top - 0.03 * r, r * 0.18) for _ in range(4)], 900 / (r * r), r * 0.05, FERN, leaf, seed + 90, 0.6)


def mountains(y, high, seed, snow, base, far):
    """A range with snow on it, as one rough sheet."""
    xs, ys = np.arange(-112, 112.1, 1.6), np.linspace(-20, 12, 22)
    gx, gy = np.meshgrid(xs, ys)
    p = np.stack([gx.ravel() / 26.0, np.zeros(gx.size), np.zeros(gx.size)], axis=1)
    peak = 0.45 + 0.75 * lumps(p, seed) + 0.35 * lumps(p * 2.7, seed + 1)
    q = np.stack([gx.ravel() / 7.0, gy.ravel() / 7.0, np.zeros(gx.size)], axis=1)
    near = 1 - np.abs(gy.ravel()) / 21.0
    ridge = np.abs(lumps(q, seed + 2) - 0.5) * 2 + 0.5 * np.abs(lumps(q * 2.3, seed + 3) - 0.5) * 2
    z = -14 + (high + 14) * np.clip(peak * near ** 0.8 - 0.30 * ridge * (1.2 - near), 0, 2) / 1.25
    n = len(xs)
    faces = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(ys) - 1) for i in range(n - 1)]
    verts = np.stack([gx.ravel(), y + gy.ravel(), z], axis=1)
    ob = poly("Range", verts, faces)
    ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
    c = mix(np.tile(base, (len(z), 1)), base * 0.72, ramp(ridge, 0.2, 0.9))
    paint(ob, np.clip(mix(c, hexc("#f3f6f7"), ramp(z - 2.2 * ridge + 2.0 * lumps(q * 3, seed + 4), snow - 1.0, snow + 1.6)), 0, 1))
    put(ob, far)


def build(DATA):
    wood = material("Wood", 0.82)
    stone = material("Stone", 0.92)
    paintm = material("Lacquer", 0.6)
    tile = material("Tile", 0.75)
    cloth = material("Cloth", 0.95)
    leaf = material("Leaf", 0.9)
    lamp = material("LampGlow", 0.6, glow=(1.0, 0.62, 0.25))
    water = material("Water", 0.1)
    fall = material("Fall", 0.3)
    far = material("Far", 0.95)
    far_leaf = material("FarLeaf", 0.95)

    b = DATA["solids"][0]
    L, R = b["left"] * S, b["right"] * S
    BACK = 1.35
    r = np.random.default_rng(4)

    # --- The deck: boards from front to back, on a beam with the ends of the joists under it ---
    n = int(round((R - L - 0.44) / 0.29))
    wide = (R - L - 0.44) / n
    for i in range(n):
        x = L + 0.22 + i * wide
        tone = WOOD * r.uniform(0.84, 1.10) * v(1, r.uniform(0.96, 1.03), r.uniform(0.93, 1.05))
        solid(box((x + wide / 2, (NEAR + BACK) / 2, -0.040 - r.uniform(0, 0.006)), (wide / 2 - 0.008, (BACK - NEAR) / 2 - r.uniform(0, 0.02), 0.040), None, 0.012),
              (x - 0.02, NEAR - 0.05, -0.12), (x + wide + 0.02, BACK + 0.05, 0.03), 0.04, grain(tone, i), wood)
        for y in (NEAR + 0.10, BACK - 0.12):
            for k in (0.3, 0.7):
                block((x + wide * k - 0.012, y - 0.012, -0.02), (x + wide * k + 0.012, y + 0.012, HAIR), hexc("#3a2a1e"), wood, 0)
    block((L + 0.1, NEAR + 0.1, -0.30), (R - 0.1, BACK - 0.04, -0.07), WOOD_D * 0.5, wood, 0)
    block((L + 0.02, NEAR + 0.03, -0.34), (R - 0.02, NEAR + 0.26, -0.08), WOOD_D * 1.25, wood, 0.02)
    block((L + 0.02, NEAR + 0.015, -0.225), (R - 0.02, NEAR + 0.05, -0.195), WOOD_D * 0.8, wood, 0)
    for x in np.arange(L + 0.55, R - 0.3, 0.78):
        block((x - 0.085, NEAR - 0.02, -0.50), (x + 0.085, NEAR + 0.5, -0.335), WOOD, wood, 0.015)
        block((x - 0.065, NEAR - 0.03, -0.482), (x + 0.065, NEAR, -0.353), WOOD_L, wood, 0.01)
    for k, x in ((1, L), (-1, R)):
        # Red ends with brass on the corners: this is as far as the floor goes.
        a, z = sorted((x, x + 0.22 * k))
        block((a, NEAR, -0.36), (z, BACK, HAIR), RED, paintm, 0.02)
        a, z = sorted((x - 0.004 * k, x + 0.235 * k))
        for y in (NEAR - 0.006, -0.09, BACK - 0.16):
            block((a, y, -0.366), (z, y + 0.17, HAIR + 0.004), GOLD, paintm, 0.012)

    # --- The cliff ---
    size = (2.1, 2.1, 1.25)
    f = box((0, 1.9, -6.6), (R - 0.02, 2.86, 6.18), None, 0.10)
    f = cut(f, box((-2.75, -1.0, -0.72), (0.62, 0.55, 0.20), None, 0.08), 0.06)
    front(rock(f, size, 0.15, 11), (L - 0.1, -1.2, -12.4), (R + 0.1, 4.4, -0.30), 0.085, rock_paint(size, 11, -0.4, 1.5), stone)
    # Water comes out of the rock under the deck and falls into the mist.
    sheet([(-3.22, NEAR + 0.02, -12.2), (-2.28, NEAR + 0.02, -12.2), (-2.34, NEAR + 0.02, -0.80), (-3.16, NEAR + 0.02, -0.80)], hexc("#dff1f3"), fall)
    sheet([(-3.16, NEAR + 0.02, -0.80), (-2.34, NEAR + 0.02, -0.80), (-2.36, NEAR + 0.6, -0.74), (-3.14, NEAR + 0.6, -0.74)], hexc("#dff1f3"), fall)
    for x, z, s in ((-3.40, -0.92, 0.20), (-2.10, -0.90, 0.22), (-2.95, -0.93, 0.13), (-2.48, -0.95, 0.12)):
        front(rough(egg((x, NEAR + 0.10, z), (s, 0.18, s * 0.72)), 0.02, 8, x), (x - 0.35, NEAR - 0.2, z - 0.3), (x + 0.35, NEAR + 0.4, z + 0.3), 0.035, rock_paint(size, 3, z + 0.4, 0.8), stone)
    tufts = []
    for x in r.uniform(L + 0.25, R - 0.25, 34):
        if not -3.5 < x < -1.9:
            tufts.append((x, NEAR + 0.02, -0.62 - r.uniform(0, 0.10), r.uniform(0.13, 0.24)))
    for _ in range(16):
        x, z = r.uniform(L + 0.4, R - 0.4), -r.uniform(1.4, 7.5)
        if not -3.5 < x < -1.9:
            tufts.append((x, NEAR + 0.05, z, r.uniform(0.12, 0.26)))
    leaves(tufts, 1500, 0.07, FERN, leaf, 5, 0.55, 0.6)

    # --- The garden behind it ---
    front(rough(box((0, 3.75, -0.31), (R - 0.05, 2.42, 0.30), None, 0.05), 0.012, 5), (L - 0.05, 1.25, -0.7), (R + 0.05, 6.3, 0.05), 0.09,
          lambda p, n: mix(mix(np.tile(hexc("#7f9150"), (len(p), 1)), hexc("#5f7a3f"), ramp(lumps(p * 1.6, 21), 0.35, 0.65)), hexc("#b3a883"), ramp(lumps(p * 0.8, 22) - 0.12 * np.abs(p[:, 0] + 4.2), 0.42, 0.55)), stone)
    pool = [(1.05, 2.95, 3.05, 1.10)]
    px, py, pw, pd = pool[0]
    ring_ = np.linspace(0, 2 * math.pi, 26, endpoint=False)
    for i, t in enumerate(ring_):
        s = r.uniform(0.20, 0.32) * (0.72 if math.sin(t) < 0 else 1.1)
        c = (px + pw * math.cos(t), py + pd * math.sin(t), 0.05)
        front(rough(egg(c, (s * 1.35, s, s * 0.85), rot(0, 0, r.uniform(0, 180))), 0.02, 7, i), v(*c) - s * 1.6, v(*c) + s * 1.6, 0.04, rock_paint((0.8, 0.8, 0.8), i, 0.26, 0.10), stone)
    k = 36
    verts = [(px, py, 0.15)] + [(px + pw * math.cos(2 * math.pi * i / k), py + pd * math.sin(2 * math.pi * i / k), 0.15) for i in range(k)]
    ob = poly("Pool", verts, [(0, i + 1, (i + 1) % k + 1) for i in range(k)])
    paint(ob, np.tile(hexc("#5fb3b0"), (len(verts), 1)))
    put(ob, water)
    for _ in range(9):
        t, d = r.uniform(0, 6.28), math.sqrt(r.uniform(0.05, 0.62))
        yuzu_fruit(px + pw * d * math.cos(t), py + pd * d * math.sin(t), 0.18, 0.085, paintm)
    # The upper pool spills over into this one.
    f = box((1.5, 4.95, 0.32), (1.9, 0.72, 0.66), None, 0.25)
    front(rock(f, (0.55, 0.55, 0.42), 0.10, 31), (-0.6, 4.1, -0.1), (3.6, 5.9, 1.1), 0.045, rock_paint((0.55, 0.55, 0.42), 31, 1.05, 0.35), stone)
    sheet([(0.92, 4.20, 0.12), (1.72, 4.20, 0.12), (1.66, 4.27, 0.93), (0.98, 4.27, 0.93)], hexc("#dff1f3"), fall)
    stone_capybara(2.75, 4.75, 0.90, stone, paintm)
    bath_house(-4.05, 4.15, wood, tile, cloth, lamp)
    stone_lantern(-2.25, 1.95, stone, lamp, 1.05)
    stone_lantern(4.65, 1.95, stone, lamp, 0.95)
    maple(4.75, 4.0, 0.0, 3.5, wood, leaf, 8)
    maple(-1.55, 5.55, 0.0, 2.7, wood, leaf, 9, -0.25)
    bushes = [(x, y, 0.10, s) for x, y, s in ((-5.6, 2.2, 0.30), (-2.6, 5.4, 0.36), (3.75, 5.3, 0.40), (5.55, 2.6, 0.30), (5.3, 5.2, 0.42), (-0.6, 4.6, 0.28))]
    leaves(bushes, 1100, 0.06, FERN, leaf, 12, 0.7)

    # --- Far off ---
    needle(-15.5, 21.0, 2.6, 2.9, 2, far, far_leaf, far, 3)
    needle(12.5, 17.0, -1.2, 2.7, 3, far, far_leaf, far, 0)
    pine(13.9, 17.2, -1.5, 2.3, far_leaf, far, 23, lean=0.3)
    torii(12.0, 16.6, -1.42, 2.5, far)
    needle(-7.5, 33.0, -0.5, 2.6, 5, far, far_leaf, far, 2)
    needle(24.0, 36.0, 6.0, 4.4, 6, far, far_leaf, far, 3)
    needle(4.0, 48.0, 3.0, 4.2, 7, far, far_leaf, far, 3)
    needle(-31.0, 44.0, 8.5, 5.6, 8, far, far_leaf, far, 3)
    needle(44.0, 58.0, 10.0, 7.0, 9, far, far_leaf, far, 3)
    mountains(92.0, 17.0, 3, 6.0, hexc("#6f8791"), far)
    mountains(128.0, 32.0, 8, 12.0, hexc("#7e95a3"), far)
