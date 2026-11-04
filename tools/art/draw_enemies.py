"""Signal enemy sprites: ash rat (28 x 16) and husk (40 x 40). Both face right.

Design reference: tools/art_tests/raw/characters/ash_rat_s5213, husk_s5311 (house-style concepts).
"""
from char_rig import Frame, arm, leg

# --- Ash rat ------------------------------------------------------------

RAT_W, RAT_H = 28, 16
RAT_LEGEND = {
    "G": "ash 5", "g": "ash 4", "d": "ash 3", "v": "ash 6",
    "P": "dusk 3", "p": "dusk 2", "R": "warning", "t": "bone", "n": "dusk 3",
}
RAT_BODY = [
    ".............gP....",
    "........dgggggPg...",
    ".....dgGGGGvvGGGg..",
    "...dgGGGGGGGGGGGRg.",
    "..dgGGGGPPGGGGGGGGn",
    ".ddgGGGGPpGGGGGGgtt",
    ".dddgGGGGGGGGGgdd..",
    "..ddddddddddddd....",
]
RAT_X, RAT_Y = 6, 5
# Gallop: foot x offsets for (back pair, front pair), body bob.
RAT_RUN = [((-2, 1), (-1, 2), 0), ((0, -1), (1, 0), -1), ((2, -1), (2, -2), 0), ((0, 1), (0, 1), 1)]


def _rat_frame(back: tuple, front: tuple, bob: int, tail: int) -> Frame:
    f = Frame(RAT_W, RAT_H)
    y = RAT_Y + bob
    # Tail: long bony curve, sways.
    pts = [(RAT_X + 1, y + 4), (RAT_X - 1, y + 5), (RAT_X - 3, y + 5 + tail),
           (RAT_X - 5, y + 4 + tail), (RAT_X - 6, y + 3 + tail * 2)]
    for a, b in zip(pts, pts[1:]):
        f.line(a, b, "dusk 3")
    # Legs: thin, back pair darker.
    for i, (hx, dx) in enumerate(((RAT_X + 3, back[0]), (RAT_X + 5, back[1]))):
        f.line((hx, y + 7), (hx + dx, 15), "ash 3" if i == 0 else "ash 4", 2 if i else 1)
    for i, (hx, dx) in enumerate(((RAT_X + 13, front[0]), (RAT_X + 15, front[1]))):
        f.line((hx, y + 7), (hx + dx, 15), "ash 3" if i == 0 else "ash 4", 2 if i else 1)
    f.blit(RAT_BODY, RAT_LEGEND, RAT_X, y)
    f.outline()
    return f


def rat() -> dict:
    run = [_rat_frame(b, fr, bob, (i % 2) * (1 if i < 2 else -1)) for i, (b, fr, bob) in enumerate(RAT_RUN)]
    return {"run": run}


# --- Husk ---------------------------------------------------------------

HUSK_W = HUSK_H = 40
HUSK_LEGEND = {
    "k": "ash 3", "K": "ash 4", "o": "rad glow", "m": "shadow",
    "x": "rust 2", "X": "rust 3", "r": "rust 1",
    "g": "rad 3", "G": "rad glow",
}
# Hunched: head pushed forward and low, back rounded.
HUSK_BODY = [
    ".........kkk.",
    "........kKKKk",
    ".......kKKKoK",
    ".......kKKKKK",
    ".......kKKmmk",
    "....xxkkKk...",
    "...xXXXkKk...",
    "..xXXXXXKk...",
    "..xXXgXKKk...",
    "..xXXXXKKk...",
    "..xXXXXKGk...",
    "...xXXXKk....",
    "...xXXXXk....",
    "...rXrXrX....",
    "...r..r.r....",
]
HUSK_X, HUSK_Y = 13, 13
H_HIP_B, H_HIP_F = (18, 26), (20, 26)
H_SHOULDER = (21, 20)
# Shuffle: (back knee, back foot), (front knee, front foot), bob, arm sway.
HUSK_WALK = [
    ([(17, 32), (15, 39)], [(22, 32), (23, 39)], 0, 0),
    ([(18, 32), (17, 39)], [(21, 32), (21, 39)], 1, 1),
    ([(19, 32), (19, 38)], [(20, 32), (19, 39)], 0, 2),
    ([(21, 32), (22, 39)], [(18, 32), (16, 39)], 0, 1),
    ([(20, 32), (20, 39)], [(19, 32), (18, 39)], 1, 0),
    ([(19, 32), (18, 39)], [(19, 32), (20, 38)], 0, -1),
]


def _husk_frame(back: list, front: list, bob: int, sway: int) -> Frame:
    f = Frame(HUSK_W, HUSK_H)
    hb, hf = (H_HIP_B[0], H_HIP_B[1] + bob), (H_HIP_F[0], H_HIP_F[1] + bob)
    sh = (H_SHOULDER[0] - 3, H_SHOULDER[1] + bob)
    # Back arm dangles behind the front one.
    arm(f, sh, (sh[0] + 3 + sway, sh[1] + 5), (sh[0] + 6 + sway, sh[1] + 10), "ash 3", "ash 3")
    leg(f, hb, back[0], back[1], "ash 3", "ash 3", boot_len=3)
    leg(f, hf, front[0], front[1], "ash 4", "ash 4", boot_len=3)
    f.blit(HUSK_BODY, HUSK_LEGEND, HUSK_X, HUSK_Y + bob)
    s2 = (H_SHOULDER[0], H_SHOULDER[1] + bob)
    hand = (s2[0] + 6 - sway, s2[1] + 10)
    arm(f, s2, (s2[0] + 3 - sway, s2[1] + 5), hand, "ash 5", "ash 5")
    f.put(hand[0] + 1, hand[1] + 1, "ash 5")  # claws
    f.put(hand[0] + 2, hand[1], "ash 5")
    f.put(s2[0] + 2 - sway, s2[1] + 3, "rad 3")  # sore on the arm
    f.outline()
    return f


def husk() -> dict:
    return {"walk": [_husk_frame(b, fr, bob, s) for b, fr, bob, s in HUSK_WALK]}


def build() -> dict:
    out = {}
    out.update({"rat_" + k: v for k, v in rat().items()})
    out.update({"husk_" + k: v for k, v in husk().items()})
    return out
