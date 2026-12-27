"""A throat: cords that buzz, a mouth that gives the buzz its vowel, breath, and all that makes an animal of it.

A call says how these move while it lasts. Whatever moves is a list of (moment, value), from 0 at the beginning to 1 at the end:
  hz      how fast the cords swing
  loud    0 to 1
  mouth   vowels, see VOWELS. "m" is a closed mouth.
  rough   0 to 1: cords that swing unevenly, as in a bark or a scream
  breath  0 to 1: air that rushes past them
and what stays as it is:
  size    how large the animal is. 1 is a grown man, a bull is more, a capybara less.
  growl   (times a second, how deep): the flutter of a growl
  soft    how many dB each octave above the first tone is quieter. 6 screams, 12 speaks, 18 whistles.
  shake   (times a second, how much): a voice that trembles
  drive   how far he shouts his throat hoarse
"""
import numpy as np

RATE = 44100
STEP = 64

# The first five resonances of a grown man's throat for each vowel, in Hz, and how far the lips are shut.
VOWELS = {
    "a": (800, 1250, 2550, 3500, 4600, 0.0), "o": (520, 880, 2450, 3400, 4500, 0.1), "u": (330, 780, 2300, 3300, 4400, 0.12),
    "e": (560, 1850, 2550, 3500, 4600, 0.0), "i": (310, 2250, 3000, 3700, 4700, 0.0), "r": (480, 1250, 1750, 3300, 4400, 0.15),
    "m": (260, 1050, 2150, 3200, 4300, 1.0),
}
WIDTH = np.array([90.0, 110.0, 160.0, 230.0, 320.0])


def db(x):
    return 10.0 ** (x / 20.0)


def soften(x, seconds, rate=RATE):
    """Rounds the corners of a curve."""
    n = max(int(seconds * rate) | 1, 3)
    w = np.hanning(n + 2)[1:-1]
    return np.convolve(np.pad(x, n // 2, mode="edge"), w / w.sum(), mode="valid")


def moving(points, n, corner=0.012, log=False):
    """A curve through (moment, value) for n samples."""
    if isinstance(points, (int, float)):
        return np.full(n, float(points))
    u, v = np.array([p[0] for p in points], float), np.array([p[1] for p in points], float)
    x = np.interp(np.linspace(0, 1, n), u, np.log(v) if log else v)
    x = soften(x, min(corner, 0.2 * n / RATE))
    return np.exp(x) if log else x


def wander(rng, n, times):
    """Noise that changes its mind about this often a second, around 0, mostly within 1."""
    m = max(int(n / RATE * times) + 4, 6)
    x = rng.standard_normal(m)
    return np.interp(np.arange(n) * (m - 3) / n, np.arange(m), x) * 1.2


def mouths(vowels, n, size):
    """For n moments: the resonances, and how far the lips are shut."""
    if isinstance(vowels, str):
        vowels = [(0, vowels)]
    u = [p[0] for p in vowels]
    x = np.linspace(0, 1, n)
    rows = np.array([VOWELS[p[1]] for p in vowels], float)
    f = np.stack([soften(np.interp(x, u, np.log(rows[:, i])), 0.02, RATE / STEP) for i in range(5)])
    return np.exp(f) / size, soften(np.interp(x, u, rows[:, 5]), 0.02, RATE / STEP)


def through(f, formants, shut, size):
    """What the mouth makes of a tone of f Hz: how loud, and how late. f has one row for each moment."""
    h = np.ones(f.shape, complex)
    for i in range(5):
        c = formants[i][:, None]
        h *= c * c / (c * c - f * f + 1j * f * (WIDTH[i] / size + 0.03 * c))
    # A mouth that is shut keeps nearly everything above its lowest tones inside.
    return h / (1 + shut[:, None] * (f * size / 420.0) ** 2)


def cords(phase, hz, mouth, soft, size, rng):
    """The buzz, already shaped by the mouth: every overtone by itself, so nothing folds back."""
    n = len(phase)
    at = np.arange(0, n + STEP, STEP)
    f0 = np.interp(at, np.arange(n), hz)
    formants, shut = mouth
    most = int(min(16000 / hz.min(), 260))
    k = np.arange(1, most + 1)[None, :]
    f = f0[:, None] * k
    h = through(f, formants, shut, size)
    a = np.abs(h) * k ** (-(soft - 6.0) / 6.02) * np.clip((17000 - f) / 3000, 0, 1)
    late = np.unwrap(np.angle(h), axis=0)
    out = np.zeros(n)
    t = np.arange(n)
    for i in range(most):
        if a[:, i].max() > 1e-4:
            out += np.interp(t, at, a[:, i]) * np.cos((i + 1) * phase + np.interp(t, at, late[:, i]))
    return out


def air(n, mouth, size, rng):
    """Rushing air, shaped by the same mouth."""
    big, hop = 1024, 256
    x = rng.standard_normal(n + 2 * big)
    w = np.hanning(big + 1)[:-1]
    f = np.fft.rfftfreq(big, 1 / RATE)[None, :]
    out = np.zeros(n + 2 * big)
    formants, shut = mouth
    frames = (n + big) // hop
    at = np.clip((np.arange(frames) * hop - big / 2) / STEP, 0, formants.shape[1] - 1)
    ats = np.arange(formants.shape[1])
    form = np.stack([np.interp(at, ats, formants[i]) for i in range(5)])
    h = np.abs(through(np.maximum(f, 20.0).repeat(frames, 0), form, np.interp(at, ats, shut), size))
    # Some of it hisses past the teeth, unless they are shut.
    teeth = 0.06 * np.clip(1 - np.interp(at, ats, shut), 0, 1)[:, None]
    h = np.minimum(h, 12.0) * np.clip(f / 350.0, 0, 1) ** 1.5 + teeth * np.clip(f / 3000.0, 0, 1) * np.clip((15000 - f) / 6000, 0, 1)
    for i in range(frames):
        s = i * hop
        out[s:s + big] += np.fft.irfft(np.fft.rfft(x[s:s + big] * w) * h[i]) * w
    return out[big:big + n]


def even(x):
    return x / (np.sqrt(np.mean(x * x)) + 1e-9)


def hoarse(x, drive):
    """Too much for the throat. Four times as fine on the way, so nothing folds back."""
    n = len(x)
    s = np.fft.rfft(x)
    up = np.fft.irfft(np.concatenate([s, np.zeros(2 * n + 1 - len(s))]), 4 * n) * 4
    up = np.tanh(up * drive + 0.15 * drive) - np.tanh(0.15 * drive)
    return np.fft.irfft(np.fft.rfft(up)[:n // 2 + 1], n) / 4


def call(length, hz, loud, mouth, size=1.0, rough=0.0, breath=0.0, growl=None, soft=9.0, shake=None, drive=1.4, take=0):
    """One sound out of one throat."""
    rng = np.random.default_rng([take, int(length * 1000), int(size * 100)])
    n = int(length * RATE)
    t = np.arange(n) / RATE
    rough, breath = moving(rough, n), moving(breath, n)
    f0 = moving(hz, n, 0.018, True)
    f0 = f0 * np.exp(0.010 * wander(rng, n, 18) + rough * (0.035 * wander(rng, n, 90) + 0.05 * wander(rng, n, 30)))
    if shake:
        f0 = f0 * np.exp(shake[1] * np.sin(2 * np.pi * shake[0] * t + 0.4 * wander(rng, n, 4)) * np.clip(t / (0.35 * length), 0, 1))
    phase = 2 * np.pi * np.cumsum(f0) / RATE
    shape = mouths(mouth, n // STEP + 2, size)
    shape = (shape[0][:, :len(np.arange(0, n + STEP, STEP))], shape[1][:len(np.arange(0, n + STEP, STEP))])
    voice = even(cords(phase, f0, shape, soft, size, rng))
    # Every other swing is weaker, and no two are the same.
    voice *= 1 - 0.62 * rough * (0.5 + 0.5 * np.cos(phase / 2 + 0.7)) + 0.35 * rough * wander(rng, n, min(f0.mean(), 400) * 0.6)
    # The air comes in puffs, one with each swing.
    puffs = 1 + 0.5 * np.clip(rough + 0.4, 0, 1) * np.cos(phase)
    x = voice * np.sqrt(np.clip(1 - 0.75 * breath, 0.05, 1)) + even(air(n, shape, size, rng)) * puffs * (breath * 0.9 + rough * 0.28)
    if growl:
        beat = 2 * np.pi * np.cumsum(growl[0] * np.exp(0.16 * wander(rng, n, 14))) / RATE
        x *= 1 - growl[1] * (0.5 + 0.5 * np.cos(beat)) ** 1.4
    e = moving(loud, n, 0.006)
    x = hoarse(x * 0.42 * e, drive)
    edge = min(int(0.003 * RATE), n // 8)
    x[:edge] *= np.linspace(0, 1, edge)
    x[-4 * edge:] *= np.linspace(1, 0, 4 * edge)
    return x


def click(hz, length=0.018, take=0):
    """A beak that snaps shut, or a tongue."""
    rng = np.random.default_rng([7, take])
    n = int(length * 4 * RATE)
    t = np.arange(n) / RATE
    x = sum(np.sin(2 * np.pi * hz * r * t + rng.uniform(0, 6)) * np.exp(-t / (length * w)) for r, w in ((1, 0.35), (1.62, 0.22), (2.47, 0.14)))
    return (x + rng.standard_normal(n) * np.exp(-t / (length * 0.07)) * 0.8) * 0.4


def together(parts):
    """Several calls one after the other or on top of each other: [(when in seconds, how loud, call), ...]"""
    n = max(int(at * RATE) + len(x) for at, _, x in parts)
    out = np.zeros(n)
    for at, gain, x in parts:
        s = int(at * RATE)
        out[s:s + len(x)] += x * gain
    return out


def outdoors(x, much=0.16, tail=0.22, take=0):
    """A little of the place he is in."""
    rng = np.random.default_rng([11, take])
    n = int(tail * 1.6 * RATE)
    t = np.arange(n) / RATE
    ir = rng.standard_normal(n) * np.exp(-t * 6.9 / tail) * np.clip(t / 0.006, 0, 1)
    f = np.fft.rfftfreq(n, 1 / RATE)
    ir = np.fft.irfft(np.fft.rfft(ir) * np.clip(f / 300, 0, 1) / (1 + (f / 3200) ** 2), n)
    for d, g in ((0.017, 0.5), (0.029, 0.4), (0.043, 0.3)):
        ir[int(d * RATE)] += g * 0.12
    ir /= np.sqrt((ir ** 2).sum())
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    return np.concatenate([x, np.zeros(n)]) + wet * much


def ear(x):
    """How loud it seems: the loudest twentieth of a second, as the ear weighs high and low, in dB."""
    s = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / RATE), 1.0)
    f2 = f * f
    a = 1.2589 * 12194 ** 2 * f2 * f2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    y = np.fft.irfft(s * a, len(x)) ** 2
    n = int(0.05 * RATE)
    y = np.convolve(np.pad(y, n), np.ones(n) / n, mode="valid")
    return 10 * np.log10(y.max() + 1e-12)


def finish(x, level=-15.0):
    """The same loudness for all, nothing below hearing, no tail nobody hears, and never too much for the file."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    # Close to the ear: what lies between 2 and 7 kHz is what gets through the noise of a fight.
    near = 1 + 1.1 * np.clip((f - 900) / 1800, 0, 1) * np.clip((12000 - f) / 5000, 0, 1)
    x = np.fft.irfft(np.fft.rfft(x) * np.clip(f / 55, 0, 1) ** 2 * near, len(x))
    x = x * db(level - ear(x))
    loud = np.nonzero(np.abs(x) > db(-52))[0]
    x = x[:loud[-1] + 1]
    # Only what sticks out of the top is rounded off.
    top = np.abs(x) > 0.7
    x[top] = np.sign(x[top]) * (0.7 + 0.26 * np.tanh((np.abs(x[top]) - 0.7) / 0.26))
    n = min(int(0.02 * RATE), len(x) // 4)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    x[:32] *= np.linspace(0, 1, 32)
    return x
