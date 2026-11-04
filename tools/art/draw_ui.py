"""Hand-drawn small sprites (too small for AI): HUD hearts and hazard icon, checkpoint flags, sign.

Usage: python3 tools/art/draw_ui.py   (writes into art/ui and art/sprites)
Each sprite is a text grid; every letter maps to a Signal 32 palette colour.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
C = {
    ".": None, "k": (14, 14, 18), "s": (28, 27, 33), "a": (63, 60, 62), "g": (115, 108, 101),
    "l": (185, 176, 161), "b": (221, 213, 196), "d": (74, 20, 22), "r": (140, 36, 33),
    "R": (209, 69, 46), "m": (63, 107, 28), "G": (127, 181, 42), "H": (200, 240, 90),
    "w": (70, 39, 29), "W": (102, 58, 38), "o": (138, 79, 44), "A": (209, 142, 74),
    "t": (47, 61, 74), "T": (74, 93, 107),
}

SPRITES = {
    "ui/ui_heart_full": """
.kk.kk.
kRbRRRk
kRRRRrk
.kRRrk.
..krk..
...k...""",
    "ui/ui_heart_empty": """
.kk.kk.
kassssk
kssssak
.kssak.
..kak..
...k...""",
    "ui/ui_rad": """
..kkk..
.kHGGk.
kkkGkkk
kGGkGGk
kGmkmGk
.kk.kk.
.......""",
    "sprites/flag_off": """
.kk.........
kllk........
.lgkkkkkkk..
.gakRRRRrRk.
.gakRrRRRRrk
.gakRRRrRk..
.gakdRRRRRk.
.gakrdRrdk..
.gak.kkkk...
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
.gak........
kTTTk.......
kttttk......
kkkkkk......""",
    "sprites/sign_post": """
kkkkkkkkkkkk
kooooWoooook
kWoooooWoook
kooWooooooWk
kwwwwwwwwwwk
kkkkkkkkkkkk
.....kok....
.....kWk....
.....kok....
.....kWk....
.....kok....
.....kWk....""",
}


def build(grid: str) -> Image.Image:
    rows = [r for r in grid.strip("\n").split("\n")]
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, len(rows)))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            col = C[ch]
            if col:
                img.putpixel((x, y), col + (255,))
    return img


def panel_frame() -> Image.Image:
    """24x24 nine-patch (8 px margins): riveted, slightly rusted metal plate around a dark inside."""
    n = 24
    img = Image.new("RGBA", (n, n), (20, 19, 22, 255))
    px = img.load()
    plate, light, dark, rust = C["a"], (87, 82, 79), C["s"], C["W"]
    for y in range(n):
        for x in range(n):
            edge = min(x, y, n - 1 - x, n - 1 - y)
            if edge == 0:
                px[x, y] = C["k"] + (255,)
            elif edge <= 4:
                c = plate
                if x == edge or y == edge:
                    c = light  # lit top/left of the plate
                if x == n - 1 - edge or y == n - 1 - edge:
                    c = dark  # shaded bottom/right
                if (x * 7 + y * 13) % 17 == 0 and 1 < edge < 4:
                    c = rust
                px[x, y] = c + (255,)
            elif edge == 5:
                px[x, y] = C["k"] + (255,)  # inner groove
    for cx, cy in ((2, 2), (n - 4, 2), (2, n - 4), (n - 4, n - 4)):
        px[cx, cy] = C["l"] + (255,)
        px[cx + 1, cy] = C["g"] + (255,)
        px[cx, cy + 1] = C["g"] + (255,)
        px[cx + 1, cy + 1] = C["k"] + (255,)
    return img


def main() -> None:
    for name, grid in SPRITES.items():
        img = build(grid)
        path = ROOT / "art" / f"{name}.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        img.save(path)
        print("wrote", path.relative_to(ROOT), img.size)
    frame = panel_frame()
    frame.save(ROOT / "art/ui/ui_panel.png")
    print("wrote art/ui/ui_panel.png", frame.size)
    # The reached flag is the same drawing with the cloth recoloured to radiation-free green.
    off = Image.open(ROOT / "art/sprites/flag_off.png")
    swap = {C["R"]: C["G"], C["r"]: C["m"], C["d"]: (29, 46, 18)}
    on = off.copy()
    px = on.load()
    for y in range(on.height):
        for x in range(on.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in swap:
                px[x, y] = swap[(r, g, b)] + (255,)
    on.save(ROOT / "art/sprites/flag_on.png")
    print("wrote art/sprites/flag_on.png", on.size)


if __name__ == "__main__":
    main()
