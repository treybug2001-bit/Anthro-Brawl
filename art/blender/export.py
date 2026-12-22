"""Builds a character and writes, for the game:
  models/<name>.glb        mesh, rig and animations
  data/poses/<name>.json   the same animations as body points, for hurtboxes and hitboxes
and art/blender/<name>.blend for hand editing.

  blender -b --factory-startup --python export.py -- <flak|halvard|talon|yuzu> [clips]

With "clips" the saved .blend is reused and only the animations are redone."""
import json, os, sys, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import bpy
import anims
from rig import Rig, point_names


def write(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", name + ".glb"), export_format="GLB", export_yup=True,
                              export_animations=bool(bpy.data.actions), export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_frame_step=1, export_vertex_color="MATERIAL", export_skins=True, export_apply=False)


def write_points(name, rig, clips):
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


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    name = args[0]
    module = importlib.import_module(name)
    blend = os.path.join(HERE, name + ".blend")
    if "clips" in args:
        bpy.ops.wm.open_mainfile(filepath=blend)
        ob = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        ob.animation_data_clear()
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
        rig = Rig.saved(ob, name.capitalize(), module.M)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rig = module.make()
        join([o for o in bpy.data.objects if o.type == "MESH"], rig.name)
    bpy.context.scene.render.fps = 60
    bpy.context.preferences.filepaths.save_version = 0
    getattr(module, "equip", lambda r: None)(rig)
    write_points(name, rig, anims.bake(rig))
    rig.ob.animation_data.action = bpy.data.actions["idle"]
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    write(name)
    print("EXPORTED", name, len(bpy.data.actions), "clips")
