"""What is done to every recording before it goes into the game, and how loud and how open-mouthed it is. Needs numpy only."""
import wave

import numpy as np

RATE = 24000


def read(path):
    with wave.open(path) as f:
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2").reshape(-1, f.getnchannels()).mean(1) / 32768.0
        return x, f.getframerate()


def write(path, x, rate=RATE):
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def db(x):
    return 10.0 ** (x / 20.0)


def loudness(x, rate=RATE):
    """How loud it seems from moment to moment, in dB: each twentieth of a second, as the ear weighs high and low."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / rate), 1.0)
    f2 = f * f
    a = 1.2589 * 12194 ** 2 * f2 * f2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    y = np.fft.irfft(np.fft.rfft(x) * a, len(x)) ** 2
    n = int(0.05 * rate)
    y = np.convolve(np.pad(y, n // 2), np.ones(n) / n, mode="same")[n // 2:][:len(x)]
    return 10 * np.log10(y + 1e-9)


def loud(x, rate=RATE):
    """One number for all of it: the louder third of what is not silence, so that short shouts and sentences compare."""
    y = loudness(x, rate)
    y = np.sort(y[y > y.max() - 25])
    return float(np.mean(y[-max(len(y) // 3, 1):]))


def trim(x, rate=RATE, below=34):
    y = np.nonzero(loudness(x, rate) > loudness(x, rate).max() - below)[0]
    return x[max(y[0] - int(0.015 * rate), 0):y[-1] + int(0.05 * rate)]


def finish(x, rate=RATE, level=-16.0):
    """Quiet syllables come up a little, everything ends up equally loud, and nothing clicks or is too much for the file."""
    f = np.fft.rfftfreq(len(x), 1 / rate)
    # What lies between 2 and 6 kHz is what gets words through the noise of a fight.
    near = 1 + 0.5 * np.clip((f - 1200) / 1500, 0, 1) * np.clip((9000 - f) / 3000, 0, 1)
    x = np.fft.irfft(np.fft.rfft(x) * np.clip(f / 60, 0, 1) ** 2 * near, len(x))
    x = trim(x, rate)
    y = loudness(x, rate)
    lift = np.clip((y.max() - y) * 0.3, 0, 6) * (y > y.max() - 30)
    n = int(0.04 * rate)
    x = x * db(np.convolve(np.pad(lift, n // 2, mode="edge"), np.ones(n) / n, mode="same")[n // 2:][:len(x)])
    x = x * db(level - loud(x, rate))
    top = np.abs(x) > 0.7
    x[top] = np.sign(x[top]) * (0.7 + 0.26 * np.tanh((np.abs(x[top]) - 0.7) / 0.26))
    n = min(int(0.04 * rate), len(x) // 4)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    x[:64] *= np.linspace(0, 1, 64)
    return x


def mouth(x, rate=RATE):
    """How wide the mouth is on each frame of the game, one digit each."""
    step = rate / 60
    n = int(np.ceil(len(x) / step))
    y = np.array([np.sqrt(np.mean(x[int(i * step):int((i + 1) * step) + 1] ** 2)) for i in range(n)])
    y = np.convolve(np.pad(y, 1), [0.25, 0.5, 0.25], mode="valid")
    y = np.clip(y / np.percentile(y, 92), 0, 1) ** 0.7
    return "".join(str(int(round(v * 9))) for v in y)
