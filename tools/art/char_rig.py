"""Tiny pixel rig for Signal character sprites.

Bodies are hand-placed pixel maps (one character per pixel, legend maps chars to palette
colour names); limbs and weapons are drawn per frame as thick pixel lines between joints.
Everything stays on the Signal 32 palette. Used by tools/art/draw_characters.py.
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def load_named_palette(path: Path) -> dict:
    cols = {}
    for line in path.read_text().splitlines():
        parts = line.split()
        if len(parts) >= 4 and all(p.isdigit() for p in parts[:3]):
            cols[" ".join(parts[3:])] = (int(parts[0]), int(parts[1]), int(parts[2]), 255)
    return cols


P = load_named_palette(ROOT / "art" / "palette" / "signal32.gpl")
INK = P["ink"]


class Frame:
    """One sprite frame: a transparent canvas with simple pixel drawing helpers."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h))
        self.px = self.img.load()

    def put(self, x: int, y: int, color) -> None:
        if color is not None and 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = P[color] if isinstance(color, str) else color

    def get(self, x: int, y: int):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[x, y]
        return (0, 0, 0, 0)

    def blit(self, rows: list, legend: dict, x0: int, y0: int) -> None:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != "." and ch != " ":
                    self.put(x0 + i, y0 + j, legend[ch])

    def line(self, p0, p1, color, width: int = 1) -> None:
        """Bresenham line; width 2 thickens across the main direction."""
        x0, y0 = p0
        x1, y1 = p1
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        steep = abs(y1 - y0) >= abs(x1 - x0)
        err = dx + dy
        while True:
            self.put(x0, y0, color)
            if width >= 2:
                if steep:
                    self.put(x0 + 1, y0, color)
                else:
                    self.put(x0, y0 + 1, color)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def rect(self, x: int, y: int, w: int, h: int, color) -> None:
        for j in range(h):
            for i in range(w):
                self.put(x + i, y + j, color)

    def outline(self, color=INK, diagonal: bool = False) -> "Frame":
        """Ink border around every opaque pixel (4-neighbour, or 8 with diagonal)."""
        solid = {(x, y) for y in range(self.h) for x in range(self.w) if self.px[x, y][3] > 0}
        steps = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            steps += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
        edge = set()
        for x, y in solid:
            for dx, dy in steps:
                n = (x + dx, y + dy)
                if n not in solid and 0 <= n[0] < self.w and 0 <= n[1] < self.h:
                    edge.add(n)
        for x, y in edge:
            self.px[x, y] = P[color] if isinstance(color, str) else color
        return self

    def paste(self, other: "Frame", dx: int = 0, dy: int = 0) -> None:
        self.img.alpha_composite(other.img, (max(dx, 0), max(dy, 0)),
                                 (max(-dx, 0), max(-dy, 0)))
        self.px = self.img.load()


def leg(f: Frame, hip, knee, foot, trouser: str, boot: str, toe: int = 1, boot_len: int = 4) -> None:
    """Two-segment leg with a boot at the foot; toe=1 points the boot right."""
    f.line(hip, knee, trouser, 2)
    f.line(knee, (foot[0], foot[1] - 2), trouser, 2)
    fx, fy = foot
    for j in range(2):
        for i in range(boot_len):
            x = fx + (i if toe > 0 else -i) + (0 if toe > 0 else 1)
            f.put(x, fy - 1 + j, boot)


def arm(f: Frame, shoulder, elbow, hand, sleeve: str, glove: str) -> None:
    f.line(shoulder, elbow, sleeve, 2)
    f.line(elbow, hand, sleeve, 2)
    f.put(hand[0], hand[1], glove)
    f.put(hand[0] + 1, hand[1], glove)


def strip(frames: list) -> Image.Image:
    """Lay frames out left to right in one sheet."""
    w, h = frames[0].w, frames[0].h
    sheet = Image.new("RGBA", (w * len(frames), h))
    for i, fr in enumerate(frames):
        sheet.alpha_composite(fr.img, (i * w, 0))
    return sheet
