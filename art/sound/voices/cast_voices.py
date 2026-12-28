"""Makes up voices from the descriptions in lines.json, to choose from. Only needed to give a fighter another voice.

    python art/sound/voices/cast_voices.py flak [--takes 8] [--mood talk | shout | pain] --out some/folder

Each fighter is three recordings in people/: how he talks, how he shouts in a fight, and how he cries out in pain, with the
words of each in people.json. make_voices.py copies the voice, and the mood, from those. So listen to what comes out of this,
put the best of each mood in people/, and run make_voices.py. The three should sound like the same man. How much a line is
like its model is printed by make_voices.py, about 0 for somebody else.

It needs what make_voices.py needs, and huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign as "design".
"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import numpy as np

import sound

HOW = {
    "talk": " Calm, never shouting.",
    "shout": " Shouting loudly in the middle of a fight, full of force and energy.",
    "pain": " Crying out in pain while being beaten, short hurt grunts and yells, no words.",
}

if __name__ == "__main__":
    ask = argparse.ArgumentParser()
    ask.add_argument("who")
    ask.add_argument("--takes", type=int, default=8)
    ask.add_argument("--mood", choices=list(HOW), default="talk")
    ask.add_argument("--seed", type=int, default=1)
    ask.add_argument("--models", default=os.environ.get("VOICE_MODELS", os.path.join(HERE, "..", "..", "..", "..", "voice-tools", "models")))
    ask.add_argument("--out", required=True)
    args = ask.parse_args()
    import torch
    from qwen_tts import Qwen3TTSModel
    torch.cuda.set_per_process_memory_fraction(min(7.0e9 / torch.cuda.get_device_properties(0).total_memory, 1.0))
    lines = json.load(open(os.path.join(HERE, "lines.json"), encoding="utf-8"))["fighters"][args.who]
    text = json.load(open(os.path.join(HERE, "people", "people.json"), encoding="utf-8"))["fighters"][args.who][args.mood]
    design = Qwen3TTSModel.from_pretrained(os.path.join(args.models, "design"), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
    os.makedirs(args.out, exist_ok=True)
    torch.manual_seed(args.seed)
    for i in range(0, args.takes, 4):
        n = min(4, args.takes - i)
        takes, rate = design.generate_voice_design(text=[text] * n, language=["English"] * n, instruct=[lines["voice"] + HOW[args.mood]] * n, max_new_tokens=220)
        torch.cuda.empty_cache()
        for k, x in enumerate(takes):
            sound.write(os.path.join(args.out, "%s_%s_%d.wav" % (args.who, args.mood, i + k)), np.asarray(x, np.float64), rate)
    print("CAST %d takes in %s" % (args.takes, args.out))
