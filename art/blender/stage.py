"""Builds the airstrip stage from data/stages/airstrip.json, so the art always
matches the collision. Writes models/airstrip.glb.
  blender -b --factory-startup --python stage.py"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
from sculpt import *
from rig import material
from export import join, write

DATA = json.load(open(os.path.join(HERE, "..", "..", "data", "stages", "airstrip.json")))
S = 0.1
DECK, DECK_D, HULL, HULL_D, RIB = hexc("#5a6270"), hexc("#474e5b"), hexc("#3d4656"), hexc("#272d3a"), hexc("#6d7787")
YELLOW, WHITE, BLACK, RUST = hexc("#e8ab2c"), hexc("#e9e6da"), hexc("#23262d"), hexc("#8a4b33")
objs = {}


def put(ob, mat):
    ob.data.materials.append(mat)
    objs.setdefault(mat.name, []).append(ob)
    return ob


def block(lo, hi, color, mat, bevel=0.02, taper=None):
    lo, hi = v(*lo), v(*hi)
    c = [(x, y, z) for z in (0, 1) for y in (0, 1) for x in (0, 1)]
    verts = [lo + (hi - lo) * v(*q) for q in c]
    if taper:
        mid = (lo + hi) / 2
        verts = [p if q[2] else v(mid[0] + (p[0] - mid[0]) * taper[0], mid[1] + (p[1] - mid[1]) * taper[1], p[2]) for p, q in zip(verts, c)]
    ob = poly("Block", verts, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)])
    if bevel:
        m = ob.modifiers.new("b", "BEVEL")
        m.width, m.segments = bevel, 2
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="b")
    ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
    paint(ob, np.tile(v(*color), (len(ob.data.vertices), 1)))
    return put(ob, mat)


def solid(f, lo, hi, step, color, mat):
    return put(mesh("Solid", f, lo, hi, step, color if callable(color) else (lambda p, n: mix(np.tile(color, (len(p), 1)), color * 0.7, ramp(-n[:, 2], 0, 1)))), mat)


bpy.ops.wm.read_factory_settings(use_empty=True)
paintm = material("DeckPaint", 0.75)
steel = material("Steel", 0.5, 0.35)
glass = material("Glass", 0.1, 0.4)
blue = material("ThrusterGlow", 0.4, glow=(0.25, 0.65, 1.0))
amber = material("LampGlow", 0.4, glow=(1.0, 0.62, 0.2))

# --- Main deck. The block below the play plane is exactly the collision box. ---
b = DATA["solids"][0]
L, R, T, B = b["left"] * S, b["right"] * S, b["top"] * S, b["bottom"] * S
NEAR, FAR = -1.05, 3.6
block((L, NEAR, B + 0.45), (R, FAR, T - 0.24), HULL, steel, 0.03)
block((L, NEAR, T - 0.26), (R, FAR, T), DECK, paintm, 0.025)
block((L + 0.0, NEAR + 0.12, B), (R - 0.0, FAR - 0.4, B + 0.47), HULL_D, steel, 0.05)
for x in np.arange(L + 0.7, R - 0.2, 1.4):
    block((x - 0.09, NEAR - 0.05, B + 0.42), (x + 0.09, NEAR + 0.05, T - 0.26), RIB, steel, 0.02)
for z in (T - 0.62, B + 0.78):
    block((L + 0.02, NEAR - 0.035, z - 0.05), (R - 0.02, NEAR + 0.05, z + 0.05), RIB, steel, 0.015)
for x in np.arange(L + 1.4, R - 1.0, 2.8):
    for i in range(4):
        block((x - 0.44, NEAR - 0.02, T - 1.02 - i * 0.15), (x + 0.44, NEAR + 0.03, T - 0.94 - i * 0.15), HULL_D, steel, 0.01)
# Runway paint: a hair above the deck
e = 0.004
for x in np.arange(L + 1.15, R - 1.0, 1.42):
    block((x, 0.62, T - 0.02), (x + 0.80, 0.80, T + e), WHITE, paintm, 0)
for y in (NEAR + 0.22, FAR - 0.34):
    block((L + 0.75, y, T - 0.02), (R - 0.75, y + 0.09, T + e), WHITE, paintm, 0)
for k, x0 in ((1, L), (-1, R)):
    for i in range(12):
        y = NEAR + 0.02 + i * (FAR - NEAR - 0.04) / 12
        w = (FAR - NEAR - 0.04) / 12
        block((min(x0, x0 + 0.34 * k), y, T - 0.255), (max(x0, x0 + 0.34 * k), y + w, T + e), YELLOW if i % 2 == 0 else BLACK, paintm, 0)
    for i in range(5):
        y = 0.05 + i * 0.36
        block((min(x0 + 0.62 * k, x0 + 1.0 * k), y, T - 0.02), (max(x0 + 0.62 * k, x0 + 1.0 * k), y + 0.2, T + e), WHITE, paintm, 0)
for x in np.arange(L + 0.7, R - 0.3, 1.4):
    for y in (NEAR + 0.10, FAR - 0.12):
        block((x - 0.05, y - 0.05, T - 0.02), (x + 0.05, y + 0.05, T + 0.045), hexc("#ffb454"), amber, 0.012)
for x in (L + 2.0, 0.0, R - 2.0):
    solid(cut(disc((x, 0.8, B - 0.10), 0.62, 0.20, None, 0.05), disc((x, 0.8, B - 0.24), 0.47, 0.12)), (x - 0.75, 0.0, B - 0.4), (x + 0.75, 1.6, B + 0.15), 0.035, RIB, steel)
    solid(disc((x, 0.8, B - 0.17), 0.47, 0.03, None, 0.01), (x - 0.6, 0.2, B - 0.3), (x + 0.6, 1.4, B), 0.03, hexc("#7cc8ff"), blue)

# --- Side platforms ---
for p in DATA["platforms"]:
    l, r_, z = p["left"] * S, p["right"] * S, p["y"] * S
    block((l, -0.75, z - 0.10), (r_, 0.95, z), DECK, paintm, 0.02)
    block((l + 0.1, -0.62, z - 0.19), (r_ - 0.1, 0.82, z - 0.09), HULL_D, steel, 0.02)
    for x0, x1 in ((l, l + 0.24), (r_ - 0.24, r_)):
        block((x0, -0.755, z - 0.105), (x1, 0.955, z + e), YELLOW, paintm, 0)
    block((l + 0.4, -0.758, z - 0.075), (r_ - 0.4, -0.74, z - 0.035), hexc("#7cc8ff"), blue, 0)
    for x in (l + 0.65, r_ - 0.65):
        solid(add(0.03, disc((x, 0.1, z - 0.22), 0.20, 0.07, None, 0.02), disc((x, 0.1, z - 0.31), 0.14, 0.05, None, 0.02)), (x - 0.3, -0.2, z - 0.42), (x + 0.3, 0.4, z - 0.1), 0.02, RIB, steel)
        solid(disc((x, 0.1, z - 0.37), 0.105, 0.022, None, 0.01), (x - 0.2, -0.1, z - 0.45), (x + 0.2, 0.3, z - 0.3), 0.014, hexc("#7cc8ff"), blue)

# --- Set dressing along the far edge, clear of the play plane ---
def tower(x, y):
    block((x - 0.42, y - 0.42, T), (x + 0.42, y + 0.42, T + 2.2), hexc("#8b8f94"), paintm, 0.04, (1.25, 1.25))
    for i in range(3):
        block((x - 0.10, y - 0.50, T + 0.55 + i * 0.5), (x + 0.10, y - 0.40, T + 0.80 + i * 0.5), hexc("#ffcf87"), amber, 0.01)
    block((x - 0.72, y - 0.72, T + 2.2), (x + 0.72, y + 0.72, T + 2.32), RUST, paintm, 0.03)
    block((x - 0.62, y - 0.62, T + 2.32), (x + 0.62, y + 0.62, T + 2.82), hexc("#39576b"), glass, 0.03, (0.88, 0.88))
    block((x - 0.75, y - 0.75, T + 2.82), (x + 0.75, y + 0.75, T + 2.96), hexc("#b9bcc0"), paintm, 0.03)
    solid(add(0, cap((x + 0.2, y, T + 2.9), (x + 0.2, y, T + 3.6), 0.022), ball((x + 0.2, y, T + 3.62), 0.05)), (x, y - 0.2, T + 2.8), (x + 0.4, y + 0.2, T + 3.75), 0.016, RUST, steel)


def aeroplane(x, y, yaw):
    q = rot(0, -9, yaw)
    o = v(x, y, T + 0.62)
    body = add(0.05, egg((0.0, 0, 0), (1.15, 0.24, 0.26)), cap((0.72, 0, 0.0), (0.98, 0, 0.0), 0.225, 0.19))
    wings = add(0.04, box((0.22, 0, -0.10), (0.27, 1.55, 0.030), None, 0.028), box((-0.95, 0, 0.05), (0.15, 0.52, 0.020), None, 0.018))
    fin = box((-0.98, 0, 0.26), (0.15, 0.022, 0.23), rot(0, 14, 0), 0.02)
    f = add(0.05, body, wings, fin)
    red, cream = hexc("#a63a30"), hexc("#d8cdb0")

    def col(p, n):
        l = (p - o) @ q
        c = mix(np.tile(red, (len(p), 1)), cream, ramp(l[:, 0], 0.58, 0.60))
        c = mix(c, cream, ramp(np.abs(l[:, 1]), 1.20, 1.22) * (l[:, 0] > -0.3))
        c = mix(c, cream, ramp(-l[:, 0], 1.0, 1.02))
        return mix(c, c * 0.65, ramp(-n[:, 2], 0, 1))
    solid(squash_local(f, o, q), o - v(1.7, 1.7, 0.6), o + v(1.7, 1.7, 0.8), 0.030, col, paintm)
    solid(squash_local(egg((-0.10, 0, 0.22), (0.30, 0.135, 0.15)), o, q), o - 0.5, o + 0.6, 0.022, hexc("#4d7c94"), glass)
    solid(squash_local(add(0.01, ball((1.20, 0, 0), 0.075), box((1.20, 0, 0), (0.014, 0.036, 0.50), rot(38, 0, 0), 0.012)), o, q), o - 1.5, o + 1.6, 0.022, hexc("#33363c"), steel)
    gear = [add(0.01, cap((0.42, 0.42 * k, -0.12), (0.50, 0.46 * k, -0.42), 0.028), squash_local(disc((0, 0, 0), 0.135, 0.045, None, 0.03), (0.50, 0.46 * k, -0.45), rot(90, 0, 0))) for k in (1, -1)]
    solid(squash_local(add(0, *gear), o, q), o - v(1, 1, 0.75), o + v(1, 1, 0.1), 0.022, BLACK, steel)


tower(-5.3, FAR - 0.95)
aeroplane(3.7, FAR - 1.25, 205)
for x, h in ((-3.55, 0.34), (-3.05, 0.34), (-3.30, 0.68)):
    block((x - 0.22, FAR - 1.0, T + h - 0.34), (x + 0.22, FAR - 0.56, T + h), hexc("#7a6a45"), paintm, 0.02)
for x in (-1.2, -0.7):
    solid(disc((x, FAR - 0.7, T + 0.30), 0.20, 0.30, None, 0.03), (x - 0.3, FAR - 1.0, T), (x + 0.3, FAR - 0.4, T + 0.7), 0.03, lambda p, n: mix(np.tile(RUST, (len(p), 1)), WHITE, ramp(-np.abs(p[:, 2] - T - 0.3), -0.07, -0.06)), paintm)

for name, obs in objs.items():
    join(obs, "Stage" + name)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "airstrip.blend"), compress=True)
write("airstrip")
print("EXPORTED airstrip")
