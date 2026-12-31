"""The seven pieces. How to read them is explained at the top of score.py.

One idea runs through all of them: up a fourth to the root, one step, and the third (a d e f in D minor).
"""
from score import Song


def menu():
    """100 beats, D minor. Piano, then a clean guitar, then the whole band."""
    s = Song("Before the Bell", 100, "d", hall=(2.6, 0.5), levels={"drums": -18.0, "strings": -22.0, "strings_top": -20.0, "piano": -19.5, "clean": -21.5, "rhythm": -19.0})
    p = s.part("piano", "Dm Bb F C")
    p.notes("piano", "a4:4 d5:6 e5:2 f5:4 | f5:3 e5:1 d5:12 | c5:6 a4:2 c5:4 f5:4 | e5:12 d5:2 c5:2", 0.72)
    p.arp("piano", "0:2 2 3 4 5 4 3 2", 36, 0.42, 8)
    p = s.part("clean guitar", "Gm Dm/F Bb A")
    p.notes("piano", "bb4:4 d5:4 g5:8 | f5:6 e5:2 d5:8 | d5:4 f5:4 bb5:8 | a5:16", 0.62)
    p.arp("clean", "0:2 2 3 4 3 5 4 3", 43, 0.8, 10)
    p.pad("strings", "C:16", 50, 70, 3, 0.55)
    p.comp("bass", "R:16", 28, 0.5)
    p.beat(False, r="--------------------------------|----------------o---o---o-o-o-oo")

    s.from_here()
    p = s.part("build", "Dm Dm/C Bb A")
    p.comp("rhythm", "C:4 M:2 M M M M M | C:4 M:2 M M M M M | C:4 M:2 M M M M M | C:4 M:2 M C:8", 38)
    p.comp("bass", "R:2 R R R R R R R", 26)
    p.pad("strings", "C:16", 53, 74, 3)
    p.notes("strings_top", "d5:8 e5:8 | f5:8 g5:8 | f5:8 bb5:8 | a5:8 c#6:8", 0.8)
    p.arp("piano", "5:2 4 3 2 5 4 3 2", 50, 0.5, 4)
    p.beat(k="x-------x-------", t="1--1--1-2--2--2-|1--1--1-2--2--2-|1-1-2-2-3-3-4-4-|----------------", s="----------------|----------------|----------------|x-x-x-x-xxxxxxxx")

    first = ("a4:4 d5~:6 e5:2 f5:4 | f5:3 e5:1 d5~:8 bb4:2 c5 | c5~:6 a4:2 c5:4 f5 | e5~:10 d5:2 e5 f5 | "
             "g5~:6 f5:2 d5:4 bb4 | a4:4 d5 f5~:8 | f5:3 g5:1 f5:2 d5 bb4:4 d5 | c#5~:8 e5:4 a5^")
    p = s.part("theme", "Dm Bb F C Gm Dm/F Bb A")
    p.notes("lead", first)
    p.comp("rhythm", "C:6 M:2 C:4 M:2 M | C:6 M:2 C:4 C:4", 38)
    p.comp("bass", "R:6 R:2 o:4 5:2 a", 26)
    p.pad("strings", "C:16", 55, 74, 3)
    p.pad("organ", "C:16", 50, 69, 3, 0.6)
    p.beat(k="X-----x-x-------|x-----x-x-x-----", s="----X-------X---|----X-------X--o", H="x---x---x---x---", h="--x---x---x---x-")
    p.fill(8, 8, k="x---x---", t="1-122-34", s="--------")

    second = ("a4:4 d5~:6 e5:2 f5:4 | f5:3 g5:1 a5~:8 bb5:4 | a5~:6 g5:2 f5:4 c5 | g5~:10 f5:2 g5 a5 | "
              "bb5~:6 a5:2 g5:4 d5 | a5~:6 g5:1 f5 e5:4 c#5 | f5:4 d5:2 f5 g5:4 e5 | d5~:12 a4:2 d5")
    p = s.part("theme again", "Dm Bb F C Gm A Bb|C Dm")
    p.twin("lead", "lead2", second)
    p.comp("rhythm", "C:6 M:2 C:4 M:2 M | C:6 M:2 C:4 C:4", 38)
    p.comp("bass", "R:4 R:2 5 o:4 5:2 a", 26)
    p.pad("strings", "C:16", 55, 74, 3)
    p.arp("piano", "4:2 5 6 5 7 6 5 4", 50, 0.5, 3)
    p.pad("organ", "C:16", 50, 69, 3, 0.6)
    p.beat(k="X-----x-x-------|x-----x-x-x---x-", s="----X-------X---|----X--o----X---", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="x---x---", t="1122334-", s="------x-")

    p = s.part("strings", "Bb C Am Dm Gm Bb Eb A")
    p.notes("strings_top", "d5:8 f5 | e5 g5 | e5:12 c5:4 | d5:4 f5 a5:8 | bb5:8 a5:4 g5 | f5:8 d5 | g5 bb5 | a5:6 g5:2 e5:4 c#5", 1.0)
    p.notes("strings", "f4:8 bb4 | g4 c5 | c5:12 a4:4 | a4 d5 f5:8 | d5 bb4 | d5 bb4 | eb5 g5 | e5 c#5", 0.8)
    p.notes("lead", "r:16 | r:8 c5:2 e5 g5 c6 | c6~:8 a5:4 e5 | r:16 | r:8 g5:2 bb5 d6 g5 | bb5~:12 a5:2 f5 | g5:4 bb5 eb6~:8 | e6^~:12 r:4", 0.8)
    p.comp("rhythm", "C:16", 38, 0.8)
    p.comp("bass", "R:4 5:2 o R:4 5:2 a", 26)
    p.arp("piano", "2:2 4 5 6 5 4 3 4", 48, 0.55, 5)
    p.beat(k="X---------x-----", s="--------X-------", b="x---x---x---x---", r="--x---x---x---x-")
    p.fill(8, 0, k="x---x---x---x---", t="1-1-2-2-3-3-4-44", s="x-x-x-x-x-x-x-xx")

    top = ("a5:4 d6~:6 e6:2 f6:4 | f6:3 e6:1 d6~:8 bb5:2 d6 | c6~:6 a5:2 c6:4 f6 | e6~:10 d6:2 c6 e6 | "
           "d6:4 g5:2 bb5 d6:4 g6 | f6:3 e6:1 c#6:4 a5:4 c#6 | d6:4 bb5:2 d6 e6:4 c6:2 e6 | f6:3 e6:1 d6~:12")
    p = s.part("climax", "Dm Bb F C Gm A Bb|C Dm")
    p.twin("lead", "lead2", top, 1.0)
    p.comp("rhythm", "C:4 M:2 M C:4 M:2 M | C:4 M:2 M C:4 C:4", 38)
    p.comp("bass", "R:2 R o R 5 R o a", 26)
    p.notes("strings_top", ("d5:2 a4 " * 4 + "| " + "d5 bb4 " * 4 + "| " + "c5 a4 " * 4 + "| " + "e5 c5 " * 4 + "| " + "d5 bb4 " * 4 + "| " + "e5 c#5 " * 4 + "| " + "f5 d5 " * 2 + "g5 e5 " * 2 + "| " + "f5 d5 " * 4), 0.9, 12)
    p.pad("strings", "C:16", 50, 70, 3)
    p.pad("organ", "C:16", 50, 72, 4, 0.7)
    p.beat(k="X-x---x-x-x---x-", s="----X-------X---", c="x-------x-------|x---------------", r="x-x-x-x-x-x-x-x-")
    p.fill(4, 8, k="x---x---", s="x--x--x-", t="-11-22-3")
    p.fill(8, 8, k="x-------", s="--------", c="x-------")

    p = s.part("rest", "Gm Dm/F Bb C Gm Dm Eb A")
    p.notes("piano", "bb4:4 d5 g5:8 | f5:6 e5:2 d5:8 | d5:4 f5 bb5:6 a5:2 | g5:12 e5:4 | bb4:4 d5 g5:4 a5 | f5:12 d5:4 | g5:8 bb5 | a5:16", 0.68)
    p.arp("clean", "0:2 2 3 4 3 5 4 3", 43, 0.85, 10)
    p.pad("strings", "C:16", 50, 72, 3, 0.7)
    p.comp("bass", "R:12 5:4", 26, 0.6)
    p.beat(False, r=("x-------x---o---|" * 6 + "x---x---x---x---|x-x-x-x-xxxxxxxx"), k=("----------------|" * 6 + "x---------------|x-------x-------"),
           t=("----------------|" * 7 + "--------1-2-3-4-"))
    return s


def select():
    """130 beats, E minor. A riff with holes in it, slapped bass, and organ on the wrong side of the beat."""
    s = Song("Pick Your Fight", 130, "e", swing=0.16, hall=(1.3, 0.5), wet=0.7, levels={"bass": -18.5, "rhythm": -19.0, "organ": -22.0, "drums": -17.0, "lead": -19.5})
    riff = "E2':1 r:2 e2.:1 g2' r a2:2 r:1 bb2 b2:2 e2.:1 d3 e3' r | E2':1 r:2 e2.:1 g2' r a2:2 r:1 a2 g2:2 e2.:1 x b2 d3"
    slap = "e1s:1 r:2 e2^:1 g1s r a1s:2 x:1 bb1s b1s:2 e1s:1 d2^ e2^ r | e1s:1 r:2 e2^:1 g1s r a1s:2 x:1 a1s g1s:2 e1s:1 x b1s d2^"
    stab = "r:4 C':1 r:5 C':1 r:3 C':2 | r:4 C':1 r:5 C':2 r:1 C':1 r:2"
    kick, snare, hats = "X--x--x---x--x--|X--x--x---x-----", "----X--o-o--X--o|----X--o-o--X-oo", "x-xxx-x-x-xxx-x-"

    p = s.part("bass and drums", "Em7*2")
    p.notes("bass", slap)
    p.beat(k=kick, s=snare, h=hats)

    s.from_here()
    p = s.part("riff", "Em7*8")
    p.notes("rhythm", riff)
    p.notes("bass", slap)
    p.pad("organ", stab, 59, 78, 4)
    p.beat(k=kick, s=snare, h=hats)
    p.fill(8, 8, k="x--x----", s="-X-Xx-xx", t="--------")

    hook = ("r:2 b4 d5:1 e5:3 r:2 e5:1 g5 e5:2 d5 | b4:3 a4:1 b4~:6 r:6 | r:2 b4 d5:1 e5:3 r:2 g5:1 a5 g5:2 e5 | g5:3 e5:1 d5~:6 r:6 | "
            "r:2 b4 d5:1 e5:3 r:2 e5:1 g5 a5:2 b5 | a5:3 g5:1 e5~:6 r:2 d5 e5 | g5^:4 e5:2 d5 b4 a4 g4 a4 | b4:3 d5:1 e5~:8 r:4")
    p = s.part("hook", "Em7*8")
    p.notes("lead", hook)
    p.notes("rhythm", riff, 0.85)
    p.notes("bass", slap)
    p.pad("organ", stab, 59, 78, 4)
    p.beat(k=kick, s=snare, h=hats, H="----------------|--------------x-")
    p.fill(8, 8, k="x--x----", s="----X-xx", t="11-2----")

    p = s.part("turn", "C D Em7 Em7 C D B7 B7")
    p.twin("lead", "lead2", "g5:3 e5 c5:2 e5:4 g5 | f#5:3 a5 f#5:2 d5~:8 | b5:3 g5 e5:2 g5:4 e5 | d5:2 e5 g5 e5~:6 r:4 | "
                            "g5:3 e5 c5:2 g5:4 a5 | a5:3 b5 a5:2 f#5:4 a5 | b5~:8 a5:2 f#5 d#5:4 | f#5:2 a5 b5~:8 r:4")
    p.comp("rhythm", "C':1 r:2 C':1 r:2 C:3 M:1 C:2 M:2 C:2 | C':1 r:2 C':1 r:2 C:3 M:1 C:2 x:1 x C:2", 40)
    p.comp("bass", "Rs:3 Rs:1 o^:2 Rs:2 r:1 Rs:1 5s:2 o^:1 x 5s:1 a^:1", 28)
    p.pad("organ", "C:6 C':2 r:2 C':2 r:2 C':2", 57, 76, 4)
    p.beat(k="X--x--x-X--x--x-", s="----X--o----X--o", r="x-x-x-x-x-x-x-x-", b="----------------|------x---x---x-")
    p.fill(8, 4, k="x---x---x---", s="-xx--xx-X-xx", t="------------")

    p = s.part("hook again", "Em7*8")
    p.twin("lead", "lead2", hook)
    p.notes("rhythm", riff)
    p.notes("bass", slap)
    p.pad("organ", stab, 62, 81, 4)
    p.beat(k=kick, s=snare, h=hats, H="----------------|--------------x-")

    p = s.part("break", "Em7*2 A7 B7")
    p.notes("bass", "e1s:1 x e2^ e1s g1s x d2^ e2^ a1s x bb1s b1s:2 d2^:1 e2^:2 | e1s:1 x e2^ e1s b1s x d2^ b1s a1s x g1s a1s bb1s b1s d2^ e2^ | "
                    "a1s:1 x a2^ a1s c#2s x g2^ a2^ e2s x c#2s a1s g1s e1s g1s g#1s | b1s:1 x b2^ b1s d#2s x a2^ b2^ f#2s:2 a2^ b2^ b1s", 1.0)
    p.pad("organ", "r:4 C':1 r:5 C':2 r:4 | r:4 C':1 r:5 C':2 r:4 | r:4 C':1 r:5 C':2 r:4 | r:4 C':1 r:3 C':2 C' C' C'", 59, 78, 4, 0.8)
    p.notes("rhythm", "r:4 x:1 x r:8 x:1 x | r:4 x:1 x r:8 x:1 x | r:4 x:1 x r:8 x:1 x | r:8 B2':2 B2' B2' B2'", 0.7)
    p.beat(k="X--x--x---x--x--", s="----X--o-o--X--o", h="x-xxx-x-x-xxx-x-")
    p.fill(4, 8, k="x-x-x-x-", s="X-X-X-XX", t="--------")
    return s


def airstrip():
    """165 beats, E minor. Loud, bluesy and sure of itself."""
    s = Song("Full Throttle", 165, "e", hall=(1.5, 0.5), wet=0.8, levels={"organ": -25.0})
    riff = "E2:2 e2. g2 e2. a2 bb2:1 a2 g2:2 e2. | e2.:2 e2. D3 e2. E3 e2. d3 b2 | E2:2 e2. g2 e2. a2 bb2:1 a2 g2:2 e2. | G2:3 A2 e2.:2 C3:3 B2 e2.:2"
    under = "e1:2 e1 g1 e1 a1 bb1:1 a1 g1:2 e1 | e1:2 e1 d2 e1 e2 e1 d2 b1 | e1:2 e1 g1 e1 a1 bb1:1 a1 g1:2 e1 | g1:3 a1 e1:2 c2:3 b1 e1:2"
    rock = dict(k="X-----x-x-x-----|x--x--x-x-----x-", s="----X-------X---")
    p = s.part("one guitar", "Em*4", "dorian")
    p.notes("rhythm", riff)
    p.notes("bass", under.split("|", 2)[2], bars=(3, 4))
    p.notes("lead", "r:8 b4:2 d5 e5 g5^", bars=(4, 4))
    p.beat(h="x---x---x---x---|x---x---x---x---|x-x-x-x-x-x-x-x-|x-x-x-x---------", k="----------------|----------------|X-----x-x-x-----|x-----x---------", s="----------------|----------------|----X-------X---|----X---xx-xx-xx",
           t="----------------|----------------|----------------|----------1--2--")

    s.from_here()
    p = s.part("riff", "Em*8", "dorian")
    p.notes("rhythm", riff)
    p.notes("bass", under)
    p.twin("lead", "lead2", "r:16 | r:8 e5:2 g5 a5:1 bb5 a5 g5 | e5~:12 r:4 | g5:3 a5 e5:2 b5:3 a5 g5:2", bars=(5, 8))
    p.beat(h="x-x-x-x-x-x-x-x-", **rock)
    p.fill(4, 8, k="x--x--x-", s="-xx-xx-X", t="--------")
    p.fill(8, 8, k="x-x-x-x-", s="x-------", t="-1122344")

    chug = "E2:2 e2. e2. e2. G2:3 A2 e2.:2 | e2.:2 e2. D3:3 E3 e2.:2 g2 a2 | E2:2 e2. e2. e2. G2:3 A2 e2.:2 | G2:4 g2.:2 g2. A2:4 a2.:2 a2."
    low = "e1:2 e1 e1 e1 g1:3 a1 e1:2 | e1:2 e1 d2:3 e2 e1:2 g1 a1 | e1:2 e1 e1 e1 g1:3 a1 e1:2 | g1:2 g1 b1 d2 a1 a1 c#2 e2"
    p = s.part("verse", "Em*3 G|A Em*3 G|A", "dorian")
    p.notes("lead", "r:4 b4:2 d5 e5~:8 | r:2 g5^:4 e5:2 d5 b4~:6 | r:4 b4:2 d5 e5:3 g5 a5:2 | g5:2 e5 d5:4 e5~:8 | "
                    "r:4 b4:2 d5 e5~:8 | r:2 g5^:4 a5:2 b5~:8 | a5:3 g5 e5:2 g5 e5 d5 b4 | d5:3 e5:1 e5~:8 r:4")
    p.notes("rhythm", chug)
    p.notes("bass", low)
    p.beat(h="x-x-x-x-x-x-x-x-", **rock)
    p = s.part("verse goes on", "Am*2 Em*2 C D B7*2", "dorian")
    p.notes("lead", "r:4 c5:2 e5 a5~:8 | g5:3 a5 g5:2 e5~:8 | r:4 b4:2 e5 g5~:8 | f#5:3 g5 f#5:2 e5~:8 | "
                    "r:4 c5:2 e5 g5:4 e5 | a5:6 f#5:2 d5:4 f#5 | b5~:12 a5:2 f#5 | d#5:4 f#5 a5 b5")
    p.comp("rhythm", "C:2 m m m C:3 C m:2 | m:2 m C:3 C m:2 m m", 40)
    p.comp("bass", "R:2 R R 5 R:3 R o:2 | R:2 R o:3 5 R:2 3 a", 28)
    p.pad("organ", "C:16", 55, 74, 3)
    p.beat(H="x-x-x-x-x-x-x-x-", **rock)
    p.fill(8, 0, k="x---x---x---x---", s="----x-------xxxx", t="1-1---2-2-3-----")

    p = s.part("before the chorus", "Am*2 C*2 D*2 B7*2", "dorian")
    p.twin("lead", "lead2", "e5~:16 | r:4 a5:4 c6 b5:2 a5 | g5~:16 | r:4 c5:4 e5 g5 | f#5~:12 g5:2 a5 | a5:4 f#5 d5 f#5 | b5~:12 a5:2 f#5 | d#5:2 f#5 a5 b5 d#6~:8")
    p.comp("rhythm", "C:8 r:2 C:2 C C | C:4 M:2 M M M M M", 40)
    p.comp("bass", "R:8 r:2 R R R | R:2 R R R 5 5 o a", 28)
    p.pad("organ", "C:16", 57, 76, 4, 0.9)
    p.beat(k="X---------x-x-x-|x---x---x---x---", s="--------X-------|--------X-------", b="x---x---x---x---")
    p.fill(8, 0, k="x-x-x-x-x-x-x-x-", s="x--x--x-xxxxxxxx")

    tune = ("e5:3 g5 b5~:10 | a5:3 g5 e5:4 g5:6 | d5:3 g5 b5~:10 | a5:3 b5 a5:4 f#5:6 | "
            "e5:3 g5 b5:4 e6~:6 | d6:3 c6 b5:2 g5~:8 | a5:3 b5 a5:2 f#5:4 a5 | b5~:10 a5:2 f#5 d#5")
    tune2 = ("e5:3 g5 b5~:10 | a5:3 g5 e5:4 g5:6 | d5:3 g5 b5~:10 | a5:3 b5 a5:4 f#5:6 | "
             "e6:3 d6 c6:2 b5:4 g5 | f#5:3 a5 d6:2 c6:4 a5 | b5:3 g5 e5~:10 | r:8 b4:2 d5 e5 g5")

    def chorus():
        for melody, chords in ((tune, "Em C G D Em C D B7"), (tune2, "Em C G D C D Em*2")):
            p = s.part("chorus", chords)
            p.twin("lead", "lead2", melody, 1.0)
            p.comp("rhythm", "C:3 C M:2 C:3 C M:2 | C:3 C M:2 M M C:2 M", 40)
            p.comp("bass", "R:3 R o:2 R 5 o a | R:3 R o:2 R 3 5 a", 28)
            p.pad("organ", "C:16", 57, 76, 4)
            p.beat(k="X-x---x-x-x---x-", s="----X-------X---", H="x-x-x-x-x-x-x-x-", c="----------------|----------------|x---------------|----------------")
            p.fill(8, 8, k="x---x---", s="x-xx----", t="----2234")
        return p

    chorus()

    p = s.part("riff again", "Em*4", "dorian")
    p.notes("rhythm", riff)
    p.notes("bass", under)
    p.beat(h="x-x-x-x-x-x-x-x-", **rock)
    p.fill(4, 8, k="x-x-x---", s="x-xx-xxx", t="--------")

    p = s.part("solo", "Em*2 A*2 Em*2 G D", "dorian")
    p.notes("wah", "e5^~:8 d5:2 b4 d5 e5 | g5^:4 g5^ e5:2 d5 b4~:4 | a4:1 b4 c#5 d5 e5 c#5 d5 e5 g5 e5 d5 e5 g5 a5 g5 a5 | b5^~:10 a5:2 g5 e5 | "
                   "b5:1 g5 e5 g5_ e5 d5 e5_ d5 b4 d5_ b4 a4 b4_ a4 g4 e4 | e4:1 g4 a4 b4 d5 e5 g5 a5 b5~:8 | d6^:4 b5:2 d6^:4 b5:2 g5:4 | a5:1 b5_ a5_ f#5 a5 f#5 d5 f#5 a5:4 d6~", 1.0)
    p.comp("rhythm", "C:2 m m C:3 m:1 C:2 m m", 40)
    p.comp("bass", "R:2 R 3 5 o:2 5 3 a", 28)
    p.beat(k="X--x--x-x-x-----", s="----X--o-o--X---", H="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="x---x---", s="--------", t="1-12-234")
    p = s.part("solo burns", "C*2 D*2 Em C D B7", "minor")
    p.notes("wah", "e6^~:8 d6:2 c6 b5 g5 | e5:1 g5 a5 c6 a5 g5 e5 g5 a5 c6 e6 c6 a5 g5 e5 c5 | d5:1 f#5 a5 d6 a5 f#5 d5 f#5 a5 d6 f#6 d6 a5:4 | "
                   "b5:4/3 a5_ f#5 a5 f#5_ d5 f#5 d5_ a4 d5 a4_ f#4 | e5:1 b4_ g4 b4 e5 b4_ g4 b4 g5 e5_ b4 e5 g5 e5_ b4 e5 | "
                   "e5:1 c5_ g4 c5 e5 c5_ g4 c5 g5 e5_ c5 e5 a5 e5_ c5 e5 | f#5:1 d5_ a4 d5 f#5 d5_ a4 d5 a5 f#5_ d5 f#5 d6 a5_ f#5 a5 | b5:1 f#5 d#5 f#5 b5 a5 f#5 d#5 b5^~:8", 1.0)
    p.comp("rhythm", "C:4 M:2 M C:4 M:2 M", 40)
    p.comp("bass", "R:2 R o R 5 R 3 a", 28)
    p.pad("organ", "C:16", 57, 76, 4)
    p.beat(k="X-x-x-x-x-x-x-x-", s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
    p.fill(8, 0, k="x-x-x-x-x-x-x-x-", s="x--xx--xx-xxx-xx")

    p = s.part("breakdown", "Em*2 G A Em*2 C B7", "dorian")
    p.notes("rhythm", "E2:4 r:2 e2.:1 e2. G2:4 r:2 bb2:1 a2 | E2:4 r:2 e2.:1 e2. D3:4 b2:2 a2 | G2:6 g2.:1 g2. B2:4 D3 | A2:6 a2.:1 a2. C#3:4 E3 | "
                      "E2:4 r:2 e2.:1 e2. G2:4 r:2 bb2:1 a2 | E2:4 r:2 e2.:1 e2. D3:4 b2:2 a2 | C3:8 G2:4 C3 | B2:4 B2 B2:2 B2 B2 B2")
    p.comp("bass", "R:4 r:2 R:1 R 3:4 5:2 a", 28)
    p.pad("organ", "C:16", 55, 74, 4, 1.0)
    p.notes("lead", "r:16 | r:8 b4:2 d5 e5:4 | b5^~:16 | a5:4 g5 e5 c#5 | r:16 | r:8 e5:2 g5 a5:4 | g5~:16 | d#5:4 f#5 b5~:8", 0.9)
    p.beat(k="X-----xxx-----x-", s="--------X-------", n="x---x---x---x---")
    p.fill(8, 0, k="x---x---x-x-x-x-", s="x---x---x-x-xxxx")

    p = s.part("once more", "Am C D B7", "minor")
    p.twin("lead", "lead2", "a5:4 c6 e6~:8 | d6:4 c6 g5~:8 | a5:4 d6 f#6~:8 | f#6:2 d#6 b5 a5 b5~:8")
    p.comp("rhythm", "C:2 M M M C M M M", 40)
    p.comp("bass", "R:2 R R R R R 5 a", 28)
    p.pad("organ", "C:16", 57, 76, 4, 0.9)
    p.beat(k="x-x-x-x-x-x-x-x-", s="x---x---x---x---|x---x---x---x---|x-x-x-x-x-x-x-x-|xxxxxxxxX-------")
    # The last bar hands over to the riff.
    chorus().fill(8, 0, k="x---x---x-x-x---", s="----x-------x-xx", t="--------1-2-3---")
    return s


def springs():
    """178 beats, B minor. Two guitars that try to outdo each other."""
    s = Song("Steam and Steel", 178, "b", hall=(2.0, 0.4), levels={"organ": -23.5})
    p = s.part("opening", "Bm G Em F#7", "harmonic")
    p.twin("lead", "lead2", "b5:1 a5_ b5 f#5 d5 f#5 b5 a5_ b5 f#5 d5 f#5 b5 c#6 d6 c#6 | b5:1 a5_ b5 g5 d5 g5 b5 a5_ b5 g5 d5 g5 b5 c#6 d6 e6 | "
                            "e6:1 d6_ e6 b5 g5 b5 e6 d6_ e6 b5 g5 b5 e6 d6 c#6 b5 | a#5:4 c#6 f#6~:8")
    p.comp("rhythm", "C:4 r:4 C:4 r:2 C:2 | C:4 r:4 C:4 r:2 C:2 | C:4 r:4 C:4 r:2 C:2 | C:4 C C:2 C C C", 35)
    p.comp("bass", "R:4 r:4 R:4 r:2 R:2 | R:4 r:4 R:4 r:2 R:2 | R:4 r:4 R:4 r:2 R:2 | R:4 R R:2 R R R", 28)
    p.pad("organ", "C:16", 57, 76, 4)
    p.beat(k="X-------x-----x-|X-------x-----x-|X-------x-----x-|x---x---x-x-x-x-", s="X-------X-----X-|X-------X-----X-|X-------X-----X-|X---X---xxxxxxxx", c="--------x-------|x-------x-------|x-------x-------|x---x-----------")

    s.from_here()
    gallop = "C:2 m:1 m m:2 m:1 m m:2 m:1 m m:2 m:1 m | C:2 m:1 m m:2 m:1 m C:2 m:1 m C:2 m:1 m"
    feet = "x-xxx-xxx-xxx-xx"
    theme = ("f#5:4 b5~:6 c#6:2 d6:4 | c#6:3 b5:1 a5:2 f#5 b5~:8 | b5:3 a5:1 g5:4 d5 g5 | a5~:6 g5:1 a5 b5:4 c#6 | "
             "d6~:6 c#6:2 b5:4 f#5 | a5~:6 b5:2 a5:4 f#5 | g5:3 a5:1 b5:4 e6~:8 | d6:2 c#6 b5 a#5 c#6~:8")
    theme2 = ("f#5:4 b5~:6 c#6:2 d6:4 | c#6:3 b5:1 a5:2 f#5 b5~:8 | d6:3 c#6:1 b5:4 g5 b5 | c#6~:6 b5:1 c#6 d6:4 e6 | "
              "f#6~:6 e6:2 d6:4 b5 | a5:4 d6 f#6 e6:2 d6 | e6:3 d6:1 b5:4 a#5 c#6 | b5~:12 r:4")
    p = s.part("theme", "Bm*2 G A Bm D Em F#7")
    p.twin("lead", "lead2", theme, 1.0)
    p.comp("rhythm", gallop, 35)
    p.comp("bass", "R:2 R:1 R R:2 R:1 R o:2 R:1 R 5:2 R:1 a", 28)
    p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="xxxxxxxx", s="x-xx-xxx")
    p = s.part("theme again", "Bm*2 G A Bm D Em|F#7 Bm")
    p.twin("lead", "lead2", theme2, 1.0)
    p.comp("rhythm", gallop, 35)
    p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 R:1 a", 28)
    p.pad("organ", "C:16", 57, 76, 4)
    p.beat(k=feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
    p.fill(8, 8, k="xxxxxxxx", s="--------", t="11223344")

    p = s.part("call and answer", "Bm*2 A*2 G*2 F#sus4 F#7", "harmonic")
    p.notes("lead", "f#5:3 b5 d6~:6 c#6:2 b5 | a5:3 b5:1 f#5~:8 r:4", bars=(1, 2))
    p.notes("lead2", "e5:3 a5 c#6~:6 b5:2 a5 | g5:2 a5 e5~:8 r:4", 1.05, bars=(3, 4))
    p.notes("lead", "d6:3 b5 g5:2 b5:4 d6 | c#6:2 b5 a5 b5~:6 r:4", bars=(5, 6))
    p.notes("lead2", "f#5:2 b5 c#6:4 f#6~:8 | e6:2 c#6 a#5 f#5 a#5:4 c#6", 1.05, bars=(7, 8))
    p.comp("rhythm", "m:2 m m m C:4 m:2 m | m:2 m C:4 C:4 m:2 m", 35)
    p.comp("bass", "R:2 R R 5 o:4 5:2 R | R:2 R o:4 5:4 3:2 a", 28)
    p.pad("organ", "r:2 C' r C' r C' r C'", 59, 78, 4)
    p.beat(k="X---x-x---x-x---", s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p = s.part("faster", "Bm*2 A*2 G*2 F#7*2", "harmonic")
    p.notes("lead", "b5:1 c#6 d6 c#6_ b5 a5 f#5 a5 b5:4 f#6 | e6:2 d6 c#6 d6 b5~:8", bars=(1, 2))
    p.notes("lead2", "a5:1 b5 c#6 b5_ a5 g5 e5 g5 a5:4 e6 | d6:2 c#6 b5 c#6 a5~:8", 1.05, bars=(3, 4))
    p.notes("lead", "g5:1 a5 b5 a5_ g5 f#5 d5 f#5 g5:4 d6 | c#6:2 b5 a5 b5 g5~:8", bars=(5, 6))
    p.twin("lead", "lead2", "c#6:2 d6:1 c#6 b5:2 a#5 b5:1 c#6 b5 a#5 f#5:4 | a#5:1 b5 c#6 d6 e6 f#6 e6 d6 c#6:4 f#6", bars=(7, 8))
    p.comp("rhythm", "m:2 m m m C:4 m:2 m | m:2 m C:4 C:4 m:2 m", 35)
    p.comp("bass", "R:2 R R 5 o:4 5:2 R | R:2 R o:4 5:4 3:2 a", 28)
    p.pad("organ", "r:2 C' r C' r C' r C'", 59, 78, 4)
    p.beat(k="X---x-x---x-x---", s="----X-------X--o", H="x-x-x-x-x-x-x-x-")
    p.fill(8, 0, k="x---x---x-x-x-x-", s="----x---x-xxx-xx", t="--------1----2--")

    p = s.part("climb", "Em F#m G A Em F#m G F#7", "harmonic")
    p.twin("lead", "lead2", "g5~:12 f#5:2 g5 | a5~:12 g5:2 a5 | b5~:12 a5:2 b5 | c#6~:16 | b5:4 g5 e5 g5 | c#6:4 a5 f#5 a5 | d6:4 b5 g5 b5 | c#6:2 e6 f#6~:12")
    p.comp("rhythm", "C:16 | C:16 | C:16 | C:16 | C:2 M M M C M M M | C:2 M M M C M M M | C:2 M M M C M M M | C:4 C C:2 C C C", 35)
    p.comp("bass", "R:12 5:4 | R:12 5:4 | R:12 5:4 | R:8 o:4 a | R:2 R R R R R R R | R:2 R R R R R R R | R:2 R R R R R R R | R:4 R R:2 R R R", 28)
    p.pad("organ", "C:16", 57, 78, 4, 0.95)
    p.beat(k="X---------------|X---------------|X---------------|X-----------x-x-|x-x-x-x-x-x-x-x-|x-x-x-x-x-x-x-x-|xxxxxxxxxxxxxxxx|x---x---x-x-x-x-",
           s="--------X-------|--------X-------|--------X-------|--------X---x-x-|x---x---x---x---|x---x---x---x---|x-x-x-x-x-x-x-x-|X---X---xxxxxxxx", b="x---x---x---x---|x---x---x---x---|x---x---x---x---|x---x-----------|----------------|----------------|----------------|----------------")

    rise = ("d5:4 g5:2 a5 b5~:8 | a5:3 b5:1 c#6:4 a5:2 e5:6 | c#5:4 f#5:2 a5 c#6~:8 | b5:3 a5:1 f#5:4 d5:2 f#5:6 | "
            "g5:4 b5:2 c#6 d6~:8 | c#6:3 d6:1 e6:4 c#6:2 a5:6 | f#6~:8 e6:2 d6 a5:4 | c#6:6 a#5:2 f#5:4 a#5")
    rise2 = ("d5:4 g5:2 a5 b5~:8 | a5:3 b5:1 c#6:4 e6:2 c#6:6 | c#6:4 a5:2 c#6 f#6~:8 | d6:3 c#6:1 b5:4 f#5:2 b5:6 | "
             "b5:4 g5:2 b5 e6~:8 | c#6:3 d6:1 c#6:2 a#5 c#6:4 e6 | d6:3 c#6:1 b5~:12 | r:4 f#5:2 a5 b5:4 d6")

    def chorus():
        for tune, chords in ((rise, "G A F#m Bm G A D F#7"), (rise2, "G A F#m Bm Em F#7 Bm Bm")):
            p = s.part("chorus", chords)
            p.twin("lead", "lead2", tune, 1.0)
            p.comp("rhythm", "C:4 M:2 M C:4 M:2 M | C:4 M:2 M M:2 M C:4", 35)
            p.comp("bass", "R:2 R o 5 R R 3 a", 28)
            p.pad("organ", "C:16", 57, 78, 4, 0.9)
            p.beat(k="xxxxxxxxxxxxxxxx", s="----X-------X---", r="x-x-x-x-x-x-x-x-", c="----------------|----------------|x---------------|----------------")
            p.fill(8, 8, k="xxxxxxxx", s="x-xxx---", t="-----234")

    chorus()

    p = s.part("organ solo", "Em*2 Bm*2 G A F#7*2", "harmonic")
    p.notes("solo_organ", "e5:2 g5:1 a5 b5:2 g5:1 b5 e6:4 d6:2 b5 | a5:1 b5 a5 g5 e5:2 g5 a5:1 b5 a5 g5 e5:4 | "
                          "b4:1 d5 f#5 b5 a5 f#5 d5 f#5 b5 a5 f#5 d5 b4 d5 f#5 a5 | b5:3 c#6:1 d6:4 c#6:2 b5 a5 f#5 | "
                          "g5:1 b5 d6 b5 g5 b5 d6 g6 f#6:2 d6 b5:4 | a5:1 c#6 e6 c#6 a5 c#6 e6 a6 g6:2 e6 c#6:4 | "
                          "f#6:2 e6:1 d6 c#6:2 a#5 f#5:1 a#5 c#6 e6 d6 c#6 b5 a#5 | f#5:2 a#5 c#6 e6 f#6:8", 1.0)
    p.comp("rhythm", "m:2 m:1 m m:2 m:1 m C:4 m:2 m", 35, 0.85)
    p.comp("bass", "R:2 5 o 5 3 5 R a", 28, 1.0)
    p.beat(k="X-----x-x-x-----", s="----X--o-o--X---", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="x---x---", s="xxxx--xx", t="----22--")

    p = s.part("duel", "Bm*2 G A Em*2 F#7*2", "harmonic")
    p.notes("lead", "b5^~:6 a5:2 f#5 d5 b4:4 | d5:1 e5 f#5 a5 f#5_ e5 d5 f#5 a5 b5 a5_ f#5 b5:4 | g5:4/3 b5 d6 g6 d6_ b5 g5 b5 d6 g6 d6_ b5 | a5:4/3 c#6 e6 a6 e6_ c#6 a5 c#6 e6 a6~:4", 1.05, bars=(1, 4))
    p.notes("lead2", "e6^~:8 b5:2 g5 a5 b5 | e6:1 d6 b5 g5 d6 b5 g5 e5 b5 g5 e5 d5 g5 e5 d5 b4 | a#4:1 c#5 e5 f#5 a#5 c#6 e6 f#6 e6 c#6 a#5 f#5 e5 c#5 a#4 c#5 | f#5:2 a#5 c#6 e6 f#6~:8", 1.1, bars=(5, 8))
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m m:2 m:1 m m:2 m:1 m", 35, 0.85)
    p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 R:1 a", 28)
    p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p = s.part("closer", "G A Bm*2 Em F#7 G A", "harmonic")
    p.notes("lead", "b5:1 g5 d5 g5 b5 g5 d6 b5 g6 d6 b5 d6 g6:4 | c#6:1 a5 e5 a5 c#6 a5 e6 c#6 a6 e6 c#6 e6 a6:4", 1.05, bars=(1, 2))
    p.notes("lead2", "f#6:3 d6 b5:2 c#6:1 d6 c#6_ b5 f#5:4 | b5:1 d6 f#6 d6 b5 f#5 b5 d6 b5 f#5 d5 f#5 b5:4", 1.1, bars=(3, 4))
    p.notes("lead", "e5:1 g5 b5 e6 b5 g5 e5 g5 b5 e6 g6 e6 b5:4 | c#6:1 a#5 f#5 a#5 c#6 e6 c#6 a#5 f#6~:8", 1.05, bars=(5, 6))
    p.notes("lead2", "d6:1 b5 g5 b5 d6 g6 d6 b5 a5 b5_ d6 b5 g5:4 | e6:1 c#6 a5 c#6 e6 a6 e6 c#6 b5 c#6_ e6 c#6 a5:4", 1.1, bars=(7, 8))
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m m:2 m:1 m m:2 m:1 m", 35, 0.85)
    p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 R:1 a", 28)
    p.pad("organ", "C:16", 57, 76, 4, 0.7)
    p.beat(k=feet, s="----X-------X---", H="x-x-x-x-x-x-x-x-")
    p = s.part("both at once", "Bm Em A D G C#dim F#7*2", "harmonic")
    p.twin("lead", "lead2", "f#6:1 d6 b5 d6 f#6 e6 d6 c#6 d6 b5 f#5 b5 d6 c#6 b5 a5 | g6:1 e6 b5 e6 g6 f#6 e6 d6 e6 b5 g5 b5 e6 d6 c#6 b5 | "
                            "e6:1 c#6 a5 c#6 e6 d6 c#6 b5 c#6 a5 e5 a5 c#6 b5 a5 g5 | f#6:1 d6 a5 d6 f#6 e6 d6 c#6 d6 a5 f#5 a5 d6 c#6 b5 a5 | "
                            "d6:1 b5 g5 b5 d6 c#6 b5 a5 b5 g5 d5 g5 b5 a5 g5 f#5 | e6:1 c#6 g5 c#6 e6 d6 c#6 b5 c#6 g5 e5 g5 c#6 b5 g5 e5 | "
                            "f#5:1 a#5 c#6 a#5 f#5 a#5 c#6 e6 c#6 a#5 c#6 e6 f#6 e6 c#6 a#5 | f#6^~:12 r:4", 1.05)
    p.comp("rhythm", "C:8 C | C C | C C | C C | C C | C C | C:2 C C C C C C C | C:4 C C:2 C C C", 35)
    p.comp("bass", "R:4 5 R 3:2 a | R:4 5 R 3:2 a | R:4 5 R 3:2 a | R:4 5 R 3:2 a | R:4 5 R 3:2 a | R:4 5 R 3:2 a | R:2 R R R R R R R | R:4 R R:2 R R R", 28)
    p.pad("organ", "C:16", 57, 78, 4, 0.9)
    p.beat(k="xxxxxxxxxxxxxxxx", s="----X-------X---", c="x-------x-------", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 0, k="x---x---x-x-x-x-", s="X---X---xxxxxxxx", c="x---x-----------")

    chorus()
    return s


def rooftop():
    """172 beats, C minor. A church organ and a harpsichord meet an amplifier."""
    s = Song("Midnight Toccata", 172, "c", hall=(3.2, 0.5), levels={"rhythm": -18.5, "strings": -22.0, "strings_top": -20.5, "pipes": -21.5, "harpsichord": -20.0})
    p = s.part("toccata", "Cm Ab Db G", "harmonic")
    p.notes("pipes", "c6:2 b5:1 c6 g5:2 eb5 c5:1 d5 eb5 f5 g5:4 | ab5:2 g5:1 ab5 eb5:2 c5 ab4:1 bb4 c5 d5 eb5:4 | f5:2 eb5:1 f5 db5:2 ab4 f5:1 eb5 db5 c5 db5:4 | d5:1 b4 g4 b4 d5 f5 d5 b4 g5:8", 1.0)
    p.comp("pipes", "R:16", 36, 1.0)
    p.comp("rhythm", "C:8 r | C:8 r | C:8 r | C:4 C C:2 C C C", 36)
    p.comp("bass", "R:8 r | R:8 r | R:8 r | R:4 R R:2 R R R", 24 + 4)
    p.beat(k="X---------------|X---------------|X---------------|x---x---x-x-x-x-", s="X---------------|X---------------|X---------------|X---X---xxxxxxxx", c="----------------|x---------------|x---------------|x---x-----------", t="--------------44|------------3344|--------11223344|----------------")

    s.from_here()
    riff = ("C2:2 c2.:1 c2. eb2:2 c2.:1 c2. f#2:2 g2 c2.:1 c2. eb2:2 | c2.:2 c2.:1 c2. g2:2 c2.:1 c2. ab2:2 g2 f2 eb2 | "
            "Ab2:4 ab2.:1 ab2. ab2.:2 Ab2:4 c3:2 eb3 | G2:4 g2.:1 g2. g2.:2 b2 d3 f3 g3")
    under = ("c2:2 c2:1 c2 eb2:2 c2:1 c2 f#2:2 g2 c2:1 c2 eb2:2 | c2:2 c2:1 c2 g2:2 c2:1 c2 ab2:2 g2 f2 eb2 | "
             "ab1:4 ab1:1 ab1 ab1:2 ab1:4 c2:2 eb2 | g1:4 g1:1 g1 g1:2 b1 d2 f2 g2")
    feet = "x-xxx-xxx-xxx-xx"
    p = s.part("riff", "Cm*2 Ab G Cm*2 Ab G", "harmonic")
    p.notes("rhythm", riff)
    p.notes("bass", under)
    p.notes("strings_top", "c5':2 c5' eb5' c5' f#5' g5' c5' eb5' | c5':2 c5' g5' c5' ab5' g5' f5' eb5' | ab5:4 eb5 c5 eb5 | g5:4 d5 b4:2 d5 f5 g5", 0.9)
    p.notes("pipes", "g5:16 | c6:16 | c6:16 | b5:16", 0.8, bars=(5, 8))
    p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p.fill(4, 8, k="xxxxxxxx", s="x-xx-x--", t="------34")
    p.fill(8, 8, k="xxxxxxxx", s="--------", t="11223344")

    fall = "Cm G/B Bb F/A Ab Eb/G Fm G"
    theme = ("g5:4 c6~:6 d6:2 eb6:4 | d6:3 c6:1 b5:4 g5:2 b5:6 | f5:4 bb5~:6 c6:2 d6:4 | c6:3 bb5:1 a5:4 f5:2 a5:6 | "
             "eb5:4 ab5 c6 bb5:2 ab5 | g5:4 bb5 eb6~:8 | d6:2 c6 ab5 f5 c6:4 ab5 | b5:4 d6 g6~:8")
    theme2 = ("eb6:4 c6:2 d6 eb6~:8 | d6:3 eb6:1 d6:2 b5 g5~:8 | d6:4 bb5:2 c6 d6~:8 | c6:3 d6:1 c6:2 a5 f5~:8 | "
              "c6:2 ab5 eb5 ab5 c6:4 eb6 | eb6:3 d6:1 bb5:4 g5 bb5 | ab5:2 c6 f6 eb6 d6 c6 ab5 f5 | g5:2 b5 d6 f6 g6~:8")
    p = s.part("theme", fall, "harmonic")
    p.notes("lead", theme, 1.0)
    p.arp("harpsichord", "3:1 5 4 5 3 5 4 5 2 4 3 4 2 4 3 4", 55, 0.8)
    p.comp("rhythm", "C:4 m:2 m:1 m C:4 m:2 m:1 m", 36)
    p.comp("bass", "R:2 R o R 5 R o a", 28)
    p.pad("strings", "C:16", 55, 74, 3)
    p.beat(k="X---x-x-x---x-x-", s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="x-x-x-x-", s="x-xxx-xx")
    p = s.part("theme answers", fall, "harmonic")
    p.twin("lead", "lead2", theme2, 1.0)
    p.arp("harpsichord", "3:1 5 4 5 3 5 4 5 2 4 3 4 2 4 3 4", 60, 0.8)
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m C:2 m:1 m m:2 m:1 m", 36)
    p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 a", 28)
    p.pad("strings", "C:16", 55, 74, 3)
    p.pad("pipes", "C:16", 60, 79, 3, 0.6)
    p.beat(k=feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
    p.fill(8, 0, k="x---x---xxxxxxxx", s="----x---x-xx-xx-", t="--------------44")

    p = s.part("organ", "Cm Db G Cm Fm Cm Ddim G", "harmonic")
    p.notes("pipes", "c5:1 eb5 g5 c6 eb5 g5 c6 eb6 g5 c6 eb6 c6 g5 eb5 c5 g4 | db5:1 f5 ab5 db6 f5 ab5 db6 f6 ab5 db6 f6 db6 ab5 f5 db5 ab4 | "
                      "b4:1 d5 g5 b5 d5 g5 b5 d6 g5 b5 d6 b5 g5 f5 d5 b4 | c5:4 eb5 g5:8 | f5:1 ab5 c6 f6 ab5 c6 f6 ab6 c6 f6 ab6 f6 c6 ab5 f5 c5 | "
                      "eb5:1 g5 c6 eb6 g5 c6 eb6 g6 c6 eb6 g6 eb6 c6 g5 eb5 c5 | d5:1 f5 ab5 d6 f5 ab5 d6 f6 ab5 d6 f6 d6 ab5 f5 d5 ab4 | g5:4 b5 d6 g6", 1.05)
    p.comp("pipes", "R:16", 36, 1.0)
    p.comp("rhythm", "C:4 r:2 m:1 m C:4 r:2 m:1 m", 36)
    p.comp("bass", "R:4 r:2 R:1 R R:4 r:2 R:1 a", 28)
    p.pad("strings", "C:16", 55, 74, 3, 0.8)
    p.beat(k="xxxxxxxxxxxxxxxx", s="--------X-------", n="x-------x-------")
    p.fill(8, 0, k="x---x---x---x---", s="x---x---x---xxxx", c="x---x---x---x---")

    p = s.part("harpsichord", "Cm Fm Bb Eb Ab Fm G G", "harmonic")
    p.notes("harpsichord", "c5:1 d5 eb5 f5 g5 eb5 c5 eb5 g5 ab5 g5 f5 eb5 d5 c5 b4 | c5:1 ab4 f4 ab4 c5 f5 ab5 f5 c5 ab4 c5 f5 ab5 g5 f5 eb5 | "
                            "d5:1 f5 bb5 f5 d5 f5 bb5 f5 d5 c5 bb4 c5 d5 eb5 f5 d5 | eb5:1 g5 bb5 g5 eb5 g5 bb5 g5 eb5 d5 c5 d5 eb5 f5 g5 eb5 | "
                            "c5:1 eb5 ab5 eb5 c5 eb5 ab5 eb5 c5 bb4 ab4 bb4 c5 d5 eb5 c5 | ab4:1 c5 f5 c5 ab4 c5 f5 c5 ab4 g4 f4 g4 ab4 bb4 c5 ab4 | "
                            "b4:1 d5 g5 d5 b4 d5 g5 d5 b4 a4 g4 a4 b4 c5 d5 b4 | g5:2 f5:1 eb5 d5:2 c5:1 b4 g4:8", 1.0, 12)
    p.comp("harpsichord", "R:4 o 5 3", 43, 0.9)
    p.comp("bass", "R:4 o 5 a", 28, 0.7)
    p.pad("strings", "C':4 C' C' C'", 55, 74, 3, 0.9)
    p.beat(k="X-------x-------", h="x---x---x---x---|x---x---x---x-x-")
    p.fill(8, 0, k="x---x---x-x-x-x-", s="--------x-x-xxxx")

    p = s.part("trading", fall, "harmonic")
    p.notes("harpsichord", "c5:1 eb5 g5 c6 g5 eb5 c5 eb5 g5 c6 eb6 c6 g5 eb5 g5 c6 | b5:1 g5 d5 g5 b5 d6 b5 g5 d5 g5 b5 d6 g5:4", 1.1, 12, bars=(1, 2))
    p.notes("lead", "d6:1 bb5 f5 bb5 d6 bb5 f5 d5 f5 bb5 d6 f6 d6 bb5 f5 bb5 | c6:1 a5 f5 a5 c6 f6 c6 a5 f5 a5 c6 a5 f5:4", 1.0, bars=(3, 4))
    p.notes("strings_top", "c6:1 ab5 eb5 ab5 c6 eb6 c6 ab5 eb5 ab5 c6 eb6 ab6:4 | g6:1 eb6 bb5 eb6 g6 eb6 bb5 g5 bb5 eb6 g6 bb6 g6:4", 1.1, bars=(5, 6))
    p.notes("pipes", "ab5:1 g5 f5 eb5 f5 c5 ab4 c5 f5 g5 ab5 bb5 c6 ab5 f5 c5 | b5:1 a5 g5 f5 g5 d5 b4 d5 g5:8", 1.1, bars=(7, 8))
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m m:2 m:1 m C:2 m:1 m", 36, 0.85)
    p.comp("bass", "R:2 R:1 R R:2 R:1 R o:2 R:1 R 5:2 a", 28)
    p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
    p = s.part("trading faster", fall, "harmonic")
    p.notes("harpsichord", "g5:1 eb5 c5 eb5 g5 c6 g5 eb5 c5 eb5 g5 c6 eb6 c6 g5 eb5", 1.1, 12, bars=(1, 1))
    p.notes("lead", "d6:1 b5 g5 b5 d6 g6 d6 b5 g5 b5 d6 b5 g5 d5 g5 b5", 1.0, bars=(2, 2))
    p.notes("strings_top", "f6:1 d6 bb5 d6 f6 d6 bb5 f5 bb5 d6 f6 d6 bb5 f5 bb5 d6", 1.1, bars=(3, 3))
    p.notes("lead", "c6:1 a5 f5 a5 c6 f6 c6 a5 f5 a5 c6 a5 f5 c5 f5 a5", 1.0, bars=(4, 4))
    p.notes("harpsichord", "eb5:1 c5 ab4 c5 eb5 ab5 eb5 c5 ab4 c5 eb5 ab5 c6 ab5 eb5 c5", 1.1, 12, bars=(5, 5))
    p.notes("lead", "eb6:1 bb5 g5 bb5 eb6 g6 eb6 bb5 g5 bb5 eb6 bb5 g5 eb5 g5 bb5", 1.0, bars=(6, 6))
    both = "f5:1 ab5 c6 f6 c6 ab5 f5 ab5 c6 ab5 f5 ab5 c6 d6 eb6 f6 | g6:4 d6:2 b5 g5~:8"
    p.twin("lead", "lead2", both, 1.0, bars=(7, 8))
    p.notes("harpsichord", both.replace("~", ""), 1.0, 12, bars=(7, 8))
    p.notes("strings_top", both.replace("~", ""), 1.0, bars=(7, 8))
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m m:2 m:1 m C:2 m:1 m", 36, 0.85)
    p.comp("bass", "R:2 R:1 R R:2 R:1 R o:2 R:1 R 5:2 a", 28)
    p.beat(k=feet, s="----X-------X---", H="x-x-x-x-x-x-x-x-")
    p.fill(8, 0, k="x---x---xxxxxxxx", s="X---X---xxxxxxxx", c="x---x-----------")

    grand = ("c6~:6 bb5:2 ab5:4 eb5 | d6~:6 c6:2 bb5:4 f5 | bb5:4 d6 g6~:8 | f6:3 eb6:1 d6:2 c6 eb6~:8 | ab5:4 c6 f6~:8 | eb6:3 d6:1 c6:2 bb5 d6~:8 | g6~:12 f6:2 eb6 | d6~:6 b5:2 g5:4 b5",
             "c6~:6 eb6:2 ab6~:8 | g6:3 f6:1 d6:4 bb5 d6 | bb5:4 d6 g6~:8 | f6:3 eb6:1 d6:2 c6 g5~:8 | ab5:4 c6 eb6 f6 | d6:4 f6 g6~:8 | eb6~:6 d6:2 c6~:8 | b5:4 d6 g5~:8")
    for tune, chords in zip(grand, ("Ab Bb Gm Cm Fm Bb Eb G", "Ab Bb Gm Cm Fm G Cm G")):
        p = s.part("cathedral", chords, "harmonic")
        p.twin("lead", "lead2", tune, 1.0)
        p.pad("pipes", "C:16", 55, 79, 4, 0.8)
        p.comp("pipes", "R:16", 36, 1.0)
        p.arp("strings_top", "6:2 5 4 5 6 5 4 5", 55, 0.8)
        p.pad("strings", "C:16", 55, 74, 3)
        p.comp("rhythm", "C:8 C:4 M:2 M | C:8 C:4 C", 36)
        p.comp("bass", "R:6 R:2 o:4 5:2 a", 28)
        p.beat(k="X-----x-x-xxxxxx", s="--------X-------", c="x---------------", b="x---x---x---x---")
        p.fill(8, 0, k="x---x---x-x-xxxx", s="----x---x-xxx-xx", t="------3----4----")

    turn = "Cm Fm Bb Eb Ab Ddim G Cm"
    p = s.part("solo", turn, "harmonic")
    p.notes("lead", "g5^~:6 eb5:2 c5 d5 eb5 f5 | ab5:1 g5_ f5 ab5 g5_ f5 eb5 g5 f5_ eb5 d5 f5 eb5_ d5 c5 eb5 | d5:1 f5 bb5 d6 bb5 f5 d5 f5 bb5 d6 f6 d6 bb5:4 | g6^~:8 f6:2 eb6 d6 bb5 | "
                    "c6:1 eb6 ab5 c6 eb5 ab5 c5 eb5 ab4 c5 eb5 ab5 c6:4 | d5:1 f5 ab5 d6 ab5 f5 d5 f5 ab5 d6 f6 d6 ab6:4 | g6:1 f6 d6 b5 f6 d6 b5 g5 d6 b5 g5 f5 b5 g5 f5 d5 | c5:2 eb5 g5 c6 eb6~:8", 1.05)
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m C:2 m:1 m C:2 m", 36, 0.85)
    p.comp("bass", "R:2 R o R 5 3 5 a", 28)
    p.pad("strings", "C:16", 55, 74, 3)
    p.beat(k=feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="xxxxxxxx", s="x-xx----", t="----1234")
    p = s.part("solo for two", turn, "harmonic")
    p.twin("lead", "lead2", "c6:1 b5_ c6 d6 eb6 d6_ c6 b5 c6 g5 eb5 g5 c6 d6 eb6 c6 | f6:1 eb6_ f6 c6 ab5 c6 f6 g6 ab6 g6_ f6 eb6 f6 c6 ab5 c6 | "
                            "d6:1 c6_ d6 bb5 f5 bb5 d6 eb6 f6 eb6_ d6 c6 d6 bb5 f5 bb5 | eb6:1 d6_ eb6 bb5 g5 bb5 eb6 f6 g6 f6_ eb6 d6 eb6 bb5 g5 bb5 | "
                            "c6:1 bb5_ c6 ab5 eb5 ab5 c6 d6 eb6 d6_ c6 bb5 c6 ab5 eb5 ab5 | ab5:1 g5_ ab5 f5 d5 f5 ab5 b5 d6 b5 ab5 f5 ab5 f5 d5 f5 | "
                            "g5:1 b5 d6 g6 d6 b5 g5 b5 d6 g6 f6 d6 b5 d6 b5 g5 | c6~:12 r:4", 1.05)
    p.comp("rhythm", "C:4 C M:2 M C:4", 36)
    p.comp("bass", "R:2 R o R 5 3 5 a", 28)
    p.pad("strings", "C:16", 55, 74, 3)
    p.pad("pipes", "C:16", 60, 79, 3, 0.7)
    p.beat(k="xxxxxxxxxxxxxxxx", s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
    p.fill(8, 8, k="xxxxxxxx", s="x-xx-xxx")

    for i, tune in enumerate((theme, theme2)):
        p = s.part("theme returns", fall, "harmonic")
        p.twin("lead", "lead2", tune, 1.0)
        p.arp("harpsichord", "3:1 5 4 5 3 5 4 5 2 4 3 4 2 4 3 4", 60, 0.8)
        p.comp("rhythm", "C:2 m:1 m m:2 m:1 m C:2 m:1 m m:2 m:1 m", 36)
        p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 a", 28)
        p.pad("strings", "C:16", 55, 74, 3)
        p.pad("pipes", "C:16", 60, 79, 3, 0.7)
        p.comp("pipes", "R:16", 36, 0.8)
        p.beat(k="xxxxxxxxxxxxxxxx" if i else feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
        p.fill(8, 8, k="xxxxxxxx", s="x-xxx-xx" if i == 0 else "X-X-X-XX")
    return s


def hospital():
    """176 beats, D minor. A pulse, a siren, and once, for a moment, no pulse at all."""
    s = Song("Code Red", 176, "d", hall=(1.7, 0.5), wet=0.9, levels={"organ": -24.0, "strings": -23.0, "strings_top": -21.0, "piano": -20.0})
    p = s.part("pulse", "Dm*4", "harmonic")
    p.notes("piano", "a6.:4 r a6. r", 0.9)
    p.comp("rhythm", "r:16 | r:16 | m:2 m m m m m m m | m:2 m m m C C C C", 38)
    p.comp("bass", "R:2 r:6 R:2 r:6 | R:2 r:6 R:2 r:6 | R:2 R R R R R R R | R:2 R R R R R R R", 26)
    p.beat(False, k="x-x-----x-x-----|x-x-----x-x-----|x-x-----x-x-----|x---x---x-x-x-x-", s="----------------|----------------|--------x-x-x-x-|x-x-x-x-xxxxxxxx", c="----------------|----------------|----------------|--------x-------")

    s.from_here()
    riff = ("D2:2 d2.:1 d2. f2:2 d2.:1 d2. a2:2 g#2 d2.:1 d2. f2:2 | D2:2 d2.:1 d2. g#2:2 d2.:1 d2. a2:2 f2 e2 c#2 | "
            "Bb2:4 bb2.:1 bb2. bb2.:2 Bb2:4 d3:2 f3 | A2:4 a2.:1 a2. a2.:2 c#3 e3 g3 a3")
    under = ("d1:2 d1:1 d1 f1:2 d1:1 d1 a1:2 g#1 d1:1 d1 f1:2 | d1:2 d1:1 d1 g#1:2 d1:1 d1 a1:2 f1 e1 c#2 | "
             "bb1:4 bb1:1 bb1 bb1:2 bb1:4 d2:2 f2 | a1:4 a1:1 a1 a1:2 c#2 e2 g2 a2")
    feet = "x-xxx-xxx-xxx-xx"

    def main_riff(top):
        p = s.part("riff", "Dm*2 Bb A Dm*2 Bb A", "harmonic")
        p.notes("rhythm", riff)
        p.notes("bass", under)
        if top:
            p.notes("strings_top", "d5':2 d5' f5' d5' a5' g#5' d5' f5' | d5':2 d5' g#5' d5' a5' f5' e5' c#5' | bb5:4 f5 d5 f5 | a5:4 e5 c#5:2 e5 g5 a5", 0.9)
        p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
        p.fill(4, 8, k="xxxxxxxx", s="x-xx-x--", t="------34")
        p.fill(8, 8, k="xxxxxxxx", s="--------", t="11223344")

    tune = ("a5:3 d6 f6~:6 e6:2 d6 | e6:3 c6 g5~:6 a5:2 bb5 | d6:3 bb5 f5~:6 g5:2 a5 | a5:6 f5:2 c6~:8 | "
            "bb5:3 d6 g6~:6 f6:2 e6 | f6:3 d6 a5~:6 g5:2 f5 | g5:3 bb5 e6:4 d6:2 bb5 g5 | a5~:8 c#6:4 e6")
    tune2 = ("a5:3 d6 f6~:6 e6:2 d6 | e6:3 c6 g5~:6 a5:2 bb5 | d6:3 bb5 f5~:6 g5:2 a5 | c6:6 a5:2 f6~:8 | "
             "g6:3 f6 d6:2 bb5:4 d6 | e6:3 c#6 a5:2 g5:4 e5 | f5:2 e5 d5~:12 | r:8 a4:2 d5 f5 a5")

    def theme(second_feet):
        p = s.part("theme", "Dm C Bb F Gm Dm Edim A")
        p.twin("lead", "lead2", tune, 1.0)
        p.comp("rhythm", "C:2 m:1 m m:2 m:1 m C:2 m:1 m C:2 m:1 m", 38)
        p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 a", 26)
        p.pad("organ", "C:16", 57, 76, 4)
        p.beat(k=feet, s="----X-------X---", h="x-x-x-x-x-x-x-x-")
        p.fill(8, 8, k="xxxxxxxx", s="x-xx-xxx")
        p = s.part("theme goes on", "Dm C Bb F Gm A Dm*2")
        p.twin("lead", "lead2", tune2, 1.0)
        p.comp("rhythm", "C:2 m:1 m m:2 m:1 m C:2 m:1 m C:2 m:1 m", 38)
        p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 a", 26)
        p.pad("organ", "C:16", 57, 76, 4)
        p.pad("strings", "C:16", 55, 74, 3)
        p.beat(k=second_feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
        p.fill(8, 8, k="xxxxxxxx", s="X-X-X-XX")

    main_riff(False)
    theme(feet)

    p = s.part("siren", "Dm*2 Bb*2 Gm*2 A*2")
    p.notes("strings_top", "d6:4 a5 d6 a5 | d6:4 a5 d6 a5 | d6:4 bb5 d6 bb5 | d6:4 bb5 d6 bb5 | d6:4 g5 d6 g5 | d6:4 g5 d6 g5 | e6:4 a5 e6 a5 | e6:4 a5 e6 a5", 1.0)
    p.notes("wah", "f5^~:12 e5:2 d5 | a5~:16 | bb5~:12 a5:2 g5 | f5~:16 | g5~:8 bb5:4 d6 | d6:6 c6:2 bb5:4 g5 | a5~:12 g5:2 e5 | c#6~:8 e6:4 g6", 0.95)
    p.comp("rhythm", "C:6 m:2 C:4 r:2 m:1 m | C:6 m:2 C:2 C C:4", 38)
    p.comp("bass", "R:6 R:2 5:4 r:2 R:1 R | R:6 R:2 5:2 5 o:2 a", 26)
    p.beat(k="X-----x-x-----xx|X-----x-x-x-----", s="--------X-------", n="x---x---x---x---")
    p.fill(8, 0, k="x---x---x-x-x-x-", s="x---x---x-x-xxxx")

    main_riff(True)

    p = s.part("bridge", "Bb C Dm*2 Bb C A*2")
    p.notes("lead", "d5:4 f5 bb5~:8 | c6:4 g5 e5~:8 | f5:4 a5 d6:6 e6:2 | f6~:8 e6:2 d6 a5:4", 1.0, bars=(1, 4))
    p.twin("lead", "lead2", "f6:4 d6 bb5~:8 | g6:4 e6 c6~:8 | c#6:4 e6 a5:6 b5:2 | c#6:4 e6 g6 e6", 1.0, bars=(5, 8))
    p.comp("rhythm", "C:3 C M:2 C:3 C M:2", 38)
    p.comp("bass", "R:3 R o:2 R:3 R 5:2", 26)
    p.pad("strings", "C:16", 55, 74, 3)
    p.arp("piano", "2:2 4 5 6 5 4 3 4", 50, 0.6, 4)
    p.beat(k="X-----x-x-x-----", s="----X-------X---", b="x---x---x---x---", H="x---x---x---x---")
    p.fill(8, 0, k="x---x---xxxxxxxx", s="x---x---x-xxx-xx", t="------------1-2-")

    p = s.part("operation", "Dm*2 Gm*2 C*2 F A", "harmonic")
    p.notes("lead", "d5:1 f5 a5 d6 a5 f5 d5 f5 a5 d6 f6 d6 a5:4 | d6:4/3 f6_ d6 a5 d6_ a5 f5 a5_ f5 d5 f5_ d5 | "
                    "g5:1 bb5 d6 g6 d6 bb5 g5 bb5 d6 g6 d6 bb5 d6:4 | bb5:4/3 d6_ bb5 g6 d6_ bb5 d6 bb5_ g5 bb5 g5_ d5 | "
                    "c5:1 e5 g5 c6 g5 e5 c5 e5 g5 c6 e6 c6 g5:4 | e6:2 c6 g6 e6 c6:1 d6 e6 c6 g5:4 | "
                    "f5:1 a5 c6 f6 c6 a5 f5 a5 c6 f6 a6 f6 c6:4 | a6^~:8 g6:2 e6 c#6 a5", 1.05)
    p.comp("rhythm", "m:2 m:1 m m:2 m:1 m C:4 m:2 m", 38, 0.85)
    p.comp("bass", "R:2 5 o 5 3 5 R a", 26, 1.0)
    p.arp("harpsichord", "3:1 5 4 5 3 5 4 5 2 4 3 4 2 4 3 4", 55, 0.7)
    p.beat(k=feet, s="----X-------X---", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 8, k="xxxxxxxx", s="xxxx--xx", t="----22--")
    p = s.part("both hands", "Bb Gm Edim A Dm Bb A*2", "harmonic")
    p.twin("lead", "lead2", "bb5:1 f5 d5 f5 bb5 c6 d6 bb5 f6:4 d6 | bb5:1 g5 d5 g5 bb5 c6 d6 bb5 g6:4 d6 | g5:1 bb5 e6 bb5 g5 bb5 e6 g6 e6:4 bb5 | a5:1 c#6 e6 c#6 a5 c#6 e6 g6 e6:4 c#6 | "
                            "f6:1 d6 a5 d6 f6 e6 d6 a5 d6 a5 f5 a5 d6:4 | f6:1 d6 bb5 d6 f6 e6 d6 bb5 d6 bb5 f5 bb5 d6:4 | e6:2 c#6 a5 c#6 e6 g6 e6 c#6 | a6^~:12 r:4", 1.05)
    p.comp("rhythm", "C:2 m:1 m m:2 m:1 m m:2 m:1 m C:2 m:1 m", 38, 0.9)
    p.comp("bass", "R:2 R:1 R o:2 R:1 R 5:2 R:1 R 3:2 R:1 a", 26)
    p.pad("organ", "C:16", 57, 76, 4, 0.8)
    p.beat(k="xxxxxxxxxxxxxxxx", s="----X-------X---", c="x-------x-------", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 0, k="X---X---X---X---", s="X---X---X---X---", c="x---x---x---x---")

    # The pulse gets slower and stops. Then everybody comes back at once.
    p = s.part("no pulse", "Dm*2 A*2", "harmonic")
    p.notes("piano", "a6.:4 r a6. r | a6.:4 r:12 | r:16 | r:16", 1.0)
    p.notes("strings_top", "r:16 | r:8 a5~:8 | a5~:16 | a5:8 c#6:4 e6", 1.0)
    p.comp("bass", "R:2 r:6 R:2 r:6 | R:2 r:14 | r:16 | R:2 R R R R R R R", 26)
    p.comp("rhythm", "r:16 | r:16 | r:16 | m:2 m m m C C C C", 38)
    p.beat(k="x-x-----x-x-----|x-x-------------|----------------|x---x---x-x-x-x-", s="----------------|----------------|----------------|x---x-x-xxxxXXXX", t="----------------|----------------|------------1122|----------------")

    theme("xxxxxxxxxxxxxxxx")
    return s


def arena():
    """126 beats, C sharp minor. Two stomps and a clap, and the whole hall sings along."""
    s = Song("Main Event", 126, "c#", swing=0.08, hall=(2.8, 0.5), levels={"organ": -23.0, "drums": -16.5, "rhythm": -17.5})
    stomp = {"k": "X-X-----X-X-----", "s": "----X-------X---"}
    p = s.part("the lights go out", "C#m*4")
    p.pad("organ", "C:16", 52, 72, 3, 0.8)
    p.notes("rhythm", "r:16 | r:16 | C#2:16 | C#2:8 B1:4 C#2")
    p.comp("bass", "r:16 | r:16 | R:16 | R:8 R:4 R", 28)
    p.beat(False, k=stomp["k"], s="----X-------X---|----X-------X---|----X-------X---|----X---X-X-XXXX")

    s.from_here()
    riff = ("C#2:4 r:2 c#2.:2 E2:4 F#2:2 E2 | C#2:4 r:2 c#2.:2 B2:4 G#2:2 E2 | C#2:4 r:2 c#2.:2 E2:4 F#2:2 G#2 | B1:4 b1.:2 b1. B1:4 D#2:2 F#2 | "
            "C#2:4 r:2 c#2.:2 E2:4 F#2:2 E2 | C#2:4 r:2 c#2.:2 B2:4 G#2:2 E2 | A2:4 a2.:2 a2. A2:4 B2:2 A2 | G#2:4 g#2.:2 g#2. G#2:2 G#2 C3 D#3")
    under = ("c#2:4 r:2 c#2 e2:4 f#2:2 e2 | c#2:4 r:2 c#2 b1:4 g#1:2 e1 | c#2:4 r:2 c#2 e2:4 f#2:2 g#2 | b1:4 b1:2 b1 b1:4 d#2:2 f#2 | "
             "c#2:4 r:2 c#2 e2:4 f#2:2 e2 | c#2:4 r:2 c#2 b1:4 g#1:2 e1 | a1:4 a1:2 a1 a1:4 b1:2 a1 | g#1:4 g#1:2 g#1 g#1 g#1 c2 d#2")

    def main_riff():
        p = s.part("riff", "C#m*3 B C#m*2 A G#7")
        p.notes("rhythm", riff)
        p.notes("bass", under)
        p.beat(k="X---x-x-----x---", s="----X-------X---", H="x---x---x---x---", h="--x---x---x---x-")
        p.fill(4, 8, k="x-x-x---", s="----x-xx")
        p.fill(8, 0, k="x---x---x-x-x---", s="----X-------x-xx", t="--------1-2-3---")

    main_riff()
    p = s.part("walking in", "C#m*2 B C#m*3 A G#7")
    p.notes("wah", "r:4 g#5:2 b5 c#6~:8 | r:2 b5:2 g#5 f#5:1 e5 c#5~:8 | f#5:3 d#5 f#5:2 b5~:8 | g#5:2 e5 c#5:4 r:8 | "
                   "r:4 g#5:2 b5 c#6:3 e6 c#6:2 | b5:2 c#6 b5 g#5 e5~:8 | e5:3 a5 c#6:2 e6~:8 | d#6:4 c6 g#5:8", 1.0)
    p.comp("rhythm", "C:4 r:2 m C:2 m m m", 37)
    p.comp("bass", "R:4 r:2 R R:2 R 5 a", 28)
    p.beat(H="x---x---x---x---", **stomp)
    p.fill(8, 8, k="x---x---", s="x-xxx-xx")
    p = s.part("climbing up", "F#m A B G#7", "harmonic")
    p.twin("lead", "lead2", "a5~:8 c#6 | c#6~:8 e6 | d#6~:8 f#6 | g#6~:12 r:4", 1.0)
    p.comp("rhythm", "C:2 M M M M M M M | C:2 M M M M M M M | C:2 M M M M M M M | C:4 C C:2 C C C", 37)
    p.comp("bass", "R:2 R R R R R R R", 28)
    p.pad("organ", "C:16", 57, 76, 4)
    p.beat(k="x---x---x---x---", s="----x-------x---|----x-------x---|x---x---x---x---|x-x-x-x-xxxxXXXX", b="x---x---x---x---")

    tune = ("g#5:4 c#6~:8 b5:2 g#5 | a5:6 g#5:2 e5~:8 | g#5:4 b5~:8 g#5:2 b5 | b5:3 a5:1 f#5:4 d#5 f#5 | "
            "g#5:4 c#6~:8 d#6:2 e6 | e6:4 c#6 a5:6 b5:2 | c#6:6 b5:2 a5:4 f#5 | g#5~:12 f#5:2 d#5")
    tune2 = ("g#5:4 c#6~:8 b5:2 g#5 | a5:6 g#5:2 e5~:8 | g#5:4 b5~:8 c#6:2 d#6 | d#6:4 b5 f#5 b5 | "
             "e6:6 d#6:2 c#6:4 a5 | d#6:6 e6:2 f#6:4 d#6 | e6:2 d#6 c#6~:12 | r:8 g#4:2 c#5 e5 g#5")

    def chorus():
        for i, (melody, chords) in enumerate(((tune, "C#m A E B C#m A F#m G#7"), (tune2, "C#m A E B A B C#m*2"))):
            p = s.part("chorus", chords)
            p.twin("lead", "lead2", melody, 1.05)
            p.comp("rhythm", "C:6 M:2 C:4 M:2 M | C:6 M:2 C:4 C:4", 37)
            p.comp("bass", "R:4 R:2 5 o:4 5:2 a", 28)
            p.pad("organ", "C:16", 57, 76, 4)
            if i:
                p.pad("strings", "C:16", 55, 74, 3)
            p.beat(k="X---x-x-x-----x-", s="----X-------X---", c="x---------------|----------------", r="x-x-x-x-x-x-x-x-")
            p.fill(8, 8, k="x---x---", s="x-xx----", t="----2234")

    chorus()

    p = s.part("only the hall", "C#m*4 A B C#m G#7")
    p.comp("rhythm", "C:2 r C r:2 r:8 | C:2 r C r:2 m m C:4", 37)
    p.comp("bass", "R:2 r R r:2 r:8 | R:2 r R r:2 R R 5:2 a", 28)
    p.notes("lead", "r:16 | r:8 g#5:2 b5 c#6:4 | r:16 | r:8 e6:2 d#6 b5 g#5 | e5~:16 | f#5~:16 | g#5:4 c#6 e6~:8 | d#6:4 c6 g#5:8", 1.0)
    p.beat(b="----------------|----------------|----------------|----------------|x-------x-------|x-------x-------|x-------x-------|x---x---x---x---", **stomp)
    p.fill(8, 8, k="x-x-x-x-", s="X-X-XXXX")

    p = s.part("off the top rope", "C#m*2 A*2 F#m*2 G#7*2", "harmonic")
    p.notes("wah", "c#6^~:8 b5:2 g#5 b5 c#6 | e6^:4 e6^ c#6:2 b5 g#5~:4 | a5:1 c#6 e6 c#6 a5 c#6 e6 a6 g#6:2 e6 c#6:4 | e6:1 c#6_ a5 c#6 e6 c#6_ a5 c#6 a6 e6_ c#6 e6 a6:4 | "
                   "f#5:1 a5 c#6 f#6 c#6 a5 f#5 a5 c#6 f#6 a6 f#6 c#6:4 | a5:4/3 c#6_ a5 f#6 c#6_ a5 c#6 a5_ f#5 a5 f#5_ c#5 | "
                   "d#5:1 g#5_ c6 g#5 d#6 c6_ g#5 c6 f#6 d#6_ c6 d#6 g#6 f#6_ d#6 c6 | g#6^~:8 d#6:2 f#6 d#6 c6", 1.05)
    p.comp("rhythm", "C:4 M:2 M C:4 M:2 M", 37, 0.9)
    p.comp("bass", "R:2 R 5 R o 5 3 a", 28)
    p.beat(k="X---x-x-x---x-x-", s="----X-------X---", r="x-x-x-x-x-x-x-x-", b="x---x---x---x---")
    p.fill(8, 8, k="x-x-x-x-", s="x-xxx-xx")
    p = s.part("the count", "C#m B A G#7*2 C#m A G#7", "harmonic")
    p.twin("lead", "lead2", "c#6:1 g#5 e5 g#5 c#6 d#6 e6 c#6 g#5:4 c#6 | b5:1 f#5 d#5 f#5 b5 c#6 d#6 b5 f#5:4 b5 | a5:1 e5 c#5 e5 a5 b5 c#6 a5 e5:4 a5 | g#5:2 c6 d#6 f#6 d#6:4 c6 | "
                            "d#6:4 c6 g#5 c6 | c#6:1 d#6 e6 c#6 e6 d#6 c#6 g#5 c#6:4 e6 | e6:1 f#6 g#6 e6 g#6 f#6 e6 c#6 e6:4 a6 | g#6^~:16", 1.05)
    p.comp("rhythm", "C:2 M M M C M M M", 37)
    p.comp("bass", "R:2 R R R o R 5 a", 28)
    p.pad("organ", "C:16", 57, 76, 4)
    # One, two, three.
    p.beat(k="X---x---x---x---", s="----X-------X---", c="x---------------", r="x-x-x-x-x-x-x-x-")
    p.fill(8, 0, k="X---X---X-------", s="X---X---X-----XX", c="x---x---x-------")

    chorus()
    return s


ALL = {"menu": menu, "select": select, "airstrip": airstrip, "springs": springs, "rooftop": rooftop, "hospital": hospital, "arena": arena}
