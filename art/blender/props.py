"""What Bruno brings to his smashes: a baseball bat, a folding steel chair and a sledgehammer.

Each is built lying along X, in tens of game units: X runs from the end he holds to the end that hits, with 0
between his hands, Y is across, and Z is the way it strikes. wield() in rig.py puts it into his fists."""
from parts import *
from grain import noise, cloudy

# Where his right and his left fist close round each of them: along, across.
GRIPS = {"bat": ((0.132, 0), (-0.132, 0)), "chair": ((0, -0.250), (0, 0.250)), "hammer": ((0.134, 0), (-0.134, 0))}
# Where the game hangs the hitboxes, and the inner edge of the trail: (tool, how far along).
POINTS = {"bat": ("bat", 0.80), "bat_mid": ("bat", 0.42), "chair": ("chair", 0.68), "chair_mid": ("chair", 0.24), "hammer": ("hammer", 0.90), "haft": ("hammer", 0.46)}

TWO = lambda c, p: np.tile(c, (len(p), 1))


def spun(profile):
    """A shape turned on a lathe round X: [(along, radius), ...]."""
    a, r = np.array(profile, dtype=np.float64).T

    def f(p):
        q = np.hypot(p[:, 1], p[:, 2])
        d = np.full(len(p), 1e9)
        for i in range(len(a) - 1):
            k = v(a[i + 1] - a[i], r[i + 1] - r[i])
            m = np.stack([p[:, 0] - a[i], q - r[i]], axis=1)
            t = np.clip(m @ k / max(k @ k, 1e-12), 0, 1)
            d = np.minimum(d, np.linalg.norm(m - t[:, None] * k, axis=1))
        inside = (q < np.interp(p[:, 0], a, r)) & (p[:, 0] > a[0]) & (p[:, 0] < a[-1])
        return np.where(inside, -d, d)
    return f


def wrapped(p, every, slope=1.0):
    """Tape wound round X: 0 to 1 across each turn, and 1 along the edge where the next turn lies over it."""
    t = (p[:, 0] / every + slope * np.arctan2(p[:, 2], p[:, 1]) / (2 * math.pi)) % 1.0
    return t, np.exp(-((t - 0.04) / 0.07) ** 2)


def bat(c):
    """Ash, taped grip, two rings and a burnt-in star. It has seen some use."""
    whole = spun([(-0.330, 0.0), (-0.328, 0.040), (-0.318, 0.053), (-0.302, 0.055), (-0.288, 0.047), (-0.268, 0.034), (-0.20, 0.030), (0.10, 0.030), (0.24, 0.034), (0.36, 0.044),
                  (0.50, 0.060), (0.62, 0.072), (0.74, 0.0785), (0.90, 0.0800), (0.955, 0.077), (0.985, 0.066), (0.992, 0.050), (0.978, 0.030), (0.972, 0.0)])

    def color(p, n):
        x, turn = p[:, 0], np.arctan2(p[:, 2], p[:, 1])
        # The grain of the wood runs along it in long flames.
        rings = np.sin((p[:, 1] * 150 + 5.0 * noise(p * v(3.2, 9, 9), 11) + p[:, 2] * 34))
        col = mix(TWO(c.WOOD, p), c.WOOD_D, ramp(rings, 0.25, 0.95) * 0.55)
        col = mix(col, c.WOOD_D * 0.72, ramp(noise(p * v(16, 150, 150), 12), 0.18, 0.34) * 0.50)
        h = 0.0008 * rings
        # Scuffs and a few dents where it has met with resistance.
        hurt = ramp(x, 0.52, 0.66)
        dent = ramp(noise(p * v(16, 20, 20), 13), 0.23, 0.34) * hurt
        col, h = mix(col, c.WOOD_D * 0.62, dent * 0.75), h - 0.0050 * dent
        col = mix(col, np.minimum(c.WOOD * 1.16 + 0.05, 1), ramp(noise(p * v(60, 26, 26), 14), 0.24, 0.34) * hurt * 0.75)
        # Rings above the grip, and one round the end.
        for at, wide, dye in ((0.255, 0.016, c.MASK), (0.290, 0.006, c.STAR), (0.930, 0.007, c.WOOD_D * 0.5)):
            col = mix(col, dye, ramp(wide - np.abs(x - at), -0.001, 0.001) * 0.92)
        # The star is burnt in on both sides.
        s_ = outline(star(5, 0.064, 0.027), lambda q: q[:, 0] - 0.720, lambda q: np.abs(np.arctan2(q[:, 2], np.abs(q[:, 1]))) * np.sign(q[:, 2]) * 0.078)(p)
        burn = ramp(-np.abs(s_), -0.0085, -0.0045)
        col, h = mix(col, INK * 1.1, burn * 0.88), h - 0.0026 * burn
        # Tape round the grip, down to the knob.
        on = ramp(0.196 - x, -0.001, 0.001) * ramp(x, -0.275, -0.272)
        t, lap = wrapped(p, 0.034)
        cloth_ = mix(mix(TWO(c.MASK, p), c.MASK_D, lap * 0.8), c.MASK * 1.18 + 0.02, ramp(t, 0.55, 0.95) * 0.35)
        cloth_ = mix(cloth_, c.DIRT, ramp(noise(p * 17, 15), 0.10, 0.34) * 0.35)
        col, h = mix(col, cloth_, on), h * (1 - on) + on * (0.0042 * t - 0.0010)
        return col, h
    return [mesh("Propbat", whole, (-0.36, -0.10, -0.10), (1.02, 0.10, 0.10), 0.0074, color)]


def chair(c):
    """Folded flat: the front frame that carries the backrest, the seat, and the hind legs between them."""
    y0, y1, r0, r1 = 0.250, 0.128, 0.0245, 0.0215

    def bow(y, x_from, x_to, r, z, corner):
        """A tube bent into a U, open toward the end he holds."""
        arc = [v(x_to - corner + corner * math.sin(t), y - corner + corner * math.cos(t), z) for t in np.linspace(0, math.pi / 2, 6)]
        half_ = [v(x_from, y, z)] + arc + [v(x_to, 0, z)]
        return mirror(path(half_, [r] * len(half_)))
    front = bow(y0, -0.250, 0.850, r0, 0.0, 0.085)
    hind = bow(y1, -0.262, 0.330, r1, -0.034, 0.040)
    bars = add(0.006, cap((-0.170, -y0, 0), (-0.170, y0, 0), 0.0165), cap((-0.205, -y1, -0.034), (-0.205, y1, -0.034), 0.0150))
    # The hinge pins, and the arms that slide when it folds.
    pins = mirror(cap((0.315, y1, -0.034), (0.315, y0, 0.0), 0.0165))
    slab = lambda x, y, hx, hy, corner: (lambda p: np.linalg.norm(np.maximum(np.abs(np.stack([p[:, 0] - x, p[:, 1] - y], axis=1)) - v(hx - corner, hy - corner), 0), axis=1) - corner)
    seat_ = slab(0.350, 0.0, 0.205, 0.200, 0.055)
    seat = lambda p: smax(seat_(p), np.abs(p[:, 2] - 0.012 + 0.010 * np.exp(-(seat_(p) / 0.05 + 0.2) ** 2) + 0.012 * ramp(-seat_(p), 0.02, 0.12)) - 0.0135, 0.006)
    rest_ = slab(0.722, 0.0, 0.108, 0.232, 0.030)
    dish = lambda p: 0.020 * (1 - (p[:, 1] / 0.23) ** 2)
    rest = lambda p: smax(rest_(p), np.abs(p[:, 2] + dish(p) - 0.004) - 0.0125, 0.006)
    feet = add(0.004, mirror(cap((-0.288, y0, 0), (-0.232, y0, 0), 0.0335)), mirror(cap((-0.292, y1, -0.034), (-0.244, y1, -0.034), 0.0300)))
    whole = add(0.008, add(0.006, front, hind, bars), pins)
    whole = add(0.006, add(0.004, whole, seat, rest), feet)

    def color(p, n):
        x, y, a, z = p[:, 0], p[:, 1], np.abs(p[:, 1]), p[:, 2]
        col, h = TWO(c.STEEL, p), 0.0010 * cloudy(p * 9, 21)
        plate = np.minimum(seat_(p), rest_(p)) < 0.004
        flat_ = plate & (np.abs(n[:, 2]) > 0.5)
        # Paint that has chipped off down to the bare metal, and rust where it has been left at that.
        chip = ramp(noise(p * 21, 22) + 0.5 * noise(p * 60, 23), 0.25, 0.31)
        col = mix(col, c.STEEL_L, chip * 0.9)
        h = h - 0.0016 * chip
        rust = ramp(noise(p * 13, 24) + 0.4 * noise(p * 44, 25), 0.30, 0.42)
        col = mix(col, c.RUST, rust * 0.65)
        # Dents, from heads.
        dent = ramp(cloudy(p * v(9, 9, 2), 26), 0.10, 0.30) * flat_
        h, col = h - 0.0070 * dent, mix(col, c.STEEL * 0.72, dent * 0.45)
        # A pressed line follows the rim of the seat and the backrest.
        for d in (seat_(p) + 0.030, rest_(p) + 0.026):
            line = np.exp(-(d / 0.0050) ** 2) * flat_
            h, col = h - 0.0046 * line, mix(col, c.STEEL * 0.55, line * 0.7)
        # His star is sprayed on both, with a stencil that has slipped.
        for at, size in ((0.350, 0.108), (0.722, 0.066)):
            s_ = outline(star(5, size, size * 0.42, 0.0), lambda q: q[:, 0] - at + 0.004, lambda q: q[:, 1])(p)
            on = ramp(-s_, -0.003, 0.003) * flat_ * (1 - 0.85 * chip) * ramp(noise(p * 90, 27), -0.42, -0.10)
            col = mix(col, c.STAR, on * 0.92)
        # Rubber feet, black hinges and bright rivets.
        col = mix(col, INK * 1.25, ramp(-feet(p), -0.004, -0.001))
        for at in (0.225, 0.475):
            d = np.hypot(x - at, a - 0.180)
            col, h = mix(col, c.STEEL_L, ramp(-d, -0.0125, -0.0105) * flat_), h + 0.0060 * ramp(-d, -0.0130, -0.0060) * flat_
        for at in (0.645, 0.800):
            d = np.hypot(x - at, a - 0.205)
            col, h = mix(col, c.STEEL_L, ramp(-d, -0.0125, -0.0105) * flat_), h + 0.0060 * ramp(-d, -0.0130, -0.0060) * flat_
        # Tape where he takes hold of it.
        on = ramp(0.150 - np.abs(x), -0.001, 0.001) * (a > 0.205)
        t, lap = wrapped(p * v(1, 1, 1) - v(0, 1, 0) * (np.sign(y) * y0)[:, None], 0.036)
        cloth_ = mix(mix(TWO(c.TAPE, p), c.TAPE_D, lap), c.DIRT, ramp(noise(p * 15, 28), 0.10, 0.34) * 0.4)
        return mix(col, cloth_, on), h * (1 - on) + on * (0.0036 * t)
    return [mesh("Propchair", whole, (-0.35, -0.30, -0.09), (0.90, 0.30, 0.05), 0.0082, color)]


def hammer(c):
    """Twenty pounds of steel on a hickory handle."""
    haft = spun([(-0.322, 0.0), (-0.320, 0.030), (-0.310, 0.0375), (-0.290, 0.0370), (-0.266, 0.0325), (-0.10, 0.0305), (0.30, 0.0300), (0.62, 0.0325), (0.80, 0.0370), (1.012, 0.0380), (1.016, 0.0)])
    haft = squash(haft, (0, 0, 0), (1, 0.94, 1.08))
    # Eight-sided, thickest at both faces, with a waist where the handle goes through.
    eight = lambda p, r: np.max([np.abs((p[:, 0] - 0.900) * math.cos(t) + p[:, 1] * math.sin(t)) for t in np.arange(4) * math.pi / 4], axis=0) - r
    waist = lambda p: 0.112 - 0.020 * np.exp(-(p[:, 2] / 0.075) ** 2)
    head = lambda p: smax(eight(p, waist(p)), np.abs(p[:, 2]) - 0.205, 0.022)
    collar = disc((0.782, 0, 0), 0.047, 0.018, rot(0, 90, 0), 0.008)
    handle = cut(add(0.005, haft, collar), grow(head, -0.012))

    def color(p, n):
        x, z = p[:, 0], p[:, 2]
        rings = np.sin(p[:, 1] * 170 + 5.0 * noise(p * v(3.0, 9, 9), 31) + z * 40)
        col = mix(TWO(c.HAFT, p), c.WOOD_D * 0.8, ramp(rings, 0.2, 0.95) * 0.5)
        col = mix(col, c.WOOD_D * 0.55, ramp(noise(p * v(14, 120, 120), 32), 0.17, 0.34) * 0.5)
        h = 0.0008 * rings
        # Scorched and splintered under the head, where it has missed.
        miss = ramp(x, 0.58, 0.76) * ramp(noise(p * v(22, 60, 60), 33), 0.0, 0.30)
        col, h = mix(col, INK, miss * 0.45), h - 0.0030 * miss
        # Tape round the grip.
        on = ramp(0.262 - x, -0.001, 0.001) * ramp(x, -0.262, -0.259)
        t, lap = wrapped(p, 0.036)
        cloth_ = mix(mix(TWO(c.STRAP * 1.25 + 0.03, p), INK * 0.7, lap * 0.9), c.DIRT, ramp(noise(p * 16, 34), 0.12, 0.34) * 0.35)
        col, h = mix(col, cloth_, on), h * (1 - on) + on * (0.0042 * t - 0.0010)
        # The head: paint round the middle, bare and battered toward the faces.
        iron = ramp(-head(p), -0.004, -0.001) * (np.hypot(p[:, 1], z) > 0.0) * (x < 1.0125)
        far = np.abs(z)
        rag = 0.012 * noise(p * v(40, 40, 24), 35)
        steel = mix(TWO(c.STEEL_L * 0.86, p), c.STEEL * 0.62, ramp(cloudy(p * 14, 36), -0.05, 0.30) * 0.6)
        paint_ = mix(TWO(c.MASK, p), c.MASK_D, ramp(cloudy(p * 11, 37), 0.0, 0.3) * 0.4)
        paint_ = mix(paint_, c.STEEL_L * 0.8, ramp(noise(p * 30, 38) + 0.4 * noise(p * 80, 39), 0.26, 0.32))
        cover = ramp(0.118 - far + rag, -0.002, 0.002)
        steel = mix(steel, paint_, cover)
        steel = mix(steel, c.STAR, ramp(0.0075 - np.abs(far - 0.108 - rag), -0.001, 0.001) * 0.9)
        # A star on its cheeks, scars across its faces.
        s_ = outline(star(5, 0.062, 0.026, 0.0), lambda q: q[:, 0] - 0.900, lambda q: q[:, 2])(p)
        cheek = ramp(-s_, -0.002, 0.002) * (np.abs(n[:, 1]) > 0.6)
        steel = mix(steel, c.STAR, cheek * 0.95)
        face = ramp(far, 0.196, 0.203)
        scar = ramp(noise(p * v(24, 90, 1), 40), 0.16, 0.30) * face
        up = -0.0030 * scar + 0.0022 * cheek + 0.0022 * cloudy(p * 20, 41) - 0.0055 * ramp(cloudy(p * 13, 42), 0.14, 0.30)
        steel = mix(steel, INK, scar * 0.5)
        col, h = mix(col, steel, iron), h * (1 - iron) + up * iron
        # The end of the handle shows on top, with its wedge.
        cap_ = (x > 1.004) * (np.hypot(p[:, 1], z) < 0.037)
        col = mix(col, c.STEEL * 0.7, cap_ * ramp(0.0055 - np.abs(p[:, 1]), -0.001, 0.001))
        ring_ = ramp(-collar(p), -0.004, -0.001) * (1 - iron)
        return mix(col, INK * 1.1, ring_), h
    return [mesh("Prophammerhaft", handle, (-0.40, -0.08, -0.08), (1.04, 0.08, 0.08), 0.0074, color), mesh("Prophammer", head, (0.76, -0.14, -0.23), (1.04, 0.14, 0.23), 0.0080, color)]
