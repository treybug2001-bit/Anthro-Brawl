"""Tools for building stages: everything the stage_*.py files share.

Axes: X is the way of play, Y goes away from the camera, Z is up. 1 unit is 10 game units.
A stage gathers its pieces by material. What belongs to a moving platform is gathered by itself, round
the middle of its top, as the game puts it where it belongs on every frame."""
import math
import bmesh
import bpy
from sculpt import *
from rig import material
from export import join

S = 0.1
## The floor reaches this far toward the camera. Fighters move on the plane at zero.
NEAR = -1.05
## Paint lies a hair above what it is on.
HAIR = 0.004

objs = {}
_owner = [""]


def put(ob, mat):
    ob.data.materials.append(mat)
    objs.setdefault(_owner[0] or "Stage" + mat.name, []).append(ob)
    return ob


class part:
    """with part(name): what is built in here becomes a piece of its own with this name."""
    def __init__(self, name):
        self.name = name

    def __enter__(self):
        _owner[0] = self.name

    def __exit__(self, *_):
        _owner[0] = ""


def platform(i):
    """with platform(i): what is built in here moves with platform i, and is built round its own origin."""
    return part("Platform%d" % i)


def finish():
    for name, obs in objs.items():
        join(obs, name)


def block(lo, hi, color, mat, bevel=0.02, taper=None, turn=None):
    """A box. taper narrows its foot, turn is a rotation matrix about its middle."""
    lo, hi = v(*lo), v(*hi)
    c = [(x, y, z) for z in (0, 1) for y in (0, 1) for x in (0, 1)]
    verts = [lo + (hi - lo) * v(*q) for q in c]
    if taper:
        mid = (lo + hi) / 2
        verts = [p if q[2] else v(mid[0] + (p[0] - mid[0]) * taper[0], mid[1] + (p[1] - mid[1]) * taper[1], p[2]) for p, q in zip(verts, c)]
    if turn is not None:
        mid = (lo + hi) / 2
        verts = [mid + turn @ (p - mid) for p in verts]
    ob = poly("Block", verts, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)])
    if bevel:
        m = ob.modifiers.new("b", "BEVEL")
        m.width, m.segments = bevel, 2
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="b")
    ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
    paint(ob, np.tile(v(*color), (len(ob.data.vertices), 1)))
    return put(ob, mat)


def beam(a, b, width, color, mat, bevel=0.0, high=None):
    """A square bar from a to b."""
    a, b = v(*a), v(*b)
    d = b - a
    l = np.linalg.norm(d)
    x = d / l
    up = v(0, 0, 1) if abs(x[2]) < 0.95 else v(0, 1, 0)
    y = np.cross(up, x)
    y /= np.linalg.norm(y)
    m = (a + b) / 2
    h = v(l, width, high or width) / 2
    return block(m - h, m + h, color, mat, bevel, None, np.stack([x, y, np.cross(x, y)], axis=1))


def shaded(color, dark=0.7):
    """One colour that gets darker where it faces down."""
    return lambda p, n: mix(np.tile(color, (len(p), 1)), color * dark, ramp(-n[:, 2], 0, 1))


def solid(f, lo, hi, step, color, mat):
    return put(mesh("Solid", f, lo, hi, step, color if callable(color) else shaded(color)), mat)


def front(*args):
    """The same as solid(), without the side that faces away from the camera, which nobody ever sees."""
    ob = solid(*args)
    me = ob.data
    n = np.zeros(len(me.polygons) * 3)
    me.polygons.foreach_get("normal", n)
    me.polygons.foreach_set("select", n[1::3] > 0.6)
    me.vertices.foreach_set("select", [False] * len(me.vertices))
    me.edges.foreach_set("select", [False] * len(me.edges))
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.delete(b, geom=[f for f in b.faces if f.select], context="FACES")
    b.to_mesh(me)
    b.free()
    return ob


def sheet(corners, color, mat, cuts=(1, 1)):
    """A flat four-sided piece. Its texture coordinates run 0 to 1 from the first corner to the third."""
    a, b, c, d = (v(*q) for q in corners)
    nx, ny = cuts
    verts, uvs = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            s, t = i / nx, j / ny
            verts.append((a * (1 - s) + b * s) * (1 - t) + (d * (1 - s) + c * s) * t)
            uvs.append((s, t))
    faces = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    ob = poly("Sheet", verts, faces)
    layer = ob.data.uv_layers.new(name="UVMap")
    for loop in ob.data.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    paint(ob, np.tile(v(*color), (len(verts), 1)))
    return put(ob, mat)


# --- Noise ---

def _hash(i, k):
    """Whole numbers (N, 3) to a number from 0 to 1 each."""
    n = (i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 2147483647 + k * 1274126177).astype(np.uint64) & np.uint64(0xffffffff)
    n = ((n ^ (n >> np.uint64(13))) * np.uint64(1274126177)) & np.uint64(0xffffffff)
    n = n ^ (n >> np.uint64(16))
    return n.astype(np.float64) / 4294967295.0


def lumps(p, seed=0):
    """Smooth noise from 0 to 1."""
    i = np.floor(p).astype(np.int64)
    t = p - i
    t = t * t * (3 - 2 * t)
    out = np.zeros(len(p))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (t[:, 0] if dx else 1 - t[:, 0]) * (t[:, 1] if dy else 1 - t[:, 1]) * (t[:, 2] if dz else 1 - t[:, 2])
                out += w * _hash(i + np.array([dx, dy, dz]), seed)
    return out


def stones(p, seed=0):
    """Splits space into irregular lumps. Returns how far each point is from a crack, and a number for its lump."""
    i = np.floor(p).astype(np.int64)
    f1, f2, who = np.full(len(p), 9.0), np.full(len(p), 9.0), np.zeros(len(p))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                j = i + np.array([dx, dy, dz])
                c = j + 0.12 + 0.76 * np.stack([_hash(j, seed + 1), _hash(j, seed + 2), _hash(j, seed + 3)], axis=1)
                d = np.linalg.norm(p - c, axis=1)
                near = d < f1
                f2 = np.where(near, f1, np.minimum(f2, d))
                who = np.where(near, _hash(j, seed + 4), who)
                f1 = np.minimum(f1, d)
    return f2 - f1, who


# --- Rock and plants ---

ROCK, ROCK_L, ROCK_D, MOSS = hexc("#7c8080"), hexc("#a9a9a0"), hexc("#454c50"), hexc("#5f8046")


def rock(f, size=(1.0, 1.0, 0.72), depth=0.14, seed=0):
    """Weathers a plain shape into blocks with cracks between them. It only ever gets smaller."""
    size = v(*size)

    def g(p):
        d = f(p)
        near = np.abs(d) < depth * 4 + 0.3
        out = d.copy()
        q = p[near]
        crack, who = stones(_bent(q, size, seed), seed)
        small, which = stones(_bent(q, size * 0.42, seed + 40), seed + 40)
        fine = lumps(q * 5.0, seed + 9)
        out[near] = d[near] + depth * (0.50 * who + 0.30 * (1 - ramp(crack, 0.0, 0.10)) + 0.26 * which + 0.12 * (1 - ramp(small, 0.0, 0.16))) + 0.04 * fine * min(1.0, depth * 7)
        return out
    return g


def _bent(p, size, seed):
    """Space bent out of shape, so that no crack runs straight and no two blocks look alike."""
    q = p / size
    wave = np.stack([lumps(q * 0.8 + 11.0 * k, seed + 20 + k) for k in range(3)], axis=1) - 0.5
    slant = np.stack([q[:, 0] + 0.35 * q[:, 2], q[:, 1], q[:, 2] - 0.18 * q[:, 0]], axis=1)
    return slant + 0.95 * wave


def rock_paint(size=(1.0, 1.0, 0.72), seed=0, top=0.0, moss=1.2, haze=None):
    """The colours that go with rock(). Moss grows near the top and wherever it lies flat."""
    size = v(*size)

    def c(p, n):
        crack, who = stones(_bent(p, size, seed), seed)
        small, which = stones(_bent(p, size * 0.42, seed + 40), seed + 40)
        big = lumps(p * v(0.35, 0.35, 0.9), seed + 5)
        out = mix(np.tile(ROCK, (len(p), 1)), ROCK_L, 0.25 + 0.55 * (who - 0.5) + 0.35 * (which - 0.5) + 0.8 * (big - 0.4))
        # Layers in the stone, and streaks where water runs down.
        out = mix(out, out * 0.86, ramp(np.sin(p[:, 2] * 7.0 + 3 * big + p[:, 0] * 0.6), 0.55, 0.95))
        out = mix(out, out * v(0.72, 0.76, 0.76), ramp(lumps(p * v(3.0, 3.0, 0.22), seed + 6), 0.58, 0.8) * 0.8)
        out = mix(out, ROCK_D, (1 - ramp(crack, 0.0, 0.10)) * 0.62)
        out = mix(out, ROCK_D, (1 - ramp(small, 0.0, 0.14)) * 0.22)
        patch = lumps(p * 1.7, seed + 7) * 0.6 + lumps(p * 6.0, seed + 8) * 0.4
        green = ramp(n[:, 2], 0.35, 0.8) * ramp(patch, 0.30, 0.50) + 0.8 * ramp(p[:, 2], top - moss, top) * ramp(patch, 0.45, 0.60)
        out = mix(out, mix(np.tile(MOSS, (len(p), 1)), hexc("#93a358"), patch), np.clip(green, 0, 1) * 0.85)
        return out if haze is None else mix(out, haze[0], np.full(len(p), haze[1]))
    return c


def leaves(middles, count, size, colors, mat, seed=1, flat=0.75, droop=0.0):
    """Foliage: a dark ball for each [x, y, z, radius], covered in small leaves in several colours."""
    r = np.random.default_rng(seed)
    colors = [np.asarray(c) for c in colors]
    verts, faces, cols = [], [], []
    for m in middles:
        c, rad = v(*m[:3]), m[3]
        for _ in range(int(count * rad * rad)):
            d = r.normal(size=3)
            d /= np.linalg.norm(d)
            at = c + d * v(1, 1, flat) * rad * r.uniform(0.72, 1.08) - v(0, 0, droop * rad * (d[0] ** 2 + d[1] ** 2))
            n = d + r.normal(size=3) * 0.55
            n /= np.linalg.norm(n)
            t = np.cross(n, r.normal(size=3))
            t /= np.linalg.norm(t)
            b = np.cross(n, t)
            s = size * r.uniform(0.7, 1.35)
            k = len(verts)
            verts += [at - t * s, at - b * s * 0.62 + n * s * 0.15, at + t * s, at + b * s * 0.62 + n * s * 0.15]
            faces.append((k, k + 1, k + 2, k + 3))
            light = 0.62 + 0.38 * ramp(np.array([d[2] - 0.35 * d[1]]), -0.7, 0.9)[0]
            cols += [colors[r.integers(len(colors))] * light * r.uniform(0.86, 1.1)] * 4
    ob = poly("Leaves", verts, faces)
    paint(ob, np.clip(np.array(cols), 0, 1))
    put(ob, mat)


def pine(x, y, z, high, mat_leaf, mat_wood, seed=1, haze=None, lean=0.0):
    """A wind-swept pine: a bent trunk and flat clouds of needles."""
    r = np.random.default_rng(seed)
    fade = (lambda c: c) if haze is None else (lambda c: c * (1 - haze[1]) + haze[0] * haze[1])
    pts = [(x + lean * max(t, 0.0) ** 1.5 * high + 0.05 * high * math.sin(t * 5 + seed), y, z + t * high) for t in np.linspace(-0.04, 0.92, 6)]
    rad = [high * 0.045 * (1 - 0.7 * t) for t in np.linspace(0, 1, 6)]
    lo, hi = np.min(pts, axis=0) - high * 0.1, np.max(pts, axis=0) + high * 0.1
    solid(path(pts, rad), lo, hi, high * 0.018, fade(hexc("#54412f")), mat_wood)
    tufts = []
    for t in np.linspace(0.38, 1.0, 7):
        side = 1 if r.random() < 0.5 else -1
        w = high * 0.27 * (1.25 - 0.75 * t)
        k = min(int(t * 5), 4)
        q = v(*pts[k]) * (1 - (t * 5 - k)) + v(*pts[k + 1]) * (t * 5 - k)
        tufts.append((q[0] + side * w * 0.65, q[1] + r.uniform(-0.3, 0.3) * w, q[2] + high * 0.03, w))
        tufts.append((q[0] - side * w * 0.35, q[1] + r.uniform(-0.3, 0.3) * w, q[2] + high * 0.05, w * 0.75))
    leaves(tufts, 1700 / max(high * high, 0.2), high * 0.052, [fade(hexc(c)) for c in ("#2f5a3c", "#3f6e45", "#4c7a49", "#264a36")], mat_leaf, seed, 0.36)


# --- Letters ---

def words(text, at, size, color, mat, deep=0.06, heavy=0.0, squeeze=1.0, lean=0.0):
    """Solid letters that face the camera, centred on at. size is how high a capital letter is, heavy makes them bolder."""
    c = bpy.data.curves.new("Words", "FONT")
    c.body, c.size, c.extrude, c.offset, c.resolution_u, c.shear = text, size / 0.69, deep / 2, heavy, 3, lean
    c.align_x, c.align_y = "CENTER", "CENTER"
    ob = bpy.data.objects.new("Words", c)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    at = v(*at)
    p = np.array([q.co[:] for q in me.vertices])
    p[:, 1] -= (p[:, 1].min() + p[:, 1].max()) / 2
    p[:, 0] -= (p[:, 0].min() + p[:, 0].max()) / 2
    verts = [at + v(x * squeeze, -z, y) for x, y, z in p]
    faces = [tuple(f.vertices) for f in me.polygons]
    bpy.data.objects.remove(ob)
    out = poly("Words", verts, faces)
    out.data.polygons.foreach_set("use_smooth", [False] * len(faces))
    paint(out, np.tile(v(*color), (len(verts), 1)))
    return put(out, mat)
