"""Paints a fighter's other colours. data/colors.json says which colours of <fighter>.py change in each set.

  blender -b --factory-startup --python colors.py -- <flak|halvard|talon|yuzu|bruno|trotter> <id of the set, or "all">

Writes models/<fighter>_<id>.webp and nothing else. The model is built and laid out in the same way as by export.py,
so the picture fits the .glb that is already there. After any change to a fighter's shape, his skins are all painted
again: export.py for his own, and this for the others. "classic" paints his own once more, to compare it.
FIGHTER_OUT names another project folder to write to, to try something out."""
import importlib
import json
import os
import subprocess
import sys
import time
HERE = os.path.dirname(os.path.abspath(__file__))
HOME = os.path.dirname(os.path.dirname(HERE))
ROOT = os.environ.get("FIGHTER_OUT") or HOME
sys.path.insert(0, HERE)
import bpy
import export
import skin
from sculpt import hexc


def dye(module, paint):
    """Gives the fighter's script the colours of this set."""
    for name in paint:
        if not hasattr(module, name) or name == "SAME":
            raise SystemExit("%s has no colour called %s" % (module.__name__, name))
        setattr(module, name, hexc(paint[name]))
    for name, model in getattr(module, "SAME", {}).items():
        if name not in paint:
            setattr(module, name, getattr(module, model))


def paint(name, look):
    t = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    skin.start()
    module = importlib.import_module(name)
    dye(module, look.get("paint", {}))
    rig = module.make()
    folder = os.path.join(ROOT, "models")
    os.makedirs(folder, exist_ok=True)
    skin.paint(export.lay_out(rig), folder, name, only=name + "_" + look["id"])
    print("COLOURED %s %s in %.0f s" % (name, look["id"], time.time() - t))


if __name__ == "__main__":
    name, which = sys.argv[sys.argv.index("--") + 1:][:2]
    with open(os.path.join(HOME, "data", "colors.json"), encoding="utf-8") as f:
        looks = json.load(f)[name]
    if which == "all":
        # Each in a Blender of its own, since a script is only read once.
        for look in looks[1:]:
            subprocess.run([bpy.app.binary_path, "-b", "--factory-startup", "--python", os.path.abspath(__file__), "--", name, look["id"]], check=True)
    else:
        paint(name, next(x for x in looks if x["id"] == which))
