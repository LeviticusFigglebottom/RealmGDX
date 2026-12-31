"""Grounded props for the valley's re-hosted mechanics (docs/slice/props/README.md), 1 voxel = 1/16 m.

Activity stations (sparring ring, guild strongbox, war-council map table, hunter's trailhead), wilderness sites
(herbalist glade, hunter's blind), the road patrol's gear (checkpoint barrier, lantern pole, banner), the wandering
minstrel's things (lute case, hat; the stool is `stool`), and two caravan looks: a raided cart (stripped, scorched,
one wheel broken off, crates spilled) and the carter's pennant an escorted cart flies.

Every model stands on y = 0 with its origin on the ground under the middle and its front toward +z, built from
the same board, post and blob moves as aip_things.py (STYLE_RULES J2/J4: each board its own tone, one dark seam).
Larger pieces are kind "station"; the game draws each placed prop as ONE merged mesh (AiVoxelModels.merged)."""
import math

from aip_sculpt import Sculpt, hash3
from aip_things import PAL as THINGS_PAL, TONES, boards, disc_cells, wheel, _barrel_at, _sack

PAL = dict(THINGS_PAL)
PAL.update({
    "sand": ("#a3916c", "SOIL"), "sand_d": ("#8c7b58", "SOIL"), "mud": ("#5a4632", "SOIL"), "mud_d": ("#463626", "SOIL"),
    "char": ("#241c16", "WOOD"), "char_l": ("#3b2f25", "WOOD"), "ash": ("#5d5852", "SOIL"), "ash_d": ("#46423d", "SOIL"),
    "stone": ("#7a776f", "STONE"), "stone_d": ("#5f5c55", "STONE"), "moss": ("#56663b", "LEAF"),
    "brass": ("#8f7440", "METAL"), "bone": ("#c8bc9e", "MATTE"), "ink": ("#3a3026", "CLOTH"),
    "map": ("#c2b08a", "CLOTH"), "map_d": ("#a8946c", "CLOTH"), "wax": ("#d6caa8", "MATTE"),
    "watch": ("#34464f", "CLOTH"), "watch_d": ("#2a3a42", "CLOTH"), "gold": ("#9a7d3c", "CLOTH"),
    "wine": ("#5c2a2c", "CLOTH"), "wine_d": ("#4a2124", "CLOTH"),
    "herb": ("#5e7440", "LEAF"), "herb_d": ("#47592f", "LEAF"), "sage": ("#7f8b67", "LEAF"),
    "lavender": ("#6e6382", "LEAF"), "flower": ("#b59a4e", "LEAF"), "dried": ("#7d7246", "LEAF"),
    "brush": ("#4c5a33", "LEAF"), "brush_d": ("#3c4729", "LEAF"), "twig": ("#5a4630", "WOOD"),
    "feather": ("#7c6f5a", "CLOTH"), "felt": ("#4a3f35", "CLOTH"), "felt_d": ("#3a3129", "CLOTH"),
    "lute": ("#9a6f3c", "WOOD"), "lute_d": ("#6e4c27", "WOOD"), "lining": ("#5c2a2c", "CLOTH"),
    "red_s": ("#8a6a52", "CLOTH"),
    "clay": ("#8f5f43", "MATTE"), "clay_d": ("#754b35", "MATTE"), "slip": ("#b39a6c", "MATTE"),
})


def _station(kind="station", stance="ground", cx=0.0):
    s = Sculpt(PAL, cx)
    s.meta["kind"] = kind
    s.meta["stance"] = stance
    return s


def post(s, x, z, h, mat="wood_d", w=2, y0=0):
    """A squared post w x w voxels, its corner at (x, z), from y0 to y0 + h - 1."""
    s.box(x, y0, z, x + w - 1, y0 + h - 1, z + w - 1, mat)


def sag_rope(s, a, b, sag, mat="rope"):
    """A rope from a to b (voxel centres) hanging `sag` voxels at the middle, face-connected."""
    n = max(2, int(max(abs(b[0] - a[0]), abs(b[2] - a[2])) / 2))
    pts = []
    for i in range(n + 1):
        t = i / float(n)
        pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - sag * 4.0 * t * (1.0 - t), a[2] + (b[2] - a[2]) * t))
    s.polyline(pts, mat)


def ground_patch(s, r, mats, salt, r_in=0.0, ragged=0.0):
    """A one-voxel ground layer (y = 0) of radius r: trodden sand, mud, ash. Ragged rim by hash."""
    for (a, b, d) in disc_cells(r, r_in):
        if ragged and d > r - ragged and hash3(a // 2, 0, b // 2, salt) % 100 < 55:
            continue
        s.put(a, 0, b, mats[hash3(a // 3, 1, b // 3, salt) % len(mats)])


# ------------------------------------------------------------------ activity stations

def sparring_ring():
    """Captain's tilting pell and drill ring: a trodden sand ring 4 m across inside eight low posts and a sagging
    rope, open at the front (+z); a straw-bound pell scarred by practice at the back, a waster left on the sand,
    a water pail by the gate post. Use point: the pell (0, 0, -18)."""
    s = _station()
    R = 31
    ground_patch(s, R - 1, ("sand", "sand", "sand_d"), 3, ragged=2.0)
    for (a, b, d) in disc_cells(9.0):                                   # the pell's worn circle: darker, deeper sand
        s.put(a, 0, b - 18, "sand_d")
    posts = []
    for k in range(9):
        ang = math.radians(90 + 20 + k * (320.0 / 8.0))                 # 320 degrees: the gap faces +z
        x = int(round(math.cos(ang) * R))
        z = int(round(math.sin(ang) * R))
        posts.append((x, z))
        s.box(x - 1, 0, z - 1, x, 13, z, "wood_d" if k % 2 else "wood")
        s.box(x - 1, 14, z - 1, x, 14, z, "wood_l")                     # cut top
    for i in range(len(posts) - 1):
        (x0, z0), (x1, z1) = posts[i], posts[i + 1]
        sag_rope(s, (x0 - 0.5, 11.5, z0 - 0.5), (x1 - 0.5, 11.5, z1 - 0.5), 2.0)
    for (x, z) in (posts[0], posts[-1]):                                # gate posts are taller, with a lantern hook
        s.box(x - 1, 14, z - 1, x, 19, z, "wood")
        s.put(x - 1, 19, z, "iron")
    # The pell: a 4 x 4 oak post bound with straw and rope, scarred with cuts, in a foot of stones.
    s.box(-2, 0, -20, 1, 26, -17, "wood")
    for y in range(1, 27):
        for (x, z) in ((-2, -20), (1, -20), (-2, -17), (1, -17)):
            s.put(x, y, z, "wood_d")
    s.box(-3, 10, -21, 2, 15, -16, "straw")
    s.box(-3, 12, -21, 2, 12, -16, "rope")
    s.box(-3, 18, -21, 2, 20, -16, "straw_d")
    s.box(-3, 19, -21, 2, 19, -16, "rope")
    for (y, x) in ((7, -1), (8, 0), (22, 0), (23, -1), (16, 1)):
        s.put(x, y, -16, "wood_l")                                      # fresh cuts on the face
    s.box(-2, 27, -20, 1, 27, -17, "wood_l")
    for (x, z) in ((-4, -21), (3, -18), (-3, -15), (2, -22), (0, -15)):
        s.box(x, 0, z, x + 1, 1, z + 1, "stone" if (x + z) % 2 else "stone_d")
    # A waster dropped on the sand, a pail by the gate.
    s.box(6, 1, 4, 6, 1, 18, "wood_l")
    s.box(4, 1, 6, 8, 1, 6, "wood_d")
    s.box(6, 1, 2, 6, 1, 5, "leather")
    gx, gz = posts[-1]
    s.rounded(gx + 1, 1, gz - 6, gx + 5, 5, gz - 2, "wood", 1)
    s.box(gx + 2, 5, gz - 5, gx + 4, 5, gz - 3, "foam")
    s.box(gx + 1, 2, gz - 6, gx + 5, 2, gz - 2, "iron")
    s.box(gx + 2, 5, gz - 5, gx + 4, 5, gz - 3, None)
    s.box(gx + 2, 4, gz - 5, gx + 4, 4, gz - 3, "foam")
    s.drop_crumbs()
    s.markers = {"use": (0, 0, -18)}
    return s


def guild_strongbox():
    """A guild practice strongbox and tripwire frame: an iron-banded oak chest on two sleepers with a brass lock
    plate, a tripwire strung low across its front between two stakes with a small bell, and a loaded practice
    crossbow clamped to a block, aimed at the wire. Use point: the chest front (0, 0, 6)."""
    s = _station()
    s.box(-10, 0, -6, 9, 1, -5, "wood_d")                               # sleepers
    s.box(-10, 0, 3, 9, 1, 4, "wood_d")
    boards(s, -9, 2, -7, 8, 10, 5, 1, 3, 4, seams=True)                 # the chest, board by board
    s.box(-8, 3, -6, 7, 10, 4, "wood")
    boards(s, -9, 11, -7, 8, 13, 5, 2, 3, 7)                            # lid
    for x in (-8, -3, 2, 7):                                            # iron bands over lid and sides
        s.box(x, 2, -7, x, 13, -7, "iron")
        s.box(x, 2, 5, x, 13, 5, "iron")
        s.box(x, 13, -7, x, 13, 5, "iron")
    for (x, z) in ((-9, -7), (8, -7), (-9, 5), (8, 5)):                 # corner plates
        s.box(x, 2, z, x, 13, z, "iron_d")
    s.box(-2, 7, 6, 1, 11, 6, "brass")                                  # lock plate, keyhole
    s.put(0, 9, 6, "seam")
    s.box(-1, 5, 6, 0, 6, 6, "iron_d")                                  # hasp
    s.box(-10, 8, -2, -10, 9, 0, "iron_d")                              # handles
    s.box(9, 8, -2, 9, 9, 0, "iron_d")
    # Tripwire: two stakes, a thread at shin height, a bell.
    for x in (-14, 13):
        s.box(x, 0, 11, x, 7, 11, "wood_l")
        s.put(x, 8, 11, "wood_d")
    s.box(-14, 0, 5, 13, 0, 13, "mud")                                  # the trodden strip under the wire
    s.box(-13, 4, 11, 12, 4, 11, "rope")
    s.box(4, 2, 11, 5, 3, 11, "brass")
    s.put(4, 1, 11, "brass")
    s.box(-14, 0, 9, -14, 0, 10, "mud_d")
    # The crossbow on its block, off to the side, aimed along the wire.
    s.box(17, 0, 9, 21, 5, 13, "wood_d")
    s.box(13, 0, 10, 16, 0, 12, "mud")
    s.box(18, 6, 8, 20, 6, 14, "wood_l")                                # stock
    s.box(16, 6, 11, 22, 6, 11, "iron")                                 # prod
    s.box(16, 7, 11, 16, 7, 11, "iron_d")
    s.box(22, 7, 11, 22, 7, 11, "iron_d")
    s.box(19, 7, 8, 19, 7, 13, "wood")                                  # bolt
    s.put(19, 7, 14, "steel")
    s.box(14, 0, 11, 16, 0, 11, "mud_d")
    s.markers = {"use": (0, 0, 8)}
    return s


def war_council_table():
    """The sworn retinue's banner and map table: a trestle table with a pinned map, painted marker pegs, a candle
    stub and a dagger holding a corner down; behind it a banner on a crossbar pole in the retinue's wine and gold.
    Use point: the table front (0, 0, 10)."""
    s = _station()
    boards(s, -16, 13, -8, 15, 13, 7, 2, 4, 6)                          # top
    s.box(-16, 13, -1, 15, 13, -1, "seam")
    for x in (-13, 12):                                                 # A-frame trestles
        for z in (-7, 6):
            s.line((x + 0.5, 0.5, z + 0.5), (x + 0.5, 12.5, (-1 if z < 0 else 0) + 0.5), "wood")
        s.box(x, 0, -7, x, 0, -6, "wood")
        s.box(x, 0, 5, x, 0, 6, "wood")
        s.box(x, 5, -4, x, 5, 3, "wood_d")
        s.box(x, 12, -7, x, 12, 6, "wood_d")
    s.box(-14, 5, -1, 13, 5, 0, "wood_l")                               # stretcher
    # The map: parchment pinned flat, ink roads and a river, wax seal, marker pegs, a dagger on the corner.
    s.box(-12, 14, -6, 11, 14, 5, "map")
    s.patches("map", "map_d", 25, 3, 11)
    for (x, z) in ((-10, 3), (-8, 2), (-6, 1), (-4, 1), (-2, 0), (0, -1), (2, -1), (4, -2), (6, -3), (8, -3), (10, -4)):
        s.put(x, 14, z, "ink")
    for (x, z) in ((-3, -5), (-3, -4), (-2, -3), (-2, -2), (-1, -1), (-1, 0), (0, 1), (0, 2), (1, 3), (1, 4)):
        s.put(x, 14, z, "watch")
    s.put(3, 14, 3, "wine")
    for (x, z, m) in ((-7, -2, "wine"), (-6, 3, "wine"), (5, 1, "gold"), (7, -4, "watch"), (-1, -3, "gold")):
        s.box(x, 15, z, x, 16, z, m)                                    # marker pegs
    s.box(10, 15, 3, 10, 17, 3, "foam")                                 # candle stub, a drip
    s.put(10, 15, 4, "foam")
    s.box(-12, 15, 4, -7, 15, 4, "steel")                               # dagger
    s.box(-6, 15, 3, -6, 15, 5, "brass")
    s.box(-5, 15, 4, -4, 15, 4, "leather")
    # The banner: a pole in a stone-weighted foot behind the table, a crossbar, the cloth with a gold chevron.
    s.box(-1, 0, -10, 0, 47, -9, "wood_d")                              # lashed to the table's back edge
    s.box(-2, 12, -9, 1, 12, -9, "leather")
    for (x, z) in ((-3, -10), (1, -10), (-2, -12), (0, -12), (1, -8)):
        s.box(x, 0, z, x + 1, 1 if (x + z) % 2 else 0, z + 1, "stone")
    s.box(-11, 44, -10, 10, 44, -10, "wood")
    s.box(-11, 45, -10, -11, 45, -10, "brass")
    s.box(10, 45, -10, 10, 45, -10, "brass")
    for x in range(-10, 10):
        drop = 20 if abs(x + 0.5) < 3 else (19 if abs(x + 0.5) < 6 else 18)
        for y in range(44 - drop, 44):
            m = "wine" if (x + y) % 7 else "wine_d"
            band = 43 - y
            if abs(abs(x + 0.5) - (band - 6) * 0.9) < 1.0 and 6 <= band <= 15:
                m = "gold"
            s.put(x, y, -11, m)
    s.box(-10, 43, -11, 9, 43, -11, "gold")
    s.markers = {"use": (0, 0, 10)}
    return s


def hunters_trailhead():
    """A woodland hunter's spoor post: an oak post crowned with a stag's antlers, two trail boards with painted
    tips, a tally board of notches, a leather pouch and a hank of cord on a peg; at its foot a ring of stones and
    a patch of churned mud with hoof slots. Use point: the mud patch (0, 0, 6)."""
    s = _station()
    s.box(-1, 0, -1, 1, 37, 1, "wood")
    for y in range(0, 38):
        s.put(-1, y, -1, "wood_d")
    s.box(-1, 38, -1, 1, 38, 1, "wood_d")
    # Antlers: a skull plate and two beams with tines.
    s.box(-1, 39, 0, 1, 40, 1, "bone")
    for side in (-1, 1):
        pts = [(side * 1.5, 40.5, 0.5), (side * 4.5, 43.5, 0.5), (side * 6.5, 47.5, -0.5), (side * 6.5, 51.5, -1.5)]
        s.polyline(pts, "bone")
        s.line((side * 4.5, 43.5, 0.5), (side * 3.5, 46.5, 1.5), "bone")
        s.line((side * 6.5, 47.5, -0.5), (side * 8.5, 49.5, -0.5), "bone")
    # Trail boards: one pointing left into the wood, one right, painted tips.
    boards(s, -12, 30, 2, -1, 32, 2, 1, 3, 3)
    s.box(-13, 31, 2, -13, 31, 2, "wood")
    s.box(-12, 30, 2, -11, 32, 2, "red")
    boards(s, 0, 25, 2, 11, 27, 2, 1, 3, 5)
    s.box(12, 26, 2, 12, 26, 2, "wood")
    s.box(10, 25, 2, 11, 27, 2, "green_d")
    # Tally board with notches, a peg with a pouch and cord.
    s.box(-3, 14, 2, 3, 22, 2, "wood_l")
    for y in (15, 17, 19, 21):
        for x in range(-2, 3):
            if (x + y) % 2 == 0:
                s.put(x, y, 2, "seam")
    s.box(0, 11, 2, 0, 11, 4, "wood_d")
    s.box(-1, 7, 4, 1, 10, 5, "leather")
    s.box(-2, 8, 2, -1, 11, 2, "rope")
    # Stones round the foot, churned mud with hoof slots.
    for k in range(10):
        ang = k * (2 * math.pi / 10)
        x = int(round(math.cos(ang) * 4.0))
        z = int(round(math.sin(ang) * 4.0))
        s.box(x - 1, 0, z - 1, x, 1 if k % 3 else 2, z, "stone" if k % 2 else "stone_d")
    ground_patch(s, 8.5, ("mud", "mud", "moss"), 9, r_in=4.6, ragged=2.0)
    for (x, z) in ((3, 6), (4, 6), (-4, 7), (-3, 7), (0, 9), (1, 9)):
        s.put(x, 0, z, "mud_d")
    s.drop_crumbs()
    s.markers = {"use": (0, 0, 6)}
    return s


# ------------------------------------------------------------------ wilderness sites

def herbalist_glade():
    """A herbalist's glade: two wattle-edged herb beds (sage, moonwort, lavender, flowering heads), a drying rack of
    two forked poles and a crossbar hung with bundles upside down, a gathering basket and a stone to kneel on.
    Use point: between the beds (0, 0, 4)."""
    s = _station()
    for (x0, x1) in ((-22, -5), (4, 21)):
        z0, z1 = -2, 12
        for x in range(x0, x1 + 1):                                     # wattle: woven stakes round the bed
            for z in (z0, z1):
                s.box(x, 0, z, x, 2 + ((x + z) % 2), z, "wicker_d" if (x // 2) % 2 else "wicker")
        for z in range(z0, z1 + 1):
            for x in (x0, x1):
                s.box(x, 0, z, x, 2 + ((x + z) % 2), z, "wicker_d" if (z // 2) % 2 else "wicker")
        s.box(x0 + 1, 0, z0 + 1, x1 - 1, 1, z1 - 1, "mud")              # raised soil
        for x in range(x0 + 1, x1):
            for z in range(z0 + 1, z1):
                if (z - z0) % 3 == 0:
                    continue                                            # rows, with a furrow between
                h = hash3(x, 7, z, x0) % 100
                kind = ("sage", "herb", "lavender", "herb_d")[((x - x0) // 4 + (z - z0) // 3) % 4]
                s.put(x, 2, z, kind)
                if h < 55:
                    s.put(x, 3, z, kind if h > 12 else ("flower" if kind != "lavender" else "lavender"))
                if h < 14:
                    s.put(x, 4, z, "flower" if kind in ("herb", "sage") else kind)
    s.box(-4, 0, 1, 3, 0, 10, "mud_d")                                  # the path between the beds
    s.box(-2, 0, 4, 1, 1, 6, "stone")                                   # kneeling stone
    # The drying rack: forked poles, a crossbar, bundles hanging head down.
    for x in (-15, 14):
        s.box(x, 0, -14, x, 26, -14, "twig")
        s.put(x - 1, 27, -14, "twig")
        s.put(x + 1, 27, -14, "twig")
        s.put(x - 1, 26, -14, "twig")
        s.put(x + 1, 26, -14, "twig")
    s.box(-16, 27, -14, 15, 27, -14, "twig")
    for k, x in enumerate(range(-12, 13, 4)):
        kind = ("dried", "lavender", "herb_d", "sage")[k % 4]
        s.box(x, 25, -14, x, 26, -14, "rope")
        s.box(x, 22, -14, x, 24, -14, "dried")                         # stems tied with twine,
        s.put(x, 23, -14, "rope")
        s.box(x - 1, 18, -14, x + 1, 21, -14, kind)                     # heads hanging down, fanned
        s.box(x, 18, -15, x, 21, -13, kind)
        s.put(x - 1 + (k % 3), 17, -14, kind)
    s.box(-16, 0, -15, 15, 0, -13, "mud")                               # the beaten ground under the rack
    # A gathering basket by the path.
    for y in range(0, 5):
        for (a, b, d) in disc_cells(3.1, 0 if y == 0 else 2.0):
            s.put(a + 3, y, b - 7, "wicker_d" if (a + b + y) % 2 else "wicker")
    for (a, b, d) in disc_cells(2.0):
        s.put(a + 3, 3, b - 7, "dried")
        s.put(a + 3, 4, b - 7, "herb" if (a + b) % 3 else "lavender")
    s.put(3, 5, -7, "lavender")
    s.box(-4, 0, -12, 4, 0, -3, "mud")
    s.markers = {"use": (0, 0, 4)}
    return s


def hunters_blind():
    """A hunter's blind: a lean-to screen of woven hazel stuffed with cut brush, a shooting slit at kneeling
    height, a stump seat behind, a quiver leaning on the frame and a scatter of trampled leaves. Faces +z (toward
    the game). Use point: behind the screen (0, 0, -8)."""
    s = _station()
    W = 17
    for x in range(-W, W + 1):
        lean = 0
        for y in range(0, 23):
            z = int(y * 0.25)                                           # the screen leans back, away from the game
            if 9 <= y <= 11 and abs(x) <= 6:
                continue                                                # the shooting slit
            top = 20 + (hash3(x, 0, 0, 5) % 4)
            if y > top:
                continue
            m = "brush" if hash3(x // 2, y // 2, 0, 6) % 3 else "brush_d"
            if (x + 40) % 7 == 0:
                m = "twig"                                              # the hazel uprights
            s.put(x, y, 2 - z, m)
            if hash3(x, y, 1, 7) % 100 < 40:
                s.put(x, y, 3 - z, m if m != "twig" else "brush")      # tufts proud of the weave
    s.box(-6, 8, 2, 6, 8, 3, "twig")                                    # the slit's sill and lintel
    s.box(-6, 12, -1, 6, 12, 0, "twig")
    for x in (-W - 1, W + 1):                                           # end props
        s.line((x + 0.5, 0.5, -8.5), (x + 0.5, 20.5, -2.5), "twig")
    s.box(-W - 1, 0, -9, -W - 1, 0, 2, "twig")
    s.box(W + 1, 0, -9, W + 1, 0, 2, "twig")
    # Stump seat, quiver against the frame, leaves underfoot.
    for (a, b, d) in disc_cells(2.6):
        s.box(a + 1, 0, b - 9, a + 1, 6, b - 9, "wood_d" if d > 1.8 else "wood")
    s.box(-1, 6, -11, 3, 6, -7, "wood_l")
    s.box(-11, 0, -3, -9, 12, -2, "leather")
    for (x, z) in ((-11, -3), (-10, -2), (-9, -3)):
        s.box(x, 13, z, x, 14, z, "feather")
    s.box(-12, 0, -4, 12, 0, 0, "mud")
    ground_patch(s, 11.5, ("brush_d", "mud", "dried"), 11, ragged=2.5)
    s.drop_crumbs()
    s.markers = {"use": (0, 0, -8)}
    return s


# ------------------------------------------------------------------ the road patrol's gear

def patrol_barrier():
    """A road-watch checkpoint barrier: a striped pole on a pivot post with a stone counterweight, swung open and
    resting along the verge in a forked rest. Lies along x (lay it along the road). Use point: the pivot post."""
    s = _station()
    s.box(-24, 0, -1, -22, 15, 1, "wood_d")                             # pivot post
    s.box(-25, 0, -2, -21, 1, 2, "stone_d")
    s.box(-24, 16, -1, -22, 16, 1, "iron")
    s.box(-28, 10, -1, -25, 13, 1, "stone")                             # counterweight
    s.box(-28, 9, 0, -25, 9, 0, "stone_d")
    for x in range(-25, 25):                                            # the pole, striped
        stripe = ((x + 25) // 6) % 2
        s.box(x, 12, 0, x, 13, 0, "red" if stripe else "page")
    s.box(-24, 12, 1, -22, 13, 1, "iron")
    s.box(21, 0, -1, 22, 10, 0, "wood")                                 # forked rest
    s.put(20, 11, 0, "wood")
    s.put(23, 11, 0, "wood")
    s.box(21, 11, 0, 22, 11, 0, "wood_d")
    s.box(20, 0, -2, 23, 0, 1, "stone_d")
    s.markers = {"use": (-23, 0, 2)}
    return s


def patrol_lantern_pole():
    """The watch's lantern pole: a post in a cairn of stones with a hooked arm and a caged lantern (glow core,
    STYLE_RULES 3.4: a small light-bearing core; the scene pairs it with a LAMP anchor at the `light` marker)."""
    s = _station()
    s.box(-1, 0, -1, 0, 43, 0, "wood_d")
    s.box(-1, 44, -1, 0, 44, 6, "wood")
    s.box(-1, 41, 0, 0, 43, 0, "wood")
    s.line((-0.5, 38.5, 0.5), (-0.5, 43.5, 4.5), "wood")
    s.box(-1, 40, 6, 0, 43, 6, "iron")                                  # hook and chain
    s.box(-2, 39, 5, 1, 39, 8, "iron_d")                                # lantern cap
    s.box(-2, 33, 5, 1, 33, 8, "iron_d")                                # base
    for (x, z) in ((-2, 5), (1, 5), (-2, 8), (1, 8)):
        s.box(x, 34, z, x, 38, z, "iron")
    s.box(-1, 35, 6, 0, 37, 7, "glow")
    s.box(-1, 34, 6, 0, 34, 7, "foam")
    for (a, b, d) in disc_cells(3.0):
        s.put(a, 0, b, "stone_d")
    for k in range(9):
        ang = k * (2 * math.pi / 9)
        x = int(round(math.cos(ang) * 3.2))
        z = int(round(math.sin(ang) * 3.2))
        s.box(x - 1, 0, z - 1, x, 2 if k % 2 else 1, z, "stone" if k % 3 else "stone_d")
    s.markers = {"light": (0, 36, 6)}
    return s


def patrol_banner():
    """The road watch's standard: a pole on a crossed-timber foot with a hanging banner in the watch's slate blue,
    a bone-white tower on it and a fringe."""
    s = _station()
    s.box(-1, 0, -1, 0, 51, 0, "wood_d")
    s.box(-1, 52, -1, 0, 52, 0, "brass")
    s.box(-7, 0, -1, 6, 1, 0, "wood")                                   # crossed foot
    s.box(-1, 0, -7, 0, 1, 6, "wood")
    s.box(-8, 48, 1, 7, 48, 1, "wood")                                  # crossbar
    s.box(-1, 48, 0, 0, 48, 0, "wood")
    for x in range(-7, 7):
        for y in range(24, 48):
            m = "watch" if (x + y) % 6 else "watch_d"
            if -3 <= x <= 2 and 32 <= y <= 42 and not (y >= 40 and x % 2 == 0) and not (y < 35 and -1 <= x <= 0):
                m = "bone"                                              # the tower: crenels on top, a door
            s.put(x, y, 2, m)
        if x % 2 == 0:
            s.put(x, 23, 2, "gold")                                     # fringe
    s.box(-1, 24, 1, 0, 47, 1, "wood_d")
    s.markers = {"use": (0, 0, 3)}
    return s


# ------------------------------------------------------------------ the minstrel's things

def lute_case():
    """A lute case lying open on the grass, the lute inside on its wine lining, the lid thrown back."""
    s = _station("furniture")
    # The case: a pear-shaped tray, two voxels deep, along z.
    for z in range(-10, 11):
        t = (z + 10) / 20.0
        hw = 5 if t < 0.55 else (4 if t < 0.7 else 2)
        for x in range(-hw, hw):
            edge = x in (-hw, hw - 1) or z in (-10, 10)
            s.put(x, 0, z, "leather")
            s.put(x, 1, z, "leather" if edge else "lining")
            if edge:
                s.put(x, 2, z, "leather")
    # The lute: a round body, rose, neck and pegbox.
    for (a, b, d) in disc_cells(3.6):
        s.put(a, 2, b - 4, "lute" if d < 3.0 else "lute_d")
    for (a, b, d) in disc_cells(1.0):
        s.put(a, 2, b - 4, "seam")
    s.box(-1, 2, -1, 0, 2, 7, "lute_d")
    s.box(-1, 2, 8, 0, 2, 9, "wood_d")
    s.box(-1, 3, -6, 0, 3, -6, "wood_d")                               # bridge
    # The lid, thrown back flat on the grass beside the case.
    for z in range(-9, 10):
        t = (z + 10) / 20.0
        hw = 5 if t < 0.55 else (4 if t < 0.7 else 2)
        s.put(-hw - 1, 0, z, "leather")
        s.put(-hw - 2, 0, z, "leather")
        s.put(-hw - 3, 0, z, "lining")
        s.put(-hw - 4, 0, z, "leather")
    s.box(-3, 1, -10, 2, 1, -10, "brass")                               # hinges, clasp
    s.put(5, 1, 0, "brass")
    return s


def minstrel_hat():
    """A wide felt hat upturned on the ground for coins, a feather in the band, a few coppers in the crown."""
    s = _station("goods")
    for (a, b, d) in disc_cells(5.2):
        s.put(a, 0, b, "felt" if d > 3.0 else "felt_d")                 # brim
    for y in (1, 2, 3):
        for (a, b, d) in disc_cells(3.2, 2.0):
            s.put(a, y, b, "felt" if y < 3 else "felt_d")
    for (a, b, d) in disc_cells(3.2, 2.2):
        s.put(a, 1, b, "wine")                                          # band
    for (x, z) in ((-1, 0), (0, -1), (1, 1), (-1, 1)):
        s.put(x, 1, z, "brass")
    s.box(2, 3, 1, 2, 3, 5, "feather")
    s.put(2, 4, 5, "feather")
    return s


# ------------------------------------------------------------------ caravan looks

def cart_body_raided():
    """The trade cart after a raid, left by the verge: the load gone but for a torn tarpaulin, the tailboard
    hanging, a side rail smashed out, scorch and char up the boards where a torch was put to it, the left axle
    end propped on an upended crate because its wheel lies broken in the grass, two crates and a split sack
    spilled on a black scorch patch. Axle and hubs as `cart_body` (x +13 right keeps its wheel)."""
    s = Sculpt(PAL)
    s.meta["kind"] = "station"                 # wider than a vehicle: the spill lies beside it
    s.meta["stance"] = "part"
    y = 11
    boards(s, -10, y, -18, 9, y, 17, 0, 4, 1, seams=True)
    for x in (-9, 7):
        s.box(x, y - 2, -17, x + 1, y - 1, 16, "wood_d")
    s.box(-12, 7, -1, 11, 8, 0, "wood_d")
    s.box(-10, 9, -2, 9, 9, 1, "wood")
    s.box(-12, 7, -1, -11, 8, 0, "iron")
    s.box(10, 7, -1, 11, 8, 0, "iron")
    for x in (-10, 9):
        boards(s, x, y + 1, -18, x, y + 3, 17, 1, 2, 3 + x, seams=False)
        for z in (-18, -12, -6, 0, 6, 12, 17):
            s.box(x, y + 1, z, x, y + 8, z, "wood_d")
        s.box(x, y + 7, -18, x, y + 7, 17, "wood_l")
    # The left side smashed out between two staves, splinters left standing.
    s.box(-10, y + 1, -5, -10, y + 7, 5, None)
    s.box(-10, y + 1, -5, -10, y + 2, -4, "wood_l")
    s.box(-10, y + 1, 4, -10, y + 3, 5, "wood_l")
    s.box(-10, y + 1, 0, -10, y + 4, 0, "wood_d")
    s.box(-10, y + 5, 0, -10, y + 8, 0, None)
    # Tailboard dropped, hanging from one hinge.
    for k in range(6):
        s.box(-9 + k, y - 1 - k // 2, -19, -9 + k, y + 2 - k // 2, -19, TONES[k % 3])
    s.box(-3, y - 3, -19, 8, y - 2, -19, "wood")
    s.box(-9, y, -18, -8, y, -18, "iron")
    # Front board, shafts and prop stick as the live cart.
    boards(s, -9, y + 1, 17, 8, y + 3, 17, 1, 2, 11)
    for x in (-9, 8):
        s.box(x, y - 1, 17, x, y, 20, "wood_l")
        s.line((x + 0.5, y + 0.5, 20.5), (x + 0.5, y + 3.5, 46.5), "wood_l")
        s.line((x + 0.5, y - 0.5, 20.5), (x + 0.5, y + 2.5, 46.5), "wood_l")
        s.box(x, y + 2, 45, x, y + 3, 46, "iron")
    s.box(-9, y, 22, 8, y, 22, "wood_d")
    s.box(-1, 2, 15, 0, y - 1, 15, "wood_d")
    # What is left aboard: a torn tarpaulin bunched at the front, one empty cask on its side.
    s.rounded(-8, y + 1, 9, 6, y + 4, 15, "canvas_d", 1)
    s.box(-6, y + 5, 11, 0, y + 5, 14, "canvas_d")
    s.box(1, y + 1, 2, 6, y + 5, 6, "wood")
    s.box(2, y + 2, 2, 5, y + 4, 2, "seam")
    s.box(1, y + 2, 3, 6, y + 2, 3, "iron_d")
    # Scorch: char and char_l up the rear half where a torch was put to it.
    s.recolor("char", lambda x, yy, z, m: z < -6 and hash3(x // 2, yy // 2, z // 3, 21) % 100 < 70, only=("wood", "wood_d", "wood_l", "seam"))
    s.recolor("char_l", lambda x, yy, z, m: -10 <= z < -2 and hash3(x // 2, yy // 2, z // 3, 22) % 100 < 45, only=("wood", "wood_d", "wood_l"))
    # The left axle end propped on an upended crate (its wheel is gone).
    boards(s, -15, 0, -3, -11, 6, 2, 1, 2, 17, seams=True)
    s.box(-15, 0, -3, -15, 6, -3, "wood_d")
    s.box(-11, 0, 2, -11, 6, 2, "wood_d")
    s.box(-13, 6, -1, -11, 6, 0, "wood_d")
    # Spilled on a black scorch patch beside the cart (left): a crate on its side with its turnips rolled out, a
    # split sack spilling grain. The broken wheel (cart_wheel_broken) lies on the scorch at (-21, 1, -6).
    for (a, b, d) in disc_cells(11.0):
        if d < 11.0 - (hash3(a // 2, 3, b // 2, 23) % 3):
            s.put(a - 19, 0, b - 2, "ash" if hash3(a // 3, 0, b // 3, 24) % 3 else "ash_d")
    s.box(-16, 0, 4, -9, 0, 16, "ash_d")
    boards(s, -27, 1, 3, -20, 6, 9, 1, 2, 25, seams=True)              # crate, on its side, lid off
    s.box(-26, 2, 4, -21, 5, 8, "turnip")
    s.box(-26, 2, 9, -21, 5, 9, None)
    s.box(-26, 1, 10, -23, 1, 10, "turnip")
    s.put(-24, 1, 11, "turnip")
    s.put(-21, 1, 10, "turnip")
    _sack(s, -16, 1, 8, -10, 3, 13, "sack_d", tie=False)                # a split sack, grain spilling
    for (x, z) in ((-12, 14), (-11, 15), (-13, 15), (-10, 16), (-12, 16), (-9, 14)):
        s.put(x, 1, z, "straw")
    s.put(-14, 4, 10, "rope")
    s.drop_crumbs()
    s.markers = {"hub_r": (13, 8, 0), "hub_l": (-13, 8, 0), "hitch": (0, 13, 34), "use": (-12, 0, 0)}
    return s


def cart_wheel_broken(r=8):
    """The raided cart's left wheel lying in the grass: the felloe cracked through, three spokes snapped and an
    arc of the rim and its tyre gone. Origin at the hub, lying flat (axle up)."""
    s = Sculpt(PAL)
    s.meta["kind"] = "vehicle"
    s.meta["stance"] = "part"
    gap = (math.radians(200), math.radians(265))
    for (a, b, d) in disc_cells(r, r - 1.75):
        ang = math.atan2(b + 0.5, a + 0.5) % (2 * math.pi)
        if gap[0] <= ang <= gap[1]:
            continue
        s.box(a, 0, b, a, 1, b, "iron_d" if d > r - 0.85 else "char_l" if gap[1] < ang < gap[1] + 0.6 else "wood_d")
    for k in range(8):
        ang = k * (2 * math.pi / 8) + 0.2
        reach = r - 1.2
        if gap[0] - 0.3 <= ang % (2 * math.pi) <= gap[1] + 0.3:
            reach = 3.2 + (k % 2)                                       # snapped short
        s.line((math.cos(ang) * 1.0, 1.5, math.sin(ang) * 1.0), (math.cos(ang) * reach, 1.5, math.sin(ang) * reach), "wood_l")
    for (a, b, d) in disc_cells(2.0):
        s.box(a, 0, b, a, 2, b, "wood")
    s.box(-1, 2, -1, 0, 3, 0, "iron")
    return s


def cart_pennant():
    """The carters' pennant, lashed to the cart's front right stave when someone walks with them: a slim pole
    with a swallow-tailed pennon in the carters' ochre and a dark stripe. Origin at the pole's foot."""
    s = Sculpt(PAL)
    s.meta["kind"] = "vehicle"
    s.meta["stance"] = "part"
    s.box(0, 0, 0, 0, 36, 0, "wood_l")
    s.box(0, 37, 0, 0, 37, 0, "brass")
    s.box(0, 2, 0, 0, 3, 0, "rope")
    s.box(0, 8, 0, 0, 9, 0, "rope")
    for k in range(13):
        z = -1 - k                                                      # the pennon streams back (toward -z)
        half = 4 - k * 0.22
        for y in range(int(round(34 - half)), int(round(34 + half)) + 1):
            if k > 8 and abs(y - 34) < 1.2:
                continue                                                # swallow tail
            s.put(0, y, z, "gold" if abs(y - 34) > 1.2 else "wine")
    return s


def _ashlar(s, x0, x1, y0, y1, z0, z1, salt=0):
    """Coursed ashlar: rows of blocks 2 voxels high, joints staggered course to course."""
    for y in range(y0, y1 + 1):
        course = (y - y0) // 2
        for x in range(x0, x1 + 1):
            joint = (x - x0 + (3 if course % 2 else 0)) % 6 == 0 or (y - y0) % 2 == 1 and (x + salt) % 11 == 0
            s.box(x, y, z0, x, y, z1, "stone_d" if joint else ("stone" if (x * 7 + y * 3 + salt) % 5 else "stone_d"))


def works_scaffold():
    """W lord play: a town's wall works under way: three courses of new ashlar on a footing, a timber scaffold of
    poles, ledgers and a plank deck at the course top, a ladder, a hod of stones and a mortar tub. Lies along x."""
    s = _station()
    s.box(-31, 0, -7, 29, 0, 12, "mud")                                     # the trodden works yard
    _ashlar(s, -28, 27, 1, 9, -3, 2, salt=3)
    for x in range(-28, 28, 9):                                            # the next course, laid in part
        if x < 10:
            s.box(x, 10, -3, x + 4, 11, 2, "stone")
    for x in (-30, -12, 6, 24):                                            # poles, front and back
        post(s, x, 5, 34, "wood_d", w=1)
        post(s, x, -6, 34, "wood_d", w=1)
    for y in (12, 24):                                                     # ledgers along x, putlogs into the wall
        s.box(-30, y, 5, 24, y, 5, "wood")
        s.box(-30, y, -6, 24, y, -6, "wood")
        for x in (-30, -12, 6, 24):
            s.box(x, y, -5, x, y, 4, "wood_d")
    for z in range(3, 6):                                                  # the plank deck at the course top
        s.box(-29, 13, z, 23, 13, z, "wood_l" if z % 2 else "wood")
    for y in range(0, 26, 3):                                              # the ladder
        s.box(26, y, 6, 28, y, 6, "wood")
    s.box(26, 0, 7, 26, 26, 7, "wood_d")
    s.box(28, 0, 7, 28, 26, 7, "wood_d")
    s.box(-24, 14, 3, -20, 16, 5, "stone")                                 # stones stacked on the deck
    s.box(-6, 0, 8, -1, 3, 12, "wood_d")                                   # the mortar tub
    s.box(-5, 3, 9, -2, 3, 11, "ash")
    s.box(8, 0, 8, 12, 2, 11, "stone_d")                                   # a pile of dressed stone
    s.box(9, 3, 9, 11, 4, 10, "stone")
    s.markers = {"use": (0, 0, 14)}
    return s


def works_rampart():
    """W lord play: the wall works finished: a stretch of town wall on a battered footing, a wall walk behind a
    crenellated parapet, and a squat tower at one end with a banner pole. Lies along x."""
    s = _station()
    s.box(-34, 0, -4, 33, 1, 4, "stone_d")                                 # footing
    _ashlar(s, -33, 32, 2, 25, -3, 3, salt=7)
    s.box(-33, 26, -3, 32, 26, 3, "stone_d")                               # wall walk
    for x in range(-33, 33):                                               # crenellated parapet on the field side
        if (x + 33) % 6 < 3:
            s.box(x, 27, -3, x, 31, -2, "stone")
        else:
            s.box(x, 27, -3, x, 28, -2, "stone")
    _ashlar(s, 33, 44, 0, 33, -6, 6, salt=11)                              # the tower
    for x in range(33, 45):
        if (x - 33) % 4 < 2:
            s.box(x, 34, -6, x, 37, -6, "stone")
            s.box(x, 34, 6, x, 37, 6, "stone")
    s.box(37, 34, -2, 40, 34, 2, "stone_d")
    post(s, 38, 0, 26, "wood_d", w=1, y0=35)
    for z in range(1, 9):                                                  # the town's banner
        s.box(38, 52, z, 38, 60, z, "wine" if z < 8 else "gold")
    s.box(-2, 2, 4, 1, 14, 4, "wood_d")                                    # a postern door in the wall
    s.markers = {"use": (0, 0, 8)}
    return s


def tax_notice():
    """W lord play: a crier's notice post in the market: a post on a stone foot with a nailed proclamation under a
    little pent roof and the realm's ribbon (the tax decree, cried and posted)."""
    s = _station()
    for (a, b, d) in disc_cells(3.0):
        s.put(a, 0, b, "stone_d")
    s.box(-1, 0, -1, 0, 30, 0, "wood_d")
    s.box(-6, 18, 1, 5, 28, 1, "wood")                                     # the board
    s.box(-5, 19, 2, 4, 27, 2, "page")                                     # the proclamation
    for y in (21, 23, 25):
        s.box(-4, y, 2, 3, y, 2, "ink")
    s.box(-1, 19, 2, 0, 20, 2, "wine")                                     # the seal
    s.box(-7, 29, -1, 6, 29, 3, "wood_d")                                  # pent roof
    s.box(-6, 30, 0, 5, 30, 2, "wood")
    s.box(6, 14, 1, 6, 27, 1, "wine")                                      # ribbon
    s.markers = {"use": (0, 0, 5)}
    return s


def stocks():
    """W lord play, the court: the town's stocks on the green: a plank stand on a trodden patch, two stout posts
    with a cap rail, and the hinged board (two halves, three holes for the neck and the wrists, an iron hasp)
    at kneeling height; a bucket of rotten fruit by the post. Lies along x; the prisoner kneels on the z+ side."""
    s = _station()
    for (a, b, d) in disc_cells(9.0):
        s.put(a, 0, b, "mud")
    s.box(-11, 1, -3, 11, 1, 10, "wood_d")                                 # the stand
    for x in (-9, 8):                                                      # the posts and their cap rail
        s.box(x, 2, -1, x + 1, 22, 1, "wood_d")
    s.box(-10, 23, -1, 10, 24, 1, "wood")
    s.box(-8, 10, 0, 7, 12, 0, "wood")                                     # the board, lower half
    s.box(-8, 13, 0, 7, 15, 0, "wood_l")                                   # upper half
    for (x0, x1) in ((-6, -5), (-1, 0), (4, 5)):                           # wrist, neck, wrist
        s.box(x0, 12, 0, x1, 13, 0, None)
    s.box(7, 12, 1, 7, 14, 1, "iron")                                      # the hasp
    s.box(10, 2, 6, 13, 5, 9, "wood")                                      # the bucket
    s.box(11, 6, 7, 12, 6, 8, "wine")
    s.markers = {"use": (0, 0, 16)}
    return s


def loom():
    """W crafts two: a weaver's floor loom, 1.6 m wide: a post-and-rail frame, the warp stretched level from the back
    beam to the breast beam, two heddle frames and a beater hung from the cap, treadles below, and a hand of finished
    cloth coming off the front in blue with two red stripes. Use point: before the breast beam (0, 0, 18)."""
    s = _station()
    for x in (-14, 12):
        post(s, x, -11, 15)                                                # back posts
        post(s, x, 8, 13)                                                  # front posts
        post(s, x, -2, 27)                                                 # the castle
        s.box(x, 5, -9, x + 1, 6, 7, "wood")                               # side rails
        s.box(x, 25, -4, x + 1, 26, 3, "wood")                             # the cap's arms
    s.box(-12, 25, -2, 11, 26, -1, "wood_l")                               # the cap beam
    s.box(-14, 13, -11, 13, 14, -10, "wood_l")                             # warp beam
    s.box(-14, 12, 8, 13, 13, 9, "wood_l")                                 # breast beam
    s.box(-12, 1, -9, 11, 2, -9, "wood_d")                                 # treadle bar
    s.box(-14, 1, -9, -13, 2, -9, "wood_d")
    s.box(12, 1, -9, 13, 2, -9, "wood_d")
    for x in (-6, -1, 4):
        s.box(x, 1, -8, x + 1, 1, 6, "wood")                               # treadles
    for x in range(-10, 10):                                               # the warp, every other end shaded
        s.box(x, 13, -9, x, 13, 1, "canvas" if x % 2 else "canvas_d")
    for z in range(2, 8):                                                  # woven cloth
        s.box(-10, 13, z, 9, 13, z, "wine" if z in (3, 5) else "watch")
    s.box(-10, 14, 8, 9, 14, 9, "watch")                                   # over the beam and down its front
    s.box(-10, 8, 10, 9, 14, 10, "watch")
    s.box(-10, 10, 10, 9, 10, 10, "wine")
    for z in (-4, -1):                                                     # two heddle frames, their cords to the cap
        s.box(-10, 19, z, 9, 19, z, "wood_d")
        s.box(-10, 8, z, 9, 8, z, "wood_d")
        for x in range(-10, 10, 2):
            s.box(x, 9, z, x, 18, z, "rope")
        for x in (-8, 7):
            s.box(x, 20, z, x, 24, z, "rope")
            if z == -4:
                s.box(x, 24, z, x, 25, -3, "rope")
    for x in (-12, 11):                                                    # the beater, hung from the cap's arms
        s.box(x, 12, 1, x, 25, 1, "wood")
    s.box(-12, 14, 1, 11, 15, 1, "wood_l")
    s.markers = {"use": (0, 0, 18)}
    return s


def yarn_basket():
    """W crafts two: a wide basket of wound yarn, undyed, blue, red and ochre."""
    s = _station("goods")
    for y in range(0, 5):
        r = 4.2 + 0.3 * y
        for (a, b, d) in disc_cells(r, 0 if y == 0 else r - 1.3):
            s.put(a, y, b, "wicker_d" if (y == 0 or (int(math.atan2(b + 0.5, a + 0.5) * 3.0 + 40) + y) % 2) else "wicker")
    for (a, b, d) in disc_cells(4.6):
        s.put(a, 3, b, "canvas_s")
    for (x, z, m) in ((-2.0, -1.5, "canvas"), (2.0, -1.8, "watch"), (1.6, 2.0, "wine"), (-2.2, 2.0, "gold")):
        s.blob((x, 5.0, z), (2.1, 2.0, 2.1), m)
    return s


def grain_sack():
    """W trade: a full sack standing open on the square, its mouth rolled down, the grain heaped in it. (`sack` is carried: its zero is
    the fist, and set on the ground it stood to its middle in the paving.)"""
    s = _station("goods")
    for y in range(0, 10):
        r = (4.2, 4.7, 5.0, 5.1, 5.0, 4.9, 4.7, 4.5, 4.4, 4.7)[y]
        for (a, b, d) in disc_cells(r):
            fold = int((math.atan2(b + 0.5, a + 0.5) + math.pi) * 2.2)
            s.put(a, y, b, "canvas_s" if (y == 0 or (hash3(fold, y // 4, 5, 9) % 4) == 0) else "canvas_d")
    for (a, b, d) in disc_cells(5.0, 3.5):                                 # the rolled mouth
        s.put(a, 10, b, "canvas")
    for (a, b, d) in disc_cells(3.6):
        s.put(a, 10, b, "straw_d" if hash3(a, 1, b, 4) % 3 == 0 else "gold")
    for (a, b, d) in disc_cells(2.2):
        s.put(a, 11, b, "gold")
    return s


def goods_cover():
    """W trade: an oiled cloth thrown over goods in the rain: it lies on whatever is as tall as a sack or a basket and hangs to the stones."""
    s = _station("goods")
    tops = {}
    for x in range(-8, 8):
        for z in range(-8, 8):
            r = max(abs(x + 0.5), abs(z + 0.5)) * 0.6 + math.hypot(x + 0.5, z + 0.5) * 0.4
            if r <= 8.4:
                fold = hash3((x + 20) // 3, 0, (z + 20) // 3, 6) % 2
                tops[(x, z)] = int(round(13.0 - max(0.0, r - 6.0) * 4.2)) - (fold if r > 6.4 else 0)
    for (x, z), h in tops.items():                                         # one voxel thick: each column hangs to its lowest neighbour
        low = min(tops.get((x + dx, z + dz), 0) for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        for y in range(min(h, low), h + 1):
            s.put(x, y, z, "canvas_s" if y < 3 or hash3((x + 20) // 3, y // 5, (z + 20) // 3, 6) % 2 else "canvas_d")
    for k in range(-8, 8):                                                 # a rope over it
        if (k, 0) in tops:
            s.put(k, tops[(k, 0)] + 1, 0, "rope")
    return s


def iron_bars():
    """W trade: iron as it is sold: bars laid crosswise in three courses on two skids, tied with a strap."""
    s = _station("goods")
    for z in (-4, 4):
        s.box(-6, 0, z, 5, 0, z, "wood_d")
    for k in range(4):                                                     # along, across, along
        m = ("iron", "steel", "iron_d", "iron")[k]
        s.box(-6, 1, -5 + 3 * k, 5, 2, -4 + 3 * k, m)
        s.box(-6 + 3 * k, 3, -5, -5 + 3 * k, 4, 5, ("iron_d", "iron", "iron", "steel")[k])
    for k in range(3):
        s.box(-5, 5, -4 + 3 * k, 4, 6, -3 + 3 * k, ("steel", "iron", "iron_d")[k])
    for z in range(-4, 4):
        s.put(0, 7, z, "leather")
    return s


def tool_box():
    """W trade: ironware: a low open box with an axe, a hammer and a sickle standing in it, their heads up."""
    s = _station("goods")
    s.box(-6, 0, -4, 5, 0, 3, "wood_d")
    for y in range(1, 5):
        m = "seam" if y == 2 else ("wood", "wood_l", "wood")[y % 3]
        s.box(-6, y, -4, 5, y, -4, m)
        s.box(-6, y, 3, 5, y, 3, m)
        s.box(-6, y, -4, -6, y, 3, m)
        s.box(5, y, -4, 5, y, 3, m)
    s.box(-5, 1, -3, 4, 2, 2, "straw_d")
    s.box(-4, 1, 0, -4, 10, 0, "wood_l")                                   # the axe
    s.box(-4, 8, 0, -4, 10, 1, "iron")
    s.box(-4, 7, 2, -4, 11, 2, "steel")
    s.box(0, 1, -2, 0, 8, -2, "wood_l")                                    # the hammer
    s.box(-1, 9, -2, 1, 10, -2, "iron_d")
    s.box(-1, 9, -1, 1, 10, -1, "iron")
    s.box(3, 1, 0, 3, 6, 0, "wood_l")                                      # the sickle
    s.polyline(((3.5, 7.5, 0.5), (3.5, 9.5, -1.5), (3.5, 11.5, 0.5), (3.5, 11.5, 2.5)), "steel")
    return s


def cloth_bolts():
    """W trade: five bolts of cloth lying on a board, three and two, the ends of the rolls to the front."""
    s = _station("goods")
    s.box(-6, 0, -5, 5, 0, 5, "wood_d")
    for (cx, cy, m, e) in ((-4, 1, "watch", "watch_d"), (0, 1, "canvas", "canvas_s"), (4, 1, "wine", "wine_d"), (-2, 4, "gold", "canvas_s"), (2, 4, "watch", "watch_d")):
        for z in range(-5, 6):
            for (a, b, d) in disc_cells(2.1):
                s.put(cx + a, cy + 2 + b, z, e if (z in (-5, 5) and d < 1.2) else m)
    s.box(3, 1, 6, 4, 4, 6, "wine")                                        # an end hangs loose
    return s


def finery_box():
    """W trade: finery: a small chest standing open, a cup and a chain on dark red cloth."""
    s = _station("goods")
    for y in range(0, 5):
        s.box(-6, y, -4, 5, y, 3, "wood_d" if y in (0, 4) else "wood")
    s.box(-5, 4, -3, 4, 4, 2, "wine")
    for x in (-5, 4):                                                      # brass bands, a lock
        s.box(x, 0, 3, x, 4, 3, "brass")
    s.box(-1, 2, 3, 0, 4, 3, "brass")
    s.box(-6, 5, -5, 5, 9, -5, "wood")                                     # the lid, thrown back
    s.box(-5, 5, -4, 4, 8, -4, "wine_d")
    s.box(-6, 4, -5, 5, 4, -5, "wood_d")
    s.box(-4, 5, 0, -3, 5, 1, "brass")                                     # the cup
    s.box(-4, 6, 0, -3, 8, 1, "tin")
    s.box(-5, 7, 0, -2, 8, 1, "tin")
    for (x, z) in ((0, 1), (1, 1), (2, 1), (2, 0), (3, 0), (3, -1), (2, -1), (2, -2), (1, -2), (0, -2)):
        s.put(x, 5, z, "brass")
    s.box(-1, 5, -1, 0, 6, 0, "bone")
    return s


def dye_tub():
    """W crafts two: a low staved tub of blue dye with a hank of wet yarn over its rim and a stirring pole in it."""
    s = _station("goods")
    for y in range(0, 9):
        r = 5.6 + (0.4 if 1 < y < 7 else 0.0)
        for (a, b, d) in disc_cells(r, 0 if y == 0 else r - 1.4):
            stave = int((math.atan2(b + 0.5, a + 0.5) + math.pi) * 2.6)
            s.put(a, y, b, "iron_d" if (y in (2, 6) and d > r - 1.1) else TONES[hash3(stave, 4, 2, 3) % 3])
    for (a, b, d) in disc_cells(4.7):
        s.put(a, 6, b, "watch_d")
    s.box(-2, 7, 4, 1, 9, 6, "watch")                                      # the hank over the rim
    s.box(-2, 3, 6, 1, 8, 6, "watch")
    s.line((-2.5, 6.5, -1.5), (-2.5, 15.5, -4.5), "wood_l")                # the pole
    return s


def potters_wheel():
    """W crafts two: a kick wheel: a heavy flywheel near the ground on an upright shaft, the wheel head at hand
    height with a jar half drawn on it, a square frame round it with a splash board and the potter's seat behind.
    Use point: at the front (0, 0, 16)."""
    s = _station()
    for (x, z) in ((-11, -11), (9, -11), (-11, 8), (9, 8)):
        post(s, x, z, 13)
    for z in (-11, 8):
        s.box(-9, 11, z, 8, 12, z + 1, "wood")
        s.box(-9, 0, z, 8, 1, z + 1, "wood_d")
    for x in (-11, 9):
        s.box(x, 11, -9, x + 1, 12, 7, "wood")
    s.box(-1, 0, -9, 0, 0, 7, "wood_d")                                    # the foot bearing's sill
    for (a, b, d) in disc_cells(7.4):
        s.box(a, 2, b, a, 3, b, "stone_d" if d > 6.2 else "stone")         # flywheel
    s.box(-1, 1, -1, 0, 13, 0, "iron_d")                                   # shaft
    s.box(-9, 10, -1, 8, 10, 0, "wood_d")                                  # the bearing rail
    s.box(-11, 10, -1, -10, 10, 0, "wood_d")
    s.box(9, 10, -1, 10, 10, 0, "wood_d")
    for (a, b, d) in disc_cells(4.6):
        s.put(a, 14, b, "wood_l" if d > 3.6 else "wood")                   # the head
    for y, r in ((15, 2.6), (16, 3.3), (17, 3.7), (18, 3.6), (19, 3.0), (20, 2.6), (21, 2.9)):
        for (a, b, d) in disc_cells(r, 0.0 if y == 15 else r - 1.5):
            s.put(a, y, b, "clay" if hash3(a, y, b, 5) % 5 else "clay_d")
    boards(s, -9, 13, -14, 8, 13, -10, 2, 3, 2)                            # the seat behind
    for x in (-8, 6):
        s.box(x, 0, -14, x + 1, 12, -14, "wood_d")
    s.box(3, 13, 8, 8, 14, 9, "clay_d")                                    # wedged clay waiting on the rail
    s.markers = {"use": (0, 0, 16)}
    return s


def pot_kiln():
    """W crafts two: a small beehive kiln of clay over a stone ring: a fire mouth in front with embers, a smoke hole."""
    s = _station()
    for (a, b, d) in disc_cells(10.4):
        s.box(a, 0, b, a, 1, b, "stone" if hash3(a // 3, 1, b // 3, 9) % 3 else "stone_d")
    for y in range(2, 17):
        r = 9.6 * math.sqrt(max(0.0, 1.0 - ((y - 2) / 15.5) ** 2))
        for (a, b, d) in disc_cells(max(r, 2.4), max(r, 2.4) - 2.6):
            s.put(a, y, b, "clay" if hash3(a // 2, y // 2, b // 2, 3) % 4 else "clay_d")
    for (a, b, d) in disc_cells(1.2):
        s.put(a, 16, b, None)
    s.box(-3, 2, 4, 2, 6, 10, None)                                        # the fire mouth
    s.box(-4, 7, 7, 3, 7, 9, "stone_d")
    s.box(-3, 2, 4, 2, 2, 7, "char")
    s.box(-2, 3, 5, 1, 3, 6, "glow")
    return s


def pot_shelf():
    """W crafts two: a low drying shelf: two boards on uprights with jars, bowls and pitchers on them."""
    s = _station()
    for x in (-10, 9):
        s.box(x, 0, -3, x, 15, 2, "wood_d")
    boards(s, -9, 3, -3, 8, 3, 2, 2, 3, 4)
    boards(s, -10, 13, -3, 9, 13, 2, 2, 3, 5)
    s.box(-9, 8, -3, 8, 8, -3, "wood_d")
    k = 0
    for (y0, hs) in ((4, (5, 3, 4)), (14, (4, 6, 3))):
        for i, h in enumerate(hs):
            cx = -6 + i * 6
            m = ("clay", "clay_d", "slip")[k % 3]
            k += 1
            for y in range(h):
                for (a, b, d) in disc_cells(2.6 if 0 < y < h - 1 else 2.1):
                    s.put(cx + a, y0 + y, b, m)
            for (a, b, d) in disc_cells(1.1):
                s.put(cx + a, y0 + h - 1, b, "seam")
    return s


def build():
    return {
        "sparring_ring": sparring_ring(), "guild_strongbox": guild_strongbox(), "war_council_table": war_council_table(),
        "hunters_trailhead": hunters_trailhead(), "herbalist_glade": herbalist_glade(), "hunters_blind": hunters_blind(),
        "patrol_barrier": patrol_barrier(), "patrol_lantern_pole": patrol_lantern_pole(), "patrol_banner": patrol_banner(),
        "lute_case": lute_case(), "minstrel_hat": minstrel_hat(),
        "cart_body_raided": cart_body_raided(), "cart_wheel_broken": cart_wheel_broken(), "cart_pennant": cart_pennant(),
        "works_scaffold": works_scaffold(), "works_rampart": works_rampart(), "tax_notice": tax_notice(),
        "stocks": stocks(),
        "loom": loom(), "yarn_basket": yarn_basket(), "grain_sack": grain_sack(), "goods_cover": goods_cover(),
        "iron_bars": iron_bars(), "tool_box": tool_box(), "cloth_bolts": cloth_bolts(), "finery_box": finery_box(), "dye_tub": dye_tub(),
        "potters_wheel": potters_wheel(), "pot_kiln": pot_kiln(), "pot_shelf": pot_shelf(),
    }


ASSEMBLIES = {
    # The raided cart as it stands by the verge: its right wheel on, its left lying broken beside it.
    "cart_raided": [("cart_body_raided", (0, 0, 0)), ("cart_wheel", (13, 8, 0)), ("cart_wheel_broken", (-21, 1, -6))],
    # The live cart while a player walks with it: the pennant lashed outside the front right stave.
    "cart_escorted": [("cart_body", (0, 0, 0)), ("cart_wheel", (13, 8, 0)), ("cart_wheel", (-13, 8, 0)), ("cart_pennant", (10, 14, 17))],
}

# The game's placed props: which models make each one, merged into one mesh (one draw call) where it stands.
# Offsets in voxels from the prop's origin, yaw in quarter turns. Read by game/scenes/valley/valley_grounded_props.gd
# through the exported `placed` table.
PLACED = {
    "sparring_ring": [("sparring_ring", (0, 0, 0), 0)],
    "guild_strongbox": [("guild_strongbox", (0, 0, 0), 0)],
    "war_council_table": [("war_council_table", (0, 0, 0), 0)],
    "hunters_trailhead": [("hunters_trailhead", (0, 0, 0), 0)],
    "herbalist_glade": [("herbalist_glade", (0, 0, 0), 0)],
    "hunters_blind": [("hunters_blind", (0, 0, 0), 0)],
    "road_patrol": [("patrol_barrier", (0, 0, 0), 0), ("patrol_lantern_pole", (-34, 0, -4), 0), ("patrol_banner", (30, 0, -6), 0)],
    "wandering_minstrel": [("stool", (0, 0, 0), 0), ("lute_case", (-12, 0, 4), 1), ("minstrel_hat", (4, 0, 14), 0)],
    "cart_raided": [("@cart_raided", (0, 0, 0), 0)],
    # Cloud W craft: the Flagon's yard kitchen (a work table, a barrel and a crate of stores, a bench) and the
    # wise-woman's bench (a table, a basket of herbs and goods, a crate, a stool). Placed parts stand on the ground;
    # game/scenes/valley/valley_craft_stations.gd opens the crafting card at each.
    "flagon_kitchen": [("table", (0, 0, 0), 0), ("barrel", (-21, 0, 0), 0), ("crate", (21, 0, -1), 0),
                       ("bench", (0, 0, -13), 0)],
    "wise_bench": [("table", (0, 0, 0), 0), ("basket_goods", (-21, 0, 2), 0), ("crate", (20, 0, 0), 1),
                   ("stool", (0, 0, 13), 0)],
    # W crafts two (docs/cloud/w/reach/craft.md section 7): the weaver's loom with its bench, yarn and dye tub, and the
    # potter's wheel with its kiln and drying shelf.
    "weavers_loom": [("loom", (0, 0, 0), 0), ("bench", (0, 0, 18), 0), ("yarn_basket", (-21, 0, 5), 0), ("dye_tub", (21, 0, 3), 0)],
    "potters_yard": [("potters_wheel", (0, 0, 0), 0), ("pot_kiln", (-25, 0, -3), 0), ("pot_shelf", (23, 0, -4), 0)],
    # W travel: the counting house's table in the market (the clerk's stool behind it, the strongbox crate and the
    # lantern pole beside it) and the ferry landing by the jetty (the ferryman's lantern pole, a crate and a barrel).
    "counting_house": [("table", (0, 0, 0), 0), ("stool", (0, 0, -14), 0), ("stool", (0, 0, 14), 0),
                       ("crate", (22, 0, -2), 1), ("patrol_lantern_pole", (-24, 0, -6), 0)],
    "ferry_landing": [("patrol_lantern_pole", (0, 0, 0), 0), ("crate", (12, 0, 4), 0), ("barrel", (-10, 0, 6), 0)],
    # W lord play: a decree's results in the town (game/scenes/valley/valley_lord_works.gd): the wall works under way
    # and finished, and the crier's tax notice in the market.
    "works_scaffold": [("works_scaffold", (0, 0, 0), 0)],
    "works_rampart": [("works_rampart", (0, 0, 0), 0)],
    "tax_notice": [("tax_notice", (0, 0, 0), 0)],
    # W lord play, the court (game/scenes/valley/valley_court.gd): the bench where the town's lord hears cases (the
    # clerk's table, the lord's stool behind, the dock bench before it, the realm's banner and a
    # lantern pole), and the stocks on the green while a sentence runs.
    "court_bench": [("table", (0, 0, 0), 0), ("stool", (0, 0, -14), 0), ("bench", (0, 0, 22), 0),
                    ("patrol_banner", (-26, 0, -8), 0), ("patrol_lantern_pole", (24, 0, -8), 0)],
    "stocks": [("stocks", (0, 0, 0), 0)],
    # Cloud WE: the rail another's horse is tied at (game/scenes/valley/we/valley_horse_dealings.gd) and the post at a
    # kept hunting ground.
    "hitching_rail": [("hitching_rail", (0, 0, 0), 0)],
    "hunting_post": [("hunting_post", (0, 0, 0), 0)],
}
