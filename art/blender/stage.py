"""Builds a stage from data/stages/<name>.json, so that the art always matches the collision. Writes
models/<name>.glb, and art/blender/<name>.blend to look at. What stands where is in stage_<name>.py.
  blender -b --factory-startup --python stage.py -- <airstrip|springs|rooftop>"""
import importlib, json, os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
import scenery
import tidy
from export import write

name = sys.argv[sys.argv.index("--") + 1]
began = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
importlib.import_module("stage_" + name).build(json.load(open(os.path.join(HERE, "..", "..", "data", "stages", name + ".json"))))
scenery.finish()
tidy.forget_folders()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ.get("STAGE_BLEND") or HERE, name + ".blend"), compress=True)
write(name)
print("EXPORTED %s in %.0f s, %d points" % (name, time.time() - began, sum(len(o.data.vertices) for o in bpy.data.objects if o.type == "MESH")))
