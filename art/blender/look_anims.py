"""Contact sheet of clips from the game camera angle. -- <character> <outdir> [clip ...]"""
import os, sys, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import anims, preview, sculpt, skin
import rig as rigs
bpy.ops.wm.read_factory_settings(use_empty=True)
args = sys.argv[sys.argv.index("--") + 1:]
name, out, only = args[0], args[1], args[2:]
skin.start()
rig = importlib.import_module(name).make()
plain = rigs.material("Plain", 0.95)
for o in [o for o in bpy.data.objects if o.type == "MESH" and "paint" in o]:
    # Roughly the colours the painter would give it.
    paint = skin.PARTS[o["paint"]]["color"]
    if paint is not None:
        c = paint(skin.read(o.data, "src", 3, "vector").astype(float), skin.read(o.data, "nrm", 3, "vector").astype(float))
        sculpt.paint(o, np.clip(c[0] if isinstance(c, tuple) else c, 0, 1))
    o.data.materials.clear()
    o.data.materials.append(plain)
clips = anims.clips(rig.name, rig.m)
cam, _ = preview.setup(rig.m["top"], 230, 250)
bpy.context.scene.eevee.taa_render_samples = 4
ps = []


def thong(f, t):
    """The whip of somebody who has one, as the game would draw it: through its three places, or straight down."""
    from mathutils import Vector
    from rig import pose_points, point_names, TOWARD_CAMERA, settle
    for o in [o for o in bpy.data.objects if o.name.startswith("thong")]:
        bpy.data.objects.remove(o)
    pose = settle(rig, f(t))
    xs, names = pose_points(rig, pose), point_names(rig)
    at = lambda n: Vector((xs[names.index(n) * 2] / 10 / TOWARD_CAMERA, -0.35, xs[names.index(n) * 2 + 1] / 10))
    much = pose.get("lash", 0)
    points = [at("whip")] + ([at(n) for n in rig.rope] if much > 0.05 else [at("whip") + Vector((-0.1, 0, -0.5))])
    curve = bpy.data.curves.new("thong", "CURVE")
    curve.dimensions, curve.bevel_depth = "3D", 0.022
    s = curve.splines.new("BEZIER")
    s.bezier_points.add(len(points) - 1)
    for p, q in zip(s.bezier_points, points):
        p.co, p.handle_left_type, p.handle_right_type = q, "AUTO", "AUTO"
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("thong", curve))


show = {"idle": (0,), "turn": (), "walk": (0.1, 0.35), "run": (0.05, 0.3, 0.55, 0.8), "dash": (0.0, 0.25, 0.6), "skid": (0.3,), "skid_turn": (0.5,), "crouch": (0,), "jumpsquat": (1,),
        "land": (0.35,), "land_special": (0.3,), "jump": (0.25, 1), "air_jump": (0.2, 0.4, 0.6), "ledge_climb": (0.3, 0.55), "ledge_roll": (0.6, 0.75), "ledge_catch": (0,), "ledge_jump": (0.6,)}
for c, (frames, f, *step) in clips.items():
    if only and c not in only:
        continue
    ts = [i / 8 for i in range(8)] if only else show.get(c, (0.25,))
    from rig import make_clip
    make_clip(rig, c, frames, f, *step)
    for t in ts:
        bpy.context.scene.frame_set(round(t * frames))
        if getattr(rig, "rope", None):
            thong(f, t)
        p = "%s/an_%s_%s_%d.png" % (out, name, c, round(t * 100))
        preview.shot(cam, p, 28, rig.m["top"], dist=rig.m["top"] * (6.2 if only and getattr(rig, "rope", None) else 3.7), aim=(0.05, 0, rig.m["top"] * 0.5))
        ps.append(p)
preview.sheet(ps, "%s/%s_anims.png" % (out, name), 8)
for p in ps:
    os.remove(p)
print("ORDER", [os.path.basename(p)[3 + len(name) + 1:-4] for p in ps])
