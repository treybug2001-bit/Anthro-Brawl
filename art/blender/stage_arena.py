"""Bruno's Ring: a wrestling ring in a full hall. The floor goes on past the sides of the picture. The ropes at the
sides are not in here: view/ropes.gd draws them, because they give way. The people are built once each, as Fan0 and so
on, and view/audience.gd seats them by the numbers in data/stages/arena.json."""
from scenery import *

TEAL, TEAL_D, GOLD, GOLD_D, CREAM = hexc("#128a93"), hexc("#0b4650"), hexc("#f2b52e"), hexc("#a8741a"), hexc("#efe6d2")
CANVAS, CANVAS_D, RED = hexc("#8c8376"), hexc("#6d6455"), hexc("#a3262e")
FLOOR, MAT, STEEL_, STEEL_D, BLACK = hexc("#2a262b"), hexc("#1d1b21"), hexc("#8b929c"), hexc("#3a3d47"), hexc("#121116")
WALL, STEP_, STEP_L = hexc("#231820"), hexc("#241d26"), hexc("#3a2c36")
WOOD, PAPER = hexc("#7d5433"), hexc("#efe9dc")

# --- The bull ---

HEAD = [(0, 0.50), (0.22, 0.49), (0.34, 0.40), (0.40, 0.22), (0.36, 0.04), (0.27, -0.20), (0.24, -0.42), (0.28, -0.56), (0.20, -0.72), (0, -0.78)]
EAR = [(0.42, 0.24), (0.70, 0.24), (0.86, 0.10), (0.66, 0.00), (0.40, 0.06)]
HORN = [(0.25, 0.52), (0.52, 0.55), (0.72, 0.70), (0.80, 0.94), (0.78, 1.20), (0.97, 0.94), (0.97, 0.64), (0.80, 0.41), (0.58, 0.30), (0.38, 0.30)]
EYE = [(0.09, 0.09), (0.28, 0.22), (0.28, 0.09), (0.15, 0.03)]
NOSE = [(0.06, -0.50), (0.15, -0.45), (0.17, -0.55), (0.10, -0.60)]


def plate(points, place, color, mat):
    """A flat shape. place() puts a point of it into the world."""
    ob = poly("Plate", [place(a, b) for a, b in points], [tuple(range(len(points)))])
    ob.data.polygons.foreach_set("use_smooth", [False])
    paint(ob, np.tile(v(*color), (len(points), 1)))
    return put(ob, mat)


def bull(place, head, horn, dark, ring_, mat):
    """The emblem. place(a, b, layer) puts a point into the world."""
    flat = lambda layer: lambda a, b: place(a, b, layer)
    both_ = lambda pts: pts + [(-a, b) for a, b in reversed(pts) if a > 0]
    for k in (1, -1):
        turn = (lambda pts: pts) if k > 0 else (lambda pts: [(-a, b) for a, b in reversed(pts)])
        plate(turn(EAR), flat(0), dark, mat)
        plate(turn(HORN), flat(1), horn, mat)
        plate(turn(EYE), flat(3), ring_, mat)
        plate(turn(NOSE), flat(3), dark * 0.4, mat)
    plate(list(reversed(both_(list(reversed(HEAD))))), flat(2), head, mat)
    # The ring in his nose.
    n = 14
    arc = [math.pi * (1.12 + 0.76 * i / n * 1.0) for i in range(n + 1)]
    arc = [(-0.16 + 2.76 * i / n + math.pi) for i in range(n + 1)]
    out = [(0.17 * math.cos(t), -0.70 + 0.19 * math.sin(t)) for t in arc]
    inn = [(0.115 * math.cos(t), -0.70 + 0.13 * math.sin(t)) for t in arc]
    plate(out + inn[::-1], flat(4), ring_, mat)


def upright(x, y, z, size):
    """The emblem on a wall that faces the camera."""
    return lambda a, b, layer: v(x + a * size, y - layer * 0.006, z + b * size)


def lying(x, y, size, deep):
    """The emblem on the floor."""
    return lambda a, b, layer: v(x + a * size, y + b * size * deep, HAIR * (1 + layer * 0.8))


# --- The people ---

def ears(kind, at):
    x, y, z = at
    out = []
    for k in (-1, 1):
        if kind == "dog":
            out.append(egg((x + 0.21 * k, y, z + 0.02), (0.065, 0.08, 0.17), rot(0, 12 * k, 0)))
        elif kind == "wolf":
            out.append(cap((x + 0.11 * k, y, z + 0.14), (x + 0.17 * k, y, z + 0.34), 0.085, 0.02))
        elif kind == "rabbit":
            out.append(cap((x + 0.08 * k, y, z + 0.16), (x + 0.13 * k, y + 0.03, z + 0.52), 0.055, 0.05))
        elif kind == "bull":
            out.append(path([(x + 0.16 * k, y, z + 0.12), (x + 0.33 * k, y, z + 0.17), (x + 0.37 * k, y, z + 0.36)], [0.055, 0.05, 0.02]))
        elif kind == "bear":
            out.append(ball((x + 0.15 * k, y, z + 0.17), 0.075))
        elif kind == "pig":
            out.append(cap((x + 0.13 * k, y - 0.02, z + 0.15), (x + 0.22 * k, y - 0.09, z + 0.18), 0.07, 0.03))
        elif kind == "cat":
            out.append(cap((x + 0.12 * k, y, z + 0.13), (x + 0.15 * k, y, z + 0.27), 0.08, 0.015))
    if kind == "bird":
        out.append(cap((x, y - 0.16, z - 0.01), (x, y - 0.34, z - 0.05), 0.07, 0.02))
        out.append(cap((x, y, z + 0.18), (x, y + 0.14, z + 0.32), 0.05, 0.02))
    return out


def fan(i, kind, pose, fur, mat):
    """Somebody in the audience. White cloth gets its colour from the game, everybody another one."""
    at = (0, -0.02, 1.12)
    hands = {"cheer": ((0.42, -0.06, 1.46), (-0.42, -0.06, 1.46)), "fist": ((0.36, -0.10, 1.50), (-0.30, -0.16, 0.62)),
             "clap": ((0.05, -0.34, 0.92), (-0.05, -0.34, 0.92)), "point": ((0.30, -0.42, 1.08), (-0.31, -0.02, 0.45))}[pose]
    arms = []
    for k, h in zip((1, -1), hands):
        s = (0.21 * k, 0.0, 0.80)
        e = ((s[0] + h[0]) / 2 + 0.10 * k, (s[1] + h[1]) / 2 + 0.02, (s[2] + h[2]) / 2 - 0.04)
        arms += [cap(s, e, 0.072, 0.062), cap(e, h, 0.062, 0.066)]
    head = [ball(at, 0.205), egg((0, -0.19, at[2] - 0.05), (0.10, 0.10, 0.075))] + ears(kind, at)
    legs = [cap((0.105 * k, 0, 0.02), (0.11 * k, 0, 0.42), 0.095) for k in (-1, 1)]
    f = add(0.03, box((0, 0, 0.62), (0.215, 0.145, 0.24), None, 0.12), cap((-0.15, 0, 0.80), (0.15, 0, 0.80), 0.10), *legs, *arms, *head)

    def col(p, n):
        cloth = (p[:, 2] < 0.90) & (np.linalg.norm(p - v(*hands[0]), axis=1) > 0.16) & (np.linalg.norm(p - v(*hands[1]), axis=1) > 0.16)
        out = np.where(cloth[:, None], np.ones((len(p), 3)), np.tile(fur, (len(p), 1)))
        out = np.where((p[:, 2] < 0.45)[:, None], np.tile(hexc("#3b3a48"), (len(p), 1)), out)
        for k in (-1, 1):
            out = mix(out, BLACK, 1 - ramp(np.linalg.norm(p - v(0.075 * k, -0.21, at[2] + 0.055), axis=1), 0.03, 0.045))
        return out
    with part("Fan%d" % i):
        solid(f, (-0.62, -0.60, 0.0), (0.62, 0.34, 1.76), 0.062, col, mat)


def placard(x, y, z, text, tone, ink, number, mat):
    """Something to hold up. The number tells the shader when it goes up and down."""
    wide = 0.30 * len(text) * 0.62 + 0.36
    obs = [block((x - wide / 2, y - 0.02, z), (x + wide / 2, y + 0.02, z + 0.52), tone, mat, 0),
           block((x - 0.03, y + 0.02, z - 0.75), (x + 0.03, y + 0.05, z + 0.3), WOOD, mat, 0),
           words(text, (x, y - 0.03, z + 0.26), 0.27, ink, mat, 0.01, 0.008, 0.92)]
    for ob in obs:
        layer = ob.data.uv_layers.new(name="UVMap") if not ob.data.uv_layers else ob.data.uv_layers[0]
        for d in layer.data:
            d.uv = (number, 0.0)


# --- Steel ---

def truss(a, b, w, mat, tone=STEEL_D):
    """A square lattice girder, as lamps hang from."""
    a, b = v(*a), v(*b)
    d = b - a
    l = np.linalg.norm(d)
    x = d / l
    up = v(0, 0, 1) if abs(x[2]) < 0.9 else v(0, 1, 0)
    y = np.cross(up, x)
    y /= np.linalg.norm(y)
    z = np.cross(x, y)
    corners = [(s * y + t * z) * w / 2 for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for c in corners:
        beam(a + c, b + c, 0.06, tone, mat)
    n = max(2, int(l / (w * 1.25)))
    for i in range(n):
        p, q = a + d * i / n, a + d * (i + 1) / n
        for j in range(4):
            c, e = corners[j], corners[(j + 1) % 4]
            beam(p + (c if i % 2 else e), q + (e if i % 2 else c), 0.035, tone, mat)


def lamp(x, y, z, lean, mat, glow, tint):
    q = rot(lean[0], lean[1], 0)
    c = v(x, y, z)
    solid(cut(cap(c, c + q @ v(0, 0, -0.42), 0.13, 0.23), ball(c + q @ v(0, 0, -0.72), 0.22)), c - 0.8, c + 0.8, 0.05, BLACK * 1.6, mat)
    solid(disc(c + q @ v(0, 0, -0.62), 0.15, 0.03, q), c + q @ v(0, 0, -0.58) - 0.28, c + q @ v(0, 0, -0.58) + 0.28, 0.045, tint, glow)
    beam(c + v(0, 0, 0.1), c + v(0, 0, 0.45), 0.06, STEEL_D, mat)


def ray(top, foot, r0, r1, tint, number, mat):
    """A cone of light. Its second texture coordinate runs from the lamp to where it ends."""
    a, b = v(*top), v(*foot)
    x = (b - a) / np.linalg.norm(b - a)
    y = np.cross(v(0, 1, 0), x)
    y /= np.linalg.norm(y)
    z = np.cross(x, y)
    n, rows = 24, 5
    verts, uvs, faces = [], [], []
    for j in range(rows + 1):
        t = j / rows
        for i in range(n):
            s = 2 * math.pi * i / n
            verts.append(a + (b - a) * t + (y * math.cos(s) + z * math.sin(s)) * (r0 + (r1 - r0) * t))
            uvs.append((number, t))
    for j in range(rows):
        for i in range(n):
            faces.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    ob = poly("Ray", verts, faces)
    layer = ob.data.uv_layers.new(name="UVMap")
    for loop in ob.data.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    paint(ob, np.tile(v(*tint), (len(verts), 1)))
    put(ob, mat)


def folding_chair(x, y, z, turn, steel, paintm):
    """The kind he hits people with."""
    q = rot(0, 0, turn)
    o = v(x, y, z)
    at = lambda *p: o + q @ v(*p)
    for k in (-0.22, 0.22):
        beam(at(k, 0.20, 0), at(k, -0.14, 0.95), 0.035, STEEL_, steel)
        beam(at(k, -0.22, 0), at(k, 0.16, 0.50), 0.035, STEEL_, steel)
    c = v(0, 0, 0)
    solid(squash_local(box((0, 0, 0.47), (0.23, 0.20, 0.022), None, 0.02), o, q), o - v(0.4, 0.4, 0), o + v(0.4, 0.4, 0.6), 0.03, TEAL, paintm)
    solid(squash_local(box((0, -0.125, 0.82), (0.23, 0.022, 0.12), rot(-20, 0, 0), 0.02), o, q), o - v(0.4, 0.4, -0.5), o + v(0.4, 0.4, 1.1), 0.03, TEAL, paintm)


def table(x, y, z, wide, text, steel, paintm, glow):
    """Where the commentators sit: two screens, two microphones, and a cloth with a name on it."""
    block((x - wide / 2, y - 0.45, z), (x + wide / 2, y + 0.45, z + 0.78), TEAL_D, paintm, 0.02)
    block((x - wide / 2 - 0.05, y - 0.50, z + 0.76), (x + wide / 2 + 0.05, y + 0.50, z + 0.84), BLACK * 1.8, paintm, 0.015)
    block((x - wide / 2 - 0.01, y - 0.462, z + 0.62), (x + wide / 2 + 0.01, y - 0.44, z + 0.68), GOLD, paintm, 0)
    words(text, (x, y - 0.47, z + 0.34), 0.25, GOLD, paintm, 0.02, 0.006)
    for k in (-1, 1):
        q = x + k * wide * 0.26
        block((q - 0.26, y + 0.02, z + 0.92), (q + 0.26, y + 0.07, z + 1.24), BLACK, paintm, 0.01, None, rot(-12, 0, 0))
        block((q - 0.04, y + 0.03, z + 0.84), (q + 0.04, y + 0.07, z + 0.95), STEEL_D, steel, 0)
        beam((q + 0.36, y - 0.2, z + 0.84), (q + 0.33, y - 0.28, z + 1.08), 0.018, STEEL_, steel)
        solid(ball((q + 0.33, y - 0.29, z + 1.10), 0.035), v(q + 0.33, y - 0.29, z + 1.10) - 0.06, v(q + 0.33, y - 0.29, z + 1.10) + 0.06, 0.014, BLACK, paintm)


def build(DATA):
    canvas = material("Canvas", 0.92)
    paintm = material("Paint", 0.85)
    cloth = material("Skirt", 0.95)
    rope = material("Rope", 0.62)
    steel = material("Steel", 0.42, 0.45)
    floorm = material("HallFloor", 0.97)
    goldglow = material("GoldLight", 0.5, glow=(1.0, 0.52, 0.08))
    tealglow = material("TealLight", 0.5, glow=(0.03, 0.55, 0.62))
    lampglow = material("FarLamp", 0.6, glow=(0.62, 0.50, 0.34))
    far = material("Far", 0.95)
    girder = material("FarSteel", 0.7, 0.2)
    fanm = material("Fan", 0.95)
    signm = material("Placard", 0.95)
    beamm = material("Ray", 0.95)
    screen = material("Screen", 0.6)

    ring_, hall = DATA["solids"]
    how, ropes = DATA["look"]["audience"], DATA["look"]["ropes"]
    L, R, H = ring_["left"] * S, ring_["right"] * S, hall["top"] * S
    FAR = -ropes["back"] + 0.30
    r = np.random.default_rng(5)

    # --- The ring: exactly the collision box ---
    block((L + 0.03, NEAR + 0.05, H), (R - 0.03, FAR - 0.05, -0.10), TEAL_D, cloth, 0)
    block((L, NEAR, -0.17), (R, FAR, 0.0), CANVAS, canvas, 0.035)
    # Seams in the canvas, and what years of falling on it have left there.
    for x in (L + (R - L) / 3, R - (R - L) / 3):
        block((x - 0.012, NEAR + 0.05, -0.01), (x + 0.012, FAR - 0.05, HAIR * 0.6), CANVAS_D, canvas, 0)
    for _ in range(26):
        x, y, s = r.uniform(L + 0.8, R - 0.8), r.uniform(NEAR + 0.3, FAR - 0.6), r.uniform(0.10, 0.42)
        pts = [(x + s * 1.5 * math.cos(t) * r.uniform(0.7, 1.1), y + s * math.sin(t) * r.uniform(0.7, 1.1)) for t in np.linspace(0, 2 * math.pi, 12)[:-1]]
        plate(pts, lambda a, b: v(a, b, HAIR * 0.5), mix(CANVAS[None], CANVAS_D[None], np.array([r.uniform(0.10, 0.34)]))[0], canvas)
    bull(lying(0, 2.55, 2.05, 0.95), TEAL, GOLD_D * 1.15, TEAL_D, CREAM, canvas)
    for k in (-1, 1):
        words_at = (4.95 * k, 2.6, 0)
        ob = words("BRUNO" if k < 0 else "RING", (0, 0, 0), 0.80, TEAL_D, canvas, 0.01, 0.02)
        co = [p.co[:] for p in ob.data.vertices]
        ob.data.vertices.foreach_set("co", [c for a, b, z in co for c in (a + words_at[0], z * 1.15 + words_at[1], HAIR * 0.9 + b * 0.02)])
    # The edge: gold cord round the canvas, and a skirt that hangs in folds.
    for a, b in (((L, NEAR, -0.10), (R, NEAR, -0.10)), ((L, NEAR, -0.10), (L, FAR, -0.10)), ((R, NEAR, -0.10), (R, FAR, -0.10))):
        beam(a, b, 0.075, GOLD, paintm, 0.02)
    nx, nz = 260, 5
    verts, faces, cols = [], [], []
    for j in range(nz + 1):
        t = j / nz
        for i in range(nx + 1):
            x = L + 0.02 + (R - L - 0.04) * i / nx
            wave = math.sin(x * 8.5) * 0.6 + math.sin(x * 3.7 + 1) * 0.4
            verts.append(v(x, NEAR + 0.02 - 0.028 * t * (1 + wave), -0.13 + (H + 0.14) * t))
            cols.append(mix(TEAL[None] * 0.62, TEAL_D[None], np.array([0.5 - 0.5 * wave * t]))[0])
    for j in range(nz):
        for i in range(nx):
            q = j * (nx + 1) + i
            faces.append((q, q + nx + 1, q + nx + 2, q + 1))
    ob = poly("Skirt", verts, faces)
    paint(ob, np.array(cols))
    put(ob, cloth)
    y = NEAR - 0.05
    words("BRUNO'S RING", (0, y, -0.46), 0.42, GOLD, paintm, 0.03, 0.018, 1.08)
    for x in (-3.55, 3.55):
        bull(upright(x, y - 0.01, -0.52, 0.31), CREAM, GOLD, TEAL, GOLD_D, paintm)
    for x in (-6.2, 6.2):
        words("NO MERCY" if x < 0 else "NO REFUNDS", (x, y, -0.46), 0.26, CREAM, paintm, 0.03, 0.008)
    # Posts, their cushions, and the ropes behind. The ropes at the sides are drawn by the game.
    px, front_, back = ropes["sides"][1] * S, -ropes["front"], -ropes["back"]
    tones = [v(*c) for c in ropes["colors"]]
    for k in (-1, 1):
        for y in (front_, back):
            x = px * k
            solid(cap((x, y, H + 0.02), (x, y, 1.62), 0.075), (x - 0.12, y - 0.12, H), (x + 0.12, y + 0.12, 1.74), 0.022, STEEL_, steel)
            solid(ball((x, y, 1.68), 0.10), (x - 0.14, y - 0.14, 1.55), (x + 0.14, y + 0.14, 1.82), 0.022, GOLD, steel)
            for high, tone in zip(ropes["high"], tones):
                z = high * S
                inward = v(-k, 1 if y == front_ else -1, 0) / math.sqrt(2)
                c = v(x, y, z) + inward * 0.17
                turn = rot(0, 0, 45 * k * (1 if y == front_ else -1))
                solid(box(c, (0.055, 0.15, 0.13), turn, 0.05), c - 0.24, c + 0.24, 0.022, TEAL if high != ropes["high"][1] else GOLD, paintm)
    for high, tone in zip(ropes["high"], tones):
        n = 18
        pts = [(-px + 2 * px * i / n, back, high * S - 0.035 * math.sin(math.pi * i / n)) for i in range(n + 1)]
        solid(path(pts, [ropes["thick"]] * len(pts)), (-px, back - 0.1, high * S - 0.12), (px, back + 0.1, high * S + 0.08), 0.03, tone, rope)
    for x in (-px / 3, px / 3):
        beam((x, back, 0.42), (x, back, ropes["high"][2] * S), 0.05, CREAM, paintm)
    # Steps, behind the way of the fighters.
    for k in (-1, 1):
        for i, (deep, high) in enumerate(((0.62, 0.33), (1.24, 0.66))):
            a, b = sorted((R * k + 0.02 * k, (R + 1.86 - i * 0.62) * k))
            block((a, 3.3, H + i * 0.33), (b, 4.6, H + (i + 1) * 0.33), STEEL_ * (0.62 + 0.1 * i), paintm, 0.02)

    # --- The floor of the hall ---
    block((-44, -30, H - 0.6), (44, 30, H - 0.004), FLOOR, floorm, 0)
    for k in (-1, 1):
        for i in range(3):
            for j in range(6):
                # Thick mats round the ring, for those who leave it the hard way.
                a, b = sorted((R * k + (0.03 + i * 1.30) * k, R * k + (1.30 + i * 1.30) * k))
                y0 = -2.7 + j * 1.75
                block((a, y0, H - 0.05), (b, y0 + 1.72, H), MAT * r.uniform(1.0, 1.35), paintm, 0.02)
    for i in range(14):
        a = -9.1 + i * 1.30
        block((a, -2.7, H - 0.05), (a + 1.27, NEAR - 0.05, H), MAT * r.uniform(1.0, 1.35), paintm, 0.02)
    # The way in.
    ramp_ = [(-2.1, 7.2, H + 0.02), (2.1, 7.2, H + 0.02), (2.1, 15.0, 0.55), (-2.1, 15.0, 0.55)]
    sheet(ramp_, hexc("#2d2a33"), paintm)
    for k in (-1, 1):
        beam((2.12 * k, 7.2, H + 0.06), (2.12 * k, 15.0, 0.60), 0.10, GOLD, goldglow)
        for i in range(7):
            t = i / 6
            block((2.75 * k - 0.06, 7.4 + 7.4 * t - 0.06, H), (2.75 * k + 0.06, 7.4 + 7.4 * t + 0.06, H + 0.95 + 1.2 * t), STEEL_D, steel, 0)
    block((-6.0, 15.0, H), (6.0, 19.6, 0.55), hexc("#1c1a20"), far, 0.02)
    # A fence in front of the first row.
    for x in np.arange(-25.5, 25.5, 1.5):
        if abs(x + 0.75) > 3.2:
            block((x + 0.03, 8.05, H), (x + 1.47, 8.15, H + 0.92), TEAL_D if int(round(x / 1.5)) % 2 else hexc("#57161c"), paintm, 0.02)
            block((x + 0.03, 8.02, H + 0.88), (x + 1.47, 8.18, H + 0.98), BLACK * 2, paintm, 0.01)
    # At the ringside: the commentators, and the one with the bell.
    table(-12.4, 4.2, H, 3.0, "RINGSIDE", steel, paintm, goldglow)
    table(12.6, 4.6, H, 2.2, "MOO TV", steel, paintm, goldglow)
    folding_chair(-13.3, 5.35, H, 180, steel, paintm)
    folding_chair(-11.6, 5.35, H, 174, steel, paintm)
    folding_chair(15.0, 3.7, H, 24, steel, paintm)
    x, y, z = 11.0, 4.0, H
    block((x - 0.3, y - 0.25, z), (x + 0.3, y + 0.25, z + 0.62), WOOD, paintm, 0.02)
    solid(both(squash(ball((x, y, z + 0.66), 0.24), (x, y, z + 0.66), (1, 1, 0.8)), plane((x, y, z + 0.66), (0, 0, -1))), (x - 0.3, y - 0.3, z + 0.6), (x + 0.3, y + 0.3, z + 0.95), 0.025, GOLD, steel)

    # --- The people, and what they stand on ---
    rows = []
    for block_ in how["blocks"]:
        for i in range(block_["rows"]):
            rows.append((block_["behind"] + i * block_["deeper"], block_["high"] + i * block_["higher"], block_["wide"] + i * block_["wider"], block_["deeper"], block_["gap"] if block_["behind"] + i * block_["deeper"] < 14.6 else block_["gap_far"]))
    for y, z, half, deep, gap in rows:
        for a, b in (((-half - 1.0, half + 1.0),) if gap <= 0 else ((-half - 1.0, -gap + 0.35), (gap - 0.35, half + 1.0))):
            block((a, y - deep * 0.5, H - 0.2 if z < 6 else z - 0.7), (b, y + deep * 0.5, z), STEP_, far, 0)
            block((a, y - deep * 0.5 - 0.02, z - 0.07), (b, y - deep * 0.5 + 0.02, z), STEP_L, far, 0)
    kinds = [("dog", "cheer", "#9a7048"), ("wolf", "fist", "#7d828e"), ("rabbit", "cheer", "#b9a79a"), ("bull", "clap", "#6d4330"), ("bear", "cheer", "#5f4434"), ("pig", "point", "#cf8a94"), ("bird", "fist", "#c9c2b4"), ("cat", "clap", "#b07c46")]
    for i, (kind, pose, fur) in enumerate(kinds):
        fan(i, kind, pose, hexc(fur), fanm)
    low = how["blocks"][0]
    held = [(-9.4, 1, "MOO!", PAPER, RED), (-14.2, 4, "GO FLAK", hexc("#f2c14e"), BLACK), (6.6, 2, "LEG DAY", PAPER, TEAL_D), (12.2, 5, "OINK OINK", hexc("#f4b8c0"), RED), (-5.0, 3, "HI MOM", hexc("#bfe0d6"), BLACK),
            (16.8, 2, "YUZU", hexc("#f0c4e8"), hexc("#5a2a78")), (-19.6, 2, "BRUNO #1", GOLD, TEAL_D), (20.6, 6, "TALON", hexc("#c8d4ea"), hexc("#1e2f5a")), (9.2, 7, "HALVARD", hexc("#d9d2e6"), hexc("#3a1f58")), (-10.6, 7, "MORE MUSCLE", PAPER, BLACK)]
    for i, (x, row, text, tone, ink) in enumerate(held):
        placard(x, low["behind"] + row * low["deeper"] - 0.25, low["high"] + row * low["higher"] + 1.55, text, tone, ink, i * 0.37, signm)

    # --- The back of the hall ---
    block((-46, 27.5, H), (46, 28.2, 24), WALL, far, 0)
    y = 22.35
    block((-40, y, 5.95), (40, y + 0.3, 7.0), BLACK, far, 0)
    for x in range(-3, 4):
        words("MAIN EVENT", (x * 11.0, y - 0.04, 6.47), 0.62, GOLD, goldglow, 0.03, 0.02, 1.1)
        bull(upright(x * 11.0 + 5.5, y - 0.04, 6.42, 0.36), CREAM, GOLD, TEAL, GOLD, tealglow)
    for i, (name, tone, ink) in enumerate((("FLAK", "#c8662a", "#fff2d8"), ("HALVARD", "#4a2a78", "#e6dcff"), ("TALON", "#24407e", "#ffe9b0"), ("YUZU", "#b8479c", "#fff0fb"), ("BRUNO", "#128a93", "#f2b52e"), ("TROTTER", "#e6e2ea", "#d8606f"))):
        x = (-26.5, -19.0, -11.5, 11.5, 19.0, 26.5)[i]
        block((x - 1.5, 21.2, 9.4), (x + 1.5, 21.28, 14.2), hexc(tone) * 0.72, far, 0)
        plate([(x - 1.5, 9.4), (x, 8.7), (x + 1.5, 9.4)], lambda a, b: v(a, 21.2, b), hexc(tone) * 0.72, far)
        for z in (9.55, 14.05):
            block((x - 1.5, 21.17, z - 0.06), (x + 1.5, 21.2, z + 0.06), hexc(ink) * 0.8, far, 0)
        words(name, (x, 21.16, 11.3), 0.56 if len(name) < 6 else 0.44, hexc(ink) * 0.9, far, 0.02, 0.014)
        solid(add(0.0, egg((x, 21.18, 12.75), (0.34, 0.02, 0.28)), *[egg((x + a, 21.18, 13.02 + b), (0.12, 0.02, 0.16)) for a, b in ((-0.40, 0.0), (-0.15, 0.20), (0.15, 0.20), (0.40, 0.0))]), (x - 0.7, 21.1, 12.3), (x + 0.7, 21.25, 13.6), 0.03, hexc(ink) * 0.9, far)
    # The big screen over the way in.
    y = 18.6
    block((-5.2, y, 1.1), (5.2, y + 0.5, 6.9), BLACK, far, 0.03)
    sheet([(-4.95, y - 0.02, 1.35), (4.95, y - 0.02, 1.35), (4.95, y - 0.02, 6.65), (-4.95, y - 0.02, 6.65)], TEAL, screen)
    bull(upright(0, y - 0.05, 4.25, 1.55), CREAM * 0.9, GOLD, TEAL_D, GOLD, paintm)
    words("MAIN EVENT", (0, y - 0.08, 2.05), 0.72, GOLD, goldglow, 0.05, 0.03, 1.04)
    for k in (-1, 1):
        truss((5.7 * k, y + 0.1, 0.5), (5.7 * k, y + 0.1, 8.0), 0.55, girder, STEEL_D * 1.5)
    truss((-5.7, y + 0.1, 7.7), (5.7, y + 0.1, 7.7), 0.55, girder, STEEL_D * 1.5)

    # --- What hangs over the ring ---
    top = 9.6
    for y in (2.4, 6.2):
        truss((-9.6, y, top), (9.6, y, top), 0.52, girder, STEEL_D * 1.7)
    for x in (-9.35, 0, 9.35):
        truss((x, 2.4, top), (x, 6.2, top), 0.46, girder, STEEL_D * 1.6)
    for x in (-9.35, 9.35):
        for y in (2.4, 6.2):
            beam((x, y, top + 0.2), (x * 0.96, y, 24), 0.04, BLACK, girder)
    warm, cold = v(1.0, 0.80, 0.50), v(0.45, 0.88, 0.92)
    for i, x in enumerate((-8.0, -5.6, -3.2, -0.9, 0.9, 3.2, 5.6, 8.0)):
        lamp(x, 2.4, top - 0.55, (0, 0), girder, lampglow, CREAM)
        if i % 2 == (0 if x < 0 else 1):
            ray((x, 3.2, top - 1.0), (x * 0.62, 4.4, 0.05), 0.16, 1.55, warm if i % 4 in (0, 3) else cold, 0.0, beamm)
    for i, x in enumerate((-15.5, -9.0, 9.0, 15.5)):
        # Two pairs of beams that wander over the people.
        lamp(x, 20.0, 15.4, (0, 0), girder, lampglow, CREAM)
        ray((x, 20.0, 14.9), (x * 0.9, 17.5, 1.5), 0.18, 1.9, cold if i in (0, 3) else warm, 1.0 + i * 0.6, beamm)
    truss((-30, 20.0, 16.0), (30, 20.0, 16.0), 0.7, girder, STEEL_D * 1.2)
