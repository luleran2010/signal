"""Build Haven building sprites and the radiation sludge texture from raw ComfyUI output.

Usage: python3 tools/art/build_haven.py RAW_DIR
Prompts and seeds: tools/art/workflows/haven_and_hazards.json.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_level01 import PAL, find, key_white, outline, save, seamless  # noqa: E402
from pixelate import pixelate  # noqa: E402

# Target height in game pixels for each building (the street is 180 px tall on screen).
BUILDINGS = {"gate": 100, "clinic": 84, "workshop": 80, "archive": 88, "radio": 112}


def keep_largest(img: Image.Image) -> Image.Image:
    """Drop stray props: keep only the largest connected opaque region."""
    small = img.resize((256, 256), Image.NEAREST)
    a = np.array(small)[:, :, 3] > 0
    labels = np.zeros(a.shape, np.int32)
    best, best_size, cur = 0, 0, 0
    for sy, sx in zip(*np.nonzero(a)):
        if labels[sy, sx]:
            continue
        cur += 1
        size, q = 0, deque([(sy, sx)])
        labels[sy, sx] = cur
        while q:
            y, x = q.popleft()
            size += 1
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < 256 and 0 <= nx < 256 and a[ny, nx] and not labels[ny, nx]:
                    labels[ny, nx] = cur
                    q.append((ny, nx))
        if size > best_size:
            best, best_size = cur, size
    mask = Image.fromarray(((labels == best) * 255).astype(np.uint8)).resize(img.size, Image.NEAREST)
    out = np.array(img)
    out[:, :, 3] = np.minimum(out[:, :, 3], np.array(mask))
    return Image.fromarray(out)


def buildings(raw: Path) -> None:
    for name, height in BUILDINGS.items():
        img = keep_largest(key_white(find(raw, f"haven_{name}"), thresh=200))
        img = img.crop(img.getbbox())
        img = ImageEnhance.Color(img).enhance(0.8)
        w = round(img.width * height / img.height)
        px = pixelate(img, size=(w, height), cols=PAL, colors_max=12, alpha_threshold=150)
        save(outline(px), f"haven/haven_{name}.png")


def sludge(raw: Path) -> None:
    tex = seamless(find(raw, "haven_sludge").crop((0, 0, 512, 512)))
    tex = ImageEnhance.Brightness(ImageEnhance.Color(tex).enhance(0.8)).enhance(0.6)
    save(pixelate(tex, size=(32, 32), cols=PAL, colors_max=4), "tiles/tile_sludge.png")


if __name__ == "__main__":
    raw_dir = Path(sys.argv[1])
    buildings(raw_dir)
    sludge(raw_dir)
