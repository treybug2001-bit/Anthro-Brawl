"""The midnight rooftop: a helipad on top of a glass tower, with the city all round it. Two platforms ride up
and down on masts, the third one hovers from side to side."""
from scenery import *

DECK, DECK_L, STEEL_, STEEL_D, RIB = hexc("#3c4252"), hexc("#4c5366"), hexc("#2c3140"), hexc("#1b1e29"), hexc("#566078")
WHITE, YELLOW, BLACK, PURPLE = hexc("#dfe3ea"), hexc("#f0b429"), hexc("#16171d"), hexc("#7a3fc0")
CYAN, PINK = hexc("#28b8e0"), hexc("#f0307c")


def city_block(x, y, wide, deep, top, kind, color, city):
    """One tower block. Its number tells view/city.gdshader which windows it has."""
    ob = block((x - wide / 2, y - deep / 2, -18), (x + wide / 2, y + deep / 2, top), color, city, 0)
    layer = ob.data.uv_layers.new(name="UVMap")
    for d in layer.data:
        d.uv = (kind, 0.0)
    return ob


def skyline(city, dark, cyan, pink):
    r = np.random.default_rng(12)
    tones = [hexc(c) for c in ("#232842", "#1d2236", "#2c2844", "#28324a", "#1a2030")]
    kind = 0
    rows = [(15, 24, 13, -7.0, -2.5, 30), (27, 38, 17, -4.0, 3.5, 52), (44, 58, 22, 0.0, 9.0, 84), (68, 88, 26, 4.0, 17.0, 124), (100, 125, 30, 8.0, 24.0, 170)]
    for near, away, count, low, high, span in rows:
        for i in range(count):
            x = (i + 0.5) / count * span - span / 2 + r.uniform(-0.3, 0.3) * span / count
            y = r.uniform(near, away)
            # Lower in the middle, where the fighters are.
            rise = 0.25 + 0.75 * min(abs(x) / (span * 0.38), 1.0)
            top = low + (high - low) * r.uniform(0.35, 1.0) * rise
            w, d = r.uniform(0.62, 1.05) * span / count, r.uniform(3.0, 5.5)
            tone = tones[r.integers(len(tones))] * r.uniform(0.85, 1.15)
            kind += 1
            city_block(x, y, w, d, top, kind, tone, city)
            shape = r.random()
            if shape < 0.45:
                # A narrower storey or two on top.
                city_block(x + r.uniform(-0.1, 0.1) * w, y, w * 0.68, d * 0.7, top + r.uniform(0.10, 0.20) * w * 2.2, kind, tone * 1.05, city)
            elif shape < 0.7:
                block((x - w * 0.2, y - 0.6, top), (x + w * 0.1, y + 0.6, top + w * 0.14), tone * 0.7, dark, 0)
                block((x + w * 0.22, y - 0.3, top), (x + w * 0.34, y + 0.3, top + w * 0.09), tone * 0.6, dark, 0)
            if r.random() < 0.35:
                h = w * r.uniform(0.5, 1.1)
                block((x - 0.03 * w, y - 0.1, top), (x + 0.01 * w, y + 0.1, top + h), tone * 0.55, dark, 0)
            if near > 20 and r.random() < 0.20:
                # A line of light round the roof, or down a corner.
                pick = r.integers(2)
                lamp, tint = (cyan, pink)[pick], (CYAN, PINK)[pick]
                t = w * 0.016
                if r.random() < 0.5:
                    block((x - w / 2 - t, y - d / 2 - t, top - t * 3), (x + w / 2 + t, y - d / 2, top - t), tint, lamp, 0)
                else:
                    block((x + w / 2 - t, y - d / 2 - t, top - w * 1.6), (x + w / 2 + t, y - d / 2, top), tint, lamp, 0)


def mast(x, y, high, steel, paintm):
    """The lattice that a lift climbs."""
    w = 0.17
    for a in (-1, 1):
        for b_ in (-1, 1):
            beam((x + a * w, y + b_ * w, 0), (x + a * w, y + b_ * w, high), 0.045, YELLOW * 0.72, paintm)
    n = int(high / 0.42)
    for i in range(n):
        z0, z1 = high * i / n, high * (i + 1) / n
        for b_ in (-1, 1):
            beam((x - w, y + b_ * w, z1), (x + w, y + b_ * w, z1), 0.028, YELLOW * 0.62, paintm)
            s = 1 if i % 2 else -1
            beam((x - w * s, y + b_ * w, z0), (x + w * s, y + b_ * w, z1), 0.024, YELLOW * 0.55, paintm)
    block((x - 0.34, y - 0.34, 0), (x + 0.34, y + 0.34, 0.12), STEEL_D, steel, 0.02)
    block((x - 0.24, y - 0.24, high), (x + 0.24, y + 0.24, high + 0.10), STEEL_, steel, 0.02)
    beam((x, y, high), (x, y, high + 0.34), 0.03, STEEL_D, steel)


def helicopter(x, y, yaw, paintm, steel, glass, purple):
    q = rot(0, 0, yaw)
    o = v(x, y, 0.80)
    body = add(0.10, egg((0.10, 0, 0), (1.02, 0.44, 0.48)), cap((-0.45, 0, 0.16), (-2.25, 0, 0.30), 0.20, 0.075), box((-0.12, 0, 0.44), (0.46, 0.20, 0.14), None, 0.10))
    tail = add(0.03, box((-2.32, 0, 0.52), (0.15, 0.025, 0.34), rot(0, -22, 0), 0.02), box((-1.95, 0, 0.29), (0.11, 0.42, 0.018), None, 0.015))

    def col(p, n):
        l = (p - o) @ q
        c = mix(np.tile(hexc("#23252e"), (len(p), 1)), hexc("#3a3e4b"), ramp(n[:, 2], 0.2, 1.0) * 0.8)
        # A purple stripe, like the trail of a certain sword.
        line = 1 - ramp(np.abs(l[:, 2] - 0.02 - 0.10 * np.maximum(-l[:, 0], 0)), 0.030, 0.042)
        c = mix(c, PURPLE, line * (l[:, 0] < 0.62))
        door = np.maximum(np.abs(l[:, 0] - 0.02) - 0.30, np.abs(l[:, 2] - 0.02) - 0.34)
        c = mix(c, BLACK, 1 - ramp(np.abs(door), 0.006, 0.016))
        return mix(c, c * 0.55, ramp(-n[:, 2], 0, 1))
    solid(squash_local(add(0.05, body, tail), o, q), o - v(2.8, 2.8, 0.6), o + v(2.8, 2.8, 1.05), 0.034, col, paintm)
    pane = both(egg((0.13, 0, 0.02), (1.02, 0.452, 0.49)), add(0, box((0.82, 0, 0.18), (0.36, 0.6, 0.25), rot(0, 14, 0), 0.05), box((0.02, 0, 0.17), (0.22, 0.6, 0.13), None, 0.03)), 0.02)
    solid(squash_local(pane, o, q), o - 1.3, o + 1.3, 0.026, hexc("#6fa9c8"), glass)
    legs = []
    for k in (-1, 1):
        legs += [cap((0.92, 0.44 * k, -0.72), (-0.78, 0.44 * k, -0.76), 0.034), cap((0.92, 0.44 * k, -0.72), (1.06, 0.44 * k, -0.63), 0.034)]
        legs += [cap((a, 0.26 * k, -0.32), (a, 0.44 * k, -0.74), 0.026) for a in (0.50, -0.42)]
    legs += [cap((-0.12, 0, 0.5), (-0.12, 0, 0.80), 0.045), disc((-0.12, 0, 0.80), 0.10, 0.05, None, 0.02)]
    solid(squash_local(add(0.01, *legs), o, q), o - v(1.3, 1.3, 0.82), o + v(1.3, 1.3, 0.95), 0.024, hexc("#454a58"), steel)
    # The blades hang a little, and lie away from the camera, so nobody takes them for a platform.
    hub = o + q @ v(-0.12, 0, 0.82)
    for k in (-1, 1):
        last = hub
        for t in (0.35, 0.7, 1.0):
            at = hub + k * v(0.55, 1.95, 0) * t - v(0, 0, 0.13 * t * t)
            beam(last, at, 0.13, hexc("#33363f"), steel, 0, 0.02)
            last = at
    solid(squash_local(disc((-2.32, -0.07, 0.52), 0.26, 0.012, rot(90, 0, 0)), o, q), o - 2.9, o + 2.9, 0.045, hexc("#3c404c"), steel)
    beam(o + q @ v(0.62, 0.30, -0.30), o + q @ v(0.66, 0.31, -0.33), 0.09, PURPLE, purple)


def neon_sign(x, y, z, cyan, pink, green, steel):
    """A martini glass with an olive in it, up on a frame. Somebody up here likes them shaken."""
    for k in (-0.62, 0.62):
        beam((x + k, y + 0.10, 0), (x + k, y + 0.10, z + 1.95), 0.06, STEEL_D, steel)
        beam((x + k, y + 0.10, z * 0.9), (x + k, y + 0.9, 0), 0.045, STEEL_D, steel)
    for t in (z + 0.02, z + 0.98, z + 1.90):
        beam((x - 0.72, y + 0.09, t), (x + 0.72, y + 0.09, t), 0.045, STEEL_D, steel)
    tube = 0.030

    def neon(points, mat, color):
        pts = [(x + a, y, z + b_) for a, b_ in points]
        lo, hi = np.min(pts, axis=0) - 0.08, np.max(pts, axis=0) + 0.08
        solid(path(pts, [tube] * len(pts)), lo, hi, 0.016, color, mat)
    neon([(-0.62, 1.72), (0.62, 1.72), (0.0, 0.92), (-0.62, 1.72)], cyan, CYAN)
    neon([(0.0, 0.92), (0.0, 0.22)], cyan, CYAN)
    neon([(-0.36, 0.14), (-0.16, 0.20), (0.16, 0.20), (0.36, 0.14)], cyan, CYAN)
    neon([(-0.42, 1.47), (0.42, 1.47)], pink, PINK)
    neon([(-0.16, 1.24), (0.44, 2.00)], pink, PINK)
    neon([(0.11 + 0.11 * math.cos(t), 1.59 + 0.11 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)], green, hexc("#59d038"))


def build(DATA):
    paintm = material("DeckPaint", 0.72)
    steel = material("Steel", 0.55, 0.3)
    glass = material("Glass", 0.12, 0.4)
    warm = material("WarmWindow", 0.6, glow=(0.36, 0.17, 0.05))
    cool = material("CoolWindow", 0.6, glow=(0.04, 0.15, 0.24))
    cyan = material("NeonCyan", 0.5, glow=(0.0, 0.55, 0.80))
    pink = material("NeonPink", 0.5, glow=(1.0, 0.01, 0.30))
    green = material("NeonGreen", 0.5, glow=(0.12, 0.75, 0.03))
    amber = material("LampGlow", 0.4, glow=(1.0, 0.45, 0.08))
    purple = material("PurpleGlow", 0.4, glow=(0.40, 0.08, 1.0))
    city = material("City", 0.9)
    dark = material("Far", 0.95)

    b, under = DATA["solids"]
    L, R, B = b["left"] * S, b["right"] * S, b["bottom"] * S
    TL, TR = under["left"] * S, under["right"] * S
    FAR = 5.3
    r = np.random.default_rng(3)

    # --- The roof: exactly the collision box below the plane of play ---
    block((L, NEAR, B + 0.10), (R, FAR, -0.20), STEEL_, steel, 0.03)
    block((L + 0.10, NEAR + 0.12, B), (R - 0.10, FAR - 0.3, B + 0.12), STEEL_D, steel, 0.02)
    wide = 1.2
    for i in range(int(round((R - L) / wide))):
        for j in range(5):
            y0 = NEAR + j * (FAR - NEAR) / 5
            tone = DECK * r.uniform(0.86, 1.12)
            block((L + i * wide + 0.008, y0 + 0.008, -0.22), (L + (i + 1) * wide - 0.008, y0 + (FAR - NEAR) / 5 - 0.008, 0.0), tone, paintm, 0.012)
    block((L + 0.01, NEAR + 0.01, -0.21), (R - 0.01, FAR - 0.01, -0.02), STEEL_D, steel, 0)
    # The front: panels between ribs, and a line of light under the edge.
    for x in np.arange(L + 0.6, R - 0.1, 1.2):
        block((x - 0.05, NEAR - 0.045, B + 0.10), (x + 0.05, NEAR + 0.04, -0.36), RIB * 0.8, steel, 0.015)
    for x in np.arange(L + 1.2, R - 0.6, 1.2):
        if int(round((x - L) / 1.2)) % 2:
            for k in range(3):
                block((x - 0.40, NEAR - 0.015, -0.78 - k * 0.16), (x + 0.40, NEAR + 0.03, -0.70 - k * 0.16), STEEL_D, steel, 0.008)
        else:
            block((x - 0.42, NEAR - 0.02, -1.16), (x + 0.42, NEAR + 0.03, -0.64), STEEL_ * 1.25, steel, 0.02)
    block((L + 0.02, NEAR - 0.05, -0.36), (R - 0.02, NEAR + 0.04, -0.22), RIB, steel, 0.02)
    block((L + 0.26, NEAR - 0.056, -0.315), (R - 0.26, NEAR - 0.04, -0.265), CYAN, cyan, 0)
    block((L + 0.02, NEAR - 0.04, B + 0.10), (R - 0.02, NEAR + 0.04, B + 0.22), RIB * 0.7, steel, 0.02)
    for k, x0 in ((1, L), (-1, R)):
        # Where the floor ends: stripes on the top, and a light on the corner.
        for i in range(14):
            w = (FAR - NEAR - 0.02) / 14
            y = NEAR + 0.01 + i * w
            a, z = sorted((x0, x0 + 0.30 * k))
            block((a, y, -0.21), (z, y + w, HAIR), YELLOW if i % 2 == 0 else BLACK, paintm, 0)
        a, z = sorted((x0, x0 + 0.17 * k))
        block((a, NEAR - 0.052, -0.36), (z, NEAR + 0.05, HAIR), YELLOW, paintm, 0.015)
        a, z = sorted((x0 + 0.045 * k, x0 + 0.125 * k))
        block((a, NEAR - 0.06, -0.31), (z, NEAR - 0.04, -0.06), WHITE, amber, 0)
    # Paint: the ring and the H of the helipad, and lines along both sides.
    cx, cy = 3.0, 2.75
    n = 48
    verts, faces = [], []
    for i in range(n):
        t = 2 * math.pi * i / n
        for rad in (2.05, 2.25):
            verts.append((cx + rad * 1.12 * math.cos(t), cy + rad * math.sin(t), HAIR))
        faces.append((2 * i, 2 * i + 1, (2 * i + 3) % (2 * n), (2 * i + 2) % (2 * n)))
    ob = poly("Ring", verts, faces)
    paint(ob, np.tile(WHITE * 0.9, (len(verts), 1)))
    put(ob, paintm)
    for x in (-0.62, 0.62):
        block((cx + x - 0.13, cy - 1.0, -0.02), (cx + x + 0.13, cy + 1.0, HAIR), WHITE * 0.9, paintm, 0)
    block((cx - 0.62, cy - 0.13, -0.02), (cx + 0.62, cy + 0.13, HAIR), WHITE * 0.9, paintm, 0)
    for x in np.arange(L + 0.8, R - 0.9, 1.05):
        block((x, NEAR + 0.20, -0.02), (x + 0.62, NEAR + 0.27, HAIR), WHITE * 0.8, paintm, 0)
    for i in range(16):
        t = 2 * math.pi * i / 16
        c = (cx + 2.42 * 1.12 * math.cos(t), cy + 2.42 * math.sin(t))
        if c[1] > 0.7 or c[1] < -0.6:
            block((c[0] - 0.045, c[1] - 0.045, -0.02), (c[0] + 0.045, c[1] + 0.045, 0.05), CYAN, cyan, 0.01)

    # --- The tower under it ---
    front = NEAR + 0.45
    block((TL + 0.03, front + 0.06, -12.6), (TR - 0.03, FAR - 0.8, B + 0.05), STEEL_D, steel, 0)
    columns, storey = 10, 1.28
    step = (TR - TL) / columns
    for j in range(9):
        z1 = B - 0.20 - j * storey
        z0 = z1 - storey + 0.26
        busy = r.random() < 0.35
        for i in range(columns):
            a = TL + i * step
            lit = r.random()
            mat = warm if lit < (0.62 if busy else 0.22) else cool if lit < (0.72 if busy else 0.30) else glass
            tone = hexc("#e0a35c") if mat is warm else hexc("#6fb2d0") if mat is cool else hexc("#34506c") * r.uniform(0.7, 1.2)
            sheet([(a, front + 0.05, z0), (a + step, front + 0.05, z0), (a + step, front + 0.05, z1), (a, front + 0.05, z1)], tone, mat)
            if mat is not glass:
                # Blinds, a desk, somebody working late.
                drop = r.uniform(0.0, 0.7) * (z1 - z0)
                block((a, front + 0.03, z1 - drop), (a + step, front + 0.045, z1), hexc("#6b5a49") if mat is warm else hexc("#4a5b6b"), dark, 0)
                block((a + 0.08, front + 0.03, z0), (a + step * r.uniform(0.4, 0.9), front + 0.045, z0 + r.uniform(0.18, 0.34)), hexc("#2a2430"), dark, 0)
                if r.random() < 0.30 and drop < 0.45:
                    m = a + step * r.uniform(0.3, 0.7)
                    solid(add(0.03, ball((m, front + 0.03, z0 + 0.62), 0.085), egg((m, front + 0.03, z0 + 0.36), (0.16, 0.02, 0.24))), (m - 0.25, front - 0.02, z0), (m + 0.25, front + 0.1, z0 + 0.8), 0.03, hexc("#1d1a22"), dark)
        block((TL, front - 0.02, z0 - 0.28), (TR, front + 0.08, z0 + 0.01), STEEL_ * 1.1, steel, 0.02)
    for i in range(columns + 1):
        x = TL + i * step
        x = min(max(x, TL + 0.05), TR - 0.05)
        block((x - 0.05, front - 0.07, -12.6), (x + 0.05, front + 0.08, B + 0.02), RIB * 0.75, steel, 0.012)
    for k, x0, x1 in ((1, TR, R), (-1, TL, L)):
        for y in (0.95, 3.4):
            beam((x0 - 0.05 * k, y, B - 2.0), (x1 - 0.55 * k, y, B - 0.02), 0.20, RIB * 0.7, steel, 0.02)
            beam((x0 - 0.05 * k, y, B - 0.9), (x0 + 1.5 * k, y, B - 0.02), 0.13, RIB * 0.6, steel, 0.02)
        for x in (x0 + 0.75 * k, x0 + 2.2 * k):
            block((x - 0.22, NEAR + 0.5, B - 0.05), (x + 0.22, NEAR + 0.75, B + 0.02), WHITE, amber, 0.01)

    # --- What stands on the roof, well behind the fighters ---
    block((L + 0.05, FAR - 0.12, 0.0), (R - 0.05, FAR, 0.42), STEEL_ * 1.15, steel, 0.02)
    for x in np.arange(L + 0.35, R, 1.13):
        block((x - 0.03, FAR - 0.10, 0.42), (x + 0.03, FAR - 0.04, 0.86), RIB, steel, 0)
    block((L + 0.05, FAR - 0.10, 0.83), (R - 0.05, FAR - 0.04, 0.88), RIB, steel, 0)
    # The way up here, with a lamp over the door.
    x, y = -7.05, 3.9
    block((x - 0.95, y - 0.75, 0), (x + 0.95, y + 0.9, 1.85), hexc("#4a5062"), paintm, 0.03)
    block((x - 1.05, y - 0.88, 1.85), (x + 1.05, y + 1.0, 1.98), STEEL_, steel, 0.02)
    block((x - 0.42, y - 0.78, 0.02), (x + 0.36, y - 0.74, 1.42), hexc("#7a2f38"), paintm, 0.01)
    block((x - 0.14, y - 0.795, 0.92), (x + 0.08, y - 0.77, 1.18), hexc("#ffd9a0"), warm, 0)
    block((x + 0.24, y - 0.80, 0.62), (x + 0.30, y - 0.76, 0.78), WHITE, steel, 0)
    block((x - 0.20, y - 0.92, 1.55), (x + 0.14, y - 0.74, 1.63), STEEL_D, steel, 0.01)
    block((x - 0.16, y - 0.90, 1.515), (x + 0.10, y - 0.78, 1.55), WHITE, amber, 0)
    for i in range(4):
        block((x + 0.52, y - 0.77, 0.45 + i * 0.11), (x + 0.84, y - 0.74, 0.50 + i * 0.11), STEEL_D, steel, 0)
    # Air conditioning.
    for x, y, s in ((7.15, 3.9, 1.0), (6.15, 4.35, 0.8)):
        block((x - 0.52 * s, y - 0.42 * s, 0.10), (x + 0.52 * s, y + 0.42 * s, 0.98 * s), hexc("#737b8b"), paintm, 0.03)
        solid(cut(disc((x, y - 0.42 * s, 0.56 * s), 0.36 * s, 0.03, rot(90, 0, 0), 0.01), disc((x, y - 0.45 * s, 0.56 * s), 0.30 * s, 0.03, rot(90, 0, 0))), (x - 0.5, y - 0.6, 0.0), (x + 0.5, y - 0.2, 1.1), 0.022, STEEL_D, steel)
        for t in range(5):
            q = rot(0, t * 72, 0)
            beam(v(x, y - 0.44 * s, 0.56 * s), v(x, y - 0.44 * s, 0.56 * s) + q @ v(0, 0, 0.27 * s), 0.10 * s, RIB, steel, 0, 0.012)
        for t in (-0.4, 0.4):
            block((x + t * s - 0.05, y - 0.35 * s, 0), (x + t * s + 0.05, y + 0.35 * s, 0.11), STEEL_D, steel, 0)
    # A water tank on legs, as every roof in this town has one.
    x, y = -4.15, 4.35
    for a in (-0.42, 0.42):
        for c in (-0.42, 0.42):
            beam((x + a, y + c, 0), (x + a * 0.92, y + c * 0.92, 0.95), 0.06, STEEL_D, steel)
    beam((x - 0.42, y - 0.42, 0.1), (x + 0.40, y - 0.40, 0.9), 0.03, STEEL_D, steel)
    beam((x + 0.42, y - 0.42, 0.1), (x - 0.40, y - 0.40, 0.9), 0.03, STEEL_D, steel)

    def staves(p, n):
        t = np.arctan2(p[:, 1] - y, p[:, 0] - x) * 24 / (2 * math.pi)
        c = mix(np.tile(hexc("#a37a5c"), (len(p), 1)), hexc("#74513d"), lumps(np.stack([np.floor(t) * 3.7, np.zeros(len(p)), p[:, 2] * 0.6], axis=1), 2))
        c = mix(c, BLACK, (1 - ramp(np.abs(t - np.round(t)), 0.03, 0.10)) * 0.7)
        for z in (1.15, 1.55, 1.95):
            c = mix(c, RIB, 1 - ramp(np.abs(p[:, 2] - z), 0.018, 0.026))
        return c
    solid(disc((x, y, 1.55), 0.60, 0.60, None, 0.02), (x - 0.7, y - 0.7, 0.9), (x + 0.7, y + 0.7, 2.2), 0.03, staves, paintm)
    solid(both(squash(ball((x, y, 2.05), 0.72), (x, y, 2.05), (1, 1, 0.75)), plane((x, y, 2.14), (0, 0, -1))), (x - 0.8, y - 0.8, 2.05), (x + 0.8, y + 0.8, 2.7), 0.035, STEEL_ * 1.2, steel)
    neon_sign(-1.75, 4.5, 0.75, cyan, pink, green, steel)
    helicopter(cx + 0.15, cy + 0.35, 158, paintm, steel, glass, purple)
    for x, y, h in ((-5.7, 4.9, 2.6), (7.9, 4.8, 3.4)):
        beam((x, y, 0), (x, y, h), 0.05, RIB, steel)
        for i in range(3):
            beam((x - 0.3 + i * 0.07, y, h - 0.3 - i * 0.28), (x + 0.3 - i * 0.07, y, h - 0.3 - i * 0.28), 0.025, RIB, steel)

    # --- The platforms on the move ---
    for i, p in enumerate(DATA["platforms"]):
        w = (p["right"] - p["left"]) * S / 2
        lift = p["route"][0][0] == p["route"][1][0]
        if lift:
            mast((p["left"] + p["right"]) / 2 * S, 1.42, (p["y"] + p["route"][1][1]) * S + 0.55, steel, paintm)
        with platform(i):
            edge, tone = (amber, YELLOW) if lift else (cyan, hexc("#3f8fb0"))
            block((-w, -0.75, -0.11), (w, 0.95, 0.0), DECK_L, paintm, 0.02)
            for x in np.arange(-w + 0.45, w - 0.3, 0.45):
                block((x - 0.012, -0.70, -0.05), (x + 0.012, 0.90, HAIR * 0.5), STEEL_D, paintm, 0)
            for k in (-1, 1):
                a, z = sorted((k * w, k * (w - 0.24)))
                block((a, -0.756, -0.116), (z, 0.956, HAIR), tone, paintm, 0)
            block((-w + 0.34, -0.762, -0.080), (w - 0.34, -0.745, -0.038), hexc("#ffc56b") if lift else CYAN, edge, 0)
            if lift:
                block((-w + 0.12, -0.62, -0.20), (w - 0.12, 0.85, -0.10), STEEL_D, steel, 0.02)
                for k in (-1, 1):
                    beam((k * (w - 0.35), 0.5, -0.16), (k * 0.30, 0.98, -0.62), 0.07, RIB, steel, 0.01)
                    block((k * 0.30 - 0.06, 0.90, -0.70), (k * 0.30 + 0.06, 1.62, 0.28), STEEL_ * 1.3, steel, 0.015)
                block((-0.36, 1.14, -0.52), (0.36, 1.20, -0.40), STEEL_ * 1.3, steel, 0.01)
                block((-0.36, 1.14, 0.12), (0.36, 1.20, 0.24), STEEL_ * 1.3, steel, 0.01)
            else:
                solid(add(0.08, box((0, 0.1, -0.20), (0.80, 0.42, 0.085), None, 0.07), box((0, 0.1, -0.15), (w - 0.35, 0.16, 0.05), None, 0.04)), (-w, -0.5, -0.4), (w, 0.7, 0.0), 0.03, STEEL_ * 1.7, steel)
                for k in (-1, 1):
                    c = (k * (w - 0.62), 0.1, -0.235)
                    solid(cut(disc(c, 0.46, 0.085, None, 0.05), disc(c, 0.38, 0.2)), v(*c) - 0.6, v(*c) + 0.6, 0.028, hexc("#707b92"), steel)
                    solid(disc((c[0], c[1], c[2] - 0.075), 0.40, 0.034, None, 0.015), (c[0] - 0.5, c[1] - 0.5, c[2] - 0.16), (c[0] + 0.5, c[1] + 0.5, c[2] + 0.02), 0.026, CYAN, cyan)
                block((-0.09, -0.36, -0.29), (0.09, -0.30, -0.20), PINK, pink, 0.01)

    skyline(city, dark, cyan, pink)
