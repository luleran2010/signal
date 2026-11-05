"""Build the Act 2 and 3 art (levels 5 to 10, the two act skies, document and ending pictures)
from raw ComfyUI output.

Usage: python3 tools/art/build_act23.py RAW_DIR [ACT1_RAW_DIR] [part ...]
RAW_DIR holds the images from tools/art/workflows/act2_skies, level05..10_art and ending_art
(named by asset, e.g. bg_level05_far.png). ACT1_RAW_DIR holds the Act 1 map paper
(doc_map_fragment), reused for the second map fragment so the two halves match.
Parts: menu skies sky3 l05 l06 l07 l08 l09 l10 docs ending (default: all).
Writes palette-snapped art into art/ and a TerrainStyle per level into data/terrain/.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_act1 import band, full_layer, map_fragment as _unused, skyline, terrain  # noqa: E402,F401
from build_act1 import RELAYS, ROADS  # noqa: E402
from build_level01 import PAL, find, mirror_tile, outline, save  # noqa: E402
from pixelate import pixelate  # noqa: E402

RUST1, DUSK2, RAD1, INK3 = (42, 26, 22), (94, 63, 66), (29, 46, 18), (14, 14, 18)


def sky(raw: Path, name: str, keep: float, colors: int = 7) -> None:
    """Full-screen sky layer from the top `keep` share of the image (drops any ground strip)."""
    img = find(raw, name)
    img = img.crop((0, 0, img.width, int(img.height * keep))).filter(ImageFilter.MedianFilter(9))
    save(mirror_tile(pixelate(img, size=(320, 180), cols=PAL, colors_max=colors)), f"backgrounds/{name}.png")


def skies(raw: Path) -> None:
    sky(raw, "bg_act2_sky", 0.72)
    sky3(raw)


def sky3(raw: Path) -> None:
    """Act 3 sky (second round, act3_sky_v2)."""
    sky(raw, "bg_act3_sky", 0.85)


def l05(raw: Path) -> None:
    skyline(raw, "bg_level05_far", 118, 125, DUSK2, crop_top=0.15)
    skyline(raw, "bg_level05_near", 96, 80, RUST1)
    terrain(raw, "level05", "tex_level05_ground", "tex_level05_catwalk", (0, 0, 384, 384), 0.7,
            ((115, 108, 101, 255), (87, 82, 79, 255)), (209, 142, 74, 255))


def l06(raw: Path) -> None:
    skyline(raw, "bg_level06_far", 104, 125, DUSK2, crop_top=0.25)
    skyline(raw, "bg_level06_near", 84, 85, RUST1, crop_top=0.2)
    terrain(raw, "level06", "tex_level06_ground", "tex_level06_planks", (0, 0, 384, 384), 0.65,
            ((122, 143, 154, 255), (74, 93, 107, 255)), (149, 141, 130, 255))


def l07(raw: Path) -> None:
    full_layer(raw, "bg_level07_far", 0.7, 8)
    terrain(raw, "level07", "tex_level07_ground", "tex_level07_plate", (0, 0, 384, 384), 0.7,
            ((115, 108, 101, 255), (87, 82, 79, 255)), (122, 143, 154, 255))


def l08(raw: Path) -> None:
    skyline(raw, "bg_level08_far", 112, 120, DUSK2, crop_top=0.2)
    band(raw, "bg_level08_near", 56, 0.6, RUST1, 0.5)
    terrain(raw, "level08", "tex_level08_ground", "tex_level08_scrap", (0, 0, 384, 384), 0.7,
            ((176, 106, 53, 255), (138, 79, 44, 255)), (138, 79, 44, 255))


def l09(raw: Path) -> None:
    """Second round (level09_art_v2): backlit silhouettes keyed like the other skylines."""
    skyline(raw, "bg_level09_far", 112, 120, RAD1, crop_top=0.2)
    skyline(raw, "bg_level09_near", 88, 95, INK3, crop_top=0.2)
    terrain(raw, "level09", "tex_level09_ground", "tex_level09_slab", (0, 0, 384, 384), 0.75,
            ((63, 107, 28, 255), (44, 42, 47, 255)), (122, 143, 154, 255))


def l10(raw: Path) -> None:
    """The far image (storm sky, mountains, the masts) is the whole backdrop; the near lattice is keyed."""
    img = find(raw, "bg_level10_far").filter(ImageFilter.MedianFilter(5))
    save(mirror_tile(pixelate(img, size=(320, 180), cols=PAL, colors_max=10)), "backgrounds/bg_level10_far.png")
    skyline(raw, "bg_level10_near", 150, 70, INK3)
    terrain(raw, "level10", "tex_level10_ground", "tex_level10_girder", (0, 0, 384, 384), 0.7,
            ((115, 108, 101, 255), (87, 82, 79, 255)), (176, 106, 53, 255))


# Second map fragment: Relay 7 (left edge, shared with fragment one) on across the crater to Northlight.
RELAYS2 = [(6, 18), (40, 34), (80, 14)]
ROADS2 = [[(0, 30), (22, 36), (46, 52), (70, 60), (95, 66)], [(10, 0), (16, 20), (30, 40), (34, 72)]]


def _draw_line(a: np.ndarray, p0, p1, col, dotted: bool = False) -> None:
    n = max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]), 1)
    for i in range(n + 1):
        if dotted and (i // 2) % 2:
            continue
        x = round(p0[0] + (p1[0] - p0[0]) * i / n)
        y = round(p0[1] + (p1[1] - p0[1]) * i / n)
        if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]:
            a[y, x] = col


def map_fragment2(raw1: Path) -> None:
    img = find(raw1, "doc_map_fragment").transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    box = img.convert("L").point(lambda v: 255 if v > 120 else 0).getbbox()
    paper = ImageEnhance.Color(img.crop(box) if box else img).enhance(0.85)
    px = pixelate(ImageEnhance.Contrast(paper).enhance(0.8), size=(96, 72), cols=PAL, colors_max=5)
    a = np.array(px)
    ink, faded, red, star = (63, 60, 62, 255), (115, 108, 101, 255), (209, 69, 46, 255), (232, 185, 110, 255)
    for road in ROADS2:
        for p0, p1 in zip(road, road[1:]):
            _draw_line(a, p0, p1, faded)
    # The crater: a ring of dark dots between the towers.
    for t in range(0, 360, 20):
        cx, cy = 58 + round(10 * np.cos(np.radians(t))), 40 + round(7 * np.sin(np.radians(t)))
        a[cy, cx] = ink
    for p0, p1 in zip(RELAYS2, RELAYS2[1:]):
        _draw_line(a, p0, p1, red, dotted=True)
    for cx, cy in RELAYS2[:2]:
        for dx, dy in ((-2, -1), (-2, 0), (-2, 1), (2, -1), (2, 0), (2, 1), (-1, -2), (0, -2), (1, -2), (-1, 2), (0, 2), (1, 2)):
            a[cy + dy, cx + dx] = red
        a[cy, cx] = ink
    sx, sy = RELAYS2[2]
    for dx, dy in ((0, -3), (0, -2), (0, 2), (0, 3), (-3, 0), (-2, 0), (2, 0), (3, 0), (-1, -1), (1, -1), (-1, 1), (1, 1), (0, -1), (0, 1), (-1, 0), (1, 0)):
        a[sy + dy, sx + dx] = star
    a[sy, sx] = red
    # Torn left edge: the matching half is fragment one.
    for y in range(72):
        cut = 4 + int(2 * np.sin(y * 0.9) + 1.5 * np.sin(y * 2.3))
        a[y, :max(cut, 0)] = 0
    a = _match_paper(a)
    save(outline(Image.fromarray(a)), "docs/doc_map_fragment2.png")


def _match_paper(a: np.ndarray) -> np.ndarray:
    """Recolour the paper (not the drawn marks) to fragment one's colours, by brightness rank."""
    ref = np.array(Image.open(Path(__file__).resolve().parents[2] / "art/docs/doc_map_fragment.png").convert("RGBA"))
    marks = {(209, 69, 46), (232, 185, 110), (63, 60, 62), (115, 108, 101), (14, 14, 18)}
    def paper_cols(img):
        cols = {tuple(c[:3]) for c in img.reshape(-1, 4) if c[3] > 0} - marks
        return sorted(cols, key=lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2])
    src, dst = paper_cols(a), paper_cols(ref)
    if not src or not dst:
        return a
    out = a.copy()
    for i, c in enumerate(src):
        d = dst[min(len(dst) - 1, round(i * (len(dst) - 1) / max(len(src) - 1, 1)))]
        m = (a[:, :, 0] == c[0]) & (a[:, :, 1] == c[1]) & (a[:, :, 2] == c[2])
        out[m, :3] = d
    return out


def world_map() -> None:
    """Both fragments pinned side by side."""
    root = Path(__file__).resolve().parents[2] / "art" / "docs"
    f1 = Image.open(root / "doc_map_fragment.png").convert("RGBA")
    f2 = Image.open(root / "doc_map_fragment2.png").convert("RGBA")
    out = Image.new("RGBA", (f1.width + f2.width - 8, max(f1.height, f2.height)))
    out.alpha_composite(f1, (0, 0))
    out.alpha_composite(f2, (f1.width - 8, 0))
    save(out, "docs/doc_world_map.png")


def doc_picture(raw: Path, name: str, size: tuple, colors: int, crop_dark: bool = True) -> None:
    img = find(raw, name)
    if crop_dark:
        box = img.convert("L").point(lambda v: 255 if v > 40 else 0).getbbox()
        if box:
            img = img.crop(box)
    img.thumbnail((size[0] * 8, size[1] * 8))
    ratio = min(size[0] / img.width, size[1] / img.height)
    target = (max(1, round(img.width * ratio)), max(1, round(img.height * ratio)))
    save(outline(pixelate(img.filter(ImageFilter.MedianFilter(3)), size=target, cols=PAL, colors_max=colors)), f"docs/{name}.png")


def docs(raw: Path, raw1: Path) -> None:
    doc_picture(raw, "doc_relay_plans", (72, 96), 5)
    map_fragment2(raw1)
    world_map()


def ending(raw: Path) -> None:
    doc_picture(raw, "doc_ship_photo", (96, 72), 6)
    img = find(raw, "pic_northlight").filter(ImageFilter.MedianFilter(5))
    save(pixelate(img, size=(320, 180), cols=PAL, colors_max=16), "backgrounds/pic_northlight.png")


def menu(raw: Path) -> None:
    """Title screen picture (320 x 180) and the gate's route map (172 x 100, the map panel's size)."""
    img = find(raw, "pic_title").filter(ImageFilter.MedianFilter(5))
    save(pixelate(img, size=(320, 180), cols=PAL, colors_max=16), "backgrounds/pic_title.png")
    m = find(raw, "pic_route_map").filter(ImageFilter.MedianFilter(5))
    save(pixelate(m, size=(172, 100), cols=PAL, colors_max=12), "ui/route_map.png")


if __name__ == "__main__":
    raw_dir = Path(sys.argv[1])
    raw1 = Path(sys.argv[2]) if len(sys.argv) > 2 and not sys.argv[2].isalpha() and "/" in sys.argv[2] else None
    parts = [p for p in sys.argv[2:] if "/" not in p] or ["skies", "l05", "l06", "l07", "l08", "l09", "l10", "docs", "ending"]
    for part in parts:
        if part == "docs":
            docs(raw_dir, raw1 or raw_dir)
        else:
            globals()[part](raw_dir)
        print("built", part)
