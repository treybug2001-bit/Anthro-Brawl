"""Contact sheet of clips from the game camera angle. -- <character> <outdir> [clip ...]"""
import os, sys, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import anims, preview
bpy.ops.wm.read_factory_settings(use_empty=True)
args = sys.argv[sys.argv.index("--") + 1:]
name, out, only = args[0], args[1], args[2:]
rig = importlib.import_module(name).make()
clips = anims.clips(rig.name, rig.m)
cam, _ = preview.setup(rig.m["top"], 230, 250)
bpy.context.scene.eevee.taa_render_samples = 4
ps = []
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
        p = "%s/an_%s_%s_%d.png" % (out, name, c, round(t * 100))
        preview.shot(cam, p, 28, rig.m["top"], dist=rig.m["top"] * 3.7, aim=(0.05, 0, rig.m["top"] * 0.5))
        ps.append(p)
preview.sheet(ps, "%s/%s_anims.png" % (out, name), 8)
for p in ps:
    os.remove(p)
print("ORDER", [os.path.basename(p)[3 + len(name) + 1:-4] for p in ps])
