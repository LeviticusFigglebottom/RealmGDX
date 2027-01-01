"""Cloud DB: what stands at the mouth of a dungeon that is beyond whoever walks up to it (game/world/dungeons/db/site_mouth_signs.gd),
1 voxel = 1/32 m: the post with the scratched board, and those who went to the mouth and no farther. What they carried was good,
better than a beginner has, and every piece of it is broken past use: nobody fetches his sword here."""
import math

from aip_places import PAL as PLACES_PAL, _one_piece
from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = dict(PLACES_PAL)
PAL.update({
    "bone_d": ("#a3987f", "STONE"), "steel": ("#8b9196", "METAL"), "steel_d": ("#63696f", "METAL"), "rust": ("#6b432b", "METAL"),
    "gilt": ("#a98a45", "METAL"), "hide": ("#5a4230", "CLOTH"), "hide_d": ("#40301f", "CLOTH"), "rag": ("#8a3b30", "CLOTH"),
    "rag_d": ("#672b24", "CLOTH"), "green": ("#465039", "CLOTH"), "green_d": ("#363f2c", "CLOTH"), "rock": ("#77756d", "STONE"),
    "rock_d": ("#5e5c56", "STONE"), "fletch": ("#c2b9a2", "CLOTH"), "scratch": ("#c9b48c", "WOOD"),
})

# scratched with a knife point: the round of it gone over twice, the eyes dug out, the teeth four strokes, a slash through a slip
SKULL = (
    "....#########....",
    "..###.......###..",
    ".##...........##.",
    "##.............##",
    "#...............#",
    "#..####...####..#",
    "#..####...####..#",
    "#..####...####..#",
    "##..##..#..##..##",
    ".##....###....##.",
    "..###.......###..",
    "....#..#..#.#....",
    "....#..#..#.#....",
    "....#..#..#.#..#.",
    "....#########.#..",
)


def _s():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    s.meta["voxel_m"] = 1.0 / 32.0
    return s


def _earth(s, r, cx=0, cz=0, salt=3, squash=1.0):
    """Trodden ground under it, one voxel thick, ragged at the rim: it ties the pieces together and sits in the grass."""
    for (a, b, d) in disc_cells(r):
        if d < r * 0.72 or hash3(a // 3, 0, b // 3, salt) % 3:
            s.put(cx + a, 0, cz + int(b * squash), "earth_d" if hash3(a // 3, 1, b // 3, salt) % 3 == 0 else "earth")


def _tube(s, a, b, r, mat):
    """A round limb from a to b, `mat` a name or a function of (t, x, y, z)."""
    n = int(max(abs(q - p) for p, q in zip(a, b)) * 2) + 1
    for i in range(n + 1):
        t = i / float(n)
        c = [p + (q - p) * t for p, q in zip(a, b)]
        for x in range(int(math.floor(c[0] - r)), int(math.ceil(c[0] + r)) + 1):
            for y in range(int(math.floor(c[1] - r)), int(math.ceil(c[1] + r)) + 1):
                for z in range(int(math.floor(c[2] - r)), int(math.ceil(c[2] + r)) + 1):
                    if (x + 0.5 - c[0]) ** 2 + (y + 0.5 - c[1]) ** 2 + (z + 0.5 - c[2]) ** 2 <= r * r and y >= 0:
                        s.put(x, y, z, mat(t, x, y, z) if callable(mat) else mat)


def _stone(s, c, r, salt):
    s.blob(c, r, lambda nx, ny, nz: "rock_d" if ny < -0.1 or hash3(int(nx * 4), int(ny * 4), int(nz * 4), salt) % 5 == 0 else "rock", power=2.8)
    for k in [k for k in s.cells if k[1] < 0]:
        s.cells.pop(k)


def _skull(s, x, y, z):
    """Seven voxels of it, face toward +z."""
    s.rounded(x - 3, y + 2, z - 4, x + 3, y + 7, z + 2, "bone", cut=2)
    s.box(x - 2, y, z - 1, x + 2, y + 2, z + 2, "bone_d")
    for e in (-2, 1):
        s.box(x + e, y + 3, z + 2, x + e + 1, y + 4, z + 2, "dark")
    s.put(x, y + 2, z + 2, "dark")
    for t in (-2, 0, 2):
        s.put(x + t, y, z + 2, "dark")


def _hand(s, x, y, z, dx=1):
    for k in range(3):
        s.line((x, y, z + k * 2 - 2), (x + dx * 3, max(y - 1, 1), z + k * 2 - 2), "bone")
    s.box(x - dx, y, z - 2, x, y, z + 2, "bone_d")


# ------------------------------------------------------------------ the post

def warn_post():
    """A split log driven in and gone a little over, a board nailed across it with a skull scratched into it, a red rag in the wind."""
    s = _s()
    _earth(s, 12.0, salt=5)
    for k, (x, z, r) in enumerate(((-7, 3, 4.0), (6, 4, 4.6), (5, -5, 3.8), (-5, -5, 4.2), (0, 7, 3.2))):
        _stone(s, (x, 1.5, z), (r, r * 0.8, r * 0.9), 20 + k)
    lean = lambda y: int(round(0.07 * y))
    for y in range(1, 62):
        o = lean(y)
        top = 2 if y > 58 else 0
        for x in range(-3 + top, 3):
            for z in range(-3, 2):
                if x in (-3, 2) and z in (-3, 1):
                    continue
                s.put(x + o, y, z, "bark_d" if z == -3 or hash3(x, y // 9, z, 2) % 4 == 0 else "bark")
    for x in range(-16, 17):                                    # the board: one end broken off
        y0, y1 = 36 - x // 9, 53 - x // 9
        if x > 12:
            y0 += (x - 12) * 2 + hash3(x, 0, 0, 1) % 2
        for y in range(y0, y1 + 1):
            tone = "wood_d" if (y - y0) in (8, 9) and x % 9 else ("wood" if hash3(x // 7, y // 4, 0, 4) % 3 else "wood_l")
            s.box(x + 3, y, 2, x + 3, y, 3, tone)
    for r, row in enumerate(SKULL):
        for c, ch in enumerate(row):
            if ch == "#":
                s.put(c - 6, 52 - r - (c - 6) // 9, 3, "scratch")
    for x in (-9, 13):
        s.box(x, 46, 4, x, 46, 4, "iron")
    for k in range(17):                                          # the rag
        w = 4 - k // 6
        sway = int(round(2.2 * math.sin(k * 0.42)))
        s.box(-4 - k, 60 - k // 4 - w, -1 + sway, -4 - k, 60 - k // 4, -1 + sway, "rag_d" if k % 6 == 5 else "rag")
    s.box(0, 56, -4, 7, 59, 2, "rag_d")
    s.box(-5, 56, -1, 0, 60, 0, "rag")
    return s


# ------------------------------------------------------------------ the last who tried

def tried_knight():
    """He got back out as far as the stone and sat down against it: a breastplate with gilt edges torn open by three claws, his skull bent
    on it, one half of the shield on his arm and the other in the grass, a long sword broken a hand above its gilt guard."""
    s = _s()
    _earth(s, 27.0, 2, 4, 11, 0.8)
    _stone(s, (0, 9, -15), (15, 15, 9), 31)
    _stone(s, (13, 4, -12), (8, 7, 7), 32)
    # legs out before him, one knee up
    plate = lambda t, x, y, z: "steel_d" if hash3(x // 2, y // 3, z // 4, 6) % 4 == 0 else ("gilt" if int(t * 20) in (1, 18) else "steel")
    _tube(s, (-4, 4, -2), (-7, 13, 8), 3.0, "hide")
    _tube(s, (-7, 13, 8), (-8, 3, 16), 2.9, plate)
    _tube(s, (-8, 2, 16), (-9, 3, 21), 2.6, "hide_d")
    _tube(s, (5, 3, -2), (10, 3, 11), 3.0, "hide")
    _tube(s, (10, 3, 11), (13, 2.5, 23), 2.8, plate)
    _tube(s, (13, 3, 23), (15, 6, 25), 2.4, "hide_d")
    # the body, leaning back
    for y in range(2, 25):
        t = (y - 2) / 22.0
        half = 6.4 + 2.6 * math.sin(math.pi * min(t * 0.8 + 0.12, 1.0))
        cz = -3.5 - 5.0 * t
        for x in range(-10, 10):
            for z in range(int(cz - 5), int(cz + 6)):
                q = ((x + 0.5) / half) ** 2 + ((z + 0.5 - cz) / 4.9) ** 2
                if q <= 1.0:
                    m = "gilt" if y in (7, 24) else ("hide_d" if y < 7 else ("steel_d" if x in (-1, 0) or hash3(x // 3, y // 3, 0, 8) % 5 == 0 else "steel"))
                    s.put(x, y, z, m)
    for k in range(3):                                          # the three rents, dark inside, rust at the lip
        for i in range(13):
            x, y = -6 + k * 4 + i // 3, 21 - i
            for z in range(-16, 4):
                if s.get(x, y, z) and not s.get(x, y, z + 1):
                    s.put(x, y, z, None)
                    s.put(x, y, z - 1, "dark")
                    if s.get(x + 1, y, z):
                        s.put(x + 1, y, z, "rust")
                    break
    for side in (-1, 1):                                        # shoulders
        s.blob((side * 9.5, 22, -8.5), (4.2, 3.8, 4.6), lambda nx, ny, nz: "gilt" if ny < -0.62 else "steel", power=2.4)
    # arms: bone below the elbow
    _tube(s, (-10, 20, -8), (-15, 11, -3), 2.2, "hide")
    _tube(s, (-15, 11, -3), (-17, 4, 5), 1.3, "bone")
    _tube(s, (10, 20, -8), (16, 12, -2), 2.2, "hide")
    _tube(s, (16, 12, -2), (19, 3, 5), 1.3, "bone")
    _hand(s, 20, 2, 6, 1)
    _tube(s, (0, 24, -7), (2, 27, -3), 1.4, "bone_d")
    _skull(s, 2, 24, -1)
    for a in range(-5, 6):                                      # the helm, off and rolled to his left
        for b in range(-5, 6):
            for y in range(0, 10):
                d = math.sqrt(a * a + b * b + (y - 3.2) ** 2 * 0.55)
                if 3.6 <= d <= 5.0 and y >= 1:
                    s.put(25 + a, y, -4 + b, "dark" if b > 2 and 3 <= y <= 4 else ("gilt" if a == 0 and y > 4 else "steel"))
                elif d < 3.6:
                    s.put(25 + a, y, -4 + b, "dark")
    s.box(25, 5, -1, 27, 9, 2, None)                            # (stove in)
    s.box(24, 4, -2, 28, 4, 1, "dark")
    # the shield, split: one half against his arm, the other face up in the grass
    for u in range(-9, 10):
        for v in range(0, 24):
            r = 9.5 if v > 9 else 9.5 * math.sqrt(max(0.0, v / 9.5))
            if abs(u) > r:
                continue
            crack = 1 + [0, 1, 2, 1, -1, 0][v // 4]
            rim = abs(u) > r - 1.6 or v > 21
            band = u in (-1, 0, 1) or v in (13, 14, 15)
            m = "iron" if rim else ("gilt" if band else "blue")
            if u < crack:
                s.box(-21 + v // 7, v + 1, 4 + u, -20 + v // 7, v + 1, 4 + u, m)
            elif u > crack:
                s.box(-22 + u, 1, 14 + v // 2 * 1, -22 + u, 1 + (u > 5), 14 + v // 2, m)
    # the sword: hilt by his hand, the rest of the blade standing where it broke
    s.line((17, 1, 9), (31, 1, 13), "steel")
    s.line((17, 1, 10), (29, 1, 14), "steel_d")
    s.line((19, 1, 4), (16, 1, 15), "gilt")
    s.line((18, 2, 5), (16, 2, 14), "gilt")
    s.line((9, 1, 7), (17, 1, 9), "hide_d")
    s.box(7, 1, 6, 9, 2, 8, "gilt")
    for y in range(0, 21):
        w = 1 if y < 19 else 0
        o = y // 6
        s.box(21 + o - w, y, 19, 21 + o + w, y, 19, "steel" if y % 7 else "rust")
        s.put(21 + o, y, 20, "steel_d")
    return s


def tried_bowman():
    """She fell on her face a few steps from the mouth: a green hooded cloak with the grass coming through it, the good bow snapped at
    the grip, its string in a curl, a quiver run out and its arrows trodden."""
    s = _s()
    _earth(s, 25.0, 0, 2, 17, 0.9)
    # the back under the cloak
    for z in range(-20, 21):
        t = (z + 20) / 40.0
        half = 5.0 + 5.5 * math.sin(math.pi * (0.12 + 0.72 * t)) + (1.2 if z > 9 else 0.0)
        high = 3.0 + 4.2 * math.sin(math.pi * (0.1 + 0.75 * t))
        for x in range(-13, 14):
            q = abs(x + 0.5 + 1.5 * math.sin(z * 0.16)) / half
            if q >= 1.0:
                continue
            y1 = int(round(high * math.sqrt(1.0 - q ** 2.2)))
            fold = (x + int(2 * math.sin(z * 0.2))) % 5 == 0
            for y in range(0, y1 + 1):
                s.put(x, y, z, "green_d" if fold or y == 0 else "green")
    for (x, z) in ((-4, -9), (4, 2), (-2, 9)):                  # grass through the holes
        s.box(x, 1, z, x + 2, 9, z + 2, None)
        s.box(x, 0, z, x + 2, 2, z + 2, "dark")
        s.line((x + 1, 1, z + 1), (x + 2, 8, z), "turf")
        s.line((x, 1, z + 1), (x - 1, 7, z + 2), "turf_d")
    s.blob((0, 5.0, 24), (5.6, 4.9, 5.6), lambda nx, ny, nz: "green_d" if abs(nx) > 0.8 or nz < -0.6 else "green", power=2.3)
    s.box(-3, 1, 27, 2, 5, 30, None)
    s.box(-3, 1, 26, 2, 5, 26, "dark")
    s.box(-2, 1, 27, 1, 4, 28, "bone")
    s.box(-2, 3, 28, -2, 3, 28, "dark")
    s.box(1, 3, 28, 1, 3, 28, "dark")
    # boots and arms
    for side in (-1, 1):
        _tube(s, (side * 4, 2.4, -20), (side * 6, 2.6, -28), 2.5, "hide")
        _tube(s, (side * 6, 2, -28), (side * 9, 2, -31), 2.0, "hide_d")
    _tube(s, (9, 4, 14), (16, 2, 24), 2.0, "green_d")
    _tube(s, (16, 2, 24), (18, 1.6, 31), 1.2, "bone")
    _hand(s, 18, 1, 33, 1)
    _tube(s, (-9, 4, 13), (-15, 2, 8), 2.0, "green_d")
    _tube(s, (-15, 2, 8), (-20, 1.6, 12), 1.2, "bone")
    _hand(s, -21, 1, 12, -1)
    # the bow, in two
    arc = [(20, 3, 30), (25, 2, 24), (27, 1.5, 16), (26, 1.5, 9)]
    for a, b in zip(arc, arc[1:]):
        _tube(s, a, b, 1.25, "wood_d")
    _tube(s, (20, 3, 30), (21, 3, 28), 1.5, "gilt")
    for a, b in zip([(19, 1.5, 36), (24, 1.5, 37), (28, 2, 35)], [(24, 1.5, 37), (28, 2, 35), (31, 4, 30)]):
        _tube(s, a, b, 1.25, "wood_d")
    _tube(s, (30, 4, 31), (31, 4, 29), 1.5, "gilt")
    s.polyline([(26, 1, 9), (22, 1, 12), (19, 1, 18), (23, 1, 20), (22, 1, 24)], "fletch")
    # the quiver on her hip, and what ran out of it
    _tube(s, (-12, 3, -4), (-16, 3, -20), 2.8, lambda t, x, y, z: "gilt" if t < 0.1 or t > 0.92 else "hide")
    for k, (x0, z0, x1, z1) in enumerate(((-13, 0, -20, -8), (-16, 2, -25, 2), (-10, 2, -23, -14), (-19, -12, -27, -6))):
        s.line((x0, 1, z0), (x1, 1, z1), "wood_l")
        s.box(x1 - 1, 1, z1 - 1, x1, 2, z1, "fletch")
        s.put(x0, 1, z0, "steel")
    return s


def tried_heap():
    """Those who were with them, where they were dropped: ribs, two skulls, a mace with its head split, a mail coat like a shed skin."""
    s = _s()
    _earth(s, 22.0, 0, 0, 23, 0.85)
    for x in range(-15, 5):                                     # the coat of mail
        for z in range(-9, 8):
            q = ((x + 5) / 10.5) ** 2 + (z / 8.5) ** 2
            if q < 1.0 + 0.2 * (hash3(x // 3, 0, z // 3, 2) % 3 - 1):
                y1 = 1 + int(2.6 * (1.0 - q) + 1.1 * math.sin(x * 0.6) + 0.8 * math.sin(z * 0.9))
                for y in range(0, max(1, y1) + 1):
                    s.put(x, y, z, "rust" if hash3(x // 2, 0, z // 2, 9) % 9 == 0 else ("steel_d" if (x + y + z) % 2 else "steel"))
    for k in range(6):                                          # ribs standing out of it
        z = -6 + k * 2
        r = 5.5 - abs(k - 2.5) * 0.6
        for side in (-1, 1):
            pts = [(-5 + side * r * math.sin(a), 2 + r * (1.0 - math.cos(a)), z) for a in (0.3, 0.9, 1.5, 2.1)]
            for p, q in zip(pts, pts[1:]):
                s.line(p, q, "bone" if (k + side) % 2 else "bone_d")
    _skull(s, 10, 0, 9)
    _skull(s, -14, 0, 11)
    _tube(s, (6, 1.5, -9), (18, 1.5, -3), 1.4, "bone")
    _tube(s, (4, 1.5, -12), (15, 1.5, -12), 1.3, "bone_d")
    _tube(s, (8, 1.5, 0), (20, 1.5, 5), 1.1, "wood_d")          # the mace
    for k in range(6):
        a = k * math.pi / 3.0
        if k != 2:
            _tube(s, (20, 3, 5), (20 + 2.5 * math.cos(a), 3 + 2.5 * math.sin(a), 6), 1.6, "gilt" if k % 2 else "steel")
    _tube(s, (-12, 1.5, -14), (-3, 1.5, -12), 1.3, "bone")
    s.line((-18, 1, -2), (-15, 1, -8), "bone_d")
    return s


def build():
    out = {"warn_post": warn_post(), "tried_knight": tried_knight(), "tried_bowman": tried_bowman(), "tried_heap": tried_heap()}
    return {k: _one_piece(s) for k, s in out.items()}


SHEETS = [("warned", "At the mouth of a place beyond you: the post, and those who tried", ["warn_post", "tried_knight", "tried_bowman", "tried_heap"])]
