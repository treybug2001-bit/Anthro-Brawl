"""Builds a character and writes, for the game:
  models/<name>.glb        mesh, rig and animations
  models/<name>_*.png      its skin, painted by skin.py. Its other colours are painted by colors.py
  data/poses/<name>.json   the same animations as body points, for hurtboxes and hitboxes
and art/blender/<name>.blend for hand editing.

  blender -b --factory-startup --python export.py -- <flak|halvard|talon|yuzu|bruno|trotter> [clips|skin]

With "clips" the saved .blend is reused and only the animations are redone.
With "skin" it is the other way round: he gets a new body on the bones and animations he has, and new bones only for new loose parts. Those were fitted to his shape by
clear.py, and doing that again moves hands and feet a little, and with them what hits and where he can be hit. So use it for
everything that only looks different: folds, fur, colours. data/poses stays as it is.
FIGHTER_OUT names another project folder to write to, to try something out."""
import json, os, re, sys, time, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FIGHTER_OUT") or os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import bmesh
import bpy
from mathutils import Matrix, Vector
import anims
import skin
import tidy
from rig import Rig, point_names


def write(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", name + ".glb"), export_format="GLB", export_yup=True,
                              export_animations=bool(bpy.data.actions), export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_frame_step=1, export_vertex_color="MATERIAL", export_skins=True, export_apply=False)


def write_loose(name, file, bone, at, axes):
    """A file of its own for what hangs on this bone, standing upright on the spot, without bones."""
    bpy.ops.object.select_all(action="DESELECT")
    body = next(o for o in bpy.data.objects if o.type == "MESH" and bone in o.vertex_groups)
    ob = body.copy()
    ob.data = body.data.copy()
    bpy.context.scene.collection.objects.link(ob)
    ob.modifiers.clear()
    ob.parent = None
    which = ob.vertex_groups[bone].index
    b = bmesh.new()
    b.from_mesh(ob.data)
    held = b.verts.layers.deform.verify()
    bmesh.ops.delete(b, geom=[x for x in b.verts if x[held].get(which, 0.0) < 0.5], context="VERTS")
    b.transform(Matrix([list(r) for r in axes.T]).to_4x4() @ Matrix.Translation(-Vector(at)))
    b.to_mesh(ob.data)
    b.free()
    ob.vertex_groups.clear()
    ob.name = ob.data.name = file
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", file + ".glb"), export_format="GLB", export_yup=True, use_selection=True,
                              export_animations=False, export_vertex_color="MATERIAL", export_skins=False, export_apply=False)
    print("LOOSE", file, len(ob.data.vertices), "points")
    bpy.data.objects.remove(ob)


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


def reskin(name, module, blend):
    """Swaps his mesh for a new one. Returns the armature he had, with all its animations."""
    bpy.ops.wm.open_mainfile(filepath=blend)
    old = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in [o for o in bpy.data.objects if o != old]:
        bpy.data.objects.remove(o)
    for some in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for x in list(some):
            some.remove(x)
    skin.start()
    t = time.time()
    rig = module.make()
    print("BUILT %s in %.0f s" % (name, time.time() - t))
    dress(name, rig)
    new = rig.ob
    had = [b.name for b in old.data.bones]
    more = [n for n in rig.order if n not in had]
    assert all(n in rig.order for n in had), "he has lost a bone"
    # Loose parts he did not have before, like a tail. No clip moves them, so all of those stay as they are.
    assert not [n for n in had if rig.parent[n] in more], "a new bone in the middle of the old ones"
    if more or rig.up:
        bpy.context.view_layer.objects.active = old
        bpy.ops.object.mode_set(mode="EDIT")
        for n in more:
            e = old.data.edit_bones.new(n)
            e.head, e.tail, e.parent = rig.head[n], rig.tail[n], old.data.edit_bones[rig.parent[n]]
        # Neither do they move those of the face, which may be turned about themselves.
        for n in rig.up:
            old.data.edit_bones[n].align_roll(Vector(rig.up[n]))
        bpy.ops.object.mode_set(mode="OBJECT")
        for n in more:
            old.pose.bones[n].rotation_mode = "QUATERNION"
        print("NEW BONES", *more)
    for a in new.data.bones:
        b = old.data.bones[a.name]
        assert max(abs(x) for row in a.matrix_local - b.matrix_local for x in row) < 1e-4 and (a.tail_local - b.tail_local).length < 1e-4, "%s is somewhere else now" % a.name
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        o.parent = old
        next(m for m in o.modifiers if m.type == "ARMATURE").object = old
    arm = new.data
    bpy.data.objects.remove(new)
    bpy.data.armatures.remove(arm)
    rig.ob = old
    return rig


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    name = args[0]
    module = importlib.import_module(name)
    blend = os.path.join(ROOT, "art", "blender", name + ".blend")
    if "skin" in args:
        rig = reskin(name, module, os.path.join(HERE, name + ".blend"))
        bpy.context.preferences.filepaths.save_version = 0
        rig.ob.animation_data.action = bpy.data.actions["idle"]
        tidy.forget_folders()
        bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
        write(name)
        for bone, (file, at, axes) in getattr(module, "LOOSE", {}).items():
            write_loose(name, file, bone, at(), axes)
        print("EXPORTED", name, len(bpy.data.actions), "clips")
        sys.exit(0)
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
    for bone, (file, at, axes) in getattr(module, "LOOSE", {}).items():
        write_loose(name, file, bone, at(), axes)
    print("EXPORTED", name, len(bpy.data.actions), "clips")
