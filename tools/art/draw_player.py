"""Signal player sprite: the scavenger (hood, gas mask, rust duster, red scarf, radio pack).

Design reference: tools/art_tests/raw/characters/player_s5111 / s5113 (house-style concepts).
Frames are 40 x 40, feet on the bottom row, body centred at x = 20, facing right.
"""
from char_rig import Frame, arm, leg

W = H = 40
GROUND = 39

LEGEND = {
    "h": "rust 2", "H": "rust 3", "j": "rust 4",          # hood
    "m": "ash 3", "n": "ash 4", "d": "ash 2", "f": "ash 2", "F": "ash 4",  # mask, filter
    "L": "steel 4", "l": "bone",                           # lens
    "R": "blood 2", "r": "blood 1", "w": "warning",        # scarf
    "C": "rust 4", "c": "rust 3", "e": "rust 5",           # coat
    "B": "ash 4", "b": "ash 3", "v": "ash 5",              # pack
    "s": "rust 1",                                         # straps, belt
}

# Head and torso, top-left at (12, 8). Pack on the left (behind), face on the right.
BODY = [
    "......hhh.....",
    ".....hHHHH....",
    "....hHHjjHH...",
    "....hHHHHnmm..",
    "....hHHHnmLL..",
    "....hHHHnmLlm.",
    "....hhHHnmmmFf",
    ".....hHHddmmff",
    ".....RRRRRRrr.",
    "..vBBRRRRRRw..",
    ".bBBvsCCCCCCe.",
    ".bBBvsCCCCCCe.",
    ".bBBvscCCCCCe.",
    ".bBBBscCCCCCe.",
    ".bBBBscCCCCCe.",
    ".bbBBscCCCCCC.",
    "..bbbscssssss.",
    "......cCCCCCC.",
    "......cCCCCCC.",
    ".....ccCCCCCCC",
    ".....ccCCCCCCC",
    ".....cc.CCCCCC",
    ".....c...CCCC.",
]
BX, BY = 12, 8
SHOULDER = (21, 19)
BACK_SHOULDER = (19, 19)
HIP_F, HIP_B = (21, 29), (19, 29)


def _scarf(f: Frame, dy: int, flutter: int) -> None:
    """Scarf tail from the collar; flutter 0 hangs, 1-2 streams back."""
    x, y = BX + 5, BY + 9 + dy
    if flutter == 0:
        pts = [(x, y), (x, y + 1), (x - 1, y + 2), (x - 1, y + 3)]
    elif flutter == 1:
        pts = [(x, y), (x - 1, y), (x - 2, y + 1), (x - 3, y + 1), (x - 4, y + 2)]
    else:
        pts = [(x, y), (x - 1, y + 1), (x - 2, y + 1), (x - 3, y), (x - 4, y)]
    for i, p in enumerate(pts):
        f.put(p[0], p[1], "blood 2" if i < len(pts) - 1 else "blood 1")


def _antenna(f: Frame, dy: int, sway: int) -> None:
    base = (BX + 2, BY + 9 + dy)
    tip = (BX + 1 + sway, BY + 1 + dy)
    f.line(base, tip, "ash 5")
    f.put(tip[0], tip[1] - 1, "warning")


def _pipe(f: Frame, hand, end) -> None:
    f.line(hand, end, "ash 5")
    f.put(end[0], end[1], "ash 6")


def _gun(f: Frame, hand, aim: str) -> None:
    hx, hy = hand
    if aim == "fwd":
        f.rect(hx, hy - 1, 4, 1, "ash 4")
        f.put(hx + 4, hy - 1, "ash 6")
        f.put(hx + 1, hy, "ash 4")
    elif aim == "up":
        f.rect(hx, hy - 4, 1, 4, "ash 4")
        f.put(hx, hy - 5, "ash 6")
        f.put(hx + 1, hy - 1, "ash 4")
    elif aim == "diag":
        for i in range(4):
            f.put(hx + i, hy - 1 - i, "ash 4")
        f.put(hx + 4, hy - 5, "ash 6")
    elif aim == "down":
        f.rect(hx, hy + 1, 1, 4, "ash 4")
        f.put(hx, hy + 5, "ash 6")
    elif aim == "ddiag":
        for i in range(4):
            f.put(hx + i, hy + 1 + i, "ash 4")
        f.put(hx + 4, hy + 5, "ash 6")


def compose(p: dict) -> Frame:
    """Build one frame from a pose dict (see POSES)."""
    f = Frame(W, H)
    dy = p.get("bob", 0)
    sh = (SHOULDER[0], SHOULDER[1] + dy)
    bsh = (BACK_SHOULDER[0], BACK_SHOULDER[1] + dy)
    # Back arm, back leg (darker), front leg; then body over the thighs; then front arm.
    if "back_arm" in p:
        e, hnd = p["back_arm"]
        arm(f, bsh, e, hnd, "rust 2", "rust 1")
    (bk, bf), (fk, ff) = p["legs"]
    hb, hf = (HIP_B[0], HIP_B[1] + dy), (HIP_F[0], HIP_F[1] + dy)
    leg(f, hb, bk, bf, "steel 1", "rust 1", toe=p.get("btoe", 1))
    leg(f, hf, fk, ff, "steel 2", "rust 2", toe=p.get("ftoe", 1))
    _antenna(f, dy, p.get("sway", 0))
    _scarf(f, dy, p.get("scarf", 0))
    f.blit(BODY, LEGEND, BX, BY + dy)
    e, hnd = p["arm"]
    weapon = p.get("weapon", ("pipe", None))
    if weapon[0] == "pipe" and weapon[1] is not None and p.get("pipe_behind"):
        _pipe(f, hnd, weapon[1])
    arm(f, sh, e, hnd, "rust 2", "shadow")
    if weapon[0] == "pipe" and weapon[1] is not None and not p.get("pipe_behind"):
        _pipe(f, hnd, weapon[1])
    elif weapon[0] == "gun":
        _gun(f, hnd, weapon[1])
    f.outline()
    return f


def _stand(dy: int = 0) -> list:
    return [((19, 34 + dy // 2), (18, GROUND)), ((22, 34 + dy // 2), (22, GROUND))]


# Run cycle: (back knee, back foot), (front knee, front foot) per frame, plus body bob.
RUN_LEGS = [
    [((17, 33), (14, 36)), ((24, 33), (25, GROUND))],
    [((18, 33), (15, 34)), ((23, 34), (22, GROUND))],
    [((22, 32), (20, 35)), ((21, 33), (19, GROUND))],
    [((24, 33), (25, GROUND)), ((17, 33), (14, 36))],
    [((23, 34), (22, GROUND)), ((18, 33), (15, 34))],
    [((21, 33), (19, GROUND)), ((22, 32), (20, 35))],
]
RUN_BOB = [0, 1, -1, 0, 1, -1]
# Arm swings opposite to the front leg.
RUN_ARM = [((19, 23), (17, 26)), ((20, 23), (19, 27)), ((22, 23), (23, 26)),
           ((23, 22), (25, 24)), ((22, 23), (23, 26)), ((20, 23), (19, 27))]
RUN_BACK_ARM = [((22, 22), (24, 24)), ((21, 23), (22, 26)), ((19, 23), (18, 26)),
                ((17, 23), (15, 25)), ((19, 23), (18, 26)), ((21, 23), (22, 26))]


def _pipe_end(hand, dx: int, dy: int):
    return (hand[0] + dx, hand[1] + dy)


def poses() -> dict:
    anims = {}
    # Idle: slow breath, scarf hangs, pipe held low and forward.
    idle = []
    for bob in (0, 0, 1, 1):
        hand = (23, 27 + bob)
        idle.append({"bob": bob, "legs": _stand(), "arm": ((22, 23 + bob), hand),
                     "weapon": ("pipe", _pipe_end(hand, 3, 7))})
    anims["idle"] = idle
    run = []
    for i in range(6):
        b = RUN_BOB[i]
        e, hand = RUN_ARM[i]
        e, hand = (e[0], e[1] + b), (hand[0], hand[1] + b)
        be, bh = RUN_BACK_ARM[i]
        run.append({"bob": b, "legs": RUN_LEGS[i], "arm": (e, hand),
                    "back_arm": ((be[0], be[1] + b), (bh[0], bh[1] + b)),
                    "weapon": ("pipe", _pipe_end(hand, 4, -6)), "scarf": 1 + i % 2, "sway": -1})
    anims["run"] = run
    tuck = [((22, 32), (18, 35)), ((25, 31), (23, 35))]
    anims["jump"] = [{"bob": -1, "legs": tuck, "arm": ((23, 20), (25, 17)),
                      "back_arm": ((17, 22), (15, 24)),
                      "weapon": ("pipe", (29, 11)), "scarf": 2, "sway": -1}]
    dangle = [((18, 34), (16, 38)), ((23, 34), (23, 38))]
    anims["fall"] = [{"bob": 0, "legs": dangle, "arm": ((24, 18), (26, 15)),
                      "back_arm": ((17, 17), (15, 15)),
                      "weapon": ("pipe", (30, 11)), "scarf": s, "sway": 1} for s in (1, 2)]
    # Melee: wind-up overhead, swing level, follow through low.
    stance = [((18, 34), (16, GROUND)), ((24, 34), (25, GROUND))]
    anims["melee"] = [
        {"legs": stance, "arm": ((20, 17), (19, 13)), "back_arm": ((18, 23), (19, 26)),
         "weapon": ("pipe", (13, 8)), "pipe_behind": True, "bob": 0},
        {"legs": stance, "arm": ((24, 20), (27, 21)), "weapon": ("pipe", (35, 20)), "bob": 1,
         "scarf": 1},
        {"legs": stance, "arm": ((23, 23), (25, 26)), "weapon": ("pipe", (31, 33)), "bob": 1,
         "scarf": 2},
    ]
    # Shooting poses (pistol), standing, running and in the air.
    fwd = ((24, 20), (27, 20))
    up = ((23, 16), (24, 13))
    diag = ((23, 18), (26, 15))
    anims["shoot"] = [{"legs": _stand(), "arm": fwd, "weapon": ("gun", "fwd"),
                       "back_arm": ((22, 22), (25, 21))}]
    anims["shoot_up"] = [{"legs": _stand(), "arm": up, "weapon": ("gun", "up")}]
    run_shoot, run_shoot_up = [], []
    for i in range(6):
        b = RUN_BOB[i]
        base = {"bob": b, "legs": RUN_LEGS[i], "scarf": 1 + i % 2, "sway": -1}
        run_shoot.append(dict(base, arm=((fwd[0][0], fwd[0][1] + b), (fwd[1][0], fwd[1][1] + b)),
                              weapon=("gun", "fwd")))
        run_shoot_up.append(dict(base, arm=((diag[0][0], diag[0][1] + b), (diag[1][0], diag[1][1] + b)),
                                 weapon=("gun", "diag")))
    anims["run_shoot"] = run_shoot
    anims["run_shoot_up"] = run_shoot_up
    # Aiming down (S): straight down and diagonally down, standing, running and in the air.
    down = ((23, 23), (24, 27))
    ddiag = ((24, 22), (27, 24))
    anims["shoot_down"] = [{"legs": _stand(), "arm": down, "weapon": ("gun", "down")}]
    anims["shoot_ddiag"] = [{"legs": _stand(), "arm": ddiag, "weapon": ("gun", "ddiag")}]
    anims["run_shoot_down"] = [
        {"bob": RUN_BOB[i], "legs": RUN_LEGS[i], "scarf": 1 + i % 2, "sway": -1, "weapon": ("gun", "ddiag"),
         "arm": ((ddiag[0][0], ddiag[0][1] + RUN_BOB[i]), (ddiag[1][0], ddiag[1][1] + RUN_BOB[i]))}
        for i in range(6)]
    anims["air_shoot_ddiag"] = [{"bob": -1, "legs": tuck, "arm": ddiag, "weapon": ("gun", "ddiag"), "scarf": 2}]
    anims["air_shoot"] = [{"bob": -1, "legs": tuck, "arm": ((24, 19), (27, 19)),
                           "weapon": ("gun", "fwd"), "scarf": 2}]
    anims["air_shoot_down"] = [{"bob": -1, "legs": tuck, "arm": ((24, 22), (26, 25)),
                                "weapon": ("gun", "down"), "scarf": 2}]
    # Hurt: knocked back, arms flung.
    anims["hurt"] = [{"bob": 1, "legs": [((17, 34), (15, GROUND)), ((22, 34), (21, GROUND))],
                      "arm": ((23, 17), (25, 14)), "back_arm": ((16, 19), (14, 17)),
                      "weapon": ("pipe", (28, 8)), "scarf": 2}]
    return anims


def roll_frames() -> list:
    """Dodge roll: a tucked ball turned in 90-degree steps."""
    ball = Frame(W, H)
    rows = [
        "....hhhh....",
        "..hHHHHHmm..",
        ".hHHjjHnmLL.",
        ".hHHHHHnmmFf",
        "bBBvRRRRRRr.",
        "bBBvsCCCCCCe",
        "bBBBsCCCCCCe",
        "bbBBscCCCCCe",
        ".bbbsssssss.",
        "..cCCCCCC...",
        "..ssss.ssss.",
        "...ss...ss..",
    ]
    ball.blit(rows, LEGEND, 14, 27)
    out = []
    for k in range(4):
        fr = Frame(W, H)
        img = ball.img.crop((14, 27, 26, 39)).rotate(-90 * k)
        fr.img.alpha_composite(img, (14, 27))
        fr.px = fr.img.load()
        fr.outline()
        out.append(fr)
    return out


def build() -> dict:
    anims = {name: [compose(p) for p in plist] for name, plist in poses().items()}
    anims["roll"] = roll_frames()
    anims["dead"] = [dead_frame()]
    return anims


def dead_frame() -> Frame:
    """Collapsed on the ground, face down, pack up."""
    f = Frame(W, H)
    rows = [
        "...........vBBBv........",
        ".........vBBBBBBb.......",
        "ttt..cCCCCCCCCCCCRRhhhh.",
        "tttscCCCCCCCCCCCCRRhHHmm",
        "ss.sccccccccccccsRRhHnLL",
    ]
    legend = dict(LEGEND, t="steel 2")
    f.blit(rows, legend, 8, 35)
    f.outline()
    return f
