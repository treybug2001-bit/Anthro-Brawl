"""blender -b --factory-startup --python look.py -- <character> <outdir> [fist] : model sheet, before anything is painted or baked."""
import json, os, sys, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import parts
import preview
import rig as rigs
import sculpt
import skin
bpy.ops.wm.read_factory_settings(use_empty=True)
name, out, *more = sys.argv[sys.argv.index("--") + 1:]
t = time.time()
skin.start()
rig = importlib.import_module(name).make()
obs = [o for o in bpy.data.objects if o.type == "MESH"]
print("BUILT %.1fs, %d vertices" % (time.time() - t, sum(len(o.data.vertices) for o in obs)))
plain = rigs.material("Plain", 0.95)
unused = ("Handpalm", "Pistol", "Handgrip", "Prop") if "fist" in more else ("Handfist", "Glovefist", "Pistol", "Handgrip", "Prop")
for o in obs:
    # Every point gets the colour the painter would give it there. The finest patterns are lost.
    paint = skin.PARTS[o["paint"]]["color"]
    if paint is not None:
        p, n = skin.read(o.data, "src", 3, "vector").astype(float), skin.read(o.data, "nrm", 3, "vector").astype(float)
        c = paint(p, n)
        sculpt.paint(o, np.clip(c[0] if isinstance(c, tuple) else c, 0, 1))
    o.data.materials.clear()
    o.data.materials.append(plain)
    o.hide_render = o.name.startswith(unused)
# The game opens the eyes, stretches those that are tall, and draws iris and pupil.
own = json.load(open(os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "faces.json")))["fighters"].get(name, {})
for o in obs:
    kind, s = o.name[:-1], o.name[-1]
    if kind not in ("Eye", "LidUp", "LidLow"):
        continue
    bone = "socket." + s if "socket." + s in rig.head else "lid_up." + s
    c, g = rig.head[bone], rig.dir(bone)
    up = np.array([0, 0, 1.0]) - g * g[2]
    up /= np.linalg.norm(up)
    turn = {"Eye": 0, "LidUp": 50, "LidLow": -38}[kind]
    m = rigs.turn_about(np.cross(g, up), turn)
    tall = own.get("eye_tall", 1.0) - 1.0
    parts.move(o, lambda p: c + (lambda q: q + np.outer(q @ up, up) * tall)((p - c) @ m.T))
    if kind == "Eye":
        q = skin.read(o.data, "eye", 3, "vector")[:, :2] * 2 - 1
        size, glint = own.get("iris_size", 0.62), own.get("iris_size", 0.62) / 0.62
        far = np.hypot(q[:, 0], q[:, 1])
        col = np.where((far < size)[:, None], sculpt.hexc(own.get("iris", "#7a4a1c")), sculpt.hexc(own.get("white", "#f5f2e8")))
        col = np.where((far < size * 0.55)[:, None], 0.01, col)
        col = np.where((np.hypot(q[:, 0] + 0.16 * glint, q[:, 1] - 0.22 * glint) < 0.12 * glint)[:, None], 1.0, col)
        o.data.color_attributes.remove(o.data.color_attributes["Col"])
        sculpt.paint(o, col)
cam, _ = preview.setup(rig.m["top"])
h = rig.m["top"] * 1.12
ps = []
face = dict(aim=(0.05, 0, rig.m["skull"][1]), dist=rig.m["top"] * 1.45)
for i, (yaw, kw) in enumerate([(27, {}), (62, {}), (90, {}), (0, {}), (215, {}), (270, {}), (40, face), (90, face), (140, face)]):
    p = "%s/%s_%d.png" % (out, name, i)
    preview.shot(cam, p, yaw, h, **kw)
    ps.append(p)
preview.sheet(ps, "%s/%s_sheet.png" % (out, name), 3)
print("DONE %.1fs" % (time.time() - t))
