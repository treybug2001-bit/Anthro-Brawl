"""The target of Break the Targets: a round shield of wood with a brass rim. Once as it hangs there, Whole, and once in
the pieces it breaks into, Piece0 and so on, which lie together round the same middle. view/targets.gd hangs it up and lets the pieces fly.
  blender -b --factory-startup --python target.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
import scenery
import tidy
from scenery import *
from export import write

RED, RED_D, CREAM, BRASS, BRASS_D, WOOD = hexc("#d6262c"), hexc("#8f1418"), hexc("#f6efdf"), hexc("#f0b93c"), hexc("#8a5a14"), hexc("#9a6a3e")
## How far out it goes. sim/targets.gd lets it be hit from a little further.
OUT = 0.54
## Where it breaks: how many pieces in each ring, from the middle out, and at which angle the first crack is.
RINGS = [(0.0, 0.17, 1, 0.0), (0.17, 0.37, 5, 20.0), (0.37, OUT, 7, 4.0)]

bpy.ops.wm.read_factory_settings(use_empty=True)
paintm, brass = material("TargetPaint", 0.55), material("TargetBrass", 0.32, 0.75)


def face(p, n):
    """Rings of red and cream in front, planks at the back."""
    r = np.hypot(p[:, 0], p[:, 2])
    worn = lumps(p * 9.0, 4) * 0.6 + lumps(p * 26.0, 5) * 0.4
    c = np.tile(CREAM, (len(p), 1))
    for a, b in ((0.0, 0.085), (0.19, 0.285), (0.385, 0.47)):
        c = mix(c, RED, ramp(r, a - 0.004, a + 0.004) * (1 - ramp(r, b - 0.004, b + 0.004)) if a else 1 - ramp(r, b - 0.004, b + 0.004))
    c = mix(c, c * 0.84, ramp(worn, 0.55, 0.75))
    back = mix(np.tile(WOOD, (len(p), 1)), WOOD * 0.55, 1 - ramp(np.abs((p[:, 2] * 7.0) % 1.0 - 0.5), 0.02, 0.07))
    back = mix(back, back * 0.8, lumps(p * v(3.0, 3.0, 30.0), 7))
    c = mix(c, back, ramp(p[:, 1], 0.0, 0.02))
    # The broken edges are bare wood.
    side = np.hypot(n[:, 0], n[:, 2])
    return mix(c, WOOD * 1.15, ramp(side, 0.55, 0.8) * (r < 0.46))


def shield(p):
    r = np.hypot(p[:, 0], p[:, 2])
    # A little fuller in the middle.
    full = 0.055 + 0.035 * np.sqrt(np.clip(1 - (r / OUT) ** 2, 0, 1))
    return np.maximum(r - 0.475, np.maximum(-p[:, 1] - full, p[:, 1] - 0.045))


def rim(p):
    r = np.hypot(p[:, 0], p[:, 2])
    return np.hypot(r - 0.495, p[:, 1] * 0.72) - 0.048


def wedge(a, b, lo, hi, seed):
    """Everything between two rings and two cracks, which do not run quite straight."""
    def f(p):
        bent = p + 0.030 * (np.stack([lumps(p * 8.0 + 3.0 * k, 11 + k) for k in range(3)], axis=1) - 0.5)
        r = np.hypot(bent[:, 0], bent[:, 2])
        d = np.maximum(a - r if a else -np.ones(len(p)), r - b if b < OUT else -np.ones(len(p)))
        if hi - lo < 360:
            t = np.degrees(np.arctan2(bent[:, 2], bent[:, 0]))
            m = (t - (lo + hi) / 2 + 180) % 360 - 180
            d = np.maximum(d, np.radians(np.abs(m) - (hi - lo) / 2) * np.maximum(r, 0.05))
        return d
    return f


brassy = lambda p, q: mix(np.tile(BRASS, (len(p), 1)), BRASS_D, ramp(lumps(p * 14.0, 3), 0.5, 0.8) * 0.5)
around = (v(-0.62, -0.16, -0.62), v(0.62, 0.12, 0.62))
studs = [360 * (k + s) / RINGS[2][2] + RINGS[2][3] for k in range(RINGS[2][2]) for s in (0.28, 0.72)]


def stud(angle):
    x, z = 0.495 * math.cos(math.radians(angle)), 0.495 * math.sin(math.radians(angle))
    solid(ball((x, -0.062, z), 0.024), v(x - 0.04, -0.1, z - 0.04), v(x + 0.04, -0.02, z + 0.04), 0.008, BRASS_D * 1.5, brass)


with part("Whole"):
    solid(shield, *around, 0.013, face, paintm)
    solid(rim, *around, 0.013, brassy, brass)
    for angle in studs:
        stud(angle)
n = 0
for a, b, many, first in RINGS:
    for k in range(many):
        cut_ = wedge(a, b, first + 360 * k / many, first + 360 * (k + 1) / many, n)
        with part("Piece%d" % n):
            solid(lambda p: np.maximum(shield(p), cut_(p)), *around, 0.014, face, paintm)
            if b == OUT:
                solid(lambda p: np.maximum(rim(p), cut_(p)), *around, 0.014, brassy, brass)
                # Two studs on every piece of the rim.
                stud(studs[2 * k])
                stud(studs[2 * k + 1])
        n += 1
scenery.finish()
tidy.forget_folders()
write("target")
print("EXPORTED target, %d pieces, %d points" % (n, sum(len(o.data.vertices) for o in bpy.data.objects if o.type == "MESH")))
