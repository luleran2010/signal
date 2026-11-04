"""Build Level 1 game art from raw ComfyUI output.

Usage: python3 tools/art/build_level01.py RAW_DIR
RAW_DIR holds the ComfyUI files (bg_level01_*, tex_level01_*, icon_*). Writes processed,
palette-snapped art into art/. Prompts and seeds: tools/art/workflows/*.json.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from pixelate import load_gpl, pixelate  # noqa: E402

PAL = load_gpl(ROOT / "art" / "palette" / "signal32.gpl")
OUT = ROOT / "art"


def find(raw: Path, prefix: str) -> Image.Image:
    files = sorted(raw.glob(prefix + "*.png"))
    if not files:
        sys.exit(f"missing raw image {prefix}*")
    return Image.open(files[-1]).convert("RGBA")


def key_white(img: Image.Image, thresh: int = 215) -> Image.Image:
    """Flood-fill near-white background from the borders to transparent."""
    a = np.array(img)
    h, w = a.shape[:2]
    light = (a[:, :, :3].min(axis=2) >= thresh)
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        q.extend([(0, x), (h - 1, x)])
    for y in range(h):
        q.extend([(y, 0), (y, w - 1)])
    while q:
        y, x = q.popleft()
        if 0 <= y < h and 0 <= x < w and not seen[y, x] and light[y, x]:
            seen[y, x] = True
            q.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
    a[seen, 3] = 0
    return Image.fromarray(a)


def key_dark(img: Image.Image, lum: int = 105, bottom_solid: bool = True) -> Image.Image:
    """Keep pixels darker than `lum` (a backlit silhouette); the bright sky becomes transparent."""
    a = np.array(img)
    y = a[:, :, 0] * 0.3 + a[:, :, 1] * 0.59 + a[:, :, 2] * 0.11
    a[:, :, 3] = np.where(y < lum, 255, 0).astype(np.uint8)
    return Image.fromarray(a)


def seamless(img: Image.Image, axis_x: bool = True, axis_y: bool = True) -> Image.Image:
    """Blend the image with a half-shifted copy so it tiles without seams."""
    a = np.array(img.convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    def ramp(n):
        t = np.abs(np.linspace(-1.0, 1.0, n))
        return np.clip((1.0 - t) * 2.0, 0.0, 1.0)  # 1 in the middle, 0 at edges
    mx = ramp(w) if axis_x else np.ones(w)
    my = ramp(h) if axis_y else np.ones(h)
    rolled = np.roll(a, (h // 2 if axis_y else 0, w // 2 if axis_x else 0), axis=(0, 1))
    m = (my[:, None] * mx[None, :])[:, :, None]
    return Image.fromarray((a * m + rolled * (1.0 - m)).astype(np.uint8)).convert("RGBA")


def mirror_tile(img: Image.Image) -> Image.Image:
    """Place the image next to its mirror so the pair tiles seamlessly."""
    out = Image.new("RGBA", (img.width * 2, img.height))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (img.width, 0))
    return out


def outline(img: Image.Image, color=(14, 14, 18, 255)) -> Image.Image:
    a = np.array(img)
    solid = a[:, :, 3] > 0
    grow = np.zeros_like(solid)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grow |= np.roll(solid, (dy, dx), axis=(0, 1))
    edge = grow & ~solid
    a[edge] = color
    return Image.fromarray(a)


def save(img: Image.Image, rel: str) -> None:
    path = OUT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("wrote", path.relative_to(ROOT), img.size)


def backgrounds(raw: Path) -> None:
    sky = find(raw, "bg_level01_sky").filter(ImageFilter.MedianFilter(9))
    save(mirror_tile(pixelate(sky, size=(320, 180), cols=PAL, colors_max=7)), "backgrounds/bg_level01_sky.png")
    # Far layer lighter (haze), near layer darker, so depth reads at a glance.
    for name, height, lum, tint in (("far", 120, 145, (115, 108, 101)), ("near", 84, 130, (44, 42, 47))):
        layer = key_dark(find(raw, f"bg_level01_{name}"), lum)
        w = round(layer.width * height / layer.height)
        small = layer.resize((w, height), Image.BOX)
        arr = np.array(small).astype(np.float32)
        arr[:, :, :3] = arr[:, :, :3] * 0.45 + np.array(tint, np.float32) * 0.55
        px = pixelate(Image.fromarray(arr.astype(np.uint8)), size=(w, height), cols=PAL, colors_max=4, alpha_threshold=160)
        canvas = Image.new("RGBA", (w, 180))
        canvas.paste(px, (0, 180 - height))
        save(mirror_tile(canvas), f"backgrounds/bg_level01_{name}.png")


def tiles(raw: Path) -> None:
    ground = seamless(find(raw, "tex_level01_ground").crop((0, 0, 384, 384)))
    fill = pixelate(ground, size=(32, 32), cols=PAL, colors_max=6)
    # Darken the fill so platforms read against the background.
    fa = np.array(fill).astype(np.int16)
    fa[:, :, :3] = (fa[:, :, :3] * 0.7).astype(np.int16)
    fill = pixelate(Image.fromarray(fa.astype(np.uint8)), size=(32, 32), cols=PAL)
    save(fill, "tiles/tile_level01_fill.png")
    # Top edge: 32x8 strip with an ash crust on top.
    top = fill.crop((0, 0, 32, 8)).copy()
    ta = np.array(top)
    ash6, ash5, ink = (185, 176, 161, 255), (149, 141, 130, 255), (14, 14, 18, 255)
    ta[0, :] = ash6
    ta[1, :] = ash5
    ta[1, ::5] = ash6
    ta[2, ::3] = ash5
    ta[7, :] = ta[7, :]  # keep texture
    top = Image.fromarray(ta)
    save(top, "tiles/tile_level01_top.png")
    planks = seamless(find(raw, "tex_level01_planks").crop((0, 0, 512, 256)), axis_y=False)
    planks = ImageEnhance.Brightness(planks).enhance(0.75)
    p = pixelate(planks, size=(32, 16), cols=PAL, colors_max=5)
    pa = np.array(p)
    pa[0, :] = (176, 106, 53, 255)
    pa[-1, :] = ink
    save(Image.fromarray(pa), "tiles/tile_level01_planks.png")


def icons(raw: Path) -> None:
    for name in ("food", "devices", "ammo", "cure"):
        img = key_white(find(raw, f"icon_{name}"), thresh=195)
        box = img.getbbox()
        img = ImageEnhance.Color(img.crop(box)).enhance(1.6)
        side = max(img.width, img.height)
        sq = Image.new("RGBA", (side, side))
        sq.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
        px = pixelate(sq, size=(12, 12), cols=PAL, colors_max=6, alpha_threshold=140)
        canvas = Image.new("RGBA", (14, 14))
        canvas.paste(px, (1, 1))
        save(outline(canvas), f"sprites/item_{name}.png")


if __name__ == "__main__":
    raw_dir = Path(sys.argv[1])
    backgrounds(raw_dir)
    tiles(raw_dir)
    icons(raw_dir)
