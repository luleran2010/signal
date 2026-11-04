"""Signal enemy sprites: ash rat (28 x 16) and husk (40 x 40). Both face right.

Design reference: tools/art_tests/raw/characters/ash_rat_s5213, husk_s5311 (house-style concepts).
"""
from PIL import Image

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


# --- Deaths -------------------------------------------------------------

def _rat_dead(lift: int, flipped: bool, legs: list, eye_shut: bool = True) -> Frame:
    """Rat death pose. flipped = belly up; legs = per-leg (dx, dy) foot offsets from the body."""
    f = Frame(RAT_W, RAT_H)
    body = RAT_BODY[::-1] if flipped else RAT_BODY
    if eye_shut:
        body = [row.replace("R", "d") for row in body]
    top = 15 - len(body) + 1 - lift - (0 if flipped else 2)
    tail_y = top + (3 if flipped else 4)
    for a, b in zip([(RAT_X + 1, tail_y), (RAT_X - 2, tail_y + 1)], [(RAT_X - 2, tail_y + 1), (RAT_X - 6, tail_y + 1)]):
        f.line(a, b, "dusk 3")
    hips = [RAT_X + 3, RAT_X + 5, RAT_X + 13, RAT_X + 15]
    base_y = top if flipped else top + 7
    for hx, (dx, dy) in zip(hips, legs):
        f.line((hx, base_y), (hx + dx, base_y + dy), "ash 4")
    f.blit(body, RAT_LEGEND, RAT_X, top)
    f.outline()
    return f


def rat_die() -> list:
    splay = [(-2, 3), (-1, 3), (1, 3), (2, 3)]
    up = [(-1, -3), (0, -3), (0, -3), (1, -3)]
    twitch = [(-2, -2), (1, -3), (-1, -2), (2, -3)]
    curl = [(0, -2), (1, -2), (0, -2), (1, -2)]
    return [
        _rat_dead(2, False, splay, eye_shut=False),   # knocked up
        _rat_dead(3, True, up),                        # flips over in the air
        _rat_dead(0, True, up),                        # lands belly up
        _rat_dead(0, True, twitch),                    # twitch
        _rat_dead(0, True, curl),                      # still
    ]


HUSK_LYING = [
    "...........xxxxx.............",
    "....kk...xXXXgXXXk.......kkk.",
    "...kKKk.xXXXXXXXXXKkkkkkkKKKk",
    "..kK..kkXXXXXXGXXXKKKKKKkKKoK",
    ".kk....krXrXrrrXrkkkkkkkkKKmm",
]


def _husk_pose(bob: int, back: list, front: list, lean: int, arm_hand: tuple) -> Frame:
    """Husk with bent legs: body lowered by bob and pushed forward by lean."""
    f = Frame(HUSK_W, HUSK_H)
    hb, hf = (H_HIP_B[0] + lean, H_HIP_B[1] + bob), (H_HIP_F[0] + lean, H_HIP_F[1] + bob)
    leg(f, hb, back[0], back[1], "ash 3", "ash 3", boot_len=3)
    leg(f, hf, front[0], front[1], "ash 4", "ash 4", boot_len=3)
    f.blit(HUSK_BODY, HUSK_LEGEND, HUSK_X + lean, HUSK_Y + bob)
    s2 = (H_SHOULDER[0] + lean, H_SHOULDER[1] + bob)
    arm(f, s2, (s2[0] + 2, s2[1] + 5), (s2[0] + arm_hand[0], s2[1] + arm_hand[1]), "ash 5", "ash 5")
    return f


def _lying() -> Frame:
    f = Frame(HUSK_W, HUSK_H)
    f.blit(HUSK_LYING, HUSK_LEGEND, 6, 35)
    return f


def _dissolve(base: Frame, amount: float, seed: int) -> Frame:
    """Turn part of the body into radiation glow; amount 0..1 also removes pixels and adds rising sparks."""
    f = Frame(HUSK_W, HUSK_H)
    for y in range(HUSK_H):
        for x in range(HUSK_W):
            c = base.get(x, y)
            if c[3] == 0:
                continue
            h = (x * 73 + y * 151 + seed * 37) % 100 / 100.0
            if h < amount * 0.6:
                continue                      # gone
            if h < amount:
                f.put(x, y, "rad glow" if (x + y) % 3 == 0 else "rad 3")
            else:
                f.put(x, y, c)
    for i in range(int(amount * 10)):          # sparks drifting up
        sx = 8 + (i * 7 + seed * 5) % 26
        sy = 33 - int(amount * 14) - (i * 5) % 9
        f.put(sx, sy, "rad glow" if i % 2 else "rad 3")
    return f


def husk_die() -> list:
    hit = _husk_frame(*HUSK_WALK[0])
    buckle = _husk_pose(4, [(16, 34), (14, 39)], [(23, 35), (21, 39)], 1, (5, 11)).outline()
    kneel = _husk_pose(8, [(17, 37), (13, 39)], [(23, 38), (19, 39)], 3, (6, 10)).outline()
    fall_src = _husk_pose(8, [(17, 37), (13, 39)], [(23, 38), (19, 39)], 3, (8, 6))
    fall = Frame(HUSK_W, HUSK_H)
    fall.img.alpha_composite(fall_src.img.rotate(-40, Image.NEAREST, center=(18, 39), translate=(3, 0)))
    fall.px = fall.img.load()
    lying = _lying()
    frames = [hit, buckle, kneel, fall.outline(), lying.outline()]
    for i, amt in enumerate((0.25, 0.5, 0.75, 0.95)):
        frames.append(_dissolve(lying, amt, i).outline("rad 1"))
    return frames


def build() -> dict:
    out = {"rat_die": rat_die(), "husk_die": husk_die()}
    out.update({"rat_" + k: v for k, v in rat().items()})
    out.update({"husk_" + k: v for k, v in husk().items()})
    return out
