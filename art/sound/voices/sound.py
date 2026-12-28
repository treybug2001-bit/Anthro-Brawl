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


def force(x, rate=RATE):
    """How hard he presses his voice, in dB: the more he shouts, the more of it is sharp instead of round."""
    s = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / rate)
    return 10 * np.log10((s[(f >= 1000) & (f < 4000)].sum() + 1e-9) / (s[(f >= 60) & (f < 600)].sum() + 1e-9))


def tone(x, rate=RATE):
    """How high the voice is, in Hz, in the middle of it, or 0 without any. Every moment on its own, because a shout can fall an octave
    in no time, and louder ones count more."""
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / rate)
    y = np.fft.irfft(s * np.exp(-(f / 1100.0) ** 6), len(x))[::3]
    r = rate / 3
    n, far, near = int(0.045 * r), int(r / 45), int(r / 600)
    starts = range(0, max(len(y) - n - far, 1), int(r / 100))
    loudest = max(np.sqrt(np.mean(y[i:i + n] ** 2)) for i in starts)
    high, weight = [], []
    for i in starts:
        a = y[i:i + n]
        strong = np.sqrt(np.mean(a ** 2))
        if strong < loudest * 0.25 or i + n + far > len(y):
            continue
        q = np.concatenate([[0], np.cumsum(y[i:i + n + far] ** 2)])
        z = np.correlate(y[i:i + n + far - 1], a, "valid") / np.sqrt((q[n] + 1e-9) * (q[n:n + far] - q[:far] + 1e-9))
        z = z[near:]
        # Twice as long fits as well, so the shortest that is nearly as good counts.
        peaks = [j for j in range(1, len(z) - 1) if z[j - 1] <= z[j] >= z[j + 1] and z[j] > z.max() - 0.07]
        if z.max() > 0.55 and peaks:
            high.append(r / (peaks[0] + near))
            weight.append(strong)
    if len(high) < 3:
        return 0.0
    order = np.argsort(high)
    total = np.cumsum(np.array(weight)[order])
    return float(np.array(high)[order][np.searchsorted(total, total[-1] / 2)])


def trim(x, rate=RATE, below=34):
    y = np.nonzero(loudness(x, rate) > loudness(x, rate).max() - below)[0]
    return x[max(y[0] - int(0.015 * rate), 0):y[-1] + int(0.05 * rate)]


def giant(x, size=1.0, slow=None, gravel=0.0, rate=RATE):
    """The same man with a body so many times as big: everything in his voice is lower. slow: he takes so many times as long to say
    it, as long as size if left out. gravel, 0 to 1: how much every other beat of his voice is weaker, the rattle in a rough throat."""
    if size != 1.0:
        n = int(len(x) * size)
        x = np.interp(np.arange(n) / size, np.arange(len(x)), x)
        s = np.fft.rfft(x)
        f = np.fft.rfftfreq(n, 1 / rate)
        # Between two samples a straight line dulls the high tones a little. That comes back. Above what was there is nothing.
        s *= np.clip(1 / np.maximum(np.sinc(np.minimum(f * size / rate, 0.45)) ** 2, 0.3), 1, 2) * (f < 0.48 * rate / size)
        x = np.fft.irfft(s, n)
    if slow is not None and slow != size:
        x = hurry(x, slow / size, rate)
    if gravel > 0.0:
        x = x + gravel * rattle(x, rate)
    return x


def hurry(x, long, rate=RATE):
    """So many times as long, just as high. It is cut into pieces of 40 ms, and each is laid down where it fits the last one best."""
    n = int(0.04 * rate)
    step, reach = n // 2, int(0.012 * rate)
    window = np.hanning(n + 1)[:n]
    y = np.concatenate([np.zeros(reach), x, np.zeros(2 * n + 2 * reach)])
    count = max(int((len(x) * long - n) / step) + 1, 1)
    out = np.zeros(count * step + n)
    at = reach
    for k in range(count):
        if k > 0:
            goal = reach + int(k * step / long)
            want = y[at + step:at + step + n]
            field = y[goal - reach:goal + reach + n]
            if len(field) < n + 2 * reach or len(want) < n:
                break
            fit = np.correlate(field, want, "valid")
            power = np.convolve(field ** 2, np.ones(n), "valid")
            at = goal - reach + int(np.argmax(fit / np.sqrt(power + 1e-6)))
        out[k * step:k * step + n] += y[at:at + n] * window
    return out


def rattle(x, rate=RATE):
    """An octave below his voice: what is below 400 Hz, turned over at every second time it comes up through the middle."""
    f = np.fft.rfftfreq(len(x), 1 / rate)
    s = np.fft.rfft(x)
    low = np.fft.irfft(s * np.exp(-(f / 190.0) ** 4), len(x))
    up = np.nonzero((low[:-1] <= 0) & (low[1:] > 0))[0]
    # Two that come sooner than a very high voice could are one.
    beats = []
    for i in up:
        if not beats or i - beats[-1] > rate / 420:
            beats.append(i)
    sign = np.ones(len(x))
    for k in range(0, len(beats) - 1, 2):
        sign[beats[k]:beats[k + 1]] = -1
    body = np.fft.irfft(s * np.exp(-(f / 900.0) ** 2), len(x))
    y = np.fft.rfft(body * sign)
    return np.fft.irfft(y * np.clip(f / 35, 0, 1) ** 2 * np.exp(-(f / 1400.0) ** 2), len(x))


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
