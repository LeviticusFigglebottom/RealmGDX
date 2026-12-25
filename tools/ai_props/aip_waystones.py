"""The valley's five waystones as standing stones (docs/slice/polish-r4/README.md), 1 voxel = 1/16 m.

Q5 (VERTICAL_SLICE_PLAN): no kiosk poles; each waystone's mechanic (ValleyPillarHub: notice, codex pages, the
interaction card) is re-hosted on a grounded voxel prop. A waystone is a rough-dressed standing stone a little taller
than a person, in the manner of the reference's stone circle (region_structures.gd `_stones`: a tapering slab, moss
at the foot and on the crown, painterly stone tones), with a waymark cut into its road face and the cut picked out in
old, weathered paint: the guild's anvil, the cathedral's arch, the wayfarers' compass star, the assize scales, the
physick's cup. A cut line runs over the mark (J3, a deliberate course). Packing stones hold its foot; the
turf in front of it is trodden bare; something has been left at its foot by the last person to stop (whimsy 2).

Every model stands on y = 0 with its origin on the ground under the middle, its road face toward +z, and a `use`
marker on the ground in front of the face. One model per waystone, drawn as ONE merged mesh (AiVoxelModels.merged)."""
import math

from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = {
    # The reference's overworld stone group (voxel_palette.gd `stone`), one darker for the foot and the cuts.
    "stone": ("#6c6860", "STONE"), "stone_a": ("#75706a", "STONE"), "stone_l": ("#807870", "STONE"),
    "stone_d": ("#5c5854", "STONE"), "cut": ("#3b3834", "STONE"),
    "moss": ("#4a6a28", "LEAF"), "moss_d": ("#3c5a22", "LEAF"), "lichen": ("#8e9078", "STONE"),
    "earth": ("#6a5638", "SOIL"), "earth_d": ("#57462d", "SOIL"), "turf": ("#55683a", "LEAF"),
    # Weathered paint in the cut, one per waystone (chroma kept low: old paint, not toy-bright).
    "ochre": ("#a27a40", "MATTE"), "woad": ("#4f6a86", "MATTE"), "verdigris": ("#4a7a70", "MATTE"),
    "madder": ("#87403a", "MATTE"), "sage": ("#78965e", "MATTE"),
    # Things left at the foot.
    "iron": ("#3a3c40", "METAL"), "wax": ("#d6caa8", "MATTE"), "wick": ("#2a1c10", "WOOD"), "rope": ("#a8946a", "CLOTH"),
    "brass": ("#8f7440", "METAL"), "stem": ("#52653a", "LEAF"), "petal": ("#b59a4e", "LEAF"), "petal_b": ("#8a7aa0", "LEAF"),
}

# Waymarks, 5 wide x 5 tall, top row first; '#' is cut and painted.
MARKS = {
    "anvil": ["#####", ".###.", "..#..", ".###.", "#####"],
    "arch": ["..#..", ".#.#.", "#...#", "#...#", "#...#"],
    "star": ["#.#.#", ".###.", "#####", ".###.", "#.#.#"],
    "scales": ["..#..", "#####", "#.#.#", "#.#.#", "#####"],
    "cup": ["#...#", "#...#", ".###.", "..#..", ".###."],
}

# id -> height (voxels), lean (voxels across at the crown), mark, paint, what lies at the foot, salt.
WAYSTONES = {
    "waystone_guild": (32, 1, "anvil", "ochre", "horseshoe", 11),
    "waystone_cathedral": (35, -1, "arch", "woad", "candle", 23),
    "waystone_wayfarer": (30, 2, "star", "verdigris", "rope", 37),
    "waystone_assize": (33, -2, "scales", "madder", "coins", 41),
    "waystone_physick": (29, 1, "cup", "sage", "posy", 53),
}

HALF_W = 5.6          # half width across at the foot (a broad slab: the reference's is 9 across, 5 deep)
HALF_D = 3.3          # half depth at the foot
USE_Z = 10            # the use marker: on the ground in front of the road face


def _body(s, h, lean, salt):
    """The slab: a rounded section that tapers and leans as it rises, with a weathered, uneven crown."""
    for y in range(h):
        t = y / float(h - 1)
        hw = HALF_W * (1.0 - 0.36 * t)
        hd = HALF_D * (1.0 - 0.18 * t)
        cx = lean * t * t
        crown = h - 1 - (hash3(0, 1, 0, salt) % 2)
        for x in range(-8, 9):
            for z in range(-5, 6):
                nx = (x + 0.5 - cx) / hw
                nz = (z + 0.5) / hd
                if abs(nx) ** 3 + abs(nz) ** 3 > 1.0:
                    continue
                # The crown: shoulders knocked off, higher on one side (the stone was never dressed square).
                top = crown - int(round(abs(nx) * 3.0 + (nx * 1.5 if salt % 2 else -nx * 1.5)))
                if y > top:
                    continue
                s.put(x, y, z, "stone")


def _tones(s, h, salt):
    """Painterly stone (ppick, scale 3): broad patches of the four tones, darker toward the foot, never pepper."""
    for (x, y, z), m in list(s.cells.items()):
        if m != "stone":
            continue
        p = hash3(x // 3, y // 3, z // 3, salt) % 100
        tone = "stone"
        if p < 22:
            tone = "stone_a"
        elif p < 34:
            tone = "stone_l"
        elif p < 46 or (y < 4 and p < 70):
            tone = "stone_d"
        # J1: darker jitter only, at most about one voxel in ten.
        if hash3(x, y, z, salt + 5) % 100 < 7:
            tone = "stone_d"
        s.cells[(x, y, z)] = tone


def _moss(s, h, salt):
    """Moss rising from the foot and thicker on the back (the shaded side), a cap on the crown, lichen up high."""
    for (x, y, z), m in list(s.cells.items()):
        if not m.startswith("stone"):
            continue
        outside = any((x + dx, y + dy, z + dz) not in s.cells for (dx, dy, dz) in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0)))
        if not outside:
            continue
        n = hash3(x // 2, y // 2, z // 2, salt + 9) % 100
        rise = 3 + (6 if z < 0 else 0)          # the back holds the damp
        if y < rise and n * 0.08 + y * 1.1 < rise:
            s.cells[(x, y, z)] = "moss" if n % 3 else "moss_d"
        elif (x, y + 1, z) not in s.cells and y > h - 5 and n < 55:
            s.cells[(x, y, z)] = "moss"
        elif y > h * 0.45 and n < 9 and z >= 0:
            s.cells[(x, y, z)] = "lichen"


def _face_cell(s, x, y):
    """The outermost cell of the road face (+z) at column x, row y."""
    return s.skin(x, y, 0, (0, 0, 1))


def _cut(s, x, y, paint):
    """Cuts one voxel into the road face; the floor of the cut takes the paint (or the dark of the cut)."""
    c = _face_cell(s, x, y)
    if c is None:
        return
    inner = (c[0], c[1], c[2] - 1)
    if inner not in s.cells:
        return
    s.put(c[0], c[1], c[2], None)
    s.cells[inner] = paint


def _waymark(s, h, lean, mark, paint):
    """The waymark at about two thirds of the height, and a cut line over it."""
    y_top = int(round(h * 0.70))
    rows = MARKS[mark]
    for r, row in enumerate(rows):
        y = y_top - r
        cx = int(round(lean * (y / float(h - 1)) ** 2))
        for i, ch in enumerate(row):
            if ch == "#":
                _cut(s, cx - 2 + i, y, paint)
    yb = y_top + 3
    cxb = int(round(lean * (yb / float(h - 1)) ** 2))
    for x in range(cxb - 3, cxb + 4):
        _cut(s, x, yb, "cut")


def _foot(s, salt):
    """Trodden earth in front, turf round about, and packing stones at the foot."""
    for (a, b, d) in disc_cells(8.5):
        if d > 7.0 and hash3(a // 2, 0, b // 2, salt) % 100 < 50:
            continue
        front = b >= 2 and abs(a) <= 4 + (b - 2) // 2
        n = hash3(a // 3, 2, b // 3, salt) % 100
        s.put(a, 0, b, ("earth" if n < 60 else "earth_d") if front else ("turf" if n < 75 else "earth_d"))
    for k in range(5):
        ang = math.radians(25 + k * 72 + hash3(k, 3, 0, salt) % 20)
        px = int(round(math.cos(ang) * 6.0))
        pz = int(round(math.sin(ang) * 3.9))
        if pz >= 3 and abs(px) <= 2:
            continue                                                    # keep the face clear
        s.blob((px + 0.5, 1.0, pz + 0.5), (1.6, 1.4, 1.3), "stone_d")
        s.put(px, 1, pz, "stone_d")


def _offering(s, what):
    """What the last traveller left at the foot of the stone, on the trodden earth before its face."""
    x0, z0 = 3, 5
    if what == "horseshoe":                                             # a cast shoe, propped for luck
        for (dx, dz) in ((0, 0), (0, 1), (1, 2), (2, 2), (3, 2), (4, 1), (4, 0)):
            s.put(x0 + dx - 1, 1, z0 + dz, "iron")
    elif what == "candle":                                              # a stub burnt down, never lit at day
        s.box(x0, 1, z0, x0, 3, z0, "wax")
        s.put(x0 + 1, 1, z0, "wax")
        s.put(x0, 4, z0, "wick")
    elif what == "rope":                                                # a coil of cord left for the next carter
        for (a, b, d) in disc_cells(2.2, 1.0):
            s.put(x0 + a, 1, z0 + 1 + b, "rope")
    elif what == "coins":                                               # tithe pennies, stacked on a flat stone
        s.box(x0 - 1, 1, z0, x0 + 1, 1, z0 + 1, "stone_d")
        s.put(x0, 2, z0, "brass")
        s.put(x0, 3, z0, "brass")
        s.put(x0 + 1, 2, z0 + 1, "brass")
    elif what == "posy":                                                # a posy of wildflowers, tied, wilting
        for k, (dx, dz) in enumerate(((0, 0), (1, 0), (0, 1))):
            s.put(x0 + dx, 1, z0 + dz, "stem")
        s.put(x0 + 2, 1, z0, "petal")
        s.put(x0 + 2, 1, z0 + 1, "petal_b")
        s.put(x0 + 1, 2, z0 + 1, "petal")


def waystone(name):
    h, lean, mark, paint, left, salt = WAYSTONES[name]
    s = Sculpt(PAL)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    _foot(s, salt)
    _body(s, h, lean, salt)
    _tones(s, h, salt)
    _moss(s, h, salt)
    _waymark(s, h, lean, mark, paint)
    _offering(s, left)
    s.drop_crumbs()
    s.markers["use"] = (0, 0, USE_Z)
    return s


def build():
    return {name: waystone(name) for name in sorted(WAYSTONES)}


ASSEMBLIES = {}

# Each waystone is placed whole: one model, one merged mesh (valley_waystone_stones.gd, through the `placed` table).
PLACED = {name: [(name, (0, 0, 0), 0)] for name in sorted(WAYSTONES)}
