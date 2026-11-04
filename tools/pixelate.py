"""Turn AI-generated images into clean pixel art on the Signal palette.

Usage:
  python tools/pixelate.py IN.png OUT.png --factor 8
  python tools/pixelate.py IN.png OUT.png --size 320x180 --preview 4

Steps: optional crop -> downscale (box average per cell) -> snap every pixel to the
palette with no dithering -> hard alpha edges -> optional nearest-neighbour preview.
"""
import argparse
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
DEFAULT_PALETTE = HERE.parent / "art" / "palette" / "signal32.gpl"


def load_gpl(path):
    cols = []
    for line in Path(path).read_text().splitlines():
        parts = line.split()
        if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
            cols.append(tuple(int(p) for p in parts[:3]))
    return cols


def palette_image(cols):
    pal = Image.new("P", (1, 1))
    flat = [c for rgb in cols for c in rgb]
    flat += flat[:3] * (256 - len(cols))  # pad with the first colour
    pal.putpalette(flat)
    return pal


def pixelate(img, factor=None, size=None, cols=None, alpha_threshold=128, colors_max=None):
    img = img.convert("RGBA")
    if size:
        w, h = size
    else:
        w, h = max(1, img.width // factor), max(1, img.height // factor)
    # Resize premultiplied so transparent pixels don't bleed their colour into edges.
    small = img.convert("RGBa").resize((w, h), Image.BOX).convert("RGBA")
    alpha = small.getchannel("A").point(lambda a: 255 if a >= alpha_threshold else 0)
    rgb = small.convert("RGB")
    if colors_max:  # first reduce to N colours, then snap those to the palette
        rgb = rgb.quantize(colors_max, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    snapped = rgb.quantize(palette=palette_image(cols), dither=Image.Dither.NONE).convert("RGBA")
    snapped.putalpha(alpha)
    return snapped


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--factor", type=int, default=8, help="downscale factor (ignored if --size)")
    ap.add_argument("--size", help="exact output size WxH, e.g. 320x180")
    ap.add_argument("--palette", default=str(DEFAULT_PALETTE))
    ap.add_argument("--colors", type=int, help="limit to N colours before palette snap")
    ap.add_argument("--alpha", type=int, default=128, help="alpha threshold 0-255")
    ap.add_argument("--preview", type=int, default=0, help="also save an N x nearest preview")
    a = ap.parse_args()

    size = tuple(int(v) for v in a.size.lower().split("x")) if a.size else None
    out = pixelate(Image.open(a.inp), a.factor, size, load_gpl(a.palette), a.alpha, a.colors)
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    out.save(a.out)
    if a.preview > 1:
        p = Path(a.out)
        out.resize((out.width * a.preview, out.height * a.preview), Image.NEAREST).save(
            p.with_name(p.stem + f"_x{a.preview}" + p.suffix))
    print(f"{a.inp} -> {a.out} {out.size}")


if __name__ == "__main__":
    main()
