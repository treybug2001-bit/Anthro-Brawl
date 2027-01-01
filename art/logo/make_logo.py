"""Draws the logo: ANTHRO in steel over BRAWL in gold, with four claws torn through both. Writes to view/logo/:
logo.png as it stands on the title, and for the opening anthro.png and brawl.png, the two words still whole, and claws.png,
only the gashes. All four have the same size and lie exactly on top of each other.
Needs numpy, scipy and Pillow, and the font Impact that comes with Windows:
    python art/logo/make_logo.py"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "view", "logo")
WIDE, HIGH = 1536, 864
## Drawn this much larger and then made smaller, for clean edges.
S = 2
W, H = WIDE * S, HIGH * S
FONT = "C:/Windows/Fonts/impact.ttf"
rng = np.random.default_rng(7)

## Each word: the letters, how tall, where its left end and its baseline are, and how the letters differ: [bigger, turned, up]
ANTHRO = ("ANTHRO", 350, 84, 386, [(1.10, 2.0, 0), (1.0, -1.0, 2), (1.0, 1.0, 6), (1.0, -0.5, 9), (1.02, 1.2, 13), (1.06, -2.0, 14)])
BRAWL = ("BRAWL", 404, 70, 746, [(1.12, 1.5, 0), (1.0, -1.0, 2), (1.02, 1.0, 6), (1.03, -1.0, 9), (1.12, -2.5, 8)])
LEAN = 0.16
GAP = 2
## The side of the letters goes this way, in pixels of the finished picture.
SIDE = (9, 17)
EDGE = 13
OUTLINE = 15


def word_mask(word):
    text, tall, x, base, ways = word
    out = np.zeros((H, W), np.float32)
    at = x * S
    for letter, (big, turn, up) in zip(text, ways):
        font = ImageFont.truetype(FONT, int(tall * big * S))
        box = font.getbbox(letter)
        pad = 60 * S
        tile = Image.new("L", (box[2] - box[0] + 2 * pad, box[3] - box[1] + 2 * pad), 0)
        ImageDraw.Draw(tile).text((pad - box[0], pad - box[1]), letter, 255, font=font)
        # Wider than the font, or they look like a headline.
        tile = tile.resize((int(tile.width * 1.10), tile.height), Image.LANCZOS)
        tall_ = box[3] - box[1]
        low = pad + tall_
        tile = tile.transform((int(tile.width + tile.height * LEAN), tile.height), Image.AFFINE, (1, LEAN, -LEAN * low, 0, 1, 0), Image.BICUBIC)
        tile = tile.rotate(turn, Image.BICUBIC, center=(tile.width / 2, low))
        a = np.asarray(tile, np.float32) / 255.0
        left = int(at - pad * 1.10)
        top = int(base * S - low - up * S)
        y0, x0 = max(top, 0), max(left, 0)
        y1, x1 = min(top + a.shape[0], H), min(left + a.shape[1], W)
        out[y0:y1, x0:x1] = np.maximum(out[y0:y1, x0:x1], a[y0 - top:y1 - top, x0 - left:x1 - left])
        at += (box[2] - box[0]) * 1.10 + GAP * S
    return out


def noise(size, seed):
    """Soft noise, -1 to 1."""
    r = np.random.default_rng(seed).standard_normal((int(H / size) + 3, int(W / size) + 3))
    big = nd.zoom(r, size, order=3)[:H, :W]
    return big / np.abs(big).max()


def claws():
    """How deep inside a gash every spot is, in pixels. Below zero outside."""
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rough = noise(9 * S, 3) * 3.6 * S + noise(26 * S, 4) * 4.5 * S
    out = np.full((H, W), -1e9, np.float32)
    # From the top right to the bottom left, a little bent, like the sweep of a paw: [start, end, half as wide as this, bend]
    for (x0, y0), (x1, y1), wide, bend in [((790, 42), (372, 808), 19, 50), ((948, 8), (536, 846), 27, 58), ((1112, 14), (704, 852), 27, 60), ((1262, 56), (872, 816), 19, 54)]:
        a = np.array([x0, y0], np.float32) * S
        b = np.array([x1, y1], np.float32) * S
        way = b - a
        long = np.hypot(*way)
        way /= long
        side = np.array([-way[1], way[0]])
        t = ((xx - a[0]) * way[0] + (yy - a[1]) * way[1]) / long
        off = (xx - a[0]) * side[0] + (yy - a[1]) * side[1] + bend * S * (1 - (2 * t - 1) ** 2)
        # Thin where it goes in, widest past the middle, and drawn out to a point.
        shape = np.clip(t, 0, 1) ** 0.55 * np.clip(1 - t, 0, 1) ** 0.75 * 1.75
        deep = wide * S * shape - np.abs(off + rough * 0.55) + rough * 0.30 * (shape > 0.1)
        deep = np.where((t <= 0) | (t >= 1), -1e9, deep)
        out = np.maximum(out, deep)
    return out


def scratches():
    """Fine lines in all directions, most of them along the sweep of the claws."""
    sheet = Image.new("L", (W, H), 0)
    pen = ImageDraw.Draw(sheet)
    own = np.random.default_rng(31)
    for n in range(230):
        x, y = own.uniform(0, W), own.uniform(0, H)
        turn = own.normal(2.05, 0.5)
        long = own.uniform(20, 150) * S
        pen.line([(x, y), (x + np.cos(turn) * long, y + np.sin(turn) * long)], int(own.uniform(70, 255)), int(own.integers(1, 2 * S)))
    return nd.gaussian_filter(np.asarray(sheet, np.float32) / 255.0, 0.5 * S)


def smooth(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def over(under, color, alpha):
    """Lays a color with this alpha over a picture with its own alpha."""
    a = alpha[..., None]
    ua = under[..., 3:4]
    oa = a + ua * (1 - a)
    rgb = (np.asarray(color, np.float32) * a + under[..., :3] * ua * (1 - a)) / np.maximum(oa, 1e-6)
    return np.concatenate([rgb, oa], -1)


def draw(words, deep):
    """words: [(mask, colors from top to bottom, colors of the side)]. deep: the gashes, or None for whole letters."""
    pic = np.zeros((H, W, 4), np.float32)
    cut = smooth(deep, -1.0, 1.0) if deep is not None else np.zeros((H, W), np.float32)
    full = np.zeros((H, W), np.float32)
    sides = []
    for mask, _, _ in words:
        side = np.zeros((H, W), np.float32)
        steps = SIDE[1] * S // 2
        for n in range(steps + 1):
            dx, dy = round(SIDE[0] * S * n / steps), round(SIDE[1] * S * n / steps)
            side = np.maximum(side, np.roll(mask, (dy, dx), (0, 1)))
        sides.append(side)
        full = np.maximum(full, side)
    # One dark line around everything, and a thin glow of its own outside of it.
    far = nd.distance_transform_edt(full < 0.5)
    line = smooth(-far, -OUTLINE * S - 1.2, -OUTLINE * S + 1.2)
    pic = over(pic, (0.035, 0.03, 0.075), line)
    grain = noise(3 * S, 11) * 0.5 + noise(1.5 * S, 12) * 0.5
    brushed = nd.gaussian_filter1d(np.random.default_rng(5).standard_normal((H, W)).astype(np.float32), 26 * S, axis=1)
    brushed /= np.abs(brushed).max()
    nicks = np.clip(noise(7 * S, 21) * 0.75 + noise(2.5 * S, 22) * 0.55, 0, 1)
    scratch = scratches()
    yy = np.arange(H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
    for (mask, face, dark), side in zip(words, sides):
        rows = np.where(mask.max(1) > 0.5)[0]
        down = np.clip((yy - rows[0]) / (rows[-1] - rows[0] + SIDE[1] * S), 0, 1)[..., None]
        pic = over(pic, np.asarray(dark[0]) * (1 - down) + np.asarray(dark[1]) * down, side)
        # The face, with an edge that is cut all round and lit from the top left. A gash has edges of its own.
        solid = mask * (1 - cut)
        inside = nd.distance_transform_edt(solid > 0.5)
        height = np.minimum(inside, EDGE * S)
        soft = nd.gaussian_filter(height, 1.6 * S)
        gy, gx = np.gradient(soft)
        light = np.clip(-(gx * -0.50 + gy * -0.86), -1, 1)
        stops = np.asarray([c for _, c in face], np.float32)
        spots = [p for p, _ in face]
        tone = np.stack([np.interp(down[..., 0], spots, stops[:, k]) for k in range(3)], -1)
        # A hard band across the middle, as on polished metal.
        color = tone * (1 + 0.10 * brushed[..., None] + 0.045 * grain[..., None])
        flat = smooth(inside, EDGE * S * 0.9, EDGE * S * 1.1)[..., None]
        edge = np.where(light[..., None] > 0, tone + (1.0 - tone) * light[..., None] * 0.85, tone * (1 + light[..., None] * 0.72))
        color = np.clip(edge * (1 - flat) + color * flat, 0, 1)
        # Worn: nicks along the edges, and scratches across the face.
        nick = smooth(nicks - inside / (34.0 * S), 0.20, 0.34)[..., None]
        color = color * (1 - 0.46 * nick)
        color = color * (1 - 0.34 * scratch[..., None]) + np.roll(scratch, 2 * S, 0)[..., None] * 0.10
        # A fine bright line where the face begins.
        rim = np.exp(-((inside - EDGE * S) / (1.3 * S)) ** 2)[..., None] * np.clip(light + 0.35, 0, 1)[..., None]
        color = np.clip(color + rim * 0.22, 0, 1)
        pic = over(pic, color, solid)
    if deep is not None:
        pic = gashes(pic, deep, np.maximum(full, line), full)
    return pic


def gashes(pic, deep, on, full):
    """What is seen inside: glowing at the torn edge, black at the bottom. Beyond the letters only a hot, thin streak."""
    hot = np.clip(deep / (16.0 * S), 0, 1)
    spots = [0.0, 0.14, 0.34, 0.62, 1.0]
    ramp = np.asarray([[1.0, 0.93, 0.66], [1.0, 0.60, 0.16], [0.86, 0.18, 0.05], [0.30, 0.03, 0.05], [0.05, 0.01, 0.03]], np.float32)
    color = np.stack([np.interp(hot, spots, ramp[:, k]) for k in range(3)], -1)
    pic = over(pic, color, smooth(deep, -1.0, 1.0) * np.clip(on * 1.2, 0, 1))
    beyond = smooth(deep, 1.0, 4.0 * S) * (1 - on)
    pic = over(pic, (1.0, 0.52, 0.14), beyond * 0.95)
    # The heat also lights the letters next to it.
    glow = np.exp(-np.clip(-deep, 0, None) / (7.0 * S)) * (deep < 0) * full * 0.42
    pic[..., :3] = np.clip(pic[..., :3] + np.asarray([1.0, 0.38, 0.06]) * glow[..., None] * 0.55, 0, 1)
    return pic


def chips(pic, deep, full):
    """Splinters that fly off along the gashes."""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pen = ImageDraw.Draw(layer)
    for n in range(54):
        t = rng.random()
        which = rng.integers(0, 4)
        x = (790 + which * 160 - 408 * t - 54 * (1 - (2 * t - 1) ** 2)) + rng.normal(0, 30)
        y = 40 + 790 * t + rng.normal(0, 18)
        r = rng.uniform(4.0, 13.0) * (1.0 if rng.random() < 0.75 else 1.5)
        turn = rng.uniform(0, 6.28)
        points = [(S * (x + np.cos(turn + k) * r * rng.uniform(0.6, 1.25)), S * (y + np.sin(turn + k) * r * rng.uniform(0.5, 1.0))) for k in (0, 1.9, 3.3, 4.8)]
        shade = rng.uniform(0.62, 1.0)
        base = np.array([255, 205, 92]) if y > 400 else np.array([226, 232, 244])
        pen.polygon([(px + 2 * S, py + 3 * S) for px, py in points], (12, 9, 22, 255))
        pen.polygon(points, tuple(int(c * shade) for c in base) + (255,))
    a = np.asarray(layer, np.float32) / 255.0
    return over(pic, a[..., :3], a[..., 3])


def save(pic, name):
    # Colors count as much as they cover, or dark seams appear around everything when it is made smaller.
    flat = pic.copy()
    flat[..., :3] *= flat[..., 3:4]
    small = flat.reshape(HIGH, S, WIDE, S, 4).mean((1, 3))
    small[..., :3] = np.where(small[..., 3:4] > 1e-4, small[..., :3] / np.maximum(small[..., 3:4], 1e-4), 0)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(small, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)


STEEL = [(0.0, (0.99, 1.0, 1.0)), (0.38, (0.88, 0.91, 0.97)), (0.52, (0.66, 0.72, 0.83)), (0.70, (0.73, 0.79, 0.89)), (1.0, (0.90, 0.93, 0.98))]
GOLD = [(0.0, (1.0, 0.95, 0.62)), (0.38, (1.0, 0.81, 0.30)), (0.54, (0.95, 0.60, 0.13)), (0.74, (0.97, 0.66, 0.16)), (1.0, (1.0, 0.82, 0.34))]
top = (word_mask(ANTHRO), STEEL, [(0.34, 0.40, 0.56), (0.13, 0.15, 0.27)])
low = (word_mask(BRAWL), GOLD, [(0.66, 0.26, 0.05), (0.33, 0.09, 0.05)])
deep = claws()
save(draw([top], None), "anthro")
save(draw([low], None), "brawl")
both = draw([top, low], deep)
save(chips(both, deep, None), "logo")
streak = np.zeros((H, W, 4), np.float32)
save(over(streak, (1.0, 1.0, 1.0), smooth(deep, -1.0, 2.0)), "claws")
print("LOGO", WIDE, HIGH)
