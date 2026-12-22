"""blender -b --factory-startup --python look.py -- <character> <outdir> : model sheet."""
import os, sys, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import preview
bpy.ops.wm.read_factory_settings(use_empty=True)
name, out = sys.argv[sys.argv.index("--") + 1:][:2]
t = time.time()
rig = importlib.import_module(name).make()
print("BUILT %.1fs, %d vertices" % (time.time() - t, sum(len(o.data.vertices) for o in bpy.data.objects if o.type == "MESH")))
cam, _ = preview.setup(rig.m["top"])
h = rig.m["top"] * 1.12
ps = []
for i, (yaw, kw) in enumerate([(0, {}), (35, {}), (90, {}), (215, {}), (40, dict(aim=(0.05, 0, rig.m["head"] + 0.12), dist=1.5)), (0, dict(aim=(0.05, 0, rig.m["head"] + 0.12), dist=1.5))]):
    p = "%s/%s_%d.png" % (out, name, i)
    preview.shot(cam, p, yaw, h, **kw)
    ps.append(p)
preview.sheet(ps, "%s/%s_sheet.png" % (out, name), 3)
print("DONE %.1fs" % (time.time() - t))
