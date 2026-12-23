"""What surfaces are made of, seen close: fur, feathers, cloth, leather, metal. Each grain is a function
of points in the resting model, (points, normals, colours, edges) -> (colours, height). edges is how far
a place stands out: above 0 on ridges, below 0 in creases. Heights are in tens of game units, like the models."""
import numpy as np
from sculpt import v, ramp, mix, hexc


# --- Noise ---

def _hash(x, y, z, seed):
    h = x.astype(np.uint32) * np.uint32(374761393) + y.astype(np.uint32) * np.uint32(668265263) + z.astype(np.uint32) * np.uint32(2246822519) + np.uint32(seed * 3266489917 & 0xFFFFFFFF)
    h ^= h >> np.uint32(15)
    h *= np.uint32(2246822519)
    h ^= h >> np.uint32(13)
    h *= np.uint32(3266489917)
    return h ^ (h >> np.uint32(16))


def _unit(h):
    return (h & np.uint32(0xFFFFFF)).astype(np.float32) / np.float32(0x1000000)


def noise(q, seed=0):
    """Smooth random values from -0.5 to 0.5, one bump per unit."""
    base = np.floor(q).astype(np.int64)
    f = (q - base).astype(np.float32)
    f = f * f * (3 - 2 * f)
    x, y, z = base[:, 0], base[:, 1], base[:, 2]
    out = np.zeros(len(q), dtype=np.float32)
    for i in (0, 1):
        for j in (0, 1):
            w = (f[:, 0] if i else 1 - f[:, 0]) * (f[:, 1] if j else 1 - f[:, 1])
            for k in (0, 1):
                out += w * (f[:, 2] if k else 1 - f[:, 2]) * _unit(_hash(x + i, y + j, z + k, seed))
    return out - 0.5


def cloudy(q, seed=0, octaves=3):
    out, size = 0.0, 1.0
    for i in range(octaves):
        out = out + noise(q * 2.0 ** i, seed + i) * size
        size *= 0.5
    return out


def cells(q, seed=0, loose=0.85):
    """Scattered cells: distance to the nearest middle and to the second nearest, the way there, and a random number per cell."""
    base = np.floor(q).astype(np.int64)
    f = (q - base).astype(np.float32)
    near = np.full(len(q), 9.0, dtype=np.float32)
    second = near.copy()
    way = np.zeros((len(q), 3), dtype=np.float32)
    who = np.zeros(len(q), dtype=np.float32)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                h = _hash(base[:, 0] + i, base[:, 1] + j, base[:, 2] + k, seed)
                a = _unit(h) - 0.5
                b = _unit(h * np.uint32(2654435761) >> np.uint32(5)) - 0.5
                c = _unit(h * np.uint32(1597334677) >> np.uint32(7)) - 0.5
                d = np.stack([f[:, 0] - (i + 0.5 + a * loose), f[:, 1] - (j + 0.5 + b * loose), f[:, 2] - (k + 0.5 + c * loose)], axis=1)
                r = np.einsum("ij,ij->i", d, d)
                new = r < near
                second = np.where(new, near, np.minimum(second, r))
                near = np.where(new, r, near)
                way[new] = d[new]
                who = np.where(new, _unit(h * np.uint32(3812015801) >> np.uint32(3)), who)
    return np.sqrt(near), np.sqrt(second), way, who


# --- Helpers ---

def frame(flow):
    """Two directions square to flow, and flow."""
    f = v(*flow) / np.linalg.norm(v(*flow))
    a = np.cross(f, v(0, 1, 0) if abs(f[1]) < 0.9 else v(1, 0, 0))
    a /= np.linalg.norm(a)
    return a, np.cross(f, a), f


def times(c, k):
    return c * np.asarray(k)[:, None]


def worn(c, edges, light, much):
    """Rubbed bright where it stands out, dirty in the creases."""
    c = mix(c, light, np.clip(edges, 0, 1) * much)
    return times(c, 1 - 0.35 * np.clip(-edges, 0, 1))


def faces(p, n, sharp=5.0):
    """The three flat views of a place, with how much each one counts: [(across, up, share)]."""
    w = np.abs(n) ** sharp
    w = w / np.maximum(w.sum(axis=1, keepdims=True), 1e-9)
    return [(p[:, 1], p[:, 2], w[:, 0]), (p[:, 0], p[:, 2], w[:, 1]), (p[:, 0], p[:, 1], w[:, 2])]


def seam(d, width=0.0022):
    """A pressed-in line where d is 0: how dark, and how deep."""
    k = np.exp(-(d / width) ** 2)
    return k, -0.0022 * k


def stitches(d, along, every=0.0135, half=0.0017):
    """A row of thread along the line where d is 0: where the thread is, and how high."""
    t = np.abs((along / every) % 1.0 - 0.5) * every
    k = ramp(-np.abs(d), -half * 1.5, -half * 0.5) * ramp(-t, -every * 0.36, -every * 0.27)
    return k, 0.0016 * k


def sewn(c, h, d, along, dark, thread, on=1.0, rows=(0.0065,), much=0.9):
    """A seam where d is 0, with rows of stitches beside it, wherever on is 1. Returns the new colours and heights."""
    k, deep = seam(d)
    c, h = mix(c, dark, k * on * much), h + deep * on
    for o in rows:
        k, up = stitches(d - o, along)
        c, h = mix(c, thread, k * on), h + up * on
    return c, h


# --- Grains ---

def fur(flow=(-0.8, 0, -0.6), other=(0, 0, -1), wide=62.0, long=19.0, deep=1.0, contrast=1.0):
    """Brushed strands that lie along flow, or along other where the surface faces flow head on, in soft locks."""
    def lie(p, flow, seed):
        a, b, f = frame(flow)
        w = p + 0.016 * np.stack([noise(p * 10, seed + 20 + i) for i in range(3)], axis=1) + 0.0035 * np.stack([noise(p * 45, seed + 30 + i) for i in range(3)], axis=1)
        q = np.stack([w @ a * wide, w @ b * wide, w @ f * long], axis=1)
        # Hairs of three thicknesses. Taking the size of the noise makes thin dark partings between round strands.
        thick = 1 - 2.6 * np.abs(noise(q * v(1.1, 1.1, 0.55), seed + 4))
        hair = 1 - 2.6 * np.abs(noise(q * v(2.5, 2.5, 0.75), seed + 5))
        fine = 1 - 2.6 * np.abs(noise(q * v(5.2, 5.2, 1.0), seed + 6))
        lock = noise(q * v(0.45, 0.45, 0.5), seed + 7)
        # Locks end in light tips and throw a little shade on what lies below them.
        way = (w @ f * long * 0.42 + 1.4 * noise(q * v(0.8, 0.8, 0.12), seed + 8)) % 1.0
        tip = ramp(way, 0.0, 0.80) * (1 - ramp(way, 0.86, 1.0))
        k = 0.42 * thick + 0.36 * hair + 0.22 * fine - 0.35
        shade = 1 + contrast * (0.42 * k + 0.20 * lock + 0.15 * (tip - 0.5))
        return shade, 0.0030 * k + 0.0016 * tip

    def g(p, n, c, edges):
        s1, h1 = lie(p, flow, 1)
        s2, h2 = lie(p, other, 2)
        f = v(*flow) / np.linalg.norm(v(*flow))
        t = ramp(np.abs(n @ f), 0.62, 0.86)
        s, h = s1 * (1 - t) + s2 * t, h1 * (1 - t) + h2 * t
        return times(worn(c, edges, np.minimum(c.mean(axis=0) * 1.5, 1.0), 0.22), s), h * deep
    return g


def _layers(u, t, seed, long, pointed):
    """Feathers in staggered rows, each lying over the row below. Gives the place on the feather that is on top
    (across from -0.5 to 0.5, along from 0 to 1), a random number for it, and the shade it lies in."""
    n = len(u)
    du, along, who = np.zeros(n), np.zeros(n), np.zeros(n)
    found, shade = np.zeros(n, dtype=bool), np.zeros(n)
    row = np.floor(t)
    for k in range(int(np.ceil(long)) + 1, -1, -1):
        j = row - k
        off = 0.5 * (j % 2)
        i = np.round(u - off)
        h = _hash(i.astype(np.int64), j.astype(np.int64), np.zeros(n, dtype=np.int64), seed)
        a, b = _unit(h), _unit(h * np.uint32(2654435761) >> np.uint32(5))
        d = u - off - i + 0.10 * (b - 0.5) * (t - j) / long
        s = (t - j) / (long * (0.86 + 0.28 * a))
        half = 0.60 * np.sqrt(np.clip(1 - np.clip((s - 0.45) / 0.55, 0, 1) ** pointed, 0, 1))
        on = (np.abs(d) < half) & (s < 1) & ~found
        past = np.maximum(np.abs(d) - half, 0) + np.maximum(s - 1, 0) * long
        shade = np.where(found | on, shade, np.maximum(shade, np.exp(-past / 0.16) * (s < 1.3) * (s > 0.3)))
        du[on], along[on], who[on] = d[on], s[on], b[on]
        found |= on
    return du, along, who, shade


def feathers(flow=(-0.55, 0, -0.83), wide=24.0, rows=24.0, deep=1.0, contrast=1.0, long=2.2, pointed=1.5):
    """Feathers that overlap like roof tiles, each with a quill, slanting barbs and a light rim."""
    a, b, f = frame(flow)

    def lay(p, side, seed):
        w = p + 0.006 * np.stack([noise(p * 12, seed + 40 + i) for i in range(3)], axis=1)
        du, s, who, shade = _layers(w @ side * wide, w @ f * rows, seed, long, pointed)
        barbs = np.sin((s * long / rows * 1.0 - np.abs(du) / wide * 1.1) * 2 * np.pi / 0.0105)
        quill = np.exp(-(du / 0.045) ** 2) * ramp(0.88 - s, 0.0, 0.15)
        light = 1 + contrast * (0.20 * (s - 0.55) + 0.16 * (who - 0.5) + 0.055 * barbs - 0.13 * quill - 0.42 * shade)
        return light, deep * (0.0034 * s + 0.0006 * barbs + 0.0010 * quill - 0.0030 * shade)

    def g(p, n, c, edges):
        s1, h1 = lay(p, a, 3)
        s2, h2 = lay(p, b, 5)
        t = ramp(np.abs(n @ a) - np.abs(n @ b), -0.08, 0.08)
        return times(times(c, 1 - 0.3 * np.clip(-edges, 0, 1)), s1 * (1 - t) + s2 * t), h1 * (1 - t) + h2 * t
    return g


def cloth(every=0.0115, much=1.0, folds=1.0, dirt=0.10, twill=False):
    """Woven thread. twill runs it slantwise, like a suit or a uniform."""
    def g(p, n, c, edges):
        shade, h = 0.0, 0.0
        for s, t, share in faces(p, n):
            if twill:
                k = 0.5 + 0.5 * np.sin((s + t) * 2 * np.pi / every) * (0.75 + 0.25 * np.sin((s - t) * 2 * np.pi / every * 0.5))
            else:
                x, y = s / every, t / every
                over = (np.floor(x) + np.floor(y)) % 2
                k = np.where(over > 0.5, np.sin(np.pi * (x % 1)) * (0.6 + 0.4 * np.sin(np.pi * (y % 1))), np.sin(np.pi * (y % 1)) * (0.6 + 0.4 * np.sin(np.pi * (x % 1))))
            shade, h = shade + k * share, h + k * share
        crease = cloudy(p * v(13, 13, 21), 11)
        c = worn(c, edges, np.minimum(c * 1.25 + 0.03, 1.0), 0.5)
        return times(c, 1 + much * 0.20 * (shade - 0.55) + 0.16 * crease * folds + dirt * cloudy(p * 5.0, 15)), much * 0.0011 * shade + folds * 0.0030 * crease
    return g


def leather(size=70.0, much=1.0, light=None, wear=0.55, creases=1.0):
    """Grain, creases, and edges rubbed pale."""
    def g(p, n, c, edges):
        d1, d2, _, who = cells(p * size, 21)
        crack = ramp(d2 - d1, 0.0, 0.16)
        fine1, fine2, _, _ = cells(p * size * 2.3, 22)
        fine = ramp(fine2 - fine1, 0.0, 0.22)
        broad = cloudy(p * 12.0, 23)
        line = np.exp(-(noise(p * v(26, 26, 34), 27) / 0.035) ** 2) * ramp(noise(p * 7, 28), -0.05, 0.2)
        rub = np.clip(edges * 1.2 + 0.9 * np.clip(cloudy(p * 19, 25) - 0.16, 0, 1), 0, 1)
        c = mix(c, c * 1.55 + 0.05 if light is None else light, rub * wear)
        c = times(c, (1 - 0.30 * np.clip(-edges, 0, 1)) * (1 + 0.24 * broad - much * 0.16 * (1 - crack) - much * 0.06 * (1 - fine) + 0.06 * (who - 0.5) - 0.22 * line * creases))
        return c, much * (0.0014 * crack + 0.0006 * fine) - 0.0022 * line * creases
    return g


def fleece(size=52.0, deep=1.0):
    """Sheepskin: tight curls."""
    def g(p, n, c, edges):
        w = p + 0.012 * np.stack([noise(p * 40, 60 + i) for i in range(3)], axis=1)
        d1, d2, way, who = cells(w * size, 31)
        curl = np.sin(d1 * 15 + np.arctan2(way[:, 0], way[:, 2]) + who * 6)
        round_ = ramp(-d1, -0.72, -0.1)
        return times(c, 0.74 + 0.30 * round_ + 0.07 * curl + 0.10 * (who - 0.5)), deep * (0.0062 * round_ + 0.0010 * curl)
    return g


def metal(light=1.35, scratch=1.0, dirt=0.35):
    """Brushed and used: scratches, bright edges, grime in the corners."""
    def g(p, n, c, edges):
        a = noise(p * v(300, 40, 40), 41) + noise(p * v(40, 300, 60), 42)
        dents = cloudy(p * 24, 43)
        c = mix(c, np.minimum(c * light + 0.04, 1.0), np.clip(edges * 1.3, 0, 1) * 0.85)
        return times(c, (1 - dirt * np.clip(-edges * 1.6, 0, 1)) * (1 + scratch * 0.12 * a + 0.16 * dents)), scratch * 0.0005 * a + 0.0010 * dents
    return g


def horn(flow=(1, 0, -0.3)):
    """Beaks, claws and noses: smooth, with growth lines."""
    a, b, f = frame(flow)

    def g(p, n, c, edges):
        w = p @ f + 0.010 * noise(p * 14, 51)
        rings = np.sin(w * 330) * 0.5 + np.sin(w * 131 + 2)
        fibre = noise(np.stack([p @ a * 120, p @ b * 120, p @ f * 16], axis=1), 52)
        return times(worn(c, edges, np.minimum(c * 1.25 + 0.04, 1), 0.4), 1 + 0.035 * rings + 0.13 * fibre + 0.10 * cloudy(p * 16, 53)), 0.0004 * rings + 0.0007 * fibre
    return g


def hide(size=110.0):
    """Bare skin of paws, noses and tongues: small pebbles."""
    def g(p, n, c, edges):
        d1, d2, _, who = cells(p * size, 61)
        k = ramp(d2 - d1, 0.0, 0.25)
        return times(worn(c, edges, np.minimum(c * 1.3 + 0.03, 1), 0.4), 0.86 + 0.16 * k + 0.08 * (who - 0.5) + 0.14 * cloudy(p * 15, 62)), 0.0017 * k
    return g


def plain(much=1.0):
    def g(p, n, c, edges):
        return times(worn(c, edges, np.minimum(c * 1.2 + 0.03, 1), 0.4), 1 + 0.10 * much * cloudy(p * 15, 71)), np.zeros(len(p))
    return g
