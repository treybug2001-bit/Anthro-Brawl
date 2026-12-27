"""Measures the voices without listening to them, and draws them: time to the right, pitch upward, up to 10 kHz.

    python art/sound/voices/check.py [folder] [pictures/go/here]
"""
import glob
import os
import struct
import sys
import wave
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import numpy as np

from throat import RATE, ear


def read(path):
    with wave.open(path) as f:
        return np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768.0


def pitch(x):
    """The tone it swings with in its loudest part, in Hz, and how clear that tone is, 0 to 1."""
    n = 2048
    if len(x) < n:
        x = np.pad(x, (0, n - len(x)))
    spots = range(0, len(x) - n + 1, 512)
    at = max(spots, key=lambda s: (x[s:s + n] ** 2).sum())
    y = x[at:at + n] * np.hanning(n)
    r = np.fft.irfft(np.abs(np.fft.rfft(y, 2 * n)) ** 2)[:n]
    w = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(n), 2 * n)) ** 2)[:n]
    r = r / np.maximum(w, 1e-3 * w[0]) / (r[0] / w[0])
    hi = RATE // 65
    # Everything is like itself a moment later. That only counts once it has been unlike itself in between.
    lo = max(RATE // 3500, int(np.argmax(r < 0.3)) if (r < 0.3).any() else 0)
    best = r[lo:hi].max()
    peaks = [i for i in range(lo + 1, hi - 1) if r[i] >= r[i - 1] and r[i] >= r[i + 1] and r[i] > 0.86 * best]
    i = peaks[0] if peaks else lo
    return RATE / i, float(np.clip(r[i], 0, 1))


def bright(x):
    s = np.abs(np.fft.rfft(x)) ** 2
    return float((s * np.fft.rfftfreq(len(x), 1 / RATE)).sum() / s.sum())


def picture(x, wide, tall):
    big = 1024
    x = np.pad(x, big // 2)
    out = np.zeros((tall, wide))
    pace = 2.0 * RATE / wide
    f = np.linspace(10000, 40, tall) / RATE * big
    for i in range(wide):
        s = int(i * pace)
        if s + big > len(x):
            break
        m = 20 * np.log10(np.abs(np.fft.rfft(x[s:s + big] * np.hanning(big))) + 1e-6)
        out[:, i] = np.interp(f, np.arange(len(m)), m)
    return np.clip((out + 22) / 62, 0, 1)


def save(path, image):
    rows = b"".join(b"\0" + r.tobytes() for r in (image * 255).astype(np.uint8))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        for kind, data in ((b"IHDR", struct.pack(">IIBBBBB", image.shape[1], image.shape[0], 8, 0, 0, 0, 0)), (b"IDAT", zlib.compress(rows)), (b"IEND", b"")):
            f.write(struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data)))


if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "voices")
    files = sorted(glob.glob(os.path.join(folder, "*.wav")))
    by = {}
    for path in files:
        x = read(path)
        name = os.path.splitext(os.path.basename(path))[0]
        who, _, what = name.partition("_")
        hz, clear = pitch(x)
        by.setdefault(who, []).append((what, x))
        print("%-8s %-9s %5.2f s  loud %6.1f  peak %.2f  tone %5.0f Hz (%.2f)  bright %5.0f Hz" % (who, what, len(x) / RATE, ear(x), np.abs(x).max(), hz, clear, bright(x)))
    if len(sys.argv) > 2:
        for who, all_ in by.items():
            cells = [np.pad(picture(x, 420, 200), 3, constant_values=0.5) for _, x in all_]
            while len(cells) % 4:
                cells.append(np.zeros_like(cells[0]))
            save(os.path.join(sys.argv[2], "voice_%s.png" % who), np.vstack([np.hstack(cells[i:i + 4]) for i in range(0, len(cells), 4)]))
            print(who, [what for what, _ in all_])
