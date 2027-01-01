"""Has the fighters say their lines and writes them to voices/. What they say is in lines.json, and who they are in people/.

    python art/sound/voices/make_voices.py [flak | flak_ko_2 | ko ...] [--takes 8] [--out another/folder]

Every line is said several times. The take with the right words, the right length and the most of his own voice is kept.
It needs a graphics card with 6 GB to spare, "pip install torch qwen-tts", and two free models in one folder, given with
--models or in VOICE_MODELS: huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-Base as "base", huggingface.co/openai/whisper-small.en
as "whisper". The voices belong to nobody: they were made up from the descriptions in lines.json.

The scenes of the Arcade are in data/scenes.json. "scene" has all of them said, "magnus_scene" only what Magnus says there.

Any file in voices/ can be replaced by a recording with the same name, and one more (flak_ko_4.wav) is picked up by itself.
"""
import argparse
import json
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

import numpy as np

import sound

BOOK = json.load(open(os.path.join(HERE, "lines.json"), encoding="utf-8"))["fighters"]
PEOPLE = json.load(open(os.path.join(HERE, "people", "people.json"), encoding="utf-8"))


def add_scenes(path):
    """What is said in the scenes of the Arcade, as more lines of those who say it: scene_<fighter>_<part>_<number>."""
    book = json.load(open(path, encoding="utf-8"))
    for part in ("rival", "boss", "ending"):
        for who, scene in book[part].items():
            lines = [l for shot in scene for l in shot["lines"]] if part == "ending" else scene
            for n, line in enumerate([l for l in lines if "say" in l], 1):
                BOOK[line["who"]]["lines"]["scene_%s_%s_%d" % (who, part, n)] = line


add_scenes(os.path.join(HERE, "..", "..", "..", "data", "scenes.json"))
# How long a cry may be, in seconds. The best ones are in the middle.
LONG = {"light": (0.12, 0.5), "heavy": (0.2, 1.0), "hurt": (0.12, 0.55), "hard": (0.25, 1.1), "out": (0.6, 2.4)}
# So many at a time, or a card with 12 GB runs full.
BATCH = 8


def plain(text):
    text = text.lower().replace("-", " ").replace("marshall", "marshal").replace("tallon", "talon").replace("bye bye", "buh bye").replace("cmon", "come on")
    return [re.sub(r"^a+h$", "ah", w) for w in re.sub(r"[^a-z ]", "", text).split()]


def wrong(heard, wanted):
    """How many words are missing, wrong or too much, as a share. "Uh" is never written down, so it does not count."""
    a, b = [[w for w in plain(t) if w not in ("uh", "um", "and", "oh")] for t in (heard, wanted)]
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        e = d[:]
        d[0] = i
        for j, y in enumerate(b, 1):
            d[j] = min(e[j] + 1, d[j - 1] + 1, e[j - 1] + (x != y))
    return d[-1] / max(len(b), 1)


def is_noise(say):
    """A grunt or a scream, not a word."""
    return bool(re.fullmatch(r"(h+u+p|h+o+h|h+u+h|h+a+h|s+a+h|h+n+g+h|n+g+h|h+m+p+h|h+r+a+h|h+y+a+h|o+w|u+g+h|a+g+h|a+r+g+h|r+a+r*g*h|o+f|g+u+h|g+a+h|u+a+h|a+h|w+h+o+a+|h+o+o+|r+a+h+|h+o+o+a+h|h+e+y|no+|whe+|w+h+e+e+)[!. ]*", say.lower()))


class Studio:
    def __init__(self, models):
        import librosa
        import torch
        import transformers
        from qwen_tts import Qwen3TTSModel
        transformers.logging.set_verbosity_error()
        torch.cuda.set_per_process_memory_fraction(min(7.8e9 / torch.cuda.get_device_properties(0).total_memory, 1.0))
        self.torch, self.librosa = torch, librosa
        self.base = Qwen3TTSModel.from_pretrained(os.path.join(models, "base"), device_map="cuda:0", dtype=torch.bfloat16, attn_implementation="sdpa")
        self.reader = transformers.WhisperProcessor.from_pretrained(os.path.join(models, "whisper"))
        self.ear = transformers.WhisperForConditionalGeneration.from_pretrained(os.path.join(models, "whisper"), dtype=torch.float16).to("cuda").eval()
        self.people, self.voices, self.middle = {}, {}, {}
        for who in PEOPLE["fighters"]:
            for mood, text in PEOPLE["fighters"][who].items():
                x, rate = sound.read(os.path.join(HERE, "people", "%s_%s.wav" % (who, mood)))
                x = x.astype(np.float32)
                self.people[who, mood] = self.base.create_voice_clone_prompt(ref_audio=(x, rate), ref_text=text)[0]
                self.voices[who, mood] = self.whose(x)
                torch.cuda.empty_cache()
        # A shout has the force of his shouting, but it is still him: who he is comes from how he talks.
        for (who, mood), p in self.people.items():
            self_ = PEOPLE["self"].get(who, 1.0) if mood != "talk" else 1.0
            p.ref_spk_embedding = self.people[who, "talk"].ref_spk_embedding * self_ + p.ref_spk_embedding * (1.0 - self_)
        # Shouting changes every voice in the same way. What is left without that is him.
        for mood in ("talk", "shout", "pain"):
            middle = np.mean([self.voices[who, mood] for who in PEOPLE["fighters"]], 0)
            self.middle[mood] = middle
            for who in PEOPLE["fighters"]:
                v = self.voices[who, mood] - middle
                self.voices[who, mood] = v / np.linalg.norm(v)

    def whose(self, x):
        """Whose voice it is, as a list of numbers. Short shouts are repeated until there is enough to go by."""
        x = np.asarray(x, np.float32)
        if len(x) < sound.RATE:
            x = np.tile(x, int(np.ceil(sound.RATE / len(x))))
        with self.torch.inference_mode():
            v = self.base.model.extract_speaker_embedding(audio=x, sr=sound.RATE).float().cpu().numpy()
        return v / np.linalg.norm(v)

    def like(self, x, who, mood):
        """How much it is his voice, about 0 for anybody else and 1 for himself."""
        a, b = self.whose(x) - self.middle[mood], self.voices[who, mood] + self.voices[who, "talk"]
        return float(a @ b / np.linalg.norm(a) / np.linalg.norm(b))

    def say(self, jobs):
        """[(fighter, mood, text)] to recordings."""
        if len(jobs) > BATCH:
            return [x for i in range(0, len(jobs), BATCH) for x in self.say(jobs[i:i + BATCH])]
        longest = max(len(plain(j[2])) for j in jobs)
        try:
            takes, rate = self.base.generate_voice_clone(text=[j[2] for j in jobs], language=["English"] * len(jobs),
                voice_clone_prompt=[self.people[j[0], j[1]] for j in jobs], max_new_tokens=int(36 + 7 * longest))
        except self.torch.OutOfMemoryError:
            takes = None
        self.torch.cuda.empty_cache()
        if takes is None:
            half = len(jobs) // 2
            return self.say(jobs[:half]) + self.say(jobs[half:])
        assert rate == sound.RATE
        return [np.asarray(x, np.float64) for x in takes]

    def listen(self, takes):
        out = []
        for i in range(0, len(takes), 16):
            part = [self.librosa.resample(x.astype(np.float32), orig_sr=sound.RATE, target_sr=16000) for x in takes[i:i + 16]]
            f = self.reader(part, sampling_rate=16000, return_tensors="pt").input_features.to("cuda", self.torch.float16)
            with self.torch.no_grad():
                out += [t.strip() for t in self.reader.batch_decode(self.ear.generate(f, max_new_tokens=50), skip_special_tokens=True)]
        return out


def judge(studio, who, name, line, x, heard):
    """[points, what there is to know]. The highest wins."""
    kind = name.split("_")[0]
    say = line["say"]
    long = len(x) / sound.RATE
    # Now and then nothing comes out of his mouth at all.
    if np.sqrt(np.mean(x ** 2)) < 0.012:
        return -9.0, 1.0, long, "(silence)"
    points = 2.0 * studio.like(x, who, line["mood"])
    points -= 2.0 * max(sound.tone(x) / PEOPLE["tone"][who][line["mood"]] - 1.0, 0)
    # A shout that is only said is none. Calm voices are at -10, real shouts at 0 and more.
    if line["mood"] == "shout":
        points += 0.05 * np.clip(sound.force(x), -10, 4)
    off = 0.0
    if is_noise(say):
        lo, hi = line.get("long") or LONG.get(kind, (0.2, 1.6))
        if not lo <= long <= hi:
            points -= 1.0 + abs(long - np.clip(long, lo, hi)) * 2
        # A grunt that somebody takes for a sentence is none.
        points -= 0.3 * max(len(set(plain(heard))) - 2, 0)
        # Nor is one that sounds like swearing.
        if re.search(r"\b(f+u+c*k+|sh+i+t|fag|dick|cock|cunt|bitch|ass|damn|god|jesus)", heard.lower()):
            points -= 6.0
    else:
        off = wrong(heard, say)
        points -= 3.0 * off
        words = len(plain(say))
        pace = long / (0.28 * words + 0.25)
        points -= 0.8 * max(pace - 1.4, 0) + 0.8 * max(0.55 - pace, 0)
    y = sound.loudness(x)
    # A sentence with a hole in it, or one that was cut off before its end.
    y = y > y.max() - 30
    holes = np.diff(np.nonzero(np.concatenate([[1], y, [1]]))[0]).max() / sound.RATE
    points -= 1.5 * max(holes - 0.45, 0)
    return points, off, long, heard


if __name__ == "__main__":
    ask = argparse.ArgumentParser()
    ask.add_argument("what", nargs="*", help="fighters, kinds or single lines, everything if left out")
    ask.add_argument("--takes", type=int, default=8)
    ask.add_argument("--seed", type=int, default=1)
    ask.add_argument("--models", default=os.environ.get("VOICE_MODELS", os.path.join(HERE, "..", "..", "..", "..", "voice-tools", "models")))
    ask.add_argument("--out", default=os.path.join(HERE, "..", "..", "..", "voices"))
    ask.add_argument("--keep", help="a folder for all takes, to choose by ear")
    args = ask.parse_args()
    began = time.time()
    studio = Studio(args.models)
    print("VOICE ready after %.0f s" % (time.time() - began), flush=True)
    os.makedirs(args.out, exist_ok=True)
    shapes_at = os.path.join(args.out, "mouths.json")
    for who in BOOK:
        names = [n for n in BOOK[who]["lines"] if not args.what or who in args.what or n.split("_")[0] in args.what or "%s_%s" % (who, n.split("_")[0]) in args.what or "%s_%s" % (who, n) in args.what]
        for i in range(0, len(names), 6):
            part = names[i:i + 6]
            studio.torch.manual_seed(args.seed * 1000 + i)
            jobs = [(who, BOOK[who]["lines"][n]["mood"], BOOK[who]["lines"][n].get("sound", BOOK[who]["lines"][n]["say"])) for n in part for _ in range(args.takes)]
            takes = [sound.trim(x) for x in studio.say(jobs)]
            heard = studio.listen(takes)
            made = {}
            for k, n in enumerate(part):
                mine = range(k * args.takes, (k + 1) * args.takes)
                line = BOOK[who]["lines"][n]
                marks = [judge(studio, who, n, line, takes[j], heard[j]) for j in mine]
                order = sorted(range(args.takes), key=lambda j: -marks[j][0])
                best = marks[order[0]]
                body = PEOPLE["body"].get(who, {}).get(line["mood"], {})
                x = sound.finish(sound.giant(takes[mine[order[0]]], **body))
                name = "%s_%s" % (who, n)
                sound.write(os.path.join(args.out, name + ".wav"), x)
                made[name] = sound.mouth(x)
                if args.keep:
                    os.makedirs(args.keep, exist_ok=True)
                    for r, j in enumerate(order):
                        sound.write(os.path.join(args.keep, "%s__%d.wav" % (name, r)), sound.finish(sound.giant(takes[mine[j]], **body)))
                print("VOICE %-22s %5.2f  %.1f s  %3.0f Hz  like him %.2f  %s  %s" % (name, best[0], len(x) / sound.RATE, sound.tone(x),
                    studio.like(takes[mine[order[0]]], who, line["mood"]), "      " if best[1] == 0 else "WRONG ", best[3][:60]), flush=True)
            shapes = json.load(open(shapes_at)) if os.path.exists(shapes_at) else {}
            shapes.update(made)
            with open(shapes_at, "w", newline="\n") as f:
                json.dump(dict(sorted(shapes.items())), f, indent="\t")
    print("VOICE done after %.0f s" % (time.time() - began))
