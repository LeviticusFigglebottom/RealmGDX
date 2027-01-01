"""Lane play-review: grounded models for what the cloud lanes placed with plain boxes and capsules, 1 voxel = 1/16 m.

Camps (tent, palisade, trebuchet, ram, banners, rubble), the law (the lock-up), the square (the wanted post, the
planter, the dice table), Wade's hire board, and what marks a wild place by its nature (a gibbet, an altar, a barrow's
mouth, a ruined tower's stump, a hut, a mine's mouth, a fairy ring, a waycairn, a field of old spears, a den, a wallow,
a warren, reeds). Same moves and rules as aip_stations.py: front toward +z, each board its own tone, one dark seam."""
import math

from aip_sculpt import Sculpt, components, hash3
from aip_stations import PAL as STATIONS_PAL, _ashlar, ground_patch
from aip_things import _barrel_at, boards, disc_cells

PAL = dict(STATIONS_PAL)
PAL.update({
    "mourn": ("#232126", "CLOTH"), "mourn_d": ("#18161a", "CLOTH"),
    "blue": ("#2f4358", "CLOTH"), "blue_d": ("#243447", "CLOTH"), "grey": ("#6a6c6c", "CLOTH"), "grey_d": ("#55585a", "CLOTH"),
    "bark": ("#4d3b2a", "WOOD"), "bark_d": ("#3a2c1f", "WOOD"), "dark": ("#15120f", "MATTE"), "turf": ("#55683a", "LEAF"),
    "turf_d": ("#465830", "LEAF"), "cap": ("#8a3b30", "MATTE"), "reed": ("#7d8449", "LEAF"), "reed_d": ("#646c3a", "LEAF"),
    "thatch": ("#8f7c4a", "LEAF"), "thatch_d": ("#78673c", "LEAF"), "earth": ("#5d4a35", "SOIL"), "earth_d": ("#4a3a29", "SOIL"),
    "blood": ("#4a1f1b", "MATTE"), "daub": ("#a3916c", "MATTE"), "daub_d": ("#8f7e5c", "MATTE"),
})


def _place():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


def _one_piece(s):
    """Drops what floats loose of the main piece (a mushroom cap's stray voxel, a boulder's crumb)."""
    parts = sorted(components(s.cells), key=len, reverse=True)
    for part in parts[1:]:
        for c in part:
            s.cells.pop(c, None)
    return s


# ------------------------------------------------------------------ camps

def camp_tent():
    """A soldier's ridge tent, 2.8 m wide, 2.4 m high, 3.6 m long: weathered canvas on a ridge pole, the front flaps
    tied back on a dark inside with a bedroll in it, guy ropes to pegs at the sides."""
    s = _place()
    h, half, z0, z1 = 37, 22, -28, 27
    s.box(-half, 0, z0, half - 1, 0, z1, "straw_d")                        # the straw floor ties it together
    for z in range(z0, z1 + 1):
        for y in range(0, h + 1):
            w = max(1, int(round(half * (1.0 - y / float(h)) - 1.2 * math.sin(math.pi * y / h))))
            tone = "canvas_s" if (z - z0) % 14 == 13 else ("canvas_d" if y < 3 or hash3(z // 7, y // 9, 1, 5) % 7 == 0 else "canvas")
            s.box(-w, y, z, -w + 1, y, z, tone)
            s.box(w - 2, y, z, w - 1, y, z, tone)
    s.box(-1, h - 2, z0 - 2, 0, h - 1, z1 + 2, "wood_d")                   # the ridge pole
    s.box(-1, 0, z0 - 1, 0, h - 1, z0 - 1, "wood_d")                       # the back stands on a pole, the front on a pair of
    for y in range(0, h):                                                  # legs along the cloth: the way in is clear to walk
        w = max(1, int(round(half * (1.0 - y / float(h)) - 1.2 * math.sin(math.pi * y / h))))
        s.box(-w, y, z1 + 1, -w + 1, y, z1 + 1, "wood_d")
        s.box(w - 2, y, z1 + 1, w - 1, y, z1 + 1, "wood_d")
    for y in range(0, h - 2):                                              # the back wall, and the front flaps tied back
        w = max(1, int(round(half * (1.0 - y / float(h)) - 1.2 * math.sin(math.pi * y / h))))
        s.box(-w, y, z0, w - 1, y, z0, "canvas_d" if y % 9 else "canvas_s")
        gap = max(0, (w - 5 + (y > 8) + (y > 13)) if y < 16 else (w - 2 if y < 30 else 0))
        if w > gap:
            s.box(-w, y, z1, -gap - 1, y, z1, "canvas")
            s.box(gap, y, z1, w - 1, y, z1, "canvas")
    s.box(-13, 1, -20, -6, 3, 2, "red_s")                                  # a bedroll
    s.box(-13, 1, -20, -6, 4, -15, "sack")
    for z in (-24, 0, 24):                                                 # guys and pegs
        for sg in (-1, 1):
            s.line((sg * 14.0, 12.5, z + 0.5), (sg * 29.0, 0.5, z + 0.5), "rope")
            x = 28 if sg > 0 else -29
            s.box(x, 0, z, x, 2, z, "wood_d")
    s.markers = {"use": (0, 0, 34)}
    return s


def palisade():
    """Two metres of field palisade: sharpened stakes of uneven height lashed to a rail, set in a low bank. Along x."""
    s = _place()
    for x in range(-18, 18):
        for z in range(-5, 6):
            if abs(z) < 5 - (hash3(x // 3, 0, z, 4) % 2):
                s.put(x, 0, z, "earth" if hash3(x // 2, 1, z // 2, 6) % 3 else "earth_d")
            if abs(z) < 3:
                s.put(x, 1, z, "earth")
    for k in range(6):
        x = -17 + k * 6
        h = 33 + hash3(k, 2, 0, 9) % 7
        s.box(x, 1, -1, x + 2, h, 1, "bark" if k % 2 else "bark_d")
        s.box(x, h + 1, 0, x + 2, h + 2, 0, "wood_l")
        s.box(x + 1, h + 1, -1, x + 1, h + 4, 0, "wood_l")
        s.box(x, 20, 3, x + 2, 24, 3, "rope")
    s.box(-18, 21, 2, 17, 23, 2, "wood_d")
    return s


def trebuchet():
    """A counterweight trebuchet at rest: a sledge of squared beams, two braced trestles, the long arm drawn down to
    the back with its sling, a slatted box of stones for a counterweight. Throws toward +z."""
    s = _place()
    for x in (-14, 11):                                                    # the sledge
        s.box(x, 0, -46, x + 2, 3, 40, "wood_d")
    for z in (-42, -14, 12, 36):
        s.box(-14, 1, z, 13, 3, z + 2, "wood")
    s.box(-3, 3, -42, 2, 4, 20, "wood_l")                                  # the runway
    for x in (-13, 11):                                                    # the trestles
        for dz in (-19, 19):
            for ox in (0, 1):
                s.line((x + ox + 0.5, 3.5, dz + 0.5), (x + ox + 0.5, 46.5, 0.5), "wood" if ox else "wood_d")
                s.line((x + ox + 0.5, 3.5, dz + 1.5), (x + ox + 0.5, 46.5, 1.5), "wood")
        s.box(x, 3, 0, x + 1, 48, 1, "wood_d")
        s.box(x, 22, -10, x + 1, 23, 10, "wood")
    s.box(-15, 46, 0, 14, 47, 1, "iron")                                   # the axle
    a, b = (58.0, 14.0), (8.0, -46.0)                                      # the arm (y, z): short end forward and up
    for ox in (-2, -1, 0, 1):
        for oy in (0, 1, 2):
            s.line((ox + 0.5, a[0] + oy, a[1]), (ox + 0.5, b[0] + oy, b[1]), "wood_l" if oy == 2 else "wood")
    s.box(-7, 30, 9, 6, 45, 20, "wood_d")                                  # the counterweight
    s.box(-6, 40, 10, 5, 46, 19, "stone_d")
    s.blob((-2.0, 46.0, 14.0), (3.5, 2.5, 3.5), "stone")
    s.blob((3.0, 46.0, 15.0), (2.5, 2.0, 3.0), "stone")
    for y in (33, 38):
        s.box(-7, y, 20, 6, y, 20, "iron")
    s.box(-1, 45, 14, 0, 58, 15, "iron")
    s.line((0.5, 8.5, -45.5), (0.5, 5.5, -30.5), "rope")                   # the sling and its stone
    s.blob((0.0, 7.0, -27.0), (3.0, 3.0, 3.0), "stone")
    s.box(14, 0, -20, 24, 1, -11, "earth")                                 # shot ready beside it
    s.blob((18.5, 3.5, -17.0), (3.0, 3.0, 3.0), "stone_d")
    s.blob((21.0, 3.5, -13.5), (2.6, 2.8, 2.6), "stone")
    return s


def ram_shed():
    """A covered ram: an iron-shod trunk slung on ropes under a hide-covered roof, on four solid wheels. Drives +z."""
    s = _place()
    for x in (-13, 11):
        s.box(x, 6, -34, x + 1, 8, 33, "wood_d")
        for z in (-32, -11, 10, 31):
            s.box(x, 6, z, x + 1, 25, z + 1, "wood")
        s.box(x, 25, -36, x + 1, 26, 35, "wood_d")
    for z in (-32, -11, 10, 31):
        s.box(-13, 6, z, 12, 7, z + 1, "wood")
    for z in range(-37, 37):                                               # the roof: hides over boards
        for k in range(0, 15):
            y = 26 + k
            tone = "leather" if hash3(z // 9, k // 5, 2, 8) % 3 else "felt"
            s.box(-15 + k, y, z, -13 + k, y, z, tone)
            s.box(12 - k, y, z, 14 - k, y, z, tone)
        s.box(-1, 40, z, 0, 41, z, "wood_d")
    for (a, b, d) in disc_cells(3.6):                                      # the trunk
        s.box(a, 15 + b, -30, a, 15 + b, 40, "bark" if (a + b) % 3 else "bark_d")
    for (a, b, d) in disc_cells(4.6):
        s.box(a, 15 + b, 41, a, 15 + b, 46, "iron" if d > 2 else "iron_d")
    for z in (-20, 20):                                                    # slung from two cross-beams
        s.box(-14, 29, z, 13, 30, z, "wood")
        s.box(-5, 11, z, 4, 11, z, "rope")
        for x in (-5, 4):
            s.box(x, 11, z, x, 29, z, "rope")
    for x0, x1 in ((-17, -14), (13, 16)):                                  # the wheels
        for z in (-22, 21):
            for (a, b, d) in disc_cells(7.0):
                s.box(x0, 7 + a, z + b, x1, 7 + a, z + b, "iron_d" if d > 6 else ("wood_d" if (a // 3) % 2 else "wood"))
    return s


def _banner(cloth, dark, device):
    s = _place()
    for (a, b, d) in disc_cells(4.0):
        s.put(a, 0, b, "earth_d")
        if d < 2.6:
            s.put(a, 1, b, "stone_d")
    s.box(-1, 0, -1, 0, 61, 0, "wood_d")
    s.box(-8, 58, 0, 7, 59, 0, "wood")                                     # the yard the cloth hangs from
    s.box(-9, 58, 0, -9, 59, 0, "brass")
    s.box(8, 58, 0, 8, 59, 0, "brass")
    for y in range(26, 58):
        tail = 32 - y
        for x in range(-7, 7):
            if tail > 0 and abs(x + 0.5) < tail:                           # a swallow tail
                continue
            edge = y == 57 or x in (-7, 6)
            s.put(x, y, 1, "gold" if edge else (dark if (x + 7) % 5 == 4 else cloth))
    for (x, y) in device:
        s.put(x, y, 1, "gold")
        s.put(-1 - x, y, 1, "gold")
    s.box(-7, 58, 1, 6, 58, 1, "gold")
    s.markers = {"use": (0, 0, 16)}
    return s


TOWER = ([(x, y) for x in (0, 1) for y in range(38, 50)] + [(2, y) for y in range(38, 41)] + [(3, 38), (3, 39), (2, 50), (2, 49), (0, 51), (2, 51)])
CHEVRON = [(k, 47 - k + j) for k in range(0, 6) for j in range(0, 3)] + [(k, 40 - k + j) for k in range(0, 6) for j in range(0, 2)]
HELM = [(k, y) for k in range(0, 4) for y in range(40, 49) if not (y == 45 and k < 3)] + [(0, 49), (1, 49), (0, 50)]


def rubble():
    """A breach's spill: broken ashlar and mortar tumbled in a fan, one course still holding together."""
    s = _place()
    for (a, b, d) in disc_cells(17.0):
        if d < 14 or hash3(a // 2, 0, b // 2, 3) % 3:
            s.put(a, 0, b, "ash" if hash3(a // 3, 0, b // 3, 7) % 3 else "stone_d")
    for k in range(26):
        ang = k * 2.4
        r = 1.5 + 12.0 * ((k * 7) % 26) / 26.0
        w, h, ln = 2 + hash3(k, 1, 0, 1) % 3, 2 + hash3(k, 2, 0, 1) % 2, 2 + hash3(k, 3, 0, 1) % 3
        x, z = int(math.cos(ang) * r), int(math.sin(ang) * r)
        top = max(0, int(9 - r * 0.7))
        s.box(x, 0, z, x + w, top + h, z + ln, "stone" if k % 3 else "stone_d")
    _ashlar(s, -9, 3, 0, 13, -3, 1, salt=5)
    s.box(-9, 14, -3, -5, 15, 1, "stone")
    s.line((6.5, 0.5, 6.5), (13.5, 10.5, -2.5), "char_l")
    return s


def siege_ladder():
    """A scaling ladder leaning on a wall behind it (-z): two ash poles on a prop, lashed rungs, iron hooks over the top."""
    s = _place()
    for x in (-5, 5):
        s.line((x + 0.5, 0.5, 14.5), (x + 0.5, 62.5, 0.5), "wood_l")
        s.line((x + 0.5, 0.5, 15.5), (x + 0.5, 62.5, 1.5), "wood")
        s.box(x, 62, -2, x, 63, 0, "iron_d")
        s.box(x, 0, 14, x, 1, 16, "iron_d")
        s.line((x + 0.5, 0.5, 0.5), (x + 0.5, 30.5, 7.5), "wood_d")            # the prop that holds it while men are on it
    for k in range(12):
        y = 4 + k * 5
        z = int(round(14.5 - 14.0 * y / 62.0))
        s.box(-6, y, z, 6, y, z, "wood_d")
        for x in (-6, 6):
            s.box(x, y, z, x, y + 1, z, "rope")
    return s


# ------------------------------------------------------------------ the town

def lockup():
    """The road watch's lock-up: a timber cage 3.8 m square on a boarded sill, upright bars close enough to hold a
    man, a barred gate at the front (+z) with an iron hasp, a shingled roof over the back half, straw and a bucket."""
    s = _place()
    h, r = 38, 30
    s.box(-r, 0, -r, r - 1, 0, r - 1, "earth")
    for (a, b, d) in disc_cells(17.0):
        s.put(a - 6, 0, b - 8, "straw" if hash3(a // 2, 0, b, 3) % 3 else "straw_d")
    for (x0, z0, x1, z1) in ((-r, -r, r - 1, -r + 1), (-r, r - 2, r - 1, r - 1), (-r, -r, -r + 1, r - 1), (r - 2, -r, r - 1, r - 1)):
        s.box(x0, 0, z0, x1, 2, z1, "wood_d")                              # sill
        s.box(x0, h - 2, z0, x1, h, z1, "wood_d")                          # head
        s.box(x0, 19, z0, x1, 20, z1, "wood")                              # middle rail
    for i in range(0, 13):                                                 # the bars
        p = -r + i * 5 - (1 if i == 12 else 0)
        for (x, z) in ((p, -r), (p, r - 1), (-r, p), (r - 1, p)):
            s.box(x, 0, z, x, h, z, "wood_l" if i % 3 == 1 else "wood")
    for (x, z) in ((-r, -r), (r - 3, -r), (-r, r - 3), (r - 3, r - 3)):
        s.box(x, 0, z, x + 2, h + 2, z + 2, "wood_d")
    for x in (-10, 9):                                                     # the gate's posts and its iron
        s.box(x - 1, 0, r - 2, x + 1, h, r, "wood_d")
    for y in (9, 28):
        s.box(-9, y, r, 8, y + 1, r, "iron")
    s.box(5, 17, r, 9, 22, r + 1, "iron")
    s.box(6, 13, r + 1, 8, 17, r + 1, "brass")
    for (x, z) in ((-r, -r), (r - 3, -r), (-r, 0), (r - 3, 0)):            # the roof's posts
        s.box(x, h, z, x + 2, h + 4 + (z + r) // 8, z + 2, "wood_d")
    for z in range(-r - 2, 5):                                             # the shed roof over the back half
        y = h + 3 + (z + r + 2) // 8
        s.box(-r - 2, y, z, r + 1, y + 1, z, ("wood_d", "wood", "wood_l")[hash3((z + r + 2) // 4, 0, 0, 2) % 3] if (z + r + 2) % 4 else "seam")
    s.box(-24, 1, -26, -8, 8, -20, "wood")                                 # a plank bed
    s.box(-24, 9, -26, -8, 9, -20, "sack_d")
    s.box(20, 1, -24, 24, 6, -20, "wood_d")                                # the bucket
    s.markers = {"use": (0, 0, 40)}
    return s


def wanted_post():
    """The watch's wanted board: a boarded panel on two posts under a pent roof, three bills with a face drawn on
    each, one torn, the realm's red seal."""
    s = _place()
    for x in (-12, 10):
        s.box(x, 0, -1, x + 1, 33, 0, "wood_d")
        s.box(x - 1, 0, -2, x + 2, 1, 1, "stone_d")
    s.box(-11, 0, -1, 10, 0, 0, "earth")
    boards(s, -11, 11, 1, 10, 29, 1, 1, 5, 4)
    s.box(-12, 11, 0, 11, 12, 0, "wood_d")
    s.box(-12, 28, 0, 11, 29, 0, "wood_d")
    for (x0, y0, w, h) in ((-10, 14, 6, 13), (-3, 16, 6, 11), (4, 13, 6, 14)):
        s.box(x0, y0, 2, x0 + w - 1, y0 + h - 1, 2, "page" if x0 != -3 else "map_d")
        s.box(x0 + 1, y0 + h - 7, 2, x0 + w - 2, y0 + h - 3, 2, "ink")     # the face
        s.box(x0 + 2, y0 + h - 5, 2, x0 + w - 3, y0 + h - 4, 2, "map_d")
        s.box(x0 + 1, y0 + h - 2, 2, x0 + w - 2, y0 + h - 2, 2, "red")     # the word over it
        s.box(x0 + 1, y0 + 2, 2, x0 + w - 2, y0 + 2, 2, "ink")
        s.box(x0 + 1, y0 + 4, 2, x0 + w - 3, y0 + 4, 2, "ink")
    s.box(9, 13, 2, 9, 14, 2, None)
    s.box(7, 14, 3, 8, 15, 3, "wine")
    for k in range(4):                                                     # the pent roof
        s.box(-15, 33 + k, 4 - k * 2, 14, 33 + k, 6 - k * 2, "wood" if k % 2 else "wood_d")
    s.box(-15, 33, -2, 14, 33, 3, "wood_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def planter():
    """A door-side planter: a boarded trough of herbs and marigolds, a sprig hanging over the lip. Along x."""
    s = _place()
    boards(s, -8, 0, -3, 7, 4, 2, 1, 2, 3)
    s.box(-8, 4, -3, 7, 4, 2, "wood_l")
    s.box(-7, 4, -2, 6, 4, 1, "earth_d")
    for k, (x, r, m) in enumerate(((-5.5, 2.4, "herb"), (-1.5, 2.8, "herb_d"), (2.5, 2.4, "sage"), (5.5, 2.0, "herb"))):
        s.blob((x, 6.0, -0.2), (r, r + 0.6, 2.2), m)
        s.put(int(math.floor(x)), 8, 0, "flower" if k % 2 else "lavender")
        s.put(int(math.floor(x)), 7, 0, m)
        s.put(int(math.floor(x)), 6, 2, "lavender" if k % 2 else "flower")
        s.put(int(math.floor(x)), 6, 1, m)
    s.box(-3, 3, 3, -2, 6, 3, "herb_d")
    s.box(-3, 5, 2, -2, 6, 2, "herb_d")
    return s


def dice_table():
    """The Flagon's dice: a round board on a cask, a leather cup, three bone dice, a few coppers and a tankard."""
    s = _place()
    _barrel_at(s, 0, 0, 0, r=5, h=11)
    s.box(-3, 10, -3, 2, 10, 2, "wood_d")
    for (a, b, d) in disc_cells(9.5):
        s.put(a, 11, b, "wood_d" if d > 8.4 else ("wood_l" if (a // 4) % 2 else "wood"))
    s.box(-5, 12, -3, -3, 15, -1, "leather")
    s.put(-4, 15, -2, None)
    for (x, z) in ((1, 1), (3, 3), (0, 4)):
        s.put(x, 12, z, "bone")
    for (x, z) in ((5, -3), (6, -3), (5, -4)):
        s.put(x, 12, z, "brass")
    s.box(-6, 12, 3, -5, 14, 4, "wood_d")
    return s


def boat_hire():
    """Wade's hire board by the jetty: a mooring post with a hanging sign of a painted skiff, a coil of rope on its
    peg, two oars leaning."""
    s = _place()
    for (a, b, d) in disc_cells(9.0):
        if d < 7.5 or hash3(a // 2, 0, b // 2, 1) % 2:
            s.put(a, 0, b, "mud")
    s.box(-1, 0, -1, 1, 36, 1, "bark")
    s.box(-1, 37, -1, 1, 37, 1, "bark_d")
    s.box(2, 33, 0, 15, 34, 0, "wood_d")                                   # the arm
    s.line((2.5, 26.5, 0.5), (9.5, 32.5, 0.5), "iron")
    for x in (4, 13):
        s.box(x, 30, 0, x, 32, 0, "iron")
    boards(s, 2, 19, 0, 15, 29, 0, 1, 4, 2)
    s.box(5, 22, 1, 12, 22, 1, "page")                                     # the skiff
    s.box(4, 23, 1, 13, 24, 1, "page")
    s.put(3, 25, 1, "page")
    s.put(14, 25, 1, "page")
    s.box(8, 25, 1, 8, 27, 1, "red")
    s.box(3, 20, 1, 14, 20, 1, "blue")
    for y in range(14, 21):                                                # the coil
        s.box(-3, y, -1, -2, y, 1, "rope" if y % 2 else "canvas_s")
    s.line((-3.5, 0.5, 4.5), (-0.5, 34.5, 2.5), "wood_l")                  # the oars
    s.line((-5.5, 0.5, 3.5), (-1.5, 31.5, 2.5), "wood_l")
    s.box(-4, 0, 4, -3, 7, 4, "wood")
    s.box(-6, 0, 3, -5, 7, 3, "wood")
    s.markers = {"use": (0, 0, 14)}
    return s


# ------------------------------------------------------------------ wild places and nests

def _boulder(s, c, r, salt, moss=True):
    def tone(nx, ny, nz):
        if moss and ny > 0.55 and hash3(int(nx * 5), 0, int(nz * 5), salt) % 3:
            return "moss"
        return "stone" if hash3(int((nx + 2) * 4), int((ny + 2) * 3), int((nz + 2) * 4), salt) % 4 else "stone_d"
    s.blob(c, r, tone, 2.6)


def _cut_below(s):
    for k in [k for k in s.cells if k[1] < 0]:
        s.cells.pop(k)


def waycairn():
    """A waymark: a knee-high cairn of flat stones round a carved, weathered post with a tied ribbon."""
    s = _place()
    for y, r in enumerate((9.0, 8.4, 8.0, 7.2, 6.8, 6.0, 5.2, 4.4)):
        for (a, b, d) in disc_cells(r):
            dark = hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.4), y // 2, 0, 11) % 3 == 0
            s.put(a, y, b, "stone_d" if dark else ("moss" if y > 5 and hash3(a, y, b, 2) % 4 == 0 else "stone"))
    s.box(-1, 7, -1, 1, 26, 1, "wood")
    s.box(-2, 22, -1, 2, 25, 1, "wood_d")
    s.box(-1, 27, 0, 1, 28, 0, "wood_d")
    s.box(0, 14, 2, 0, 20, 2, "ink")
    s.box(-1, 17, 2, 1, 17, 2, "ink")
    s.box(-2, 11, -2, 2, 12, 2, "wine")
    s.box(2, 7, 2, 3, 11, 2, "wine_d")
    return s


def grave():
    """A townsman's grave: a grassed mound with a border of field stones and a plain slab at its head, names cut in it."""
    s = _place()
    for x in range(-7, 7):
        for z in range(-16, 14):
            edge = x in (-7, 6) or z in (-16, 13)
            s.put(x, 0, z, "stone_d" if edge and hash3(x // 2, 0, z // 2, 5) % 3 else ("moss" if hash3(x, 0, z, 6) % 3 else "earth"))
            if -6 < x < 5 and -15 < z < 12:
                s.put(x, 1, z, "moss" if hash3(x, 1, z, 7) % 4 else "earth")
    s.rounded(-6, 0, -18, 5, 16, -16, "stone")
    s.box(-5, 15, -18, 4, 17, -16, "stone")
    s.box(-6, 0, -18, 5, 2, -16, "moss")
    for y, x0, x1 in ((12, -3, 2), (10, -4, 3), (8, -2, 1)):
        s.box(x0, y, -16, x1, y, -16, "stone_d")
    return s


def cradle():
    """A rocking cradle: a board box with a hood on two curved rockers, a blanket turned down in it."""
    s = _place()
    for z in (-6, 6):
        s.box(-5, 0, z, 4, 0, z, "wood_d")
        s.box(-7, 1, z, 6, 1, z, "wood_d")
        s.box(-5, 2, z, 4, 3, z, "wood_d")
    s.box(-5, 4, -8, 4, 4, 8, "wood")
    s.box(-6, 4, -8, -6, 9, 8, "wood_l")
    s.box(5, 4, -8, 5, 9, 8, "wood_l")
    s.box(-6, 4, 9, 5, 9, 9, "wood")
    s.box(-6, 4, -9, 5, 14, -9, "wood")
    s.box(-6, 10, -8, -6, 13, -4, "wood")
    s.box(5, 10, -8, 5, 13, -4, "wood")
    s.box(-6, 14, -9, 5, 14, -4, "wood_l")
    s.box(-5, 5, -8, 4, 7, 8, "wine_d")
    s.box(-5, 8, -2, 4, 8, 8, "wine")
    s.box(-5, 8, -8, 4, 8, -3, "dried")
    return s


def gibbet():
    """A gibbet at a road's edge: a braced post on a mound, an iron cage hanging from the beam with what is left in it,
    dead grass."""
    s = _place()
    for (a, b, d) in disc_cells(13.0):
        s.put(a, 0, b, "earth_d" if hash3(a // 2, 0, b // 2, 4) % 3 else "dried")
        if d < 8:
            s.put(a, 1, b, "earth")
    s.box(-7, 0, -2, -4, 61, 1, "bark_d")
    s.box(-7, 58, -2, 12, 61, 1, "bark")
    for oz in (-1, 0):
        s.line((-3.5, 42.5, oz + 0.5), (7.5, 57.5, oz + 0.5), "bark")
    for x in (-13, 1):
        s.line((x + 0.5, 0.5, 0.5), (-5.5, 13.5, 0.5), "bark")
    s.box(7, 50, 0, 7, 58, 0, "iron")                                      # the chain
    for y in (18, 30, 42):                                                 # the cage's hoops
        for (a, b, d) in disc_cells(5.6, 4.0):
            s.put(7 + a, y, b, "iron")
    for k in range(8):
        ang = k * math.pi / 4 + 0.39
        x, z = int(math.floor(7 + math.cos(ang) * 4.6)), int(math.floor(math.sin(ang) * 4.6))
        s.box(x, 18, z, x, 42, z, "iron")
        s.line((x + 0.5, 42.5, z + 0.5), (7.5, 50.5, 0.5), "iron")
    for (a, b, d) in disc_cells(4.6):
        s.put(7 + a, 18, b, "iron")
    s.box(5, 19, -2, 8, 24, 1, "bone")                                     # the bones, slumped
    s.box(5, 25, -2, 8, 31, 0, "dried")
    s.box(5, 32, -1, 8, 35, 2, "bone")
    s.put(5, 33, 2, "dark")
    s.put(8, 33, 2, "dark")
    return s


def altar():
    """An old altar in the wild: a cracked slab on two stones inside a ring of low markers, a dark stain, stubs of
    candle, a bowl."""
    s = _place()
    ground_patch(s, 25, ("earth", "earth_d", "turf_d"), 8, ragged=2.0)
    for x0 in (-12, 7):
        s.rounded(x0, 0, -5, x0 + 5, 9, 4, "stone_d", 1)
    s.rounded(-16, 10, -8, 15, 13, 7, "stone", 1)
    s.box(3, 13, -7, 4, 13, 2, "dark")
    s.box(-6, 13, -3, 1, 13, 3, "blood")
    s.box(-3, 10, 7, -2, 12, 7, "blood")
    s.box(9, 14, -4, 12, 14, -1, "brass")
    for (x, z) in ((-13, -5), (-11, 4), (13, 4)):
        s.box(x, 14, z, x, 16, z, "wax")
    for k in range(9):
        ang = k * 2 * math.pi / 9 + 0.4
        if 1.1 < ang < 2.0:
            continue
        x, z = int(math.cos(ang) * 20), int(math.sin(ang) * 20)
        s.rounded(x - 2, 0, z - 2, x + 1, 9 + hash3(k, 0, 0, 3) % 9, z + 1, "stone_d" if k % 2 else "stone", 1)
    return s


def barrow_mouth():
    """The mouth of a burial mound: turf over a stone-lined way in, two uprights and a lintel, the dark behind them."""
    s = _place()
    for x in range(-38, 38):
        for z in range(-40, 28):
            d = math.hypot((x + 0.5) / 38.0, (z + 6) / 34.0)
            if d < 1.0:
                top = int(30 * math.sqrt(1.0 - d * d) * (0.92 + 0.08 * math.sin(x * 0.3)))
                for y in range(0, top + 1):
                    if y > top - 4 or y < 1 or d > 0.8:
                        s.put(x, y, z, ("turf" if hash3(x // 3, 0, z // 3, 3) % 4 else "turf_d") if y > top - 2 else "earth_d")
    for z in range(4, 28):                                                 # the cut and its walls
        for x in range(-9, 9):
            for y in range(0, 44):
                s.put(x, y, z, None)
            s.put(x, 0, z, "earth")
    for z in range(4, 26):
        h = 20 if z < 14 else 20 - (z - 13)
        for x in (-11, -10, 9, 10):
            s.box(x, 0, z, x, h, z, "stone_d" if hash3(x, 0, z // 4, 1) % 3 == 0 else "stone")
    s.box(-10, 0, 3, 9, 21, 3, "dark")
    s.rounded(-9, 0, 10, -6, 19, 14, "stone", 1)
    s.rounded(5, 0, 10, 8, 19, 14, "stone", 1)
    s.rounded(-13, 20, 3, 12, 25, 15, "stone_d", 1)
    s.box(-2, 22, 15, 1, 23, 15, "moss")
    return s


def tower_stump():
    """What is left of a watchtower: a broken ring of ashlar, high at the back and fallen away at the front, moss, a
    doorway choked with its own stones."""
    s = _place()
    for (a, b, d) in disc_cells(30.0):
        s.put(a, 0, b, "stone_d" if hash3(a // 3, 0, b // 3, 2) % 4 == 0 else "turf_d")
    for (a, b, d) in disc_cells(27.0, 20.0):
        ang = math.atan2(b + 0.5, a + 0.5)                                 # +pi/2 is the front
        back = 0.5 - 0.5 * math.sin(ang)
        h = int(8 + 46 * back ** 1.3 + 4 * math.sin(ang * 5) + hash3(int(ang * 7 + 40), 0, 0, 5) % 4)
        for y in range(0, max(3, min(62, h))):
            joint = y % 3 == 2 or int((ang + math.pi) * 27 + (3 if (y // 3) % 2 else 0)) % 7 == 0
            m = "stone_d" if joint else "stone"
            if back > 0.55 and hash3(int(ang * 12 + 60), y // 5, 0, 9) % 5 == 0:
                m = "moss"
            s.put(a, y, b, m)
    for k in range(18):
        x = -14 + hash3(k, 0, 0, 1) % 28
        z = 8 + hash3(k, 1, 0, 1) % 18
        if math.hypot(x, z) < 26:
            s.box(x, 0, z, x + 2 + k % 3, 2 + k % 4, z + 3, "stone" if k % 2 else "stone_d")
    return s


def hut():
    """A hermit's or a hunter's hut: wattle walls on a stone foot under a steep thatch, a plank door, a stump for a
    seat and a stack of split wood. 3.4 m by 3 m."""
    s = _place()
    s.box(-28, 0, -26, 27, 0, 36, "earth")
    for (x0, z0, x1, z1) in ((-26, -24, 25, -23), (-26, 22, 25, 23), (-26, -24, -25, 23), (24, -24, 25, 23)):
        s.box(x0, 0, z0, x1, 4, z1, "stone_d")
        for x in range(x0, x1 + 1):
            for y in range(5, 28):
                for z in range(z0, z1 + 1):
                    s.put(x, y, z, "daub_d" if hash3(x // 4, y // 4, z // 4, 3) % 5 == 0 else "daub")
    for (x, z) in ((-27, -25), (25, -25), (-27, 22), (25, 22), (-9, 22), (8, 22)):
        s.box(x, 0, z, x + 1, 27, z + 2, "bark_d")
    s.box(-26, 26, 22, 25, 27, 24, "bark_d")
    for y in range(24, 58):                                                # the thatch
        half = int(33 - (y - 24) * 0.98)
        if half < 1:
            break
        for z in range(-31, 31):
            if y < 26 and hash3(z // 2, y, 0, 4) % 2:
                continue
            m = "thatch_d" if (y % 7 == 0 or hash3(z // 3, y // 3, 0, 6) % 6 == 0) else "thatch"
            s.box(-half - 1, y, z, min(-half + 2, 0), y, z, m)
            s.box(max(half - 3, -1), y, z, half, y, z, m)
        if y > 27:
            for z in (-24, -23, 22, 23):
                s.box(-half + 1, y, z, half - 2, y, z, "bark_d" if y % 9 == 0 else "daub_d")
    s.box(-2, 56, -32, 1, 58, 31, "bark_d")
    s.box(-6, 1, 24, 6, 22, 24, "wood_d")                                  # the door
    for x in (-3, 1, 5):
        s.box(x, 1, 24, x, 22, 24, "seam")
    s.box(4, 11, 25, 5, 12, 25, "iron")
    s.box(13, 11, 24, 19, 17, 24, "dark")                                  # a shuttered window
    s.box(12, 10, 24, 20, 10, 25, "wood")
    for k in range(4):                                                     # the woodpile
        s.box(-24, 1 + k * 3, 25, -12, 3 + k * 3, 27 + (4 - k) * 2, "wood_l" if k % 2 else "bark")
    for (a, b, d) in disc_cells(4.0):
        s.box(17 + a, 1, 31 + b, 17 + a, 6, 31 + b, "bark" if d > 3 else "wood_l")
    s.markers = {"use": (0, 0, 34)}
    return s


def mine_mouth():
    """A timbered way into the rock: a hump of boulders and turf, squared props and a cap, the dark, a barrow's rails."""
    s = _place()
    for (c, r, k) in (((-18, 12, -10), (17, 20, 18), 1), ((18, 13, -10), (18, 22, 18), 2), ((0, 26, -14), (22, 15, 16), 3),
                      ((-27, 5, 4), (9, 8, 9), 4), ((27, 5, 5), (10, 9, 9), 5)):
        _boulder(s, c, r, k)
    _cut_below(s)
    for x in range(-9, 9):
        for y in range(0, 24):
            for z in range(-12, 16):
                s.put(x, y, z, None)
    s.box(-10, 0, -13, 9, 24, -12, "dark")
    s.box(-9, 0, -12, 8, 0, 16, "earth_d")
    for z in (-6, 6):
        s.box(-10, 0, z, -8, 23, z + 2, "wood_d")
        s.box(7, 0, z, 9, 23, z + 2, "wood_d")
        s.box(-12, 24, z, 11, 26, z + 2, "wood")
    s.box(-9, 24, -11, 8, 24, 5, "wood_d")
    for x in (-5, 4):
        s.box(x, 1, -11, x, 1, 16, "iron_d")
    for z in (-8, -2, 4, 10, 15):
        s.box(-6, 0, z, 5, 0, z, "wood_d")
    return s


def windmill():
    """A small post mill, drawn at twice the voxel (1/8 m): a boarded box on a braced post over a stone foot, a
    shingled roof, a ladder to the back door, four lattice sails with half their canvas set. Sails face +z."""
    s = _place()
    for (a, b, d) in disc_cells(13.0):
        s.box(a, 0, b, a, 1 if d < 11.5 else 0, b, "stone" if hash3(a // 3, 0, b // 3, 4) % 3 else "stone_d")
    s.box(-2, 1, -2, 1, 26, 1, "bark_d")                                   # the post and its quarter bars
    for (x, z) in ((-10, 0), (9, 0), (0, -10), (0, 9)):
        s.line((x + 0.5, 2.5, z + 0.5), (0.5, 17.5, 0.5), "bark")
        s.line((x + 0.5, 1.5, z + 0.5), (0.5, 16.5, 0.5), "bark")
    boards(s, -8, 18, -9, 7, 41, 8, 1, 4, 6)
    for (x, z) in ((-8, -9), (7, -9), (-8, 8), (7, 8)):
        s.box(x, 18, z, x, 41, z, "wood_d")
    s.box(-7, 19, -8, 6, 40, 7, None)
    s.box(-7, 19, -8, 6, 19, 7, "wood_d")
    for k in range(0, 10):                                                 # the roof
        s.box(-10 + k, 41 + k, -11, -9 + k, 42 + k, 10, "thatch_d" if k % 3 == 0 else "wood_d")
        s.box(8 - k, 41 + k, -11, 9 - k, 42 + k, 10, "thatch_d" if k % 3 == 0 else "wood_d")
        s.box(-9 + k, 41 + k, -9, 8 - k, 41 + k, -9, "wood")
        s.box(-9 + k, 41 + k, 8, 8 - k, 41 + k, 8, "wood")
    s.box(-3, 24, 8, 2, 30, 8, "dark")
    s.box(-3, 20, -9, 2, 31, -9, "seam")                                   # the back door and its ladder
    for y in range(0, 20):
        z = -10 - (19 - y) // 2
        s.box(-3, y, z, -3, y, z - 1, "wood_l")
        s.box(2, y, z, 2, y, z - 1, "wood_l")
        if y % 3 == 0:
            s.box(-3, y, z, 2, y, z, "wood")
    s.box(-1, 35, 9, 0, 36, 13, "iron")                                    # the windshaft
    s.box(-2, 34, 12, 1, 37, 13, "wood_d")
    for q in range(4):                                                     # the sails, set at 20 degrees off upright
        ang = math.radians(20 + 90 * q)
        ux, uy = math.sin(ang), math.cos(ang)
        s.line((0.0, 36.0, 12.5), (ux * 26, 36.0 + uy * 26, 12.5), "wood_d")
        for r10 in range(50, 252, 5):
            r = r10 / 10.0
            for w10 in range(0, 58, 5):
                w = w10 / 10.0
                x, y = ux * r + uy * w, 36.0 + uy * r - ux * w
                lattice = int(r) % 5 == 0 or w > 5.0
                if lattice or r > 13:
                    s.put(int(math.floor(x)), int(math.floor(y)), 12, "wood_l" if lattice else ("canvas" if int(r) % 7 else "canvas_d"))
    return s


def fairy_ring():
    """A ring of red-capped mushrooms in short bright turf, one flat stone in the middle with a crust on it."""
    s = _place()
    for (a, b, d) in disc_cells(26.0):
        if d < 23 or hash3(a // 2, 0, b // 2, 5) % 2:
            s.put(a, 0, b, "turf" if d < 18 or hash3(a, 0, b, 1) % 3 else "turf_d")
    for k in range(17):
        ang = k * 2 * math.pi / 17 + 0.1 * (hash3(k, 0, 0, 1) % 3)
        r = 19 + hash3(k, 1, 0, 1) % 3
        x, z = int(math.cos(ang) * r), int(math.sin(ang) * r)
        h = 3 + hash3(k, 2, 0, 1) % 5
        w = 1 if h < 5 else 2
        s.blob((x + 0.5, h + 1.0, z + 0.5), (w + 0.9, 1.4, w + 0.9), "cap")
        s.box(x, 0, z, x, h, z, "wax")
        if h > 4:
            s.put(x, h + 1, z + 1, "page")
    s.rounded(-5, 0, -4, 4, 2, 3, "stone", 1)
    s.box(-1, 3, -1, 1, 3, 0, "loaf")
    return s


def old_spears():
    """An old battlefield's edge: spears left standing over long mounds, a split shield, a rag of a banner."""
    s = _place()
    for (cx, cz, ln) in ((-16, -8, 17), (2, 6, 18), (20, -12, 15)):        # the mounds, joined by trodden turf
        for x in range(-9, 9):
            for z in range(-ln, ln):
                d = math.hypot((x + 0.5) / 9.0, (z + 0.5) / ln)
                if d < 1:
                    s.box(cx + x, 0, cz + z, cx + x, int(5 * math.sqrt(1 - d * d)), cz + z, "turf_d" if hash3(x // 2, 0, z // 2, cx) % 3 else "earth")
    s.box(-20, 0, -4, 22, 0, 0, "earth")
    for (x, z, h, lean) in ((-16, -16, 34, 3), (-13, 0, 28, -4), (3, -4, 38, 2), (5, 16, 25, 5), (19, -18, 32, -3), (22, -4, 29, 4)):
        s.line((x + 0.5, 1.5, z + 0.5), (x + lean + 0.5, h + 0.5, z + 0.5), "wood_d")
        s.box(x + lean, h + 1, z, x + lean, h + 4, z, "iron")
    s.box(5, 1, -4, 5, 38, -4, "wood_d")                                   # the rag on its staff
    for y in range(21, 37):
        for z in range(-13, -4):
            if z > -13 + (37 - y) // 4 + hash3(0, y // 2, 0, 8) % 3:
                s.put(5, y, z, "wine_d" if z % 3 else "wine")
    for (a, b, d) in disc_cells(6.0):                                      # the shield leaning on the mound
        z = 25 - (b + 6) // 4
        s.box(2 + a, 7 + b, z, 2 + a, 7 + b, z, "iron_d" if d > 5 else ("blue" if a < 0 else "gold"))
        s.box(2 + a, 7 + b, z - 1, 2 + a, 7 + b, z - 1, "wood_d")
    s.box(-1, 0, 20, 4, 5, 23, "earth")
    return s


def den():
    """A wolf's den: a fallen, root-torn trunk over a scrape between boulders, gnawed bones at the mouth."""
    s = _place()
    for (c, r, k) in (((-15, 5, -12), (14, 14, 12), 1), ((15, 5, -13), (13, 12, 12), 2), ((0, 14, -17), (16, 9, 10), 3)):
        _boulder(s, c, r, k)
    _cut_below(s)
    for (a, b, d) in disc_cells(30.0):
        if d < 26 or hash3(a // 2, 0, b // 2, 2) % 2:
            s.put(a, 0, b, "earth_d" if d < 15 else "earth")
    for x in range(-7, 7):                                                 # the scrape: a low dark arch
        for y in range(1, 10):
            if math.hypot(x + 0.5, y * 0.8) < 7.4:
                for z in range(-14, 2):
                    s.put(x, y, z, None)
                s.put(x, y, -14, "dark")
                s.put(x, y, -15, "dark")
    for (a, b, d) in disc_cells(4.6):                                      # the trunk across the top
        for x in range(-34, 30):
            y = 20 + a + int((x + 40) * 0.1) - 4
            s.put(x, y, -8 + b, "bark" if (x // 5 + a) % 3 else ("moss" if a > 2 else "bark_d"))
    for k in range(7):
        ang = k * 0.9
        s.line((28.5, 22.5, -7.5), (33.5, 22.5 + math.sin(ang) * 11, -7.5 + math.cos(ang) * 10), "bark_d")
    for (x, z, ln) in ((-9, 9, 6), (4, 13, 5), (12, 6, 5)):
        s.box(x, 1, z, x + ln, 1, z, "bone")
        s.box(x, 1, z - 1, x, 1, z + 1, "bone")
        s.box(x + ln, 1, z - 1, x + ln, 1, z + 1, "bone")
    s.box(-2, 1, 9, 0, 3, 11, "bone")
    s.put(-2, 2, 11, "dark")
    s.put(0, 2, 11, "dark")
    return s


def wallow():
    """A boar wallow: churned wet mud with a rim, torn roots, a tusk-scored stump."""
    s = _place()
    for (a, b, d) in disc_cells(30.0):
        rag = hash3(a // 3, 0, b // 3, 6) % 4
        if d < 27 + rag:
            s.put(a, 0, b, "mud_d" if d < 20 else "mud")
        if 18 + rag < d < 25 + rag:
            s.put(a, 1, b, "mud")
            if 20 + rag < d < 23 + rag and hash3(a // 2, 0, b // 2, 7) % 3:
                s.put(a, 2, b, "mud")
    for (a, b, d) in disc_cells(9.0):
        s.put(a - 4, 0, b + 2, "water")
    for (a, b, d) in disc_cells(6.0):
        h = 12 + hash3(a // 2, 0, b // 2, 3) % 4
        s.box(18 + a, 0, -14 + b, 18 + a, h, -14 + b, "wood_l" if d < 4.5 and h > 12 else "bark")
    for y in (5, 6, 8):
        s.box(15, y, -9, 20, y, -9, "wood_l")
    for (x0, z0, x1, z1) in ((12, -10, 2, -4), (22, -8, 26, 4), (14, -18, 4, -24)):
        s.line((x0 + 0.5, 2.5, z0 + 0.5), (x1 + 0.5, 0.5, z1 + 0.5), "bark_d")
    return s


def warren():
    """A hedge-bank warren: a low turf bank with four burrows, spilled earth, a ragged hedge along its back."""
    s = _place()
    for x in range(-34, 34):
        for z in range(-14, 14):
            d = math.hypot((x + 0.5) / 34.0, (z + 0.5) / 14.0)
            if d < 1:
                s.box(x, 0, z, x, int(15 * math.sqrt(1 - d * d)), z, "turf" if hash3(x // 3, 0, z // 3, 4) % 3 else "turf_d")
    s.box(-28, 0, 11, 28, 0, 14, "earth")
    for (x, y) in ((-20, 3), (-6, 5), (9, 3), (21, 4)):
        for (a, b, d) in disc_cells(3.3):
            if y + b < 1:
                continue
            for z in range(5, 14):
                s.put(x + a, y + b, z, None)
            s.put(x + a, y + b, 4, "dark")
        for (a, b, d) in disc_cells(5.0):
            s.put(x + a, 0, 14 + b, "earth")
            if d < 3:
                s.put(x + a, 1, 14 + b, "earth_d")
    for k in range(9):
        x = -28 + k * 7
        s.box(x, 0, -9, x, 14, -9, "twig")
        s.blob((x + 0.5, 15.0 + k % 3, -9.0), (4.5, 4.5, 3.8), "brush" if k % 2 else "brush_d")
    return s


def reed_hide():
    """A fowler's hide in the reeds: standing reed clumps either side of a hurdle screen, a plank to sit on."""
    s = _place()
    for (a, b, d) in disc_cells(24.0):
        if d < 22:
            s.put(a, 0, b, "mud" if hash3(a // 3, 0, b // 3, 1) % 3 else "reed_d")
    for k in range(90):
        x = -20 + hash3(k, 0, 0, 1) % 40
        z = -16 + hash3(k, 1, 0, 1) % 14
        if math.hypot(x, z) > 20:
            continue
        h = 20 + hash3(k, 2, 0, 1) % 14
        s.box(x, 0, z, x, h, z, "reed" if k % 3 else "reed_d")
        if k % 4 == 0:
            s.box(x, h, z, x, h + 4, z, "felt")
    for x in range(-14, 15):
        for y in range(0, 17):
            if (x + y) % 2 or x % 7 == 0 or y in (0, 8, 16):
                s.put(x, y, 0, "wicker" if y % 3 else "wicker_d")
    s.box(-8, 0, 8, -7, 5, 11, "wood_d")
    s.box(7, 0, 8, 8, 5, 11, "wood_d")
    s.box(-10, 6, 8, 10, 6, 11, "wood_l")
    return s


# ------------------------------------------------------------------ cloud WE: the hitching rail, the hunting post

def hitching_rail():
    """A hitching rail before a house door: two hewn posts, a rail polished by reins, a ring on each post, the ground
    before it trodden bare by standing horses. The horse stands on +z with her head over the rail."""
    s = _place()
    for x in range(-22, 22):
        for z in range(-5, 44):
            edge = min(x + 22, 21 - x, z + 5, 43 - z)
            if edge > 2 or hash3(x // 2, 0, z // 2, 3) % 3 < edge:
                s.put(x, 0, z, "earth" if hash3(x // 3, 1, z // 3, 2) % 4 else "earth_d")
    for x in (-17, 15):
        s.box(x, 0, 0, x + 1, 17, 1, "wood_d")
        s.box(x, 18, 0, x + 1, 18, 1, "wood_l")
        s.box(x, 11, 2, x + 1, 11, 2, "iron")
        s.box(x, 9, 2, x, 10, 2, "iron")
        s.box(x + 1, 9, 2, x + 1, 10, 2, "iron")
    for x in range(-20, 20):
        s.box(x, 14, 0, x, 15, 1, "wood_l" if -8 < x < 8 else "wood")
    s.markers = {"use": (22, 0, 4), "horse": (0, 0, 24)}
    return s


def hunting_post():
    """The post at the edge of a kept hunting ground: a squared oak post, a board under a small roof with a stag's head
    cut in it and painted, a red band below that anyone may read who cannot read words."""
    s = _place()
    for (a, b, d) in disc_cells(6.0):
        s.put(a, 0, b, "earth" if hash3(a // 2, 0, b // 2, 1) % 3 else "earth_d")
    s.box(-1, 0, -1, 1, 34, 1, "wood_d")
    s.box(-2, 6, -2, 2, 8, 2, "red")
    s.box(-8, 17, 2, 8, 30, 2, "wood_l")
    s.box(-8, 17, 2, 8, 17, 3, "wood_d")
    s.box(-8, 30, 2, 8, 30, 3, "wood_d")
    s.box(-8, 17, 2, -8, 30, 3, "wood_d")
    s.box(8, 17, 2, 8, 30, 3, "wood_d")
    for k in range(0, 6):
        s.box(-10 + k, 31 + k // 2, -1, 10 - k, 31 + k // 2, 5 - k // 2, "thatch_d" if k % 2 else "thatch")
    s.box(-1, 19, 3, 1, 23, 3, "dark")                 # the stag: muzzle, brow, ears, tines
    s.box(-2, 23, 3, 2, 24, 3, "dark")
    for sg in (-1, 1):
        s.box(sg * 3, 24, 3, sg * 3, 26, 3, "dark")
        s.box(sg * 5, 26, 3, sg * 5, 28, 3, "dark")
        s.box(sg * 4, 26, 3, sg * 4, 26, 3, "dark")
        s.box(sg * 3, 27, 3, sg * 3, 28, 3, "dark")
        s.put(sg * 3, 23, 3, "dark")
    s.markers = {"use": (0, 0, 14)}
    return s


def build():
    out = {
        "hitching_rail": hitching_rail(), "hunting_post": hunting_post(),
        "camp_tent": camp_tent(), "palisade": palisade(), "trebuchet": trebuchet(), "ram_shed": ram_shed(),
        "banner_red": _banner("red", "wine_d", CHEVRON), "banner_blue": _banner("blue", "blue_d", TOWER),
        "banner_grey": _banner("grey", "grey_d", HELM), "banner_black": _banner("mourn", "mourn_d", []), "rubble": rubble(), "siege_ladder": siege_ladder(), "lockup": lockup(),
        "wanted_post": wanted_post(), "planter": planter(), "dice_table": dice_table(), "boat_hire": boat_hire(),
        "waycairn": waycairn(), "grave": grave(), "cradle": cradle(), "gibbet": gibbet(), "altar": altar(), "barrow_mouth": barrow_mouth(),
        "tower_stump": tower_stump(), "hut": hut(), "mine_mouth": mine_mouth(), "fairy_ring": fairy_ring(), "windmill": windmill(),
        "old_spears": old_spears(), "den": den(), "wallow": wallow(), "warren": warren(), "reed_hide": reed_hide(),
    }
    return {k: _one_piece(s) for k, s in out.items()}


SHEETS = [
    ("pl_camp", "Camps: tent, palisade, trebuchet, ram, rubble, ladder", ["camp_tent", "palisade", "trebuchet", "ram_shed", "rubble", "siege_ladder"]),
    ("pl_banners", "Banners: the besiegers, the realm's muster, the free company, a ruler's death", ["banner_red", "banner_blue", "banner_grey", "banner_black"]),
    ("pl_town", "Town: lock-up, wanted post, planter, dice, Wade's board", ["lockup", "wanted_post", "planter", "dice_table", "boat_hire"]),
    ("pl_lives", "The town's lives: a grave, a cradle", ["grave", "cradle"]),
    ("pl_wild_a", "Wild places: cairn, gibbet, altar, barrow, tower", ["waycairn", "gibbet", "altar", "barrow_mouth", "tower_stump"]),
    ("pl_we", "Hitching rail, hunting post", ["hitching_rail", "hunting_post"]),
    ("pl_wild_b", "Wild places: hut, mine, ring, old spears", ["hut", "mine_mouth", "fairy_ring", "old_spears", "windmill"]),
    ("pl_nests", "Nests and grounds: den, wallow, warren, reeds", ["den", "wallow", "warren", "reed_hide"]),
]
