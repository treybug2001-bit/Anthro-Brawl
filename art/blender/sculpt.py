"""Signed distance field sculpting: shapes are blended as math, then meshed.
Blending gives smooth one-piece bodies with no visible joins between parts.

Axes: the character faces +X, its left is +Y, up is +Z. 1 unit is 10 game units."""
import math
import bpy
import numpy as np
import openvdb
import skin


def v(*a):
    return np.array(a, dtype=np.float64)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot(rx=0.0, ry=0.0, rz=0.0):
    """Rotation matrix from degrees: X, then Y, then Z."""
    rx, ry, rz = map(math.radians, (rx, ry, rz))
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Z @ Y @ X


# Each shape is a function of points (N, 3) giving distance (N,).

def ball(c, r):
    c = v(*c)
    return lambda p: np.linalg.norm(p - c, axis=1) - r


def egg(c, radii, r=None):
    """Ellipsoid, optionally rotated by matrix r."""
    c, radii = v(*c), v(*radii)

    def f(p):
        q = p - c
        if r is not None:
            q = q @ r
        k0 = np.linalg.norm(q / radii, axis=1)
        k1 = np.linalg.norm(q / (radii * radii), axis=1)
        return np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -radii.min())
    return f


def cap(a, b, ra, rb=None):
    """Capsule whose radius runs from ra to rb."""
    a, b = v(*a), v(*b)
    rb = ra if rb is None else rb
    d = b - a
    l2 = max(d @ d, 1e-9)

    def f(p):
        t = np.clip((p - a) @ d / l2, 0, 1)
        return np.linalg.norm(p - a - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)
    return f


def path(points, radii):
    """Tapered capsules through a list of points."""
    fs = [cap(points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(len(points) - 1)]

    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            d = np.minimum(d, g(p))
        return d
    return f


def box(c, half, r=None, round_=0.0):
    c, half = v(*c), v(*half) - round_

    def f(p):
        q = p - c
        if r is not None:
            q = q @ r
        q = np.abs(q) - half
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - round_
    return f


def ring(c, radius, thick, r=None, squash=(1, 1)):
    """Torus round the local Z axis. squash scales it in local X and Y."""
    c = v(*c)

    def f(p):
        q = p - c
        if r is not None:
            q = q @ r
        x, y = q[:, 0] / squash[0], q[:, 1] / squash[1]
        return np.hypot(np.hypot(x, y) - radius, q[:, 2]) - thick
    return f


def disc(c, radius, half, r=None, round_=0.0):
    """Cylinder along the local Z axis."""
    c = v(*c)

    def f(p):
        q = p - c
        if r is not None:
            q = q @ r
        a = np.hypot(q[:, 0], q[:, 1]) - radius + round_
        b = np.abs(q[:, 2]) - half + round_
        return np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - round_
    return f


def plane(c, n):
    """Half space. Inside is the side the normal points away from."""
    c, n = v(*c), v(*n)
    n = n / np.linalg.norm(n)
    return lambda p: (p - c) @ n


def add(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            d = smin(d, g(p), k)
        return d
    return f


def cut(f, g, k=0.0):
    return lambda p: smax(f(p), -g(p), k)


def both(f, g, k=0.0):
    return lambda p: smax(f(p), g(p), k)


def shell(f, thick):
    """Hollow skin of the given thickness."""
    return lambda p: np.abs(f(p)) - thick


def grow(f, r):
    return lambda p: f(p) - r


def mirror(f):
    """Copies the +Y side onto the -Y side."""
    def g(p):
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        return f(q)
    return g


def flip(f):
    """The same shape on the other side."""
    return lambda p: f(p * v(1, -1, 1))


def rough(f, amount, freq, seed=0.0):
    """Cloth folds or fur: a gentle wavy offset."""
    def g(p):
        x, y, z = p[:, 0] * freq + seed, p[:, 1] * freq + seed * 1.7, p[:, 2] * freq + seed * 0.6
        n = np.sin(x * 1.3 + 1.7 * np.sin(z * 0.9)) * np.sin(z * 1.7 + 1.3 * np.sin(y * 1.1)) + 0.5 * np.sin(y * 2.9 + x * 1.9 + z * 2.3)
        return f(p) + amount * n
    return g


def creases(at, along, inner, reach, deep, many=3.5, seed=0, all_round=0.25):
    """Folds of a sleeve or a trouser leg where a joint bends: they start wide on the outer side, where the cloth is tight, and run
    together on the inner one, where it is pushed into itself. along is the way the limb runs, inner the side it bends to.
    Gives what to add to the distance: above 0 in the valleys, which are sharp, and below 0 on the round folds between them."""
    at, d, i = v(*at), v(*along) / np.linalg.norm(v(*along)), v(*inner)
    i = i - d * (i @ d)
    i = i / np.linalg.norm(i)
    j = np.cross(d, i)

    def f(p):
        q = p - at
        t, turn = q @ d, np.arctan2(q @ j, q @ i)
        inside = 0.5 + 0.5 * np.cos(turn)
        wide = reach * (1.15 - 0.62 * inside)
        x = t / wide
        # Never quite even, and one side a little ahead of the other.
        wave = x * many * 1.5 + 0.55 * np.sin(turn * 2 + seed * 1.7) + 0.40 * np.sin(t / reach * 2.3 + turn + seed)
        fold = 0.62 - np.abs(np.sin(wave)) ** 0.75
        near = np.linalg.norm(q, axis=1) < reach * 3
        return deep * fold * np.exp(-1.1 * x * x) * (all_round + (1 - all_round) * inside ** 1.3) * near
    return f


def drape(about, top, hem, deep, many=9, seed=0, sharp=0.75):
    """Folds that hang down cloth and open toward its hem, round an upright line through about. top is where they begin."""
    x0, y0 = about

    def f(p):
        ang = np.arctan2(p[:, 1] - y0, p[:, 0] - x0)
        down = np.clip((top - p[:, 2]) / (top - hem), 0, 1.2)
        wave = 0.5 * many * ang + 0.8 * np.sin(ang * 2 + seed) + 0.5 * np.sin(ang * 3 + seed * 2.1) + 0.35 * np.sin(down * 3 + seed)
        return deep * down ** 1.2 * (0.62 - np.abs(np.sin(wave)) ** sharp)
    return f


def tension(way, deep, wide=0.075, seed=0, where=None):
    """Long shallow folds across cloth that is pulled one way, like over a chest or a back."""
    w = v(*way) / np.linalg.norm(v(*way))
    a = np.cross(w, v(0, 1, 0) if abs(w[1]) < 0.8 else v(1, 0, 0))
    a /= np.linalg.norm(a)
    b = np.cross(w, a)

    def f(p):
        s, t, u = p @ w, p @ a, p @ b
        wave = (t + 0.35 * u) / wide * np.pi + 1.1 * np.sin(s * 9 + seed) + 0.8 * np.sin(u * 13 + seed * 1.9)
        much = np.clip(0.5 + 0.8 * np.sin(s * 11 + t * 7 + seed * 2.7), 0, 1)
        return deep * (0.62 - np.abs(np.sin(wave)) ** 0.75) * much * (1 if where is None else where(p))
    return f


def mesh(name, f, lo, hi, step=0.02, color=None, smooth=2):
    """Meshes the shape inside the box lo..hi. color is one colour, or color(points, normals) -> (N, 3),
    or that and a height (N,). skin.py works it out for each point of the texture."""
    lo, hi = v(*lo), v(*hi)
    n = np.ceil((hi - lo) / step).astype(int) + 1
    axes = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    gx, gy, gz = np.meshgrid(*axes, indexing="ij")
    pts = np.stack([gx.ravel(), gy.ravel(), gz.ravel()], axis=1)
    d = np.concatenate([f(c) for c in np.array_split(pts, max(1, len(pts) // 400000))]).reshape(n)
    band = 3 * step
    grid = openvdb.FloatGrid(band)
    grid.copyFromArray(np.clip(d, -band, band).astype(np.float32))
    verts, tris, quads = grid.convertToPolygons(0.0, 0.0)
    verts = np.asarray(verts, dtype=np.float64) * step + lo
    # openvdb winds faces inward for this sign convention
    faces = [tuple(int(i) for i in q[::-1]) for q in quads] + [tuple(int(i) for i in t[::-1]) for t in tris]
    # Pull vertices onto the true surface, then take exact normals from the field.
    e = step * 0.25

    def grad(p):
        g = np.stack([f(p + v(*o)) - f(p - v(*o)) for o in ((e, 0, 0), (0, e, 0), (0, 0, e))], axis=1)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    for _ in range(smooth):
        g = grad(verts)
        verts = verts - g * np.clip(f(verts), -step, step)[:, None]
    n = grad(verts)
    ob = poly(name, verts, faces, None, n)
    if color is not None and not callable(color):
        one = v(*color)
        color = lambda p, _: np.tile(one, (len(p), 1))
    if skin.painting:
        skin.register(ob, color, verts, n)
    elif color is not None:
        c = color(verts, n)
        paint(ob, np.clip(c[0] if isinstance(c, tuple) else c, 0, 1))
    return ob


def poly(name, verts, faces, color=None, normals=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in verts], [], faces)
    me.validate()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if normals is not None and len(normals) == len(me.vertices):
        # Fix winding if the mesher disagreed with the field.
        me.update()
        i = me.polygons[len(me.polygons) // 2]
        votes = 0
        for q in list(me.polygons)[:: max(1, len(me.polygons) // 200)]:
            votes += 1 if np.dot(q.normal, normals[q.vertices[0]]) > 0 else -1
        if votes < 0:
            me.flip_normals()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def painted(name, verts, faces, color, normals=None):
    """A mesh from points and faces. color is one colour per point, or a function as in mesh()."""
    verts = np.asarray(verts, dtype=np.float64)
    ob = poly(name, verts, faces, None, normals)
    if normals is None:
        normals = np.zeros(len(verts) * 3)
        ob.data.vertices.foreach_get("normal", normals)
        normals = normals.reshape(-1, 3)
    if not callable(color):
        paint(ob, np.broadcast_to(np.asarray(color, dtype=np.float64), (len(verts), 3)))
        color = None
    skin.register(ob, color, verts, normals)
    return ob


def paint(ob, rgb):
    """Stores display colours as linear vertex colours."""
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    at = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.concatenate([lin, np.ones((len(lin), 1))], axis=1).astype(np.float32).ravel())
    ob.data.color_attributes.active_color = at


def mix(a, b, t):
    a, b = np.asarray(a, dtype=np.float64), np.asarray(b, dtype=np.float64)
    t = np.clip(t, 0, 1)
    return a * (1 - t)[:, None] + b * t[:, None]


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hexc(s):
    s = s.lstrip("#")
    return v(*[int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def squash(f, c, s):
    """Scales a shape about c by s = (sx, sy, sz)."""
    c, s = v(*c), v(*s)
    return lambda p: f((p - c) / s + c) * s.min()


def dome(name, c, r, gaze, bands, segs=40):
    """Sphere with crisp colour rings round the gaze axis. Used for eyes.
    bands: [(end angle in degrees, colour)], from the centre outward."""
    c, g = v(*c), v(*gaze)
    g = g / np.linalg.norm(g)
    u = np.cross(g, v(0, 0, 1))
    u /= np.linalg.norm(u)
    w = np.cross(u, g)
    rows, cols = [], []
    start = 0.0
    for end, col in bands:
        for a in np.linspace(start, end, max(2, int((end - start) / 8) + 1)):
            rows.append(math.radians(a))
            cols.append(col)
        start = end
    verts, colors, faces = [], [], []
    for a, col in zip(rows, cols):
        for i in range(segs):
            t = 2 * math.pi * i / segs
            verts.append(c + r * (g * math.cos(a) + (u * math.cos(t) + w * math.sin(t)) * math.sin(a)))
            colors.append(col)
    for j in range(len(rows) - 1):
        if rows[j] == rows[j + 1]:
            continue
        for i in range(segs):
            k = (i + 1) % segs
            faces.append((j * segs + i, (j + 1) * segs + i, (j + 1) * segs + k, j * segs + k))
    ob = poly(name, verts, faces, None, np.array([(p - c) / r for p in verts]))
    skin.register(ob, None, verts, np.array([(p - c) / r for p in verts]))
    paint(ob, np.array(colors))
    return ob


def between_z(d):
    """Rotation taking +Z to direction d."""
    d = v(*d) / np.linalg.norm(v(*d))
    a = v(1, 0, 0) if abs(d[0]) < 0.9 else v(0, 1, 0)
    x = np.cross(a, d)
    x /= np.linalg.norm(x)
    return np.stack([x, np.cross(d, x), d], axis=1)


def squash_local(f, c, r, s=(1, 1, 1)):
    """Places a shape built round the origin at c, turned by r, scaled by s."""
    c, s = v(*c), v(*s)
    return lambda p: f(((p - c) @ r) / s) * s.min()
