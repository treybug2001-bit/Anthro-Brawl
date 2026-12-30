"""Keeps the parts of a body out of each other.

Poses are written with numbers for hands and feet, and nobody can see from a number that a fist ends up inside a thigh. So once
all clips of a character are known, every key of every one is looked at with his real shape: points on the skin of his hands,
arms, legs and feet are looked up in a grid of his resting body, moved with the bone each part of it hangs on. Whatever is
inside something is pushed out the shortest way: hands and feet are moved a little, elbows and knees turn aside. The pushes
are spread over the keys around, so a limb glides past the body instead of being kicked out of it.

A hand or a foot that hits stays exactly where the pose has it for as long as it hits, because reach and combos hang on it. Only
its elbow or knee may give way then, and with a sword or a tool in his hands not even that. The hand somebody is held by and hands
on the ledge may give way across the stage, but not along it.

What a pose cannot be saved from this way, a thigh through a thigh for example, has to be written differently."""
import hashlib, importlib, json, math, os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import kdtree
from follow import moves_of
from rig import Rig, pose_bones, settle, hand_size

CELL = 0.0125           # the grid, in tens of game units, as everything here
TOUCH = 0.010           # this deep is only touching: a hand on a knee
CHIN = 0.045            # and this deep a chin may rest on the chest
ROUNDS = 7              # tries for each key
ARM_PARTS, LEG_PARTS = ("hand", "forearm", "upper_arm"), ("foot", "shin", "thigh")
FAR = {"arm": 0.30, "leg": 0.24}    # the most a hand or a foot is moved, in tens of game units
WIDE = {"arm": 75, "leg": 45}       # and an elbow or a knee turned, in degrees
SOFT = 2.2              # how wide the pushes are spread, in frames of the game
YIELD = 4               # frames in which a limb comes back to where it has to be to hit


def part_of(bone):
    """The part of the body a bone belongs to."""
    side = bone[-2:] if bone[-2:] in (".L", ".R") else ""
    b = bone[:-2] if side else bone
    if b in ("palm", "fist", "grip", "gun", "hand"):
        return "hand" + side
    if b in ("upper_arm", "forearm", "thigh", "shin", "foot"):
        return b + side
    if b in ("hips", "spine", "chest", "neck"):
        return b
    if b == "shoulder":
        return "chest"
    if b[:4] in ("wing", "tail", "coat"):
        return b[:4] + side
    if b[:3] in ("bat", "cha", "ham"):
        return "tool"
    return "loose" if b[:5] in ("scarf", "crest") or b[:4] == "band" or b[:3] == "ear" else "head"


class Body:
    """The shape of a character: a grid of what is inside him, and points on his skin."""

    def __init__(self, rig, ob, seed=1):
        self.rig = rig
        n = len(ob.data.vertices)
        co = np.zeros(n * 3)
        ob.data.vertices.foreach_get("co", co)
        self.co = co = co.reshape(-1, 3)
        # Loose locks of fur are soft: they neither push nor are pushed.
        soft = np.zeros(n, bool)
        if "soft" in ob.data.attributes:
            ob.data.attributes["soft"].data.foreach_get("value", soft)
        self.bones = [g.name for g in ob.vertex_groups]
        w, which = np.zeros((n, 4)), np.zeros((n, 4), int)
        for i, q in enumerate(ob.data.vertices):
            for j, (x, g) in enumerate(sorted(((g.weight, g.group) for g in q.groups), reverse=True)[:4]):
                w[i, j], which[i, j] = x, g
        self.w, self.which = w / w.sum(axis=1, keepdims=True), which
        parts = [part_of(b) for b in self.bones]
        self.parts = sorted(set(parts))
        of = np.array([self.parts.index(p) for p in parts])[which[:, 0]]
        of[soft] = -1
        self.main = {p: p for p in ("head", "neck", "chest", "spine", "hips") + tuple(x + s for x in ("upper_arm", "forearm", "thigh", "shin", "foot") for s in (".L", ".R")) if p in self.parts}
        self._fill(ob, of)
        rng = np.random.default_rng(seed)
        out = np.ones(n, bool)
        out[self._solid] = self._outer
        self.points = {}
        self._mains = list(self.main)
        self._main_bone = np.array([self.bones.index(self.main[p]) for p in self._mains])
        self._main_part = np.array([self.parts.index(p) for p in self._mains])
        self._is_leg = np.array([p[:-2] in LEG_PARTS for p in self._mains])
        self._sets = {}
        self._heads = np.stack([rig.head[b] for b in self.bones])
        for p in self.parts:
            at = np.nonzero((of == self.parts.index(p)) & out)[0]
            if p[:4] != "hand":
                if p[:-2] in ("upper_arm", "thigh"):
                    # Right at the shoulder and the hip he is always in himself, and nobody sees it.
                    top, end = rig.head[p], rig.tail[p]
                    at = at[(co[at] - top) @ (end - top) / ((end - top) @ (end - top)) > 0.22]
                self.points[p] = rng.permutation(at)[:110]
                continue
            # A hand has a shape for each thing it does, and only one of them is there at a time. What it holds counts too.
            kinds = [self.bones[b][:-2] for b in which[at, 0]]
            for kind in set(kinds):
                mine = at[[k == kind for k in kinds]]
                far = np.linalg.norm(co[mine] - rig.head[p], axis=1) > 0.24 if kind == "hand" and rig.name in ("Halvard", "Yuzu") else np.zeros(len(mine), bool)
                self.points[p + "/" + kind] = rng.permutation(mine[~far])[:130]
                if far.any():
                    self.points[p + "/held"] = rng.permutation(mine[far])[:70]

    def _fill(self, ob, of):
        """The grid: how deep every place inside him is, whose it is, and the way out."""
        solid = np.nonzero(np.isin(of, [self.parts.index(p) for p in self.main]))[0]
        p, h = self.co[solid], CELL
        lo = p.min(axis=0) - 4 * h
        size = np.ceil((p.max(axis=0) + 4 * h - lo) / h).astype(int)
        shell = np.zeros(size, bool)
        own = np.zeros(len(self.co), bool)
        own[solid] = True
        loops, starts, many = np.zeros(len(ob.data.loops), int), np.zeros(len(ob.data.polygons), int), np.zeros(len(ob.data.polygons), int)
        ob.data.loops.foreach_get("vertex_index", loops)
        ob.data.polygons.foreach_get("loop_start", starts)
        ob.data.polygons.foreach_get("loop_total", many)
        corner = [loops[starts + np.minimum(k, many - 1)] for k in range(4)]
        ok = own[corner[0]]
        for q in [p] + [(self.co[corner[i][ok]] + self.co[corner[j][ok]]) / 2 for i, j in ((0, 1), (1, 2), (2, 3), (0, 2), (1, 3))]:
            shell[tuple(((q - lo) / h).astype(int).T)] = True
        # Poured in from outside, what stays dry is inside.
        outside = np.zeros(size, bool)
        outside[0] = True
        edge = outside.copy()
        while edge.any():
            grown = np.zeros(size, bool)
            grown[1:] |= edge[:-1]
            grown[:-1] |= edge[1:]
            grown[:, 1:] |= edge[:, :-1]
            grown[:, :-1] |= edge[:, 1:]
            grown[:, :, 1:] |= edge[:, :, :-1]
            grown[:, :, :-1] |= edge[:, :, 1:]
            edge = grown & ~shell & ~outside
            outside |= edge
        beside = np.zeros(size, bool)
        for x in (-1, 0, 1):
            for y in (-1, 0, 1):
                for z in (-1, 0, 1):
                    beside |= np.roll(outside, (x, y, z), (0, 1, 2))
        self._solid, self._outer = solid, beside[tuple(((p - lo) / h).astype(int).T)]
        skin = np.nonzero(self._outer)[0][::3]
        near = kdtree.KDTree(len(skin))
        for j, i in enumerate(skin):
            near.insert(p[i], j)
        near.balance()
        self.lo, self.size = lo, size
        self.depth, self.whose, self.way = np.zeros(size, np.float32), np.full(size, -1, np.int16), np.zeros((*size, 3), np.float32)
        for c in np.argwhere(~outside & ~(shell & beside)):
            at = lo + (c + 0.5) * h
            q, j, d = near.find(at)
            c = tuple(c)
            self.depth[c], self.whose[c], self.way[c] = d, of[solid[skin[j]]], (np.array(q) - at) / max(d, 1e-6)

    def moved(self, pose, turns, at, size):
        """What every bone does to the skin in this pose: turns (with its size) and shifts."""
        rig = self.rig
        k = np.ones(len(self.bones))
        for i, b in enumerate(self.bones):
            side, b = b[-2:], b[:-2]
            if b in ("upper_arm", "forearm"):
                k[i] = size["arm" + side]
            elif b in ("hand", "palm", "fist", "grip", "gun"):
                k[i] = 1.0 if side == ".R" and getattr(rig, "armed", False) else hand_size(rig, pose, size, side[1])
            elif b in ("thigh", "shin", "foot"):
                k[i] = size["leg" + side]
        a = np.stack([turns[b] for b in self.bones]) * k[:, None, None]
        return a, np.stack([at[b] for b in self.bones]) - np.einsum("ijk,ik->ij", a, self._heads), k

    def shown(self, pose, side):
        """The shapes this hand has right now."""
        kinds = [k for k in self.points if k.startswith("hand" + side + "/")]
        if not any(k.endswith("/palm") for k in kinds):
            return kinds
        grips = float(pose.get("tool_size") or 0) >= 0.3
        use = "grip" if grips else "fist" if float(pose.get("fist" + side) or 0) >= 0.5 else "palm"
        return [k for k in kinds if k.endswith("/" + use) or k.endswith("/hand") or k.endswith("/gun") and float(pose.get("gun") or 0) >= 0.5]

    def limb(self, limb, side, hands):
        """The points of a whole limb, and what each of them must not be in: (weights, bones, places, which part, forbidden)."""
        key = (limb, side, *hands)
        if key not in self._sets:
            keys = [(0, k) for k in hands] if limb == "arm" else [(0, "foot" + side)]
            names_ = ARM_PARTS if limb == "arm" else LEG_PARTS
            keys += [(i, names_[i] + side) for i in (1, 2)]
            i = np.concatenate([self.points[k] for _, k in keys])
            part = np.concatenate([np.full(len(self.points[k]), n) for n, k in keys])
            no = np.stack([[p in others(limb, names_[n], side) for n in range(3)] for p in self._mains])[:, part]
            self._sets[key] = (self.w[i], self.which[i], self.co[i], part, no)
        return self._sets[key]

    def placed(self, w, which, co, a, t):
        return np.einsum("ij,ijkl,il->ik", w, a[which], co) + np.einsum("ij,ijk->ik", w, t[which])

    def inside(self, q, no, a, t, k):
        """Which of these points are in a part of him that is forbidden to them: (points, how deep, the way out in the world)."""
        turn, size = a[self._main_bone], k[self._main_bone]
        back = np.einsum("pji,pmj->pmi", turn, q[None] - t[self._main_bone][:, None]) / (size * size)[:, None, None]
        c = ((back - self.lo) / CELL).astype(np.int32)
        fine = ((c >= 0) & (c < self.size)).all(axis=2) & no
        p, m = np.nonzero(fine)
        at = tuple(c[p, m].T)
        deep = np.where(self.whose[at] == self._main_part[p], self.depth[at] * size[p], 0)
        hit = deep > TOUCH
        p, m, at = p[hit], m[hit], tuple(x[hit] for x in at)
        return m, deep[hit], np.einsum("mij,mj->mi", turn[p], self.way[at]) / size[p][:, None], p


def others(limb, part, side):
    """What this part of a limb must not go into: everything but what it hangs on."""
    other = ".R" if side == ".L" else ".L"
    trunk = ["head", "neck", "chest", "spine", "hips"]
    legs = [p + s for p in ("thigh", "shin", "foot") for s in (side, other)]
    if limb == "arm":
        return {"hand": trunk + legs + ["upper_arm" + side, "forearm" + other, "upper_arm" + other],
                "forearm": trunk + legs + ["forearm" + other, "upper_arm" + other],
                "upper_arm": ["head", "neck", "spine", "hips"] + legs}[part]
    return {"foot": trunk + ["thigh" + side, "thigh" + other, "shin" + other, "foot" + other],
            "shin": trunk + ["thigh" + other, "shin" + other, "foot" + other],
            "thigh": ["head", "neck", "chest", "thigh" + other, "shin" + other]}[part]


def push(body, pose, moved, limb, side, joints):
    """One step out of everything this limb is in: (move of its end, turn of its elbow or knee), and how deep it was."""
    top, mid, end = joints
    w, which, co, part, no = body.limb(limb, side, body.shown(pose, side) if limb == "arm" else [])
    q = body.placed(w, which, co, *moved[:2])
    m, deep, way, whose = body.inside(q, no, *moved)
    if not len(m):
        return None, 0.0
    q, part = q[m], part[m]
    # A leg gets out of the other one to its own side, and a hand out from between the legs, or two of them would push each other through.
    out_ = moved[0][body.bones.index("hips")][:, 1] * (1 if side == ".L" else -1)
    out_ = out_ / np.linalg.norm(out_)
    legs = body._is_leg[whose]
    aside = np.where(legs, 1.6 if limb == "leg" else 0.7, 0)
    way = way + out_ * aside[:, None]
    way = way / np.linalg.norm(way, axis=1)[:, None]
    axis = end - top
    long = max(np.linalg.norm(axis), 1e-4)
    axis = axis / long
    x = (mid - top) @ axis
    out = (mid - top) - axis * x
    high = np.linalg.norm(out)
    # How the elbow follows: with the hand sideways, out when the hand comes closer, and round when it is turned.
    bent = out / max(high, 1e-6)
    follow = (np.eye(3) - np.outer(axis, axis)) * x / long + np.outer(axis * 0.5 - bent * min(x * 0.5 / max(high, 0.04), 3.0), axis)
    round_ = np.cross(axis, out)
    on_fore = np.clip((q - mid) @ (end - mid) / max((end - mid) @ (end - mid), 1e-6), 0, 1)
    on_upper = np.clip((q - top) @ (mid - top) / max((mid - top) @ (mid - top), 1e-6), 0, 1)
    of_end = np.where(part == 0, 1, np.where(part == 1, on_fore, 0))
    of_mid = np.where(part == 0, 0, np.where(part == 1, 1 - on_fore, on_upper))
    j = np.concatenate([way * of_end[:, None] + (way @ follow) * of_mid[:, None], ((way @ round_) * of_mid)[:, None]], axis=1)
    want = deep - TOUCH * 0.5
    # The deepest points count most: once they are out, so is the rest.
    much = (want / want.max()) ** 2
    much /= much.sum()
    s = (j * much[:, None]).T @ j + np.diag([0.02, 0.02, 0.02, 0.02 * max(high * high, 0.002)])
    return np.linalg.solve(s, (j * much[:, None]).T @ want) * 1.15, float(deep.max())


def sway(body, moved, at):
    """The same for what is not a limb: how far the head has to come up off the chest, and the tail to give way. Degrees: head, tail up, tail aside, 0."""
    out, worst = np.zeros(4), 0.0
    axes = moved[0][body.bones.index("hips")]
    for key, pivot in (("head", "head"), ("tail", "tail1")):
        if key not in body.points or pivot not in at:
            continue
        if key not in body._sets:
            i = body.points[key]
            bad = ("chest",) if key == "head" else ("chest", "spine", "head", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R")
            body._sets[key] = (body.w[i], body.which[i], body.co[i], np.stack([np.full(len(i), p in bad) for p in body._mains]))
        w, which, co, no = body._sets[key]
        q = body.placed(w, which, co, *moved[:2])
        m, deep, way, _ = body.inside(q, no, *moved)
        if key == "head":
            # A chin rests on the chest, and the head should look where the pose says. Only a jaw right inside it counts.
            m, way, deep = m[deep > CHIN], way[deep > CHIN], deep[deep > CHIN] - CHIN
        if not len(m):
            continue
        worst = max(worst, float(deep.max()))
        r, much = q[m] - at[pivot], (deep / deep.max()) ** 2
        turns = [np.array([0.0, 1.0, 0.0])] if key == "head" else [axes[:, 1], axes[:, 2]]
        j = np.stack([np.einsum("mi,mi->m", np.cross(x, r), way) for x in turns], axis=1)
        step = np.linalg.solve((j * much[:, None]).T @ j + np.eye(len(turns)) * 0.004 * much.sum(), (j * much[:, None]).T @ deep)
        step = np.clip(np.degrees(step), -9, 9)
        if key == "head":
            out[0] = min(step[0], 0)
        else:
            out[1:3] = step
    return out, worst


def names(limb, side):
    return ("nudge" + side, "elbow" + side) if limb == "arm" else ("step" + side, "bow" + side)


LIMBS = [(limb, side) for limb in ("arm", "leg") for side in (".L", ".R")]
ROWS = len(LIMBS) + 1       # and one more for the head and the tail


def busy(clip, move, last):
    """Which limbs have to be where the pose puts them, and when: [rows, first frame, last frame, how much elbow or knee may turn, how much they may move across the stage]."""
    move, out = move or {}, []
    across = 1.0 if clip == "pummel" else 0.0       # he cannot miss whom he holds
    for h in move.get("hitboxes") or []:
        at = h.get("at") or ""
        what, side = (at[:-2], at[-2:]) if at[-2:] in (".L", ".R") else (at, "")
        if "active" not in h:
            continue
        if what in ("hand", "claw", "elbow", "toe", "ankle", "knee"):
            out.append(([LIMBS.index(("leg" if what in ("toe", "ankle", "knee") else "arm", side))], *h["active"], 0.5 if what in ("elbow", "knee") else 1.0, across))
        elif what in ("tip", "blade"):
            out.append(([1], *h["active"], 0.0, 0.0))
        elif what and not side and what not in ("chest", "hips", "neck", "skull", "snout", "muzzle"):
            out.append(([0, 1], *h["active"], 0.0, 0.0))
    # Whoever is held hangs on his left hand, and he himself on the ledge with both.
    if clip in ("catch", "hold", "pummel") or clip.startswith("carry"):
        out.append(([0], 0, last, 1.0, 1.0))
    if "throw" in move:
        out.append(([0], 0, move["throw"]["frame"], 1.0, 1.0))
    if clip in ("ledge_catch", "ledge_hang"):
        out.append(([0, 1], 0, last, 1.0, 1.0))
    return out


def may_give(clip, move, n, step):
    """How much of its push each limb may have in each key of a clip, 0 to 1: (keys, rows, 4). None if all may have all of it."""
    held = busy(clip, move, n * step)
    if not held:
        return None
    much = np.ones((n + 1, ROWS, 4))
    for rows, first, last, turn, across in held:
        for i in range(n + 1):
            off = max(first - 1 - i * step, i * step - last - 1, 0) / YIELD
            for r in rows:
                much[i, r] = np.minimum(much[i, r], [min(1, x + off) for x in (0, across, 0, turn)])
    return much


def free(body, pose, start, rounds=ROUNDS, give=1.0):
    """The pushes that bring one pose out of itself: 4 numbers for each limb, and for head and tail. start are those to begin with."""
    rig, now = body.rig, start * give
    best, best_deep = now.copy(), None
    leg_floor = rig.m["ankle"]
    holding = float(pose.get("tool") or 0) > 0.05
    for turn in range(rounds + 1):
        p = {**pose, **pushes(now)}
        turns, at, size = pose_bones(rig, p)
        moved = body.moved(p, turns, at, size)
        steps, total = np.zeros_like(now), 0.0
        for i, (limb, side) in enumerate(LIMBS):
            joints = [at[b + side] for b in (("upper_arm", "forearm", "hand") if limb == "arm" else ("thigh", "shin", "foot"))]
            step, deep = push(body, p, moved, limb, side, joints)
            total += max(0.0, deep - TOUCH)
            if step is None:
                continue
            if limb == "arm" and (holding or side == ".L" and float(pose.get("both") or 0) > 0.05):
                step[:3] = 0        # both hands on something: only the elbow may give way
            if joints[2][2] < leg_floor + 0.03 if limb == "leg" else joints[2][2] < 0.14:
                step[2] = max(step[2], 0)
            far = np.linalg.norm(step[:3])
            step[:3] *= min(1, 0.06 / max(far, 1e-6))
            step[3] = np.clip(math.degrees(step[3]), -14, 14)
            steps[i] = step
        steps[-1], deep = sway(body, moved, at)
        total += max(0.0, deep - TOUCH)
        if best_deep is None or total < best_deep - 1e-4:
            best, best_deep = now.copy(), total
        if total <= 0.002 or turn == rounds:
            break
        now = now + steps * give
        for i, (limb, side) in enumerate(LIMBS):
            far = np.linalg.norm(now[i, :3])
            now[i, :3] *= min(1, FAR[limb] / max(far, 1e-6))
            now[i, 3] = np.clip(now[i, 3], -WIDE[limb], WIDE[limb])
        now[-1] = np.clip(now[-1], (-12, -60, -50, 0), (0, 60, 50, 0))
    return best, best_deep


def pushes(track):
    out = {}
    for i, (limb, side) in enumerate(LIMBS):
        move, turn = names(limb, side)
        out[move], out[turn] = tuple(float(x) for x in track[i, :3]), float(track[i, 3])
    out["nod"], out["sway"] = float(track[-1, 0]), (float(track[-1, 1]), float(track[-1, 2]), 0.0)
    return out


def smooth(track, wide, loop):
    """The same track without corners. wide is in keys."""
    reach = max(1, int(math.ceil(wide * 3)))
    k = np.exp(-0.5 * (np.arange(-reach, reach + 1) / wide) ** 2)
    k /= k.sum()
    n = len(track)
    at = np.arange(-reach, n + reach)
    padded = track[at % (n - 1)] if loop and n > 2 else track[np.clip(at, 0, n - 1)]
    return np.stack([(padded[i:i + 2 * reach + 1] * k[:, None, None]).sum(axis=0) for i in range(n)])


def settled(rig, frames, f, step=2):
    """The poses of a clip, one for each key, resting on the floor where they are meant to."""
    n = max(1, round(frames / step))
    return [{**settle(rig, f(i / n)), "grounded": 0} for i in range(n + 1)]


def keep_apart(body, poses, step=2, loop=False, give=None):
    """The pushes for a whole clip, 4 numbers for each limb and key, or None if he is never in himself. give: see may_give."""
    n = len(poses) - 1
    none = np.zeros((ROWS, 4))
    if give is None:
        give = np.ones((n + 1, ROWS, 4))
    track = np.stack([free(body, p, none, give=g)[0] for p, g in zip(poses, give)])
    if not track.any():
        return None
    ends = track[[0, -1]].copy()
    for wide, rounds in ((1.0, 4), (0.6, 3), (0.35, 0)):
        track = smooth(track, SOFT * wide / step, loop) * give
        if rounds:
            track = np.stack([free(body, p, s, rounds, g)[0] for p, s, g in zip(poses, track, give)])
    if not loop:
        # The first and the last pose are those of other clips too, and there it is always the same push.
        for i in range(n + 1):
            near = max(0.0, 1 - min(i, n - i) * step / 4)
            if near:
                track[i] += (ends[0 if i <= n - i else 1] * give[i] - track[i]) * near
    return track


def saved(module, name, blend):
    """The rig and the shape of a character out of his .blend."""
    bpy.ops.wm.open_mainfile(filepath=blend)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    rig = Rig.saved(arm, name.capitalize(), module.M)
    getattr(module, "equip", lambda r: None)(rig)
    return rig, max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))


def ask_helpers(name, blend, many=3):
    """Works out the pushes for all clips of a character, several Blenders side by side. {clip: pushes}, without those that need none."""
    with tempfile.TemporaryDirectory() as folder:
        outs = [os.path.join(folder, "%d.json" % i) for i in range(many)]
        helpers = [subprocess.Popen([bpy.app.binary_path, "-b", "--factory-startup", "--python", os.path.abspath(__file__), "--", name, blend, str(i), str(many), out],
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace") for i, out in enumerate(outs)]
        tracks = {}
        for h, out in zip(helpers, outs):
            said = h.communicate()[0]
            if not os.path.exists(out):
                raise RuntimeError("clear.py: a helper failed\n" + said[-3000:])
            with open(out) as f:
                tracks.update(json.load(f))
    return {c: np.array(x) for c, x in tracks.items()}


def known(body, poses, work):
    """The pushes as a list. With a folder named in CLEAR_CACHE those of poses that have not changed are kept there."""
    folder, path = os.environ.get("CLEAR_CACHE"), None
    if folder:
        key = hashlib.sha1(poses.encode())
        for x in (body.co, body.w, body.which):
            key.update(x.tobytes())
        for m in ("clear.py", "rig.py"):
            with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), m), "rb") as f:
                key.update(f.read())
        path = os.path.join(folder, key.hexdigest() + ".json")
        if os.path.exists(path):
            with open(path) as f:
                return json.load(f)
    track = work()
    track = None if track is None else track.round(4).tolist()
    if path:
        with open(path, "w") as f:
            json.dump(track, f)
    return track


if __name__ == "__main__":
    name, blend, share, many, out = sys.argv[sys.argv.index("--") + 1:]
    import anims
    rig, ob = saved(importlib.import_module(name), name, blend)
    body, tracks, moves = Body(rig, ob), {}, moves_of(name)
    for i, (clip, (frames, f, *step)) in enumerate(anims.clips(rig.name, rig.m).items()):
        if i % int(many) == int(share):
            step = step[0] if step else 2
            poses = settled(rig, frames, f, step)
            give = may_give(clip, moves.get(clip), len(poses) - 1, step)
            track = known(body, repr(poses) + ("" if give is None else repr(give.tolist())), lambda: keep_apart(body, poses, step, clip in anims.LOOPS, give))
            if track is not None:
                tracks[clip] = track
    with open(out, "w") as f:
        json.dump(tracks, f)
