"""Reads all songs without playing them: do the bars add up, and which notes might hurt."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import songs

for key, make in songs.ALL.items():
    try:
        s = make()
    except AssertionError as e:
        print("WRONG", key, e)
        continue
    bars = s.end // 16
    print("%-9s %-18s %d bars, %.1f s, loops from bar %d (%.1f s to repeat), %d notes, %d strokes on the drums" % (key, s.title, bars, s.at(s.end), s.loop // 16 + 1, s.at(s.end - s.loop), sum(map(len, s.tracks.values())), len(s.hits)))
    for w in s.worries:
        print("   ", w)
