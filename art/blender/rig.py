"""Skeleton, skin weights and pose math shared by every character."""
import math
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
import skin
from sculpt import v, rot, ramp

SIDES = (("L", 1), ("R", -1))


class Rig:
    def __init__(self, name, m):
        """m holds the landmark measurements, in tens of game units."""
        self.name, self.m = name, m
        self.head, self.tail, self.parent, self.order, self.up = {}, {}, {}, [], {}
        b = self.bone
        b("root", (0, 0, 0), (0, 0, 0.1), None)
        b("hips", (0, 0, m["hip"]), (0, 0, m["waist"]), "root")
        b("spine", (0, 0, m["waist"]), (0, 0, m["chest"]), "hips")
        b("chest", (0, 0, m["chest"]), (0, 0, m["neck"]), "spine")
        b("neck", (0, 0, m["neck"]), (0.01, 0, m["head"]), "chest")
        b("head", (0.01, 0, m["head"]), (0.01, 0, m["top"]), "neck")
        down = v(0, math.cos(math.radians(45)), -math.sin(math.radians(45)))
        for s, k in SIDES:
            f = v(1, k, 1)
            sh = v(0, m["sh_w"], m["sh_z"])
            el = sh + down * m["upper"]
            wr = el + down * m["fore"]
            b("shoulder." + s, v(0, 0.04, m["sh_z"]) * f, sh * f, "chest")
            b("upper_arm." + s, sh * f, el * f, "shoulder." + s)
            b("forearm." + s, el * f, wr * f, "upper_arm." + s)
            b("hand." + s, wr * f, (wr + down * m["hand"]) * f, "forearm." + s)
            hp = v(0, m["hip_w"], m["hip"] - 0.02)
            kn = v(0.012, m["hip_w"] + 0.005, m["knee"])
            an = v(-0.01, m["hip_w"] + 0.01, m["ankle"])
            b("thigh." + s, hp * f, kn * f, "hips")
            b("shin." + s, kn * f, an * f, "thigh." + s)
            b("foot." + s, an * f, (an + v(m["foot"], 0, -m["ankle"] * 0.6)) * f, "shin." + s)

    def bone(self, name, head, tail, parent):
        self.head[name], self.tail[name] = v(*head), v(*tail)
        self.parent[name] = parent
        self.order.append(name)

    @classmethod
    def saved(cls, ob, name, m):
        """The rig of an already built character, so clips can be redone without sculpting."""
        r = cls.__new__(cls)
        r.name, r.m, r.ob = name, m, ob
        r.head, r.tail, r.parent, r.order, r.up = {}, {}, {}, [], {}
        for b in ob.data.bones:
            r.bone(b.name, b.head_local, b.tail_local, b.parent.name if b.parent else None)
        r.rest = {b.name: np.array(b.matrix_local.to_3x3()) for b in ob.data.bones}
        return r

    def chain(self, names, points, parent):
        for i, n in enumerate(names):
            self.bone(n, points[i], points[i + 1], parent if i == 0 else names[i - 1])

    def stand(self, name, up):
        """Turns a bone about itself so that its Z axis points this way. Call it before build()."""
        self.up[name] = v(*up)

    def dir(self, n):
        d = self.tail[n] - self.head[n]
        return d / np.linalg.norm(d)

    def build(self):
        arm = bpy.data.armatures.new(self.name + "Rig")
        ob = bpy.data.objects.new(self.name + "Rig", arm)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        for n in self.order:
            e = arm.edit_bones.new(n)
            e.head, e.tail = self.head[n], self.tail[n]
            if self.parent[n]:
                e.parent = arm.edit_bones[self.parent[n]]
            if n in self.up:
                e.align_roll(Vector(self.up[n]))
        bpy.ops.object.mode_set(mode="OBJECT")
        self.ob = ob
        self.rest = {b.name: np.array(b.matrix_local.to_3x3()) for b in arm.bones}
        for pb in ob.pose.bones:
            pb.rotation_mode = "QUATERNION"
        return ob

    # --- Skin weights ---

    def along(self, names, widths):
        """Weights that hand over from bone to bone at each joint. widths is the
        half width of each handover, one per joint."""
        def f(p):
            w = {names[0]: np.ones(len(p))}
            for i in range(1, len(names)):
                a, n = self.dir(names[i - 1]), self.dir(names[i])
                # Where the chain doubles back (hips to thigh) the average cancels out,
                # so the handover follows the new bone alone.
                if names[i].startswith("foot."):
                    # A foot points forward, and halfway to it would tie the front of the shin to the foot, nearly up to the knee.
                    n = a * 0.94 + n * 0.34
                    n /= np.linalg.norm(n)
                elif a @ n > 0.3:
                    n = (a + n) / np.linalg.norm(a + n)
                t = ramp((p - self.head[names[i]]) @ n, -widths[i - 1], widths[i - 1])
                carry = w[names[i - 1]]
                w[names[i - 1]] = carry * (1 - t)
                w[names[i]] = carry * t
            return w
        return f

    def attach(self, ob, weights, mat):
        """weights: a bone name for rigid parts, or a function of points."""
        n = len(ob.data.vertices)
        p = np.zeros(n * 3)
        ob.data.vertices.foreach_get("co", p)
        p = p.reshape(-1, 3)
        w = {weights: np.ones(n)} if isinstance(weights, str) else weights(p)
        names = list(w)
        a = np.stack([w[k] for k in names], axis=1)
        if a.shape[1] > 4:
            a[a < np.sort(a, axis=1)[:, -4][:, None]] = 0
        assert np.isfinite(a).all() and (a.sum(axis=1) > 0).all(), "bad weights on " + ob.name
        a /= a.sum(axis=1, keepdims=True)
        a[a < 0.01] = 0
        a /= a.sum(axis=1, keepdims=True)
        for j, k in enumerate(names):
            g = ob.vertex_groups.new(name=k)
            for i in np.nonzero(a[:, j])[0]:
                g.add([int(i)], float(a[i, j]), "REPLACE")
        ob.data.materials.append(mat)
        if "paint" in ob:
            skin.PARTS[ob["paint"]]["grain"] = GRAINS.get(mat.name)
        ob.parent = self.ob
        ob.modifiers.new("Rig", "ARMATURE").object = self.ob
        return ob


def blend(fa, fb, t):
    """Mixes two weight functions. t(points) is the share given to fb."""
    def f(p):
        k = t(p)
        out = {n: w * (1 - k) for n, w in fa(p).items()}
        for n, w in fb(p).items():
            out[n] = out.get(n, 0) + w * k
        return out
    return f


GRAINS = {}


def stuff(name, grain=None, rough=0.92, metal=0.0, glow=None):
    """What a part of a fighter is made of. The game looks it up by name (view/skin.gd), and skin.py paints its grain."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if glow:
        bsdf.inputs["Emission Color"].default_value = (*glow, 1)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    GRAINS[mat.name] = grain
    return mat


def material(name, rough=0.7, metal=0.0, glow=None, coat=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat
    if glow:
        bsdf.inputs["Emission Color"].default_value = (*glow, 1)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    return mat


# --- Posing ------------------------------------------------------------------

def between(a, b):
    """Smallest rotation matrix taking direction a to direction b."""
    q = Vector(a).rotation_difference(Vector(b))
    return np.array(q.to_matrix())


def euler(r):
    """(pitch forward, yaw left, roll right) in degrees to a matrix."""
    return rot(0, 0, r[1]) @ rot(0, r[0], 0) @ rot(r[2], 0, 0)


def half(m):
    q = Matrix(m.tolist()).to_quaternion()
    return np.array(Quaternion().slerp(q, 0.5).to_matrix())


def mix_rot(a, b, t):
    """Rotation part way from a to b."""
    if t <= 0 or t >= 1:
        return b if t >= 1 else a
    return np.array(Matrix(a.tolist()).to_quaternion().slerp(Matrix(b.tolist()).to_quaternion(), t).to_matrix())


def within(x, lo, hi, soft=0.55):
    """x kept between lo and hi. It gives way gradually, so a head slows into its limit instead of hitting it."""
    lim = hi if x >= 0 else -lo
    a, free = abs(x), lim * soft
    if a > free:
        a = free + (lim - free) * math.tanh((a - free) / (lim - free))
    return math.copysign(a, x)


# How far a neck goes, in degrees: turn to a side, look up, look down, tip to a shoulder.
NECK = {"turn": 72, "up": 58, "down": 46, "tip": 26}


def natural_neck(rel):
    """The closest a real neck gets to this turn of the head against the chest. It looks as near to where
    the pose wants it to look as it can."""
    f = rel @ v(1, 0, 0)
    turn, up = math.degrees(math.atan2(f[1], f[0])), math.degrees(math.asin(max(-1.0, min(1.0, f[2]))))
    level = rot(0, 0, turn) @ rot(0, -up, 0)
    tip = level.T @ rel
    tip = math.degrees(math.atan2(tip[2, 1], tip[1, 1]))
    turn, up, tip = within(turn, -NECK["turn"], NECK["turn"]), within(up, -NECK["down"], NECK["up"]), within(tip, -NECK["tip"], NECK["tip"])
    return rot(0, 0, turn) @ rot(0, -up, 0) @ rot(tip, 0, 0)


def solve_joint(a, target, l1, l2, pole):
    d = target - a
    dist = np.linalg.norm(d)
    reach = min(max(dist, 0.05), (l1 + l2) * 0.998)
    d = d / max(dist, 1e-6)
    x = (l1 * l1 - l2 * l2 + reach * reach) / (2 * reach)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    p = pole - d * (pole @ d)
    p /= max(np.linalg.norm(p), 1e-6)
    return a + d * x + p * h, a + d * reach


def nudged(top, target, pole, move, turn):
    """A limb with the pushes from clear.py: its end moved, and its elbow or knee turned round the line from top to end."""
    if any(move):
        target = target + v(*move)
    if turn:
        d = target - top
        d = d / max(np.linalg.norm(d), 1e-6)
        pole = turn_about(d, turn) @ (pole - d * (pole @ d))
    return target, pole


def roll_to(d, along, thumb):
    """Rolls a hand around its own length until the thumb (forward at rest) points toward thumb."""
    much = min(1.0, float(np.linalg.norm(thumb)) * 1.6)
    if much < 0.01:
        return d
    axis = d @ along
    flat = lambda p: p - axis * (axis @ p)
    a, b = flat(d @ v(1, 0, 0)), flat(thumb)
    if min(np.linalg.norm(a), np.linalg.norm(b)) < 1e-4:
        return d
    angle = math.atan2(axis @ np.cross(a, b), a @ b)
    return np.array(Matrix.Rotation(angle * much, 3, Vector(axis.tolist()))) @ d


def knee_turn(d, thigh, shin):
    """How far a thigh has to turn round its own length, in degrees, to have its kneecap in front of the bend.
    A straight leg has no bend and turns nothing."""
    t, s = thigh / np.linalg.norm(thigh), shin / np.linalg.norm(shin)
    front, bend = d @ v(1, 0, 0), t * (s @ t) - s
    front = front - t * (front @ t)
    much = float(np.linalg.norm(bend))
    if much < 1e-4 or np.linalg.norm(front) < 1e-4:
        return 0.0
    angle = math.degrees(math.atan2(t @ np.cross(front, bend), front @ bend))
    share = ease(min(1.0, much / 0.45)) * ease(min(1.0, max(0.0, (170 - abs(angle)) / 60)))
    return max(-80.0, min(80.0, angle)) * share


def ankle_turn(foot, thigh, shin, most=35):
    """How far a foot has to turn round the shin, in degrees, to point where the bent knee above it points, give or take what an ankle can do."""
    t, s = thigh / np.linalg.norm(thigh), shin / np.linalg.norm(shin)
    knee, flat = t - s * (t @ s), foot - s * (foot @ s)
    bend, seen = float(np.linalg.norm(knee)), float(np.linalg.norm(flat))
    if bend < 1e-3 or seen < 1e-3:
        return 0.0
    angle = math.degrees(math.atan2(s @ np.cross(flat, knee), flat @ knee))
    share = ease(min(1.0, bend / 0.45)) * ease(min(1.0, seen / 0.5)) * ease(min(1.0, (180 - abs(angle)) / 30))
    return (angle - within(angle, -most, most)) * share


def untangle(rig, s, leg, least=0.06):
    """Keeps his legs from crossing when his hips turn away from the line his feet are on: (how far the hips turn, how far each foot moves out).
    On the floor the hips turn less, in the air, or facing backward, the feet change sides."""
    turn = s["hips"][1]
    if s.get("feet_follow") or s.get("feet_turn"):
        return turn, 0.0
    l, r = s["foot.L"], s["foot.R"]
    ahead, wide = (l[0] - r[0]) * leg, rig.head["foot.L"][1] - rig.head["foot.R"][1] + (l[1] + r[1]) * leg
    span, lead = math.hypot(ahead, wide), math.degrees(math.atan2(ahead, wide))
    now = (turn + lead + 180) % 360 - 180
    free = math.degrees(math.acos(min(1.0, least / max(span, 1e-6))))
    floor = 1 - ease(min(1.0, max(0.0, min(l[2], r[2]) - 0.10) / 0.25))
    upright = ease(min(1.0, max(0.0, math.cos(math.radians(s["hips"][0] + s["tilt"])) - 0.3) / 0.4))
    over = now - within(now, -free, free, 0.85)
    room = max(0.0, 64 - abs(s["spine"][1])) if over * s["spine"][1] >= 0 else 64.0
    much = floor * upright * ease(min(1.0, max(0.0, 150 - abs(now)) / 40))
    given = max(-room, min(room, over)) * much
    left = least - span * math.cos(math.radians(now - given))
    return turn - given, max(0.0, left) / 2 * (1 - floor) * upright


STAND = {
    "hip": (0, 0, 0),               # forward, left, up from rest
    "hips": (0, 0, 0), "spine": (0, 0, 0), "head": (0, 0, 0),
    "hand.L": (0.12, 0.35, -0.86), "hand.R": (0.12, 0.35, -0.86),  # chest frame, in arm lengths; y is outward
    "pole.L": (-0.7, 0.6, 0.0), "pole.R": (-0.7, 0.6, 0.0),
    "wrist.L": (0, 0, 0), "wrist.R": (0, 0, 0),
    "point.L": (0, 0, 0), "point.R": (0, 0, 0),  # bends the wrist until the fingers point this way in the world: forward, outward, up. Shorter than 1 bends it less
    "thumb.L": (0, 0, 0), "thumb.R": (0, 0, 0),  # rolls the hand until the thumb points this way: forward, outward, up
    "foot.L": (0, 0, 0), "foot.R": (0, 0, 0),  # ankle: forward, outward, up from rest, in leg lengths
    "toe.L": 0, "toe.R": 0,         # degrees, positive points the toe down
    "turn.L": 0, "turn.R": 0,       # degrees, turns the foot outward. A foot belongs under its knee: a knee that points out wants its toes out too
    "knee.L": (1, 0.15, 0), "knee.R": (1, 0.15, 0),
    "arm.L": 1, "arm.R": 1, "leg.L": 1, "leg.R": 1,  # cartoon stretch: the whole limb grows
    "tail": (0, 0, 0), "wing": (0, 0, 0),
    "big.L": 1, "big.R": 1,         # the size of an open hand. Only for a character with tools, whose hands have a size of their own
    "fist.L": 0, "fist.R": 0, "gun": 0,  # for a character with more than one hand shape: 1 is clenched. gun 1 puts the pistol in the right hand
    "neck_limit": 0,                # 1 keeps the head, which is posed in the world, within what the neck can do
    "tilt": 0,                      # leans the whole body forward in the world, after hips has turned it
    # A swing of the right arm: a true arc from the shoulder. swing 1 takes the arm over from hand.R.
    # swing_at is the place on the arc: 0 straight ahead, 90 at the top, 180 behind, -90 at the bottom.
    # swing_roll tips the arc onto its right side: 0 upright, 45 from upper right to lower left, 90 level, 135 from lower right to upper left.
    # swing_bank lowers the near side of the whole circle. swing_pitch lowers its front. swing_yaw turns it left, like hips. swing_follow 1 lets it turn and tilt with the body, by swing_tilt of the tilt.
    # swing_twist rolls the fist round the arm, so that a backhand cut leads with the other edge: 0 thumb toward 90, 180 knuckles toward 90.
    "both": 0, "both_at": -0.06,    # 1 puts the left hand on the sword too, this far up from the right one, in tens of game units. That arm stretches as it must
    "swing": 0, "swing_at": 0, "swing_roll": 0, "swing_pitch": 0, "swing_yaw": 0, "swing_follow": 1, "swing_reach": 1, "swing_bank": 0, "swing_tilt": 1, "swing_twist": 0,
    # Something held in both fists (props.py). It leads, and the arms follow it: tool 1 takes both of them over. tool_is is its place in rig.tools, tool_size 1 shows it.
    # Hands and tool each have their place on a circle round the shoulders, in degrees: 0 down, 90 ahead, 180 up, 270 behind. tool_on is where the hands are,
    # tool_reach arm lengths away, and tool_point is where it points. tool_lean tips the circle until 0 points out to his right: 90 is flat. tool_yaw turns it left,
    # and with tool_follow it turns with his hips. tool_roll rolls it round its own length. tool_off moves the hands: forward, left, up.
    # Written by clear.py, not by hand: small pushes that keep a limb out of the rest of him. nudge and step move the hand and the foot in the world,
    # in tens of game units, elbow and bow turn the elbow and the knee round the limb, in degrees.
    "nudge.L": (0, 0, 0), "nudge.R": (0, 0, 0), "elbow.L": 0, "elbow.R": 0, "step.L": (0, 0, 0), "step.R": (0, 0, 0), "bow.L": 0, "bow.R": 0,
    "nod": 0, "sway": (0, 0, 0),    # and the same for the chin on the chest, and for the tail, in degrees
    # The thong of a whip, for a character with rig.rope: three places it runs through, in the world from his feet: forward, left, up, in tens of game units.
    # With lash 0 it hangs loose from his hand, and the game lets it swing. With 1 it is where it says here.
    "lash": 0, "lash1": (0, 0, 0), "lash2": (0, 0, 0), "lash3": (0, 0, 0),
    "tool": 0, "tool_is": 0, "tool_size": 0, "tool_on": 90, "tool_point": 90, "tool_reach": 1, "tool_lean": 0, "tool_yaw": 0, "tool_follow": 0, "tool_roll": 0, "tool_off": (0, 0, 0),
}


def swing_frame(s):
    """The arc of a swing: which way its 0 and its 90 point, in the world."""
    follow, tip = float(s["swing_follow"]), math.radians(s["swing_roll"])
    f = rot(s["swing_bank"], 0, 0) @ rot(0, s["tilt"] * follow * s["swing_tilt"], 0) @ rot(0, 0, s["hips"][1] * follow + s["swing_yaw"]) @ rot(0, s["swing_pitch"], 0)
    return f @ v(1, 0, 0), f @ v(0, -math.sin(tip), math.cos(tip))


def turn_about(axis, degrees):
    return np.array(Matrix.Rotation(math.radians(degrees), 3, Vector(np.asarray(axis).tolist())))


def twist_of(r, axis):
    """How far this rotation turns about the axis, in degrees."""
    q = Matrix(r.tolist()).to_quaternion()
    return math.degrees(2 * math.atan2(q.x * axis[0] + q.y * axis[1] + q.z * axis[2], q.w))


def tool_frame(rig, s, shoulders):
    """Where the middle of a tool's grip is, its axes (along it, across it, the way it strikes), and which way 90 degrees more is."""
    arm, tip = rig.m["upper"] + rig.m["fore"], math.radians(s["tool_lean"])
    f = rot(0, 0, s["hips"][1] * s["tool_follow"] + s["tool_yaw"])
    down, ahead = f @ v(0, -math.sin(tip), -math.cos(tip)), f @ v(1, 0, 0)
    way = lambda d: down * math.cos(math.radians(d)) + ahead * math.sin(math.radians(d))
    along, strikes = way(s["tool_point"]), way(s["tool_point"] + 90)
    r = turn_about(along, s["tool_roll"])
    return shoulders + way(s["tool_on"]) * s["tool_reach"] * arm + f @ v(*s["tool_off"]) * arm, np.stack([along, r @ np.cross(strikes, along), r @ strikes], axis=1), strikes


def close_round(rig, side, tool, on, middle, fore, shoulder, pole, size):
    """An arm whose fist holds the tool at its place. The wrist stays as straight as it can, and the arm grows if it has to.
    Returns the target of the wrist, the turn of the hand, and the size of the arm."""
    m, H, arm = rig.m, rig.head, rig.m["upper"] + rig.m["fore"]
    grip, h, x, n = rig.grip[side]
    at = middle + tool[:, 0] * fore[0] + tool[:, 1] * fore[1]
    along, handed = tool[:, 0], np.sign(n @ np.cross(h, x))
    wrist, size = at, float(size)
    for _ in range(6):
        size_now = max(size, min(1.75, float(np.linalg.norm(wrist - shoulder)) / arm * 1.01))
        elbow, end = solve_joint(shoulder, wrist, m["upper"] * size_now, m["fore"] * size_now, pole)
        f = (end - elbow) / np.linalg.norm(end - elbow)
        # The knuckles face where the forearm points. In line with it they face down from the thumb, as in any fist round a handle.
        f = f - on * 0.22
        f = f - along * (along @ f)
        f = f / np.linalg.norm(f)
        turn = np.stack([along, f, handed * np.cross(along, f)], axis=1) @ np.stack([h, x, n], axis=1).T
        wrist = at - turn @ (grip - H["hand." + side])
    return wrist, turn, size_now


def held(rig, pose):
    """How far the hands are shut round a tool, 0 to 1. Such hands do not grow with their arms, or they would let go."""
    return min(1.0, max(0.0, float(pose.get("tool") or 0))) if getattr(rig, "tools", None) else 0.0


def hand_size(rig, pose, size, side):
    """The size of a hand in the world, whatever its arm does."""
    grown = size["arm." + side] * float(pose.get("big." + side) or 1) if getattr(rig, "tools", None) else size["arm." + side]
    return 1 + (grown - 1) * (1 - held(rig, pose))


def pose_bones(rig, pose):
    """Returns {bone: rotation delta}, {bone: position} and {limb: size}."""
    s = dict(STAND)
    s.update(pose)
    H, T, m = rig.head, rig.tail, rig.m
    leg = m["hip"] - m["ankle"]
    arm = m["upper"] + m["fore"]
    size = {limb + "." + side: float(s[limb + "." + side]) for limb in ("arm", "leg") for side in "LR"}
    D, P = {"root": np.eye(3)}, {"root": H["root"]}
    P["hips"] = H["hips"] + v(*s["hip"]) * leg
    turn, apart = untangle(rig, s, leg)
    D["hips"] = rot(0, s["tilt"], 0) @ euler((s["hips"][0], turn, s["hips"][2]))

    def fk(n, d=None):
        q = rig.parent[n]
        P[n] = P[q] + D[q] @ (H[n] - H[q])
        D[n] = D[q] if d is None else d

    # What the hips do not turn, the back does: the chest ends up where the pose wants it.
    bend = half(D["hips"].T @ rot(0, s["tilt"], 0) @ euler(s["hips"]) @ euler(s["spine"])) if turn != s["hips"][1] else half(euler(s["spine"]))
    fk("spine")
    D["spine"] = D["hips"] @ bend
    fk("chest")
    D["chest"] = D["spine"] @ bend
    fk("neck")
    look = euler((s["head"][0] + s["nod"], s["head"][1], s["head"][2]))
    look = mix_rot(look, D["chest"] @ look, float(s.get("head_follows") or 0))
    if s["neck_limit"]:
        rel = D["chest"].T @ look
        look = D["chest"] @ mix_rot(rel, natural_neck(rel), float(s["neck_limit"]))
    D["neck"] = D["chest"] @ half(D["chest"].T @ look)
    fk("head", look)
    ahead, top = swing_frame(s)
    grasp = held(rig, s)
    if grasp:
        middle, tool, on = tool_frame(rig, s, P["chest"] + D["chest"] @ ((H["upper_arm.L"] + H["upper_arm.R"]) / 2 - H["chest"]))
        fists = rig.tools[int(round(s["tool_is"]))][1]
    # A left hand that joins in has to know where the sword is.
    for side, k in SIDES if not s["both"] else SIDES[::-1]:
        f = v(1, k, 1)
        fk("shoulder." + side)
        up, fo, ha = "upper_arm." + side, "forearm." + side, "hand." + side
        # Raising the arm lifts the shoulder with it.
        goal = v(*s["hand." + side])
        swung = float(s["swing"]) if side == "R" else 0.0
        at = math.radians(s["swing_at"])
        arc = (ahead * math.cos(at) + top * math.sin(at)) * s["swing_reach"]
        lift = max(0.0, goal[2] * (1 - swung) + arc[2] * swung + 0.2) * 22
        if grasp:
            lift += (max(0.0, min(1.2, (middle - P["shoulder." + side])[2] / arm) + 0.2) * 22 - lift) * grasp
        D["shoulder." + side] = D["chest"] @ rot(lift * k, 0, 0)
        P[up] = P["shoulder." + side] + D["shoulder." + side] @ (H[up] - H["shoulder." + side])
        # A punch aims at the world, whichever way the chest has turned.
        aim = float(s.get("aim." + side) or 0)
        there = (1 - aim) * (D["chest"] @ (goal * f)) + aim * (goal * f)
        target = P[up] + ((1 - swung) * there + swung * arc) * arm * size["arm." + side]
        if side == "L" and s["both"]:
            low, high = rig.extra["blade"][1], rig.extra["tip"][1]
            blade = (high - low) / np.linalg.norm(high - low)
            hilt = P["hand.R"] + D["hand.R"] @ (rig.hold - H["hand.R"] + blade * float(s["both_at"]))
            reach = hilt - P[up]
            hilt = hilt - reach / np.linalg.norm(reach) * 0.5 * m["hand"]
            target = target + (hilt - target) * float(s["both"])
            size["arm.L"] = max(size["arm.L"], min(1.6, float(np.linalg.norm(target - P[up])) / arm * 1.01))
        pole = D["chest"] @ (v(*s["pole." + side]) * f)
        if grasp:
            wrist, shut, grown = close_round(rig, side, tool, on, middle, fists[0 if side == "R" else 1], P[up], pole, s["arm." + side])
            target = target + (wrist - target) * grasp
            size["arm." + side] += (grown - size["arm." + side]) * grasp
        target, pole = nudged(P[up], target, pole, s["nudge." + side], s["elbow." + side])
        mid, end = solve_joint(P[up], target, m["upper"] * size["arm." + side], m["fore"] * size["arm." + side], pole)
        D[up] = between(D["chest"] @ rig.dir(up), mid - P[up]) @ D["chest"]
        P[fo] = mid
        D[fo] = between(D[up] @ rig.dir(fo), end - mid) @ D[up]
        P[ha] = end
        if side == "R" and getattr(rig, "armed", False):
            # The wrist of a sword hand never bends. The fist only rolls, so that the blade stays in the plane of the swing.
            D[ha] = roll_to(D[fo], rig.dir(ha), np.cross(np.cross(ahead, top), D[fo] @ rig.dir(ha)))
            if s["swing_twist"]:
                D[ha] = np.array(Matrix.Rotation(math.radians(s["swing_twist"]), 3, Vector((D[ha] @ rig.dir(ha)).tolist()))) @ D[ha]
        else:
            w = s["wrist." + side]
            D[ha] = D[fo] @ (rot(w[2] * k, w[0], w[1] * k))
            point = v(*s["point." + side]) * f
            much = min(1.0, float(np.linalg.norm(point)))
            if much > 0.01:
                D[ha] = mix_rot(D[ha], between(D[ha] @ rig.dir(ha), point / np.linalg.norm(point)) @ D[ha], much)
            D[ha] = roll_to(D[ha], rig.dir(ha), v(*s["thumb." + side]) * f)
            if grasp:
                D[ha] = mix_rot(D[ha], shut, grasp)
                # The forearm turns half the way with the hand, as its two bones do.
                D[fo] = D[fo] @ turn_about(rig.dir(fo), twist_of(D[fo].T @ D[ha], rig.dir(fo)) * 0.5 * grasp)
        th, sh, ft = "thigh." + side, "shin." + side, "foot." + side
        P[th] = P["hips"] + D["hips"] @ (H[th] - H["hips"])
        off = v(*s["foot." + side]) * f * leg
        # Feet are placed on the ground, or carried by the hips, or somewhere between.
        carried = float(s.get("carry." + side, s.get("feet_follow")) or 0)
        yaw = mix_rot(rot(0, 0, turn), D["hips"], carried)
        standing = H[ft] + off + rot(0, 0, turn) @ v(0, k * apart, 0)
        if s.get("feet_turn"):
            # He steps round with his hips and his soles stay on the floor, however far he leans.
            about = v(1, 1, 0) * P["hips"]
            turned = (s["hips"][1] + 180) % 360 - 180
            standing = about + rot(0, 0, turned * s["feet_turn"]) @ (standing - v(1, 1, 0) * H["hips"])
        target = (1 - carried) * standing + carried * (P["hips"] + D["hips"] @ (H[ft] - H["hips"] + off))
        l1 = np.linalg.norm(H[sh] - H[th]) * size["leg." + side]
        l2 = np.linalg.norm(H[ft] - H[sh]) * size["leg." + side]
        target, pole = nudged(P[th], target, yaw @ (v(*s["knee." + side]) * f), s["step." + side], s["bow." + side])
        mid, end = solve_joint(P[th], target, l1, l2, pole)
        D[th] = between(yaw @ rig.dir(th), mid - P[th]) @ yaw
        out = knee_turn(D[th], mid - P[th], end - mid)
        D[th] = turn_about((mid - P[th]) / l1, out) @ D[th]
        P[sh] = mid
        D[sh] = between(D[th] @ rig.dir(sh), end - mid) @ D[th]
        # The shin takes a share of the way back to the foot, and the toes turn out a little under the knee.
        D[sh] = turn_about((end - mid) / l2, -out * 0.25) @ D[sh]
        P[ft] = end
        D[ft] = rot(0, 0, out * 0.35 * abs(end[2] - mid[2]) / l2 + s["turn." + side] * f[1]) @ yaw @ rot(0, s["toe." + side], 0)
        # What an ankle cannot do is taken away again. A foot on the floor turns on its sole, one in the air turns with the shin.
        over = ankle_turn(D[ft] @ v(1, 0, 0), mid - P[th], end - mid)
        if over:
            sole = max(0.0, 1 - carried - max(0.0, end[2] - H[ft][2]) / (0.25 * leg)) * max(0.0, 1 - abs(s["toe." + side]) / 60)
            D[ft] = mix_rot(turn_about((end - mid) / l2, over) @ D[ft], rot(0, 0, over * (end - mid)[2] / l2) @ D[ft], sole)
    for name, places in getattr(rig, "tools", None) or ():
        # Every tool sits in the right fist, the one in use the way it was asked to point.
        P[name] = P["hand.R"] + D["hand.R"] @ (H[name] - H["hand.R"]) * hand_size(rig, s, size, "R")
        D[name] = mix_rot(D["hand.R"], tool @ rig.tool_rest.T, grasp) if grasp else D["hand.R"]
    for n in rig.order:
        if n in D:
            continue
        fk(n)
        for key in ("tail", "wing"):
            if n.startswith(key):
                k = -1 if n.endswith(".R") else 1
                p, y, r = s[key]
                if key == "tail":
                    p, y = p + s["sway"][0], y + s["sway"][1]
                if key == "wing":
                    # One opening amount: mostly back and up, where the side camera sees it.
                    share = 0.25 if n.startswith("wing1") else 1.5
                    p, r = p + r * share, r * share * 0.55
                D[n] = D[n] @ rot(r * k, p, y * k)
    return D, P, size


def key_pose(rig, frame, pose):
    D, P, size = pose_bones(rig, pose)
    for n in rig.order:
        pb = rig.ob.pose.bones[n]
        R, q = rig.rest[n], rig.parent[n]
        Dq = D[q] if q else np.eye(3)
        local = R.T @ Dq.T @ D[n] @ R
        quat = Matrix(local.tolist()).to_quaternion()
        old = rig.last.get(n)
        if old is not None and old.dot(quat) < 0:
            quat.negate()
        rig.last[n] = quat
        pb.rotation_quaternion = quat
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if n[:-2] in ("upper_arm", "thigh"):
            pb.scale = [size[("arm" if n[0] == "u" else "leg") + n[-2:]]] * 3
            pb.keyframe_insert("scale", frame=frame)
        if n == "hand.R" and getattr(rig, "armed", False):
            # The arm may stretch, but the sword and the hand that holds it never change size.
            pb.scale = [1 / size["arm.R"]] * 3
            pb.keyframe_insert("scale", frame=frame)
        tools = [q for q, _ in getattr(rig, "tools", None) or ()]
        if tools and n[:-2] == "hand":
            pb.scale = [hand_size(rig, pose, size, n[-1]) / size["arm" + n[-2:]]] * 3
            pb.keyframe_insert("scale", frame=frame)
        shown = float(pose.get("tool_size") or 0) if tools else 0.0
        if n in tools:
            pb.scale = [max(0.001, shown if tools.index(n) == int(round(pose.get("tool_is") or 0)) else 0.0)] * 3
            pb.keyframe_insert("scale", frame=frame)
        elif n[:-2] in ("palm", "fist", "gun", "grip"):
            # Shapes that swap places: the one in use is full size, the others are too small to see.
            much = float(pose.get("gun" if n[:3] == "gun" else "fist" + n[-2:]) or 0)
            use = shown >= 0.3 if n[:4] == "grip" else ((much >= 0.5) != (n[0] == "p")) and not (shown >= 0.3 and n[:3] != "gun")
            pb.scale = [1.0 if use else 0.001] * 3
            pb.keyframe_insert("scale", frame=frame)
        if n == "hips":
            pb.location = Vector(R.T @ (P["hips"] - rig.head["hips"]))
            pb.keyframe_insert("location", frame=frame)


def ease(t):
    return t * t * (3 - 2 * t)


def tween(a, b, t):
    out = {}
    for k in set(a) | set(b):
        x, y = a.get(k, STAND.get(k)), b.get(k, STAND.get(k))
        if isinstance(x, (tuple, list)):
            out[k] = tuple(p + (q - p) * t for p, q in zip(x, y))
        else:
            x, y = float(x or 0), float(y or 0)
            out[k] = x + (y - x) * t
    return out


def keys(*steps):
    """Turns [(time 0..1, pose), ...] into a pose function with eased moves."""
    def f(t):
        if t <= steps[0][0]:
            return steps[0][1]
        for (t0, a), (t1, b) in zip(steps, steps[1:]):
            if t <= t1:
                return tween(a, b, ease((t - t0) / (t1 - t0)))
        return steps[-1][1]
    return f


def flow(*steps):
    """Like keys(), but a move that carries on through a pose keeps its speed there. It only
    slows down where a part turns back, so a wind-up is felt and a cut is one motion.
    Monotone cubics, one per number: nothing overshoots the poses."""
    times = [float(t) for t, _ in steps]
    names = sorted(set().union(*[p for _, p in steps]))
    tracks = {}
    for k in names:
        vals = [p.get(k, STAND.get(k)) for _, p in steps]
        wide = any(isinstance(x, (tuple, list)) for x in vals)
        y = np.array([[float(c or 0) for c in x] if wide else [float(x or 0)] for x in vals])
        h = np.diff(times)[:, None]
        d = np.diff(y, axis=0) / h
        m = np.zeros_like(y)
        for i in range(1, len(steps) - 1):
            a, b = d[i - 1], d[i]
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            on = a * b > 1e-12
            m[i][on] = ((w1 + w2) / (w1 / np.where(on, a, 1) + w2 / np.where(on, b, 1)))[on]
        tracks[k] = (wide, y, m)

    def f(t):
        t = min(max(t, times[0]), times[-1])
        i = max(0, min(len(times) - 2, next((j for j in range(len(times) - 1) if t <= times[j + 1]), len(times) - 2)))
        h = times[i + 1] - times[i]
        u = (t - times[i]) / h
        out = {}
        for k, (wide, y, m) in tracks.items():
            x = (y[i] * (1 + 2 * u) * (1 - u) ** 2 + m[i] * h * u * (1 - u) ** 2
                 + y[i + 1] * u * u * (3 - 2 * u) + m[i + 1] * h * u * u * (u - 1))
            out[k] = tuple(float(c) for c in x) if wide else float(x[0])
        return out
    return f


# The game turns the model this far toward the camera. Sideways reach shrinks to match.
TOWARD_CAMERA = math.cos(math.radians(27))
POINTS = ["skull", "snout", "neck", "chest", "hips"] + [p + s for s in (".L", ".R") for p in ("shoulder", "elbow", "hand", "hip", "knee", "ankle", "toe")]


def point_names(rig):
    """The shared points, and any extra ones on what the character carries."""
    rope = list(getattr(rig, "rope", ()))
    return POINTS + list(getattr(rig, "extra", {})) + rope + ["deep" + n[-1] for n in rope]


def pose_points(rig, pose):
    """Where each body point is, in game units from the feet: forward, up. The
    simulation hangs hurtboxes and hitboxes on these."""
    D, P, size = pose_bones(rig, pose)
    at = lambda bone, rest, k=1: P[bone] + D[bone] @ (rest - rig.head[bone]) * k
    if getattr(rig, "tools", None):
        size = {**size, **{"arm." + side: hand_size(rig, pose, size, side) for side in "LR"}}
    if getattr(rig, "armed", False):
        size = {**size, "arm.R": 1.0}  # what the hand does to itself in key_pose()
    out = {n: at("head", v(rig.m[n][0], 0, rig.m[n][1])) for n in ("skull", "snout")}
    out.update({n: P[n] for n in ("neck", "chest", "hips")})
    for s, _ in SIDES:
        for name, bone in (("shoulder", "upper_arm"), ("elbow", "forearm"), ("hip", "thigh"), ("knee", "shin"), ("ankle", "foot")):
            out[name + "." + s] = P[bone + "." + s]
        for name, bone, limb in (("hand", "hand", "arm."), ("toe", "foot", "leg.")):
            b = bone + "." + s
            out[name + "." + s] = at(b, rig.head[b] + 0.7 * (rig.tail[b] - rig.head[b]), size[limb + s])
    for n, (bone, rest) in getattr(rig, "extra", {}).items():
        out[n] = at(bone, rest, size.get("arm" + bone[-2:], 1.0))
    for n in getattr(rig, "rope", ()):
        out[n] = out["whip"] + (v(*pose.get(n, STAND[n])) - out["whip"]) * float(pose.get("lash") or 0)
        # And how far to his left, for whoever draws it. Nothing else has to know.
        out["deep" + n[-1]] = v(out[n][1] / TOWARD_CAMERA, 0, 0)
    return [round(float(c), 2) for n in point_names(rig) for c in (out[n][0] * 10 * TOWARD_CAMERA, out[n][2] * 10)]


# How thick the body is around some points, in game units. The rest are about 0.7.
THICK = {"skull": 2.4, "snout": 1.0, "neck": 1.8, "chest": 2.0, "hips": 2.0}


def settle(rig, pose):
    """Raises or lowers a pose with "grounded" until its lowest part rests on the floor."""
    much = float(pose.get("grounded") or 0)
    if much == 0:
        return pose
    leg = (rig.m["hip"] - rig.m["ankle"]) * 10
    pose = dict(pose)
    x, y, z = pose["hip"]
    full = z
    for _ in range(4):
        points = pose_points(rig, dict(pose, hip=(x, y, full)))
        full -= min(points[i * 2 + 1] - THICK.get(n, 0.7) for i, n in enumerate(POINTS)) / leg
    pose["hip"] = (x, y, z + (full - z) * much)
    return pose


def make_clip(rig, name, frames, f, step=2):
    """Bakes a pose function into an action, one key every few frames at 60 fps.
    Returns the body points for the same keys."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.ob.animation_data_create()
    rig.ob.animation_data.action = act
    rig.last = {}
    n = max(1, round(frames / step))
    points = []
    for i in range(n + 1):
        pose = settle(rig, f(i / n))
        key_pose(rig, i * step, pose)
        points.append(pose_points(rig, pose))
    return {"frames": n * step, "step": step, "keys": points}
