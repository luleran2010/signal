"""Build the level exit sprite and the Haven panel vignettes from raw ComfyUI output.

Usage: python3 tools/art/build_ui.py RAW_DIR
Prompts and seeds: tools/art/workflows/exit_and_panels.json.
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_haven import keep_largest  # noqa: E402
from build_level01 import PAL, find, key_white, outline, save  # noqa: E402
from pixelate import pixelate  # noqa: E402

VIGNETTE = (60, 42)


def exit_sprite(raw: Path) -> None:
    img = keep_largest(key_white(find(raw, "ui_exit"), thresh=200))
    img = img.crop(img.getbbox())
    h = 56
    w = round(img.width * h / img.height)
    save(outline(pixelate(img, size=(w, h), cols=PAL, colors_max=12, alpha_threshold=150)), "sprites/level_exit.png")


def vignettes(raw: Path) -> None:
    for name in ("clinic", "workshop", "archive"):
        img = ImageEnhance.Color(find(raw, f"ui_{name}")).enhance(0.85)
        px = pixelate(img, size=VIGNETTE, cols=PAL, colors_max=16)
        framed = Image.new("RGBA", (VIGNETTE[0] + 2, VIGNETTE[1] + 2), (14, 14, 18, 255))
        framed.paste(px, (1, 1))
        save(framed, f"ui/vignette_{name}.png")


if __name__ == "__main__":
    raw_dir = Path(sys.argv[1])
    exit_sprite(raw_dir)
    vignettes(raw_dir)
