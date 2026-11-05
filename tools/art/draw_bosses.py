"""Signal Act 2 boss sprites: the Leviathan Crane's head and the Kiln Captain.

Leviathan head (40 x 44): hangs mouth-down from its neck (the neck is drawn in-game from the crane).
Kiln Captain (48 x 48): scrap power armour, arm shield, flamethrower, fuel tank on the back.
Drawn as pixels on the Signal 32 palette (see char_rig.py). Used by draw_characters.py.
"""
from char_rig import Frame, leg
from draw_act1_enemies import ellipse, lie_down, recolor

# --- Leviathan head -----------------------------------------------------------

LEV_W, LEV_H = 40, 44


def _lev(jaw: int, eyes: str = "rad glow", stun: bool = False) -> Frame:
    """jaw = how far the two jaw halves spread (0 closed .. 6 wide)."""
    f = Frame(LEV_W, LEV_H)
    cx = 20
    # Neck stub at the top.
    f.rect(cx - 5, 0, 10, 6, "steel 2")
    f.rect(cx - 5, 0, 2, 6, "steel 1")
    # Cranium and snout.
    ellipse(f, cx, 14, 13, 10, "steel 2")
    ellipse(f, cx - 2, 11, 9, 6, "steel 3")
    for y in range(20, 32):
        w = 11 - (y - 20) // 2
        f.rect(cx - w, y, 2 * w, 1, "steel 2")
        f.put(cx - w, y, "steel 1")
    # Barnacles and scars.
    for x, y in ((10, 9), (28, 12), (13, 20), (26, 22), (17, 6), (24, 26)):
        f.put(x, y, "ash 5")
        f.put(x + 1, y, "ash 4")
    f.line((14, 15), (18, 19), "blood 1")
    # Two pairs of glowing eyes on the sides.
    for x, y in ((9, 15), (30, 15), (11, 19), (28, 19)):
        f.rect(x, y, 2, 2, "shadow" if stun else eyes)
        if not stun:
            f.put(x, y, "bone")
    # Jaws: two halves that spread apart, with teeth.
    for side in (-1, 1):
        x0 = cx + side * (1 + jaw)
        for i in range(10):
            w = 6 - i // 2
            xa = x0 if side > 0 else x0 - w
            f.rect(xa, 31 + i, w, 1, "steel 2")
        for t in range(4):
            tx = x0 + side * (1 + t)
            f.put(tx, 41 - t // 2, "bone")
    if jaw > 0:
        f.rect(cx - jaw, 31, 2 * jaw, 8, "blood 1")
        f.rect(cx - max(jaw - 2, 0), 33, 2 * max(jaw - 2, 0), 4, "rad 2")
    if stun:
        f.line((cx - 1, 38), (cx + 1, 43), "blood 2")  # lolling tongue
    f.outline()
    return f


def leviathan() -> dict:
    idle = [_lev(0), _lev(1)]
    spit = [_lev(3), _lev(5)]
    slam = [_lev(6)]
    stun = [_lev(2, stun=True), _lev(3, stun=True)]
    dark = {"steel 2": "steel 1", "steel 3": "steel 2"}
    die = [recolor(_lev(4, stun=True), dark), recolor(_lev(6, stun=True), dark), recolor(_lev(6, stun=True), dark)]
    return {"idle": idle, "spit": spit, "slam": slam, "stun": stun, "die": die}


# --- Kiln Captain -------------------------------------------------------------

CAP_W = CAP_H = 48
CAP_GROUND = 47
CAP_LEGEND = {"h": "steel 1", "H": "steel 2", "N": "steel 3", "q": "steel 4", "V": "warning", "v": "blood 2",
              "A": "rust 3", "a": "rust 2", "C": "blood 1", "R": "blood 2", "b": "shadow", "T": "rust 4", "t": "rust 3"}
CAP_BODY = [
    "......hhhhh.......",
    ".....hHHHHHh......",
    "....hHHNNHHHh.....",
    "....hHHHHHHHHh....",
    "....hHHVVVVVHh....",
    "....hHHHHHHHHh....",
    ".....hhhhhhhh.....",
    "..tTThNNNNNNNh....",
    ".tTTThHqHHHHHHh...",
    ".tTTThHHHHHHHHHh..",
    ".tTTThHHRRHHHHHh..",
    ".tTTThHHHHHHHHHh..",
    ".tTTThHHHHHHHHh...",
    "..ttthHHHHHHHHh...",
    "......hbbbbbbbh...",
    "......hHHHHHHHh...",
    "......hHHHhHHHh...",
]
CBX, CBY = 13, 8
CAP_HIPS = ((21, 25), (26, 25))


def _cap(step=(0, 0, 0), arm: str = "low", flame: int = -1, shield_up: bool = False) -> Frame:
    back, front, bob = step
    f = Frame(CAP_W, CAP_H)
    hb, hf = CAP_HIPS
    leg(f, hb, (hb[0] + back // 2, 36), (hb[0] + back, CAP_GROUND), "steel 1", "shadow", boot_len=5)
    f.line((hb[0] - 1, hb[1]), (hb[0] + back // 2 - 1, 36), "steel 1", 2)
    f.line((hb[0] + back // 2 - 1, 36), (hb[0] + back - 1, CAP_GROUND - 2), "steel 1", 2)
    f.blit(CAP_BODY, CAP_LEGEND, CBX, CBY + bob)
    leg(f, hf, (hf[0] + front // 2 + 1, 36), (hf[0] + front, CAP_GROUND), "steel 2", "shadow", boot_len=5)
    f.line((hf[0] + 1, hf[1]), (hf[0] + front // 2 + 2, 36), "steel 2", 2)
    f.line((hf[0] + front // 2 + 2, 36), (hf[0] + front + 1, CAP_GROUND - 2), "steel 2", 2)
    f.rect(hf[0] + front // 2, 34, 4, 3, "steel 3")  # knee plate
    b = bob
    # Flamethrower arm (right, front).
    if arm == "flame":
        f.line((26, 18 + b), (33, 21 + b), "steel 2", 2)
        f.rect(33, 20 + b, 7, 3, "ash 3")
        f.put(40, 21 + b, "rust 5")
        if flame >= 0:
            for i in range(4 + flame * 2):
                f.put(41 + i, 21 + b + (i % 3 - 1) * (i // 3), "amber" if i < 3 else "warning")
    elif arm == "call":
        f.line((26, 18 + b), (30, 11 + b), "steel 2", 2)
        f.rect(29, 7 + b, 3, 4, "ash 3")
        f.put(30, 6 + b, "warning")
    else:
        f.line((26, 18 + b), (30, 25 + b), "steel 2", 2)
        f.rect(29, 25 + b, 6, 3, "ash 3")
    # Arm shield (left side of body, swung forward when raised).
    if shield_up:
        x0, y0 = 33, 9 + b
        f.rect(x0, y0, 5, 24, "steel 2")
        f.rect(x0, y0, 5, 1, "steel 4")
        f.rect(x0 + 4, y0, 1, 24, "steel 1")
        f.rect(x0 + 1, y0 + 9, 3, 6, "blood 2")
    else:
        f.rect(17, 17 + b, 4, 12, "steel 2")
        f.rect(17, 17 + b, 1, 12, "steel 3")
    f.outline()
    return f


CAP_WALK = [(-3, 3, 0), (-1, 1, 1), (3, -3, 0), (1, -1, 1)]


def captain() -> dict:
    walk = [_cap(s) for s in CAP_WALK]
    flame = [_cap(arm="flame", flame=-1), _cap(arm="flame", flame=0), _cap(arm="flame", flame=2)]
    shield = [_cap(s, shield_up=True) for s in CAP_WALK]
    call = [_cap(arm="call"), _cap(arm="call", step=(0, 0, 1))]
    die = [_cap(arm="low", step=(0, 0, 1)), recolor(_cap(arm="low", step=(0, 0, 2)), {"warning": "blood 1"}),
           lie_down(_cap(), CAP_GROUND), lie_down(_cap(), CAP_GROUND)]
    return {"walk": walk, "flame": flame, "shield": shield, "call": call, "die": die}


# --- Kiln Warlord ---------------------------------------------------------------

WAR_W = WAR_H = 48
WAR_GROUND = 47
WAR_LEGEND = {"h": "steel 1", "H": "steel 2", "N": "steel 3", "q": "steel 4", "V": "warning", "c": "rust 4",
              "C": "blood 1", "R": "blood 2", "b": "shadow", "o": "amber", "k": "ink"}
# Crested helmet, pauldrons, long coat; top-left at (WBX, WBY).
WAR_BODY = [
    ".......cc.........",
    "......cRRc........",
    ".....hhRRhh.......",
    "....hHHHHHHh......",
    "....hHNNHHHHh.....",
    "....hHHVVVVVh.....",
    "....hHHHHHHHh.....",
    ".....hhhhhhh......",
    "..hhhNNNNNNNhh....",
    ".hHqHHHHHHHHHqh...",
    ".hHHHCCCCCCHHHh...",
    "..hHCCRCCCCCCh....",
    "...CCCCCCCCCCC....",
    "...CCCCooCCCCC....",
    "...CbbbbbbbbbC....",
    "...CCCCCCCCCCC....",
    "..CCCCCCCCCCCCC...",
    "..CCCCC..CCCCCC...",
]
WBX, WBY = 13, 6
WAR_HIPS = ((21, 24), (25, 24))


def _cape(f: Frame, sway: int) -> None:
    """Long red cape behind the body, swaying with the step."""
    for y in range(15, 40):
        w = 3 + (y - 15) // 4
        x0 = 15 - w - (sway if y > 28 else 0)
        f.rect(x0, y, w + 2, 1, "blood 1")
        f.put(x0, y, "rust 1")


def _blade(f: Frame, hand, tip) -> None:
    f.line(hand, tip, "steel 4", 2)
    f.line((hand[0], hand[1] + 1), (tip[0], tip[1] + 1), "steel 3")
    f.put(tip[0], tip[1], "bone")
    f.rect(hand[0] - 1, hand[1] - 1, 3, 3, "rust 2")  # grip


def _war(step=(0, 0, 0), arm=None, blade=None, rifle=None, flash=False, crouch: int = 0, grenade=None) -> Frame:
    back, front, bob = step
    b = bob + crouch
    f = Frame(WAR_W, WAR_H)
    _cape(f, 1 if back > 0 else 0)
    hb, hf = WAR_HIPS
    knee = 36 + crouch // 2
    leg(f, (hb[0], hb[1] + b), (hb[0] + back // 2 - 1, knee), (hb[0] + back, WAR_GROUND), "steel 1", "shadow", boot_len=5)
    f.line((hb[0] - 1, hb[1] + b), (hb[0] + back // 2 - 2, knee), "steel 1", 2)
    f.blit(WAR_BODY, WAR_LEGEND, WBX, WBY + b)
    leg(f, (hf[0], hf[1] + b), (hf[0] + front // 2 + 1, knee), (hf[0] + front, WAR_GROUND), "steel 2", "shadow", boot_len=5)
    f.line((hf[0] + 1, hf[1] + b), (hf[0] + front // 2 + 2, knee), "steel 2", 2)
    f.rect(hf[0] + front // 2, knee - 1, 4, 3, "steel 3")
    if rifle:
        a, z = rifle
        f.line((a[0], a[1] + b), (z[0], z[1] + b), "ash 3")
        f.line((a[0], a[1] + b + 1), (a[0] + 5, a[1] + b + 1), "rust 3")
        if flash:
            for (x, y), c in (((z[0] + 1, z[1] + b), "pale amber"), ((z[0] + 2, z[1] + b - 1), "amber"),
                              ((z[0] + 2, z[1] + b + 1), "amber"), ((z[0] + 3, z[1] + b), "warning")):
                f.put(x, y, c)
    if arm:
        sh, el, hand = arm
        f.line((sh[0], sh[1] + b), (el[0], el[1] + b), "steel 2", 2)
        f.line((el[0], el[1] + b), (hand[0], hand[1] + b), "steel 2", 2)
    if blade:
        hand, tip = blade
        _blade(f, (hand[0], hand[1] + b), (tip[0], tip[1] + b))
    if grenade:
        f.rect(grenade[0], grenade[1] + b, 2, 2, "steel 3")
        f.put(grenade[0] + 1, grenade[1] + b - 1, "warning")
    f.outline()
    return f


SH = (26, 17)


def warlord() -> dict:
    walk = [_war(s, arm=(SH, (28, 21), (29, 24)), blade=((29, 24), (34, 14))) for s in CAP_WALK]
    windup = [_war(arm=(SH, (22, 12), (19, 8)), blade=((19, 8), (10, 2)), crouch=1)]
    swing = [_war((-3, 4, 0), arm=(SH, (31, 18), (34, 20)), blade=((34, 20), (46, 22))),
             _war((-3, 4, 1), arm=(SH, (30, 21), (32, 26)), blade=((32, 26), (42, 36)))]
    aim = [_war(arm=(SH, (29, 17), (31, 17)), rifle=((20, 17), (38, 16)))]
    shoot = [_war(arm=(SH, (28, 17), (30, 17)), rifle=((20, 17), (38, 16)), flash=True),
             _war(arm=(SH, (28, 17), (30, 17)), rifle=((20, 17), (38, 16)))]
    leap = [_war((2, -2, 0), arm=(SH, (28, 14), (30, 10)), blade=((30, 10), (34, 1)), crouch=-2)]
    land = [_war((-4, 5, 0), arm=(SH, (30, 22), (33, 30)), blade=((33, 30), (36, 46)), crouch=4)]
    roar = [_war(arm=(SH, (31, 12), (35, 8)), blade=((35, 8), (42, 0))),
            _war(arm=(SH, (31, 13), (35, 9)), blade=((35, 9), (42, 1)), step=(0, 0, 1))]
    throw = [_war(arm=(SH, (22, 13), (18, 11)), grenade=(17, 9)),
             _war((-3, 3, 0), arm=(SH, (30, 14), (33, 11)), grenade=(34, 9))]
    die = [_war(crouch=2), recolor(_war(crouch=4), {"warning": "blood 1"}), lie_down(_war(), WAR_GROUND),
           lie_down(_war(), WAR_GROUND)]
    return {"walk": walk, "windup": windup, "swing": swing, "aim": aim, "shoot": shoot, "leap": leap,
            "land": land, "roar": roar, "throw": throw, "die": die}


def build() -> dict:
    return {"leviathan": leviathan(), "kiln_captain": captain(), "kiln_warlord": warlord()}
