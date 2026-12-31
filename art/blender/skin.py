"""Paints a fighter. Every part keeps the rule that colours it, so colour and relief are worked out again for
each point of the texture, about six times finer than the mesh. Shadows in the corners are baked in with them.

  models/<name>_skin.png    colour
  models/<name>_relief.png  height, for the light in the game: grey is flat, white is RELIEF higher"""
import math
import os
import bpy
import numpy as np


SIZE = 2048
# Of the .webp files, in percent.
QUALITY = 92
RELIEF = 0.010
GAP = 3.0           # pixels between islands
SHADOW = 0.20       # how far away a neighbour still darkens a place, in tens of game units
DARK = np.array([0.30, 0.25, 0.33])
HIDDEN = 0.66       # how light a place is that another part covers while he stands still
# Shapes that swap places. None of them may darken another.
SWAPS = ("Glovefist", "Glovepalm", "Pistol", "Handfist", "Handpalm", "Handgrip", "Propbat", "Propchair", "Prophammer", "Curly")

PARTS = []
# The stage keeps its colours on the mesh. Only fighters are painted.
painting = False


def start():
    global painting
    painting = True
    PARTS.clear()


def register(ob, color, points, normals):
    """Remembers where every point of this mesh rests, and what colours it."""
    me = ob.data
    for name, a in (("src", points), ("nrm", normals)):
        at = me.attributes.new(name, "FLOAT_VECTOR", "POINT")
        at.data.foreach_set("vector", np.asarray(a, dtype=np.float32).ravel())
    ob["paint"] = len(PARTS)
    at = me.attributes.new("part", "INT", "POINT")
    at.data.foreach_set("value", np.full(len(me.vertices), len(PARTS), dtype=np.int32))
    PARTS.append({"name": ob.name, "color": color, "grain": None, "dense": 1.0, "lit": 0.0})


def read(me, name, width, kind="value"):
    a = np.zeros(len(me.vertices) * width, dtype=np.float32 if kind != "int" else np.int32)
    me.attributes[name].data.foreach_get("value" if width == 1 else kind, a)
    return a if width == 1 else a.reshape(-1, width)


def edges_of(me):
    """How far each point stands out from the points next to it: above 0 on ridges, below 0 in creases."""
    n = len(me.vertices)
    p, q = np.zeros(n * 3), np.zeros(n * 3)
    me.vertices.foreach_get("co", p)
    me.vertices.foreach_get("normal", q)
    p, q = p.reshape(-1, 3), q.reshape(-1, 3)
    e = np.zeros(len(me.edges) * 2, dtype=np.int32)
    me.edges.foreach_get("vertices", e)
    e = e.reshape(-1, 2)
    i, j = np.concatenate([e[:, 0], e[:, 1]]), np.concatenate([e[:, 1], e[:, 0]])
    d = p[j] - p[i]
    long = np.maximum(np.linalg.norm(d, axis=1), 1e-9)
    out = -np.einsum("ij,ij->i", d, q[i]) / long
    many = np.maximum(np.bincount(i, minlength=n), 1)
    k = np.bincount(i, weights=out, minlength=n) / many
    k = 0.5 * k + 0.5 * np.bincount(i, weights=k[j], minlength=n) / many
    return np.clip(k * 3.2, -1, 1)


def shade(obs):
    """Bakes how much light reaches every point, into the colour attribute Light."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.light_settings.distance = SHADOW
    sc.render.bake.target = "VERTEX_COLORS"
    for o in obs:
        at = o.data.color_attributes.new("Light", "FLOAT_COLOR", "POINT")
        o.data.color_attributes.active_color = at
    swaps = {s: [o for o in obs if o.name.startswith(s)] for s in SWAPS}
    loose = [o for g in swaps.values() for o in g]
    for some in [[o for o in obs if o not in loose]] + [g for g in swaps.values() if g]:
        for o in obs:
            o.hide_render = o in loose and o not in some
        bpy.ops.object.select_all(action="DESELECT")
        for o in some:
            o.select_set(True)
        bpy.context.view_layer.objects.active = some[0]
        bpy.ops.object.bake(type="AO")
    for o in obs:
        o.hide_render = False
        # What lies inside another shape, like a shoulder under its epaulette, comes out when he moves. It must not come out black.
        a = read(o.data, "Light", 4, "color")
        inside = np.clip((0.10 - a[:, 0]) / 0.06, 0, 1)
        # Where two parts nearly touch, light and dark points lie side by side. One soft patch looks better than speckles.
        e = np.zeros(len(o.data.edges) * 2, dtype=np.int32)
        o.data.edges.foreach_get("vertices", e)
        i, j = np.concatenate([e[0::2], e[1::2]]), np.concatenate([e[1::2], e[0::2]])
        n = len(inside)
        many = np.maximum(np.bincount(i, minlength=n), 1)
        light = a[:, 0] + (HIDDEN - a[:, 0]) * inside
        soft, close = light.copy(), inside.copy()
        for _ in range(8):
            soft = 0.4 * soft + 0.6 * np.bincount(i, weights=soft[j], minlength=n) / many
            close = np.maximum(close * 0.4 + 0.6 * np.bincount(i, weights=close[j], minlength=n) / many, close * 0.9)
        light += (soft - light) * np.clip(close * 3, 0, 1)
        a[:, :3] = light[:, None]
        o.data.attributes["Light"].data.foreach_set("color", a.ravel())


def unwrap(obs):
    """A first flat view of every part. Its islands get their size and place once all parts are one.
    Zones (see zone()) are laid out one at a time, so that no island can fold back over itself."""
    for o in obs:
        if "laid" in o:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        me = o.data
        bpy.context.view_layer.objects.active = o
        me.uv_layers.new(name="UVMap")
        zones = np.zeros(len(me.polygons), dtype=np.int32)
        if "zone" in me.attributes:
            first = np.zeros(len(me.polygons), dtype=np.int32)
            me.polygons.foreach_get("loop_start", first)
            zones = read(me, "zone", 1, "int")[loop_points(me)[first]]
        for z in np.unique(zones):
            me.polygons.foreach_set("select", zones == z)
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_mode(type="FACE")
            bpy.ops.uv.smart_project(angle_limit=0.95 if zones.any() else 1.22, island_margin=0.0, area_weight=0.0, correct_aspect=False, scale_to_bounds=False)
            bpy.ops.object.mode_set(mode="OBJECT")
        # Zones lie side by side until they are packed.
        if zones.any():
            uv = uvs(me)
            of = np.zeros(len(me.loops), dtype=np.int32)
            for i, q in enumerate(me.polygons):
                of[q.loop_start:q.loop_start + q.loop_total] = zones[i]
            uv[:, 0] += of * (np.ptp(uv[:, 0]) + 1.0)
            me.uv_layers["UVMap"].data.foreach_set("uv", uv.ravel())


def lay(ob, uv, scale, each):
    """Lays a part out by hand, face by face, in metres: many small pieces of each faces, one after the other.
    unwrap() leaves it as it is, and pack() keeps its pieces together."""
    me = ob.data
    PARTS[ob["paint"]]["laid"] = each
    assert sum(len(q) for q in uv) == len(me.loops), "some faces of %s are gone" % ob.name
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", (uv * np.asarray(scale)[:, None, None]).astype(np.float32).ravel())
    ob["laid"] = True


def zone(ob, numbers):
    """Names the zone of every point, to keep places apart that one could see through each other, like chin and palate."""
    ob.data.attributes.new("zone", "INT", "POINT").data.foreach_set("value", np.asarray(numbers, dtype=np.int32))
    return ob


def uvs(me):
    a = np.zeros(len(me.loops) * 2, dtype=np.float32)
    me.uv_layers["UVMap"].data.foreach_get("uv", a)
    return a.reshape(-1, 2)


def loop_points(me):
    a = np.zeros(len(me.loops), dtype=np.int32)
    me.loops.foreach_get("vertex_index", a)
    return a


def pack(ob):
    me = ob.data
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    loose = np.array(["laid" in q for q in PARTS])[read(me, "part", 1, "int")[loop_points(me)]]
    first = np.zeros(len(me.polygons), dtype=np.int32)
    me.polygons.foreach_get("loop_start", first)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    me.polygons.foreach_set("select", ~loose[first])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="FACE")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    # Faces get more of the texture, and eyes, which are drawn by the game, none.
    dense = np.array([q["dense"] for q in PARTS], dtype=np.float32)
    part = read(me, "part", 1, "int")[loop_points(me)]
    a = uvs(me)
    a = np.where(loose[:, None], a, a * dense[part][:, None])
    me.uv_layers["UVMap"].data.foreach_set("uv", a.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=False, scale=True, margin_method="FRACTION", margin=GAP / SIZE, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    if loose.any():
        tuck(me, loose, part, dense)


def tuck(me, loose, part, dense):
    """Everything else shrinks a little, and the loose locks go into the strip this leaves along two sides, those of one part
    next to each other. Mixed in between the other small pieces they would take on their colours, seen from far away."""
    a = uvs(me)
    faces = np.zeros(len(me.polygons), dtype=np.float32)
    me.polygons.foreach_get("area", faces)
    first = np.zeros(len(me.polygons), dtype=np.int32)
    me.polygons.foreach_get("loop_start", first)
    many = np.zeros(len(me.polygons), dtype=np.int32)
    me.polygons.foreach_get("loop_total", many)
    own = ~loose[first] & (dense[part[first]] > 0)
    # How many metres of skin the picture is wide.
    x, y = a[:, 0].astype(np.float64), a[:, 1].astype(np.float64)
    after = np.arange(len(a)) + 1
    after[first + many - 1] = first
    flat = np.abs(np.add.reduceat((x * y[after] - x[after] * y) * 0.5, first))
    metre = math.sqrt(flat[own].sum() / (faces[own] * dense[part[first[own]]] ** 2).sum())
    pieces = []
    for i in np.unique(part[loose]):
        at = np.nonzero(part == i)[0]
        mine = list(at.reshape(-1, 4 * PARTS[i]["laid"]))
        size = [np.ptp(a[k], axis=0) * metre * dense[i] for k in mine]
        for j in sorted(range(len(mine)), key=lambda j: (-size[j][1], j)):
            pieces.append((mine[j], size[j], metre * dense[i]))
    gap, edge = 1.5 / SIZE, GAP / SIZE

    def rows(s):
        """Where every piece goes if the rest is s wide, or None if they don't fit."""
        out, strip = [], [[0.0, 1.0, s + edge, 1.0], [s + edge, 1.0, 0.0, s]]
        x0, x1, y0, y1 = strip.pop(0)
        x_, y_, high = x0, y0, 0.0
        for _, size, _ in pieces:
            w, h = size * s + gap
            while x_ + w > x1 or y_ + h > y1:
                if x_ > x0 and x_ + w > x1:
                    x_, y_, high = x0, y_ + high, 0.0
                    continue
                if not strip:
                    return None
                x0, x1, y0, y1 = strip.pop(0)
                x_, y_, high = x0, y0, 0.0
            out.append((x_, y_))
            x_, high = x_ + w, max(high, h)
        return out
    s = 0.995
    while (places := rows(s)) is None:
        s -= 0.0025
        assert s > 0.7, "too many loose locks"
    a[~loose] *= s
    for (k, _, big), o in zip(pieces, places):
        a[k] = (a[k] - a[k].min(axis=0)) * big * s + np.array(o) + gap / 2
    me.uv_layers["UVMap"].data.foreach_set("uv", a.astype(np.float32).ravel())
    print("TUCKED %d loose pieces in, the rest is %.3f as wide" % (len(pieces), s))


def spread(me, size):
    """Which triangle covers each pixel, and where on it the pixel lies."""
    me.calc_loop_triangles()
    m = len(me.loop_triangles)
    t = np.zeros(m * 3, dtype=np.int32)
    me.loop_triangles.foreach_get("loops", t)
    t = t.reshape(-1, 3)
    p = uvs(me)[t] * size - 0.5
    lo, hi = np.floor(p.min(axis=1) - 0.6).astype(np.int32), np.ceil(p.max(axis=1) + 0.6).astype(np.int32)
    wide = np.maximum((hi - lo).max(axis=1) + 1, 1)
    which, share = np.full(size * size, -1, dtype=np.int32), np.zeros((size * size, 3), dtype=np.float32)
    best = np.full(size * size, -9.0, dtype=np.float32)
    hits = np.zeros(size * size, dtype=np.int32)
    a, b, c = p[:, 0], p[:, 1], p[:, 2]
    area = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
    ok = np.abs(area) > 1e-7
    last = 0
    for s in (3, 4, 5, 6, 8, 12, 20, 40, 90, 300):
        some = np.nonzero((wide > last) & (wide <= s) & ok)[0]
        last = s
        gy, gx = np.meshgrid(np.arange(s), np.arange(s), indexing="ij")
        gx, gy = gx.ravel(), gy.ravel()
        for k in np.array_split(some, max(1, len(some) * s * s // 6000000)):
            if not len(k):
                continue
            x, y = lo[k, 0:1] + gx, lo[k, 1:2] + gy
            A, B, C, S = a[k][:, None], b[k][:, None], c[k][:, None], area[k][:, None]
            w1 = ((x - A[..., 0]) * (C[..., 1] - A[..., 1]) - (C[..., 0] - A[..., 0]) * (y - A[..., 1])) / S
            w2 = ((B[..., 0] - A[..., 0]) * (y - A[..., 1]) - (x - A[..., 0]) * (B[..., 1] - A[..., 1])) / S
            w0 = 1 - w1 - w2
            # Half a pixel past the edge still counts, so that no seam stays empty.
            low = np.minimum(np.minimum(w0, w1), w2) * np.sqrt(np.abs(S))
            on = (low > -0.75) & (x >= 0) & (y >= 0) & (x < size) & (y < size)
            i, j = np.nonzero(on)
            at = y[i, j] * size + x[i, j]
            np.add.at(hits, at[low[i, j] > 0.02], 1)
            score = np.minimum(low[i, j], 0.0)
            order = np.argsort(score, kind="stable")
            i, j, at, score = i[order], j[order], at[order], score[order]
            better = score >= best[at]
            i, j, at, score = i[better], j[better], at[better], score[better]
            which[at], best[at] = k[i], score
            share[at] = np.stack([w0[i, j], w1[i, j], w2[i, j]], axis=1)
    share = np.clip(share, 0, 1)
    twice = 100.0 * (hits > 1).sum() / max((hits > 0).sum(), 1)
    where = read(me, "part", 1, "int")[loop_points(me)[t[which[hits > 1], 0]]]
    most = np.bincount(where, minlength=1).argsort()[::-1][:4] if len(where) else []
    print("TWICE painted: %.2f%% %s" % (twice, ["%s %d" % (PARTS[i]["name"], (where == i).sum()) for i in most]))
    return which, share / np.maximum(share.sum(axis=1, keepdims=True), 1e-6), loop_points(me)[t]


def fill(img, full):
    """Runs colours on into the empty places, coarser and coarser, so that small versions of the picture keep clean edges."""
    if img.shape[0] <= 1:
        return img
    f = full[..., None].astype(np.float32)
    pool = lambda a: a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]
    much = pool(f)
    small = fill(pool(img * f) / np.maximum(much, 1e-6), much[..., 0] > 0)
    big = np.repeat(np.repeat(small, 2, axis=0), 2, axis=1)
    return np.where(full[..., None], img, big)


def save(path, img, grey=False):
    size = img.shape[0]
    pic = bpy.data.images.new("Out", size, size, alpha=False)
    if grey:
        pic.colorspace_settings.name = "Non-Color"
    px = np.ones((size, size, 4), dtype=np.float32)
    px[..., :3] = np.clip(img, 0, 1)
    pic.pixels.foreach_set(px.ravel())
    if path.endswith(".webp"):
        pic.filepath_raw, pic.file_format = path, "WEBP"
        pic.save(quality=QUALITY)
    else:
        pic.filepath_raw, pic.file_format = path, "PNG"
        pic.save()
    bpy.data.images.remove(pic)


def paint(ob, folder, name, size=SIZE, only=None):
    """With only, just the colours are written, under this name and as .webp: the relief is the same in every colour."""
    me = ob.data
    which, share, tri = spread(me, size)
    full = which >= 0
    corner = tri[which[full]]
    s = share[full]
    take = lambda a: np.einsum("ij,ijk->ik", s, a[corner]) if a.ndim == 2 else np.einsum("ij,ij->i", s, a[corner])
    p, n = take(read(me, "src", 3, "vector")).astype(np.float64), take(read(me, "nrm", 3, "vector")).astype(np.float64)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    light = np.zeros(len(me.vertices) * 4, dtype=np.float32)
    me.attributes["Light"].data.foreach_get("color", light)
    light = take(light.reshape(-1, 4)[:, 0])
    edges = take(edges_of(me).astype(np.float32))
    old = np.zeros(len(me.vertices) * 4, dtype=np.float32)
    if "Col" in me.attributes:
        me.attributes["Col"].data.foreach_get("color", old)
    old = take(old.reshape(-1, 4)[:, :3])
    old = np.where(old <= 0.0031308, old * 12.92, 1.055 * np.maximum(old, 1e-9) ** (1 / 2.4) - 0.055)
    part = read(me, "part", 1, "int")[corner[:, 0]]
    col, high = np.zeros((len(p), 3)), np.zeros(len(p))
    for i, q in enumerate(PARTS):
        at = np.nonzero(part == i)[0]
        for k in np.array_split(at, max(1, len(at) // 150000)):
            if not len(k):
                continue
            h = np.zeros(len(k))
            c = old[k].astype(np.float64) if q["color"] is None else q["color"](p[k], n[k])
            if isinstance(c, tuple):
                c, h = c
            c = np.clip(c, 0, 1)
            if q["grain"]:
                c, more = q["grain"](p[k], n[k], c, edges[k])
                h = h + more
            col[k], high[k] = c, h
    # Teeth and tongue would drown in the shade of the mouth.
    least = np.array([q["lit"] for q in PARTS], dtype=np.float32)[part]
    light = least + (1 - least) * light
    # Corners get darker, and richer in colour instead of grey.
    k = np.clip(light, 0, 1) ** 1.15
    col = np.clip(col, 0, 1) * (DARK * (1 - k)[:, None] + k[:, None])
    img = np.zeros((size, size, 3), dtype=np.float32)
    img.reshape(-1, 3)[full] = col
    rel = np.zeros((size, size, 1), dtype=np.float32)
    rel.reshape(-1, 1)[full] = np.clip(high / RELIEF * 0.5 + 0.5, 0, 1)[:, None]
    full = full.reshape(size, size)
    area = skin_area(me)
    print("PAINTED %d%% of the texture, a pixel is %.4f wide" % (100 * full.mean(), math.sqrt(area / full.sum())))
    if only:
        save(os.path.join(folder, only + ".webp"), fill(img, full))
        return
    save(os.path.join(folder, name + "_skin.png"), fill(img, full))
    save(os.path.join(folder, name + "_relief.png"), np.repeat(fill(rel, full), 3, axis=2), True)


def skin_area(me):
    """The area of the whole skin."""
    a = np.zeros(len(me.polygons), dtype=np.float32)
    me.polygons.foreach_get("area", a)
    return float(a.sum())


def finish(ob):
    """Puts the eyes' own coordinates in, and drops what only the painter needed."""
    me = ob.data
    if "eye" in me.attributes:
        own = read(me, "eye", 3, "vector")[loop_points(me)]
        a = uvs(me)
        a[own[:, 2] > 0.5] = own[own[:, 2] > 0.5, :2]
        me.uv_layers["UVMap"].data.foreach_set("uv", a.ravel())
    for n in ("src", "nrm", "part", "zone", "Light", "Col", "eye"):
        if n in me.attributes:
            me.attributes.remove(me.attributes[n])
