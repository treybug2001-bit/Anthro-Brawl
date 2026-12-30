"""Yuzu: capybara ninja, wrapped in bandages, with three claws of violet light on one fist. The quick one."""
from parts import *
from rig import Rig

FUR, DARK, PALE = hexc("#b06c34"), hexc("#6f3f1e"), hexc("#d99c5c")
NOSE, PAW, NAIL = hexc("#5a4d49"), hexc("#5b4033"), hexc("#231b18")
WRAP, WRAP_D = hexc("#eee5d0"), hexc("#a08f72")
NAVY, NAVY_D, SLATE = hexc("#39445f"), hexc("#1c2235"), hexc("#554f5e")
PLATE, PLATE_E, STRAP = hexc("#443539"), hexc("#94807a"), hexc("#6b4529")
BRASS, WOOD, STEEL = hexc("#c49a4a"), hexc("#9a5a33"), hexc("#b9c0cc")
VIOLET, SPARK = hexc("#7a2ff0"), hexc("#f1e0ff")
# Smaller things. A set of other colours (data/colors.json, painted by colors.py) can change any of these names.
STITCH, DIRT, CORD, BELT_T, RUB = hexc("#8790ad"), hexc("#8a5a3a"), hexc("#a4453a"), hexc("#cda878"), hexc("#a8765a")

M = dict(hip=0.63, waist=0.72, chest=0.86, neck=1.05, head=1.14, top=1.58, sh_w=0.200, sh_z=1.00,
         upper=0.205, fore=0.20, hand=0.125, hip_w=0.105, knee=0.375, ankle=0.125, foot=0.17, skull=(0.02, 1.36), snout=(0.23, 1.30), lying=0.18)
BIG_HEAD = enlarge((0.0, 0, 1.13), 1.14, 0.95, 1.02)
HAND = 1.22
CLAW = 0.31


def claw_at(r, along, across=0.0, palm=0.0):
    """A place on the claws at rest. along 0 is the knuckles, 1 the points."""
    w, d, e, n = arm_frame(r, "R")
    return w + d * (0.100 * HAND + CLAW * along) + e * across + n * (0.020 * HAND + palm)


def equip(r):
    """Where the game hangs hitboxes on the claws."""
    r.extra = {"claw.R": ("hand.R", claw_at(r, 0.62))}


def make():
    r = Rig("Yuzu", M)
    for s, k, rise in (("L", 1, 0.035), ("R", -1, -0.055)):
        r.chain(["band1." + s, "band2." + s, "band3." + s], [BIG_HEAD(v(*q)) for q in ((-0.165, 0.015 * k, 1.385), (-0.32, 0.045 * k, 1.385 + rise), (-0.47, 0.070 * k, 1.375 + rise * 1.4), (-0.63, 0.085 * k, 1.385 + rise * 2.2))], "head")
    face_bones(r, BIG_HEAD, (0.0, 0, 1.250), (0.063, 0.104, 1.360), (0.085, 0.110, 1.398), None, None, (1, 0.85, -0.04))
    for s, k in SIDES:
        r.bone("ear." + s, BIG_HEAD(v(-0.115, 0.090 * k, 1.425)), BIG_HEAD(v(-0.128, 0.110 * k, 1.495)), "head")
    r.build()
    COARSE = fur((-0.85, 0, -0.50), (-0.1, 0, -1), 50.0, 15.0, 1.1, 1.15)
    mats = {
        "fur": stuff("Fur", COARSE), "cloth": stuff("Cloth", cloth(0.0130, 0.8, 1.2)), "wrap": stuff("Wrap", cloth(0.0115, 1.0, 0.8)), "leather": stuff("Leather", leather(66.0, 1.0, RUB, 0.55, 0.7)),
        "metal": stuff("Metal", metal(), 0.62, 0.45), "eye": stuff("Eye"), "tooth": stuff("Tooth", plain(0.6)), "nose": stuff("Nose", hide(130.0)), "claw": stuff("Claw", plain(0.3), glow=(0.20, 0.02, 0.62)),
    }
    shade = lambda c, p, n, d=0.6: mix(np.tile(c, (len(p), 1)), c * d, ramp(-n[:, 2], 0.0, 0.9))

    # --- Head: one long blunt block, flat on top, eyes high and far back ---
    skull = add(0.05, egg((-0.030, 0, 1.318), (0.160, 0.146, 0.138)), box((0.03, 0, 1.345), (0.150, 0.100, 0.080), rot(0, 5, 0), 0.070))
    cheeks = mirror(egg((0.015, 0.072, 1.225), (0.135, 0.086, 0.110)))
    muzzle = box((0.175, 0, 1.255), (0.170, 0.102, 0.128), rot(0, 6, 0), 0.066)
    bare = add(0.05, add(0.055, skull, cheeks), muzzle)
    ridge = mirror(egg((0.060, 0.086, 1.408), (0.066, 0.040, 0.022), rot(0, 18, 12)))
    ears = mirror(cut(egg((-0.128, 0.104, 1.452), (0.024, 0.036, 0.046), rot(-24, 0, 20)), egg((-0.100, 0.114, 1.458), (0.020, 0.022, 0.030), rot(-24, 0, 20)), 0.007))
    head = add(0.03, bare, ridge)
    head = cut(head, mirror(ball((0.076, 0.110, 1.362), 0.036)), 0.012)
    # His mouth opens along the upper edge of the bandage round his chin, so one sees nothing of it while it is shut.
    lips = lambda p: p[:, 2] - 1.250 - 0.14 * (p[:, 0] - 0.30)
    hollow = squash(cap((0.165, 0, 1.225), (0.268, 0, 1.240), 0.066, 0.052), (0.2, 0, 1.235), (1, 1.0, 0.62))
    mouth = Mouth(head, (0.0, 0, 1.250), lips, 0.150, hollow, DARK * 0.55)
    head = mouth.head
    throat = cap((-0.02, 0, 1.00), (-0.015, 0, 1.22), 0.118, 0.128)
    # Its rounded top stays well behind the mouth, or one would see it in there, and it would come out below the chin as soon as he
    # shuts his mouth. No soft corner under the opened chin either, for the same reason.
    whole = add(0.008, head, cap((-0.02, 0, 1.00), (-0.050, 0, 1.17), 0.118, 0.108))
    whole = add(0.014, whole, ears)
    # Below the upper edge of the bandage round his chin he is a little thinner, and wrapped like the bandage himself: his skin folds
    # out past it below the chin when he shuts his mouth.
    chin_, down_ = v(0.30, 0, 1.177), v(0.042, 0, -0.30) / math.hypot(0.042, 0.30)
    under = lambda q: ramp((q - chin_) @ down_, -0.056, -0.044)
    fat = whole
    turn_ = lambda p: np.sin(p[:, 2] * 150 + 3 * np.sin(p[:, 0] * 13 + p[:, 1] * 9))

    def whole(p):
        q = mouth.closed(p)
        return fat(p) + (0.012 + 0.0034 * turn_(q)) * under(q)
    hair_, rags_ = COARSE, cloth(0.0115, 1.0, 0.8)

    def head_grain(p, n, c, edges):
        k = under(mouth.closed(p))
        (a, h), (b, g) = hair_(p, n, c, edges), rags_(p, n, c, edges)
        return times(a, 1 - k) + times(b, k), h * (1 - k) + g * k
    mats["head"] = stuff("Head", head_grain)

    # The first four are where his whiskers grow.
    whisker = dots([(0.262, 1.292), (0.284, 1.292), (0.262, 1.276), (0.284, 1.276), (0.243, 1.285), (0.303, 1.287), (0.274, 1.262)], 0.0046)

    def fur_color(p, n):
        p = mouth.closed(p)
        x, a, z = p[:, 0], np.abs(p[:, 1]), p[:, 2]
        rag = 0.012 * noise(p * v(30, 75, 75), 91)
        c = mix(np.tile(FUR, (len(p), 1)), DARK, ramp(z - x * 0.10 + rag, 1.405, 1.445) * 0.75)
        c = mix(c, PALE, ramp(1.300 - z + rag, 0.0, 0.05) * 0.35)
        c = mix(c, PALE, ramp(x, 0.17, 0.27) * ramp(1.36 - z, 0.0, 0.06) * 0.7)
        c = mix(c, INK, ramp(-np.hypot(a, z - 1.318), -0.066, -0.056) * ramp(x, 0.30, 0.32))
        ring_ = np.linalg.norm(np.stack([(x - 0.080) * 0.75, a - 0.118, (z - 1.358)], axis=1), axis=1)
        c = mix(c, PALE * 1.06, ramp(-ring_, -0.074, -0.046) * 0.85)
        c = mix(c, NAIL, ramp(-ring_, -0.046, -0.037) * 0.9)
        inner = np.linalg.norm(np.stack([x + 0.100, a - 0.114, (z - 1.458)], axis=1), axis=1)
        c = mix(c, DARK * 0.5, np.maximum(ramp(-inner, -0.036, -0.022), ramp(z, 1.462, 1.480) * 0.7) * ramp(-x, 0.06, 0.08) * ramp(z, 1.42, 1.44) * 0.9)
        c = mix(c, DARK * 0.8, whisker(x, z) * ramp(a, 0.040, 0.050) * 0.75)
        rag_ = mix(shade(WRAP * 1.12, p, n, 0.75), WRAP_D, ramp(turn_(p), 0.45, 1.0) * 0.5)
        c = mix(c, rag_, under(p))
        # The back of his mouth is red too, but nothing that faces down from his chin.
        c = mix(mouth.color(p, c), hexc("#6e2429"), ramp(-mouth.full(p), 0.027, 0.034))
        return mix(c, rag_, under(p) * ramp(-n[:, 2], 0.05, 0.25) * ramp(mouth.full(p), -0.028, -0.021))
    neck_w = r.along(["chest", "neck", "head"], (0.03, 0.05))

    def head_w(p):
        base = mouth.weights(neck_w(p), p)
        for s, k in SIDES:
            t = ramp(-ears(p), -0.018, -0.002) * ramp(p[:, 2], 1.415, 1.440) * (p[:, 1] * k > 0)
            for n in [b for b in base if not b.startswith("ear")]:
                base[n] = base[n] * (1 - t)
            base["ear." + s] = t
        return base
    face_ = r.attach(mouth.zones(mesh("Head", whole, (-0.24, -0.25, 0.86), (0.38, 0.25, 1.57), 0.0082, fur_color)), head_w, mats["head"])
    skin.PARTS[face_["paint"]]["lit"] = 0.45
    # A rodent's two big front teeth, and two shorter ones below.
    for name, bone, z, tall, way in (("TeethUp", "head", 1.252, 0.052, -1), ("TeethLow", "jaw", 1.238, 0.030, 1)):
        x = 0.312 if bone == "head" else 0.300
        pair = add(0, *[box((x, 0.0165 * k, z + way * tall * 0.40), (0.0065, 0.0155, tall * 0.62), rot(0, 5 * way, 0), 0.006) for _, k in SIDES])
        ob = mesh(name, pair, (x - 0.05, -0.06, z - 0.09), (x + 0.05, 0.06, z + 0.09), 0.0038, lambda p, n, z=z, way=way: mix(np.tile(hexc("#fbf3dc"), (len(p), 1)), hexc("#e3b56a"), ramp(-way * (p[:, 2] - z), -0.01, 0.02) * 0.6))
        skin.PARTS[ob["paint"]]["lit"] = 0.7
        r.attach(mouth.put(ob) if bone == "jaw" else ob, bone, mats["tooth"])
    tongue(r, mats, mouth, (0.170, 0, 1.216), (0.262, 0, 1.222), 0.040)
    hairs = [path([v(0.262 + 0.022 * i, 0.094 * k, 1.292 - 0.016 * j), v(0.262 + 0.010 * i, 0.150 * k, 1.300 - 0.028 * j), v(0.232, (0.205 - 0.012 * j) * k, 1.288 - 0.046 * j)], [0.0040, 0.0036, 0.0028]) for i in range(2) for j in range(2) for k in (1, -1)]
    r.attach(mesh("Whiskers", add(0, *hairs), (0.20, -0.22, 1.21), (0.31, 0.22, 1.32), 0.0026, hexc("#f0e2c8")), "head", mats["tooth"])
    # The nose is a broad flat pad that wraps over the top corner of the muzzle, not a button.
    pad = both(grow(bare, 0.010), add(0.02, egg((0.335, 0, 1.322), (0.060, 0.082, 0.052)), egg((0.290, 0, 1.360), (0.062, 0.070, 0.036))), 0.012)
    pad = cut(pad, mirror(egg((0.356, 0.042, 1.315), (0.020, 0.013, 0.017), rot(0, 0, 24))), 0.006)
    pad = cut(pad, box((0.36, 0, 1.285), (0.03, 0.0035, 0.032)), 0.006)
    r.attach(mesh("NosePad", pad, (0.20, -0.11, 1.24), (0.40, 0.11, 1.42), 0.0055, lambda p, n: mix(shade(NOSE, p, n), INK, ramp(-np.hypot(np.abs(p[:, 1]) - 0.042, p[:, 2] - 1.315), -0.021, -0.012) * ramp(p[:, 0], 0.320, 0.335))), "head", mats["nose"])
    for s, k in SIDES:
        eye(r, mats, s, (0.063, 0.104, 1.360), 0.0375, (1, 0.85, -0.04), DARK * 0.95)
        brow(r, mats, s, ((0.124, 0.062, 1.389), (0.112, 0.095, 1.399), (0.082, 0.125, 1.401), (0.044, 0.137, 1.391)), [0.0090, 0.0115, 0.0105, 0.0060], DARK * 0.62)

    bands = []
    # --- Bandages on the head: brow, bridge of the nose, chin, and one down behind the eye ---
    def strip(name, a, b, half, thick, keep=None, bare=bare, jaw=False, lo=(-0.24, -0.24, 1.06), hi=(0.38, 0.24, 1.52)):
        """A strip of cloth round the head, along the line from a to b as seen from the side (forward, up)."""
        n = v(-(b[1] - a[1]), 0, b[0] - a[0])
        n = n / np.linalg.norm(n)
        o = v(a[0], 0, a[1])
        off = lambda p: (p - o) @ n
        bands.append(lambda p: np.maximum(np.abs(off(p)) - half, -1.0 if keep is None else keep(p)))
        folds = lambda p: 0.0036 * np.sin(off(p) * 210 + 3 * np.sin(p[:, 0] * 13 + p[:, 1] * 9))
        f = both(cut(lambda p: grow(bare, thick)(p) + folds(p), grow(bare, -0.010)), lambda p: np.abs(off(p)) - half - 0.003 * np.sin(p[:, 0] * 37), 0.005)
        if keep is not None:
            f = both(f, keep, 0.005)

        def col(p, n_):
            c = shade(WRAP, p, n_, 0.68)
            c = mix(c, WRAP_D, ramp(np.sin(off(p) * 210 + 3 * np.sin(p[:, 0] * 13 + p[:, 1] * 9)), 0.55, 1.0) * 0.6)
            return mix(c, WRAP_D * 0.8, ramp(np.abs(off(p)), half - 0.007, half) * across(n_) * 0.75)
        # Under the chin the cloth lies flat along its own edge, which must not make all of it an edge.
        across = lambda n_: ramp(0.85 - np.abs(n_ @ n), 0.0, 0.25)
        ob = mesh("Bandage" + name, f, lo, hi, 0.0064, frayed(col, lambda p: half + 0.003 * np.sin(p[:, 0] * 37) - np.abs(off(p)), off, across))
        if not jaw:
            return r.attach(ob, "head", mats["wrap"])
        # Pulled along by the chin.
        skin.PARTS[ob["paint"]]["lit"] = 0.45
        follow = lambda p: mouth.along(p) * ramp(p[:, 0], 0.03, 0.16)
        open_with(r.attach(ob, lambda p: {"head": 1 - follow(p), "jaw": follow(p)}, mats["wrap"]), mouth.hinge, follow)

    def frayed(col, inward, off, across=lambda n_: 1.0):
        """Bandage: stitches of loose thread along both edges, and old stains."""
        def g(p, n_):
            c, e = col(p, n_), inward(p)
            fray = ramp(noise(p * 150, 81), 0.05, 0.25) * ramp(0.008 - e, 0.0, 0.006) * across(n_)
            c = mix(c, WRAP * 1.12, fray * 0.8)
            return mix(c, DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.30), 0.0016 * fray
        return g
    # It lies over the cheeks, which swell a little where head and jaw meet.
    swollen = add(0.03, bare, throat)
    strip("Chin", (0.30, 1.163), (0.0, 1.121), 0.083, 0.010, None, lambda p: swollen(p) - 0.011 * ramp(0.235 - p[:, 0], 0.0, 0.05), True)
    strip("Bridge", (0.215, 1.378), (-0.07, 1.238), 0.029, 0.014)
    strip("Back", (-0.062, 1.44), (-0.080, 1.17), 0.026, 0.011, plane((0, 0, 1.415), (0, 0, 1)))
    strip("Brow", (0.13, 1.436), (-0.17, 1.392), 0.029, 0.016, None, add(0.03, bare, ridge))
    # And round the throat, down into the cowl, so that no fur shows between it and the chin.
    round_neck = both(cut(lambda p: swollen(p) - 0.0090 + 0.0034 * turn_(p), grow(swollen, -0.010)), lambda p: np.maximum(np.maximum(0.052 - (p - chin_) @ down_, p[:, 0] - 0.205), 0.975 - p[:, 2]), 0.005)

    def throat_w(p):
        out = neck_w(p)
        much = mouth.along(p) * ramp(p[:, 0], 0.03, 0.16)
        out["jaw"] = out["head"] * much
        out["head"] = out["head"] * (1 - much)
        return out
    neck_ = mesh("BandageNeck", round_neck, (-0.20, -0.22, 0.95), (0.36, 0.22, 1.18), 0.0066, lambda p, n: mix(mix(shade(WRAP, p, n, 0.62), WRAP_D, ramp(turn_(p), 0.45, 1.0) * 0.6), DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.28))
    skin.PARTS[neck_["paint"]]["lit"] = 0.25
    open_with(r.attach(neck_, throat_w, mats["wrap"]), mouth.hinge, lambda p: mouth.along(p) * ramp(p[:, 0], 0.03, 0.16) * neck_w(p)["head"])
    # Coarse hair wherever no bandage lies: longest behind the cheeks, short on the crown, none on the muzzle and round the eyes.
    eyes_ = lambda p: np.linalg.norm(np.stack([p[:, 0] - 0.080, np.abs(p[:, 1]) - 0.115, p[:, 2] - 1.360], axis=1), axis=1)
    free = lambda p: np.min([ramp(b(p), 0.004, 0.012) for b in bands], axis=0)
    grow_on(r, face_, head_w, fur_color, mats["fur"], lambda p, n: free(p) * ramp(mouth.full(mouth.closed(p)), -0.014, -0.008) * ramp(0.17 - p[:, 0], 0.0, 0.05) * ramp(eyes_(p), 0.070, 0.085) * ramp(p[:, 2], 1.10, 1.12) * ramp(ears(p), 0.003, 0.010), (-0.85, 0, -0.42),
            lambda p, n: 0.030 + 0.012 * ramp(1.40 - p[:, 2], 0.0, 0.06), 0.30, 0.0155, 20.0, 0.35, 7)
    knot = add(0.012, ball((-0.190, 0, 1.388), 0.028), egg((-0.182, 0.030, 1.402), (0.022, 0.028, 0.020)), egg((-0.182, -0.030, 1.376), (0.022, 0.028, 0.020)))
    r.attach(mesh("BandageKnot", knot, (-0.24, -0.08, 1.32), (-0.12, 0.08, 1.45), 0.0060, lambda p, n: shade(WRAP, p, n)), "head", mats["wrap"])
    for s, k in SIDES:
        pts = [r.head["band1." + s], r.head["band2." + s], r.head["band3." + s], r.tail["band3." + s]]
        end = pts[3]
        tail = squash(path(pts, [0.017, 0.036, 0.044, 0.046]), (-0.4, pts[1][1], 1.4), (1, 0.22, 1))
        # Torn at the end.
        tail = cut(tail, add(0.004, cap(end + v(-0.10, 0, 0.012), end + v(-0.005, 0, 0.004), 0.020, 0.002), cap(end + v(-0.08, 0, -0.035), end + v(-0.02, 0, -0.022), 0.014, 0.002)), 0.004)
        tail = rough(tail, 0.0012, 14, k)
        lo, hi = span(*pts, pad=0.07)
        mid = lambda p, pts=pts: np.interp(-p[:, 0], [-q[0] for q in pts], [q[2] for q in pts])

        def ribbon_color(p, n, mid=mid):
            c = mix(shade(WRAP, p, n, 0.7), WRAP_D, ramp(np.sin(p[:, 2] * 150 + 3 * np.sin(p[:, 0] * 9)), 0.5, 1.0) * 0.5)
            k, up = stitches(np.abs(p[:, 2] - mid(p)) - 0.0290, p[:, 0], 0.012, 0.0015)
            k = k * ramp(-p[:, 0], 0.30, 0.34)
            c = mix(c, DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.30)
            # Dirtier toward the torn end.
            return mix(mix(c, WRAP_D * 0.6, k), WRAP_D * 0.8, ramp(-p[:, 0], 0.55, 0.70) * 0.5), up
        r.attach(mesh("Ribbon" + s, tail, lo, hi, 0.0068, ribbon_color),
                 r.along(["head", "band1." + s, "band2." + s, "band3." + s], (0.02, 0.05, 0.05)), mats["wrap"])

    # --- Body: sleeveless tunic, bare upper arms, wrapped forearms, in one piece ---
    torso = add(0.06, egg((0.0, 0, 0.945), (0.162, 0.198, 0.160)), egg((0.012, 0, 0.785), (0.166, 0.182, 0.140)))
    sleeves = []
    for s, k in SIDES:
        a, b, c = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        sleeves.append(add(0.02, path([a + v(0, -0.02 * k, 0), b, c], [0.086, 0.070, 0.054]), egg((a + b) / 2 + v(0.012, 0, 0.0), (0.078, 0.092, 0.086))))
    arms = add(0, *sleeves)

    def down_arm(p):
        """How far along the forearm, from the elbow, on either side."""
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        return (q - r.head["forearm.L"]) @ r.dir("forearm.L")
    turns = lambda p: np.sin(down_arm(p) * 165 + p[:, 0] * 22)
    wrapped = lambda p: ramp(down_arm(p), 0.028, 0.034) * (arms(p) < torso(p))
    tunic = lambda p: ramp(arms(p) - torso(p), -0.034, -0.028)
    body = add(0.045, torso, arms)
    pulled = tension((0.2, 1, 0.45), 0.0075, 0.062, 5)
    gathered = lambda p: 0.0095 * (0.62 - np.abs(np.sin(p[:, 2] * 52 + 1.8 * np.sin(p[:, 1] * 12 + p[:, 0] * 9))) ** 0.75) * ramp(0.86 - p[:, 2], 0.0, 0.10)
    full = lambda p: body(p) + 0.0028 * noise(p * 34, 95) + (pulled(p) + gathered(p) - 0.007) * tunic(p) - wrapped(p) * (0.007 + 0.0032 * turns(p))

    def body_color(p, n):
        c = shade(FUR, p, n, 0.62)
        t = tunic(p)
        c = mix(c, NAVY, t)
        gap = arms(p) - torso(p)
        c = mix(c, NAVY_D, t * np.maximum(ramp(-n[:, 2], 0.0, 0.9) * 0.8, ramp(-np.abs(gap + 0.026), -0.012, -0.005)))
        # The hem round the armholes is sewn twice, and the front is quilted.
        h = np.zeros(len(p))
        for d in (-0.012, -0.004):
            k, up = stitches(gap - d, p[:, 2] + p[:, 0], 0.012, 0.0015)
            c, h = mix(c, STITCH, k * t), h + up * t
        q = np.minimum(np.abs((p[:, 1] + p[:, 2]) % 0.056 - 0.028), np.abs((p[:, 1] - p[:, 2]) % 0.056 - 0.028))
        inner_ = t * ramp(gap, 0.012, 0.020)
        k = np.exp(-(q / 0.0022) ** 2) * inner_
        c, h = mix(c, NAVY_D, k * 0.7), h - 0.0022 * k
        w = wrapped(p)
        c = mix(c, mix(shade(WRAP, p, n, 0.68), WRAP_D, ramp(-turns(p), 0.45, 1.0) * 0.75), w)
        return mix(c, DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.28 * w), h
    weave, rags = cloth(0.0130, 0.8, 1.2), cloth(0.0115, 1.0, 0.8)
    hair = fur((-0.15, 0, -1), (-1, 0, -0.2), 50.0, 15.0, 1.1, 1.15)

    def body_grain(p, n, c, edges):
        """Fur on the bare arms, linen on the tunic, rags round the forearms."""
        t, w = tunic(p), wrapped(p)
        cs, hs = zip(weave(p, n, c, edges), rags(p, n, c, edges), hair(p, n, c, edges))
        parts_ = (t * (1 - w), w, (1 - t) * (1 - w))
        return sum(times(a, k) for a, k in zip(cs, parts_)), sum(a * k for a, k in zip(hs, parts_))
    mats["body"] = stuff("Body", body_grain)
    bw = body_weights(r, torso, arms)
    trunk = r.attach(mesh("Body", full, (-0.24, -0.56, 0.62), (0.26, 0.56, 1.14), 0.0086, body_color), bw, mats["body"])
    arm_ = r.dir("upper_arm.L")
    lower = lambda p: (np.stack([p[:, 0], np.abs(p[:, 1]), p[:, 2]], axis=1) - r.head["upper_arm.L"]) @ arm_
    grow_on(r, trunk, bw, lambda p, n: body_color(p, n)[0], mats["fur"], lambda p, n: (1 - tunic(p)) * (1 - wrapped(p)) * ramp(lower(p), 0.085, 0.105) * ramp(0.196 - lower(p), 0.0, 0.01), lambda p, n: arm_ * (1, 0, 1) + np.sign(p[:, 1:2]) * v(0, arm_[1], 0) + v(-0.25, 0, -0.25),
            0.036, 0.32, 0.0165, 20.0, 0.35, 8)

    def lash(name, a, b, half, thick, base, edge, keep=None, folds=0.0, mat="cloth", step=0.0085):
        """A strap round the trunk, along the line from a to b as seen from the front (left, up)."""
        n = v(0, -(b[1] - a[1]), b[0] - a[0])
        n = n / np.linalg.norm(n)
        o = v(0, *a)
        off = lambda p: (p - o) @ n
        f = both(cut(lambda p: grow(torso, thick)(p) + folds * np.sin(off(p) * 170 + 2 * np.sin(p[:, 0] * 11)), grow(torso, -0.004)), lambda p: np.abs(off(p)) - half, 0.005)
        f = cut(f, grow(arms, 0.004), 0.004)
        if keep is not None:
            f = both(f, keep, 0.005)

        def col(p, n_):
            c = mix(shade(base, p, n_, 0.65), edge, np.maximum(ramp(np.abs(off(p)), half - 0.008, half - 0.002) * 0.7, (ramp(np.sin(off(p) * 170 + 2 * np.sin(p[:, 0] * 11)), 0.5, 1.0) * 0.5) if folds else 0))
            if mat != "leather":
                return mix(c, DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.28)
            k, up = stitches(np.abs(off(p)) - half + 0.0062, np.arctan2(p[:, 1], p[:, 0]) * 0.18 + p[:, 2], 0.0125, 0.0016)
            return mix(c, BELT_T, k), up
        r.attach(mesh(name, f, (-0.24, -0.26, 0.62), (0.26, 0.26, 1.16), step, col), torso_weights(r), mats[mat])
    lash("Harness", (0.13, 1.02), (-0.13, 0.74), 0.017, 0.020, STRAP, STRAP * 0.55, mat="leather", step=0.0075)
    lash("Sash", (-0.12, 1.02), (0.14, 0.78), 0.036, 0.024, WRAP, WRAP_D, folds=0.0025, mat="wrap")
    lash("Waist", (-0.10, 0.735), (0.10, 0.745), 0.040, 0.016, WRAP, WRAP_D, folds=0.0028, mat="wrap")
    lash("Belt", (-0.10, 0.688), (0.10, 0.706), 0.022, 0.026, STRAP, STRAP * 0.5, mat="leather", step=0.0075)
    r.attach(mesh("Buckle", cut(box((0.196, 0.0, 0.697), (0.012, 0.034, 0.030), None, 0.008), box((0.212, 0, 0.697), (0.02, 0.018, 0.014))), (0.16, -0.06, 0.65), (0.23, 0.06, 0.75), 0.0050, BRASS), "hips", mats["metal"])

    # The cowl: loose rolls of cloth round the neck, hanging deeper in front.
    cowl = add(0.022, ring((-0.005, 0, 1.075), 0.138, 0.040, rot(0, 10, 0), (1.0, 1.06)), ring((0.012, 0, 1.030), 0.160, 0.036, rot(4, 19, 0), (1.0, 1.10)), ring((0.030, 0, 0.990), 0.150, 0.030, rot(-5, 30, 0), (1.0, 1.05)))
    rolls = lambda p: np.sin(p[:, 2] * 118 + 2.4 * np.sin(p[:, 1] * 15 + p[:, 0] * 8) - p[:, 0] * 44)
    r.attach(mesh("Cowl", lambda p: cowl(p) + 0.0066 * rolls(p), (-0.24, -0.25, 0.86), (0.26, 0.25, 1.17), 0.0076, lambda p, n: mix(mix(shade(WRAP, p, n, 0.62), WRAP_D, ramp(rolls(p), 0.35, 1.0) * 0.6), DIRT, ramp(noise(p * 14, 82), 0.18, 0.36) * 0.28)), "chest", mats["wrap"])

    # --- Shoulders: three overlapping plates of lacquered leather each side ---
    def plated(name, f, lo, hi, bone, edge, step=0.0075, rivets=()):

        def plate_color(p, n):
            """Lacquer with a worn rim, and cord laced along it."""
            e = np.abs(edge(p))
            c = mix(shade(PLATE, p, n, 0.55), PLATE_E, ramp(-e, -0.0085, -0.0050) * 0.8)
            k, up = stitches(e - 0.0165, p[:, 0] + 0.6 * p[:, 1] + 0.6 * p[:, 2], 0.0140, 0.0024)
            return mix(c, CORD, k), up + 0.0012 * ramp(-e, -0.009, -0.006)
        r.attach(mesh(name, f, lo, hi, step, plate_color), bone, mats["leather"])
        for q in rivets:
            r.attach(mesh(name + "Rivet", ball(q, 0.0088), q - 0.014, q + 0.014, 0.0040, STEEL * 0.85), bone, mats["metal"])
    for s, k in SIDES:
        sh, el, wr = r.head["upper_arm." + s], r.head["forearm." + s], r.head["hand." + s]
        d = r.dir("upper_arm." + s)
        up = v(0, 0.5 * k, 0.86)
        # Each plate is cut from the shape of the arm itself, a little further out than the one below it,
        # so nothing underneath can come through. They ride on the bones the skin under them rides on.
        top_ = up - d * (up @ d)
        top_ = top_ / np.linalg.norm(top_)
        side = np.cross(d, top_)
        for i, (off, t0, t1) in enumerate(((0.021, 0.082, 0.150), (0.033, 0.034, 0.104), (0.045, -0.050, 0.056))):
            local = lambda p, sh=sh, d=d, a=top_, b=side: ((p - sh) @ d, np.arctan2((p - sh) @ b, (p - sh) @ a))
            half_ = 0.90 + 0.06 * i

            def pa(p, off=off, t0=t0, t1=t1, local=local, half_=half_):
                t, turn = local(p)
                skin = np.abs(arms(p) - off - 0.06 * (t - t0)) - 0.0095
                return smax(smax(skin, np.abs(t - (t0 + t1) / 2) - (t1 - t0) / 2, 0.007), (np.abs(turn) - half_) * 0.110, 0.012) * 0.92

            def rim(p, t1=t1, local=local, half_=half_):
                t, turn = local(p)
                return np.minimum(np.abs(t - t1 + 0.006), np.abs((np.abs(turn) - half_) * 0.110 + 0.006))
            spots = []
            for turn in (-0.55, 0.55):
                # Out from the bone until it is on top of the plate.
                q, ray = sh + d * (t1 - 0.026), top_ * math.cos(turn) + side * math.sin(turn)
                far = next(x for x in np.arange(0.05, 0.22, 0.001) if arms((q + ray * x)[None])[0] > off + 0.06 * (t1 - 0.026 - t0) + 0.0095)
                spots.append(q + ray * far)
            o = sh + d * (t0 + t1) / 2
            plated("Shoulder%d%s" % (i, s), pa, o - 0.19, o + 0.19, r.along(["shoulder." + s, "upper_arm." + s], (0.05,)) if i == 2 else "upper_arm." + s, rim, 0.0078, spots)
        q = el - d * 0.050
        r.attach(mesh("ArmStrap" + s, ring(q, 0.075, 0.012, between_z(d), (1, 1)), q - 0.11, q + 0.11, 0.0065, lambda p, n: shade(NAVY_D * 1.2, p, n)), "upper_arm." + s, mats["leather"])
        e = r.dir("forearm." + s)
        cuff = both(both(shell(cap(el, wr, 0.082, 0.070), 0.0085), plane(wr - e * 0.004, e), 0.005), plane(wr - e * 0.062, -e), 0.005)
        plated("Bracer" + s, cuff, wr - 0.13, wr + 0.11, "forearm." + s, lambda p, q=wr, e=e: np.abs((p - q) @ e + 0.033) - 0.026, 0.0070)
        w0 = wr
        paw = hand(r, s, HAND, fist=(s == "R"), flat=(s == "L"))
        r.attach(mesh("Paw" + s, paw, w0 + v(-0.17, -0.03 if k > 0 else -0.27, -0.27), w0 + v(0.17, 0.27 if k > 0 else 0.03, 0.08), 0.0070,
                      lambda p, n, q=w0, e=r.dir("hand." + s): mix(shade(PAW, p, n, 0.6), WRAP * 0.95, ramp(0.062 - (p - q) @ e, -0.003, 0.003) * ramp((p - q) @ e, 0.0, 0.01) * 0.95)), "hand." + s, mats["fur"])

    # --- The claws: three blades of light between the knuckles ---
    blades = []
    for a, tip in ((-0.036, -0.082), (0.0, 0.0), (0.036, 0.082)):
        at = lambda t, a=a, tip=tip: claw_at(r, t, (a + (tip - a) * t) * HAND, 0.040 * t * t)
        blades.append(path([at(-0.12), at(0.06), at(0.30), at(0.70), at(1.0)], [0.010, 0.013, 0.0245, 0.0150, 0.0015]))
    lo, hi = span(claw_at(r, -0.1), claw_at(r, 1.0), pad=0.15)
    d = r.dir("hand.R")
    r.attach(mesh("Claws", add(0, *blades), lo, hi, 0.0050, lambda p, n: mix(mix(np.tile(VIOLET, (len(p), 1)), SPARK, ramp((p - claw_at(r, 0)) @ d / CLAW, 0.45, 1.0)), INK * 2, ramp(0.04 - (p - claw_at(r, 0)) @ d / CLAW, 0.0, 0.10))), "hand.R", mats["claw"])

    # --- Trousers gathered under the knee, wrapped shins, bare clawed feet ---
    legs = []
    for s, k in SIDES:
        a, b, c = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        legs.append(add(0.03, path([a, b], [0.100, 0.088]), egg(b + v(0.004, 0.004 * k, 0.012), (0.106, 0.102, 0.092)), egg(b + v(0.0, 0, -0.052), (0.086, 0.084, 0.050))))
    baggy = rough(split_legs(add(0.035, egg((0, 0, 0.635), (0.146, 0.168, 0.095)), add(0, *legs)), r), 0.0030, 19, 1.0)
    # The cloth is tied under the knees, and folds hang into the knot from above.
    ties = [creases(r.head["shin." + s] + v(0, 0, -0.075), (0, 0, -1), (1, 0.4 * k, 0), 0.10, 0.0125, 2.6, k, 0.8) for s, k in SIDES]
    hung = leg_folds(r, 0.0110, 0.0100, 0.095, 6)
    trousers = lambda p: baggy(p) + hung(p) + sum(f(p) for f in ties)

    def trouser_color(p, n):
        c = mix(np.tile(NAVY, (len(p), 1)), NAVY_D, np.maximum(ramp(-n[:, 2], 0.0, 0.9) * 0.85, ramp(np.sin(p[:, 2] * 60 + 3 * np.sin(p[:, 0] * 17)), 0.6, 1.0) * 0.4))
        a = np.abs(p[:, 1])
        c, h = sewn(c, np.zeros(len(p)), p[:, 0] + 0.01, p[:, 2], NAVY_D * 0.7, STITCH, a > M["hip_w"] + 0.02)
        # A patch on one knee: he has been doing this for a while.
        e = np.maximum(np.abs(p[:, 1] - M["hip_w"] - 0.004) - 0.046, np.abs(p[:, 2] - 0.415) - 0.042)
        on_ = ramp(p[:, 0], 0.03, 0.04)
        c, h = mix(c, SLATE * 1.05, ramp(-e, 0, 0.002) * on_), h + 0.0016 * ramp(-e, -0.001, 0.002) * on_
        k, up = stitches(e + 0.0065, a + p[:, 2], 0.0125, 0.0018)
        return mix(c, WRAP, k * on_), h + up * on_
    r.attach(mesh("Trousers", trousers, (-0.2, -0.27, 0.25), (0.2, 0.27, 0.74), 0.0096, trouser_color), leg_weights(r), mats["cloth"])
    for s, k in SIDES:
        hp, kn, an = r.head["thigh." + s], r.head["shin." + s], r.head["foot." + s]
        for j, z in enumerate((-0.090, -0.150)):
            if j == 1 and s == "L":
                continue
            o = hp + v(0.002, 0.004 * k, z)
            r.attach(mesh("ThighStrap%d%s" % (j, s), ring(o, 0.100, 0.0125, rot(9 * k, 8, 0)), o - v(0.14, 0.14, 0.05), o + v(0.14, 0.14, 0.05), 0.0068, lambda p, n: shade(STRAP * 0.9, p, n)), "thigh." + s, mats["leather"])
        y = an[1]
        shin = path([v(kn[0], kn[1], 0.31), v(an[0], y, 0.17), v(an[0] + 0.006, y, 0.085)], [0.066, 0.055, 0.060])
        coils = lambda p: np.sin(p[:, 2] * 170 + p[:, 0] * 30)
        r.attach(mesh("ShinWrap" + s, lambda p, f=shin: f(p) - 0.0034 * coils(p), (-0.12, y - 0.10, 0.02), (0.12, y + 0.10, 0.37), 0.0072, lambda p, n: mix(shade(WRAP, p, n, 0.68), WRAP_D, ramp(-coils(p), 0.45, 1.0) * 0.75)), r.along(["shin." + s, "foot." + s], (0.03,)), mats["wrap"])
        sole = add(0.035, egg((0.020, y, 0.058), (0.092, 0.066, 0.056)), egg((0.095, y + 0.006 * k, 0.050), (0.078, 0.078, 0.046)))
        toes, nails = [], []
        for t, (dy, x1) in enumerate(((-0.052, 0.182), (0.004, 0.206), (0.056, 0.176))):
            b0, b1 = v(0.110, y + dy * 0.75 * k, 0.046), v(x1, y + dy * 1.20 * k, 0.032)
            toes.append(cap(b0, b1, 0.036, 0.028))
            nails.append(path([b1 + v(0.006, 0, 0.012), b1 + v(0.034, dy * 0.10 * k, 0.010), b1 + v(0.062, dy * 0.18 * k, -0.018)], [0.0165, 0.0135, 0.003]))
        foot = both(add(0.012, sole, add(0.006, *toes)), plane((0, 0, 0.004), (0, 0, -1)), 0.008)
        strap_ = lambda p: ramp(-np.abs(p[:, 0] - 0.052 + (p[:, 2] - 0.05) * 0.35), -0.036, -0.031)
        r.attach(mesh("Foot" + s, lambda p, f=foot, g=strap_: f(p) - 0.006 * g(p) * (1 + 0.4 * np.sin(p[:, 0] * 180)), (-0.11, y - 0.14, -0.01), (0.27, y + 0.14, 0.14), 0.0072,
                      lambda p, n, g=strap_: mix(shade(PAW, p, n, 0.6), mix(shade(WRAP, p, n, 0.68), WRAP_D, ramp(np.sin(p[:, 0] * 180), 0.4, 1.0) * 0.6), g(p))), r.along(["shin." + s, "foot." + s], (0.03,)), mats["fur"])
        r.attach(mesh("Nails" + s, both(add(0, *nails), plane((0, 0, 0.002), (0, 0, -1))), (0.15, y - 0.13, -0.01), (0.30, y + 0.13, 0.08), 0.0045, NAIL), "foot." + s, mats["nose"])

    # --- Torn skirt of the tunic, a plate and a kunai holster on the right hip ---
    hang = drape((0, 0), 0.70, 0.49, 0.0115, 15, 3)

    def skirt(p):
        t = np.clip((0.70 - p[:, 2]) / 0.22, 0, 1)
        ang = np.arctan2(p[:, 1], p[:, 0])
        rad = np.hypot(p[:, 0] / 0.94, p[:, 1] / 1.10) - (0.162 + 0.056 * t) + hang(p)
        hem = 0.500 + 0.030 * np.abs(((ang * 3.2 + 0.4) % 1.0) * 2 - 1) + 0.022 * np.cos(ang * 2) - p[:, 2]
        slit = np.minimum(np.abs(np.abs(ang) - 0.62), np.abs(np.abs(ang) - 2.35)) - 0.0 - 0.16 * t
        return np.maximum(np.maximum(np.abs(rad) - 0.0095, -slit * 0.16 - 0.004), np.maximum(p[:, 2] - 0.70, hem)) * 0.8

    def skirt_w(p):
        t = ramp(0.68 - p[:, 2], 0.0, 0.16) * 0.8
        left = ramp(p[:, 1], -0.05, 0.05)
        return {"hips": 1 - t, "thigh.L": t * left, "thigh.R": t * (1 - left)}

    def skirt_color(p, n):
        ang = np.arctan2(p[:, 1], p[:, 0])
        hem = 0.500 + 0.030 * np.abs(((ang * 3.2 + 0.4) % 1.0) * 2 - 1) + 0.022 * np.cos(ang * 2) - p[:, 2]
        c = mix(shade(NAVY, p, n, 0.55), SLATE, ramp(0.555 - p[:, 2], 0.0, 0.04) * 0.8)
        c, h = sewn(c, np.zeros(len(p)), hem + 0.050, ang * 0.19, NAVY_D * 0.7, STITCH, 1.0, (-0.0065,))
        # Frayed threads at the torn edge.
        return mix(c, SLATE * 1.5, ramp(noise(p * v(150, 150, 20), 83), 0.0, 0.2) * ramp(hem, -0.016, -0.004) * 0.8), h
    r.attach(mesh("Skirt", skirt, (-0.27, -0.29, 0.44), (0.27, 0.29, 0.73), 0.0086, skirt_color), skirt_w, mats["cloth"])
    o = v(-0.025, -0.196, 0.560)
    q = rot(10, 6, 0)
    guard = both(shell(squash_local(disc((0, 0, 0), 0.160, 0.085), v(-0.02, -0.052, 0.560), q, (0.95, 1.0, 1)), 0.0095), box(o, (0.080, 0.060, 0.072), q, 0.01), 0.005)
    plated("HipPlate", guard, o - 0.13, o + 0.13, lambda p: {"hips": np.full(len(p), 0.35), "thigh.R": np.full(len(p), 0.65)}, lambda p: np.minimum(np.abs((p - o) @ q[:, 2] + 0.062), np.abs((p - o) @ q[:, 2] - 0.0)), 0.0070, [o + q @ v(x, -0.022, 0.035) for x in (-0.05, 0.05)])
    sheath, handles, points = [], [], []
    tilt_ = rot(14, 16, 0)
    base = v(0.085, -0.192, 0.655)
    for j in range(3):
        c = base + tilt_ @ v(-0.040 * j + 0.03, 0, 0)
        sheath.append(cap(c, c + tilt_ @ v(0, 0, -0.105), 0.0235, 0.017))
        handles.append(cap(c + tilt_ @ v(0, 0, 0.022), c + tilt_ @ v(0, 0, 0.075), 0.0125, 0.0125))
        points.append(ring(c + tilt_ @ v(0, 0, 0.098), 0.0145, 0.0052, tilt_ @ rot(90, 0, 0)))
    lo, hi = base - v(0.13, 0.09, 0.16), base + v(0.10, 0.09, 0.14)
    r.attach(mesh("Holster", add(0.006, add(0.004, *sheath), squash_local(box((-0.010, 0.012, -0.045), (0.070, 0.012, 0.050), None, 0.008), base, tilt_)), lo, hi, 0.0060, lambda p, n: mix(shade(WOOD, p, n, 0.6), STRAP * 0.6, ramp(-np.abs((p - base) @ tilt_[:, 2] + 0.030), -0.012, -0.008))), "hips", mats["leather"])
    r.attach(mesh("KunaiGrip", add(0, *handles), lo, hi, 0.0050, lambda p, n: mix(shade(WRAP_D * 1.15, p, n), WRAP_D * 0.45, ramp(np.sin((p - base) @ tilt_[:, 2] * 520 + p[:, 0] * 150), 0.4, 0.9))), "hips", mats["wrap"])
    r.attach(mesh("KunaiRing", add(0, *points), lo, hi, 0.0045, STEEL), "hips", mats["metal"])
    bigger(BIG_HEAD, ("Head", "NosePad", "Whiskers", "Bandage"))
    return r
