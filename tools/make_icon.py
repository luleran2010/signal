"""Signal game icon — 32x32 pixel art, scaled with nearest-neighbour."""
import math
from PIL import Image

N = 32
img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
px = img.load()

# Palette (dusty post-nuclear dusk)
SKY = [(14, 16, 28), (20, 22, 38), (30, 28, 50), (52, 36, 60), (98, 52, 60), (170, 88, 56), (214, 128, 64)]
RUIN_FAR = (34, 24, 34)
RUIN_NEAR = (14, 13, 20)
WINDOW = (232, 168, 72)
MAST = (58, 60, 70)
MAST_HI = (96, 100, 112)
LIGHT = (255, 92, 60)
LIGHT_CORE = (255, 214, 160)
WAVE = [(120, 230, 210), (90, 190, 180), (70, 140, 140)]
OUTLINE = (8, 8, 12)


def inside_rounded(x, y, r=5):
    cx = min(max(x, r), N - 1 - r)
    cy = min(max(y, r), N - 1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 1


# Sky gradient with ordered dithering between bands
bayer = [[0, 2], [3, 1]]
for y in range(N):
    t = min(y / 22, 1) * (len(SKY) - 1)
    i = int(t)
    f = t - i
    for x in range(N):
        if not inside_rounded(x, y):
            continue
        j = min(i + (1 if f * 4 > bayer[y % 2][x % 2] + 0.5 else 0), len(SKY) - 1)
        px[x, y] = SKY[j] + (255,)

# A few stars in the upper sky
for sx, sy in [(5, 3), (10, 2), (25, 3), (28, 6), (3, 9), (21, 2)]:
    px[sx, sy] = (200, 200, 220, 255)

# Far ruins (broken towers), then near rubble line
far = {0: 23, 1: 23, 2: 20, 3: 20, 4: 20, 5: 22, 6: 18, 7: 18, 8: 19, 9: 22, 10: 22,
       11: 21, 12: 24, 13: 24, 18: 24, 19: 24, 20: 20, 21: 20, 22: 17, 23: 17, 24: 18, 25: 21,
       26: 21, 27: 19, 28: 19, 29: 22, 30: 22, 31: 23}
for x, top in far.items():
    for y in range(top, N):
        if inside_rounded(x, y):
            px[x, y] = RUIN_FAR + (255,)
# lit windows — survivors
for wx, wy in [(7, 20), (23, 19), (28, 21), (3, 22), (22, 22)]:
    px[wx, wy] = WINDOW + (255,)

near = [27, 26, 26, 27, 25, 25, 26, 27, 27, 26, 25, 26, 26, 27, 27, 26,
        26, 27, 27, 26, 25, 25, 26, 27, 26, 26, 25, 24, 24, 25, 26, 27]
for x in range(N):
    for y in range(near[x], N):
        if inside_rounded(x, y):
            px[x, y] = RUIN_NEAR + (255,)

# Radio mast: lattice tower from y=9 to 27, centred between x=15/16
top_y, base_y = 13, 27
for y in range(top_y, base_y + 1):
    half = 1 + (y - top_y) * 3 // (base_y - top_y)  # 1..4
    lx, rx = 16 - half, 15 + half
    for x in range(lx + 1, rx):
        px[x, y] = (24, 22, 30, 255)
    px[lx, y] = MAST + (255,)
    px[rx, y] = MAST_HI + (255,)
    # cross-bracing every 3 rows
    if (y - top_y) % 3 == 0:
        for x in range(lx, rx + 1):
            px[x, y] = MAST + (255,)
    elif (y - top_y) % 3 == 1 and rx - lx > 2:
        px[lx + 1, y] = MAST + (255,)
        px[rx - 1, y] = MAST + (255,)
# antenna spire
for y in range(10, top_y):
    px[15, y] = MAST + (255,)
    px[16, y] = MAST_HI + (255,)

# Beacon
for (x, y) in [(15, 9), (16, 9), (15, 8), (16, 8)]:
    px[x, y] = LIGHT + (255,)
px[15, 8] = LIGHT_CORE + (255,)

# Signal waves: arcs left and right of the beacon
cx, cy = 15.5, 8.5
for k, r in enumerate([3.6, 6.6, 9.6]):
    col = WAVE[k] + (255,)
    for x in range(N):
        for y in range(N):
            d = math.hypot(x - cx, y - cy)
            if abs(d - r) < 0.55:
                ang = math.degrees(math.atan2(y - cy, x - cx))
                # side arcs only: within ±40° of horizontal
                if abs(ang) < 42 or abs(abs(ang) - 180) < 42:
                    if inside_rounded(x, y) and y < 17:
                        px[x, y] = col

# Outline the rounded square
out = img.copy()
op = out.load()
for y in range(N):
    for x in range(N):
        if px[x, y][3] and not all(
            0 <= x + dx < N and 0 <= y + dy < N and px[x + dx, y + dy][3]
            for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]
        ):
            op[x, y] = OUTLINE + (255,)
img = out

img.save("icon_32.png")
for s in (16, 64, 128, 256, 512):
    if s == 16:
        img.resize((s, s), Image.LANCZOS).save(f"icon_{s}.png")
    else:
        img.resize((s, s), Image.NEAREST).save(f"icon_{s}.png")
# Godot project icon + Windows .ico
img.resize((128, 128), Image.NEAREST).save("icon.png")
big = img.resize((256, 256), Image.NEAREST)
big.save("icon.ico", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("done")
