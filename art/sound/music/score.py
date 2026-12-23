"""Writing music as text, and playing it with the band.

A song is made of parts, one after the other. Everything counts in sixteenths, sixteen to a bar.
Notes:    "e5~:8 g5:2 r:4 | ..."  pitch, marks (see band.py), length. A length holds until the next one. Every | must fall on a bar line.
          A capital letter is a power chord: "E2:4". r is a rest, x a dead string.
Chords:   "Em C|D G/B B7*2"  one word for each bar, | inside a word splits the bar, * repeats it.
Patterns: strokes that follow the chords: C the chord, M the chord muted, m its lowest note muted, R the same note open, o an octave up,
          5 and 3 the fifth and third, a one step before the next chord, digits in arpeggios the notes of the chord from the bottom up.
"""
import re
from fractions import Fraction

import numpy as np

import band
from band import F, RATE

BAR = 16
STEPS = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "dim": (0, 3, 6), "dim7": (0, 3, 6, 9), "sus4": (0, 5, 7), "5": (0, 7),
         "m9": (0, 3, 7, 10, 14), "add9": (0, 4, 7, 14)}
NOTE = re.compile(r"([a-gA-G])([#b]?)(\d)([.~^_/'!s]*)(?::([\d/.]+))?$")
REST = re.compile(r"([rx])(?::([\d/.]+))?$")
STROKE = re.compile(r"([CMmRo53arx]|\d+)([.^s'~]*)(?::([\d/.]+))?$")
NAMES = ["c", "c#", "d", "eb", "e", "f", "f#", "g", "ab", "a", "bb", "b"]


def midi(letter, sharp, octave):
    return 12 * (int(octave) + 1) + STEPS[letter.lower()] + {"#": 1, "b": -1, "": 0}[sharp]


def name(m):
    return "%s%d" % (NAMES[m % 12], m // 12 - 1)


class Chord:
    def __init__(self, word):
        word, _, low = word.partition("/")
        m = re.match(r"([A-G])([#b]?)(.*)$", word)
        self.word = word
        self.root = (STEPS[m[1].lower()] + {"#": 1, "b": -1, "": 0}[m[2]]) % 12
        self.kind = KINDS[m[3]]
        self.tones = [(self.root + k) % 12 for k in self.kind]
        self.low = self.root
        if low:
            self.low = (STEPS[low[0].lower()] + {"#": 1, "b": -1, "": 0}[low[1:]]) % 12


def scale(key, kind):
    root = STEPS[key[0]] + {"#": 1, "b": -1, "": 0}[key[1:]]
    steps = {"minor": (0, 2, 3, 5, 7, 8, 10), "harmonic": (0, 2, 3, 5, 7, 8, 11), "dorian": (0, 2, 3, 5, 7, 9, 10)}[kind]
    return [(root + s) % 12 for s in steps]


class Song:
    def __init__(self, title, bpm, key, swing=0.0, levels=None, hall=(1.9, 0.6), wet=1.0):
        self.title, self.bpm, self.key, self.swing = title, bpm, key, swing
        self.levels, self.hall, self.wet = levels or {}, hall, wet
        self.tracks = {}
        self.hits = []
        self.parts = []
        self.end = 0
        self.loop = 0
        self.notes_so_far = 0
        self.worries = []

    def part(self, title, chords, kind="minor"):
        p = Part(self, title, chords, kind)
        self.parts.append(p)
        self.end += p.bars * BAR
        return p

    def from_here(self):
        """What comes next is what repeats. Everything before it is heard once."""
        self.loop = self.end

    def number(self):
        self.notes_so_far += 1
        return self.notes_so_far

    def at(self, tick):
        tick = float(tick)
        off = tick % 2.0
        if self.swing and off:
            # The second sixteenth of each pair comes late.
            tick += self.swing * (off if off <= 1.0 else 2.0 - off)
        # A sixteenth is a whole number of samples, so that the end of a loop fits its beginning exactly.
        return tick * round(RATE * 15.0 / self.bpm) / RATE


class Part:
    def __init__(self, song, title, chords, kind):
        self.song, self.title, self.start = song, title, song.end
        self.scale = scale(song.key, kind)
        self.kind = kind
        self.chords = []
        bar = 0
        for word in chords.split():
            word, _, times = word.partition("*")
            for _ in range(int(times or 1)):
                pieces = word.split("|")
                for i, w in enumerate(pieces):
                    self.chords.append((bar * BAR + i * BAR // len(pieces), BAR // len(pieces), Chord(w)))
                bar += 1
        self.bars = bar

    def chord(self, tick):
        for at, long, c in self.chords:
            if at <= tick < at + long:
                return c
        return self.chords[-1][2]

    def after(self, tick):
        """The chord that follows the one at this moment."""
        for i, (at, long, c) in enumerate(self.chords):
            if at <= tick < at + long:
                return self.chords[(i + 1) % len(self.chords)][2]
        return self.chords[0][2]

    def _put(self, track, tick, long, pitch, marks, loud):
        self.song.tracks.setdefault(track, []).append((self.start + tick, long, pitch, marks, loud, self.song.number()))

    def read(self, text):
        out, tick, long = [], Fraction(0), Fraction(4)
        for word in text.split():
            if word == "|":
                assert tick % BAR == 0, "%s, %s: a bar line at %s sixteenths, bar %d of: %s" % (self.song.title, self.title, float(tick % BAR), tick // BAR + 1, text)
                continue
            m = NOTE.match(word)
            r = REST.match(word)
            assert m or r, "%s, %s: what is %r?" % (self.song.title, self.title, word)
            length = m[5] if m else r[2]
            if length:
                long = Fraction(length)
            if m:
                p = midi(m[1], m[2], m[3])
                out.append((tick, long, (p, p + 7, p + 12) if m[1].isupper() else p, m[4]))
            elif r[1] == "x":
                out.append((tick, long, 0, "x"))
            tick += long
        assert tick % BAR == 0, "%s, %s: %s sixteenths too many in: %s" % (self.song.title, self.title, float(tick % BAR), text)
        whole = self.bars * BAR
        assert tick and whole % tick == 0, "%s, %s: %s bars do not fill %d: %s" % (self.song.title, self.title, float(tick / BAR), self.bars, text)
        return [(t + tick * i, l, p, k) for i in range(int(whole / tick)) for t, l, p, k in out]

    def notes(self, track, text, loud=0.9, up=0, bars=None):
        """bars: (first, last) places the text inside the part, counted from 1."""
        part, shift = self, 0
        if bars:
            part = Part.__new__(Part)
            part.__dict__.update(self.__dict__)
            part.bars, shift = bars[1] - bars[0] + 1, (bars[0] - 1) * BAR
        for t, l, p, k in part.read(text):
            if k == "x" and p == 0:
                p = 40 if track.startswith("rhythm") else 28
            else:
                p = tuple(q + up for q in p) if isinstance(p, tuple) else p + up
            self._put(track, t + shift, l, p, k, loud)
            if track.startswith(("lead", "wah", "clean", "piano", "harpsichord", "strings", "organ", "pipes")) and not isinstance(p, tuple):
                self._judge(track, t + shift, l, p)

    def _judge(self, track, t, l, p):
        """Notes that will hurt: long ones that rub against the chord, and any outside of the scale."""
        c = self.chord(t)
        if l >= 3 and p % 12 not in c.tones:
            if any((p - q) % 12 == 1 for q in c.tones) or (l >= 6 and (p - c.root) % 12 not in (2, 9, 10, 5)):
                self.song.worries.append("%s bar %d.%s %s: %s for %s over %s" % (self.title, t // BAR + 1, float(t % BAR), track, name(p), float(l), c.word))
        if p % 12 not in self.scale and p % 12 not in c.tones and l > 2:
            self.song.worries.append("%s bar %d.%s %s: %s is not in the scale" % (self.title, t // BAR + 1, float(t % BAR), track, name(p)))

    def partner(self, t, l, p, below):
        """The second voice of a harmony: a third away in the scale, or the nearest note of the chord where it counts."""
        c = self.chord(t)
        tones = set(self.scale)
        # The seventh of the scale goes up where the chord wants it.
        for q in c.tones:
            if q not in tones:
                tones = {s for s in tones if (s - q) % 12 not in (1, 11)} | {q}
        way = -1 if below else 1
        steps = [p + way * d for d in range(3, 9) if (p + way * d) % 12 in tones]
        if l >= 3 or t % 4 == 0:
            for q in steps:
                if q % 12 in c.tones and abs(q - p) <= 8 and (abs(q - p) != 6 or 6 in c.kind):
                    return q
        return steps[0]

    def twin(self, first, second, text, loud=0.9, below=True, up=0, bars=None):
        before = len(self.song.tracks.get(first, []))
        self.notes(first, text, loud, up, bars)
        for t, l, p, k, v, _ in self.song.tracks[first][before:]:
            if not isinstance(p, tuple):
                self._put(second, t - self.start, l, self.partner(t - self.start, l, p, below), k, v * 0.95)

    def strokes(self, pattern):
        out, tick, long = [], Fraction(0), Fraction(2)
        for word in pattern.split():
            if word == "|":
                assert tick % BAR == 0, "%s, %s: a bar line at %s in %s" % (self.song.title, self.title, float(tick % BAR), pattern)
                continue
            m = STROKE.match(word)
            assert m, "%s, %s: what is %r?" % (self.song.title, self.title, word)
            if m[3]:
                long = Fraction(m[3])
            out.append((tick, long, m[1], m[2]))
            tick += long
        whole = self.bars * BAR
        assert tick and tick % BAR == 0 and whole % tick == 0, "%s, %s: %s bars do not fill %d: %s" % (self.song.title, self.title, float(tick / BAR), self.bars, pattern)
        return [(t + tick * i, l, w, k) for i in range(int(whole / tick)) for t, l, w, k in out]

    def _low(self, c, low, which=None):
        c = c.low if which is None else which
        return low + (c - low) % 12

    def comp(self, track, pattern, low=40, loud=0.9):
        """Guitar strokes and bass lines that follow the chords. low is the lowest string."""
        for t, l, w, k in self.strokes(pattern):
            c = self.chord(t)
            base = self._low(c, low)
            fifth = 6 if len(c.kind) > 2 and c.kind[2] == 6 else 7
            if w in "CM":
                if c.low != c.root:
                    p = (base, base + (c.root - c.low) % 12, base + 12)
                else:
                    p = (base, base + fifth, base + 12)
                self._put(track, t, l, p, k + ("." if w == "M" else ""), loud)
            elif w == "m":
                self._put(track, t, l, base, k + ".", loud)
            elif w == "R":
                self._put(track, t, l, base, k, loud)
            elif w == "o":
                self._put(track, t, l, base + 12, k, loud)
            elif w == "5":
                self._put(track, t, l, base + (c.root + fifth - c.low) % 12, k, loud)
            elif w == "3":
                self._put(track, t, l, base + (c.root + c.kind[1] - c.low) % 12, k, loud)
            elif w == "a":
                self._put(track, t, l, self._toward(c, base, fifth, self.after(t), low), k, loud)
            elif w == "x":
                self._put(track, t, l, base, "x", loud)

    def _toward(self, c, base, fifth, following, low):
        """The last note of a bass line: a neighbour of the next root that does not rub against the chord still ringing."""
        goal = self._low(following, low)
        goal += 12 if base - goal > 7 else 0
        if goal % 12 == base % 12:
            return base + fifth

        def bad(p):
            return (3 if (p - base) % 12 in (1, 11) else 0) + (2 if p % 12 not in self.scale + c.tones else 0) + (4 if p < low or p % 12 == base % 12 else 0) + 0.3 * (abs(p - goal) - 1) + 0.02 * abs(p - base)

        return min((goal - 1, goal + 1, goal - 2, goal + 2, base + fifth), key=bad)

    def voicing(self, c, before, lo, hi, n):
        ladder = [m for m in range(lo, hi + 1) if m % 12 in c.tones]
        best, least = None, 1e9
        for i in range(len(ladder) - n + 1):
            v = ladder[i:i + n]
            goal = before if before else [(lo + hi) / 2 - 4 + 4 * j for j in range(n)]
            far = sum(abs(a - b) for a, b in zip(v, goal)) + 0.15 * abs(v[0] - (lo + 3))
            if far < least:
                best, least = v, far
        return best

    def pad(self, track, pattern="C:16", lo=55, hi=76, n=3, loud=0.7):
        """Chords that move from one to the next with the smallest steps."""
        before, last = None, None
        for t, l, w, k in self.strokes(pattern):
            if w == "r":
                continue
            c = self.chord(t)
            if c is not last:
                before, last = self.voicing(c, before, lo, hi, n), c
            for m in before:
                self._put(track, t, l, m, k, loud)

    def arp(self, track, pattern, low=50, loud=0.7, hold=0):
        """hold: every note rings at least so long."""
        for t, l, w, k in self.strokes(pattern):
            if not w.isdigit():
                continue
            c = self.chord(t)
            ladder = [m for m in range(low, low + 60) if m % 12 in c.tones]
            self._put(track, t, max(l, hold), ladder[int(w)], k, loud)

    def beat(self, crash=True, **lanes):
        """One row for each piece of the kit: x normal, X hard, o soft, - nothing. In the row t the digits are the toms."""
        whole = self.bars * BAR
        for lane, row in lanes.items():
            row = row.replace("|", "").replace(" ", "")
            assert len(row) % BAR == 0 and whole % len(row) == 0, "%s, %s: row %s has %d steps" % (self.song.title, self.title, lane, len(row))
            for t in range(whole):
                self._hit(t, lane, row[t % len(row)])
        if crash:
            self._hit(0, "c" if len(self.song.parts) % 2 else "C", "X")

    def _hit(self, t, lane, sign):
        if sign == "-":
            return
        part = sign if lane == "t" else lane
        loud = {"X": 1.0, "x": 0.84, "o": 0.5}.get(sign, 0.95)
        self.song.hits.append((self.start + t, part, loud, self.song.number()))

    def fill(self, bar, start=0, **lanes):
        """Plays this instead of the beat, from a step of a bar on, to the end of the bar."""
        a = self.start + (bar - 1) * BAR + start
        b = self.start + bar * BAR
        self.song.hits = [h for h in self.song.hits if not a <= h[0] < b or h[1] in "cC" and h[0] == self.start]
        for lane, row in lanes.items():
            row = row.replace(" ", "")
            assert len(row) == BAR - start, "%s, %s: the fill in bar %d has %d steps in %s" % (self.song.title, self.title, bar, len(row), lane)
            for i, sign in enumerate(row):
                self._hit((bar - 1) * BAR + start + i, lane, sign)


# --- Playing it ---

LEVELS = {"drums": -17.0, "rhythm": -18.0, "bass": -21.0, "lead": -18.5, "lead2": -20.0, "wah": -18.5, "clean": -23.0, "piano": -21.0,
          "organ": -24.0, "solo_organ": -19.5, "pipes": -23.0, "harpsichord": -22.0, "strings": -24.0, "strings_top": -22.0}
OVER = 4 * BAR


def played(song):
    """Every track as (start, end, pitch, marks, loudness, number). The beginning of the loop is played a second time at the end."""
    body = song.end - song.loop

    def twice(rows):
        return rows + [(r[0] + body,) + r[1:] for r in rows if song.loop <= r[0] < song.loop + OVER]

    tracks = {}
    for track, rows in song.tracks.items():
        rows = sorted(twice(rows), key=lambda r: (r[0], r[2] if isinstance(r[2], int) else r[2][0]))
        tracks[track] = [(song.at(t), song.at(t + l), p, k, v, no) for t, l, p, k, v, no in rows]
    return tracks, [(song.at(t), name, v, no) for t, name, v, no in twice(song.hits)]


def perform(song, tell=print):
    tracks, hits = played(song)
    long = song.at(song.end + OVER)
    total = int((long + 0.5) * RATE)
    beat = 60.0 / song.bpm
    mix = np.zeros((2, total), F)
    hall = np.zeros((2, total), F)
    stems = {}

    def add(track, dry, send, kind=None):
        want = song.levels.get(track, LEVELS[kind or track])
        gain = F(band.db(want - band.loudness(dry)))
        stems[track] = float(20 * np.log10(gain))
        mix[:] += dry * gain
        hall[:] += dry * gain * F(send * song.wet)

    kit, wet = band.drums(hits, total)
    small = band.in_room(wet, band.room(0.55, 0.3, 0.004, 3, 1.4))
    kit = band.squeeze(kit, -7.0, 2.5, 0.012, 0.09) + band.squeeze(small, -24.0, 5.0, 0.004, 0.12) * F(0.42)
    add("drums", kit, 0.045)
    for track, notes in tracks.items():
        kind = track
        if track == "rhythm":
            left, right = band.rhythm(notes, total, 1), band.rhythm(notes, total, 2, 10.0)
            dry, send = np.stack([left + right * F(0.08), right + left * F(0.08)]), 0.03
        elif track.startswith(("lead", "wah")):
            seed = 5 if track == "lead" else 6
            x = band.sing(notes, total, seed)
            if track == "wah":
                x = band.wah(x, beat, song.at(song.loop))
            x = band.lead_amp(x, seed=seed)
            where = {"lead": -0.22 if "lead2" in tracks else 0.0, "lead2": 0.30, "wah": 0.0}[track]
            dry = band.pan(x, where) + band.echo(x, beat * 0.75, 0.38, 4) * F(0.17)
            send = 0.16
        elif track == "bass":
            dry, send = band.pan(band.bass(notes, total), 0.0), 0.0
        elif track == "clean":
            dry, send = band.clean_guitar(notes, total), 0.28
        elif track == "piano":
            dry, send = band.piano(notes, total), 0.25
        elif track == "organ":
            dry, send = band.hammond(notes, total), 0.10
        elif track == "solo_organ":
            dry, send = band.hammond(notes, total, (8, 8, 8, 6, 4, 3, 2, 2, 5), True, 2.6), 0.12
        elif track == "pipes":
            dry, send = band.pipe_organ(notes, total), 0.45
        elif track == "harpsichord":
            dry, send = band.harpsichord(notes, total), 0.20
        elif track.startswith("strings"):
            dry, send = band.bowed(notes, total, 7 if track == "strings_top" else 5), 0.33
        add(track, dry, send, kind)
    room = band.in_room(hall, band.room(song.hall[0], song.hall[1], 0.022, 8, 0.5))
    room = band.eq(room, ((60, -30), (180, -8), (350, 0), (5000, 0), (9000, -10)))
    mix += room * F(1.0)
    # The master: no rumble, a little air, held together, and as loud as every other song.
    mix = band.eq(mix, ((20, -30), (32, -6), (45, 0), (250, -1), (400, -1.5), (1000, 0), (3200, -0.5), (8000, 1.5), (16000, 1)))
    mix *= F(band.db(-15.0 - band.loudness(mix)))
    mix = band.squeeze(mix, -11.0, 2.0, 0.020, 0.20)
    mix *= F(band.db(-14.0 - band.loudness(mix)))
    mix = band.limit(mix, 0.87)
    # It goes back to this moment, where the end sounds just like the beginning.
    a, b = song.at(song.loop + OVER), long
    fade = int(0.05 * RATE)
    ia, ib = int(round(a * RATE)), int(round(b * RATE))
    ramp = np.linspace(0.0, 1.0, fade, dtype=F)
    out = mix[:, :ib].copy()
    out[:, ib - fade:] = out[:, ib - fade:] * (1.0 - ramp) + mix[:, ia - fade:ia] * ramp
    tell("%s: %.1f s, loops from %.3f s, %.1f LUFS, stems %s" % (song.title, ib / RATE, ia / RATE, band.loudness(out), {k: round(v, 1) for k, v in stems.items()}))
    return out, ia
