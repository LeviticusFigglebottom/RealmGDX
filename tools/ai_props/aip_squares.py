"""Cloud PR: what stands in a town's square because of the world it lies in (TownSights, towns/sights.json), 1 voxel = 1/16 m.

An empire's column with its ruler on it, its milestone and the box for petitions; the watch fire and the boards of those who
did not come home; the poles of the lords who say the town is theirs, and stakes by the road; the weigh beam that belongs to
everybody and the equal poles of a league; the stumps, the timber and the post of the first comers; a signpost with too many
arms, the rope rack and the rail of knots. Same moves and rules as aip_places.py: front toward +z, each board its own tone."""
import math

from aip_places import PAL as PLACES_PAL, _one_piece
from aip_sculpt import Sculpt, hash3
from aip_stations import _ashlar, post
from aip_things import disc_cells

PAL = dict(PLACES_PAL)
PAL.update({
    "marble": ("#a8a59b", "STONE"), "marble_d": ("#8d8a81", "STONE"), "bronze": ("#6f5a34", "METAL"), "bronze_d": ("#574729", "METAL"),
    "verd": ("#5c7466", "METAL"), "raw": ("#a98455", "WOOD"), "raw_d": ("#8f6d43", "WOOD"), "ring": ("#c0a071", "WOOD"),
    "coal": ("#d9722a", "MATTE", True), "steel": ("#8b9094", "METAL"),
})


def _sq():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


# ------------------------------------------------------------------ one crown over everything

def ruler_column():
    """The ruler in stone, twice a man's height, on a stepped plinth: a long mantle, a crowned head, one hand on a tall
    staff, the other stretched out over the square; a bronze plate with a line of letters on the plinth's front."""
    s = _sq()
    for k, (r, y) in enumerate(((15, 0), (13, 2), (11, 4))):
        s.box(-r, y, -r, r - 1, y + 1, r - 1, "stone" if k % 2 else "stone_d")
    _ashlar(s, -8, 7, 6, 23, -8, 7, salt=2)
    s.box(-9, 22, -9, 8, 23, 8, "marble")
    s.box(-9, 6, -9, 8, 7, 8, "marble_d")
    s.box(-6, 11, 8, 5, 18, 8, "bronze")
    for y in (13, 15, 17):
        s.box(-5, y, 9, 4 if y != 13 else 1, y, 9, "bronze_d")
    for y in range(24, 47):                                                # the mantle, narrowing to the shoulders
        t = (y - 24) / 22.0
        rx, rz = 6.4 - 1.8 * t, 5.2 - 1.6 * t
        for x in range(-8, 8):
            for z in range(-7, 7):
                if ((x + 0.5) / rx) ** 2 + ((z + 0.5) / rz) ** 2 <= 1.0:
                    fold = z > 0 and (x + (y // 9)) % 4 == 0
                    s.put(x, y, z, "marble_d" if fold else "marble")
    s.box(-6, 43, -2, 5, 46, 2, "marble")                                  # shoulders
    s.box(-1, 47, -1, 0, 47, 0, "marble")
    s.rounded(-3, 48, -3, 2, 53, 2, "marble")
    s.box(-2, 50, 3, 1, 50, 3, "marble_d")
    for x in range(-3, 3):                                                 # the crown
        for z in (-3, 2):
            s.box(x, 54, z, x, 54 + (x % 2 == 0), z, "bronze")
    for z in range(-3, 3):
        for x in (-3, 2):
            s.box(x, 54, z, x, 54 + (z % 2 == 0), z, "bronze")
    s.box(6, 41, 0, 7, 45, 2, "marble")                                    # the hand on the staff
    s.box(6, 24, 3, 7, 60, 4, "bronze")
    s.box(6, 41, 2, 7, 43, 4, "marble")
    s.box(5, 60, 2, 8, 62, 5, "bronze")
    s.box(-7, 42, 1, -5, 45, 12, "marble")                                 # the hand over the square
    s.box(-7, 42, 12, -5, 43, 14, "marble_d")
    for (x, y, z) in ((-4, 27, -5), (3, 30, -5), (-9, 23, 8), (7, 23, 8)):
        if s.get(x, y, z):
            s.put(x, y, z, "verd")
    s.markers = {"use": (0, 0, 22)}
    return s


def realm_milestone():
    """A dressed milestone, chest-high, a crown and a number cut into its face, the grass worn away before it."""
    s = _sq()
    for (a, b, d) in disc_cells(8.0):
        s.put(a, 0, b, "earth" if hash3(a // 2, 0, b // 2, 3) % 3 else "stone_d")
    s.box(-5, 1, -3, 4, 3, 3, "stone_d")
    for y in range(4, 22):
        w = 4 if y < 18 else 4 - (y - 17)
        s.box(-w, y, -2, w - 1, y, 2, "marble" if hash3(y, 0, 0, 5) % 5 else "marble_d")
    s.box(-2, 14, 3, 1, 14, 3, "bronze_d")
    for x in (-2, 1):
        s.box(x, 15, 3, x, 16, 3, "bronze_d")
    s.box(-1, 6, 3, -1, 11, 3, "ink")
    s.box(1, 6, 3, 1, 11, 3, "ink")
    s.markers = {"use": (0, 0, 12)}
    return s


def petition_box():
    """An iron-bound box on a post under a small roof, a slot in its lid, a seal on its front and a shelf to write on."""
    s = _sq()
    s.box(-4, 0, -4, 3, 1, 3, "stone_d")
    s.box(-1, 2, -1, 0, 13, 0, "wood_d")
    s.box(-6, 14, -4, 5, 21, 3, "wood")
    for x in (-5, 4):
        s.box(x, 14, 4, x, 21, 4, "iron")
    s.box(-6, 22, -4, 5, 22, 3, "wood_d")
    s.box(-3, 22, 0, 2, 22, 0, "dark")
    s.box(-2, 16, 4, 1, 19, 4, "wine")
    s.box(-1, 17, 5, 0, 18, 5, "gold")
    s.box(-6, 23, -4, -6, 31, -4, "wood_d")
    s.box(5, 23, -4, 5, 31, -4, "wood_d")
    s.box(-8, 32, -6, 7, 32, 5, "wood_d")
    s.box(-7, 33, -4, 6, 33, 3, "wood")
    s.box(-8, 13, 4, 7, 13, 7, "wood_l")
    s.box(-6, 14, 5, -3, 14, 7, "page")
    s.box(4, 14, 6, 4, 16, 6, "feather")
    s.markers = {"use": (0, 0, 14)}
    return s


# ------------------------------------------------------------------ the hungry dark

def watch_fire():
    """The fire that is not let go out: a ring of blackened stones two metres across, long logs leaned together over a bed
    of embers, ash raked round it, a billet or two waiting."""
    s = _sq()
    for (a, b, d) in disc_cells(17.0):
        if d < 15 or hash3(a // 2, 0, b // 2, 4) % 3:
            s.put(a, 0, b, "ash" if hash3(a // 3, 0, b // 3, 1) % 2 else ("ash_d" if d < 11 else "char_l"))
    for k in range(16):
        a = math.tau * k / 16.0
        cx, cz = int(round(12.5 * math.cos(a))), int(round(12.5 * math.sin(a)))
        s.box(cx - 2, 0, cz - 2, cx + 1, 3 + k % 2, cz + 1, "stone_d" if k % 3 else "char_l")
    for (a, b, d) in disc_cells(7.0):
        s.box(a, 1, b, a, 2, b, "char" if hash3(a, 1, b, 8) % 4 else "char_l")
    for k in range(7):
        a = math.tau * k / 7.0 + 0.2
        x, z = 9.0 * math.cos(a), 9.0 * math.sin(a)
        for o in (0.0, 1.0):
            s.line((x + o, 1.5, z), (x * 0.12 + o, 18.5 + k % 3, z * 0.12), "char_l" if k % 2 else "bark_d")
            s.line((x + o, 1.5, z + 1), (x * 0.12 + o, 18.5 + k % 3, z * 0.12 + 1), "char")
    for (x, y, z) in ((3, 3, 1), (-3, 3, 2), (0, 3, 4), (1, 3, -4), (-4, 3, -2), (4, 3, -2), (-1, 3, 3), (2, 3, 3)):
        s.put(x, y, z, "coal")
    s.markers = {"use": (0, 0, 24)}
    return s


def names_boards():
    """The boards of those who did not come home: seven weathered boards of uneven height in a bed of turned earth, each with
    cut letters, two with a strip of cloth tied round them, candle ends and a pair of shoes at their feet."""
    s = _sq()
    for x in range(-30, 30):
        for z in range(-6, 8):
            if abs(x) < 28 or hash3(x // 2, 0, z // 2, 6) % 2:
                s.put(x, 0, z, "earth_d" if hash3(x // 3, 0, z // 3, 2) % 3 else "earth")
    for k, (x, h) in enumerate(((-26, 21), (-18, 27), (-10, 18), (-2, 30), (6, 23), (14, 26), (22, 17))):
        mat = ("wood_d", "wood", "bark")[k % 3]
        lean = (-1, 0, 1, 0, 0, -1, 1)[k]
        for y in range(0, h):
            dx = lean * (y // 10)
            s.box(x + dx, y, -2, x + dx + 5, y, -1, mat)
        top = lean * ((h - 1) // 10)
        s.box(x + top + 1, h, -2, x + top + 4, h, -1, mat)
        for q, y in enumerate(range(h - 5, 7, -3)):
            dx = lean * (y // 10)
            s.box(x + dx + 1, y, 0, x + dx + (4 if (q + k) % 3 else 2), y, 0, "ink")
    s.box(-19, 12, -3, -12, 13, 0, "wine_d")
    s.box(5, 9, -3, 12, 10, 0, "grey")
    for (x, h) in ((-22, 2), (-6, 3), (3, 2), (18, 3)):
        s.box(x, 1, 3, x, h, 3, "wax")
    s.box(9, 1, 3, 10, 1, 5, "felt")
    s.box(12, 1, 3, 13, 1, 5, "felt")
    s.markers = {"use": (0, 0, 16)}
    return s


# ------------------------------------------------------------------ whose town is it

def lords_poles():
    """Three poles for one town: the middle one flies the colours of the day; the left one has only a torn strip left at its
    nail; the right one was sawn off at a man's height and its colours lie trodden in the mud at its foot."""
    s = _sq()
    s.box(-29, 0, -4, 28, 1, 4, "stone_d")
    for x in range(-29, 29, 5):
        s.box(x, 1, -4, x, 1, 4, "stone")
    s.box(-1, 2, -1, 0, 61, 0, "wood_d")                                   # today's
    s.box(-2, 62, -2, 1, 63, 1, "brass")
    s.box(-1, 57, 1, 0, 57, 1, "wood")
    s.box(-9, 57, 2, 8, 57, 2, "wood")
    for x in range(-8, 8):
        end = 27 + (3 if abs(x + 0.5) < 3 else (1 if abs(x + 0.5) < 6 else 0))
        for y in range(end, 57):
            v = 40 + abs(x + 0.5)
            s.put(x, y, 2, "gold" if v <= y < v + 4 else ("wine_d" if x in (-8, 7) else "wine"))
    s.box(-23, 2, -1, -22, 50, 0, "bark")                                  # yesterday's
    s.box(-23, 51, -1, -22, 51, 0, "iron")
    for y in range(38, 51):
        w = 2 + hash3(y // 2, 0, 0, 7) % 4
        s.box(-22 + 1, y, 1, -22 + 1 + w, y, 1, "blue" if y % 5 else "blue_d")
    s.box(-22, 38, 1, -22, 50, 1, "blue_d")
    s.box(21, 2, -1, 22, 26, 0, "bark_d")                                  # the day before's
    s.box(21, 27, -1, 21, 27, 0, "raw")
    for (a, b, d) in disc_cells(6.0):
        if hash3(a // 2, 0, b // 2, 9) % 4:
            s.box(18 + a, 2, b, 18 + a, 2, b, "grey" if (a + b) % 5 else "grey_d")
    s.box(13, 2, 1, 21, 2, 2, "grey_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def road_stakes():
    """Stakes against horses beside the road, sharpened and charred at the points, lashed over a beam and facing out (+z)."""
    s = _sq()
    s.box(-30, 0, -5, 29, 0, 3, "earth_d")
    s.box(-30, 7, -2, 29, 9, 0, "bark_d")
    for x in (-26, -2, 22):
        s.box(x, 1, -2, x + 2, 6, 0, "bark")
    for k, x in enumerate(range(-29, 28, 6)):
        for o in (0, 1):
            s.line((x + o + 0.5, 0.5, -5.0), (x + o + 0.5, 20.5 + (k % 3), 13.0), "bark" if k % 2 else "wood_d")
            s.line((x + o + 0.5, 1.5, -5.0), (x + o + 0.5, 21.5 + (k % 3), 13.0), "bark" if k % 2 else "wood_d")
        s.box(x, 21 + (k % 3), 13, x + 1, 22 + (k % 3), 14, "char")
        s.box(x, 7, -3, x + 1, 10, 1, "rope")
    s.markers = {"use": (0, 0, -14)}
    return s


# ------------------------------------------------------------------ everybody's scales

def town_scales():
    """The town's own weigh beam: a round stone step, a carved post with a long beam, two broad brass pans on chains, one with a
    sack in it and one with a stack of stamped weights; what is weighed here is weighed for everybody."""
    s = _sq()
    for (a, b, d) in disc_cells(21.0):
        s.box(a, 0, b, a, 1, b, "stone_d" if d > 18 or hash3(a // 5, 0, b // 5, 1) % 4 == 0 else "stone")
    for (a, b, d) in disc_cells(7.0):
        s.box(a, 2, b, a, 4, b, "marble_d" if d > 5 else "marble")
    s.box(-2, 5, -2, 1, 43, 1, "wood_d")
    s.box(-3, 24, -3, 2, 26, 2, "brass")
    s.box(-3, 5, -3, 2, 8, 2, "wood")
    s.box(-2, 44, -2, 1, 46, 1, "brass")
    s.box(-1, 47, -1, 0, 49, 0, "brass")
    s.box(-17, 40, 2, 16, 42, 3, "wood_l")
    s.box(-1, 39, 2, 0, 43, 4, "brass")
    for sg, y0 in ((-1, 13), (1, 13)):
        cx = sg * 16 - (1 if sg < 0 else 0)
        s.box(cx, y0 + 1, 2, cx, 40, 2, "iron")
        for (a, b, d) in disc_cells(6.4):
            s.put(cx + a, y0, 3 + b, "brass" if d < 5 else "bronze")
            if d > 5.4:
                s.put(cx + a, y0 + 1, 3 + b, "bronze")
    s.rounded(-20, 14, 0, -14, 20, 6, "sack")
    s.box(-18, 21, 2, -16, 22, 4, "canvas_d")
    for k, (r, y) in enumerate(((3, 14), (2, 17), (1, 19))):
        s.box(16 - r, y, 3 - r, 15 + r, y + (2 if k == 0 else 1), 2 + r, "steel" if k % 2 == 0 else "iron")
    s.markers = {"use": (0, 0, 26)}
    return s


def league_poles():
    """Three poles of one height with three different colours on them and a rope of small flags from the first to the last:
    nobody's hangs higher than the other's."""
    s = _sq()
    for k, x in enumerate((-30, -1, 28)):
        s.box(x - 3, 0, -4, x + 4, 2, 3, "stone_d")
        s.box(x, 3, -1, x + 1, 57, 0, "wood_d")
        s.box(x, 58, -1, x + 1, 59, 0, "brass")
        m, d, t = (("blue", "blue_d", "bone"), ("gold", "bronze", "wine"), ("moss", "turf_d", "bone"))[k]
        s.box(x - 7, 53, 1, x + 8, 53, 1, "wood")
        for a in range(x - 6, x + 8):
            for y in range(27 + (a - x) % 4, 53):
                s.put(a, y, 2, d if a in (x - 6, x + 7) or y > 50 else m)
            s.put(a, 53, 2, d)
        if k == 0:                                                         # a ship, a balance, a tree
            s.box(x - 3, 37, 3, x + 4, 38, 3, t)
            s.box(x, 39, 3, x, 46, 3, t)
            s.box(x + 1, 41, 3, x + 3, 45, 3, t)
        elif k == 1:
            s.box(x, 35, 3, x + 1, 46, 3, t)
            s.box(x - 4, 45, 3, x + 5, 45, 3, t)
            s.box(x - 4, 41, 3, x - 3, 44, 3, t)
            s.box(x + 4, 41, 3, x + 5, 44, 3, t)
        else:
            s.box(x, 35, 3, x + 1, 40, 3, t)
            for y, r in ((40, 3), (41, 4), (42, 4), (43, 3), (44, 3), (45, 2), (46, 1)):
                s.box(x - r + 1, y, 3, x + r, y, 3, t)
    for (a, b) in ((-29, 0), (0, 29)):
        n = 28
        for q in range(n + 1):
            x = a + q
            y = 56 - int(round(4.0 * 5.0 * (q / float(n)) * (1.0 - q / float(n))))
            s.box(x, y, -2, x, y + 1, -2, "rope")
            if q % 5 == 2:
                s.box(x, y - 4, -2, x + 1, y - 1, -2, ("wine", "blue", "gold", "bone")[(q // 5) % 4])
        s.box(a, 56, -2, a, 57, -1, "rope")
        s.box(b, 56, -2, b, 57, -1, "rope")
    s.box(-30, 0, -1, 29, 0, 0, "stone_d")
    s.markers = {"use": (0, 0, 12)}
    return s


# ------------------------------------------------------------------ first comers

def fresh_stump():
    """The stump of a tree three men could not have reached round, felled not long ago: pale rings, bark, roots, chips on the
    ground and the axe still in it."""
    s = _sq()
    for (a, b, d) in disc_cells(17.0):
        if d < 12 or hash3(a // 2, 0, b // 2, 3) % 2:
            s.put(a, 0, b, "raw" if hash3(a, 0, b, 5) % 5 == 0 else "earth")
    for (a, b, d) in disc_cells(9.5):
        for y in range(1, 9):
            if d < 9.5 - (0.0 if y < 3 else 1.0):
                s.put(a, y, b, "bark_d" if hash3(a, 0, b, 6) % 3 == 0 else "bark")
        if d < 8.0:
            s.put(a, 9, b, "ring" if int(d) % 2 else "raw")
    for k in range(5):
        a = math.tau * k / 5.0 + 0.5
        for o in range(8, 14):
            x, z = int(o * math.cos(a)), int(o * math.sin(a))
            s.box(x, 0, z, x + 1, max(1, 5 - (o - 8)), z + 1, "bark_d")
    s.box(2, 10, -1, 2, 13, 2, "steel")
    s.box(2, 12, 3, 2, 13, 4, "steel")
    s.line((2.5, 13.5, -1.0), (2.5, 22.5, -9.0), "raw_d")
    s.line((2.5, 12.5, -1.0), (2.5, 21.5, -9.0), "raw_d")
    s.markers = {"use": (0, 0, 17)}
    return s


def timber_stack():
    """New timber: twelve squared beams laid crosswise to dry, pale at the sawn ends, a two-man saw leaned against them."""
    s = _sq()
    for layer in range(4):
        y = layer * 5
        if layer % 2 == 0:
            for z in (-13, -7, -1, 5, 11):
                s.box(-26, y, z, 25, y + 4, z + 3, "raw" if (z + layer) % 4 else "raw_d")
                s.box(-26, y + 1, z + 1, -26, y + 3, z + 2, "ring")
                s.box(25, y + 1, z + 1, 25, y + 3, z + 2, "ring")
        else:
            for x in (-22, -8, 6, 20):
                s.box(x, y, -14, x + 3, y + 4, 15, "raw_d" if x % 3 else "raw")
                s.box(x + 1, y + 1, 15, x + 2, y + 3, 15, "ring")
    for x in range(-14, 13):
        s.box(x, 6 + (abs(x) // 5), 16, x, 10, 16, "steel")
    for x in (-15, 13):
        s.box(x, 6, 16, x + 1, 14, 16, "wood_d")
    s.box(-14, 0, 16, -13, 6, 16, "wood_d")
    s.markers = {"use": (0, 0, 26)}
    return s


def first_post():
    """The first post the first comers set: a whole trunk with the bark still on its foot, squared above, notched down two sides,
    one notch a household, a strip of the first sail nailed under its cap."""
    s = _sq()
    for (a, b, d) in disc_cells(9.0):
        s.box(a, 0, b, a, 1, b, "stone_d" if d > 6 else "earth")
    s.rounded(-5, 2, -5, 4, 12, 4, "bark")
    s.box(-4, 13, -4, 3, 48, 3, "raw_d")
    for y in range(14, 46, 2):
        if hash3(y, 0, 0, 3) % 7:
            s.box(-4, y, 3, -2, y, 3, "dark")
        if hash3(y, 1, 0, 3) % 5:
            s.box(1, y, 3, 3, y, 3, "dark")
        s.box(3, y, -3, 3, y, -1, "dark")
        s.box(-4, y, 0, -4, y, 2, "dark")
    s.box(-5, 49, -5, 4, 50, 4, "wood_d")
    s.box(-3, 51, -3, 2, 51, 2, "wood_d")
    s.box(-7, 36, 4, 6, 47, 4, "canvas")
    s.box(-7, 36, 4, -4, 38, 4, None)
    s.box(3, 36, 4, 6, 37, 4, None)
    for k in range(5):                                                     # a roof, a door: a house
        s.box(-1 - k, 45 - k, 5, k, 45 - k, 5, "wine_d")
    s.box(-4, 38, 5, 3, 40, 5, "wine_d")
    s.box(-1, 38, 5, 0, 39, 5, None)
    s.markers = {"use": (0, 0, 14)}
    return s


# ------------------------------------------------------------------ too many roads, too many holes

def many_arms():
    """A signpost with nine arms that point everywhere, nailed on one over the other for as long as there have been roads."""
    s = _sq()
    for (a, b, d) in disc_cells(10.0):
        s.box(a, 0, b, a, 1 if d < 8 else 0, b, "stone" if hash3(a // 3, 0, b // 3, 2) % 3 else "stone_d")
    s.box(-2, 2, -2, 1, 60, 1, "wood_d")
    s.box(-1, 61, -1, 0, 62, 0, "iron")
    arms = ((0, 55, 24), (3, 51, 20), (1, 47, 26), (2, 43, 18), (0, 38, 22), (1, 34, 17), (3, 30, 25), (2, 26, 20), (0, 22, 16))
    for k, (q, y, n) in enumerate(arms):
        mat = ("wood_l", "wood", "raw_d")[k % 3]
        for t in range(-4, n):
            tip = max(0, t - (n - 3))
            for h in range(tip, 4 - (1 if tip else 0)):
                a, b = (t, 2) if q == 0 else ((-t - 1, 2) if q == 2 else ((2, t) if q == 1 else (-3, -t - 1)))
                s.put(a, y + h, b, "ink" if h == 2 and 4 <= t < n - 4 and t % 4 else mat)
    s.markers = {"use": (0, 0, 16)}
    return s


def rope_rack():
    """What people buy who go down: a rack with coils of rope and two lanterns, picks leaned against it, and beside it a slanted
    board with a map of the holes, most of it still white."""
    s = _sq()
    s.box(-28, 0, -5, 27, 0, 5, "mud")
    for x in (-26, -2):
        s.box(x, 1, -2, x + 1, 31, -1, "wood_d")
        s.box(x, 1, -4, x + 1, 1, 3, "wood_d")
    s.box(-28, 27, -2, 1, 28, -1, "wood")
    for k, x in enumerate((-20, -11)):
        for (a, b, d) in disc_cells(4.6, 2.4):
            s.box(x + a, 20 + b, 0, x + a, 20 + b, 1, "rope" if (a + b) % 4 else "straw_d")
        s.box(x, 24, 0, x, 28, 0, "rope")
    for x in (-24, -5):
        s.box(x, 26, 0, x, 28, 0, "iron")
        s.box(x - 1, 21, -1, x + 1, 25, 1, "iron")
        s.box(x, 22, 2, x, 24, 2, "wax")
    for x in (-17, -13):
        s.line((x + 0.5, 1.0, 3.0), (x + 0.5, 19.0, -0.5), "wood_l")
        s.line((x + 0.5, 2.0, 3.0), (x + 0.5, 20.0, -0.5), "wood_l")
        s.box(x - 3, 15, 0, x + 4, 16, 1, "steel")
    for x in (7, 24):
        s.box(x, 1, -3, x + 1, 26, -2, "wood_d")
    for y in range(12, 28):
        z = -1 + (27 - y) // 4
        s.box(5, y, z, 27, y, z, "wood")
        s.box(5, y, z - 1, 27, y, z - 1, "wood_d")
        s.box(7, y, z + 1, 25, y, z + 1, "page")
    for (x, y) in ((10, 24), (12, 21), (15, 22), (19, 16), (22, 24), (9, 15)):
        z = (27 - y) // 4 + 1
        s.box(x, y, z, x + 1, y, z, "wine")
    for x in range(10, 20):
        y = 22 - (x - 10) // 2
        s.put(x, y, (27 - y) // 4 + 1, "ink")
    s.box(-2, 0, -5, 8, 0, -1, "mud")
    s.markers = {"use": (0, 0, 14)}
    return s


def knot_rail():
    """The rail of knots: a long smooth rail on three posts from which cords hang in dozens, each with a knot, some with a rag, a
    ring or a feather in it; at one end the untied ones, frayed and grey."""
    s = _sq()
    for x in (-27, -1, 25):
        s.box(x, 0, -1, x + 1, 24, 0, "wood_d")
        s.box(x - 1, 0, -3, x + 2, 1, 2, "stone_d")
    s.box(-29, 25, -1, 28, 26, 0, "wood_l")
    for k, x in enumerate(range(-24, 24, 2)):
        if x in (-2, 0):
            continue
        n = 6 + hash3(x, 0, 0, 4) % 9
        old = x > 12
        s.box(x, 25 - n, 1, x, 26, 1, "grey" if old else ("rope" if k % 3 else "straw_d"))
        if not old:
            y = 25 - n + 2
            s.box(x - 1 if x > -24 else x, y, 1, x, y + 1, 2, "rope")
            if k % 4 == 1:
                s.box(x, y - 2, 2, x, y - 1, 2, ("wine", "brass", "feather", "blue")[(k // 4) % 4])
                s.put(x, y, 2, "rope")
    s.markers = {"use": (0, 0, 12)}
    return s


# ------------------------------------------------------------------ what two stories leave behind (lines petition, beams)

def stone_stack():
    """Squared blocks left over from forty loads: seven of them in a loose stack, moss on the tops that lay upward, a crown and a
    number cut in each."""
    s = _sq()
    for k, (x, y, z) in enumerate(((-24, 0, -8), (-7, 0, -9), (10, 0, -7), (-22, 0, 5), (-15, 9, -7), (2, 9, -8), (-6, 18, -7))):
        s.box(x, y, z, x + 14, y + 8, z + 11, "stone" if k % 2 else "marble_d")
        for a in range(x, x + 15):
            for b in range(z, z + 12):
                if hash3(a // 2, y, b // 2, 5) % 3 == 0:
                    s.put(a, y + 8, b, "moss")
        f = z + 12
        s.box(x + 3, y + 3, f, x + 7, y + 3, f, "ink")
        for a in (3, 5, 7):
            s.box(x + a, y + 4, f, x + a, y + 5, f, "ink")
        s.box(x + 10, y + 2, f, x + 10, y + 5, f, "ink")
    s.markers = {"use": (0, 0, 20)}
    return s


def ledger_desk():
    """A writing desk out of doors: four legs, a slanted top with a great open book on it, a flower laid in the fold."""
    s = _sq()
    for x in (-11, 9):
        for z in (-7, 5):
            s.box(x, 0, z, x + 1, 15, z + 1, "wood_d")
        s.box(x, 0, -8, x + 1, 1, 7, "wood_d")
    s.box(-12, 1, -7, 11, 1, -6, "wood")
    for z in range(-8, 8):
        y = 16 + (7 - z) // 4
        s.box(-13, y, z, 12, y, z, "wood" if z % 5 else "wood_d")
    for z in range(-6, 6):
        y = 17 + (7 - z) // 4
        s.box(-10, y, z, 9, y, z, "wine_d")
        s.box(-9, y + 1, z, -1, y + 1, z, "page")
        s.box(0, y + 1, z, 8, y + 1, z, "page")
        if z % 2 == 0 and -5 < z < 5:
            s.box(-8, y + 1, z, -3, y + 1, z, "ink")
            s.box(2, y + 1, z, 7 if z != 2 else 4, y + 1, z, "ink")
    for z in range(-3, 2):
        s.put(-1, 19 + (7 - z) // 4, z, "herb")
    s.box(-2, 22, -4, 0, 22, -3, "flower")
    s.markers = {"use": (0, 0, 16)}
    return s


def left_bag():
    """A bag packed for a week and left on a low stone: canvas, a strap, a folded shirt showing under the flap."""
    s = _sq()
    s.box(-9, 0, -6, 8, 4, 5, "stone")
    s.box(-9, 4, -6, 8, 4, 5, "stone_d")
    s.rounded(-7, 5, -4, 6, 14, 3, "sack")
    s.box(-7, 12, -5, 6, 15, 4, "canvas_d")
    s.box(-7, 9, 4, 6, 12, 4, "canvas_d")
    s.box(-4, 13, 5, 3, 14, 5, "page")
    s.box(-3, 8, 5, -2, 12, 5, "wood_d")
    s.box(1, 8, 5, 2, 12, 5, "wood_d")
    s.line((-7.5, 14.5, 0.0), (0.0, 20.5, 0.0), "wood_d")
    s.line((0.0, 20.5, 0.0), (6.5, 14.5, 0.0), "wood_d")
    s.markers = {"use": (0, 0, 13)}
    return s


def empty_frame():
    """The frame of a town bell without its bell: two braced posts, a beam with the worn iron hook, a rope's end, a paper."""
    s = _sq()
    s.box(-15, 0, -5, 14, 1, 4, "stone_d")
    for x in (-13, 11):
        s.box(x, 2, -1, x + 2, 38, 1, "wood_d")
        s.box(x, 2, -4, x + 2, 3, 3, "wood")
    s.box(-16, 39, -2, 15, 41, 1, "wood")
    for k in range(5):
        s.box(-10 + k, 34 + k, 0, -9 + k, 35 + k, 0, "wood")
        s.box(8 - k, 34 + k, 0, 9 - k, 35 + k, 0, "wood")
    s.box(-1, 35, 0, 0, 38, 0, "iron")
    s.box(1, 35, 0, 1, 36, 0, "iron")
    s.box(-1, 22, 0, -1, 35, 0, "rope")
    s.box(11, 20, 2, 13, 25, 2, "page")
    s.box(11, 22, 3, 12, 22, 3, "ink")
    s.markers = {"use": (0, 0, 12)}
    return s


def gate_house():
    """The house in the wall: a small house of new timber whose back is a piece of the palisade, sharpened logs to both sides, a
    door and a shutter with light behind it to the town, a turf roof and a bit of chimney."""
    s = _sq()
    s.box(-44, 0, -14, 43, 0, 16, "earth")
    for x in range(-44, 43, 5):                                            # the wall goes through it
        h = 40 + hash3(x, 0, 0, 2) % 4
        inside = -26 <= x <= 22
        s.box(x, 1, -14, x + 3, h, -11, "raw_d" if inside else "bark")
        s.box(x + 1, h + 1, -13, x + 2, h + 2, -12, "raw" if inside else "bark_d")
        s.box(x + 4, 1, -13, x + 4, h - 3, -12, "bark_d")
    s.box(-44, 18, -10, 43, 20, -10, "bark_d")
    for y in range(1, 27):                                                 # the house: laid beams
        m = "raw" if (y // 4) % 2 else "raw_d"
        s.box(-24, y, -10, -22, y, 13, m)
        s.box(21, y, -10, 23, y, 13, m)
        s.box(-24, y, 11, 23, y, 13, m)
    s.box(-4, 1, 11, 5, 21, 13, None)
    s.box(-4, 1, 11, 5, 21, 11, "wood_d")                                  # the door, set back
    s.box(-5, 22, 14, 6, 23, 14, "wood_l")
    for k in range(8):
        s.box(-4 + k, 22, 15, -4 + k, 22 + (k % 2), 15, "ink")
    s.box(3, 10, 12, 3, 11, 12, "iron")
    s.box(12, 11, 14, 17, 17, 14, "wood_d")                                # the shutter and the light in its seam
    s.box(14, 12, 14, 14, 16, 14, "coal")
    for k in range(13):                                                    # the roof
        s.box(-26, 27 + k, 16 - k, 25, 28 + k, 17 - k, "turf" if k % 3 else "turf_d")
        s.box(-26, 27 + k, -10 + max(0, k - 11), 25, 27 + k, 15 - k, "turf_d" if k == 12 else "raw_d")
    s.box(-19, 30, -4, -14, 47, 1, "stone")
    s.box(-18, 47, -3, -15, 47, 0, "dark")
    s.markers = {"use": (0, 0, 24)}
    return s


def build():
    out = {
        "ruler_column": ruler_column(), "realm_milestone": realm_milestone(), "petition_box": petition_box(),
        "watch_fire": watch_fire(), "names_boards": names_boards(),
        "lords_poles": lords_poles(), "road_stakes": road_stakes(),
        "town_scales": town_scales(), "league_poles": league_poles(),
        "fresh_stump": fresh_stump(), "timber_stack": timber_stack(), "first_post": first_post(),
        "many_arms": many_arms(), "rope_rack": rope_rack(), "knot_rail": knot_rail(),
        "stone_stack": stone_stack(), "ledger_desk": ledger_desk(), "left_bag": left_bag(), "empty_frame": empty_frame(), "gate_house": gate_house(),
    }
    return {k: _one_piece(s) for k, s in out.items()}


SHEETS = [
    ("sq_empire", "One crown: the ruler's column, milestone, petition box", ["ruler_column", "realm_milestone", "petition_box"]),
    ("sq_dark", "The hungry dark: the watch fire, the boards of the missing", ["watch_fire", "names_boards"]),
    ("sq_lords", "Whose town: the lords' poles, stakes by the road", ["lords_poles", "road_stakes"]),
    ("sq_free", "Everybody's scales, the league's poles", ["town_scales", "league_poles"]),
    ("sq_first", "First comers: stump, timber, the first post", ["fresh_stump", "timber_stack", "first_post"]),
    ("sq_wide", "Too many roads: signpost, rope rack, rail of knots", ["many_arms", "rope_rack", "knot_rail"]),
    ("sq_left_a", "What the petition leaves: stones, the register, a bag, the empty frame", ["stone_stack", "ledger_desk", "left_bag", "empty_frame"]),
    ("sq_left_b", "What the twelve beams leave: the house in the wall", ["gate_house"]),
]
