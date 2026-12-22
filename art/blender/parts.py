"""Body parts shared by the characters: hands, boots, eyes and weight recipes."""
import math
import bpy
import numpy as np
from sculpt import *
from rig import SIDES, blend, material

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


def hand(rig, side, s=1.0, grip=False, claw=0.0, fist=False, flat=False, spread=False):
    """A chunky cartoon hand with a relaxed curl, closed round a grip, clenched, held flat like a blade, or with the fingers spread."""
    w, d, e, n = arm_frame(rig, side)
    at = lambda a, b, c: w + (d * a + e * b + n * c) * s
    palm = add(0.03 * s, cap(at(0.0, 0, 0), at(0.045, 0, 0), 0.042 * s, 0.05 * s),
               cap(at(0.06, -0.035, 0), at(0.06, 0.035, 0), 0.036 * s))
    fingers = []
    for i, b in enumerate((-0.054, -0.018, 0.018, 0.054)):
        long = (0.88, 1.0, 1.05, 0.95)[i]
        if fist:
            pts = [at(0.065, b, -0.004), at(0.106 * long, b * 0.98, 0.004), at(0.108 * long, b * 0.96, 0.050), at(0.070, b * 0.94, 0.066), at(0.052, b * 0.94, 0.044)]
        elif grip:
            pts = [at(0.07, b, 0), at(0.115 * long, b, 0.012), at(0.125, b, 0.055), at(0.085, b, 0.085), at(0.055, b, 0.075)]
        elif flat:
            pts = [at(0.07, b, 0), at(0.120 * long, b * 0.96, 0.002), at(0.158 * long, b * 0.92, 0.010), at(0.186 * long, b * 0.88, 0.022)]
        elif spread:
            pts = [at(0.065, b * 0.95, 0), at(0.112 * long, b * 1.30, -0.004), at(0.150 * long, b * 1.60, 0.0), at(0.182 * long, b * 1.86, 0.012)]
        else:
            pts = [at(0.07, b, 0), at(0.118 * long, b * 1.05, 0.008), at(0.145 * long, b * 1.05, 0.036), at(0.140 * long, b, 0.068)]
        r = (0.0235 if fist else 0.0215) * s
        fingers.append(path(pts, [r * 1.12] + [r * (1 - claw * j * 0.25) for j in range(len(pts) - 1)]))
    f = add(0.008 * s, *fingers)
    f = add(0.02 * s, palm, f)
    if fist:
        # Folded across the front of the fingers.
        thumb = path([at(0.02, 0.048, 0.008), at(0.055, 0.074, 0.040), at(0.082, 0.050, 0.078), at(0.084, 0.012, 0.086)], [0.027 * s, 0.025 * s, 0.023 * s, 0.020 * s])
    elif grip:
        thumb = path([at(0.03, 0.045, 0.01), at(0.06, 0.075, 0.035), at(0.085, 0.055, 0.075), at(0.09, 0.02, 0.092)], [0.027 * s, 0.025 * s, 0.023 * s, 0.02 * s])
    elif spread:
        thumb = path([at(0.015, 0.038, 0.004), at(0.040, 0.092, 0.012), at(0.066, 0.134, 0.022)], [0.028 * s, 0.026 * s, 0.021 * s])
    else:
        thumb = path([at(0.02, 0.04, 0.0), at(0.055, 0.082, 0.016), at(0.092, 0.092, 0.036)], [0.027 * s, 0.025 * s, 0.02 * s])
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


def eye(name, rig, mats, c, r, gaze, iris, side, iris_deg=34, lid=None, lid_n=None, lid_color=None):
    """Eyeball with a crisp iris, a glint, and an upper lid that sets the mood."""
    out = [rig.attach(dome(name + side, c, r, gaze, [(iris_deg * 0.52, INK), (iris_deg * 0.9, iris), (iris_deg, iris * 0.35), (180, v(0.97, 0.96, 0.93))]), "head", mats["eye"])]
    g = v(*gaze) / np.linalg.norm(v(*gaze))
    spot = g + v(0.10, -0.28, 0.34)
    spot /= np.linalg.norm(spot)
    out.append(rig.attach(dome(name + "Glint" + side, v(*c) + spot * r * 0.86, r * 0.2, spot, [(180, v(1, 1, 1))], 16), "head", mats["glint"]))
    if lid is not None:
        f = both(cut(ball(c, r * 1.16), ball(c, r * 0.98)), plane(lid, lid_n), 0.004)
        out.append(rig.attach(mesh(name + "Lid" + side, f, v(*c) - r * 1.3, v(*c) + r * 1.3, r * 0.09, lid_color), "head", mats["fur"]))
    return out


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


def bigger(warp, prefixes):
    for ob in bpy.data.objects:
        if ob.type == "MESH" and ob.name.startswith(prefixes):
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
