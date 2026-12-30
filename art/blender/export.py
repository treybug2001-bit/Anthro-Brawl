"""Builds a character and writes, for the game:
  models/<name>.glb        mesh, rig and animations
  models/<name>_*.png      its skin, painted by skin.py. Its other colours are painted by colors.py
  data/poses/<name>.json   the same animations as body points, for hurtboxes and hitboxes
and art/blender/<name>.blend for hand editing.

  blender -b --factory-startup --python export.py -- <flak|halvard|talon|yuzu|bruno|trotter> [clips]

With "clips" the saved .blend is reused and only the animations are redone.
FIGHTER_OUT names another project folder to write to, to try something out."""
import json, os, re, sys, time, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FIGHTER_OUT") or os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import bpy
import anims
import skin
import tidy
from rig import Rig, point_names


def write(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", name + ".glb"), export_format="GLB", export_yup=True,
                              export_animations=bool(bpy.data.actions), export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_frame_step=1, export_vertex_color="MATERIAL", export_skins=True, export_apply=False)


def shrink(name, size):
    """Has Godot bring the model in at this size. The points of write_points() are made to match."""
    path = os.path.join(ROOT, "models", name + ".glb.import")
    if os.path.exists(path):
        with open(path, newline="") as f:
            text = f.read()
        with open(path, "w", newline="") as f:
            f.write(re.sub(r"nodes/root_scale=[0-9.]+", "nodes/root_scale=%s" % float(size), text))


def write_points(name, rig, clips, size=1.0):
    clips = {c: {**d, "keys": [[round(x * size, 2) for x in k] for k in d["keys"]]} for c, d in clips.items()}
    folder = os.path.join(ROOT, "data", "poses")
    os.makedirs(folder, exist_ok=True)
    pack = lambda x: json.dumps(x, separators=(",", ":"))
    lines = ['\t"%s": %s' % (c, pack(d)) for c, d in clips.items()]
    with open(os.path.join(folder, name + ".json"), "w", newline="\n") as f:
        f.write('{"_about": "Written by art/blender/export.py. Forward and up of each point, per key.",\n"points": %s,\n"clips": {\n%s\n}}\n' % (pack(point_names(rig)), ",\n".join(lines)))


def join(obs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = name
    return ob


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=%d
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


def lay_out(rig):
    """Bakes shadows, makes one mesh of everything, and lays its skin out flat."""
    obs = [o for o in bpy.data.objects if o.type == "MESH"]
    skin.shade(obs)
    skin.unwrap(obs)
    ob = join(obs, rig.name)
    skin.pack(ob)
    return ob


def dress(name, rig):
    """Lays the skin out and paints it."""
    t = time.time()
    ob = lay_out(rig)
    folder = os.path.join(ROOT, "models")
    skin.paint(ob, folder, name)
    skin.finish(ob)
    for kind, mode in (("skin", 0), ("relief", 0)):
        path = os.path.join(folder, "%s_%s.png.import" % (name, kind))
        if not os.path.exists(path):
            with open(path, "w", newline="\n") as f:
                f.write(IMPORT % mode)
    print("DRESSED %s in %.0f s, %d points" % (name, time.time() - t, len(ob.data.vertices)))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    name = args[0]
    module = importlib.import_module(name)
    blend = os.path.join(ROOT, "art", "blender", name + ".blend")
    if "clips" in args:
        bpy.ops.wm.open_mainfile(filepath=blend)
        ob = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        ob.animation_data_clear()
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
        rig = Rig.saved(ob, name.capitalize(), module.M)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        skin.start()
        t = time.time()
        rig = module.make()
        print("BUILT %s in %.0f s" % (name, time.time() - t))
        dress(name, rig)
    bpy.context.scene.render.fps = 60
    bpy.context.preferences.filepaths.save_version = 0
    if "clips" not in args:
        # clear.py reads his shape from here.
        bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    getattr(module, "equip", lambda r: None)(rig)
    t = time.time()
    size = getattr(module, "SIZE", 1.0)
    write_points(name, rig, anims.bake(rig, blend), size)
    rig.ob.animation_data.action = bpy.data.actions["idle"]
    print("MOVED %s in %.0f s" % (name, time.time() - t))
    tidy.forget_folders()
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    write(name)
    shrink(name, size)
    print("EXPORTED", name, len(bpy.data.actions), "clips")
