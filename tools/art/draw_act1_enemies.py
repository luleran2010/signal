"""Signal Act 1 monster sprites: glow hound, spitter, ceiling crawler and the Brood Mother boss.

All face right and are drawn as pixels on the Signal 32 palette (see char_rig.py).
Used by draw_characters.py.
"""
from PIL import Image

from char_rig import Frame


def ellipse(f: Frame, cx: float, cy: float, rx: float, ry: float, color) -> None:
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / max(rx, 0.5)) ** 2 + ((y - cy) / max(ry, 0.5)) ** 2 <= 1.0:
                f.put(x, y, color)


def recolor(f: Frame, mapping: dict) -> Frame:
    """Copy of a frame with some palette colours swapped (by colour name)."""
    from char_rig import P
    out = Frame(f.w, f.h)
    swap = {P[a]: P[b] for a, b in mapping.items()}
    for y in range(f.h):
        for x in range(f.w):
            c = f.get(x, y)
            if c[3]:
                out.px[x, y] = swap.get(c, c)
    return out


def flip_v(f: Frame, base: int) -> Frame:
    """Upside-down copy, resting on row `base` (for belly-up deaths)."""
    out = Frame(f.w, f.h)
    flipped = f.img.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    box = flipped.getbbox()
    if box:
        part = flipped.crop(box)
        out.img.alpha_composite(part, (box[0], max(0, base - part.height + 1)))
        out.px = out.img.load()
    return out


def lie_down(f: Frame, base: int) -> Frame:
    """Copy rotated onto its back (falling backwards), resting on row `base`."""
    out = Frame(f.w, f.h)
    rot = f.img.rotate(90, Image.NEAREST, expand=True)
    box = rot.getbbox()
    if box:
        part = rot.crop(box)
        x = max(0, (f.w - part.width) // 2)
        out.img.alpha_composite(part.crop((0, 0, min(part.width, f.w), part.height)), (x, max(0, base - part.height + 1)))
        out.px = out.img.load()
    return out


# --- Glow hound (34 x 20) -----------------------------------------------

HOUND_W, HOUND_H = 34, 20
HOUND_LEGEND = {"k": "ash 3", "K": "ash 4", "d": "ash 2", "g": "rad 3", "G": "rad glow",
                "o": "rad glow", "m": "ink", "t": "bone", "R": "warning"}
HOUND_BODY = [
    "...................k.k....",
    "..................kKkKk...",
    ".......GgG..gGg..kKKKKKk..",
    "...kkkkKKKKKKKKkkKKKKoKKk.",
    "..kKKKKKKKKKKKKKKKKKKKKKKm",
    ".kKKKdddKKKKKKKKKKdKKKttm.",
    ".kKKddddKKKKKKKddddKk.....",
    "..kkddddddddddddddk.......",
]
HX, HY = 4, 4
# Gallop: (back pair foot dx, front pair foot dx, bob)
HOUND_RUN = [((-3, 1), (-1, 3), 0), ((0, -2), (2, 0), -1), ((3, 0), (3, -2), 0), ((0, 2), (0, 1), 1)]


def _hound(back: tuple, front: tuple, bob: int, body=HOUND_BODY, ears: bool = True, low: int = 0) -> Frame:
    f = Frame(HOUND_W, HOUND_H)
    y = HY + bob + low
    # Tail: thin and ragged, up and back.
    for a, b in (((HX + 2, y + 4), (HX - 1, y + 2)), ((HX - 1, y + 2), (HX - 3, y - 1 + bob))):
        f.line(a, b, "ash 3")
    for i, (hx, dx) in enumerate(((HX + 4, back[0]), (HX + 6, back[1]))):
        f.line((hx, y + 7), (hx - 1 + dx // 2, y + 11 - low // 2), "ash 2" if i == 0 else "ash 3", 2 if i else 1)
        f.line((hx - 1 + dx // 2, y + 11 - low // 2), (hx + dx, 19), "ash 2" if i == 0 else "ash 3", 1)
    for i, (hx, dx) in enumerate(((HX + 17, front[0]), (HX + 19, front[1]))):
        f.line((hx, y + 7), (hx + dx, 19), "ash 2" if i == 0 else "ash 3", 2 if i else 1)
    rows = body if ears else ["." * len(body[0]), "." * len(body[0])] + body[2:]
    f.blit(rows, HOUND_LEGEND, HX, y)
    f.outline()
    return f


def hound() -> dict:
    run = [_hound(b, fr, bob) for b, fr, bob in HOUND_RUN]
    glow_body = [r.replace("g", "G") for r in HOUND_BODY]
    glow = [recolor(_hound((-2, 0), (1, 2), 1, glow_body, low=1), {"ash 4": "ash 5"}),
            recolor(_hound((-2, 0), (1, 2), 2, glow_body, low=2), {"ash 4": "ash 5", "ash 3": "ash 4"})]
    charge = [_hound((-5, -3), (4, 6), 1, glow_body, ears=False), _hound((-1, 1), (1, 3), 0, glow_body, ears=False)]
    pant_body = [r.replace("ttm.", "tRm.") for r in HOUND_BODY]
    pant = [_hound((-1, 1), (0, 1), 1, pant_body), _hound((-1, 1), (0, 1), 2, pant_body)]
    dim = [r.replace("G", "g").replace("o", "k") for r in HOUND_BODY]
    hit = _hound((-3, 2), (2, 4), -2, dim)
    side = flip_v(_hound((0, 1), (0, 1), 0, dim), 19)
    still = recolor(side, {"rad 3": "rad 2"})
    gone = recolor(side, {"rad 3": "rad 1", "ash 4": "ash 3"})
    return {"run": run, "glow": glow, "charge": charge, "pant": pant, "die": [hit, side, still, gone]}


# --- Spitter (28 x 28) ---------------------------------------------------

SPIT_W = SPIT_H = 28
SPIT_LEGEND = {"k": "dusk 2", "K": "dusk 3", "g": "rad 2", "G": "rad 3", "H": "rad glow",
               "o": "warning", "m": "ink", "R": "blood 2"}
SPIT_BODY = [
    ".......kkk...",
    "......kKKKk..",
    "......kKoKKk.",
    ".....kKKKKKmm",
    ".....kgGGgk..",
    "....kgGGGGgk.",
    "...kkgGHGGgk.",
    "..kKKkgggggk.",
    ".kKKKKkkkkk..",
    ".kKKKKKKk....",
    ".kKKKKKKk....",
    "..kKKKKk.....",
    "..kkkkkk.....",
]
SX, SY = 7, 4


def _spitter(step: int, bob: int = 0, body=SPIT_BODY, lean: int = 0) -> Frame:
    f = Frame(SPIT_W, SPIT_H)
    y = SY + bob
    hip_b, hip_f = (SX + 3, y + 12), (SX + 6, y + 12)
    swing = [(-2, 2), (0, 0), (2, -2), (0, 0)][step % 4]
    for hip, dx, col in ((hip_b, swing[0], "dusk 1"), (hip_f, swing[1], "dusk 2")):
        knee = (hip[0] + 2 + dx // 2, hip[1] + 5)
        f.line(hip, knee, col, 2)
        f.line(knee, (hip[0] + dx - 1, 27), col, 1)
        f.put(hip[0] + dx, 27, col)
    f.blit(body, SPIT_LEGEND, SX + lean, y)
    sh = (SX + 4 + lean, y + 9)
    f.line(sh, (sh[0] + 4, sh[1] + 5 + (step % 2)), "dusk 3", 1)
    f.put(sh[0] + 5, sh[1] + 6 + (step % 2), "bone")
    f.outline()
    return f


def spitter() -> dict:
    walk = [_spitter(i, (i % 2)) for i in range(4)]
    swell = [r.replace("g", "G").replace("H", "H") for r in SPIT_BODY]
    swell[5] = "...kgGGHGGgk."
    gape = list(swell)
    gape[3] = ".....kKKKKKRm"
    gape[4] = ".....kgGGgkRR"
    spit = [_spitter(1, 0, swell, -1), _spitter(1, -1, gape, 0), _spitter(1, 0, SPIT_BODY, 1)]
    hit = _spitter(0, -2, [r.replace("o", "m") for r in SPIT_BODY], -1)
    fold = lie_down(_spitter(0, 0, [r.replace("o", "m") for r in SPIT_BODY]), 27)
    burst = recolor(fold, {"rad 3": "rad glow", "rad 2": "rad 3"})
    still = recolor(fold, {"rad 3": "rad 2", "rad 2": "rad 1"})
    return {"walk": walk, "spit": spit, "die": [hit, burst, fold, still]}


# --- Ceiling crawler (24 x 16) -------------------------------------------

CRAWL_W, CRAWL_H = 24, 16
CRAWL_LEGEND = {"k": "rust 2", "K": "rust 3", "p": "rust 4", "o": "pale amber", "m": "ink"}
CRAWL_BODY = [
    "..kkkkkk....",
    ".kKKKKKKkk..",
    "kKKpKKpKKKoo",
    "kKKKKKKKKKKm",
    ".kkKKKKKKkk.",
    "...kkkkkk...",
]
CX, CY = 6, 5
# Leg tips (dx, dy) for the three near legs; far legs mirror with an offset.
CRAWL_LEGS = [[(-6, 5), (0, 5), (6, 5)], [(-5, 4), (1, 5), (5, 4)], [(-6, 5), (-1, 5), (6, 5)], [(-7, 4), (0, 4), (7, 5)]]


def _crawler(tips: list, bob: int = 0, curl: bool = False) -> Frame:
    f = Frame(CRAWL_W, CRAWL_H)
    y = CY + bob
    roots = [(CX + 3, y + 4), (CX + 6, y + 4), (CX + 9, y + 4)]
    for (rx, ry), (dx, dy) in zip(roots, tips):
        if curl:
            f.line((rx, ry), (rx + dx // 3, ry + 2), "rust 1")
            continue
        mid = (rx + dx // 2, ry - 2)
        f.line((rx, ry), mid, "rust 1")
        f.line(mid, (rx + dx, ry + dy), "rust 1")
    f.blit(CRAWL_BODY, CRAWL_LEGEND, CX, y)
    f.outline()
    return f


def crawler() -> dict:
    walk = [_crawler(t, i % 2) for i, t in enumerate(CRAWL_LEGS)]
    hang = [_crawler([(-8, 4), (0, 5), (8, 4)]), _crawler([(-7, 5), (1, 5), (7, 3)])]
    drop = [_crawler([(0, 0)] * 3, 0, curl=True)]
    dead = flip_v(_crawler([(-3, -3), (0, -4), (3, -3)]), 15)
    return {"hang": hang, "drop": drop, "walk": walk,
            "die": [drop[0], dead, recolor(dead, {"pale amber": "rust 4"}), recolor(dead, {"pale amber": "rust 2", "rust 4": "rust 3"})]}


def build() -> dict:
    return {"glow_hound": hound(), "spitter": spitter(), "crawler": crawler()}
