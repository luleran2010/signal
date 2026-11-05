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


def build() -> dict:
    return {"leviathan": leviathan(), "kiln_captain": captain()}
