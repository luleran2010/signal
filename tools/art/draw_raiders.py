"""Signal Kiln raider sprites: grunt, rifleman, shield raider, grenadier (40 x 40) and scout drone (24 x 16).

The Kiln look: welded steel helmets with a glowing slit or lens, grey scrap plates over dark red
cloth, a red armband. Distinct from the player's rust duster and scarf. All face right, feet on the
bottom row, body centred at x = 20. Drawn as pixels on the Signal 32 palette (see char_rig.py).
"""
from PIL import Image

from char_rig import Frame, arm, leg
from draw_act1_enemies import lie_down

W = H = 40
GROUND = 39
BX, BY = 14, 8
SHOULDER = (22, 17)
BACK_SHOULDER = (18, 17)
HIPS = ((18, 25), (21, 25))

LEGEND = {
    "h": "steel 1", "H": "steel 2", "N": "steel 3",      # helmet
    "V": "warning", "v": "blood 2", "L": "rad glow",     # visor slit, lens
    "m": "ash 2", "M": "ash 3",                          # mask, neck wrap
    "a": "steel 2", "A": "steel 3", "q": "steel 4",      # armour plates
    "C": "blood 1", "c": "rust 1", "R": "blood 2",       # cloth, armband
    "b": "shadow", "o": "amber",                         # belt, bandolier rounds
    "f": "ash 4", "F": "ash 3",                          # gas mask filters
}

# Head and torso; top-left at (BX, BY).
GRUNT = [
    "....hhhh....",
    "...hHHHHh...",
    "..hHHNNHHh..",
    "..hHHHHHHHh.",
    "..hHmmVVVVh.",
    "..hHmmmmmmh.",
    "...hmmmmmm..",
    "....MMMM....",
    "..aaAAAAaa..",
    ".aAqAAAAAAa.",
    ".aAAACCCCAa.",
    ".aAACCCCCAa.",
    "..aACRCCCa..",
    "..aCCCCCCa..",
    "..aCCCCCCa..",
    "..bbbbbbbb..",
    "..cCCCCCCc..",
    "..cCCCCCCc..",
]
RIFLEMAN = [
    "....hhhh....",
    "...hHHHHh...",
    "..hHHHHHHhh.",
    "..hHHHHHHHHh",
    "..hHmmmmLLh.",
    "..hHmmmmLLh.",
    "...hmmmmmm..",
    "....MMMM....",
    "...cCCCCc...",
    "..cCCCCCCc..",
    "..cCRCCCCc..",
    "..cCCAAACc..",
    "..cCCAqACc..",
    "..cCCAAACc..",
    "..cCCCCCCc..",
    "..bbbbbbbb..",
    "..cCCCCCCc..",
    "..cCCCCCCc..",
    "..cCCC.CCc..",
]
SHIELD = [
    "...hhhhhh...",
    "..hHHHHHHh..",
    "..hHNNNHHHh.",
    "..hHHHHHHHh.",
    "..hHHVVVVHh.",
    "..hHHHHHHHh.",
    "...hhhhhhh..",
    "....MMMM....",
    ".aaaAAAAaa..",
    "aAqAAAAAAAa.",
    "aAAAAAAAAAa.",
    "aAAACCCCAAa.",
    ".aAACRCCAa..",
    ".aACCCCCCa..",
    ".aACCCCCCa..",
    "..bbbbbbbb..",
    "..aAAAAAAa..",
    "..cCCCCCCc..",
]
GRENADIER = [
    "....MMMM....",
    "...MMMMMM...",
    "..MMmmmmmM..",
    "..MmmmmVVm..",
    "..MmmmmmmmF.",
    "..MmmmmmmFFf",
    "...mmmmmFFf.",
    "....MMMM.f..",
    "...cCCCCc...",
    "..cCCCCoCc..",
    "..cCRCoCCc..",
    "..cCCoCCCc..",
    "..cCoCCCCc..",
    "..coCCCCCc..",
    "..cCCCCCCc..",
    "..bbbbbbbb..",
    "..cCCCCCCc..",
    "..cCCCCCCc..",
]

# Walk: (back foot dx, front foot dx, bob) relative to the hips.
WALK = [(-3, 3, 0), (-1, 1, 1), (3, -3, 0), (1, -1, 1)]


def _body(body, extra_back=None, extra_front=None, step=(0, 0, 0), arm_pose=None, bob=None,
          trousers=("blood 1", "rust 1"), boot="shadow") -> Frame:
    back, front, b = step
    if bob is not None:
        b = bob
    f = Frame(W, H)
    (hb, hf) = HIPS
    leg(f, hb, (hb[0] + back // 2, 32), (hb[0] + back, GROUND), trousers[1], boot)
    if extra_back:
        extra_back(f, b)
    f.blit(body, LEGEND, BX, BY + b)
    leg(f, hf, (hf[0] + front // 2 + 1, 32), (hf[0] + front, GROUND), trousers[0], boot)
    if arm_pose:
        sh, el, hand = arm_pose
        arm(f, (sh[0], sh[1] + b), (el[0], el[1] + b), (hand[0], hand[1] + b), "steel 2", "shadow")
    if extra_front:
        extra_front(f, b)
    f.outline()
    return f


def _die(frame: Frame) -> list:
    """Falls backwards: lean, tip, lie still (the last frame holds as the corpse)."""
    out = []
    for angle in (12, 40):
        g = Frame(W, H)
        rot = frame.img.rotate(angle, Image.NEAREST, center=(20, GROUND))
        g.img.alpha_composite(rot)
        g.px = g.img.load()
        out.append(g)
    flat = lie_down(frame, GROUND)
    out += [flat, flat]
    return out


# --- Grunt: scrap club ---------------------------------------------------

def grunt() -> dict:
    def club(hand, tip):
        def draw(f: Frame, b: int) -> None:
            f.line((hand[0], hand[1] + b), (tip[0], tip[1] + b), "ash 4", 2)
            f.put(tip[0], tip[1] + b, "rust 4")
            f.put(tip[0] + 1, tip[1] + b, "rust 3")
        return draw

    walk = [_body(GRUNT, step=s, arm_pose=(SHOULDER, (24, 21), (24, 25)), extra_front=club((24, 25), (26, 15)))
            for s in WALK]
    windup = [_body(GRUNT, arm_pose=(SHOULDER, (19, 14), (16, 11)), extra_back=club((16, 11), (10, 5)), bob=1)]
    swing = [_body(GRUNT, arm_pose=(SHOULDER, (26, 19), (29, 21)), extra_front=club((29, 21), (37, 23)), step=(-3, 4, 0)),
             _body(GRUNT, arm_pose=(SHOULDER, (25, 21), (27, 25)), extra_front=club((27, 25), (34, 31)), step=(-3, 4, 1))]
    cower = [_body(GRUNT, arm_pose=(SHOULDER, (20, 14), (23, 10)), step=s, bob=2) for s in WALK]
    return {"walk": walk, "windup": windup, "swing": swing, "cower": cower, "die": _die(walk[0])}


# --- Rifleman: long rifle --------------------------------------------------

def _rifle(f: Frame, a, b) -> None:
    f.line(a, b, "ash 3")
    f.line((a[0], a[1] + 1), (a[0] + 4, a[1] + 1), "rust 3")  # stock
    f.put(b[0], b[1], "ash 5")


def rifleman() -> dict:
    def hip(f: Frame, b: int) -> None:
        _rifle(f, (18, 25 + b), (31, 22 + b))

    def shoulder(flash: bool):
        def draw(f: Frame, b: int) -> None:
            _rifle(f, (16, 18), (33, 17))
            if flash:
                for p, c in (((34, 17), "pale amber"), ((35, 16), "amber"), ((35, 18), "amber"), ((36, 17), "warning")):
                    f.put(p[0], p[1], c)
        return draw

    walk = [_body(RIFLEMAN, step=s, arm_pose=(SHOULDER, (23, 21), (25, 23)), extra_front=hip,
                  trousers=("blood 1", "rust 1")) for s in WALK]
    aim = [_body(RIFLEMAN, arm_pose=(SHOULDER, (25, 18), (27, 18)), extra_front=shoulder(False), bob=0)]
    shoot = [_body(RIFLEMAN, arm_pose=(SHOULDER, (24, 18), (26, 18)), extra_front=shoulder(True), bob=0),
             _body(RIFLEMAN, arm_pose=(SHOULDER, (24, 18), (26, 18)), extra_front=shoulder(False), bob=0)]
    return {"walk": walk, "aim": aim, "shoot": shoot, "die": _die(walk[0])}


# --- Shield raider: riveted door shield -------------------------------------

def _shield(dx: int):
    def draw(f: Frame, b: int) -> None:
        x0, y0 = 25 + dx, 12 + b
        f.rect(x0, y0, 6, 23, "steel 2")
        f.rect(x0 + 5, y0, 1, 23, "steel 1")
        f.rect(x0, y0, 6, 1, "steel 4")
        f.rect(x0, y0, 1, 23, "steel 3")
        for ry in (2, 11, 20):
            f.put(x0 + 1, y0 + ry, "ash 5")
            f.put(x0 + 4, y0 + ry, "ash 5")
        f.rect(x0 + 2, y0 + 7, 2, 6, "blood 2")   # Kiln brand
        f.rect(x0 + 1, y0 + 9, 4, 2, "blood 2")
        f.put(x0 + 3, y0 + 15, "rust 4")
    return draw


def shield() -> dict:
    walk = [_body(SHIELD, step=s, arm_pose=(SHOULDER, (24, 21), (25, 22)), extra_front=_shield(0)) for s in WALK]
    bash = [_body(SHIELD, step=(-3, 4, 1), arm_pose=(SHOULDER, (25, 20), (27, 21)), extra_front=_shield(3)),
            _body(SHIELD, step=(-4, 5, 0), arm_pose=(SHOULDER, (26, 19), (29, 20)), extra_front=_shield(5))]
    return {"walk": walk, "bash": bash, "die": _die(walk[0])}


# --- Grenadier: bandolier, gas mask, throws grenades ---------------------------

def _grenade(f: Frame, x: int, y: int) -> None:
    f.rect(x, y, 2, 2, "steel 3")
    f.put(x, y, "steel 4")
    f.put(x + 1, y - 1, "warning")


def grenadier() -> dict:
    walk = [_body(GRENADIER, step=s, arm_pose=(SHOULDER, (23, 21), (24, 24)),
                  extra_front=lambda f, b: f.rect(13, 22 + b, 3, 4, "rust 3")) for s in WALK]
    windup = [_body(GRENADIER, arm_pose=(SHOULDER, (19, 14), (15, 12)), bob=1,
                    extra_back=lambda f, b: _grenade(f, 14, 10 + b))]
    throw = [_body(GRENADIER, arm_pose=(SHOULDER, (26, 15), (29, 12)), step=(-3, 3, 0),
                   extra_front=lambda f, b: _grenade(f, 30, 10 + b)),
             _body(GRENADIER, arm_pose=(SHOULDER, (25, 19), (28, 22)), step=(-3, 3, 0))]
    return {"walk": walk, "windup": windup, "throw": throw, "die": _die(walk[0])}


# --- Scout drone (24 x 16) ---------------------------------------------------

DRONE_W, DRONE_H = 24, 16


def _drone(rotor: int, tilt: int = 0, eye: str = "warning") -> Frame:
    f = Frame(DRONE_W, DRONE_H)
    cy = 8
    # Arms and rotors.
    f.line((5, cy - 2), (18, cy - 2), "steel 2")
    for x in (5, 18):
        f.rect(x, cy - 3, 1, 1, "steel 3")
        if rotor == 0:
            f.rect(x - 4, cy - 4, 9, 1, "ash 5")
        else:
            f.rect(x - 2, cy - 4, 5, 1, "ash 4")
            f.put(x - 4, cy - 4, "ash 3")
            f.put(x + 4, cy - 4, "ash 3")
    # Body with a red camera eye at the front.
    f.rect(8, cy - 1 + tilt, 8, 4, "steel 2")
    f.rect(8, cy - 1 + tilt, 8, 1, "steel 3")
    f.rect(9, cy + 3 + tilt, 6, 1, "steel 1")
    f.rect(14, cy + tilt, 2, 2, eye)
    f.put(10, cy + 1 + tilt, "blood 2")
    f.line((11, cy + 4 + tilt), (10, cy + 6 + tilt), "ash 3")  # antenna
    f.outline()
    return f


def drone() -> dict:
    fly = [_drone(0), _drone(1)]
    die = [_drone(0, 1, "blood 1"), _drone(1, 2, "blood 1")]
    return {"fly": fly, "die": die}


def build() -> dict:
    return {"raider_grunt": grunt(), "raider_rifleman": rifleman(), "raider_shield": shield(),
            "raider_grenadier": grenadier(), "scout_drone": drone()}
