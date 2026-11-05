"""Signal boss sprite: the Brood Mother, a giant rat queen with glowing growths on her back.

54 x 32 frames, facing right, drawn as shaded shapes on the Signal 32 palette. Shapes are laid out
on the original 72 x 44 design grid and scaled by K, so she stays low enough to pass under ledges.
Used by draw_characters.py.
"""
import math

from char_rig import Frame
from draw_act1_enemies import ellipse, recolor

W, H = 54, 32
K = 0.7          # design grid -> sprite pixels
FLOOR = H - 3    # sprite row of design row 41 (where the feet stand)


def _x(x: float) -> int:
    return round(x * K)


def _y(y: float) -> int:
    return round(FLOOR - (41 - y) * K)


def _pt(p: tuple) -> tuple:
    return (_x(p[0]), _y(p[1]))


class _Scaled:
    """Draws on a Frame using design-grid coordinates."""

    def __init__(self, f: Frame):
        self.f = f

    def put(self, x, y, c):
        self.f.put(_x(x), _y(y), c)

    def line(self, a, b, c, w=1):
        self.f.line(_pt(a), _pt(b), c, w)

    def ellipse(self, cx, cy, rx, ry, c):
        ellipse(self.f, cx * K, FLOOR - (41 - cy) * K, rx * K, ry * K, c)


def _sac(f, cx: int, cy: int, r: int, lit: int) -> None:
    """Growth on her back. lit: 2 bright, 1 dull, 0 dead."""
    f.ellipse(cx, cy, r, r, "rad 1" if lit == 0 else "rad 2")
    if lit:
        f.ellipse(cx - 0.5, cy - 0.5, r - 1.6, r - 1.6, "rad 3")
    if lit == 2:
        f.put(cx - 1, cy - 1, "rad glow")
        f.put(cx - r // 2, cy - r // 2, "rad glow")


def frame(legs: int = 0, bob: int = 0, head_dy: int = 0, head_dx: int = 0, jaw: int = 0,
          sacs: int = 2, stretch: int = 0, eyes: str = "warning", dust: int = -1) -> Frame:
    """legs: step phase (0..3); jaw: 0 shut .. 3 wide open; stretch: charge lunge."""
    frame_out = Frame(W, H)
    f = _Scaled(frame_out)
    by = 26 + bob
    # Tail: bald, thick at the root, drags behind.
    pts = [(12, by + 2), (8, by + 5), (5, by + 9), (2, by + 12)]
    for (a, b), w in zip(zip(pts, pts[1:]), (2, 2, 1)):
        f.line(a, b, "dusk 3", w)
    # Far legs, darker.
    sway = [(-2, 2), (0, 0), (2, -2), (0, 0)][legs % 4]
    for hx, dx in ((24, sway[1] - stretch), (50, sway[0] + stretch)):
        f.line((hx, by + 6), (hx + dx, 41), "ash 2", 2)
    # Body.
    f.ellipse(34 + stretch // 2, by, 22 + stretch, 11, "ash 3")
    f.ellipse(33 + stretch // 2, by - 3, 18 + stretch, 6, "ash 4")
    f.ellipse(34, by + 6, 17, 4, "ash 2")
    for x in range(16, 52, 4):      # scruffy fur along the spine
        f.put(x + (x % 2), by - 10 + int(abs(math.sin(x)) * 2), "ash 5")
    # Growths.
    _sac(f, 24, by - 10, 4, sacs)
    _sac(f, 33, by - 12, 5, sacs)
    _sac(f, 42, by - 9, 3, sacs)
    # Near legs with bone claws.
    for hx, dx in ((22, sway[0] - stretch), (48, sway[1] + stretch)):
        f.line((hx, by + 5), (hx + dx, 40), "ash 3", 2)
        f.put(hx + dx + 2, 41, "bone")
        f.put(hx + dx + 1, 41, "bone")
    # Head.
    hx, hy = 58 + head_dx + stretch, by + head_dy
    f.ellipse(hx, hy, 9, 7, "ash 4")
    f.ellipse(hx - 1, hy - 2, 7, 4, "ash 5")
    f.ellipse(hx - 4, hy - 8, 2.5, 3, "dusk 3")        # ear
    f.put(hx - 4, hy - 8, "dusk 2")
    for i in range(6):                                   # snout
        f.line((hx + 4, hy - 2 + i // 2), (hx + 10 - i // 2, hy + 1 + jaw // 2), "ash 4")
    f.put(hx + 11 - 0, hy + 1 + jaw // 2, "ink")         # nose
    if jaw:
        for j in range(jaw + 1):                         # open mouth
            f.line((hx + 3, hy + 3 + j), (hx + 9, hy + 3 + j), "blood 1" if j < jaw else "ash 4")
        f.put(hx + 8, hy + 3, "bone")
        f.put(hx + 6, hy + 3, "bone")
        f.put(hx + 8, hy + 2 + jaw, "bone")
    else:
        f.put(hx + 8, hy + 3, "bone")
        f.put(hx + 9, hy + 3, "bone")
    if eyes == "x":
        for d in (-1, 0, 1):
            f.put(hx + 2 + d, hy - 3 + d, "ink")
            f.put(hx + 2 + d, hy - 3 - d, "ink")
    else:
        f.put(hx + 2, hy - 3, eyes)
        f.put(hx + 3, hy - 3, eyes)
        f.put(hx + 2, hy - 2, "blood 2")
    frame_out.outline()
    if dust >= 0:                                        # digging: earth thrown back
        for i in range(8):
            x = hx + 4 - (i * 5 + dust * 3) % 24
            y = 41 - (i * 7 + dust * 4) % 10
            f.put(x, y, "ash 5" if i % 2 else "ash 3")
    return frame_out


def _sink(src: Frame, rows: int) -> Frame:
    """Dying: the body slumps down `rows` pixels, cut off at the floor."""
    out = Frame(W, H)
    out.img.alpha_composite(src.img.crop((0, 0, W, H - rows)), (0, rows))
    out.px = out.img.load()
    return out


def build() -> dict:
    idle = [frame(0, 0), frame(0, 1)]
    walk = [frame(i, i % 2) for i in range(4)]
    screech = [frame(1, -1, head_dy=-4, jaw=1), frame(1, -2, head_dy=-6, jaw=3), frame(1, -3, head_dy=-6, jaw=3)]
    dig = [frame(0, 2, head_dy=6, head_dx=2, dust=d) for d in range(3)]
    charge = [frame(0, 1, stretch=3, jaw=1), frame(2, 0, stretch=4, jaw=1)]
    stun = [frame(1, 2, head_dy=5, eyes="x"), frame(1, 3, head_dy=6, eyes="x")]
    rear = frame(1, -3, head_dy=-7, jaw=3, sacs=1)
    die = [rear, frame(1, 1, head_dy=3, jaw=2, sacs=1, eyes="x"),
           _sink(frame(0, 2, head_dy=6, sacs=1, eyes="x"), 3),
           _sink(frame(0, 2, head_dy=6, sacs=0, eyes="x"), 6),
           recolor(_sink(frame(0, 2, head_dy=6, sacs=0, eyes="x"), 8), {"ash 5": "ash 4"}),
           recolor(_sink(frame(0, 2, head_dy=6, sacs=0, eyes="x"), 9), {"ash 5": "ash 4", "ash 4": "ash 3"})]
    return {"idle": idle, "walk": walk, "screech": screech, "dig": dig, "charge": charge, "stun": stun, "die": die}
