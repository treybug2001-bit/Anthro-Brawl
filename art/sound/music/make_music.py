"""Plays the songs and writes them to music/, each with its title and the moment it goes back to when it ends.

    blender -b --factory-startup --python art/sound/music/make_music.py -- airstrip [another folder]

Without a name it makes all seven, one after the other. Blender is only here for its numpy and its Ogg encoder.
"""
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import aud
import numpy as np

import band
import score
import songs

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(args[1]) if len(args) > 1 else os.path.join(HERE, "..", "..", "..", "music")
os.makedirs(OUT, exist_ok=True)
for key in [args[0]] if args else songs.ALL:
    began = time.time()
    song = songs.ALL[key]()
    sound, back = score.perform(song, lambda line: print("MUSIC", line))
    data = np.ascontiguousarray(sound.T, dtype=np.float32)
    path = os.path.join(OUT, key + ".ogg")
    aud.Sound.buffer(data, band.RATE).write(path, band.RATE, 2, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 192000)
    with open(os.path.join(OUT, key + ".json"), "w", newline="\n") as f:
        json.dump({"title": song.title, "bpm": song.bpm, "loop_from": round(back / band.RATE, 6)}, f, indent="\t")
        f.write("\n")
    if os.environ.get("MUSIC_RAW"):
        np.save(os.path.join(OUT, key + ".npy"), data)
    print("MUSIC %s: %.0f s of work, %.1f MB" % (key, time.time() - began, os.path.getsize(path) / 1e6))
