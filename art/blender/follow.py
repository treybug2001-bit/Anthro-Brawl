"""Follow-through. Attacks are written as poses at exact times, and between two poses that are the same a body would stand frozen.
This adds what a body does by itself: a free arm, the head, the tail and the wings trail behind it and swing on when it stops,
and once the last hit is out, the trunk and the arm that struck run on a little past the pose, come back and breathe.

Whatever hits is left alone for as long as it hits, so reach and timing stay as written, and the head keeps nearly still till then: it is what the others aim at. Every clip begins and ends in its own poses."""
import json, math, os

MOVES = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "moves")
# How a part hangs on the body: swings per second, how soon it stops swinging (1 at once), and the furthest it strays from its pose,
# in the units of the pose: degrees, arm lengths or leg lengths.
LOOSE = {"head": (5.0, 0.55, 11), "tail": (3.0, 0.32, 30), "wing": (4.0, 0.45, 16)}
FREE_HAND = (4.4, 0.45, 0.20)
TRUNK = {"hips": (4.6, 0.48, 9), "spine": (4.0, 0.42, 10), "hip": (4.6, 0.55, 0.055)}
STRIKER = (4.8, 0.55, 0.16)
BREATH = 1.1        # breaths per second in a held finish
SUBSTEPS = 4


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def trail(track, speed, damping, most):
    """How far something on a spring is from the place it should be, for every frame of its track."""
    w, dt = 2 * math.pi * speed, 1 / (60 * SUBSTEPS)
    x, v, out = track[0], 0.0, [0.0]
    for a, b in zip(track, track[1:]):
        for i in range(SUBSTEPS):
            goal = a + (b - a) * (i + 1) / SUBSTEPS
            v += (w * w * (goal - x) - 2 * damping * w * v) * dt
            x += v * dt
        out.append(most * math.tanh((x - b) / most))
    return out


def outside(hand, off, give=0.04):
    """A hand swings away from him or past him, never into him: hardly across to the other side, and hardly closer to the shoulder."""
    off[1] = max(off[1], -give)
    far = math.sqrt(sum(float(x) ** 2 for x in hand))
    if far > 1e-3:
        inward = sum(float(x) * o for x, o in zip(hand, off)) / far
        if inward < -give:
            off = [o - (inward + give) * float(x) / far for x, o in zip(hand, off)]
    return off


def moves_of(name):
    """{clip: what the game knows about the move}."""
    with open(os.path.join(MOVES, name.lower() + ".json"), encoding="utf-8") as f:
        known = json.load(f)
    return {m.get("clip", id): m for id, m in reversed(list(known.items())) if isinstance(m, dict) and "frames" in m}


def through(frames, f, move, armed=False):
    """The pose function of an attack with its follow-through."""
    n = int(round(frames))
    poses = [dict(f(i / n)) for i in range(n + 1)]
    hits = move.get("hitboxes") or []
    holds = "throw" in move or move.get("grab") or any(h.get("grab") for h in hits)
    struck = {h["at"][-1] for h in hits if h.get("at", "")[:-2] in ("hand", "elbow", "shoulder", "claw")}
    if any(p.get("lash") for p in poses):
        struck.add("R")     # a whip leads the hand that swings it
    last = max([h["active"][1] for h in hits] + [move.get("throw", {}).get("frame", 0)])
    if any(p.get("both") or p.get("tool") for p in poses):
        struck |= {"L", "R"}
    if holds:
        struck |= {"L", "R"}
    if not last:
        # Nothing hits: a shot, a leap, a counter. The hands have something to do that this cannot know.
        struck, last = {"L", "R"}, n
    clasped = any("hand.L" in p and max(p["hand.L"][1], p["hand.R"][1]) < -0.1 for p in poses)
    parts = [(k, spec, 0) for k, spec in LOOSE.items()] + [(k, spec, last) for k, spec in TRUNK.items()]
    for side in "LR":
        if armed and side == "R":
            continue  # the sword arm is an arc of its own
        if clasped:
            continue  # one hand in the other, or a clap: they meet where they are told to
        parts.append(("hand." + side, STRIKER, last) if side in struck else ("hand." + side, FREE_HAND, 0))
    over = [ease((n - i) / 6) for i in range(n + 1)]
    after = [ease((i - last) / 4) for i in range(n + 1)]
    for key, spec, start in parts:
        if not all(key in p for p in poses):
            continue
        waves = [trail([float(p[key][c]) for p in poses], *spec) for c in range(3)]
        for i, p in enumerate(poses):
            much = over[i] * (after[i] if start else 0.35 + 0.65 * after[i] if key == "head" else 1)
            off = [w[i] * much for w in waves]
            if key[:5] == "hand.":
                off = outside(p[key], off)
                # A hand near the floor stays off it: down is down for an aimed hand, and ahead of the chest for a man bent over.
                if p.get("aim." + key[-1]):
                    off[2] = max(off[2], 0.0) if p[key][2] < -0.3 else off[2]
                elif float(p["hips"][0]) + float(p["spine"][0]) > 45:
                    off[0] = min(off[0], 0.0)
            elif key == "hip":
                # Bent low already, he comes up again and does not sink through the floor.
                off[2] = max(off[2], -0.055 * ease((float(p["hip"][2]) + 0.55) / 0.35))
            elif key in ("hips", "spine") and p["hip"][2] < -0.3:
                off[0] = min(off[0], 9 * ease((90 - float(p["hips"][0]) - float(p["spine"][0])) / 60))
            p[key] = tuple(float(x) + o for x, o in zip(p[key], off))
    for i, p in enumerate(poses):
        # In and out again, and never deeper than the pose.
        air = (1 - math.cos(2 * math.pi * BREATH * (i - last) / 60)) * over[i] * after[i]
        if air and "spine" in p:
            p["spine"] = (p["spine"][0] - 1.4 * air, p["spine"][1], p["spine"][2])
            p["hip"] = (p["hip"][0], p["hip"][1], p["hip"][2] + 0.010 * air)
    return lambda t: poses[max(0, min(n, int(round(t * n))))]


def alive(name, clips):
    """All clips of a character, the attacks with their follow-through."""
    known = moves_of(name)
    return {c: (spec[0], through(spec[0], spec[1], known[c], name == "Halvard"), *spec[2:]) if c in known else spec for c, spec in clips.items()}
