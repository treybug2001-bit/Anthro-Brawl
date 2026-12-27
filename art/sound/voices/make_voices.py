"""Makes the voices of the fighters and writes them to voices/. All it needs is a Python with numpy, like the one that comes with Blender:

    python art/sound/voices/make_voices.py [flak ...] [--out another/folder]

Any file there can be replaced by a recording with the same name, and one more (flak_light_4.wav) is picked up by itself.
"""
import argparse
import os
import sys
import time
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import numpy as np

import cries
import throat

ask = argparse.ArgumentParser()
ask.add_argument("who", nargs="*", choices=[[], *cries.ALL], default=[])
ask.add_argument("--out", default=os.path.join(HERE, "..", "..", "..", "voices"))
args = ask.parse_args()
os.makedirs(args.out, exist_ok=True)
for who in args.who or cries.ALL:
    began = time.time()
    made = cries.ALL[who]()
    for name, x in made.items():
        with wave.open(os.path.join(args.out, "%s_%s.wav" % (who, name)), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(throat.RATE)
            f.writeframes((np.clip(throat.finish(x), -1, 1) * 32767).astype("<i2").tobytes())
    print("VOICE %s: %d cries, %.1f s of work" % (who, len(made), time.time() - began))
