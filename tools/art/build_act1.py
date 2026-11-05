"""Build the Act 1 level art (levels 2 to 4) and the first map fragment from raw ComfyUI output.

Usage: python3 tools/art/build_act1.py RAW_DIR [--preview DIR]
RAW_DIR holds bg_level0N_*, tex_level0N_* and doc_map_fragment (tools/art/workflows/level0N_art.json).
Writes palette-snapped art into art/ and a TerrainStyle resource per level into data/terrain/.
Act 1 shares level 1's grey dawn sky.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_level01 import PAL, ROOT, find, key_dark, mirror_tile, outline, save, seamless  # noqa: E402
from pixelate import pixelate  # noqa: E402

INK = (14, 14, 18, 255)


def _tinted_layer(img: Image.Image, height: int, tint: tuple, mix: float, colors: int) -> Image.Image:
    w = round(img.width * height / img.height)
    small = img.resize((w, height), Image.BOX)
    arr = np.array(small).astype(np.float32)
    arr[:, :, :3] = arr[:, :, :3] * (1.0 - mix) + np.array(tint, np.float32) * mix
    return pixelate(Image.fromarray(arr.astype(np.uint8)), size=(w, height), cols=PAL, colors_max=colors, alpha_threshold=160)


def skyline(raw: Path, name: str, height: int, lum: int, tint: tuple, crop_top: float = 0.0) -> None:
    """Backlit silhouette layer: keep what is darker than the sky, tint it, pin it to the bottom."""
    img = find(raw, name)
    if crop_top > 0.0:
        img = img.crop((0, int(img.height * crop_top), img.width, img.height))
    layer = key_dark(img.filter(ImageFilter.MedianFilter(3)), lum)
    px = _tinted_layer(layer, height, tint, 0.55, 4)
    canvas = Image.new("RGBA", (px.width, 180))
    canvas.paste(px, (0, 180 - height))
    save(mirror_tile(canvas), f"backgrounds/{name}.png")


def band(raw: Path, name: str, height: int, top: float, tint: tuple, mix: float) -> None:
    """Opaque lower band (no keying) for scenes without a bright sky: cropped from `top` down."""
    img = find(raw, name)
    img = img.crop((0, int(img.height * top), img.width, img.height)).filter(ImageFilter.MedianFilter(3))
    px = _tinted_layer(img, height, tint, mix, 5)
    canvas = Image.new("RGBA", (px.width, 180))
    canvas.paste(px, (0, 180 - height))
    save(mirror_tile(canvas), f"backgrounds/{name}.png")


def full_layer(raw: Path, name: str, darken: float, colors: int) -> None:
    """Opaque full-screen layer (the tunnel wall in level 4)."""
    img = ImageEnhance.Brightness(find(raw, name)).enhance(darken)
    px = pixelate(img, size=(320, 180), cols=PAL, colors_max=colors)
    save(mirror_tile(px), f"backgrounds/{name}.png")


def terrain(raw: Path, level: str, ground: str, plat: str, ground_crop: tuple, dark: float,
            crust: tuple, plat_top: tuple) -> None:
    g = seamless(find(raw, ground).crop(ground_crop))
    fill = pixelate(g, size=(32, 32), cols=PAL, colors_max=6)
    fa = np.array(fill).astype(np.int16)
    fa[:, :, :3] = (fa[:, :, :3] * dark).astype(np.int16)
    fill = pixelate(Image.fromarray(fa.astype(np.uint8)), size=(32, 32), cols=PAL)
    save(fill, f"tiles/tile_{level}_fill.png")
    ta = np.array(fill.crop((0, 0, 32, 8)).copy())
    ta[0, :] = crust[0]
    ta[1, :] = crust[1]
    ta[1, ::5] = crust[0]
    ta[2, ::3] = crust[1]
    save(Image.fromarray(ta), f"tiles/tile_{level}_top.png")
    p = seamless(find(raw, plat).crop((0, 0, 512, 256)), axis_y=False)
    p = pixelate(ImageEnhance.Brightness(p).enhance(0.8), size=(32, 16), cols=PAL, colors_max=5)
    pa = np.array(p)
    pa[0, :] = plat_top
    pa[-1, :] = INK
    save(Image.fromarray(pa), f"tiles/tile_{level}_platform.png")
    write_style(level)


def write_style(level: str) -> None:
    res = "res://art/tiles/tile_" + level
    text = (f'[gd_resource type="Resource" load_steps=5 format=3]\n\n'
            f'[ext_resource type="Script" path="res://data/terrain_style.gd" id="1"]\n'
            f'[ext_resource type="Texture2D" path="{res}_fill.png" id="2"]\n'
            f'[ext_resource type="Texture2D" path="{res}_top.png" id="3"]\n'
            f'[ext_resource type="Texture2D" path="{res}_platform.png" id="4"]\n\n'
            f'[resource]\nscript = ExtResource("1")\nfill = ExtResource("2")\ntop = ExtResource("3")\n'
            f'platform = ExtResource("4")\n')
    path = ROOT / "data" / "terrain" / f"{level}.tres"
    if not path.exists():  # keep the UID Godot gave an existing style
        path.write_text(text)
        print("wrote", path.relative_to(ROOT))


# Relay stations and the line linking them, in map pixels (the fragment shows three of them).
RELAYS = [(18, 50), (47, 33), (78, 18)]
ROADS = [[(0, 60), (20, 52), (34, 50), (52, 42), (70, 40), (95, 30)], [(40, 71), (44, 52), (47, 33), (55, 12), (58, 0)]]


def map_fragment(raw: Path) -> None:
    """Worn paper from the AI image, with roads and the relay route drawn on so it reads at 96 x 72."""
    img = find(raw, "doc_map_fragment")
    box = img.convert("L").point(lambda v: 255 if v > 120 else 0).getbbox()
    paper = img.crop(box) if box else img
    paper = ImageEnhance.Color(paper).enhance(0.85)
    px = pixelate(ImageEnhance.Contrast(paper).enhance(0.8), size=(96, 72), cols=PAL, colors_max=5)
    a = np.array(px)
    ink, faded, red = (63, 60, 62, 255), (115, 108, 101, 255), (209, 69, 46, 255)

    def line(p0, p1, col, dotted=False):
        n = max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]), 1)
        for i in range(n + 1):
            if dotted and (i // 2) % 2:
                continue
            x = round(p0[0] + (p1[0] - p0[0]) * i / n)
            y = round(p0[1] + (p1[1] - p0[1]) * i / n)
            if 0 <= x < 96 and 0 <= y < 72:
                a[y, x] = col

    for road in ROADS:
        for p0, p1 in zip(road, road[1:]):
            line(p0, p1, faded)
    for p0, p1 in zip(RELAYS, RELAYS[1:]):
        line(p0, p1, red, dotted=True)
    for cx, cy in RELAYS:
        for dx, dy in ((-2, -1), (-2, 0), (-2, 1), (2, -1), (2, 0), (2, 1), (-1, -2), (0, -2), (1, -2), (-1, 2), (0, 2), (1, 2)):
            a[cy + dy, cx + dx] = red
        a[cy, cx] = ink
    # Torn right edge: the rest of the map is missing.
    for y in range(72):
        cut = 90 + int(3 * np.sin(y * 0.9) + 2 * np.sin(y * 2.3))
        a[y, cut:] = 0
    save(outline(Image.fromarray(a)), "docs/doc_map_fragment.png")


if __name__ == "__main__":
    raw_dir = Path(sys.argv[1])
    ash5, ash6 = (149, 141, 130, 255), (185, 176, 161, 255)
    skyline(raw_dir, "bg_level02_far", 116, 120, (115, 108, 101))
    skyline(raw_dir, "bg_level02_near", 92, 95, (44, 42, 47))
    skyline(raw_dir, "bg_level03_far", 110, 140, (115, 108, 101), crop_top=0.3)
    band(raw_dir, "bg_level03_near", 64, 0.62, (44, 42, 47), 0.5)
    full_layer(raw_dir, "bg_level04_far", 0.75, 8)
    terrain(raw_dir, "level02", "tex_level02_ground", "tex_level02_planks", (0, 0, 384, 384), 0.7,
            (ash6, ash5), (102, 58, 38, 255))
    terrain(raw_dir, "level03", "tex_level03_ground", "tex_level03_girder", (0, 0, 384, 384), 0.75,
            ((149, 141, 130, 255), (115, 108, 101, 255)), (210, 142, 74, 255))
    terrain(raw_dir, "level04", "tex_level04_ground", "tex_level04_grate", (320, 400, 704, 784), 0.75,
            ((115, 108, 101, 255), (87, 82, 79, 255)), (122, 143, 154, 255))
    map_fragment(raw_dir)
