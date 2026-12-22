"""Cloud W looks: the besiegers' camp, the yard kitchen's hearth and the wise-woman's still, 1 voxel = 1/16 m.

The owner's note (INBOX_W 2026-12-21): voxels are the base, not a limit; where a model conveys a feeling (a siege
camp dug in for the winter, a kitchen fire, a still that smells of spirit) the form carries it: canvas that sags
between its poles and is held by guy lines, engines that read as engines (a throwing arm, a counterweight, a
windlass, wheels, a ram's roof of hides on its chains), stakes cut to points, masonry that has fallen as blocks,
copper with its coil. One family look (the rig palette, AO and proportion); no two neighbours the same: every
repeated piece comes in salted variants.

Engines and banners that move are separate models the game swings (trebuchet_arm about its axle at the origin,
trebuchet_cw hung from the arm's short end, ram_log on its chains), kind "station" stance "part". The game merges
every still piece of the camp into ONE mesh (game/scenes/valley/valley_siege_props.gd), so detail here costs
vertices, not draw calls. The still's copper is drawn in fine cells (meta cell = 0.5: 1/32 m) where the coil and
the swan neck need it; AiVoxelModels scales such a model's cells."""
import math

from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells, wheel
from aip_stations import PAL as ST_PAL, post

PAL = dict(ST_PAL)
PAL.update({
    "hide": ("#6e553c", "CLOTH"), "hide_d": ("#58432f", "CLOTH"), "hide_l": ("#86694a", "CLOTH"),
    "bark": ("#4a3825", "WOOD"), "cut": ("#a88a5e", "WOOD"),
    "earth": ("#5e4a34", "SOIL"), "earth_d": ("#4b3b29", "SOIL"),
    "mortar": ("#9c968a", "STONE"), "stone_l": ("#8f8b82", "STONE"),
    "copper": ("#a5643a", "METAL"), "copper_d": ("#7e4a2b", "METAL"), "verdigris": ("#5f7a68", "METAL"),
    "brick": ("#7d4a36", "STONE"), "brick_d": ("#653b2b", "STONE"),
    "ember": ("#ff8a3d", "MATTE", True), "jar": ("#7f8a76", "GLASS"),
})


def _m(kind="station", stance="ground", cell=None):
    s = Sculpt(PAL)
    s.meta["kind"] = kind
    s.meta["stance"] = stance
    if cell:
        s.meta["cell"] = cell
    return s


def _peg(s, x, z):
    s.box(x, 0, z, x, 2, z, "wood_d")


def _shell(s, tops, mat_of):
    """A watertight one-skin surface over a height field: tops = {(x, z): y}. Each column is filled from just above
    its lowest neighbour up to its own top, so a steep slope stays face-connected (cloth, roofs)."""
    for (x, z), y in tops.items():
        lo = y
        for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            lo = min(lo, tops.get((x + dx, z + dz), 0))
        for yy in range(max(0, min(lo, y)), y + 1):
            s.put(x, yy, z, mat_of(x, yy, z))


def _wheels(s, hubs, r=8):
    """Solid spoked wheels (aip_things.wheel) merged at hub positions (axle along x)."""
    for (x, y, z) in hubs:
        s.merge(wheel(r), x, y, z)


# ------------------------------------------------------------------ tents

def tent_ridge(salt=0):
    """A soldier's ridge tent. The voxels are what is solid: the two poles (the front one through the ridge with a
    finial), the ridge pole, the groundsheet trodden at the sill, a bedroll and a pack inside. The canvas -- sagging
    between the poles and in each panel, the end walls, the doorway with one flap rolled and tied back, the other let
    down -- and the guy lines to their pegs are the game's shaped mesh (game/scenes/valley/valley_canvas.gd) from the
    `canvas` spec here. salt varies the length, the ridge's sag in the wet, which flap is tied, the weathering."""
    s = _m()
    w = 18 + salt % 3
    h = 30 + (salt * 3) % 5
    zl = 24 + (salt * 5) % 7
    z0, z1 = -zl, zl - 1
    sag = 2 + salt % 2
    door = 5
    tied = 1 if salt % 2 else -1

    def roof(x, z):
        t = (z - z0) / float(z1 + 1 - z0)
        ridge = h - sag * math.sin(math.pi * t)
        fx = abs(x) / float(w)
        return max(0.0, ridge * (1.0 - fx) - 1.3 * math.sin(math.pi * t) * math.sin(math.pi * min(1.0, fx)))

    s.box(-door + 1, 0, z1 - 19, door - 2, 0, z1, "canvas_s")             # the groundsheet's trodden run to the sill
    s.box(-door + 1, 0, z1 - 1, door - 2, 0, z1, "char")
    s.box(-6, 1, z1 - 18, 4, 2, z1 - 3, "felt")                            # a bedroll inside, a pack at its head
    s.box(-5, 3, z1 - 18, -1, 5, z1 - 15, "sack")
    for (z, top) in ((z1 + 1, h + 2), (z0 - 1, h)):                        # the poles, the front one with a finial
        s.box(0, 0, z, 0, top, z, "wood_d")
    s.box(-1, h + 1, z1 + 1, 1, h + 1, z1 + 1, "wood")
    s.box(0, int(h - sag) - 1, z0, 0, int(h - sag) - 1, z1, "wood")       # the ridge pole under the canvas
    for z in (z0, z1):
        s.box(0, int(h - sag) - 1, z, 0, h - 1, z, "wood")
    guys = []
    for side in (-1, 1):                                                   # guy lines from the slopes to pegs
        for z in (z0 + 3, 0, z1 - 3):
            ax = side * (w - 6)
            guys.append([ax, round(roof(ax, z) + 0.3, 2), z + 0.5, side * (w + 9) + 0.5, z + 0.5])
    guys.append([0.5, h + 1.5, z1 + 1.5, 0.5, z1 + 12.5])                 # the ridge guys
    guys.append([0.5, h - 0.5, z0 - 0.5, 0.5, z0 - 11.5])
    s.meta["canvas"] = {"kind": "ridge", "w": w, "h": h, "z0": z0, "z1": z1, "sag": sag, "door": door, "tied": tied,
                        "salt": salt, "guys": guys}
    s.markers = {"door": (0, 0, z1 + 2)}
    return s


def tent_bell(salt=0, lord=False):
    """A round bell tent. Voxels: the centre pole (the lord's runs on through the crown to a swallow-tailed pennant),
    the groundsheet, the bedding and the lord's chest. The cone bellied between its seams, the wall, the scalloped
    valance, the door's flaps and the guy lines are the game's shaped canvas (the `canvas` spec)."""
    s = _m()
    r = 26 if lord else 21
    wall = 8 if lord else 6
    top = 44 if lord else 36
    seams = 12

    def cone_y(d, ang):
        t = d / float(r)
        return top - (top - wall) * t - 1.6 * abs(math.sin(ang * seams * 0.5)) * math.sin(math.pi * t)

    s.box(-1, 0, -1, 0, top + (14 if lord else 2), 0, "wood_d")            # centre pole
    if lord:
        for z in range(1, 10):
            half = 2.5 - z * 0.2
            for y in range(int(round(top + 12 - half)), int(round(top + 12 + half)) + 1):
                if z > 7 and abs(y - (top + 12)) < 1.0:
                    continue                                               # the swallow tail
                s.put(0, y, z, "wine" if z < 8 else "gold")
    for (a, b, d) in disc_cells(10.0):                                      # the groundsheet about the pole
        s.put(a, 0, b, "canvas_s" if (a + b + salt) % 9 else "canvas_d")
    s.box(-4, 1, -8, 6, 2, 2, "felt_d")                                    # bedding, a chest
    if lord:
        s.box(-9, 1, -9, -3, 6, -5, "wood")
        s.box(-9, 7, -9, -3, 7, -5, "iron")
        s.box(5, 1, -12, 9, 9, -8, "wood_d")                               # a stand with the commander's helm
        s.box(5, 10, -12, 9, 13, -8, "steel")
    guys = []
    for k in range(8):
        ang = (k + 0.5) * (2 * math.pi / 8)
        if math.sin(ang) > 0.85:
            continue                                                       # not across the door (+z)
        ex, ez = math.cos(ang) * (r - 2), math.sin(ang) * (r - 2)
        guys.append([round(ex, 2), round(cone_y(r - 2, ang) + 0.3, 2), round(ez, 2),
                     round(math.cos(ang) * (r + 9), 2), round(math.sin(ang) * (r + 9), 2)])
    s.meta["canvas"] = {"kind": "bell", "r": r, "wall": wall, "top": top, "seams": seams, "lord": lord, "salt": salt, "guys": guys}
    s.markers = {"door": (0, 0, r + 2)}
    return s


def lean_to(salt=0):
    """A common soldier's lean-to: two forked sticks and a cross pole (voxels) with a hide stretched from it to the
    ground (the game's shaped canvas), a bedroll and a pot under it, a spear propped at the side, the trodden pitch."""
    s = _m()
    L = 22 + salt % 5
    for x in (-L // 2, L // 2):                                           # forked sticks
        s.box(x, 0, 0, x, 18, 0, "bark")
        s.put(x - 1, 19, 0, "bark")
        s.put(x + 1, 19, 0, "bark")
    s.box(-L // 2 - 1, 19, 0, L // 2 + 1, 19, 0, "wood")                   # cross pole
    for (a, b, d) in disc_cells(15.0):                                     # the trodden ground of the pitch
        s.put(a, 0, b - 4, "earth" if (a + b) % 5 else "earth_d")
    s.box(-6, 1, -9, 5, 2, -3, "felt")
    s.box(6, 0, 2, 8, 3, 4, "iron_d")                                       # a pot
    s.line((-L // 2 - 1.5, 0.5, 3.5), (-L // 2 - 0.5, 26.5, 0.5), "wood_l")   # spear against the stick
    s.box(-L // 2 - 1, 27, 0, -L // 2 - 1, 30, 0, "steel")
    s.meta["canvas"] = {"kind": "lean", "L": L, "top": 19, "depth": 16, "salt": salt}
    return s


# ------------------------------------------------------------------ palisade

def palisade(salt=0, n=12):
    """A run of the palisade. Voxels: the thrown-up bank the stakes are rammed into, the two rails behind them on
    bracing posts, rope lashings, shore props. The stakes -- split trunks each its own height and lean, cut to a
    point with the fresh wood showing -- are the game's shaped mesh (valley_canvas.gd, the `canvas` spec's stakes:
    a faceted trunk is a few dozen vertices where a voxel stake was some two thousand). Lies along x; +z faces the
    town."""
    s = _m()
    gap = 5
    x0 = -(n * gap) // 2
    stakes = []
    for i in range(n):
        x = x0 + i * gap
        hgt = 34 + hash3(i, salt, 1, 5) % 9
        lean = ((hash3(i, salt, 2, 5) % 5) - 2) * 0.6
        stakes.append([x + 1.5, 1.5, hgt, lean, 1.5 + (hash3(i, salt, 3, 5) % 3) * 0.15])
        s.box(x, 9, -1, x + 2, 10, -1, "rope")                              # lashings
        s.box(x, 25, -1, x + 2, 26, -1, "rope")
    s.box(x0 - 1, 9, -2, x0 + n * gap, 10, -2, "wood")                       # rails behind
    s.box(x0 - 1, 25, -2, x0 + n * gap, 26, -2, "wood")
    for x in range(x0 - 1, x0 + n * gap + 1, 15):                           # bracing posts down to the bank
        s.box(x, 1, -2, x, 26, -2, "wood_d")
    s.box(x0 + n * gap, 1, -2, x0 + n * gap, 26, -2, "wood_d")
    for x in range(x0 - 2, x0 + n * gap + 2):                               # the bank the stakes are rammed into
        for z in range(-3, 5):
            hb = 2 - abs(z - 1) // 2
            if hb >= 0:
                s.box(x, max(0, hb - 1), z, x, hb, z, "earth" if (x + z + salt) % 5 else "earth_d")
    for k in range(3):                                                      # a shore prop behind every few stakes
        x = x0 + 3 + k * (n * gap // 3)
        s.line((x + 0.5, 0.5, -8.5), (x + 0.5, 25.5, -1.5), "wood_d")
        s.box(x - 1, 0, -10, x + 1, 0, -8, "earth_d")
    s.meta["canvas"] = {"kind": "stakes", "stakes": stakes}
    return s


# ------------------------------------------------------------------ engines

def trebuchet_frame():
    """The trebuchet's frame without its arm: two sole beams on four solid wheels' axles, A-frame uprights raking
    up to the axle bearings (iron), cross braces, the windlass with its spokes at the back, the trough the sling
    lies in, a pile of dressed stone shot. Origin on the ground under the axle; the arm's axle is the `axle`
    marker. Faces +z (the throw)."""
    s = _m()
    ax_y = 54
    for x in (-12, 11):                                                     # sole beams
        s.box(x, 6, -40, x + 1, 9, 39, "wood_d")
        s.box(x, 10, -40, x + 1, 10, 39, "wood")
    for z in (-36, -12, 12, 36):                                            # cross sills
        s.box(-12, 5, z, 12, 6, z + 1, "wood")
    for zx in (-30, 30):                                                    # the axle trees and four solid wheels
        s.box(-15, 7, zx, 14, 8, zx + 1, "wood_d")
        _wheels(s, ((-17, 8, zx), (17, 8, zx)))
    for x in (-12, 11):                                                     # the A-frames
        s.line((x + 0.5, 10.5, -22.5), (x + 0.5, ax_y - 0.5, -0.5), "wood_d")
        s.line((x + 0.5, 10.5, 22.5), (x + 0.5, ax_y - 0.5, 0.5), "wood_d")
        s.line((x + 1.5, 10.5, -22.5), (x + 1.5, ax_y - 0.5, -0.5), "wood")
        s.line((x + 1.5, 10.5, 22.5), (x + 1.5, ax_y - 0.5, 0.5), "wood")
        s.box(x, 11, -1, x + 1, ax_y - 1, 0, "wood_d")                     # king post
        s.box(x - 1, ax_y - 2, -2, x + 2, ax_y + 1, 1, "iron")             # bearing
        s.box(x, 28, -11, x + 1, 29, 10, "wood")                            # brace
    s.box(-11, ax_y - 1, -1, 10, ax_y, 0, "iron_d")                         # axle
    s.box(-11, 30, -1, 10, 31, 0, "wood")                                   # tie beam
    s.box(-10, 13, -38, 9, 14, -36, "wood_d")                               # windlass drum and its spokes
    for k in range(6):
        ang = k * math.pi / 3
        for x in (-10, 9):
            s.line((x + 0.5, 13.5, -37.0), (x + 0.5, 13.5 + math.sin(ang) * 7, -37.0 + math.cos(ang) * 7), "wood_l")
    s.box(-9, 14, -36, 8, 14, -30, "rope")                                   # the hauling rope wound on
    s.box(-4, 7, 4, 3, 7, 38, "wood_l")                                      # the sling trough on the sills
    s.box(-4, 8, 4, -4, 8, 38, "wood")
    s.box(3, 8, 4, 3, 8, 38, "wood")
    for (cx, cz, r) in ((-20, 44, 3.2), (-24, 40, 3.0), (-18, 39, 2.8), (-21, 41, 3.0)):   # stone shot by the frame
        s.blob((cx, r, cz), (r, r, r), "stone" if cz % 2 else "stone_l")
    s.box(-24, 0, 36, -16, 0, 46, "earth_d")
    s.box(-16, 0, 40, -12, 6, 41, "wood")                                    # joins the pile to the frame's sill
    s.markers = {"axle": (0, ax_y, 0)}
    return s


def trebuchet_arm():
    """The throwing arm about its axle (the origin): the long end along +z tapering to the sling's hook, the short end
    along -z ending at the counterweight's hinge, iron bands, and the sling's ropes and pouch hanging from the tip."""
    s = _m("station", "part")
    for z in range(-20, 72):
        t = max(0.0, z / 72.0)
        wd = 2 if z < 40 else 1
        hh = 2 if z < 20 else (1 if z < 56 else 0)
        s.box(-wd, -hh, z, wd - 1, hh, z, "wood_d" if z % 9 else "iron")
    s.box(-2, -2, -2, 1, 2, 1, "iron")                                       # the hub on the axle
    s.box(-3, -3, -21, 2, 2, -18, "iron")                                    # the hinge at the short end
    s.line((0.5, 0.5, 71.5), (0.5, -14.5, 66.5), "rope")                      # the sling
    s.line((-0.5, 0.5, 71.5), (-0.5, -14.5, 62.5), "rope")
    s.box(-2, -17, 61, 1, -14, 67, "leather")
    return s


def trebuchet_cw():
    """The counterweight hung from the arm's hinge (origin at the hinge pin): a timber box bound with iron at its
    corners, heaped with stones, on two iron hangers."""
    s = _m("station", "part")
    for x in (-8, 7):
        s.box(x, -10, -1, x, 0, 0, "iron")
    s.box(-8, -1, -1, 7, 0, 0, "iron")                                       # the hinge pin through the arm
    s.box(-8, -26, -8, 7, -10, 7, "wood")
    s.patches("wood", "wood_d", 30, 3, 9)
    for (x, z) in ((-8, -8), (7, -8), (-8, 7), (7, 7)):
        s.box(x, -26, z, x, -10, z, "iron_d")
    for y in (-24, -12):
        s.box(-8, y, -8, 7, y, 7, "iron_d")
    s.box(-7, -11, -7, 6, -10, 6, None)
    for (cx, cz) in ((-4, -3), (3, -4), (-2, 4), (4, 3), (0, 0)):
        s.blob((cx, -10.5, cz), (2.5, 2.2, 2.5), "stone" if cx % 2 else "stone_d")
    return s


def ram_shed():
    """The ram's housing (a 'cat'): a timber frame on six wheels' axles under a steep roof of overlapping wet hides
    against fire, open at the front where the log's iron head shows; the log hangs from it (ram_log, the game
    swings it). Origin on the ground under the middle; the log's chains hang from the `log` marker. Faces +z."""
    s = _m()
    w, L, h = 14, 38, 30
    for z in (-L + 4, -L // 3, L // 3, L - 6):                               # axle trees, and a solid wheel at each end
        s.box(-w - 3, 7, z, w + 2, 8, z + 1, "wood_d")
        _wheels(s, ((-w - 5, 8, z), (w + 4, 8, z)))
    for x in (-w, w - 1):                                                     # sills and uprights
        s.box(x, 6, -L, x, 8, L - 1, "wood_d")
        for z in range(-L, L, 12):
            s.box(x, 9, z, x, h - 8, z + 1, "wood")
        s.box(x, h - 8, -L, x, h - 7, L - 1, "wood_d")
    for x in (-w, w - 1):                                                     # rafters up to the ridge (the hides are
        for z in range(-L, L, 12):                                            # the game's shaped roof: `canvas`)
            s.line((x + 0.5, h - 7.5, z + 0.5), (0.5 if x < 0 else -0.5, h - 0.5, z + 0.5), "wood_d")
    s.box(-1, h - 9, -L + 2, 0, h - 7, L - 3, "wood")                         # the ridge beam the chains hang from
    for z in (-L + 2, 0, L - 3):
        s.box(-1, h - 7, z, 0, h, z, "wood_d")                                  # its king posts up to the roof
    s.meta["canvas"] = {"kind": "hide_roof", "w": w, "L": L, "h": h}
    s.markers = {"log": (0, h - 10, 0)}
    return s


def ram_log():
    """The ram: a trunk with its bark on, an iron-shod head (a ram's boss) on the +z end, iron bands, and two chains
    up to the housing's ridge beam. Origin at the ridge (the chains' tops), the log hanging under it."""
    s = _m("station", "part")
    for z in range(-34, 40):
        r = 3.2 if z < 30 else 3.6
        for (a, b, d) in disc_cells(r):
            mat = "bark" if (z // 5 + a) % 4 else "wood_d"
            if z % 14 == 0:
                mat = "iron"
            s.put(a, -16 + b, z, mat)
    s.blob((-0.0, -15.5, 40), (4.2, 4.2, 4.0), "iron_d")                     # the head
    s.blob((0.0, -15.5, 43), (2.5, 2.5, 2.2), "steel")
    for z in (-20, 20):                                                       # chains
        for y in range(-13, 1):
            s.put(0 if y % 2 else -1, y, z, "iron")
            s.put(-1 if y % 2 else 0, y, z, "iron")
    return s


def rubble(salt=0):
    """A breach's spill: dressed ashlar blocks fallen as blocks (some whole, some broken across, one tipped on its
    edge), a face of the wall's coursed facing still bonded on a big fragment, mortar dust and small stuff between,
    a split beam from the wall walk. One piece on y = 0."""
    s = _m()
    rng = lambda i, k, m: hash3(i, salt, k, 13) % m
    for (a, b, d) in disc_cells(16.0):                                        # the dust and small stuff
        if d < 16 - rng(a, b, 4) and rng(a // 3, b // 3, 7) < 5:
            s.put(a, 0, b, "mortar" if rng(a // 2, b // 2, 5) else "stone_d")
    for i in range(14):
        bw, bh, bd = 6 + rng(i, 1, 4), 3 + rng(i, 2, 2), 4 + rng(i, 3, 3)
        cx = rng(i, 4, 30) - 15
        cz = rng(i, 5, 30) - 15
        stack = 1 + (rng(i, 6, 3) if abs(cx) + abs(cz) < 14 else 0) * 3
        tip = rng(i, 7, 5) == 0
        if tip:
            bw, bh = bh, bw
        broken = rng(i, 8, 3) == 0
        for x in range(cx, cx + bw):
            for y in range(stack, stack + bh):
                for z in range(cz, cz + bd):
                    if broken and x - cx + y - stack > bw:
                        continue                                              # broken across
                    edge = x in (cx, cx + bw - 1) or y == stack + bh - 1
                    s.put(x, y, z, "stone_l" if edge and (x + z) % 3 else ("stone" if (i + salt) % 3 else "stone_d"))
        for x in range(cx, cx + bw):                                          # a mortar bed under it to the dust
            for z in range(cz, cz + bd):
                for y in range(0, stack):
                    if y == 0 or x in (cx, cx + bw - 1) or z in (cz, cz + bd - 1):
                        s.put(x, y, z, "mortar")
    for x in range(-9, 8):                                                    # the bonded facing fragment
        for y in range(1, 9):
            course = y // 2
            joint = (x + (3 if course % 2 else 0)) % 6 == 0 or y % 2 == 0
            s.put(x, y + (x + 9) // 4, 9, "mortar" if joint else "stone")
            s.put(x, y + (x + 9) // 4, 10, "stone_d")
    s.drop_crumbs(300)                                                        # a block that fell clear of the heap
    s.line((-14.5, 1.5, -10.5), (10.5, 9.5, -4.5), "char_l")                  # the split beam, scorched
    s.line((-14.5, 2.5, -9.5), (10.5, 10.5, -3.5), "wood_d")
    return s


def camp_fire():
    """The camp's cook-fire: a ring of fire-blackened stones, split logs burning in a star with embers glowing in the
    heart, a tripod of green poles with a pot on its chain, a log to sit on, a stack of cut wood. The light and the
    smoke are the game's (the `fire` marker)."""
    s = _m()
    for (a, b, d) in disc_cells(16.0):
        s.put(a, 0, b, "ash" if d < 7 else ("earth" if (a + b) % 4 else "earth_d"))
    for k in range(10):
        ang = k * 2 * math.pi / 10
        x, z = int(round(math.cos(ang) * 6.5)), int(round(math.sin(ang) * 6.5))
        s.box(x - 1, 1, z - 1, x, 2 + k % 2, z, "char_l" if k % 3 else "stone_d")
    for k in range(5):
        ang = k * 2 * math.pi / 5 + 0.3
        s.line((math.cos(ang) * 1.0 + 0.5, 1.5, math.sin(ang) * 1.0 + 0.5), (math.cos(ang) * 5.5, 2.5, math.sin(ang) * 5.5), "char")
    s.box(-1, 1, -1, 0, 2, 0, "ember")
    s.box(-1, 3, -1, -1, 3, -1, "ember")
    s.box(1, 1, 0, 1, 1, 0, "ember")
    for k in range(3):                                                        # the tripod
        ang = k * 2 * math.pi / 3 + 0.5
        s.line((math.cos(ang) * 9.5, 0.5, math.sin(ang) * 9.5), (0.5, 22.5, 0.5), "bark")
    s.box(0, 14, 0, 0, 22, 0, "iron_d")                                       # the chain, the pot
    s.blob((0.5, 11.0, 0.5), (3.4, 3.0, 3.4), "iron_d")
    s.box(-2, 13, -2, 2, 13, 2, "soup")
    s.box(-3, 1, 12, 3, 4, 18, "bark")                                        # a log to sit on
    s.box(-3, 4, 12, 3, 4, 18, "cut")
    for k in range(6):                                                        # cut wood stacked
        s.box(10 + (k % 3) * 2, 1 + (k // 3) * 2, -14, 11 + (k % 3) * 2, 2 + (k // 3) * 2, -8, "cut" if k % 2 else "wood")
    s.markers = {"fire": (0, 4, 0)}
    return s


# ------------------------------------------------------------------ craft: the yard kitchen's hearth, the still

def yard_hearth():
    """The Flagon's yard hearth: a waist-high bed of laid stone with a fire well, a fire of split logs glowing in it,
    an iron crane on its post swung over with a hanging pot, a griddle on the side, a smoke hood of daubed wattle on
    two posts, a bucket and a stack of wood. Faces +z (the cook stands in front). The light and smoke are the game's
    (`fire` marker)."""
    s = _m()
    for x in range(-14, 14):                                                  # the stone bed, coursed
        for z in range(-10, 8):
            for y in range(0, 12):
                if -8 <= x < 8 and -5 <= z < 4 and y >= 7:
                    continue                                                  # the fire well
                joint = (x + (2 if (y // 2) % 2 else 0)) % 5 == 0 or y % 2 == 1
                s.put(x, y, z, "mortar" if joint and (x in (-14, 13) or z in (-10, 7)) else ("stone" if (x * 3 + y + z) % 4 else "stone_d"))
    s.box(-7, 7, -4, 6, 7, 2, "ash")
    for k in range(4):
        ang = k * math.pi / 2 + 0.4
        s.line((math.cos(ang) * 1.0, 8.5, math.sin(ang) * 1.0 - 1.0), (math.cos(ang) * 5.5, 9.5, math.sin(ang) * 3.0 - 1.0), "char")
    s.box(-1, 8, -2, 0, 9, -1, "ember")
    s.box(1, 8, -1, 1, 8, 0, "ember")
    s.box(-2, 10, -2, -2, 10, -2, "ember")
    post(s, 12, -8, 34, "iron_d", w=1, y0=12)                                 # the crane post and its arm
    s.box(-1, 42, -8, 12, 42, -8, "iron_d")
    s.line((12.5, 36.5, -7.5), (4.5, 41.5, -7.5), "iron_d")
    s.box(0, 30, -8, 0, 41, -8, "iron")                                       # the pot hook, the pot
    s.blob((0.5, 26.0, -7.5), (4.2, 4.0, 4.2), "iron_d")
    s.box(-3, 29, -11, 3, 29, -4, "soup")
    s.box(-13, 12, -8, -9, 12, 4, "iron")                                      # the griddle, a loaf on it
    s.box(-12, 13, -4, -10, 14, -1, "loaf")
    for x in (-14, 13):                                                       # the hood: two posts, a daubed wattle cowl
        post(s, x, -10, 50, "wood_d", w=1, y0=12)
    for y in range(44, 62):
        t = (y - 44) / 18.0
        hw = int(round(15 - 9 * t))
        hd = int(round(9 - 5 * t))
        for x in range(-hw, hw):
            for z in range(-10 - 0, -10 + 2 * hd):
                if x in (-hw, hw - 1) or z in (-10, -10 + 2 * hd - 1):
                    s.put(x, y, z, "mud" if (x + y) % 5 else "mud_d")
    s.box(-15, 44, -11, 14, 44, 8, "wood_d")                                  # the hood's rim beam
    s.box(-12, 0, 8, -9, 6, 11, "wood")                                        # the bucket against the bed
    s.box(-11, 6, 9, -10, 6, 10, "water")
    for k in range(8):                                                          # split wood stacked against the bed
        s.box(14 + (k % 2) * 2, (k // 2) * 2, -8, 15 + (k % 2) * 2, 1 + (k // 2) * 2, 4, "cut" if k % 3 else "wood")
    s.markers = {"fire": (0, 10, -1), "use": (0, 0, 16)}
    return s


def still():
    """The wise-woman's still, its body (1/16 m cells): a brick furnace in courses with an ember-lit stoke mouth under
    an iron lintel, the worm tub of staves and iron hoops brimming with water toward -x, an earthen jar under the
    spout, a brick footing between. The copper is `still_copper`, in fine cells, placed with it. Faces +z; the steam
    over the tub and the furnace's glow are the game's (`steam`, `fire` markers)."""
    s = _m()
    for (a, b, d) in disc_cells(6.5):                                         # the furnace
        for y in range(0, 11):
            if d > 5.0 or y < 2:
                joint = y % 3 == 2 or ((int(math.degrees(math.atan2(b, a))) // 20 + (y // 3)) % 2 == 0 and d > 6.0)
                s.put(a, y, b, "brick_d" if joint else "brick")
    for y in range(2, 6):                                                     # the stoke mouth, embers in it
        for x in range(-2, 2):
            for z in range(4, 7):
                s.put(x, y, z, None)
    s.box(-2, 1, 3, 1, 1, 5, "ash")
    s.box(-1, 2, 4, 0, 2, 5, "ember")
    s.box(-2, 6, 6, 1, 6, 6, "iron_d")                                        # the lintel
    for (a, b, d) in disc_cells(5.6):                                         # the pot's seat
        s.put(a, 10, b, "brick_d")
    cx = -19                                                                  # the worm tub
    for (a, b, d) in disc_cells(6.0, 5.0):
        ang = math.atan2(b, a)
        for y in range(0, 17):
            hoop = y in (2, 14)
            s.put(cx + a, y, b, "iron_d" if hoop else ("wood" if int((ang + math.pi) * 3) % 2 else "wood_l"))
    for (a, b, d) in disc_cells(5.0):
        s.put(cx + a, 0, b, "wood_d")
        s.put(cx + a, 15, b, "water")
    s.blob((cx + 10.5, 2.5, 0.5), (2.2, 2.5, 2.2), "jar")                     # the jar under the spout
    s.box(cx + 10, 5, 0, cx + 11, 5, 0, "earth_d")
    s.box(cx + 5, 0, -1, -5, 0, 1, "brick_d")                                 # the footing joins tub and furnace
    s.markers = {"steam": (cx, 17, 0), "fire": (0, 3, 6)}
    return s


def still_copper():
    """The still's copper in fine cells (1/32 m; meta cell 0.5): the onion-shaped pot on its seat over the furnace,
    its seams riveted and going green at the foot, the cap sealed with a rope of dough, the swan neck reaching over
    to the worm tub, the coil spiralling down through the water (its turns show above it) and out through the tub's
    wall to a spout over the jar. Same origin as `still` (the furnace's centre on the ground)."""
    s = _m("station", "air", cell=0.5)
    s.meta["rests_on"] = "still"
    s.blob((0.5, 33.0, 0.5), (12.5, 12.0, 12.5),
           lambda nx, ny, nz: "copper_d" if (int((nx + 1) * 8) % 4 == 0 or abs(ny) < 0.08) else ("verdigris" if ny < -0.7 else "copper"))
    for y in range(44, 50):                                                   # the cap, sealed
        rr = 7.0 - (y - 44) * 0.6
        for (a, b, d) in disc_cells(rr):
            s.put(a, y, b, "copper")
    for (a, b, d) in disc_cells(7.6, 6.4):
        s.put(a, 44, b, "loaf")
    cx = -38                                                                  # the tub's middle (2 x the body's -19)
    pts = []                                                                  # the swan neck
    for k in range(25):
        t = k / 24.0
        pts.append((0.5 + t * (cx + 7.0), 49.5 + math.sin(t * math.pi) * 8.0 - t * 9.0, 0.5))
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        for dy in (0, 1):
            s.line((a[0], a[1] + dy, a[2]), (b[0], b[1] + dy, b[2]), "copper")
            s.line((a[0], a[1] + dy, a[2] + 1), (b[0], b[1] + dy, b[2] + 1), "copper_d")
    s.box(cx + 6, 34, -1, cx + 7, int(pts[-1][1]) + 1, 0, "copper")          # down into the coil
    last = None
    for k in range(121):                                                      # the coil
        t = k / 120.0
        ang = t * 2 * math.pi * 4
        x = int(math.floor(cx + 0.5 + math.cos(ang) * 6.5))
        y = int(34.0 - t * 28.0)
        z = int(math.floor(0.5 + math.sin(ang) * 6.5))
        s.box(x, y, z, x + 1, y + 1, z + 1, "copper")
        if last is not None:
            s.line((last[0] + 0.5, last[1] + 0.5, last[2] + 0.5), (x + 0.5, y + 0.5, z + 0.5), "copper")
        last = (x, y, z)
    s.line((last[0] + 0.5, last[1] + 0.5, last[2] + 0.5), (cx + 20.5, 8.5, 0.5), "copper")   # out through the wall
    s.box(cx + 18, 6, 0, cx + 21, 8, 1, "copper_d")                           # the spout's lip over the jar
    return s


def build():
    out = {
        "siege_tent_ridge_a": tent_ridge(0), "siege_tent_ridge_b": tent_ridge(1), "siege_tent_ridge_c": tent_ridge(2),
        "siege_tent_ridge_d": tent_ridge(4), "siege_tent_bell": tent_bell(3), "siege_tent_lord": tent_bell(5, True),
        "siege_lean_to_a": lean_to(0), "siege_lean_to_b": lean_to(3),
        "siege_palisade_a": palisade(0), "siege_palisade_b": palisade(1, 11), "siege_palisade_c": palisade(2, 13),
        "trebuchet_frame": trebuchet_frame(), "trebuchet_arm": trebuchet_arm(), "trebuchet_cw": trebuchet_cw(),
        "ram_shed": ram_shed(), "ram_log": ram_log(),
        "breach_rubble_a": rubble(0), "breach_rubble_b": rubble(1), "breach_rubble_c": rubble(2),
        "camp_fire": camp_fire(),
        "yard_hearth": yard_hearth(), "still": still(), "still_copper": still_copper(),
    }
    for m in out.values():
        m.drop_crumbs()
    return out


# The engines at rest, as the game first stands them (the arm level, the counterweight hung under its hinge, the log
# on its chains under the ridge); the game then swings arm_xf / cw / log itself (valley_siege_props.gd).
ASSEMBLIES = {
    "trebuchet": [("trebuchet_frame", (0, 0, 0)), ("trebuchet_arm", (0, 54, 0)), ("trebuchet_cw", (0, 54, -20))],
    "siege_ram": [("ram_shed", (0, 0, 0)), ("ram_log", (0, 20, 0))],
}
