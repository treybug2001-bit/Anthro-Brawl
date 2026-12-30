"""Fur and feathers that stand off the body, so that its outline is not as smooth as a toy's. Every lock is a small curved blade
that grows out of a finished part, in its colours, on its bones and lit like it: there is no seam to see, only a ragged edge."""
import numpy as np
from sculpt import *
import skin

# Along a lock: how far, how wide, how thick, how bright.
FURRY = ((0.0, 0.80, 0.55, 0.88), (0.30, 1.0, 0.50, 0.96), (0.62, 0.66, 0.36, 1.05), (1.0, 0.03, 0.05, 1.16))
FEATHERY = ((0.0, 0.70, 0.30, 0.84), (0.35, 1.0, 0.24, 0.96), (0.72, 0.92, 0.16, 1.04), (0.92, 0.50, 0.10, 1.12), (1.0, 0.05, 0.04, 1.14))


def spots(p, much, gap, seed):
    """Picks points at random that lie at least gap apart, where much is above 0. gap is a number, or one for each point."""
    rng = np.random.default_rng(seed)
    gap = np.broadcast_to(gap, len(p))
    order = rng.permutation(np.nonzero(much > rng.random(len(p)) * 0.999)[0])
    cell = float(gap[order].max()) if len(order) else 1.0
    grid, out = {}, []
    for i in order:
        q = p[i]
        k = tuple((q // cell).astype(int))
        near = (j for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) for j in grid.get((k[0] + a, k[1] + b, k[2] + c), ()))
        if all(((p[j] - q) ** 2).sum() > gap[i] ** 2 for j in near):
            grid.setdefault(k, []).append(i)
            out.append(i)
    return np.array(out, dtype=int)


def grow_on(r, ob, weights, color, mat, much, way, long, wide=0.30, gap=0.020, lift=24.0, curl=0.5, seed=1, shape=FURRY, wild=16.0, name="Locks", tint=0.07):
    """ob is the part it grows on, right after it was attached, with the weights and the colour it was given.
    much(points, normals): 0 where nothing grows, 1 where it is thick. way: which way it lies, one direction or a function.
    long: the length, a number or a function. wide: the width, as a share of that. lift: how far it stands off, in degrees.
    curl: 0 is straight, 1 comes back to lie flat, below 0 the tips turn outward. wild: how unruly it is, in degrees."""
    me = ob.data
    p, n = skin.read(me, "src", 3, "vector").astype(np.float64), skin.read(me, "nrm", 3, "vector").astype(np.float64)
    of = lambda f, i: f(p[i], n[i]) if callable(f) else np.broadcast_to(np.asarray(f, dtype=np.float64), (len(i), 3) if np.ndim(f) else len(i))
    every = np.arange(len(p))
    i = spots(p, np.asarray(much(p, n), dtype=np.float64), of(gap, every), seed)
    rng = np.random.default_rng(seed + 1000)
    p, n, L, W = p[i], n[i], of(long, i) * rng.uniform(0.78, 1.18, len(i)), of(way, i)
    m = len(i)
    dot = lambda a, b: (a * b).sum(axis=1, keepdims=True)
    unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9)
    along = unit(W - n * dot(W, n))
    side = np.cross(n, along)
    a = np.radians(rng.normal(0, wild, m))[:, None]
    along, side = along * np.cos(a) + side * np.sin(a), side * np.cos(a) - along * np.sin(a)
    up = np.tan(np.radians(np.clip(rng.normal(lift, lift * 0.25, m), 4, 75)))[:, None]
    L, half = L[:, None], L[:, None] * wide * 0.5
    c = color(p, n) if callable(color) else np.tile(color, (m, 1))
    c = (c[0] if isinstance(c, tuple) else c) * (1 + rng.uniform(-tint, tint, m))[:, None]
    verts, normals, colors = [], [], []
    stretch = 1 / np.sqrt(1 + up ** 2)
    for t, broad, thick, light in shape:
        mid = p - n * half * 0.55 + L * stretch * (along * t + n * up * (t - curl * t * t))
        for s, h in ((-1, 0), (0, 1), (1, 0), (0, -0.6)):
            verts.append(mid + side * s * half * broad + n * h * half * thick)
            # Lit like the skin it grows on, and only a little by its own shape: from far away a coat of fur must not glitter.
            normals.append(unit(n + side * s * 0.20 + along * 0.12 * t))
            colors.append(np.clip(c * light, 0, 1))
    rows = len(shape)
    pack = lambda q: np.stack(q, axis=1).reshape(-1, 3)
    base = np.array([(j * 4 + k, (j + 1) * 4 + k, (j + 1) * 4 + (k + 1) % 4, j * 4 + (k + 1) % 4) for j in range(rows - 1) for k in range(4)])
    faces = (base[None] + np.arange(m)[:, None, None] * rows * 4).reshape(-1, 4)
    lock = painted(ob.name + name, pack(verts), [tuple(f) for f in faces.tolist()], pack(colors))
    lock.data.attributes["nrm"].data.foreach_set("vector", pack(normals).astype(np.float32).ravel())
    lock.data.attributes.new("soft", "BOOLEAN", "POINT").data.foreach_set("value", np.ones(len(lock.data.vertices), dtype=bool))
    # The four sides of each lock lie flat next to each other.
    round_ = np.array([[(k, t0), (k, t1), (k + 1, t1), (k + 1, t0)] for t0, t1 in zip([q[0] for q in shape], [q[0] for q in shape][1:]) for k in range(4)], dtype=np.float64)
    uv = np.tile(round_[None], (m, 1, 1, 1))
    uv[..., 0] *= wide * 0.6
    skin.lay(lock, uv.reshape(-1, 4, 2), np.repeat(L[:, 0], len(base)), len(base))
    skin.PARTS[lock["paint"]]["lit"] = 0.35
    skin.PARTS[lock["paint"]]["dense"] = 0.8 * skin.PARTS[ob["paint"]]["dense"]
    where = np.repeat(p, rows * 4, axis=0)
    w = weights if isinstance(weights, str) else (lambda _: weights(where))
    r.attach(lock, w, mat)
    lock.data.normals_split_custom_set_from_vertices([tuple(q) for q in pack(normals)])
    print("LOCKS %s: %d" % (lock.name, m))
    return lock
