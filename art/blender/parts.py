"""Body parts shared by the characters: hands, boots, eyes and weight recipes."""
import math
import bpy
import numpy as np
import skin
from sculpt import *
from grain import *
from locks import grow_on, FEATHERY
from rig import SIDES, blend, stuff

INK = hexc("#17130f")


def arm_frame(rig, side):
    """Wrist position and axes: along the fingers, thumb side, palm side."""
    k = 1 if side == "L" else -1
    d = rig.dir("hand." + side)
    e = v(1, 0, 0)
    n = np.cross(d, e) * k
    n = n / np.linalg.norm(n)
    if n[1] * k > 0:
        n = -n
    return rig.head["hand." + side], d, e, n


# How far each finger folds in an open hand, from the little finger to the index: nobody holds them all straight, or all alike.
FOLD = (1.30, 1.12, 0.94, 0.76)
FINGERS = (-0.054, -0.018, 0.018, 0.054)
LONG = (0.88, 1.0, 1.05, 0.95)


def finger(i, how="loose"):
    """The joints of one finger, from the knuckle on: along the hand, toward the thumb, toward the palm."""
    b, long, k = FINGERS[i], LONG[i], FOLD[i]
    if how == "fist":
        return [(0.065, b, -0.004), (0.106 * long, b * 0.98, 0.004), (0.108 * long, b * 0.96, 0.050), (0.070, b * 0.94, 0.066), (0.052, b * 0.94, 0.044)]
    if how == "grip":
        return [(0.07, b, 0), (0.115 * long, b, 0.012), (0.125, b, 0.055), (0.085, b, 0.085), (0.055, b, 0.075)]
    if how == "flat":
        # A hand to strike with its edge: the fingers together, long, and still a little bent.
        return [(0.07, b, 0), (0.119 * long, b * 0.97, 0.005 * k), (0.154 * long, b * 0.94, 0.021 * k), (0.175 * long, b * 0.91, 0.045 * k)]
    if how == "spread":
        return [(0.065, b * 0.95, 0), (0.112 * long, b * 1.28, 0.003 * k), (0.148 * long, b * 1.52, 0.020 * k), (0.168 * long, b * 1.66, 0.047 * k)]
    return [(0.07, b, 0), (0.118 * long, b * 1.05, 0.008), (0.145 * long, b * 1.05, 0.036), (0.140 * long, b, 0.068)]


def thumb_of(how="loose"):
    return {
        # Folded across the front of the fingers.
        "fist": [(0.02, 0.048, 0.008), (0.055, 0.074, 0.040), (0.082, 0.050, 0.078), (0.084, 0.012, 0.086)],
        "grip": [(0.03, 0.045, 0.01), (0.06, 0.075, 0.035), (0.085, 0.055, 0.075), (0.09, 0.02, 0.092)],
        "spread": [(0.015, 0.038, 0.004), (0.042, 0.088, 0.018), (0.078, 0.112, 0.046)],
        "flat": [(0.02, 0.04, 0.002), (0.056, 0.074, 0.022), (0.096, 0.076, 0.046)],
    }.get(how, [(0.02, 0.04, 0.0), (0.055, 0.082, 0.016), (0.092, 0.092, 0.036)])


def nail_places(rig, side, s, how, on=0.0045):
    """Where the nails of an open hand sit: [(place, axes)], the thumb last. They lie on the backs of the fingertips, whichever way those point."""
    w, d, e, n = arm_frame(rig, side)
    out = []
    for i, joints in enumerate([finger(i, how) for i in range(4)] + [thumb_of(how)]):
        a, b = [w + (d * x + e * y + n * z) * s for x, y, z in joints[-2:]]
        along = (b - a) / np.linalg.norm(b - a)
        across = e if i < 4 else np.cross(n, along)
        across = across - along * (across @ along)
        across = across / np.linalg.norm(across)
        back = np.cross(along, across)
        back = back if back @ n < 0 else -back
        out.append((b + along * 0.006 * s + back * (0.0125 + on) * s, np.stack([along, across, -back], axis=1)))
    return out


def hand(rig, side, s=1.0, grip=False, claw=0.0, fist=False, flat=False, spread=False):
    """A chunky cartoon hand with a relaxed curl, closed round a grip, clenched, held out to strike with its edge, or with the fingers spread."""
    w, d, e, n = arm_frame(rig, side)
    at = lambda a, b, c: w + (d * a + e * b + n * c) * s
    how = "fist" if fist else "grip" if grip else "flat" if flat else "spread" if spread else "loose"
    palm = add(0.03 * s, cap(at(0.0, 0, 0), at(0.045, 0, 0), 0.042 * s, 0.05 * s),
               cap(at(0.06, -0.035, 0), at(0.06, 0.035, 0), 0.036 * s))
    fingers = []
    for i in range(4):
        pts = [at(*q) for q in finger(i, how)]
        r = (0.0235 if fist else 0.0215) * s
        fingers.append(path(pts, [r * 1.12] + [r * (1 - claw * j * 0.25) for j in range(len(pts) - 1)]))
    f = add(0.008 * s, *fingers)
    f = add(0.02 * s, palm, f)
    size = {"fist": (0.027, 0.025, 0.023, 0.020), "grip": (0.027, 0.025, 0.023, 0.02), "spread": (0.028, 0.026, 0.021)}.get(how, (0.027, 0.025, 0.02))
    thumb = path([at(*q) for q in thumb_of(how)], [x * s for x in size])
    return add(0.018 * s, f, thumb)


def box_round(c, r):
    return v(*c) - r, v(*c) + r


def split_legs(f, rig):
    """Opens a gap between the legs so they never web together in a stride."""
    top = rig.m["hip"] - 0.105

    def gap(p):
        down = np.maximum(top - p[:, 2], 0)
        return np.maximum(np.abs(p[:, 1]) - 0.010 - 0.05 * down, p[:, 2] - top)
    return cut(f, gap, 0.022)


def leg_weights(rig, w=(0.05, 0.05, 0.03)):
    top = rig.m["hip"] - 0.105

    def f(p):
        out = {}
        own = np.maximum(ramp(np.abs(p[:, 1]), 0.0, 0.05), ramp(top - p[:, 2], -0.01, 0.03))
        for s, k in SIDES:
            mine = (p[:, 1] >= 0) == (k > 0)
            leg = rig.along(["hips", "thigh." + s, "shin." + s, "foot." + s], w)(p)
            for n, a in leg.items():
                a = 1 - (1 - a) * own if n == "hips" else a * own
                out[n] = out.get(n, 0) + a * mine
        return out
    return f


def arm_weights(rig, w=(0.05, 0.05, 0.045, 0.025)):
    def f(p):
        out = {}
        for s, k in SIDES:
            mine = (p[:, 1] >= 0) == (k > 0)
            c = rig.along(["chest", "shoulder." + s, "upper_arm." + s, "forearm." + s, "hand." + s], w)(p)
            for n, a in c.items():
                out[n] = out.get(n, 0) + a * mine
        return out
    return f


def torso_weights(rig, w=(0.07, 0.08)):
    return rig.along(["hips", "spine", "chest"], w)


def body_weights(rig, torso, arms, soft=0.05):
    """Torso and sleeves in one piece: arm bones take over away from the torso."""
    return blend(torso_weights(rig), arm_weights(rig), lambda p: ramp(torso(p) - arms(p), -soft * 0.6, soft))


def sleeve_folds(r, elbow=0.011, pit=0.008, reach=0.085, seed=0):
    """Folds where the arms bend, and where sleeves are pushed together under the shoulders."""
    fs = []
    for s, k in SIDES:
        a, b = r.dir("upper_arm." + s), r.dir("forearm." + s)
        fs.append(creases(r.head["forearm." + s], a + b, (1, 0, 0), reach, elbow, 3.6, seed + k))
        fs.append(creases(r.head["upper_arm." + s] + a * 0.02, a, (0.35, 0, -1), reach * 1.1, pit, 3.0, seed + 3 + 2 * k, 0.12))
    return lambda p: sum(f(p) for f in fs)


def leg_folds(r, knee=0.010, hip=0.007, reach=0.085, seed=0):
    """Folds behind the knees and some in front of them, and those that run from the hips to between the legs."""
    fs = []
    for s, k in SIDES:
        fs.append(creases(r.head["shin." + s], (0, 0, -1), (-1, 0, 0), reach, knee, 3.4, seed + k, 0.45))
        fs.append(creases(r.head["thigh." + s] + v(0.01, 0, -0.05), (0, 0.35 * k, -1), (1, -0.5 * k, 0), reach * 1.1, hip, 3.0, seed + 5 + k, 0.30))
    return lambda p: sum(f(p) for f in fs)


def dots(places, big=0.0050, seed=3):
    """The roots of whiskers, at these places (forward, up): no two alike, and smaller toward the ends."""
    rng = np.random.default_rng(seed)
    a = np.array(places) + rng.uniform(-0.0022, 0.0022, (len(places), 2))
    size = big * rng.uniform(0.55, 1.0, len(places))
    return lambda x, z: np.max([ramp(-np.hypot(x - q[0], z - q[1]), -s, -s * 0.45) for q, s in zip(a, size)], axis=0)


def on_skin(f, points, off=0.0):
    """Moves places to where they lie off above the surface."""
    p = np.array(points, dtype=np.float64)
    for _ in range(12):
        e = 1e-4
        g = np.stack([f(p + v(*o)) - f(p - v(*o)) for o in ((e, 0, 0), (0, e, 0), (0, 0, e))], axis=1)
        p = p - g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9) * (f(p) - off)[:, None] * 0.8
    return [tuple(q) for q in p]


def outline(points, u, w):
    """An endless bar with this polygon as its cross-section. u and w turn points into the two coordinates of the polygon."""
    a = np.array(points, dtype=np.float64)
    b = np.roll(a, -1, axis=0)

    def f(p):
        q = np.stack([u(p), w(p)], axis=1)
        d, inside = np.full(len(q), 1e9), np.zeros(len(q), dtype=bool)
        for s, t in zip(a, b):
            k, m = t - s, q - s
            c = np.clip(m @ k / (k @ k), 0, 1)
            d = np.minimum(d, np.linalg.norm(m - c[:, None] * k, axis=1))
            if s[1] != t[1]:
                inside ^= ((s[1] > q[:, 1]) != (t[1] > q[:, 1])) & (q[:, 0] < k[0] * (q[:, 1] - s[1]) / k[1] + s[0])
        return np.where(inside, -d, d)
    return f


def star(points, outer, inner, turn=90.0):
    """The corners of a star, for outline()."""
    a = [math.radians(turn + 180.0 * i / points) for i in range(points * 2)]
    return [((inner if i % 2 else outer) * math.cos(t), (inner if i % 2 else outer) * math.sin(t)) for i, t in enumerate(a)]


# --- Faces -------------------------------------------------------------------
# The mouth is sculpted this far open, in degrees, and the eyes shut, so that every edge exists.
# The game closes the one and opens the others (view/face.gd). JAW_OPEN must match there.
JAW_OPEN = 22.0


class Mouth:
    """Cuts a closed head in two along a sheet, and turns the lower part about the hinge until it is open.
    sheet(points) is the height above the line of the lips, corner how far forward it starts, hollow the space inside."""

    def __init__(self, full, hinge, sheet, corner, hollow, lips, soft=0.007, thin=False):
        self.full, self.hinge, self.sheet, self.corner, self.hollow, self.lips, self.thin = full, v(*hinge), sheet, corner, hollow, lips, thin
        turn = rot(0, JAW_OPEN, 0)
        self.open = lambda p: swing(p, self.hinge)
        self.shut = lambda p: (p - self.hinge) @ turn + self.hinge
        region = lambda p: smax(sheet(p), corner - p[:, 0], 0.012)
        inner = 0.011 if thin else 0.005
        self.upper = cut(cut(full, region, soft), hollow, inner)
        jaw = cut(both(full, lambda p: smax(sheet(p), corner - 0.030 - p[:, 0], 0.012), soft), hollow, inner)
        self.jaw = lambda p: jaw(self.shut(p))

    def head(self, p):
        """Both halves, with cheeks that join them at the corners of the mouth."""
        a, b = self.upper(p), self.jaw(p)
        k = 0.034 - 0.031 * ramp(p[:, 0], self.corner + 0.010, self.corner + 0.060)
        h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
        return b + (a - b) * h - k * h * (1 - h)

    def share(self, p):
        """How much of a place moves with the jaw. The throat below it stays where it is, or it would come out of the chest."""
        d = self.jaw(p)
        return ramp(self.upper(p) - d, -0.011, 0.011) * self.along(self.shut(p)) * ramp(-d, -0.055, -0.018)

    def along(self, q):
        """How much of the jaw's skin moves, from the cheeks to the chin."""
        deep = np.clip(-self.sheet(q) / 0.055, 0, 1)
        return ramp(q[:, 0], self.corner - 0.012 - 0.02 * deep, self.corner + 0.022 + 0.060 * deep)

    def follow(self, q):
        """The same for something worn on the closed head, like a bandage."""
        return self.along(q) * ramp(-self.sheet(q), -0.010, 0.0)

    def closed(self, p):
        """Where a place is once the mouth is shut. Colours are chosen there."""
        low = self.jaw(p) < self.upper(p)
        return np.where(low[:, None], self.shut(p), p)

    def color(self, q, c, gum=hexc("#6e2429")):
        """Dark lips along the line, and the inside of the mouth."""
        a = np.abs(self.sheet(q)) + 0.4 * np.maximum(self.corner - 0.004 - q[:, 0], 0) + 0.09 * np.maximum(self.corner + 0.05 - q[:, 0], 0)
        if self.thin:
            # Lips that are only a soft line. Right behind it the mouth begins, so the ragged edge of the hollow lies dark in the dark.
            deep, front = -self.full(q), ramp(q[:, 0], self.corner - 0.036, self.corner - 0.014)
            c = mix(c, self.lips, ramp(-a, -0.0100, -0.0040) * front * 0.85)
            within = np.maximum(ramp(-self.hollow(q), -0.0120, -0.0050) * ramp(deep, 0.006, 0.014), ramp(deep, 0.0035, 0.0095) * ramp(-a, -0.06, -0.04) * ramp(q[:, 0], self.corner - 0.045, self.corner - 0.020))
            return mix(c, mix(np.tile(gum, (len(q), 1)), gum * 0.18, ramp(deep, 0.010, 0.026)), within)
        c = mix(c, self.lips, ramp(-a, -0.0105, -0.0055) * ramp(q[:, 0], self.corner - 0.012, self.corner))
        inside = np.maximum(ramp(-self.hollow(q), -0.0040, 0.0005), ramp(-self.full(q), 0.013, 0.018)) * ramp(-self.full(q), 0.003, 0.006) * ramp(q[:, 0], self.corner - 0.03, self.corner - 0.01)
        return mix(c, gum, inside)

    def weights(self, base, p, lip=None, snarl=None):
        """Hands part of the head's share of base, a {bone: weights}, to the jaw, the corners of the mouth and the upper lip."""
        j, q = self.share(p), self.closed(p)
        # The opened chin hangs down to the chest, but it belongs to the head.
        most = np.maximum(base["head"], j)
        for n in [b for b in base if b != "head"]:
            base[n] = base[n] * (1 - most) / np.maximum(1 - base["head"], 1e-6)
        pull = 0.0
        for s, k in SIDES:
            for bone, spot, some in (("lip.", lip, 1.0), ("snarl.", snarl, 1 - j)):
                if spot is None:
                    continue
                at, far = spot
                d = np.linalg.norm(q - v(*at) * v(1, k, 1), axis=1)
                base[bone + s] = 0.95 * ramp(-d, -far, -far * 0.12) * most * some
                pull = pull + base[bone + s]
        left = most * (1 - np.minimum(pull, 1))
        base["jaw"], base["head"] = left * j, left * (1 - j)
        return base

    def zones(self, ob):
        """Tells the painter which points are the head, the jaw and the inside of the mouth."""
        p = np.zeros(len(ob.data.vertices) * 3)
        ob.data.vertices.foreach_get("co", p)
        p = p.reshape(-1, 3)
        return skin.zone(ob, np.where(self.full(self.closed(p)) < -0.010, 2, self.jaw(p) < self.upper(p)))

    def put(self, ob):
        """Opens a part that was made with the mouth shut."""
        return move(ob, self.open)

    def put_partly(self, ob, much):
        return open_with(ob, self.hinge, much)


def move(ob, f):
    """Sends every point of a finished part through f."""
    p = np.zeros(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", p)
    ob.data.vertices.foreach_set("co", f(p.reshape(-1, 3)).ravel())
    ob.data.update()
    return ob


def swing(p, hinge):
    """Where a place on the jaw is once the mouth is open."""
    return (p - v(*hinge)) @ rot(0, JAW_OPEN, 0).T + v(*hinge)


def open_with(ob, hinge, much):
    """Opens a part of which only a share, much(points), follows the jaw. Attach it first: weights belong to the shut mouth."""
    def f(p):
        w = much(p)[:, None, None]
        m = np.eye(3) * (1 - w) + rot(0, -JAW_OPEN, 0) * w
        return np.linalg.solve(m, (p - v(*hinge))[:, :, None])[:, :, 0] + v(*hinge)
    return move(ob, f)


def brow(r, mats, side, line, thick, color, step=0.0046, tufts=(), mat="fur"):
    """An eyebrow that stands off the head, so that it can move. line runs from the nose outward, on the left side.
    tufts are hairs that stand up from it: (number of the point, way)."""
    f = v(1, 1 if side == "L" else -1, 1)
    line = [v(*q) * f for q in line]
    shape_ = add(0.006, path(line, thick), *[cap(line[i], line[i] + v(*way) * f, thick[i] * 0.8, 0.002) for i, way in tufts])
    return r.attach(mesh("Brow" + side, shape_, *span(*line, pad=0.05), step, color), "brow." + side, mats[mat])


def face_bones(r, warp, jaw, eyes, brow, lip=None, snarl=None, gaze=None, tall=False):
    """Bones for the face, all on the head. Places are given for the left side and before the head is enlarged.
    tall puts each eye and its lids into a socket, which the game stretches upward (eye_tall in data/faces.json)."""
    b = lambda n, a, d, on="head": r.bone(n, warp(v(*a)), warp(v(*a) + v(*d)), on)
    b("jaw", jaw, (0.10, 0, -0.02))
    for s, k in SIDES:
        f = v(1, k, 1)
        g = v(*(gaze or (1, 0, 0))) * f
        if tall:
            b("socket." + s, v(*eyes) * f, g * 0.06)
            # The game draws the eyes out along the Z axis of this bone, so it has to be upright.
            r.stand("socket." + s, (0, 0, 1))
        for n, at, d in (("lid_up.", eyes, g * 0.06), ("lid_low.", eyes, g * 0.06), ("brow.", brow, v(0.05, 0, 0)), ("lip.", lip, v(0.04, 0, 0)), ("snarl.", snarl, v(0.04, 0, 0))):
            if at is not None:
                b(n + s, v(*at) * f, d, "socket." + s if tall and n[:3] == "lid" else "head")


def eye(r, mats, side, c, rad, gaze, lid_color, lash=0.0):
    """An eyeball, on which the game draws iris and pupil, and two lids that meet in the middle of it."""
    k = 1 if side == "L" else -1
    c, g = v(*c) * v(1, k, 1), v(*gaze) * v(1, k, 1)
    g = g / np.linalg.norm(g)
    up = v(0, 0, 1) - g * g[2]
    up /= np.linalg.norm(up)
    out = np.cross(up, g)
    ball_ = dome("Eye" + side, c, rad, g, [(180, v(0.95, 0.94, 0.90))], 48)
    p = np.zeros(len(ball_.data.vertices) * 3)
    ball_.data.vertices.foreach_get("co", p)
    p = (p.reshape(-1, 3) - c) / rad
    at = ball_.data.attributes.new("eye", "FLOAT_VECTOR", "POINT")
    at.data.foreach_set("vector", np.stack([0.5 + 0.5 * p @ out, 0.5 + 0.5 * p @ up, np.ones(len(p))], axis=1).astype(np.float32).ravel())
    skin.PARTS[ball_["paint"]]["dense"] = 0.0
    r.attach(ball_, "socket." + side if "socket." + side in r.head else "head", mats["eye"])
    for name, sign, far in (("lid_up.", 1, 122), ("lid_low.", -1, 112)):
        rows = [(14, 0.995), (5, 1.0), (0.6, 1.035)] + [(a, 1.10 + 0.045 * math.exp(-(a / 9.0) ** 2)) for a in (1.5, 4, 8, 13, 19, 26)] + [(a, 1.10) for a in np.linspace(34, far, 13)]
        cols = np.radians(np.linspace(-89, 89, 33))
        verts, faces = [], []
        for a, big in rows:
            a = math.radians(a) * sign
            for t in cols:
                verts.append(c + rad * (1 + (big - 1) * (0.35 + 0.65 * math.cos(t))) * (out * math.sin(t) + math.cos(t) * (g * math.cos(a) + up * math.sin(a))))
        w = len(cols)
        for i in range(len(rows) - 1):
            for j in range(w - 1):
                q = (i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j)
                faces.append(q if sign > 0 else q[::-1])

        def color(p, n):
            d = p - c
            high = np.degrees(np.arctan2(np.abs(d @ up), np.maximum(d @ g, 1e-6)))
            col = lid_color(p, n) if callable(lid_color) else np.tile(lid_color, (len(p), 1))
            return mix(col, INK, ramp(-high, -9.0 - lash, -5.0 - lash) * (d @ g > 0))
        r.attach(painted(name[:-1].title().replace("_", "") + side, verts, faces, color), name + side, mats["fur"])


def teeth(r, mats, mouth, name, places, size, up, bone="head", long=(), flat=False):
    """A row of teeth at these places on the edge of the hollow. up is the height of the gums on the line of the lips.
    long names the ones that are fangs, as {number: length}. flat ones are wide, with a straight edge."""
    fs = []
    side = 1 if bone == "jaw" else -1
    at = np.array([(x, y, up(x, y)) for x, y in places])
    for i, a in enumerate(at):
        # Every tooth fills its place in the row, and faces out of the mouth.
        way = at[min(i + 1, len(at) - 1)] - at[max(i - 1, 0)]
        wide = np.linalg.norm(way[:2]) / (4 if 0 < i < len(at) - 1 else 2)
        turn = rot(0, 0, math.degrees(math.atan2(way[1], way[0])))
        if i in dict(long):
            fs.append(cap(a - v(0, 0, side * size * 0.6), a + v(0, 0, side * dict(long)[i]), size * 0.62, size * 0.10))
        elif flat:
            fs.append(box(a, (wide * 1.0, size * 0.40, size * 0.90), turn, size * 0.27))
        else:
            fs.append(egg(a, (wide * 1.12, size * 0.46, size * 0.95), turn))
    ob = mesh(name, add(0.0006, *fs), at.min(axis=0) - 0.05, at.max(axis=0) + 0.05, size * 0.19, hexc("#faf5e6"))
    skin.PARTS[ob["paint"]]["lit"] = 0.65
    if bone == "jaw":
        mouth.put(ob)
    return r.attach(ob, bone, mats["tooth"])


def tongue(r, mats, mouth, back, tip, wide, flat=0.55):
    """A tongue with a groove, lying in the jaw."""
    back, tip = v(*back), v(*tip)
    f = squash(cap(back, tip, wide, wide * 0.8), (back + tip) / 2, (1, 1, flat))
    groove = lambda p: np.exp(-(p[:, 1] / 0.0035) ** 2)
    ob = mesh("Tongue", lambda p: f(p) + 0.003 * groove(p), *span(back, tip, pad=wide * 1.4), 0.0050, lambda p, n: mix(np.tile(hexc("#e0686e"), (len(p), 1)), hexc("#9c3a44"), groove(p) * 0.7))
    skin.PARTS[ob["paint"]]["lit"] = 0.5
    return r.attach(mouth.put(ob), "jaw", mats["tooth"])


def arch(front, back, wide, n, tight=2.4):
    """Places along a row of teeth, from the back left round the front to the back right."""
    t = np.linspace(-1, 1, n)
    return [(front - (front - back) * abs(q) ** tight, wide * math.copysign(1 - (1 - abs(q)) ** 1.6, q)) for q in t]


def enlarge(c, scale, z0, z1):
    """Scales everything above z0..z1 about c, easing in through the neck."""
    c = v(*c)

    def f(p):
        one = p.ndim == 1
        q = p[None] if one else p
        s = 1 + (scale - 1) * ramp(q[:, 2], z0, z1)
        q = c + (q - c) * s[:, None]
        return q[0] if one else q
    return f


FACE = ("Eye", "LidUp", "LidLow", "Brow", "Teeth", "Tongue")


def bigger(warp, prefixes):
    for ob in bpy.data.objects:
        if ob.type == "MESH" and ob.name.startswith(prefixes + FACE):
            if "paint" in ob and "laid" not in ob and skin.PARTS[ob["paint"]]["dense"] > 0:
                skin.PARTS[ob["paint"]]["dense"] = 1.6
            n = len(ob.data.vertices)
            p = np.zeros(n * 3)
            ob.data.vertices.foreach_get("co", p)
            ob.data.vertices.foreach_set("co", warp(p.reshape(-1, 3)).ravel())
            ob.data.update()


def flat(c):
    """One plain colour, slightly darker where the surface faces down."""
    return lambda p, n: mix(np.tile(c, (len(p), 1)), c * 0.6, ramp(-n[:, 2], 0.0, 1.0))


def around(name, f, lo, hi, step, color):
    return mesh(name, f, lo, hi, step, color)


def span(*pts, pad=0.1):
    a = np.array(pts)
    return a.min(axis=0) - pad, a.max(axis=0) + pad
