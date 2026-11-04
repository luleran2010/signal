"""Signal effect sprites: the pipe-swing smear for the 3-hit melee combo.

Usage: python3 tools/art/draw_effects.py
Writes art/effects/swing.png + art/effects/swing_frames.tres (animations swing_1..swing_3).
Frames are 40 x 40; the arc's pivot (the player's shoulder) sits at frame pixel PIVOT.
Drawn at 1:1 in MeleePivot space (not scaled with the player sprite) so pixels stay crisp.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from char_rig import ROOT, Frame  # noqa: E402
from draw_characters import write_sheet  # noqa: E402

W = H = 40
PIVOT = (14, 22)

# name -> start angle, end angle (degrees, 0 = forward, positive = down), outer and inner radius.
SWINGS = {
    "swing_1": (-105.0, 40.0, 17.0, 12.0),   # overhead cut, down and forward
    "swing_2": (55.0, -70.0, 16.0, 12.0),    # rising backhand
    "swing_3": (-125.0, 60.0, 18.0, 11.0),   # finisher: wide and heavy
}


def _arc(f: Frame, a0: float, a1: float, r_out: float, r_in: float, stage: int, heavy: bool) -> None:
    """Crescent smear thick at the leading end (a1), thinning to the tail (a0).
    stage 0 = fresh, 1 = fading (tail gone, dimmer), 2 = dissolving speckles."""
    edge, body, tail = ("pale amber", "bone", "ash 6") if heavy else ("bone", "ash 6", "ash 5")
    if stage == 1:
        edge, body, tail = body, tail, "ash 5"
    t_min = (0.0, 0.35, 0.6)[stage]
    for y in range(H):
        for x in range(W):
            dx, dy = x - PIVOT[0] + 0.5, y - PIVOT[1] + 0.5
            r = math.hypot(dx, dy)
            ang = math.degrees(math.atan2(dy, dx))
            t = (ang - a0) / (a1 - a0)
            if not t_min <= t <= 1.0:
                continue
            inner = r_out - (r_out - r_in) * (t ** 0.8)
            if not inner <= r <= r_out:
                continue
            depth = r_out - r
            if stage == 2:
                if depth < 2.0 and (x + y) % 3 == 0:
                    f.put(x, y, "ash 5")
                continue
            if t < t_min + 0.25 and (x + y) % 2:  # dithered fade at the tail
                continue
            f.put(x, y, edge if depth < 1.0 else body if depth < 2.5 else tail)


def _sparks(f: Frame, angle: float, r: float, stage: int) -> None:
    """Small amber sparks thrown off the finisher's leading tip."""
    cx = PIVOT[0] + math.cos(math.radians(angle)) * r
    cy = PIVOT[1] + math.sin(math.radians(angle)) * r
    pts = [(1, -2), (2, 0), (0, 2), (3, -3), (-1, 3)] if stage == 0 else [(3, -4), (4, 1), (1, 4)]
    for i, (sx, sy) in enumerate(pts):
        f.put(round(cx + sx), round(cy + sy), "pale amber" if i % 2 == 0 and stage == 0 else "amber")


def swings() -> dict:
    anims = {}
    for name, (a0, a1, r_out, r_in) in SWINGS.items():
        heavy = name == "swing_3"
        frames = []
        for stage in range(3):
            f = Frame(W, H)
            _arc(f, a0, a1, r_out, r_in, stage, heavy)
            if heavy and stage < 2:
                _sparks(f, a1, r_out, stage)
            frames.append(f)
        anims[name] = (frames, 30, False)
    return anims


def main() -> None:
    write_sheet("swing", (W, H), swings(), ROOT / "art" / "effects")


if __name__ == "__main__":
    main()
