"""Reachability check for builder levels: can the player get to every intel, checkpoint, pickup and the exit?

Usage: python3 tools/levels/reach_check.py [level_05 ...]   (default: levels 2 to 10)
Runs the level builders without writing scenes, turns block tops into standable surfaces, and walks
them with the player's jump limits (jump_velocity -250, gravity 800 -> about 39 px; run 90 px/s).
Solid blocks split the surface under them, so walls must be climbed. Gates are ignored (they open).
Approximate on purpose (no ceilings, no moving liquid): it catches ledges that are simply too high.
"""
import sys
from collections import deque

import level_writer
from level_writer import T

MAX_RISE = 36          # pixels up a jump can safely reach (peak is about 39)
JUMP_V, GRAVITY, FALL_MULT, RUN = 250.0, 800.0, 1.4, 90.0
MARGIN = 6             # pixels of horizontal slack kept back from the ideal jump
COYOTE = 0.08          # seconds of the 0.1 s coyote time counted (jumping just after the edge)
PLAYER_H = 28
REACH_UP = 60          # a pickup this far above a surface can be grabbed with a jump


class Probe(level_writer.Level):
    def __init__(self, *a, **kw):
        super().__init__(*a, **kw)
        self.rects, self.items, self.start = [], [], None

    def block(self, name, tx, ty, w, h, one_way=False, top=True):
        self.rects.append((name, tx * T, ty * T, w * T, h * T, one_way))

    def crumble(self, name, tx, ty, w, h=1, player_triggered=True, one_way=False):
        self.rects.append((name, tx * T, ty * T, w * T, h * T, True))

    def conveyor(self, name, tx, ty, w, speed):
        self.rects.append((name, tx * T, ty * T, w * T, T, False))

    def intel(self, name, x, y, doc):
        self.items.append(("intel " + name, x, y))

    def pickup(self, name, x, y, kind="food"):
        self.items.append(("pickup " + name, x, y))

    def weapon(self, name, x, y, weapon_id):
        self.items.append(("weapon " + name, x, y))

    def checkpoint(self, name, x, y=0):
        self.items.append(("checkpoint " + name, x, y))

    def exit(self, x, y, w=48, h=48):
        self.items.append(("EXIT", x + w / 2, y + h))

    def write(self, player, path, dark=False):
        self.start = player
        report(self, path)


def surfaces(rects):
    solids = [r for r in rects if not r[5]]
    out = []
    for name, x, y, w, h, _ in rects:
        pieces = [(x, x + w)]
        for _, sx, sy, sw, sh, _ in solids:
            # A solid block sitting on this surface (overlapping the player-height band above it) splits it.
            if sy < y and sy + sh > y - PLAYER_H and not (sx >= x + w or sx + sw <= x):
                nxt = []
                for a, b in pieces:
                    if sx > a:
                        nxt.append((a, min(b, sx)))
                    if sx + sw < b:
                        nxt.append((max(a, sx + sw), b))
                pieces = [p for p in nxt if p[1] - p[0] >= 8]
        out += [(name, a, b, y) for a, b in pieces]
    return out


def jump_reach(rise: float) -> float:
    """Horizontal distance covered by a running jump that lands `rise` pixels higher (negative = lower)."""
    peak = JUMP_V * JUMP_V / (2.0 * GRAVITY)
    t_up = JUMP_V / GRAVITY
    t_down = (2.0 * (peak - rise) / (GRAVITY * FALL_MULT)) ** 0.5
    return RUN * (t_up + t_down + COYOTE) - MARGIN


def can_go(s, t):
    gap = max(0, t[1] - s[2], s[1] - t[2])
    rise = s[3] - t[3]
    if rise > MAX_RISE:
        return False
    return gap <= jump_reach(rise)


def report(L, path):
    surf = surfaces(L.rects)
    sx, sy = L.start
    start = [i for i, s in enumerate(surf) if s[1] <= sx <= s[2] and 0 <= s[3] - sy <= 4]
    seen, q = set(start), deque(start)
    while q:
        i = q.popleft()
        for j, t in enumerate(surf):
            if j not in seen and can_go(surf[i], t):
                seen.add(j)
                q.append(j)
    bad = []
    for label, x, y in L.items:
        ok = any(surf[i][1] - 6 <= x <= surf[i][2] + 6 and -4 <= surf[i][3] - y <= REACH_UP for i in seen)
        if not ok:
            bad.append(f"{label} at ({x / T:.1f}T, {y:g})")
    unreached = sorted({surf[i][0] for i in range(len(surf)) if i not in seen} - {"WallLeft", "WallRight", "Ceiling"})
    print(f"{path}: {'OK' if not bad else 'UNREACHABLE: ' + '; '.join(bad)}")
    if unreached:
        print("   surfaces never reached:", ", ".join(unreached))


if __name__ == "__main__":
    import build_act1_levels
    import build_act2_levels
    import build_act3_levels
    level_writer.Level = Probe
    build_act3_levels.Level = Probe
    build_act1_levels.Level = Probe
    build_act2_levels.Level = Probe
    wanted = sys.argv[1:] or ["level_02", "level_03", "level_04", "level_05", "level_06", "level_07", "level_08", "level_09", "level_10"]
    for name in wanted:
        mod = (build_act1_levels if name in ("level_02", "level_03", "level_04")
               else build_act3_levels if name in ("level_09", "level_10") else build_act2_levels)
        getattr(mod, name)()
