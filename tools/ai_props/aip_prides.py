"""Cloud CT: what a town is proud of, one thing to a town, standing on its square (1 voxel = 1/16 m).

Each is one clear idea that is noticed from thirty metres and understood from five: the longest plank, the stone that rings,
the bell that cracked, the saint in real boots, the stone a dog has worn hollow. Same moves and rules as aip_squares.py: front
toward +z, each board its own tone, worn by use. Where a live animal belongs on the thing, it is not in the model: the marker
"beast" is the point where its feet stand."""
import math

from aip_places import PAL as PLACES_PAL, _one_piece
from aip_sculpt import FACES, Sculpt, hash3, lerp
from aip_things import disc_cells

PAL = dict(PLACES_PAL)
PAL.update({
    "marble": ("#a8a59b", "STONE"), "marble_d": ("#8d8a81", "STONE"), "bronze": ("#6f5a34", "METAL"), "bronze_d": ("#574729", "METAL"),
    "bronze_l": ("#8c7343", "METAL"), "verd": ("#5c7466", "METAL"), "brass_l": ("#b3954f", "METAL"),
    "raw": ("#a98455", "WOOD"), "raw_d": ("#8f6d43", "WOOD"), "ring": ("#c0a071", "WOOD"), "polish": ("#c9ac7c", "WOOD"),
    "coal": ("#d9722a", "MATTE", True), "rust": ("#6e4530", "METAL"), "slate": ("#40454a", "STONE"), "slate_d": ("#33373b", "STONE"),
    "slate_l": ("#5a6066", "STONE"), "strike": ("#b4b5b0", "STONE"),
    "dye": ("#97282a", "CLOTH"), "dye_d": ("#74201f", "CLOTH"), "dye_l": ("#a53a33", "CLOTH"),
    "touch": ("#3f3b36", "STONE"), "touch_d": ("#2d2a27", "STONE"),
    "fish": ("#b07f43", "MATTE"), "fish_d": ("#83592c", "MATTE"), "fish_l": ("#c79a5a", "MATTE"),
    "crust": ("#ab783b", "MATTE"), "crust_d": ("#86592c", "MATTE"), "crust_l": ("#cba062", "MATTE"), "crumb": ("#ddcda3", "MATTE"),
    "rind": ("#7f7f78", "MATTE"), "rind_d": ("#686860", "MATTE"), "rind_l": ("#96958b", "MATTE"),
    "cheese": ("#d0ac5e", "MATTE"), "cheese_d": ("#b8934b", "MATTE"),
    "soot": ("#24242a", "METAL"), "soot_l": ("#36363b", "METAL"), "burnt": ("#7a5a38", "MATTE"), "burnt_d": ("#553d27", "MATTE"),
    "copper": ("#a1623f", "METAL"), "copper_d": ("#7d4a30", "METAL"), "copper_l": ("#b97b55", "METAL"),
    "brick": ("#7e4a38", "STONE"), "brick_d": ("#663b2d", "STONE"), "plum": ("#4b3352", "MATTE"), "plum_l": ("#67486c", "MATTE"),
    "face": ("#d2c8aa", "MATTE"), "blue_f": ("#5d7690", "WOOD"), "blue_fd": ("#4b6178", "WOOD"),
    "wine_f": ("#874648", "WOOD"), "wine_fd": ("#6e393b", "WOOD"), "black": ("#1c1b1d", "CLOTH"),
    "white": ("#d8d4c6", "LEAF"), "pink": ("#b0707c", "LEAF"), "chalk": ("#cfcdc4", "MATTE"),
    "silver": ("#b3b6b8", "METAL"), "green_g": ("#4f8a70", "GLASS"), "slab": ("#8f8a7d", "STONE"), "slab_d": ("#787367", "STONE"),
    "worn": ("#b2ab99", "STONE"), "coat": ("#54563f", "CLOTH"), "coat_d": ("#424432", "CLOTH"),
})


# ------------------------------------------------------------------ moves

def _pr():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


def _floor(s, rx, rz, mats, salt, cx=0, cz=0):
    """Trodden ground one voxel thick, an oval with a ragged rim, broad patches of its tones."""
    for x in range(-rx, rx):
        for z in range(-rz, rz):
            d = math.hypot((x + 0.5) / rx, (z + 0.5) / rz)
            if d <= 1.0 and (d < 0.86 or hash3(x // 2, 0, z // 2, salt) % 2):
                s.put(cx + x, 0, cz + z, mats[hash3(x // 3, 1, z // 3, salt) % len(mats)])


def _flags(s, x0, z0, x1, z1, salt, a="stone", b="stone_d"):
    """Flagstones, one voxel thick, each slab its own tone, a corner missing here and there."""
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            row = (z - z0) // 6
            i, j = (x - x0 + 4 * (row % 2)) // 8, row
            edge = x in (x0, x1) or z in (z0, z1)
            if edge and hash3(i, 1, j, salt) % 3 == 0:
                continue
            s.put(x, 0, z, a if hash3(i, 0, j, salt) % 5 < 3 else b)


def _turned(s, cx, cz, prof, mat, wall=None):
    """A thing turned on a wheel: prof = [(y, radius), ...] rising. With wall, only that much of the rim is filled (and the
    bottom row). mat is a name or mat(a, y, b, d, r)."""
    for (ya, ra), (yb, rb) in zip(prof, prof[1:]):
        for y in range(ya, yb + 1):
            r = lerp(ra, rb, (y - ya) / float(max(1, yb - ya)))
            for (a, b, d) in disc_cells(r):
                if wall is None or d > r - wall or y == prof[0][0]:
                    s.put(cx + a, y, cz + b, mat(a, y, b, d, r) if callable(mat) else mat)


def _rod(s, a, b, r, mat):
    """A round bar from a to b."""
    n = int(max(1, math.dist(a, b) / 0.35))
    for i in range(n + 1):
        t = i / float(n)
        s.blob(tuple(lerp(a[k], b[k], t) for k in range(3)), (r, r, r), mat)


def _chain(s, path, perp, mats, length=4, half=1):
    """A chain along a path of points: links seen flat (a ring `length` long with a hole in it) and links seen on edge, by
    turns. perp = the way the flat links are wide; None = square to the path as seen from the front."""
    pts = [path[0]]
    for a, b in zip(path, path[1:]):
        n = max(1, int(round(math.dist(a, b) * 2)))
        pts += [tuple(lerp(a[k], b[k], (i + 1) / float(n)) for k in range(3)) for i in range(n)]
    prev = {}
    run = 0.0
    for i, p in enumerate(pts):
        if i:
            run += math.dist(p, pts[i - 1])
        ph = int(run) % (length + 2)
        mat = mats[(int(run) // (length + 2)) % len(mats)]
        side = perp
        if side is None:
            u, v = pts[min(i + 2, len(pts) - 1)], pts[max(i - 2, 0)]
            dx, dy = u[0] - v[0], u[1] - v[1]
            n = math.hypot(dx, dy) or 1.0
            side = (-dy / n, dx / n, 0.0)
        for w in range(-half, half + 1):
            on = (w == 0 and (ph >= length or ph in (0, length - 1))) or (w != 0 and ph < length and (abs(w) == half or ph in (0, length - 1)))
            if not on:
                prev.pop(w, None)
                continue
            c = tuple(int(math.floor(p[k] + side[k] * w)) for k in range(3))
            if w in prev:
                for q in s._walk(prev[w], c):
                    s.put(q[0], q[1], q[2], mat)
            s.put(c[0], c[1], c[2], mat)
            prev[w] = c


def _few(s, **into):
    """Folds near tones into one another, so that a model keeps to its sixteen materials."""
    for k, m in s.cells.items():
        if m in into:
            s.cells[k] = into[m]


def _hollow(s):
    """Takes out what no eye reaches: the cells shut in on every side, corners too."""
    full = set(s.cells)
    for (x, y, z) in full:
        if all((x + a, y + b, z + c) in full for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1)):
            del s.cells[(x, y, z)]


def _robe(s, prof, mat, fold, cz=0, every=4):
    """A figure's robe: prof = [(y, rx, rz), ...], ellipses with folds running down it."""
    for (ya, xa, za), (yb, xb, zb) in zip(prof, prof[1:]):
        for y in range(ya, yb + 1):
            t = (y - ya) / float(max(1, yb - ya))
            rx, rz = lerp(xa, xb, t), lerp(za, zb, t)
            n, m = int(rx) + 2, int(rz) + 2
            for x in range(-n, n):
                for z in range(-m, m):
                    d = math.hypot((x + 0.5) / rx, (z + 0.5) / rz)
                    if d <= 1.0:
                        cut = d > 0.72 and (abs(x + 0.5) + (y // 11)) % every < 1.0
                        s.put(x, y, cz + z, fold if cut else mat)


def _head(s, y, cz, mat, dark, beard="slab_d"):
    """A small stone head, its underside at y."""
    s.blob((0.0, y + 4.0, cz), (3.4, 4.2, 3.7), mat, 2.6)
    f = max(k[2] for k in s.cells if -2 <= k[0] <= 1 and y + 3 <= k[1] <= y + 5 and k[2] < cz + 5)
    for x in (-2, 1):
        s.put(x, y + 4, f, dark)
        s.put(x, y + 4, f + 1, None)
    s.box(-1, y + 3, f + 1, 0, y + 4, f + 1, mat)
    s.box(-1, y + 2, f, 0, y + 2, f, dark)
    if beard:
        s.box(-2, y - 1, f - 1, 1, y + 1, f, beard)


def _embers(s, cells):
    for (x, y, z) in cells:
        s.put(x, y, z, "coal")


def _logs(s, x, z, rows, n, salt, r=2, y0=1):
    """Billets of firewood stacked, their pale sawn ends to the front."""
    for row in range(rows):
        for k in range(n - row):
            cx, y = x + row * r + k * 2 * r, y0 + row * (2 * r - 1)
            m = ("bark", "bark_d", "wood_d")[hash3(k, row, 0, salt) % 3]
            cut = hash3(k, row, 1, salt) % 3
            s.rounded(cx, y, z + cut, cx + 2 * r - 1, y + 2 * r - 1, z + 13 + cut, m)
            s.rounded(cx, y, z + 13 + cut, cx + 2 * r - 1, y + 2 * r - 1, z + 13 + cut, "raw" if k % 2 else "ring")


# ------------------------------------------------------------------ the biggest, the oldest

def long_plank():
    """One enormous plank, five and a half metres from one tree, on two trestles knee-high: the bark still on its front edge,
    rings at the sawn ends, its top pale and shining down the middle where everybody has walked it, a stone to step up by."""
    s = _pr()
    for x in range(-44, 44):
        front = 4 + (1 if hash3(x // 7, 0, 0, 3) % 3 == 0 else 0)
        for z in range(-5, front + 1):
            for y in (7, 8, 9):
                grain = hash3(x // 17, 0, z // 2, 5) % 4
                m = "raw_d" if grain == 0 else "raw"
                if y == 9 and -3 <= z + (hash3(x // 9, 2, 0, 1) % 2) <= 2:
                    m = "polish" if hash3(x // 6, 1, z // 2, 6) % 5 else "ring"
                if z == front or (z == front - 1 and y == 7):
                    m = "bark" if hash3(x // 4, y // 2, 0, 7) % 3 else "bark_d"
                if x in (-44, 43) and z < front:
                    m = "ring" if (abs(z) + y) % 3 else "raw_d"
                s.put(x, y, z, m)
    for (x, z) in ((-17, -2), (12, 1), (30, -4)):                          # knots
        s.box(x, 9, z, x + 2, 9, z + 1, "wood_d")
    for x in range(33, 44):                                                # the end has opened a little in the sun
        s.put(x, 9, -1 if x < 39 else 0, "seam")
    for x in (-29, 26):                                                    # the trestles
        s.box(x, 5, -8, x + 2, 6, 7, "wood_d")
        for sg in (-1, 1):
            for o in (0, 2):
                z = 5 if sg > 0 else -6
                s.line((x + o + 0.5, 4.5, z + 0.5), (x + (3 if o else -1) + 0.5, 0.5, z + 2.5 * sg + 0.5), "wood")
                s.line((x + o + 0.5, 4.5, z + 0.5 - sg), (x + (3 if o else -1) + 0.5, 0.5, z + 1.5 * sg + 0.5), "wood_d")
            s.box(x, 3, 4 * sg - (sg > 0), x + 2, 4, 6 * sg - (sg > 0), "wood")
        s.box(x + 1, 3, -6, x + 1, 3, 5, "wood")
    s.rounded(-43, 0, 6, -34, 4, 13, "stone_d")
    s.box(-42, 4, 6, -35, 4, 12, "stone")
    s.box(-41, 5, 3, -37, 6, 7, "stone_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def ringing_stone():
    """A tall dark slab hung by two ropes from a stout timber frame, clear of the ground; a pale spot worn in it where it is
    struck, and the mallet that strikes it leaning on the post."""
    s = _pr()
    for sg in (-1, 1):
        x = 17 if sg > 0 else -21
        s.box(x, 0, -9, x + 3, 3, 8, "wood_d")                             # sill, post, braces
        s.box(x, 4, -2, x + 3, 41, 1, "wood")
        for o in (1, 2):
            s.line((x + o + 0.5, 3.5, 7.5), (x + o + 0.5, 15.5, 1.5), "wood_l")
            s.line((x + o + 0.5, 3.5, -7.5), (x + o + 0.5, 15.5, -1.5), "wood_l")
            s.line((x + (0 if sg > 0 else 3) + 0.5, 30.5 + o, -1.5 + o), (x - sg * 8 + (0 if sg > 0 else 3) + 0.5, 39.5 + o, -1.5 + o), "wood_l")
    s.box(-24, 42, -3, 23, 46, 2, "wood_d")
    s.box(-25, 43, -2, 24, 45, 1, "wood")
    s.box(-20, 0, -1, 19, 1, 0, "wood_d")
    for y in range(6, 36):                                                 # the slab
        a = -11 + (hash3(y // 4, 0, 0, 2) % 2) + max(0, y - 32) + max(0, 8 - y)
        b = 10 - (hash3(y // 5, 1, 0, 2) % 2) - max(0, (y - 30) // 2) - max(0, 7 - y)
        for x in range(a, b + 1):
            lay = hash3((x + y) // 7, y // 9, 0, 4) % 4
            for z in (-2, -1, 0, 1):
                s.put(x, y, z, "slate_d" if lay == 0 or x in (a, b) else "slate")
    for (a, b, d) in disc_cells(4.6):                                      # struck here
        s.put(-2 + a, 21 + b, 1, "strike" if d < 2.6 else ("slab_d" if d < 3.6 else "slate_l"))
    for x in (-8, 6):                                                      # ropes through the slab and round the beam
        s.box(x, 31, -3, x + 1, 47, -3, "rope")
        s.box(x, 31, 2, x + 1, 47, 2, "rope")
        s.box(x, 42, -4, x + 1, 46, -4, "rope")
        s.box(x, 42, 3, x + 1, 46, 3, "rope")
        s.box(x, 47, -4, x + 1, 47, 3, "rope")
        s.box(x, 31, -3, x + 1, 31, 2, "rope")
        s.box(x - 1, 36, 2, x + 2, 37, 3, "rope")
    _rod(s, (21.0, 1.0, 13.0), (19.0, 20.0, 4.0), 1.0, "raw_d")            # the mallet
    s.rounded(15, 18, 1, 22, 23, 6, "ring")
    s.box(15, 19, 2, 15, 22, 5, "raw_d")
    s.box(22, 19, 2, 22, 22, 5, "raw_d")
    s.box(19, 0, 8, 22, 0, 13, "stone_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def link_chain():
    """A post as thick as a man with a chain wound round it from the cap to the foot and heaped on the ground: every link is
    somebody's, so there are big ones and small ones, black iron, rust, brass and one stretch of bright steel."""
    s = _pr()
    s.box(-4, 0, -4, 3, 44, 3, "raw_d")
    for y in range(0, 45):
        for (x, z) in ((-4, -4), (3, -4), (-4, 3), (3, 3)):
            s.put(x, y, z, "wood_l")
    s.box(-6, 45, -6, 5, 46, 5, "wood_d")
    s.box(-5, 47, -5, 4, 47, 4, "wood")
    s.box(-3, 48, -3, 2, 48, 2, "wood")
    for (a, b, d) in disc_cells(16.0):                                     # the heap
        h = int(round(11.0 * (1.0 - d / 16.0) + (hash3(a // 3, 0, b // 3, 3) % 2)))
        if abs(a + 0.5) > 4 or abs(b + 0.5) > 4:
            s.box(a, 0, b, a, max(0, h - 1), b, "iron_d")

    def around(y0, y1, turns, h=5.0):
        out = []
        n = int(turns * 4 * 10)
        for i in range(n + 1):
            q = (i / 10.0) % 4.0
            k, f = int(q), (q - int(q)) * 2 * h - h
            x, z = ((f, h), (h, -f), (-f, -h), (-h, f))[k]
            out.append((x - 0.5 * (x > 4.9), lerp(y0, y1, i / float(n)), z - 0.5 * (z > 4.9)))
        return out

    _chain(s, around(12.5, 24.5, 2.0), (0, 1, 0), ("iron", "iron", "rust"), 6, 2)
    _chain(s, around(28.5, 36.5, 2.0), (0, 1, 0), ("brass_l", "brass_l", "bronze_l"), 4, 1)
    _chain(s, around(39.5, 42.5, 1.0), (0, 1, 0), ("silver", "steel"), 4, 1)
    _chain(s, [(5.5, 43.0, 4.5), (7.0, 41.0, 7.5), (8.0, 30.0, 9.5), (8.5, 18.0, 10.5), (9.5, 7.0, 11.0), (4.0, 5.0, 12.0)], None, ("iron_d", "rust", "iron_d"), 6, 2)

    def lying(r0, r1, a0, a1, bump):
        out = []
        for i in range(61):
            r, a = lerp(r0, r1, i / 60.0), lerp(a0, a1, i / 60.0)
            out.append((r * math.cos(a), max(1.0, 11.6 * (1.0 - r / 16.0)) + bump, r * math.sin(a)))
        return out
    for (r0, r1, a0, a1, up, mats, ln, w) in ((14.0, 12.5, 0.2, 6.2, 0.3, ("iron", "rust", "iron"), 6, 2), (9.5, 10.5, 0.0, 6.2, 0.6, ("steel", "iron", "brass"), 4, 1),
                                             (13.0, 8.0, 0.9, 2.3, 1.6, ("brass", "bronze_l"), 4, 1), (15.0, 9.0, 3.4, 5.4, 1.5, ("silver", "iron"), 5, 1),
                                             (6.8, 7.2, 0.0, 6.2, 1.2, ("rust", "iron"), 5, 1)):
        _chain_flat(s, lying(r0, r1, a0, a1, up), mats, ln, w)
    s.box(4, 41, -1, 6, 42, 0, "iron")
    s.markers = {"use": (0, 0, 20)}
    return s


def _chain_flat(s, path, mats, length, half):
    """_chain for a chain lying round the origin: the flat links are wide outward from it."""
    run = 0.0
    prev = None
    for i in range(len(path) - 1):
        n = max(1, int(math.dist(path[i], path[i + 1]) * 3))
        for k in range(n):
            p = tuple(lerp(path[i][j], path[i + 1][j], k / float(n)) for j in range(3))
            run += math.dist(p, prev) if prev else 0.0
            prev = p
            ph = int(run) % (length + 2)
            mat = mats[(int(run) // (length + 2)) % len(mats)]
            r = max(0.1, math.hypot(p[0], p[2]))
            for w in range(-half, half + 1):
                if (w == 0 and (ph >= length or ph in (0, length - 1))) or (w != 0 and ph < length and (abs(w) == half or ph in (0, length - 1))):
                    x, y, z = int(math.floor(p[0] + p[0] / r * w)), int(p[1]), int(math.floor(p[2] + p[2] / r * w))
                    s.put(x, y, z, mat)
                    if s.get(x, y - 1, z) is None and y > 0:
                        s.put(x, y - 1, z, mat)


def red_lines():
    """Three poles with lines between them and long cloths hung to dry, all of one red, deep and glowing, that other towns do
    not know how to make; under them the tub it came out of, red to the brim, and a red ground."""
    s = _pr()
    _floor(s, 26, 11, ("earth", "earth_d", "earth"), 4, 0, 1)
    poles = ((-25, 2), (0, -8), (24, 2))
    for (x, z) in poles:
        s.box(x - 1, 0, z - 1, x, 47, z, "wood_d")
        s.box(x - 2, 0, z - 3, x + 1, 1, z + 2, "stone_d")
        s.box(x - 1, 48, z - 1, x, 48, z, "wood_l")
    cloths = ((-23, -13, 12, 0), (-11, -4, 19, 1), (3, 12, 9, 0), (14, 22, 16, 1))
    pz = None
    for x in range(-25, 24):
        a, b = (poles[0], poles[1]) if x < 0 else (poles[1], poles[2])
        t = (x - a[0]) / float(b[0] - a[0])
        z = int(round(lerp(a[1], b[1], t)))
        y = 44 - int(round(9.0 * t * (1.0 - t)))
        for q in range(min(z, z if pz is None else pz), max(z, z if pz is None else pz) + 1):
            s.box(x, y, q, x, y + (1 if t in (0.0, 1.0) else 0), q, "rope")
        for (x0, x1, low, tone) in cloths:
            if x0 <= x <= x1:
                hem = low + (hash3(x // 3, 0, 0, 5) % 2)
                for yy in range(hem, y + 2):
                    wave = 1 if yy < y - 6 and (x - x0 + yy // 12) % 6 in (2, 3) else 0
                    m = "dye_l" if (wave and yy % 13 > 2) or yy > y else ("dye_d" if (x - x0 + yy // 12) % 6 == 5 or yy == hem else "dye")
                    s.put(x, yy, z + 1 + wave, m)
                    if wave or (pz is not None and pz != z):
                        s.put(x, yy, z + 1, m)
                    if yy > hem + 14:
                        s.put(x, yy, z - 1, "dye_d")
                    if yy >= y:
                        s.put(x, yy, z, m)
        pz = z
    _turned(s, 0, 5, [(0, 7.0), (8, 8.2)], lambda a, y, b, d, r: "iron_d" if y in (2, 6) else ("dye_d" if y > 6 or hash3(int(math.atan2(b, a) * 2.5), 0, 0, 3) % 4 == 0 else ("wood", "wood_d", "wood_l")[hash3(int(math.atan2(b, a) * 3), 1, 0, 6) % 3]))
    for (a, b, d) in disc_cells(6.6):
        s.put(a, 8, 5 + b, None)
        s.put(a, 7, 5 + b, "dye" if d < 5 else "dye_d")
    _rod(s, (3.0, 7.0, 6.0), (10.0, 21.0, 9.0), 1.0, "raw_d")
    for (x, z, r) in ((-12, 7, 3.4), (12, 8, 2.8), (-7, 11, 2.0), (17, 4, 2.2)):
        for (a, b, d) in disc_cells(r):
            if s.get(x + a, 0, z + b):
                s.put(x + a, 0, z + b, "dye_d")
    s.markers = {"use": (0, 0, 18)}
    return s


def hand_stone():
    """A waist-high standing stone, broad as a chest, with a hollow worn into each side near the top by the hands that have
    held it: dark and smooth there and over the crown, grey and rough below, the ground trodden round."""
    s = _pr()
    _floor(s, 14, 12, ("earth_d", "earth", "stone_d"), 8)
    for y in range(0, 23):
        rx = 8.4 - 0.05 * y - (0.0 if y < 20 else 0.35 * (y - 19) ** 1.5)
        rz = 5.8 - 0.05 * y - (0.0 if y < 20 else 0.3 * (y - 19) ** 1.5)
        for x in range(-9, 9):
            for z in range(-7, 7):
                if (abs(x + 0.5) / rx) ** 2.8 + (abs(z + 0.5) / rz) ** 2.8 <= 1.0:
                    s.put(x, y, z, "stone" if hash3((x + 9) // 4, y // 4, (z + 9) // 4, 6) % 4 else "stone_d")
    for sg in (-1, 1):                                                     # the two hollows
        for x in range(-9, 9):
            for y in range(8, 23):
                for z in range(-7, 7):
                    q = math.hypot(math.hypot((x + 0.5 - sg * 9.2) / 5.2, (y + 0.5 - 15.0) / 4.4), (z + 0.5 - 0.8) / 5.6)
                    if q <= 1.0:
                        s.put(x, y, z, None)
                    elif q <= 1.4 and s.get(x, y, z):
                        s.put(x, y, z, "touch_d" if q < 1.2 else "touch")
    s.recolor("touch", lambda x, y, z, m: y >= 21 and m.startswith("stone"))
    for (x, z) in ((-6, 5), (4, 6), (7, -3)):
        s.box(x, 0, z, x + 2, 1, z + 1, "moss")
    s.markers = {"use": (0, 0, 14)}
    return s


# ------------------------------------------------------------------ what they eat and drink

def smoke_rack():
    """Rows of split fish, golden brown, laid tail up on a slanted rack of poles over a smouldering pit: stones round it black
    on the inside, ash and a few live coals, green alder ready to throw on."""
    s = _pr()
    _floor(s, 25, 14, ("ash", "earth_d", "ash_d"), 5, 0, 1)
    for x in range(-19, 19):                                               # the pit
        for z in range(-7, 9):
            d = math.hypot((x + 0.5) / 19.0, (z - 0.5) / 8.0)
            if d <= 0.8:
                s.put(x, 1, z, "char" if hash3(x // 2, 0, z // 2, 3) % 3 else "ash")
    for k in range(20):
        a = math.tau * k / 20.0
        x, z = int(round(18.0 * math.cos(a))), int(round(1 + 7.5 * math.sin(a)))
        s.rounded(x - 2, 0, z - 1, x + 1 + k % 2, 3 + (k % 3 == 0), z + 1, "stone_d" if k % 3 else "stone")
    for (a, b) in (((-13.0, 2.5, -2.0), (4.0, 3.5, 4.0)), ((12.0, 2.5, -3.0), (-3.0, 3.5, 3.0)), ((-8.0, 2.5, 4.0), (9.0, 2.5, 0.0))):
        _rod(s, a, b, 1.2, "char_l")
    _embers(s, ((-5, 2, 3), (-4, 2, 3), (0, 2, 4), (6, 2, 2), (7, 2, 2), (-10, 2, 1), (10, 2, 3), (2, 4, 1), (-2, 4, 1), (3, 2, 5)))
    for sg in (-1, 1):                                                     # the rack
        x = 22 if sg > 0 else -24
        s.box(x, 0, -13, x + 1, 38, -12, "wood_d")
        s.box(x, 0, 12, x + 1, 15, 13, "wood_d")
        s.box(x, 0, -11, x + 1, 0, 11, "bark_d")
        for u in range(0, 25):
            s.box(x, 12 + u, 12 - u, x + 1, 13 + u, 12 - u, "wood")
        s.box(x, 10, -12, x + 1, 11, 12, "wood_d")
    for u in (1, 6, 9, 14, 17, 22):
        s.box(-25, 11 + u, 12 - u, 24, 12 + u, 12 - u, "wood_l" if u % 2 else "raw_d")
    shape = (1, 2, 2, 2, 1, 0, 1)
    for row in range(3):
        for col in range(7):
            x = -19 + col * 6
            tone = hash3(col, row, 0, 11) % 4
            if (col, row) == (5, 2):                                       # one sold
                continue
            for u, w in enumerate(shape):
                v = u + 1 + row * 8
                for a in range(-w, w + 1):
                    m = "fish_d" if (a == 0 and 0 < u < 5) or (w == 2 and abs(a) == 2 and tone == 1) else ("fish_l" if tone == 0 or (tone == 2 and abs(a) == 1) else "fish")
                    s.put(x + a, 13 + v, 12 - v, m)
                    s.put(x + a, 12 + v, 12 - v, "fish_d" if u < 6 else m)
    s.box(-27, 1, 4, -25, 2, 13, "bark")
    s.box(-26, 3, 5, -25, 4, 12, "brush")
    _few(s, bark_d="bark", char="char_l", earth_d="ash_d")
    s.markers = {"use": (0, 0, 18)}
    return s


def _trestle_table(s, x0, x1, z0, z1, y, salt):
    """A trestle table: a top of three boards at height y, an A under each end."""
    for z in range(z0, z1 + 1):
        b = (z - z0) * 3 // (z1 - z0 + 1)
        s.box(x0, y - 1, z, x1, y, z, ("wood_l", "raw_d", "wood")[(b + salt) % 3])
    for x in (x0 + 4, x1 - 6):
        s.box(x, y - 3, z0 + 2, x + 2, y - 2, z1 - 2, "wood_d")
        for o in (0, 1):
            s.line((x + o + 0.5, y - 3.5, z0 + 4.5), (x + o + 0.5, 0.5, z0 + 0.5), "wood_d")
            s.line((x + o + 0.5, y - 3.5, z0 + 5.5), (x + o + 0.5, 0.5, z0 + 1.5), "wood_d")
            s.line((x + o + 0.5, y - 3.5, z1 - 3.5), (x + o + 0.5, 0.5, z1 + 0.5), "wood_d")
            s.line((x + o + 0.5, y - 3.5, z1 - 4.5), (x + o + 0.5, 0.5, z1 - 0.5), "wood_d")
        s.box(x, 4, z0 + 2, x + 1, 5, z1 - 2, "wood_d")
    s.box(x0 + 4, 4, (z0 + z1) // 2, x1 - 4, 5, (z0 + z1) // 2, "wood")


def long_loaf():
    """One loaf two and a half metres long on a trestle table under a small striped awning, slashed all along its back; one end
    cut to the pale crumb, slices lying by it, and the great knife that does it stuck upright in the board."""
    s = _pr()
    _trestle_table(s, -27, 26, -8, 7, 13, 0)
    s.box(-25, 13, -8, 6, 13, 8, "white")                                  # a clean cloth, hanging over the edge
    s.box(-25, 9, 8, 6, 12, 8, "white")
    s.box(-25, 10, 8, 6, 10, 8, "blue_f")
    for x in range(-22, 18):                                               # the loaf
        e = min(1.0, (x + 23) / 5.0)
        r = 6.0 * math.sqrt(max(0.0, 1.0 - (1.0 - e) ** 2)) + 0.4 * math.sin(x * 0.45)
        for z in range(-7, 7):
            for y in range(14, 26):
                ny = (y + 0.5 - 17.6) / (r * (1.2 if y > 17 else 0.62))
                if ((z + 0.5) / max(r, 0.5)) ** 2 + ny ** 2 <= 1.0 and x <= 11 - z * 0.8:
                    slash = (x + z) % 8 in (0, 1) and y > 19 and abs(z) < 5
                    m = "crust_l" if slash else ("crust_d" if y < 16 or hash3(x // 5, y // 3, z // 4, 3) % 4 == 0 else "crust")
                    s.put(x, y, z, m)
    for (x, y, z), m in list(s.cells.items()):                             # the cut shows the crumb
        if m.startswith("crust") and (x + 1, y, z) not in s.cells and x > 4 and x + 2.2 > 11 - z * 0.8:
            inner = sum(((x + d[0] - (d[1] != 0), y + d[1], z + d[2]) in s.cells) for d in ((0, 1, 0), (0, -1, 0), (-1, 0, 1), (-1, 0, -1)))
            s.put(x, y, z, "crumb" if inner == 4 and y > 14 else "crust")
    for x in range(7, 26):                                                 # the board, on which the knife stands
        for z in range(-7, 7):
            if s.get(x, 14, z) is None:
                s.put(x, 14, z, "raw")
    for (cx, cz, up) in ((17, 2, 0), (18, 1, 1)):                          # slices
        for (a, b, d) in disc_cells(4.6):
            s.put(cx + a, 15 + up, cz + b, "crumb" if d < 3.7 else "crust")
    for y in range(15, 27):                                                # the knife
        w = 3 if y > 18 else 1 + (y - 14) // 2
        s.box(20, y, -5, 20 + w, y, -5, "silver" if y < 27 else "steel")
        s.put(20, y, -5, "steel")
    s.box(20, 27, -6, 23, 27, -4, "iron")
    s.box(21, 28, -5, 22, 34, -5, "leather")
    s.box(21, 28, -6, 22, 34, -6, "leather")
    for (x, z) in ((-27, -11), (25, -11), (-27, 9), (25, 9)):              # the awning
        s.box(x, 0, z, x + 1, 41 if z > 0 else 46, z + 1, "wood_d")
        s.box(x, 12, -10, x + 1, 12, 9, "wood_d")
    for z in range(-13, 14):
        y = 47 - (z + 13) * 7 // 27
        for x in range(-27, 27):
            m = "wine" if ((x + 27) // 6) % 2 else "canvas"
            s.box(x, y, z, x, y + (1 if (z + 13) * 7 % 27 < 7 and z > -13 else 0), z, m)
            if z == 13:
                s.box(x, y - 3 + ((x + 27) % 6 in (0, 5)), z, x, y, z, m)
    _few(s, raw_d="wood_l", iron="wood_d")
    s.markers = {"use": (0, 0, 20)}
    return s


def grey_wheel():
    """A cheese as high as a man's chest, standing on its edge in a wooden cradle: a rough grey rind with the cloth's marks in
    it, a wedge cut out near the top that shows yellow all the way in, and the wedge itself on a board beside."""
    s = _pr()
    cy, r, z0, z1 = 11.5, 10.4, -5, 4
    for x in range(-12, 12):
        for y in range(1, 26):
            a, b = x + 0.5, y + 0.5 - cy
            d = math.hypot(a, b)
            if d > r:
                continue
            ang = math.degrees(math.atan2(b, a))
            wedge = 32 < ang < 84 and d > 1.5
            for z in range(z0, z1 + 1):
                if d > r - 1.0 and z in (z0, z1):
                    continue
                if wedge and z > -3:
                    continue
                m = "rind" if hash3((x + 20) // 5, y // 4, z // 3, 4) % 3 else "rind_d"
                if z in (z0, z1) and 7.2 < d < 8.3:
                    m = "rind_l"
                if wedge and z == -3:
                    m = "cheese"
                s.put(x, y, z, m)
    for (x, y, z), m in list(s.cells.items()):                             # the walls of the cut
        d = math.hypot(x + 0.5, y + 0.5 - cy)
        if m.startswith("rind") and z > -3:
            for q in FACES[:4]:
                n = (x + q[0], y + q[1], z)
                if n not in s.cells and math.hypot(n[0] + 0.5, n[1] + 0.5 - cy) < r - 1.1 and x > -4 and y > cy - 4 and (d < r - 1.6 or 20 < math.degrees(math.atan2(y + 0.5 - cy, x + 0.5)) < 96):
                    s.put(x, y, z, "cheese_d" if d < r - 1.6 else "rind_l")
    for (x, y) in ((3, 16), (5, 18), (2, 19), (6, 15)):
        if s.get(x, y, -3) == "cheese":
            s.put(x, y, -3, "cheese_d")
    for z in (-8, 5):                                                      # the cradle
        for x in range(-17, 17):
            top = 7 if abs(x + 0.5) > 13 else int(max(1.0, cy - math.sqrt(max(0.0, 11.2 ** 2 - (x + 0.5) ** 2))))
            s.box(x, 0, z, x, min(7, top), z + 2, "wood" if z < 0 else "wood_l")
        s.box(-17, 0, z, -15, 1, z + 2, "wood_d")
        s.box(14, 0, z, 16, 1, z + 2, "wood_d")
    for x in (-15, 13):
        s.box(x, 3, -10, x + 1, 5, 9, "wood_d")
    s.box(-10, 0, -5, 9, 0, 4, "wood_d")
    s.box(17, 0, -3, 27, 1, 7, "stone_d")                                  # the wedge on its board
    s.box(18, 2, -2, 26, 2, 6, "raw_d")
    for k in range(8):
        w = 1 + k // 2
        s.box(22 - w, 3, 6 - k, 21 + w, 7, 6 - k, "cheese" if k % 4 else "cheese_d")
    s.box(18, 3, -2, 25, 7, -2, "rind")
    s.markers = {"use": (0, 0, 16)}
    return s


def old_kettle():
    """The kettle that has never been empty: wide, black, on three legs over embers, its sides crusted with what has boiled over
    in a hundred years, a ladle standing in it, and firewood stacked beside."""
    s = _pr()
    _floor(s, 24, 15, ("ash_d", "earth_d", "ash"), 3, 3, 0)
    cx = 6
    for (a, b, d) in disc_cells(9.0):
        s.put(cx + a, 1, b, "char" if hash3(a // 2, 0, b // 2, 3) % 3 else "ash")
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        _rod(s, (cx + 10.0 * math.cos(a), 2.0, 10.0 * math.sin(a)), (cx + 1.5 * math.cos(a), 3.0, 1.5 * math.sin(a)), 1.1, "char_l")
    _embers(s, ((cx + 2, 2, 7), (cx - 3, 2, 7), (cx - 2, 2, 7), (cx + 5, 2, 5), (cx - 6, 2, 4), (cx, 3, 5), (cx + 1, 3, 5), (cx + 7, 2, -1), (cx - 7, 2, -2), (cx - 5, 2, 6), (cx + 3, 2, 6), (cx, 2, 8)))

    def side(a, y, b, d, r):
        if y >= 21:
            return "soot_l"
        t = int(math.atan2(b + 0.5, a + 0.5) * 6 + 40)
        run = 21 - 3 - hash3(t, 0, 0, 7) % 12
        if y > run and d > r - 1.6 and hash3(t, 1, 0, 7) % 3:
            return "burnt" if hash3(t, 0, 0, 9) % 2 else "burnt_d"
        return "soot" if hash3(t // 3, y // 5, 0, 3) % 4 else "soot_l"
    _turned(s, cx, 0, [(7, 6.0), (9, 10.0), (12, 12.6), (16, 13.4), (19, 12.6), (20, 12.0), (21, 13.6), (22, 13.6)], side)
    for (a, b, d) in disc_cells(11.6):
        for y in (21, 22):
            s.put(cx + a, y, b, None)
        s.put(cx + a, 20, b, "burnt" if hash3(a // 3, 0, b // 3, 5) % 4 else "soup")
    for (x, z) in ((3, 6), (-4, 5), (2, -5), (-6, -2)):                    # what swims in it
        s.box(cx + x, 20, z, cx + x + 1, 20, z + 1, "turnip")
    for k in range(3):                                                     # legs
        a = math.tau * k / 3 + math.pi / 2
        x, z = cx + 9.5 * math.cos(a), 9.5 * math.sin(a)
        _rod(s, (x, 11.0, z), (cx + 12.0 * math.cos(a), 1.0, 12.0 * math.sin(a)), 1.5, "soot")
    for sg in (-1, 1):                                                     # ears for the carrying pole
        x = cx + (13 if sg > 0 else -16)
        s.box(x, 18, -2, x + 2, 19, 1, "soot_l")
        s.box(x + 1, 20, -2, x + 1, 23, 1, "soot_l")
        s.box(x + 1, 21, -1, x + 1, 22, 0, None)
    _rod(s, (cx + 3.0, 20.0, 1.0), (cx + 11.0, 38.0, 4.0), 1.0, "raw")     # the ladle
    s.box(cx + 10, 37, 4, cx + 12, 38, 5, "raw_d")
    s.box(cx + 10, 36, 6, cx + 11, 37, 6, "raw_d")
    _logs(s, -27, -7, 3, 4, 5, 2, 0)
    _few(s, earth_d="ash_d", bark_d="bark", char_l="char", raw_d="raw")
    _hollow(s)
    s.markers = {"use": (6, 0, 20)}
    return s


def _basket(s, cx, cz, r, h, y0=1):
    _turned(s, cx, cz, [(y0, r - 1.0), (y0 + h, r)], lambda a, y, b, d, q: "wicker" if (y + int(math.atan2(b, a) * 4)) % 2 else "wicker_d")


def plum_still():
    """The town's still: a small copper pot with an onion head on a brick hearth, its bent pipe running down into a barrel, tiny
    cups set out on a shelf, a basket of plums waiting."""
    s = _pr()
    _flags(s, -22, -10, 21, 12, 3)
    for x in range(-21, -3):                                               # the hearth
        for y in range(1, 14):
            for z in range(-8, 8):
                c = (y - 1) // 2
                m = "brick_d" if (x + 21 + 3 * (c % 2)) % 6 == 0 or hash3((x + 21 + 3 * (c % 2)) // 6, c, z // 6, 3) % 3 == 0 else "brick"
                s.put(x, y, z, m)
    s.box(-22, 14, -9, -3, 14, 8, "stone")
    s.box(-16, 1, 3, -9, 8, 8, None)                                       # the fire mouth
    s.box(-15, 9, 3, -10, 9, 8, None)
    s.box(-16, 1, 2, -9, 9, 2, "dark")
    s.box(-16, 1, 3, -9, 1, 7, "ash_d")
    _rod(s, (-15.0, 2.5, 5.0), (-9.0, 3.0, 6.0), 1.1, "char")
    _embers(s, ((-14, 2, 7), (-12, 2, 7), (-11, 2, 7), (-13, 3, 4), (-11, 3, 4), (-10, 2, 4), (-15, 2, 4), (-12, 4, 5)))
    cx = -12
    _turned(s, cx, 0, [(15, 7.0), (17, 8.2), (22, 8.0), (25, 5.6), (27, 3.0), (30, 2.6), (32, 4.2), (34, 4.8), (36, 3.8), (38, 1.6)],
            lambda a, y, b, d, r: "copper_d" if y in (15, 22, 30) else ("copper_l" if (a + b > 4 and a > -1 and y % 9 > 2) or y == 23 else "copper"))
    s.box(-13, 38, -1, -12, 40, 0, "brass")
    _rod(s, (-9.0, 34.0, 0.0), (1.0, 37.0, 0.0), 1.6, "copper")            # the pipe
    _rod(s, (1.0, 37.0, 0.0), (6.0, 35.0, 0.0), 1.5, "copper_l")
    _rod(s, (6.0, 35.0, 0.0), (13.0, 15.0, 0.0), 1.3, "copper")
    bx = 13                                                                # the barrel
    _turned(s, bx, 0, [(1, 6.2), (8, 7.6), (16, 6.6)], lambda a, y, b, d, r: "iron_d" if y in (3, 13) and d > r - 1.2 else ("wood", "wood_d", "wood_l")[hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.4 + 20), 0, 0, 5) % 3])
    for (a, b, d) in disc_cells(5.4):
        s.put(bx + a, 16, b, None)
        s.put(bx + a, 15, b, "water")
    _rod(s, (7.0, 33.0, 0.0), (13.0, 15.0, 0.0), 1.3, "copper")
    s.box(12, 5, 7, 13, 6, 9, "copper_d")
    s.box(-3, 10, 1, 6, 10, 7, "wood_l")                                   # the shelf and the cups
    s.box(5, 1, 5, 6, 9, 6, "wood_d")
    for x in (-2, 1, 4):
        for z in (2, 5):
            if (x, z) != (1, 2):
                s.box(x, 11, z, x + 1, 12, z + 1, "tin")
                s.put(x + (z == 5), 12, z + 1, "plum")
    _basket(s, -2, 12, 5.2, 5)
    s.blob((-2.0, 6.5, 12.0), (4.4, 3.0, 4.4), lambda a, b, c: "plum")
    for (x, y, z), m in list(s.cells.items()):
        if m == "plum" and y < 10 and hash3(x // 2, y // 2, z // 2, 7) % 3 == 0:
            s.put(x, y, z, "plum_l")
    _few(s, stone_d="stone", copper_d="bronze", char="dark", ash_d="stone", wood_d="wood", brass="bronze", wicker="wicker_d", iron_d="dark")
    _hollow(s)
    s.markers = {"use": (2, 0, 20)}
    return s


# ------------------------------------------------------------------ what happened here

def cracked_bell():
    """A big bronze bell with a long dark crack from its lip to its shoulder, taken down from the tower and hung low in a timber
    frame, so that one can lay a hand on it; it is bright where they do."""
    s = _pr()
    for sg in (-1, 1):
        x = 18 if sg > 0 else -22
        s.box(x, 0, -11, x + 3, 3, 10, "wood_d")
        s.box(x, 4, -2, x + 3, 37, 1, "wood")
        for o in (0, 1):
            s.line((x + 1 + o + 0.5, 3.5, 9.5), (x + 1 + o + 0.5, 19.5, 1.5), "wood_l")
            s.line((x + 1 + o + 0.5, 3.5, 8.5), (x + 1 + o + 0.5, 18.5, 1.5), "wood_l")
            s.line((x + 1 + o + 0.5, 3.5, -9.5), (x + 1 + o + 0.5, 19.5, -1.5), "wood_l")
    s.box(-25, 38, -3, 24, 43, 2, "wood_d")
    s.box(-26, 39, -2, 25, 42, 1, "wood")
    s.box(-21, 0, -1, 20, 1, 0, "wood_d")
    prof = [(5, 14.4), (7, 13.8), (10, 11.8), (15, 10.2), (22, 9.0), (26, 8.2), (28, 6.6), (30, 4.0)]

    def skin(a, y, b, d, r):
        if y in (8, 24, 26):
            return "bronze_d"
        t = int(math.atan2(b + 0.5, a + 0.5) * 3 + 20)
        if hash3(t, y // 4, 0, 4) % 6 == 0:
            return "verd"
        return "bronze"
    _turned(s, 0, 0, prof, skin, 2.2)
    _turned(s, 0, 0, [(28, 6.6), (30, 4.0)], skin)
    s.box(-3, 31, -2, 2, 34, 1, "bronze_d")
    s.box(-1, 32, -2, 0, 33, 1, None)
    for x in (-3, 1):                                                      # iron straps over the beam
        s.box(x, 33, -4, x + 1, 44, -4, "iron")
        s.box(x, 33, 3, x + 1, 44, 3, "iron")
        s.box(x, 44, -4, x + 1, 44, 3, "iron")
        s.box(x, 33, -4, x + 1, 34, 3, "iron")
    path = {5: 2, 6: 2, 7: 2, 8: 3, 9: 3, 10: 3, 11: 2, 12: 2, 13: 1, 14: 1, 15: 1, 16: 2, 17: 2, 18: 3, 19: 3, 20: 4, 21: 4, 22: 4, 23: 5}
    for y, x in path.items():                                              # the crack
        for q in range(x, x + (2 if y < 17 else 1)):
            f = max(k[2] for k in s.cells if k[0] == q and k[1] == y and k[2] > 0)
            s.put(q, y, f, "dark")
            s.put(q, y, f - 1, "dark")
            s.put(q, y, f + 1, None)
        if y < 23 and path[y + 1] != x:
            f = max(k[2] for k in s.cells if k[0] == path[y + 1] and k[1] == y and k[2] > 0)
            s.put(path[y + 1], y, f, "dark")
    for (x, y, z), m in list(s.cells.items()):                             # bright with hands
        if m in ("bronze", "verd") and z > 4 and math.hypot(x + 4.5, (y - 14) * 0.8) < 4.2:
            s.put(x, y, z, "bronze_l")
    s.box(-1, 7, -1, 0, 28, 0, "iron")
    s.blob((0.0, 8.0, 0.0), (2.4, 2.6, 2.4), "iron")
    s.markers = {"use": (0, 0, 19)}
    return s


def names_table():
    """The tavern's own table set out of doors, long and thick, with its two benches: everybody who mattered has cut his mark in
    the top, so that there is hardly room left; one leg is newer than the others."""
    s = _pr()
    x0, x1 = -26, 25
    for z in range(-8, 8):
        b = (z + 8) // 4
        for x in range(x0, x1 + 1):
            s.box(x, 11, z, x, 13, z, ("raw_d", "wood_l", "raw_d", "wood_l")[b] if (z + 8) % 4 != 3 else "wood")
    s.box(x0, 11, -8, x0 + 1, 13, 7, "wood")
    s.box(x1 - 1, 11, -8, x1, 13, 7, "wood")
    marks = (((0, 0), (0, 1), (0, 2), (1, 1), (2, 0), (2, 1), (2, 2)), ((0, 0), (1, 1), (2, 2), (2, 0), (0, 2)), ((0, 0), (0, 1), (0, 2), (1, 0), (2, 0)),
             ((1, 0), (1, 1), (1, 2), (0, 1), (2, 1)), ((0, 0), (1, 0), (2, 0), (1, 1), (1, 2)), ((0, 2), (1, 1), (1, 0), (2, 2)), ((0, 0), (0, 2), (1, 0), (1, 2), (2, 0), (2, 2)), ((0, 0), (0, 1), (0, 2)))
    for i in range(12):
        for j in range(4):
            if hash3(i, 0, j, 9) % 9 == 0:
                continue
            m = marks[hash3(i, j, 0, 5) % len(marks)]
            tone = ("seam", "wood_d", "dark", "seam")[hash3(i, j, 1, 5) % 4]
            for (a, b) in m:
                s.put(x0 + 3 + i * 4 + a, 13, -7 + j * 4 + b - (j == 3), tone)
    for x in (-20, -11, -3, 6, 13, 19):                                    # and on the front edge
        s.box(x, 12, 7, x, 13, 7, "seam")
        s.put(x + 1, 12, 7, "seam")
    for (x, z) in ((-22, -6), (18, -6), (-22, 3)):                         # legs
        s.box(x, 0, z, x + 3, 10, z + 2, "wood_d")
    s.box(18, 0, 3, 20, 10, 5, "ring")
    s.box(18, 9, 2, 21, 10, 6, "raw")
    for x in (-21, 19):
        s.box(x, 1, -17, x + 1, 2, 16, "wood_d")                           # sills that hold table and benches together
        s.box(x, 7, -6, x + 1, 8, 5, "wood")
    s.box(-20, 7, -1, 19, 8, 0, "wood")
    for z in (-18, 13):
        s.box(x0 + 1, 7, z, x1 - 1, 8, z + 4, "wood_l" if z > 0 else "wood")
        s.box(-14, 8, z + 1, -4, 8, z + 3, "polish")
        s.box(3, 8, z + 1, 14, 8, z + 3, "polish")
        for x in (-22, 18):
            s.box(x, 0, z + 1, x + 3, 6, z + 3, "wood_d")
    s.markers = {"use": (0, 0, 22)}
    return s


def wall_shot():
    """A stub of the old town wall, two and a half metres high, broken off at both ends, with a great round stone ball driven
    half its depth into it; cracks run out from it across the courses, and flowers grow in one of them."""
    s = _pr()
    _floor(s, 25, 14, ("turf_d", "earth", "turf"), 6)
    for x in range(-21, 21):
        top = 39 - max(0, (abs(x + 0.5) - 9) * 1.1 // 4 * 4) - (hash3(x // 6, 0, 0, 7) % 3) * 2
        if x > 12:
            top -= 6
        for y in range(1, int(top) + 1):
            c = y // 4
            i = (x + 21 + 4 * (c % 2)) // 8
            seam = y % 4 == 0 or (x + 21 + 4 * (c % 2)) % 8 == 0
            m = ("stone_d" if seam else ("slab" if hash3(i, c, 0, 5) % 4 == 0 else ("slab_d" if hash3(i, c, 0, 5) % 4 == 1 else "stone")))
            z1 = 5 if not seam else 4
            for z in range(-6, z1 + 1):
                s.put(x, y, z, m)
    bx, by = -2.0, 23.0
    for x in range(-14, 11):                                               # the place it struck: a broken bowl
        for y in range(11, 36):
            d = math.hypot(x + 0.5 - bx, y + 0.5 - by) + (hash3(x // 3, y // 3, 0, 5) % 3) * 0.8
            if d < 10.6:
                for z in range(int(3 + max(0.0, d - 8.0)), 6):
                    s.put(x, y, z, None)
                for z in range(-6, 6):
                    if (x, y, z) in s.cells and (x, y, z + 1) not in s.cells and z > 0:
                        s.put(x, y, z, "touch")
    s.blob((bx, by, 6.0), (8.0, 8.0, 8.0), "slate_l")
    for (x, y, z), m in list(s.cells.items()):
        if m == "slate_l" and hash3((x + 20) // 3, y // 3, z // 3, 8) % 4 == 0:
            s.put(x, y, z, "slate")
    cracks = (((-9, 29), (-13, 32), (-15, 36)), ((5, 29), (9, 32), (10, 37)), ((-10, 19), (-15, 17), (-18, 12), (-20, 11)), ((5, 17), (10, 14), (12, 9), (17, 6)),
              ((-3, 14), (-5, 9), (-3, 5), (-4, 1)), ((6, 24), (12, 25), (16, 22)))
    for pts in cracks:
        for a, b in zip(pts, pts[1:]):
            n = max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2
            for k in range(n + 1):
                x, y = int(round(lerp(a[0], b[0], k / n))), int(round(lerp(a[1], b[1], k / n)))
                for (dx, dy) in ((0, 0), (1, 0)) if a is pts[0] else ((0, 0),):
                    if (x + dx, y + dy, 4) in s.cells:
                        s.put(x + dx, y + dy, 5, None)
                        s.put(x + dx, y + dy, 4, "dark")
    for (x, y) in ((10, 14), (13, 9), (-5, 9)):                             # what has seeded itself in the cracks
        s.box(x - 2, y - 2, 5, x + 1, y, 6, "green")
        s.box(x - 1, y - 4, 6, x, y - 3, 6, "green_d")
        s.put(x + 2, y - 1, 6, "green_d")
        s.put(x + 2, y - 1, 5, "green")
        for k, (a, b) in enumerate(((-3, 0), (-1, 1), (1, 1), (0, -1), (2, 0), (-2, -2))):
            s.put(x + a, y + b, 5, "green")
            s.box(x + a, y + b, 6, x + a, y + b, 7, ("pink", "white")[k % 2])
    for (x, z, w) in ((-14, 8, 4), (6, 9, 3), (-4, 11, 2), (15, 7, 4), (22, -2, 3)):
        s.rounded(x, 0, z, x + w, w, z + w - 1, "slab_d" if w % 2 else "stone")
    s.recolor("moss", lambda x, y, z, m: m in ("stone", "slab", "slab_d", "stone_d") and z < 6 and y > 2 and all((x, y + a, z - b) not in s.cells for a in (1, 2, 3) for b in (0, 1)) and z < 5 and hash3(x // 4, 0, z // 4, 2) % 5 < 2)
    _hollow(s)
    s.markers = {"use": (0, 0, 18)}
    return s


def one_hand_clock():
    """The clock with one hand: a stout stone foot, a thick timber post, a square head with a round painted face to the front and
    another to the back, a single iron hand on each, a small shingled roof over it. Nobody here needs the minutes."""
    s = _pr()
    s.box(-11, 0, -11, 10, 1, 10, "stone_d")
    for y in range(2, 15):
        r = 8 if y < 13 else 7
        for x in range(-r, r):
            for z in range(-r, r):
                c = (y - 2) // 3
                seam = (y - 2) % 3 == 0 and y > 2 or (x + z + 16 + 4 * (c % 2)) % 8 == 0
                if max(abs(x + 0.5), abs(z + 0.5)) > r - 3:
                    s.put(x, y, z, "stone_d" if seam else ("stone" if hash3((x + z + 16) // 8, c, 0, 5) % 3 else "slab_d"))
    s.box(-9, 15, -9, 8, 15, 8, "slab")
    s.box(-5, 16, -5, 4, 28, 4, "wood")
    for (x, z) in ((-5, -5), (3, -5), (-5, 3), (3, 3)):
        s.box(x, 16, z, x + 1, 28, z + 1, "wood_d")
    s.box(-2, 17, 5, 1, 24, 5, "wood_l")                                   # the little door to the weights
    s.put(1, 20, 6, "iron")
    for sg in (-1, 1):
        for k in range(4):
            s.box(sg * (6 + k) - (1 if sg > 0 else 0), 24 + k, -2, sg * (6 + k) - (1 if sg > 0 else 0), 28, 1, "wood_d")
    s.box(-11, 28, -6, 10, 29, 5, "wood_d")
    for x in range(-11, 11):
        s.box(x, 30, -6, x, 48, 5, ("wood", "wood_l", "wood_d")[hash3((x + 11) // 4, 0, 0, 2) % 3])
    for sg in (1, -1):                                                     # both faces
        z = 6 if sg > 0 else -7
        for (a, b, d) in disc_cells(10.0):
            s.put(a, 39 + b, z, "wood_d" if d > 9.0 else "face")
        for k in range(12):
            t = math.tau * k / 12
            x, y = int(math.floor(7.6 * math.sin(t))), int(math.floor(39 + 7.6 * math.cos(t)))
            s.put(x, y, z, "wine_d" if k % 3 else "ink")
            if k % 3 == 0:
                n = 5.8 if k in (0, 6) else 6.4
                s.put(int(math.floor(n * math.sin(t) - 0.01)), int(math.floor(39 + n * math.cos(t) - 0.01)), z, "ink")
        t = sg * math.radians(48)                                          # between one and two
        for q in range(-7, 17):
            px, py = 0.5 * q * math.sin(t), 39 + 0.5 * q * math.cos(t)
            w = 1.6 if q in (9, -6) else (1.0 if q < 13 else 0.75)
            for (a, b, d) in disc_cells(w):
                s.put(int(round(px)) + a, int(round(py)) + b, z + sg, "iron_d")
        s.box(-1, 38, z + 2 * sg, 0, 39, z + 2 * sg, "brass")
    for k in range(6):                                                     # the roof
        h, d = 14 - 2 * k - (k > 3), 10 - 2 * k + (k > 3)
        for x in range(-h, h):
            for z in range(-max(1, d), max(1, d)):
                s.put(x, 48 + k, z, "slate" if hash3((x + 20 + k) // 3, k, z // 3, 4) % 3 else "slate_d")
    s.box(-3, 54, -1, 2, 54, 0, "iron")
    _hollow(s)
    s.markers = {"use": (0, 0, 16)}
    return s


# ------------------------------------------------------------------ saints

def _key(s, x, y, z, mat, long=3, flip=False):
    """An old key hung by its bow, y the top: a ring, a stem, two teeth."""
    s.box(x - 1, y - 2, z, x + 1, y, z, mat)
    s.put(x, y - 1, z, None)
    s.box(x, y - 2 - long, z, x, y - 3, z, mat)
    t = x - 1 if flip else x + 1
    s.put(t, y - 2 - long, z, mat)
    if long > 3:
        s.put(t, y - long, z, mat)


def key_saint():
    """The saint of lost keys: a small robed figure in a roofed niche, and round it, on hooks and cords, on the piers, under the
    sill and from the eaves, every old key that has been found and never claimed."""
    s = _pr()
    s.box(-19, 0, -8, 18, 1, 9, "stone_d")
    for y in range(2, 45):
        for x in range(-17, 17):
            seam = (y - 2) % 5 == 0 or (x + 17 + 5 * (((y - 2) // 5) % 2)) % 10 == 0
            hole = -7 <= x <= 6 and 17 <= y <= 41 and not (y > 37 and abs(x + 0.5) > 7 - (y - 37) * 1.2)
            m = "marble_d" if seam else ("marble" if hash3((x + 17) // 6, y // 5, 0, 3) % 4 else "slab")
            for z in range(-6, 4):
                if not (hole and z > -4):
                    s.put(x, y, z, "touch" if hole and z == -4 else m)
    s.box(-8, 15, -3, 7, 16, 6, "slab")                                    # the sill
    s.box(-4, 17, -3, 3, 18, 3, "stone_d")
    _robe(s, [(19, 4.4, 3.4), (25, 3.8, 3.0), (31, 4.2, 2.8), (32, 3.2, 2.4)], "marble", "marble_d", 0)
    _head(s, 32, 0.0, "marble", "stone_d")
    for sg in (-1, 1):                                                     # hands held together on one great key
        _rod(s, (sg * 4.0, 30.0, 0.5), (sg * 1.0, 26.5, 4.0), 1.2, "marble")
    _key(s, 0, 28, 5, "brass", 5)
    s.put(0, 25, 4, "marble")
    s.box(-1, 41, -3, 0, 42, -1, "iron")
    for k in range(9):                                                     # the roof
        w = 21 - 2 * k - (k // 3)
        s.box(-w, 45 + k, -9, w - 1, 45 + k, 8, "brick" if k % 2 else "brick_d")
        if k > 0:
            s.box(-w + 3, 45 + k - 1, 9, w - 4, 45 + k - 1, 9, None)
    mats = ("iron", "rust", "brass", "iron_d", "iron", "steel")
    for x in (-15, -11, 10, 14):                                           # on the piers
        for j, y in enumerate((42, 35, 28, 21, 14)):
            q = hash3(x, y, 0, 4)
            y2 = y - q % 2
            if y2 - 7 < 2:
                continue
            _key(s, x, y2, 4, mats[q % 6], 3 + q % 2, x > 0)
            s.put(x, y2 - 1, 4, "iron_d")
            s.put(x, y2 - 1, 5, "iron_d")
    for x in (-6, -2, 2, 6):                                               # under the sill, on cords
        q = hash3(x, 0, 0, 6)
        s.box(x, 12 - q % 3, 4, x, 14, 4, "rope")
        _key(s, x, 12 - q % 3, 4, mats[(q + 1) % 6], 4, q % 2 == 0)
    for sg in (-1, 1):                                                     # and from the eaves
        for z in (-5, 0, 5):
            q = hash3(sg, z, 0, 8)
            x = 19 if sg > 0 else -20
            y = 34 - q % 6
            s.box(x, y, z, x, 44, z, "rope")
            _key(s, x, y, z, mats[q % 6], 4, sg > 0)
    for (x, z) in ((-6, 4), (5, 4)):
        s.box(x, 17, z, x, 19 + (x > 0), z, "wax")
    _hollow(s)
    s.markers = {"use": (0, 0, 17)}
    return s


def _boot(s, x, y, z, mud, left, h=9):
    """A big old leather boot, 4 wide, sole at y, its heel at z, the toe toward +z."""
    s.box(x, y, z, x + 4, y, z + 9, "felt_d")
    s.rounded(x, y + 1, z, x + 4, y + 3, z + 9, "leather")
    s.box(x + 1, y + 3, z + 7, x + 3, y + 3, z + 9, None)
    s.rounded(x, y + 1, z, x + 4, y + h, z + 4, "leather")
    s.box(x, y + h, z, x + 4, y + h, z + 4, "red_s")
    s.box(x + 1, y + h - 1, z + 1, x + 3, y + h, z + 3, "dark")
    s.box(x, y + 5, z, x + 4, y + 5, z + 4, "felt_d")
    s.put(x + (0 if left else 4), y + 5, z + 4, "brass")
    for a in range(5):
        for b in range(10):
            for c in range(0, 3):
                if (x + a, y + c, z + b) in s.cells and hash3((x + a) // 2, c, (z + b) // 2, mud) % 5 < 4 - c:
                    s.put(x + a, y + c, z + b, "mud" if (a + b) % 5 else "sand_d")


def boots_saint():
    """The walking saint, grey stone on a plinth, in real boots: somebody's own, big, brown, muddy to the ankle, pulled over his
    stone feet; he has a staff in his hand, and the next pair stands ready before him."""
    s = _pr()
    s.box(-15, 0, -12, 14, 2, 17, "stone_d")
    for y in range(3, 15):
        w = 11 if y in (3, 4, 13, 14) else 10
        for x in range(-w, w):
            for z in range(-9, 8 if w == 11 else 7):
                s.put(x, y, z, "stone" if hash3((x + 11 + 4 * (y // 4 % 2)) // 8, y // 4, 0, 5) % 3 else "slab_d")
    s.box(-6, 6, 7, 5, 10, 7, "marble")
    for y in (7, 9):
        s.box(-4, y, 7, 3 if y == 9 else 1, y, 7, "ink")
    _boot(s, -6, 15, -3, 3, True, 11)
    _boot(s, 1, 15, -3, 4, False, 11)
    _robe(s, [(25, 6.8, 4.8), (30, 6.0, 4.2), (38, 6.4, 4.0), (41, 5.8, 3.6), (42, 4.2, 3.0)], "marble", "marble_d", -1)
    s.box(-7, 32, -5, 6, 32, 2, "marble_d")
    _head(s, 42, -0.5, "marble", "stone_d")
    s.box(-6, 48, -5, 5, 48, 4, "marble_d")                                # a wide hat
    s.box(-7, 48, -3, 6, 48, 2, "marble_d")
    s.box(-3, 49, -3, 2, 51, 2, "marble")
    _rod(s, (6.0, 39.0, -1.0), (9.0, 33.0, 2.0), 1.6, "marble")            # the hand on the staff
    _rod(s, (9.0, 33.0, 2.0), (10.0, 36.0, 5.0), 1.4, "marble")
    s.box(9, 15, 4, 10, 51, 5, "wood_d")
    s.box(8, 50, 3, 11, 51, 6, "wood")
    s.box(8, 34, 3, 11, 36, 6, "marble")
    _rod(s, (-6.0, 39.0, -1.0), (-8.0, 33.0, 1.0), 1.6, "marble")          # the other blesses
    _rod(s, (-8.0, 33.0, 1.0), (-7.0, 38.0, 6.0), 1.4, "marble")
    s.box(-8, 38, 5, -7, 41, 6, "marble")
    _boot(s, -7, 3, 8, 5, True)                                            # the next pair
    _boot(s, 2, 3, 7, 6, False)
    s.patches("marble", "slab", 14, 4, 3)
    _hollow(s)
    s.markers = {"use": (0, 0, 24)}
    return s


def thief_saint():
    """The thieves' saint: a hooded stone figure, one hand under his cloak and the other held out; the bowl for offerings stands
    before him on its own stone, chained to the plinth with a chain that would hold an ox."""
    s = _pr()
    s.box(-15, 0, -11, 14, 1, 17, "stone_d")
    for y in range(2, 13):
        w = 10 if y in (2, 3, 11, 12) else 9
        for x in range(-w, w):
            for z in range(-w + 1, w - 2):
                s.put(x, y, z, "stone" if hash3((x + 11 + 4 * (y // 4 % 2)) // 8, y // 4, 0, 6) % 3 else "slab_d")
    _robe(s, [(13, 7.4, 6.0), (20, 6.6, 5.2), (30, 6.8, 4.8), (35, 6.6, 4.4), (38, 4.6, 3.6)], "slab", "stone_d", -1)
    s.box(-1, 13, 5, 0, 34, 6, None)                                       # the cloak's opening
    s.box(-1, 13, 3, 0, 34, 4, "touch_d")
    _rod(s, (6.5, 34.0, -1.0), (7.0, 27.0, 1.5), 2.2, "slab")              # the arm that goes under
    _rod(s, (7.0, 27.0, 1.5), (2.0, 28.0, 4.6), 2.3, "slab")
    s.box(-1, 25, 5, 1, 30, 7, "touch_d")
    s.box(1, 31, 5, 5, 31, 6, "stone_d")
    _rod(s, (-6.5, 34.0, -1.0), (-8.0, 28.0, 2.0), 2.2, "slab")            # the hand held out
    _rod(s, (-8.0, 28.0, 2.0), (-7.0, 29.0, 9.0), 1.9, "slab")
    s.box(-9, 27, 8, -6, 27, 10, "stone_d")
    s.box(-9, 29, 9, -6, 29, 14, "marble")
    s.box(-9, 30, 9, -6, 30, 10, "marble")
    s.box(-5, 29, 10, -5, 30, 12, "marble")
    s.box(-9, 30, 14, -9, 30, 14, "marble")
    s.box(-6, 30, 14, -6, 30, 14, "marble")
    s.blob((0.0, 42.0, -1.0), (5.2, 6.0, 5.4), "slab", 2.4)                # the hood
    s.blob((0.0, 46.0, -3.0), (3.4, 3.4, 3.4), "slab")
    s.box(-3, 38, 2, 2, 44, 6, None)
    s.box(-2, 45, 3, 1, 45, 6, None)
    s.box(-3, 38, 1, 2, 44, 1, "touch_d")
    s.box(-2, 38, 2, 1, 41, 2, "marble_d")
    s.box(-1, 40, 3, 0, 42, 3, "marble_d")
    s.box(-1, 39, 2, 0, 39, 2, "touch_d")
    s.box(5, 2, 9, 13, 6, 16, "stone")                                    # the bowl on its stone, and the chain
    s.box(5, 6, 9, 13, 6, 16, "slab_d")
    _turned(s, 9, 13, [(7, 2.6), (9, 4.4), (11, 5.2)], lambda a, y, b, d, r: "bronze_l" if y == 11 else "bronze", 1.5)
    for (a, b, d) in disc_cells(3.8):
        s.put(9 + a, 9, 13 + b, "brass" if hash3(a // 2, 0, b // 2, 4) % 3 == 0 else "bronze_d")
    s.box(10, 10, 12, 11, 10, 13, "silver")
    s.box(-9, 8, 6, -6, 12, 7, "iron_d")
    for z in (8.5, 9.5):
        _chain(s, [(-7.5, 10.5, z), (-6.5, 6.5, z), (-4.0, 4.0, z), (0.5, 3.8, z), (3.0, 6.0, z), (4.5, 10.5, z)], None, ("iron", "rust", "iron"), 5, 1)
    s.box(3, 10, 9, 5, 11, 12, "iron_d")
    _hollow(s)
    s.markers = {"use": (0, 0, 25)}
    return s


# ------------------------------------------------------------------ the quarrel

def split_bench():
    """The bench that was sawn in two when they stopped speaking: one long bench with a hand's breadth cut clean out of it, the
    fresh wood showing at the cut, one half painted blue and the other wine, both long faded."""
    s = _pr()
    _flags(s, -27, -8, 26, 7, 5, "slab_d", "stone_d")
    for sg in (-1, 1):
        lo, hi = (-26, -2) if sg < 0 else (1, 25)
        a, b = ("blue_f", "blue_fd") if sg < 0 else ("wine_f", "wine_fd")

        def paint(x, y, z, k):
            if x in ((-2, -3) if sg < 0 else (1, 2)):
                return "ring" if x in (-2, 1) else "raw_d"
            if hash3((x + 40) // 4, y // 2, z // 2 + k, 7) % 7 == 0:
                return "wood_l"
            return b if k % 2 else a
        for x in range(lo, hi + 1):
            for z in range(-4, 5):                                         # seat: three boards; back: two
                k = (z + 4) // 3
                s.put(x, 8, z, paint(x, 8, z, k))
                s.put(x, 7, z, paint(x, 7, z, k))
            for y in range(12, 22):
                k = (y - 12) // 5
                if (y - 12) % 5 != 4:
                    s.put(x, y, -6 - (y > 16), paint(x, y, 0, k))
                    s.put(x, y, -7 - (y > 16), paint(x, y, 0, k))
        for x in (lo + 3, hi - 5):
            s.box(x, 1, 2, x + 2, 6, 4, b)
            s.box(x, 1, -6, x + 2, 9, -4, b)
            s.box(x, 9, -6, x + 2, 20, -5, b)
            s.box(x, 5, -4, x + 2, 6, 3, b)
        e = lo if sg < 0 else hi - 1                                       # an arm at the outer end only
        s.box(e, 14, -5, e + 1, 15, 4, a)
        s.box(e, 9, 3, e + 1, 13, 4, b)
    s.markers = {"use": (0, 0, 14)}
    return s


def moved_stone():
    """The boundary post, thick oak: painted blue, painted wine over the blue, half of both scraped off again; fresh earth heaped
    at its foot, a spade leaning on it, and two steps away the hole it stood in last week."""
    s = _pr()
    _floor(s, 25, 13, ("turf_d", "earth_d", "turf"), 7, -4, 1)
    for y in range(0, 36):
        for x in range(-6, 6):
            for z in range(-6, 6):
                if abs(x + 0.5) + abs(z + 0.5) > 10:
                    continue
                u = x if abs(z + 0.5) > abs(x + 0.5) else z + 17
                edge = hash3(u // 3, y // 4, 0, 5) % 6 - 2
                if y + edge > 27:
                    m = "wine_f" if hash3(u // 4, y // 5, 1, 3) % 5 else "wine_fd"
                elif y + edge > 18 and hash3(u // 3, y // 3, 2, 3) % 5 < 3:
                    m = "wine_f"
                elif y + edge > 13:
                    m = "blue_f" if hash3(u // 4, y // 4, 3, 3) % 4 else "blue_fd"
                elif hash3(u // 3, y // 3, 4, 3) % 6 == 0:
                    m = "blue_fd"
                else:
                    m = "wood_l" if hash3(u // 2, y // 9, 5, 3) % 3 else "wood"
                s.put(x, y, z, m)
    s.box(-6, 30, -6, 5, 31, 5, None)                                      # a neck and a cap
    s.box(-4, 30, -4, 3, 31, 3, "wood_l")
    for k in range(4):
        s.box(-5 + k, 36 + k, -5 + k, 4 - k, 36 + k, 4 - k, "wine_fd" if k < 2 else "wine_f")
    for x in range(-15, 15):                                               # the heap
        for z in range(-12, 13):
            d = math.hypot(x + 0.5, (z + 0.5) * 1.15)
            h = int(round(8.0 * (1.0 - d / 14.0) + hash3(x // 3, 0, z // 3, 9) % 2))
            for y in range(0, h):
                if (x, y, z) not in s.cells or y == 0:
                    s.put(x, y, z, "mud" if hash3(x // 3, y // 2, z // 3, 2) % 3 else "mud_d")
    for (a, b, d) in disc_cells(7.0):                                      # the old hole
        x, z = -21 + a, 2 + b
        if d < 4.6:
            s.put(x, 0, z, "dark")
        else:
            s.box(x, 0, z, x, 1 + hash3(a // 2, 0, b // 2, 4) % 2, z, "mud_d" if hash3(a // 2, 0, b // 2, 8) % 2 else "mud")
    _rod(s, (13.0, 9.0, 9.0), (6.0, 32.0, 2.0), 1.0, "raw")                # the spade
    for t in range(0, 11):
        cx, cy, cz = 13.0 + t * 0.15, 10 - t, 9 + t // 4
        w = 3 if t < 8 else 10 - t
        s.box(int(cx) - w, cy, cz, int(cx) + w - 1, cy, cz, "steel" if t > 1 else "iron")
        s.put(int(cx) - 1, cy, cz - 1, "iron")
    s.box(3, 32, 1, 8, 33, 2, "raw_d")
    s.markers = {"use": (0, 0, 19)}
    return s


def two_pots():
    """Two pots of one make, each on its own little fire under its own three sticks, a blue rag on one handle and a wine one on
    the other, and on the ground between them, straight as a wall, a rope."""
    s = _pr()
    _floor(s, 27, 13, ("earth", "earth_d", "sand_d"), 9)
    for z in range(-15, 16):
        s.box(-1, 0, z, 0, 0, z, "earth_d")
        s.box(-1, 1, z, 0, 1, z, "rope" if (z % 4) else "canvas")
    s.box(-2, 1, -14, 1, 2, -13, "rope")
    s.box(-2, 1, 13, 1, 2, 14, "rope")
    for sg in (-1, 1):
        cx = sg * 15
        for k in range(8):
            a = math.tau * k / 8
            x, z = int(round(cx + 6.5 * math.cos(a))), int(round(6.5 * math.sin(a)))
            s.rounded(x - 1, 0, z - 1, x + 1, 2 + k % 2, z + 1, "stone" if k % 3 else "stone_d")
        for (a, b, d) in disc_cells(5.0):
            s.put(cx + a, 1, b, "char" if (a + b) % 5 else "ash")
        _rod(s, (cx - 4.0, 2.5, -3.0), (cx + 3.0, 3.0, 3.0), 1.0, "char_l")
        _rod(s, (cx + 4.0, 2.5, -2.0), (cx - 3.0, 3.0, 3.0), 1.0, "char_l")
        _embers(s, ((cx - 2, 2, 4), (cx + 1, 2, 4), (cx, 3, 1), (cx + 3, 2, 3), (cx - 4, 2, 1)))
        for k in range(3):                                                 # three sticks
            a = math.tau * k / 3 + math.pi / 6
            _rod(s, (cx + 11.0 * math.cos(a), 1.0, 11.0 * math.sin(a)), (cx - 1.6 * math.cos(a), 36.0, -1.6 * math.sin(a)), 1.0, ("wood", "wood_l", "wood_d")[k])
        s.box(cx - 2, 31, -2, cx + 1, 33, 1, "rope")
        s.box(cx, 20, 0, cx, 31, 0, "iron")
        _turned(s, cx, 0, [(6, 3.4), (8, 5.4), (11, 6.0), (13, 5.4), (14, 5.0), (15, 6.0)], lambda a, y, b, d, r: "soot_l" if y == 15 or hash3(int(math.atan2(b, a) * 3 + 9), y // 3, 0, 2) % 4 == 0 else "soot")
        for (a, b, d) in disc_cells(4.4):
            s.put(cx + a, 15, b, None)
            s.put(cx + a, 14, b, "soup")
        for x in range(-6, 6):                                             # the handle and the rag on it
            y = 15 + int(round(5.6 * math.sqrt(max(0.0, 1.0 - ((x + 0.5) / 6.0) ** 2))))
            s.box(cx + x, 15 if abs(x + 0.5) > 5 else y, 0, cx + x, y, 0, "iron")
        for x in range(-4, 3):
            y = 15 + int(round(5.6 * math.sqrt(max(0.0, 1.0 - ((x + 0.5) / 6.0) ** 2))))
            s.box(cx + x, y - 1, -1, cx + x, y + 1, 1, "blue_f" if sg < 0 else "wine_f")
        q = cx - 4
        s.box(q, 11, 1, q + 2, 20, 2, "blue_f" if sg < 0 else "wine_f")
        for y in range(9, 19):
            s.box(q - 1 + y // 14, y, 3 + (18 - y) // 3, q + 2 - (y < 11), y, 4 + (18 - y) // 3, ("blue_f" if (y // 3) % 2 else "blue_fd") if sg < 0 else ("wine_f" if (y // 3) % 2 else "wine_fd"))
    _few(s, stone_d="stone", char_l="char", ash="char", earth_d="earth", soot_l="soot", iron="soot", wood_d="wood")
    s.markers = {"use": (0, 0, 20)}
    return s


# ------------------------------------------------------------------ bees and beasts

def bee_skeps():
    """Five straw skeps in a row on a bench with a little roof over them, coiled and bulging, a dark door in each; round one a
    strip of black cloth is tied, for the bees must be told when somebody has died; flowers under the bench."""
    s = _pr()
    _floor(s, 26, 11, ("turf", "turf_d", "earth"), 3, 0, 1)
    for x in (-25, -1, 23):
        s.box(x, 0, -8, x + 1, 32, -7, "wood_d")
    for x in (-25, 23):
        s.box(x, 0, 5, x + 1, 29, 6, "wood_d")
        s.box(x, 9, -7, x + 1, 10, 6, "wood_d")
    s.box(-1, 0, 4, 0, 10, 5, "wood_d")
    for z in range(-7, 7):
        s.box(-26, 11, z, 25, 12, z, ("wood", "wood_l", "wood")[(z + 7) // 5])
    for k in range(5):
        cx = -21 + k * 10 + (1 if k > 2 else 0)
        h = (13, 14, 13, 12, 14)[k]
        for y in range(h):
            t = y / float(h)
            r = 4.9 * math.sqrt(max(0.05, 1.0 - max(0.0, (t - 0.25) / 0.78) ** 2.2)) - (0.5 if y == 0 else 0.0) + (0.25 if y % 2 else 0.0)
            for (a, b, d) in disc_cells(r):
                s.put(cx + a, 13 + y, -1 + b, "straw_d" if y % 2 == 0 else ("straw" if k % 2 else "thatch"))
        s.box(cx - 1, 13 + h, -2, cx, 13 + h, -1, "straw_d")
        s.box(cx - 1, 14, 2, cx, 15, 4, "dark")
        s.box(cx - 1, 13, 4, cx, 13, 5, "wood_l")
        if k == 3:                                                         # they have been told
            for (a, b, d) in disc_cells(5.6):
                if d > 4.0:
                    s.box(cx + a, 18, -1 + b, cx + a, 20, -1 + b, "black")
            s.box(cx + 1, 17, 4, cx + 2, 20, 5, "black")
            s.box(cx + 1, 13, 5, cx + 1, 17, 5, "black")
            s.box(cx + 3, 14, 4, cx + 3, 17, 5, "black")
    for z in range(-11, 10):                                               # the roof
        y = 34 - (z + 11) * 5 // 21
        for x in range(-27, 27):
            s.box(x, y, z, x, y + 1, z, "bark" if hash3((x + 27) // 5, 0, 0, 5) % 3 == 0 else ("wood_d" if (x + 27) // 5 % 2 else "wood"))
    s.box(-26, 28, 5, 25, 29, 6, "wood_d")
    s.box(-26, 32, -8, 25, 33, -7, "wood_d")
    for i, x in enumerate(range(-21, 22, 3)):                              # flowers below
        z = 1 + hash3(x, 0, 0, 4) % 8
        if abs(x) < 2 and z < 6:
            continue
        h = 3 + hash3(x, 1, 0, 4) % 5
        c = ("lavender", "flower", "white", "lavender", "pink")[i % 5]
        s.box(x, 1, z, x, h, z, "green_d")
        s.box(x - 1, 1, z, x + 1, 2, z, "green")
        s.box(x, 1, z - 1, x, 1, z + 1, "green")
        s.box(x - 1, h, z, x + 1, h, z, c)
        s.box(x, h, z - 1, x, h + 1, z + 1, c)
    _few(s, bark="wood_d", turf_d="turf")
    _hollow(s)
    s.markers = {"use": (0, 0, 16)}
    return s


def crow_board():
    """The crows' counter: a flat board on a post, chest-high, with what they have brought laid in a row on a dark cloth, a
    button, a ring, a nail, a bit of green glass, a coin; above it a bare perch bar, white with use, for whoever comes to trade."""
    s = _pr()
    _floor(s, 10, 9, ("earth", "earth_d", "stone_d"), 5)
    s.box(-2, 0, -4, 1, 18, -1, "wood_d")
    s.box(-5, 0, -7, 4, 1, 2, "stone_d")
    for sg in (-1, 1):
        for o in (0, 1):
            s.line((sg * 1.5, 9.5 + o, -2.5 + 0.0), (sg * 10.5, 18.5 + o, -2.5), "wood")
            s.line((sg * 1.5, 9.5 + o, -1.5), (sg * 10.5, 18.5 + o, -1.5), "wood")
    s.box(-19, 19, -8, 18, 20, 7, "wood")
    for z in range(-8, 8):
        s.box(-19, 20, z, 18, 20, z, ("wood_l", "wood", "raw_d", "wood")[(z + 8) // 4])
    s.box(-19, 21, -8, 18, 22, -8, "wood_d")
    s.box(-17, 21, -3, 16, 21, 5, "felt_d")
    s.box(-19, 19, 8, 18, 20, 8, "wood_d")
    y = 22
    for (a, b, d) in disc_cells(2.4):                                      # a button
        s.put(-13 + a, y, 1 + b, "blue_f")
    s.put(-14, y, 1, "dark")
    s.put(-13, y, 0, "dark")
    for (a, b, d) in disc_cells(2.4, 1.2):                                 # a ring
        s.put(-6 + a, y, 1 + b, "bronze_l")
    s.box(-6, y + 1, -1, -6, y + 1, -1, "green_g")
    s.box(-1, y, -2, 0, y, 3, "steel")                                     # a nail
    s.box(-2, y, -3, 1, y, -3, "steel")
    for (a, b) in ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (0, 2), (1, -1), (2, -1), (2, -2)):     # glass
        s.put(5 + a, y, 1 + b, "green_g")
    s.put(6, y + 1, 1, "green_g")
    for (a, b, d) in disc_cells(2.4):                                      # a coin
        s.put(13 + a, y, 1 + b, "silver")
    s.box(12, y, 0, 13, y, 1, "steel")
    for x in (-18, 16):                                                    # the perch
        s.box(x, 21, -7, x + 1, 34, -6, "wood_d")
    s.box(-20, 35, -7, 19, 36, -6, "raw_d")
    for x0, x1 in ((-9, -3), (1, 7), (11, 13)):
        s.box(x0, 36, -7, x1, 36, -6, "chalk")
    s.markers = {"use": (0, 0, 14), "beast": (0, 37, -6)}
    return s


def goat_steps():
    """The goat's pulpit: a round drum of field stone banded with timber, with broad steps winding up round it, a flat plank top
    at the height of a man's chin where the goat will stand and be listened to; hay dropped on the steps."""
    s = _pr()
    top = 25
    for y in range(0, top - 1):
        for (a, b, d) in disc_cells(12.3 if y < top - 3 else 12.0):
            ang = math.atan2(b + 0.5, a + 0.5)
            c = y // 4
            i = int((ang + math.pi) * 3.2 + 0.5 * (c % 2))
            m = "wood_d" if y in (11, 12) else ("stone_d" if y % 4 == 3 or hash3(i, c, 0, 6) % 4 == 0 else ("slab_d" if hash3(i, c, 0, 6) % 4 == 1 else "stone"))
            s.put(a, y, b, m)
    n = 6
    for k in range(n):                                                     # the steps, from the front left round by the right
        a0 = math.radians(150 - 48 * (k + 1))
        a1 = math.radians(150 - 48 * k)
        h = 4 * (k + 1)
        for (a, b, d) in disc_cells(19.0):
            if d <= 11.5:
                continue
            t = math.atan2(b + 0.5, a + 0.5)
            t = t if t <= math.radians(150) else t - math.tau
            if a0 <= t < a1:
                for y in range(0, h):
                    tread = y >= h - 1
                    m = ("raw_d" if k % 2 else "wood_l") if tread else ("stone_d" if y % 4 == 3 or hash3(k * 3 + int(t * 6), y // 4, 0, 4) % 3 == 0 else "stone")
                    if tread and d > 18.0:
                        m = "wood"
                    s.put(a, y, b, m)
    for (a, b, d) in disc_cells(12.9):                                     # the flat top
        s.put(a, top - 1, b, "wood_d" if d > 12.0 else ("raw_d", "wood_l", "raw")[hash3((b + 13) // 4, 0, 0, 7) % 3])
        s.put(a, top, b, "wood_d" if d > 12.0 else ("raw_d", "wood_l", "raw")[hash3((b + 13) // 4, 0, 0, 7) % 3])
    for (a, b, d) in disc_cells(19.0):                                     # hay
        if hash3(a // 3, 0, b // 2, 12) % 6 == 0 and 12.9 < d < 18.6:
            col = [y for y in range(0, 26) if (a, y, b) in s.cells]
            if col and hash3(a, 1, b, 3) % 3:
                s.put(a, max(col) + 1, b, "straw" if (a + b) % 3 else "straw_d")
    for (x, z) in ((-19, 6), (-18, 7), (-17, 6), (-18, 6), (-17, 7), (-18, 8), (-16, 8), (-17, 8), (-16, 9), (-17, 9)):
        s.box(x, 0, z, x, 1 if (x + z) % 2 else 0, z, "straw")
    _hollow(s)
    s.markers = {"use": (0, 0, 24), "beast": (0, top + 1, 0)}
    return s


def hog_chair():
    """The seat of the hog who is mayor: a low plank platform deep in straw, behind it a high carved chair-back like a judge's
    with the chain of office hung over it, in front of it a trough. The straw is left free for him."""
    s = _pr()
    for z in (-14, -2, 10):
        s.box(-20, 0, z, 19, 1, z + 2, "wood_d")
    for x in range(-21, 21):
        s.box(x, 2, -16, x, 3, 13, ("wood", "wood_l", "wood_d", "wood")[hash3((x + 21) // 5, 0, 0, 5) % 4])
    for x in range(-18, 18):                                               # flat straw
        for z in range(-11, 13):
            if abs(x + 0.5) < 16 and -10 <= z < 11 or hash3(x // 2, 0, z // 2, 3) % 3:
                s.put(x, 4, z, "straw" if hash3(x // 3, 0, z // 2, 8) % 3 else "straw_d")
    for sg in (-1, 1):                                                     # the back's posts
        x = 13 if sg > 0 else -16
        s.box(x, 4, -16, x + 2, 41, -13, "wood_d")
        s.box(x - 1, 42, -17, x + 3, 43, -12, "wood")
        s.blob((x + 1.5, 46.0, -14.5), (2.4, 2.6, 2.4), "bronze_l")
        ax = 18 if sg > 0 else -20                                         # low arms to the platform's edge
        s.box(ax, 4, -14, ax + 1, 12, -13, "wood_d")
        s.box(ax, 4, 1, ax + 1, 12, 2, "wood_d")
        s.box(ax, 13, -14, ax + 1, 14, 4, "wood")
        s.box(min(ax, x), 13, -15, max(ax + 1, x + 2), 14, -14, "wood")
    for x in range(-13, 13):                                               # panels
        t = abs(x + 0.5)
        s.box(x, 4, -15, x, 36, -14, "wood" if (x + 13) // 4 % 2 else "wood_l")
        arch = 37 + int(round(9.0 * math.sqrt(max(0.0, 1.0 - (t / 13.5) ** 2))))
        s.box(x, 35, -16, x, arch, -13, "wood_d")
        s.box(x, 37, -13, x, arch - 2, -13, "wood")
    for (a, b, d) in disc_cells(4.4):                                      # carved: a hog's head in a ring
        s.put(a, 41 + b, -12, "bronze_l" if d > 3.4 else "wood_l")
    s.box(-2, 39, -11, 1, 42, -11, "bronze")
    s.box(-1, 39, -10, 0, 40, -10, "bronze_l")
    s.put(-3, 43, -11, "bronze")
    s.put(2, 43, -11, "bronze")
    pts = []                                                               # the chain of office
    for i in range(25):
        t = i / 24.0
        x = lerp(-10.0, 10.0, t)
        pts.append((x, 34.5 - 13.0 * (1.0 - (x / 10.0) ** 2) ** 0.8, -12.5))
    _chain(s, pts, None, ("brass_l", "bronze_l"), 4, 1)
    s.box(-11, 34, -13, -10, 36, -12, "iron")
    s.box(9, 34, -13, 10, 36, -12, "iron")
    for (a, b, d) in disc_cells(3.4):
        s.put(a, 18 + b, -13, "brass_l")
        s.put(a, 18 + b, -12, "brass_l" if d > 2.2 else "wine")
    s.box(-13, 0, 14, 12, 1, 20, "stone_d")                                # the trough
    s.box(-13, 2, 14, 12, 6, 20, "wood_d")
    s.box(-13, 6, 14, 12, 6, 20, "wood")
    s.box(-11, 4, 15, 10, 6, 19, None)
    s.box(-11, 4, 15, 10, 4, 19, "soup")
    for (x, z) in ((-8, 16), (-3, 18), (3, 16), (7, 18)):
        s.box(x, 4, z, x + 1, 5, z + 1, "apple" if x % 2 else "turnip")
    _hollow(s)
    s.markers = {"use": (0, 0, 28), "beast": (0, 5, 0)}
    return s


def dog_stone():
    """The stone where the dog waits: a low broad slab, worn into a smooth pale hollow the shape of a lying dog; his master's old
    coat folded at its end, a bowl of water before it that somebody fills every morning."""
    s = _pr()
    _floor(s, 24, 16, ("earth", "earth_d", "slab_d"), 4, 2, 1)
    for x in range(-19, 20):
        for z in range(-12, 11):
            d = (abs(x + 0.0) / 19.5) ** 3.2 + (abs(z + 0.8) / 11.8) ** 3.2 + (hash3(x // 4, 0, z // 4, 7) % 3) * 0.05
            if d > 1.0:
                continue
            h = 6 if d < 0.8 else 5
            q = math.hypot((x + 3.0) / 12.4, (z + 0.6) / 8.6)
            if q < 1.0:
                h = 4 if q < 0.93 else 5
            for y in range(0, h + 1):
                m = "slab_d" if hash3((x + 20) // 6, y // 3, (z + 20) // 6, 5) % 3 == 0 else "slab"
                if y < 2:
                    m = "stone_d"
                if y == h and q < 1.12:
                    m = "worn" if q < 0.93 else "marble"
                s.put(x, y, z, m)
    for (x0, y, x1, z0, z1, m) in ((10, 7, 17, -8, 5, "coat_d"), (10, 8, 17, -8, 5, "coat"), (11, 9, 17, -7, 4, "coat_d"), (11, 10, 16, -7, 4, "coat")):
        s.box(x0, y, z0, x1, y, z1, m)
    s.box(9, 6, -5, 10, 8, -2, "coat")                                     # a sleeve let down
    s.box(8, 5, -5, 9, 6, -2, "coat_d")
    for z in (-4, 0):
        s.put(13, 11, z, "brass")
    s.box(11, 11, 2, 16, 11, 4, "coat_d")
    _turned(s, -14, 13, [(0, 3.4), (2, 4.6), (4, 5.0)], lambda a, y, b, d, r: "clay_d" if y == 4 or (a + 20) // 4 % 3 == 0 else "clay")
    for (a, b, d) in disc_cells(3.9):
        s.put(-14 + a, 4, 13 + b, None)
        s.put(-14 + a, 3, 13 + b, "water")
    for (x, z) in ((18, 8), (-20, -8), (20, -5)):                          # grass grows where nobody lies
        s.box(x, 0, z, x + 1, 2, z, "turf")
        s.box(x, 0, z + 1, x, 1, z + 1, "turf_d")
    s.markers = {"use": (0, 0, 20), "beast": (-3, 5, 0)}
    return s


def cock_post():
    """The cockerel's post: tall, with a crossbar at a man's height and a small roof of thatch over it, bar and post scratched
    pale by his spurs; lower down a slate where somebody keeps the count, in fives."""
    s = _pr()
    for (a, b, d) in disc_cells(9.0):
        s.put(a, 0, b, "stone_d" if d > 7 or hash3(a // 3, 0, b // 3, 4) % 3 == 0 else "stone")
    s.box(-5, 1, -7, 4, 3, 2, "stone")
    s.box(-5, 1, -7, 4, 1, 2, "stone_d")
    s.box(-2, 1, -4, 1, 47, -1, "wood")
    s.box(-2, 1, -4, -2, 47, -1, "wood_d")
    s.box(-15, 28, 0, 14, 29, 2, "wood_l")                                 # the bar: its top at 1.9 m
    s.box(-15, 30, 0, 14, 30, 2, "raw_d")
    s.box(-16, 28, 0, -16, 30, 2, "ring")
    s.box(15, 28, 0, 15, 30, 2, "ring")
    s.box(-3, 27, 0, 2, 27, 1, "iron")
    s.box(-3, 27, -5, 2, 28, 0, "iron")
    for sg in (-1, 1):
        for o in (0, 1):
            s.line((sg * 2.5, 18.5 + o, -1.5), (sg * 10.5, 27.5 + o, 1.5), "wood_d")
            s.line((sg * 2.5, 18.5 + o, -2.5), (sg * 10.5, 27.5 + o, 0.5), "wood_d")
    for x in (-11, -9, -6, -4, 1, 3, 6, 9):                                # scratches
        s.box(x, 29, 2, x, 30, 2, "polish")
        s.box(x, 30, 1, x, 30, 2, "polish")
    for (x, y) in ((-1, 34), (0, 36), (-1, 38), (0, 32)):
        s.box(x, y, -1, x, y + 1, -1, "polish")
    for sg in (-1, 1):                                                     # the roof
        s.line((sg * 1.5, 40.5, -2.5), (sg * 10.5, 47.5, -2.5), "wood_d")
        s.line((sg * 1.5, 41.5, -2.5), (sg * 10.5, 48.5, -2.5), "wood_d")
    for k in range(9):
        w = 17 - 2 * k
        for x in range(-w, w):
            for z in range(-11 + (k // 3), 9 - (k // 3)):
                if k == 0 and hash3(x, 0, z, 6) % 3 == 0 and (x in (-w, w - 1) or z in (-11, 8)):
                    continue
                if w - 5 > abs(x + 0.5) and k < 8 and -10 < z < 7 and k > 0:
                    continue
                s.put(x, 47 + k, z, "thatch_d" if hash3(x // 2, k // 2, z // 2, 5) % 3 == 0 else "thatch")
    s.box(-2, 56, -10, 1, 56, 7, "straw_d")
    s.box(-8, 9, -1, 7, 22, 0, "wood_d")                                   # the slate
    s.box(-7, 10, 1, 6, 21, 1, "slate_d")
    for y, more in ((18, 2), (14, 2), (10, 1)):                            # in fives, and the week that is not over
        for k in range(4 + more):
            x = -6 + 2 * k + (k > 3)
            s.box(x, y + (y == 10), 1, x, y + 2 + (y == 10), 1, "chalk")
        for x in range(-6, 1):
            s.put(x, y + (y == 10) + (x + 6) // 3, 1, "chalk")
    s.markers = {"use": (0, 0, 14), "beast": (0, 31, 1)}
    return s


MODELS = (long_plank, ringing_stone, link_chain, red_lines, hand_stone, smoke_rack, long_loaf, grey_wheel, old_kettle, plum_still,
          cracked_bell, names_table, wall_shot, one_hand_clock, key_saint, boots_saint, thief_saint, split_bench, moved_stone, two_pots,
          bee_skeps, crow_board, goat_steps, hog_chair, dog_stone, cock_post)


def build():
    return {f.__name__: _one_piece(f()) for f in MODELS}


SHEETS = [
    ("pr_biggest", "Prides: the long plank, the ringing stone, the chain of links", ["long_plank", "ringing_stone", "link_chain"]),
    ("pr_red", "Prides: the red lines, the hand stone, the smoke rack", ["red_lines", "hand_stone", "smoke_rack"]),
    ("pr_table", "Prides: the long loaf, the grey wheel, the old kettle, the plum still", ["long_loaf", "grey_wheel", "old_kettle", "plum_still"]),
    ("pr_past", "Prides: the cracked bell, the table of names, the shot in the wall, the clock with one hand", ["cracked_bell", "names_table", "wall_shot", "one_hand_clock"]),
    ("pr_saints", "Prides: the saints of keys, of boots, of thieves", ["key_saint", "boots_saint", "thief_saint"]),
    ("pr_quarrel", "Prides: the split bench, the moved post, the two pots", ["split_bench", "moved_stone", "two_pots"]),
    ("pr_beasts", "Prides: skeps, the crows' board, the goat's steps", ["bee_skeps", "crow_board", "goat_steps"]),
    ("pr_office", "Prides: the hog's chair, the dog's stone, the cockerel's post", ["hog_chair", "dog_stone", "cock_post"]),
]
