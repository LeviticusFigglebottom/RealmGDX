"""Cloud CT: what a home has of its people (HouseRecipe, towns/house_recipe.json; docs/cloud/ct/RECIPE.md). 1 voxel = 1/32 m: seen from a metre.

    hw_<trade>   where the head of the house works: at most 40 x 20 voxels of floor (HomeSpots' slot "work")
    ho_<thing>   the one odd thing: at most 24 x 16
    hk_<kin>     what tells who lives there: at most 24 x 16
Front toward +z, the back against a wall; the origin is the middle of its floor. Every thing stands on its own feet and is one piece."""
import math

from aip_places import _one_piece
from aip_prides import PAL as PRIDES_PAL, _hollow, _turned
from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = dict(PRIDES_PAL)
PAL.update({
    "oak": ("#6d4c2f", "WOOD"), "oak_d": ("#543a24", "WOOD"), "oak_l": ("#86613d", "WOOD"), "pine": ("#a98455", "WOOD"), "pine_d": ("#8f6d43", "WOOD"),
    "pine_l": ("#c0a071", "WOOD"), "ironw": ("#45474b", "METAL"), "iron_l": ("#6b6e73", "METAL"), "steelw": ("#8b9094", "METAL"), "linen": ("#cfc6ae", "CLOTH"),
    "linen_d": ("#b5ab92", "CLOTH"), "redc": ("#8c3b34", "CLOTH"), "redc_d": ("#6d2c28", "CLOTH"), "bluec": ("#4a6079", "CLOTH"), "bluec_d": ("#394b60", "CLOTH"),
    "greenc": ("#5b6b45", "CLOTH"), "greenc_d": ("#475436", "CLOTH"), "ochrec": ("#ab8646", "CLOTH"), "leather": ("#6b4529", "CLOTH"), "leather_d": ("#4f321d", "CLOTH"),
    "leather_l": ("#87603c", "CLOTH"), "wicker": ("#a98a55", "WOOD"), "wicker_d": ("#8a6e40", "WOOD"), "wicker_l": ("#c1a46d", "WOOD"), "straww": ("#bd9f58", "MATTE"),
    "straww_d": ("#9c8145", "MATTE"), "paperw": ("#dacfae", "MATTE"), "paperw_d": ("#c0b48f", "MATTE"), "inkw": ("#25222a", "MATTE"), "clayw": ("#9a5f40", "MATTE"),
    "clayw_d": ("#7b4931", "MATTE"), "glazew": ("#4f6f5c", "MATTE"), "dough": ("#dccfaa", "MATTE"), "crustw": ("#a8763c", "MATTE"), "crustw_d": ("#82572c", "MATTE"),
    "burntl": ("#2e2824", "MATTE"), "wool": ("#d6cfbd", "CLOTH"), "wool_d": ("#bdb5a1", "CLOTH"), "leafw": ("#55713f", "LEAF"), "leafw_d": ("#415830", "LEAF"),
    "flowerw": ("#a06a86", "LEAF"), "stonew": ("#8f8a7d", "STONE"), "stonew_d": ("#76716a", "STONE"), "waxw": ("#ddd2af", "MATTE"), "waxw_d": ("#c3b78f", "MATTE"),
    "flamew": ("#ffc061", "MATTE", True), "honeyw": ("#b28740", "GLASS"), "glassw": ("#6f9a86", "GLASS"), "brassw": ("#a5874a", "METAL"), "brassw_d": ("#84693a", "METAL"),
    "furw": ("#8d6a48", "CLOTH"), "furw_d": ("#6e5036", "CLOTH"), "furw_l": ("#b5936c", "CLOTH"), "catw": ("#5b5651", "CLOTH"), "catw_d": ("#45413d", "CLOTH"), "hemp": ("#a5936a", "CLOTH"),
    "hemp_d": ("#88784f", "CLOTH"), "paintw": ("#9a4a3c", "WOOD"), "skinw": ("#c8a585", "WOOD"), "waterw": ("#5f7c86", "GLASS"),
})


def _h():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    s.meta["voxel_m"] = 1.0 / 32.0
    return s


def _planks(s, x0, y0, z0, x1, y1, z1, a="pine", b="pine_d", w=5, salt=0):
    """A top of boards running along x, each its own tone."""
    for z in range(z0, z1 + 1):
        m = a if hash3((z - z0) // w, 0, 0, salt) % 2 else b
        s.box(x0, y0, z, x1, y1, z, m)


def _bench(s, x0, x1, z0, z1, top, salt=0, thick=2, leg="oak", a="pine", b="pine_d"):
    """A work bench: four legs, a stretcher, a top of boards whose upper face is at `top`."""
    for x in (x0 + 1, x1 - 3):
        for z in (z0 + 1, z1 - 3):
            s.box(x, 0, z, x + 2, top - thick, z + 2, leg)
        s.box(x, 5, z0 + 3, x + 2, 6, z1 - 3, "oak_d")
    s.box(x0 + 3, 7, (z0 + z1) // 2, x1 - 3, 8, (z0 + z1) // 2 + 1, "oak_d")
    _planks(s, x0, top - thick + 1, z0, x1, top, z1, a, b, salt=salt)


def _stool(s, cx, cz, top=14, r=5, mat="pine"):
    for (a, b, d) in disc_cells(r):
        s.box(cx + a, top - 1, cz + b, cx + a, top, cz + b, mat if d < r - 1 else "pine_d")
    for (dx, dz) in ((-3, -3), (2, -3), (-3, 2), (2, 2)):
        s.box(cx + dx, 0, cz + dz, cx + dx, top - 2, cz + dz, "oak")


def _pot(s, cx, y, cz, r, h, mat="clayw", lid=None):
    _turned(s, cx, cz, [(y, r * 0.75), (y + h // 3, r), (y + 2 * h // 3, r), (y + h, r * 0.7)], mat)
    if lid:
        for (a, b, d) in disc_cells(r * 0.7):
            s.put(cx + a, y + h + 1, cz + b, lid)


def _basketw(s, cx, y, cz, r, h, fill=None):
    def m(a, yy, b, d, rr):
        return "wicker_l" if yy == y + h else ("wicker" if (yy + (a + b) // 2) % 2 else "wicker_d")
    _turned(s, cx, cz, [(y, r * 0.8), (y + h, r)], m, 1.4)
    if fill:
        for (a, b, d) in disc_cells(r - 1.2):
            top = y + h - 1 + (1 if d < r * 0.55 else 0)
            s.box(cx + a, y + 1, cz + b, cx + a, top, cz + b, fill if hash3(a // 2, 0, b // 2, 9) % 3 else fill + "_d")


def _rack(s, x0, x1, z, y0, y1, mat="oak"):
    """A frame against the wall: two posts on feet and a rail."""
    for x in (x0, x1 - 1):
        s.box(x, 0, z, x + 1, y1, z + 1, mat)
        s.box(x, 0, z, x + 1, 1, z + 7, mat)
    for y in (y0, y1):
        s.box(x0, y - 1, z, x1, y, z + 1, mat)


def _wheel(s, cx, cy, z0, z1, r, rim="oak", spoke="pine", n=8):
    for x in range(-r - 1, r + 2):
        for y in range(-r - 1, r + 2):
            d = math.hypot(x, y)
            if d <= r + 0.3 and d > r - 2.2:
                s.box(cx + x, cy + y, z0, cx + x, cy + y, z1, "ironw" if d > r - 0.7 else rim)
            elif d <= 2.6:
                s.box(cx + x, cy + y, z0 - (1 if d < 1.5 else 0), cx + x, cy + y, z1 + (1 if d < 1.5 else 0), "oak_d")
            elif d <= r:
                a = math.atan2(y, x) * n / (2 * math.pi)
                if abs(a - round(a)) * 2 * math.pi * d / n < 0.8:
                    s.box(cx + x, cy + y, z0, cx + x, cy + y, z1 - (1 if z1 > z0 else 0), spoke)


def _boot(s, x, y, z, h=8, mat="leather", big=1):
    """A boot, its toe toward +z."""
    k = big
    s.box(x, y, z, x + 3 * k, y + 2 * k, z + 7 * k, mat)
    s.box(x, y, z, x + 3 * k, y, z + 7 * k, "leather_d")
    s.box(x, y + 2 * k, z, x + 3 * k, y + h * k, z + 3 * k, mat)
    s.box(x, y + h * k, z, x + 3 * k, y + h * k, z + 3 * k, "leather_l")
    for i in range(1, h * k - 2 * k, 2):
        s.put(x + 3 * k // 2, y + 2 * k + i, z + 3 * k, "leather_l")


def _candle(s, x, y, z, h):
    s.box(x, y, z, x + 1, y + h - 1, z + 1, "waxw")
    s.put(x, y + h, z, "flamew")


def _book(s, x, y, z, w, d, h, mat):
    s.box(x, y, z, x + w, y + h, z + d, mat)
    s.box(x + 1, y + 1, z + d, x + w, y + h - 1, z + d, "paperw")


# ------------------------------------------------------------------ where the head of the house works

def hw_carter():
    """A wheel taken off and laid against its trestle, a hub on the bench, rope, the slate of who owes what."""
    s = _h()
    _bench(s, -19, 1, -9, 5, 22, 1)
    s.box(-16, 23, -6, -7, 29, 1, "oak_l")
    s.box(-15, 24, 2, -8, 28, 2, "oak_d")
    s.box(-13, 25, 3, -10, 27, 3, "ironw")
    for (a, b, d) in disc_cells(4.5):
        if d > 2:
            s.box(-2 + a, 23, -3 + b, -2 + a, 25, -3 + b, "hemp" if (a + b) % 3 else "hemp_d")
    _wheel(s, 10, 9, 5, 7, 9)
    s.box(8, 0, -9, 12, 1, 9, "oak")
    s.box(9, 1, -4, 11, 20, 4, "oak")
    s.box(-4, 21, -9, 14, 44, -9, "oak_d")
    s.box(-3, 24, -8, 13, 43, -8, "slate")
    for i, n in enumerate((9, 5, 12, 3)):
        s.box(-1, 40 - i * 4, -7, -1 + n, 40 - i * 4, -7, "chalk")
    return s


def hw_baker():
    """The trough with its dough under a cloth, a floured board, and the loaves on their rack over it."""
    s = _h()
    _bench(s, -19, 19, -9, 8, 24, 2)
    s.box(-18, 25, -6, -2, 31, 6, "oak_l")
    s.box(-16, 27, -4, -4, 31, 4, "dough")
    s.blob((-10.0, 31.0, 0.0), (5.5, 3.0, 4.0), "dough")
    s.box(-18, 32, -5, -12, 32, 5, "linen")
    s.box(1, 25, -5, 16, 25, 6, "chalk")
    s.blob((7.0, 27.0, 1.0), (4.0, 2.6, 3.0), "dough")
    s.box(-19, 24, -9, -18, 55, -8, "oak")
    s.box(18, 24, -9, 19, 55, -8, "oak")
    for k, y in enumerate((38, 47)):
        s.box(-19, y, -9, 19, y + 1, -3, "pine")
        for i in range(4):
            x = -14 + i * 9
            if (i, k) != (2, 1):
                s.blob((x + 0.0, y + 4.0, -5.5), (3.8, 2.8, 3.0), lambda a, b, c: "crustw" if b > -0.2 else "crustw_d")
    return s


def hw_shoemaker():
    """A low bench with a last on it, a shoe half sewn, pairs waiting in a row under it, soles on a wire."""
    s = _h()
    _bench(s, -15, 10, -7, 5, 15, 3)
    s.box(-10, 16, -3, -8, 22, -1, "ironw")
    s.box(-11, 22, -4, -7, 24, 4, "pine_l")
    _boot(s, 0, 16, -3, 7)
    for i in range(3):
        _boot(s, -18 + i * 12, 0, 2 if i != 1 else 1, 4 + i, ("leather", "leather_l", "leather_d")[i])
        _boot(s, -13 + i * 12, 0, 2 if i != 1 else 1, 4 + i, ("leather", "leather_l", "leather_d")[i])
    _rack(s, -19, 19, -10, 34, 46)
    for i in range(6):
        x = -15 + i * 6
        s.box(x, 36, -8, x + 2, 44, -8, "leather_l" if i % 2 else "leather")
        s.box(x + 1, 44, -8, x + 1, 45, -8, "hemp")
    return s


def hw_stitcher():
    """A wide table with cloth half cut, shears and chalk, and a coat on its form beside it."""
    s = _h()
    _bench(s, -19, 6, -9, 8, 24, 4)
    s.box(-17, 25, -7, 3, 25, 5, "bluec")
    s.box(-17, 15, 9, -6, 25, 9, "bluec")
    s.box(-17, 25, 6, -6, 25, 9, "bluec")
    for x in range(-15, 2, 3):
        s.put(x, 26, -2, "chalk")
    s.line((-4, 26, 0), (2, 26, 4), "steelw")
    s.line((-4, 26, 3), (2, 26, 0), "steelw")
    for i, m in enumerate(("redc", "ochrec", "greenc")):
        s.box(-18 + i * 7, 25, -9, -13 + i * 7, 29, -8, m)
    s.box(11, 0, -6, 17, 1, 2, "oak")
    s.box(13, 2, -3, 15, 18, -1, "oak")
    s.blob((14.0, 28.0, -2.0), (5.0, 11.0, 4.5), lambda a, b, c: "redc_d" if c > 0.55 and abs(a) < 0.12 else "redc", 2.6)
    s.box(12, 38, -4, 15, 41, -1, "linen")
    for y in (24, 28, 32):
        s.put(14, y, 3, "brassw")
        s.put(14, y, 2, "redc")
    return s


def hw_joiner():
    """A bench with a vice, a chair on it without its back, shavings, planes on the wall board."""
    s = _h()
    _bench(s, -19, 19, -9, 5, 25, 5, 3, "oak_d")
    s.box(-17, 17, 6, -8, 25, 8, "oak")
    s.box(-13, 20, 9, -12, 21, 9, "ironw")
    s.box(-16, 20, 9, -10, 20, 9, "oak_l")
    for x in (2, 12):
        for z in (-6, 1):
            s.box(x, 26, z, x + 1, 36, z + 1, "pine_d")
    s.box(1, 37, -7, 14, 38, 3, "pine_l")
    s.box(2, 39, -6, 3, 43, -5, "pine_d")
    for i in range(14):
        x, z = -15 + hash3(i, 1, 0, 3) % 14, -6 + hash3(i, 2, 0, 3) % 9
        s.put(x, 26, z, "pine_l")
    for i in range(40):
        x, z = -18 + hash3(i, 3, 0, 3) % 36, 5 + hash3(i, 4, 0, 3) % 4
        s.put(x, 0, z, "pine_l")
    s.box(-19, 1, -8, 19, 2, 3, "pine_d")
    return s


def hw_herbs():
    """A table with a mortar and jars, no two alike, and the bunches hung over it, each on a thread of its own."""
    s = _h()
    _bench(s, -19, 19, -9, 6, 24, 6)
    _turned(s, -10, 0, [(25, 3.2), (28, 4.0), (31, 5.0)], "stonew", 1.6)
    s.line((-10, 27, 0), (-6, 35, 2), "stonew_d")
    s.box(-11, 26, -1, -9, 27, 1, "stonew_d")
    for i, (x, r, h, m, l) in enumerate(((0, 3, 7, "clayw", "linen"), (7, 2, 10, "glassw", "oak"), (13, 4, 6, "glazew", "linen"), (17, 2, 8, "clayw_d", "waxw"))):
        _pot(s, x, 25, -3 + (i % 2) * 4, r, h, m, l)
    s.box(-19, 24, -9, -18, 56, -8, "oak")
    s.box(18, 24, -9, 19, 56, -8, "oak")
    s.box(-19, 55, -9, 19, 56, -7, "oak")
    for i in range(6):
        x = -14 + i * 6
        m = ("leafw", "leafw_d", "flowerw", "straww", "leafw", "greenc")[i]
        s.box(x, 50, -8, x, 54, -8, "hemp")
        n = 6 + hash3(i, 0, 0, 2) % 4
        for y in range(50 - n, 50):
            w = 1 + (50 - y) // 3
            s.box(x - w, y, -9, x + w - 1, y, -7, m if hash3(x, y, 0, 4) % 4 else "leafw_d")
    return s


def hw_washer():
    """A tub of suds with its board, a line of linen over it, slips of paper pinned to what is whose."""
    s = _h()
    def m(a, y, b, d, r):
        return "ironw" if y in (4, 12) else ("oak_l" if int(math.atan2(b, a) * 3) % 2 else "oak")
    _turned(s, -8, 0, [(0, 8.4), (15, 9.4)], m, 1.5)
    for (a, b, d) in disc_cells(7.9):
        s.box(-8 + a, 1, b, -8 + a, 12 + (hash3(a // 2, 0, b // 2, 3) % 3 == 0), b, "chalk" if hash3(a // 2, 0, b // 2, 3) % 3 == 0 else "waterw")
    for y in range(6, 22):
        z = 6 - (y - 6) // 3
        s.box(-12, y, z, -5, y, z + 1, "pine_l" if y % 2 else "pine_d")
    _basketw(s, 11, 0, 2, 6, 9, "wool")
    _rack(s, -19, 19, -9, 48, 52)
    for i, (x, w, h, c) in enumerate(((-16, 8, 15, "linen"), (-5, 5, 19, "bluec"), (3, 7, 12, "linen_d"), (13, 4, 16, "redc"))):
        s.box(x, 48 - h, -7, x + w, 47, -7, c)
        s.box(x, 48, -7, x + w, 48, -7, c)
        s.box(x + 1, 45, -6, x + 2, 46, -6, "paperw")
    return s


def hw_plough():
    """A bench for boots, the harness over it, seed laid out to dry on a board, a sack and the share to be filed."""
    s = _h()
    _bench(s, -19, 8, -8, 4, 16, 7)
    _planks(s, -17, 17, -7, -3, 17, 3, "linen", "linen_d", 3)
    for i in range(40):
        s.put(-16 + hash3(i, 0, 0, 5) % 13, 18, -6 + hash3(i, 1, 0, 5) % 9, "straww" if i % 3 else "crustw")
    _boot(s, 0, 17, -4, 8, "leather_d")
    for i in range(2):
        _boot(s, -16 + i * 6, 0, 1, 9, "leather")
    for (y, r) in ((0, 5.6), (1, 6.2), (2, 6.4), (3, 6.4), (4, 6.2), (5, 5.6), (6, 5.2), (7, 4.8), (8, 5.2), (9, 5.6)):
        for (a, b, d) in disc_cells(r):
            s.put(13 + a, y, b, "straww" if y == 9 and d < 4 else ("hemp" if (a + y) % 5 else "hemp_d"))
    _rack(s, -19, 19, -10, 30, 44)
    for i in range(3):                                                        # collar and traces
        x = -13 + i * 11
        for (a, b, d) in disc_cells(6.0):
            if d > 3.4 and b > -6:
                s.box(x + a, 37 + b, -8, x + a, 37 + b, -7, "leather" if i % 2 == 0 else "leather_l")
    return s


def hw_soldier():
    """A chest with the helmet on it, the sword on its pegs over it, oiled, dice and a map on a small table."""
    s = _h()
    s.box(-18, 0, -8, 2, 11, 5, "oak")
    s.box(-18, 12, -8, 2, 13, 5, "oak_l")
    for x in (-15, -2):
        s.box(x, 0, 6, x + 1, 13, 6, "ironw")
    s.box(-9, 8, 6, -7, 11, 6, "brassw")
    s.blob((-10.0, 17.0, -1.0), (4.6, 5.0, 5.0), lambda a, b, c: "iron_l" if abs(a) < 0.15 else "steelw")
    s.box(-15, 14, -6, -6, 14, 4, "steelw")
    s.box(-11, 14, 3, -10, 19, 4, "steelw")
    _bench(s, 6, 19, -7, 6, 20, 2)
    s.box(7, 21, -5, 17, 21, 4, "paperw")
    s.polyline([(8, 21, -3), (11, 21, 0), (14, 21, -1), (16, 21, 3)], "bluec")
    s.put(12, 21, 2, "redc")
    for (x, z) in ((9, 3), (11, 4)):
        s.box(x, 22, z - 2, x + 1, 23, z - 1, "waxw")
    _rack(s, -19, 19, -10, 30, 42)
    s.box(-15, 35, -8, 9, 37, -8, "steelw")
    s.box(-16, 36, -8, -16, 36, -8, "steelw")
    s.box(10, 32, -8, 11, 40, -8, "brassw")
    s.box(12, 35, -8, 16, 37, -8, "leather")
    for x in (-10, 5):
        s.box(x, 30, -8, x + 1, 42, -8, "oak_d")
    return s


def hw_saddler():
    """A saddle on its horse, straps and buckles on the wall, the stitching clamp between two boards."""
    s = _h()
    for x in (-17, 1):
        s.line((x, 0, -7), (x, 22, -1), "oak")
        s.line((x + 1, 0, -7), (x + 1, 22, -1), "oak")
        s.line((x, 0, 7), (x, 22, 1), "oak")
        s.line((x + 1, 0, 7), (x + 1, 22, 1), "oak")
    s.box(-19, 21, -2, 4, 24, 2, "oak_l")
    for x in range(-15, 1):
        t = (x + 7.5) / 8.0
        y = 25 + int(5 * t * t)
        s.box(x, 24, -4, x, y, 4, "leather")
        s.box(x, y + 1, -3, x, y + 1, 3, "leather_l")
        if abs(t) < 0.7:
            s.box(x, 12, -6, x, 24, -5, "leather_d")
            s.box(x, 12, 5, x, 24, 6, "leather_d")
    for z in (-6, 6):
        s.box(-8, 4, z, -7, 12, z, "leather_l")
        s.box(-10, 2, z, -5, 3, z, "ironw")
    _stool(s, 13, 3, 13, 4)
    s.box(12, 14, 2, 13, 26, 4, "pine_l")
    s.box(10, 22, 3, 15, 27, 3, "leather")
    _rack(s, -19, 19, -10, 36, 46)
    for i in range(7):
        x = -15 + i * 5
        s.box(x, 46 - 8 - hash3(i, 0, 0, 7) % 6, -8, x + 1, 45, -8, "leather" if i % 2 else "leather_l")
        s.box(x, 44, -7, x + 1, 45, -7, "brassw")
    return s


def hw_scribe():
    """A slanted desk by a candle, ink and quills, the letters nobody has fetched in their pigeonholes."""
    s = _h()
    _bench(s, -16, 10, -6, 8, 22, 9)
    for z in range(-4, 8):
        y = 23 + (7 - z) // 3
        s.box(-13, 23, z, 4, y, z, "oak_l")
        s.box(-10, y + 1, z, 1, y + 1, z, "paperw")
        if z % 2 == 0 and z < 5:
            s.box(-8, y + 1, z, -2 + hash3(z, 0, 0, 3) % 3, y + 1, z, "inkw")
    _pot(s, 7, 23, 3, 2, 3, "inkw")
    s.line((7, 27, 3), (9, 34, 1), "paperw")
    _candle(s, 7, 23, -4, 9)
    _stool(s, 15, 4, 13, 4)
    s.box(-19, 0, -9, -18, 54, -8, "oak")
    s.box(17, 0, -9, 18, 54, -8, "oak")
    s.box(-19, 36, -9, 18, 54, -9, "oak_d")
    for y in (36, 42, 48, 54):
        s.box(-19, y, -9, 18, y, -6, "oak")
    for x in range(-19, 19, 6):
        s.box(x, 36, -9, x, 54, -6, "oak")
        for k in range(3):
            if x < 12 and hash3(x, k, 0, 6) % 4:
                s.box(x + 1, 37 + k * 6, -8, x + 4, 37 + k * 6 + hash3(x, k, 1, 6) % 4, -7, "paperw" if hash3(x, k, 2, 6) % 3 else "paperw_d")
                s.put(x + 2, 37 + k * 6, -6, "redc")
    return s


def hw_baskets():
    """A low stool in a ring of withies, a basket half made with its stakes still standing, osiers soaking in a trough."""
    s = _h()
    _stool(s, 0, 3, 10, 5)
    for (a, b, d) in disc_cells(9.4):
        if d > 6.4 and hash3(a, 0, b, 3) % 5:
            s.put(a, 0, b, "wicker" if (a + b) % 2 else "wicker_l")
    _basketw(s, -12, 0, 1, 6, 8)
    for k in range(12):
        a = k * math.pi / 6
        x, z = -12 + int(round(5 * math.cos(a) - 0.5)), 1 + int(round(5 * math.sin(a) - 0.5))
        s.box(x, 6, z, x, 18 + k % 3, z, "wicker_d")
    s.box(-4, 0, 0, 4, 0, 0, "wicker")
    s.box(8, 0, -8, 18, 6, 6, "oak")
    s.box(9, 1, -7, 17, 6, 5, None)
    s.box(9, 1, -7, 17, 4, 5, "waterw")
    for i in range(9):
        s.line((9 + i, 3, 4), (9 + i, 20 + i % 4, -7), "wicker" if i % 2 else "wicker_d")
    s.box(3, 0, 0, 9, 0, 1, "wicker_l")
    _rack(s, -19, 19, -10, 34, 44)
    for i in range(3):
        x = -12 + i * 12
        for (a, b, d) in disc_cells(5.0):
            s.box(x + a, 38 + b, -8, x + a, 38 + b, -6 if d > 3.4 else -8, "wicker" if (a + b) % 2 else "wicker_d")
    return s


def hw_porter():
    """A carrying frame with its straps, loaded, a yoke with its hooks, the pad for the neck."""
    s = _h()
    for x in (-15, -3):
        s.box(x, 0, -7, x + 1, 40, -6, "oak")
    for y in (10, 22, 34):
        s.box(-15, y, -7, -2, y + 1, -6, "oak_l")
    s.box(-15, 8, -6, -2, 9, 4, "oak_l")
    s.box(-15, 0, -6, -14, 8, -5, "oak")
    for x in (-15, -3):
        s.box(x, 0, 2, x + 1, 8, 3, "oak")
    s.box(-14, 10, -5, -4, 19, 3, "pine")
    s.box(-14, 14, 4, -4, 15, 4, "hemp")
    s.box(-13, 20, -5, -6, 27, 1, "linen")
    s.box(-10, 20, 2, -9, 27, 2, "hemp")
    s.box(-10, 28, -5, -9, 28, 2, "hemp")
    s.box(4, 0, -7, 17, 1, 5, "oak")
    s.box(10, 2, -7, 11, 36, -6, "oak")
    s.box(1, 34, -5, 19, 36, -4, "pine_l")
    s.box(8, 33, -5, 13, 38, -3, "redc")
    for x in (2, 17):
        s.box(x, 18, -4, x, 33, -4, "hemp")
        s.box(x - 1, 16, -4, x + 1, 17, -4, "ironw")
    s.box(-2, 0, -7, 4, 1, -6, "oak")
    _pot(s, 11, 2, 0, 4, 9, "clayw", "linen")
    return s


def hw_carver():
    """A bench with a beast half out of its block, chisels in a roll, chips."""
    s = _h()
    _bench(s, -19, 19, -9, 6, 24, 10, 3)
    s.box(-15, 25, -6, 1, 31, 3, "pine")
    s.box(-15, 32, -6, -8, 40, 3, "pine")
    s.blob((-3.0, 35.0, -1.5), (6.5, 5.0, 3.6), lambda a, b, c: "pine_l" if b > 0 else "pine")
    s.blob((4.0, 40.0, -1.5), (3.6, 3.6, 3.0), "pine_l")
    s.box(6, 37, -3, 9, 40, 0, "pine_l")
    s.box(3, 43, -4, 3, 46, -4, "pine_l")
    s.box(3, 42, 0, 3, 46, 0, "pine_l")
    s.put(5, 41, 1, "inkw")
    s.put(5, 41, 0, "pine_l")
    s.box(0, 31, -3, 2, 34, 0, "pine")
    s.box(7, 25, -2, 18, 25, 5, "leather")
    for i in range(5):
        s.box(8 + i * 2, 26, 0, 8 + i * 2, 26, 4, "steelw")
        s.box(8 + i * 2, 26, -2, 8 + i * 2, 26, -1, "oak_d")
    for i in range(24):
        s.put(-17 + hash3(i, 0, 0, 2) % 22, 25, 4 + i % 3, "pine_l")
    return s


def hw_spinner():
    """The wheel, its treadle and its flyer, a stool before it, fleece in a basket, skeins on pegs."""
    s = _h()
    s.box(-18, 10, -4, 4, 12, 0, "oak")
    for (x, z) in ((-17, -5), (-17, 0), (2, -5), (2, 0)):
        s.box(x, 0, z, x + 1, 10, z + 1, "oak_d")
    _wheel(s, -8, 23, -3, -2, 10, "oak_l", "pine", 10)
    for z in (-5, 0):
        s.box(-9, 12, z, -7, 23, z, "oak")
    s.box(-8, 23, -5, -8, 23, 0, "ironw")
    s.box(1, 13, -3, 2, 24, -2, "oak")
    s.box(-1, 24, -4, 5, 26, -1, "oak_l")
    s.box(0, 27, -3, 4, 28, -2, "wool")
    s.box(-15, 2, -4, -4, 3, 0, "pine")
    s.box(-15, 2, -5, -15, 3, 0, "pine")
    s.box(-17, 2, -4, -16, 3, 0, "pine")
    _basketw(s, 13, 0, 0, 6, 9, "wool")
    s.box(3, 0, -4, 8, 1, -3, "oak_d")
    _rack(s, -19, 19, -10, 40, 48)
    for i, c in enumerate(("redc", "wool", "bluec", "ochrec", "greenc", "wool")):
        x = -15 + i * 6
        s.box(x, 36, -8, x + 2, 47, -7, c)
        s.box(x + 1, 37, -7, x + 1, 44, -7, c)
    return s


def hw_bees():
    """A table of combs under a dripping cloth, crocks of honey, a straw hive being bound."""
    s = _h()
    _bench(s, -19, 9, -9, 6, 22, 11)
    for i in range(3):
        s.box(-17 + i * 5, 23, -5, -14 + i * 5, 24, 4, "honeyw")
        s.box(-17 + i * 5, 25, -5, -14 + i * 5, 25, 4, "waxw")
    for x in (-3, 7):
        s.box(x, 23, -6, x, 38, -6, "oak")
    s.box(-3, 38, -6, 7, 39, -5, "oak")
    for y in range(30, 38):
        w = (y - 29) // 2 + 1
        s.box(2 - w, y, -6, 2 + w, y, -4, "linen")
    s.box(2, 27, -5, 2, 29, -5, "honeyw")
    _pot(s, 2, 23, 0, 3, 3, "clayw")
    s.box(2, 24, -5, 2, 27, -4, "honeyw")
    for i in range(3):
        _pot(s, -15 + i * 9, 9, -1, 3, 7, ("clayw", "glazew", "clayw_d")[i], "linen")
    _planks(s, -17, 7, -6, 7, 8, 3)
    for y in range(0, 15):
        r = 6.0 if y < 8 else 6.0 * math.sqrt(max(0.0, 1 - ((y - 8) / 7.5) ** 2))
        for (a, b, d) in disc_cells(max(r, 1.2)):
            s.put(14 + a, y, b, "straww" if y % 3 else "straww_d")
    s.box(13, 1, 5, 14, 3, 6, "inkw")
    return s


def hw_boat():
    """Oars on their pegs, the sea chest with a net's floats, oilcloth hung to dry, boots."""
    s = _h()
    s.box(-17, 0, -7, 1, 10, 4, "bluec_d")
    s.box(-17, 11, -7, 1, 13, 4, "oak_l")
    s.box(-17, 5, 5, 1, 6, 5, "hemp")
    for x in (-18, 2):
        s.box(x, 5, -3, x, 8, 1, "hemp_d")
    _rack(s, -19, 19, -10, 26, 50)
    for k, y in enumerate((31, 38)):
        s.box(-18, y, -8, 10, y + 1, -7, "pine_l" if k else "pine")
        s.box(10, y - 2, -8, 18, y + 3, -8, "pine_l" if k else "pine")
    for x in (-12, 4):
        s.box(x, 26, -8, x + 1, 50, -8, "oak_d")
    s.box(7, 18, -7, 15, 49, -6, "ochrec")
    s.box(9, 14, -7, 13, 17, -6, "ochrec")
    s.box(7, 49, -8, 15, 50, -6, "ochrec")
    _boot(s, 7, 0, -2, 11, "leather_d")
    _boot(s, 13, 0, -1, 11, "leather_d")
    for i in range(4):
        s.blob((-13.0 + i * 4, 15.5, -1.0), (2.2, 2.2, 2.2), "glassw" if i % 2 else "crustw")
    return s


def hw_net():
    """A net on its frame, half knotted, the shuttle hanging where the work stopped, corks and leads in bowls."""
    s = _h()
    _rack(s, -19, 19, -8, 44, 48)
    for x in range(-17, 18):
        end = 14 + (abs(x + 4) // 3) + hash3(x // 4, 0, 0, 2) % 4
        for y in range(end, 44):
            if (x + y) % 6 == 0 or (x - y) % 6 == 0:
                s.put(x, y, -7, "hemp")
                s.put(x + 1, y, -7, "hemp") if x < 17 else None
    s.box(-4, 6, -7, -4, 18, -7, "hemp_d")
    s.box(-5, 3, -7, -3, 8, -7, "pine_l")
    _stool(s, -2, 3, 12, 4)
    s.box(-2, 0, -7, -2, 3, -7, "hemp_d")
    s.box(-2, 0, -7, -2, 0, 1, "hemp_d")
    for i, (x, f) in enumerate(((-13, "crustw"), (10, "iron_l"))):
        _turned(s, x, 2, [(0, 3.5), (4, 5.0)], "oak_l", 1.4)
        for (a, b, d) in disc_cells(3.6):
            s.box(x + a, 1, 2 + b, x + a, 3 + hash3(a // 2, i, b // 2, 5) % 3, 2 + b, f)
    s.box(-13, 0, 0, 10, 0, 0, "hemp_d")
    return s


def hw_rags():
    """Three heaps, sorted by colour, the hook on its stick, a pair of scales made of two lids."""
    s = _h()
    for i, (x, c) in enumerate(((-13, "linen"), (0, "redc"), (12, "bluec"))):
        for y in range(0, 12 - i * 2):
            r = 6.4 - y * 0.42
            for (a, b, d) in disc_cells(max(r, 1.5)):
                if hash3(a, y, b, i) % 7 or d < r - 1.5:
                    s.put(x + a, y, b, c if hash3(a // 3, y // 2, b // 3, i) % 3 else {"linen": "linen_d", "redc": "redc_d", "bluec": "greenc"}[c])
    s.box(-8, 0, -1, 7, 1, 1, "linen_d")
    _rack(s, -19, 19, -9, 34, 46)
    s.line((-12, 4, -4), (-8, 45, -7), "oak_l")
    s.line((-8, 45, -7), (-4, 43, -7), "ironw")
    s.box(2, 42, -7, 14, 42, -7, "ironw")
    s.box(8, 42, -7, 8, 46, -7, "ironw")
    for x in (2, 14):
        s.box(x, 35, -7, x, 42, -7, "hemp")
        for (a, b, d) in disc_cells(3.0):
            s.put(x + a, 34, -6 + b, "brassw_d")
    return s


def hw_trapper():
    """Pelts on their stretching boards against the wall, snares on the beam, a skinning block with its knife."""
    s = _h()
    _rack(s, -19, 19, -9, 40, 48)
    for i, (x, h, c) in enumerate(((-14, 30, "furw"), (-3, 24, "furw_l"), (8, 34, "catw"))):
        for y in range(40 - h, 41):
            t = (y - 40 + h) / float(h)
            w = 3.0 + 2.0 * math.sin(t * math.pi * 0.9) + (1.2 if 0.15 < t < 0.3 or 0.7 < t < 0.82 else 0.0)
            for a in range(-6, 7):
                if abs(a) <= w:
                    s.put(x + a, y, -7, c if abs(a) < w - 1 else {"furw": "furw_d", "furw_l": "furw", "catw": "catw_d"}[c])
    for i in range(3):
        x = 15 + i
        s.box(x, 30 + i * 3, -7, x, 47, -7, "hemp")
    for (a, b, d) in disc_cells(6.4):
        s.box(8 + a, 0, 2 + b, 8 + a, 14, 2 + b, "oak" if d < 5.4 else "oak_d")
        s.put(8 + a, 14, 2 + b, "pine" if d < 5.4 else "oak_d")
    s.box(6, 15, 0, 7, 20, 1, "oak_l")
    s.box(6, 15, 1, 7, 15, 3, "steelw")
    for (a, b, d) in disc_cells(6.0):
        s.put(-9 + a, 0, 1 + b, "ironw" if d > 4 else None) if d > 4 else None
    s.box(-4, 0, 1, 2, 0, 2, "ironw")
    return s


def hw_shepherd():
    """Crooks against the wall, a pen of hurdles with a lamb in it, shears and a pot of tar."""
    s = _h()
    _rack(s, -19, 19, -10, 30, 42)
    for i, x in enumerate((-16, -12)):
        s.box(x, 1, -7, x, 46 + i * 3, -7, "oak_l")
        s.box(x, 47 + i * 3, -7, x + 3, 47 + i * 3, -7, "oak_l")
        s.box(x + 3, 44 + i * 3, -7, x + 3, 47 + i * 3, -7, "oak_l")
    for z in (-6, 7):
        for x in (-8, 4, 17):
            s.box(x, 0, z, x + 1, 14, z, "oak")
        for y in (4, 8, 12):
            s.box(-8, y, z, 18, y, z, "wicker")
    for x in (-8, 18):
        for y in (4, 8, 12):
            s.box(x, y, -6, x, y, 7, "wicker")
    s.blob((6.0, 7.0, 0.5), (6.0, 3.6, 3.6), lambda a, b, c: "wool" if hash3(int(a * 5), int(b * 5), int(c * 5), 2) % 4 else "wool_d")
    s.blob((-1.0, 10.5, 0.5), (2.4, 2.4, 2.0), "wool_d")
    s.box(-1, 7, 0, 2, 10, 1, "wool_d")
    s.box(-4, 9, 0, -2, 10, 1, "catw_d")
    for (x, z) in ((3, -2), (3, 2), (9, -2), (9, 2)):
        s.box(x, 0, z, x, 4, z, "catw_d")
    _pot(s, -14, 1, 3, 3, 6, "inkw")
    s.line((2, 36, -8), (10, 36, -8), "steelw")
    s.line((2, 39, -8), (10, 35, -8), "steelw")
    s.box(0, 35, -8, 2, 40, -8, "ironw")
    s.box(1, 41, -8, 1, 42, -8, "hemp")
    return s


def hw_weigher():
    """The great balance, a case of weights from large to small, ledgers tied by the year."""
    s = _h()
    _bench(s, -19, 19, -9, 5, 20, 12, 2, "oak_d", "oak_l", "oak")
    s.box(-7, 21, -3, 7, 22, 2, "oak_d")
    s.box(-1, 23, -1, 0, 46, 0, "brassw")
    s.box(-14, 45, -1, 13, 46, 0, "brassw")
    for c, low in ((-13, 30), (12, 27)):
        for dx in (-3, 3):
            s.line((c, 45, 0), (c + dx, low, 0), "ironw")
        for (a, b, d) in disc_cells(4.6):
            s.put(c + a, low - (1 if d < 3 else 0), b, "brassw_d" if d < 3 else "brassw")
    for i in range(4):
        h = 5 - i
        s.box(-17 + i * 3, 21, 1, -16 + i * 3, 20 + h, 3, "iron_l")
    for i, m in enumerate(("redc", "greenc", "leather", "bluec")):
        _book(s, 9 + (i % 2), 21 + i, -7, 8, 6, 1, m) if i < 3 else None
    return s


def hw_painter():
    """An easel turned to the wall's light, colours ground on a slab, faces looking out from behind."""
    s = _h()
    s.line((-14, 0, 5), (-9, 46, -4), "pine_d")
    s.line((2, 0, 5), (-3, 46, -4), "pine_d")
    s.line((-6, 0, -8), (-6, 44, -4), "pine_d")
    s.box(-14, 15, 1, 2, 16, 4, "pine")
    s.box(-13, 17, 0, 1, 39, 1, "linen")
    s.box(-13, 17, 2, 1, 24, 2, "greenc")
    s.box(-13, 25, 2, 1, 38, 2, "waterw")
    s.blob((-5.5, 29.0, 2.0), (3.4, 4.6, 1.0), "skinw")
    s.box(-9, 22, 2, -3, 25, 2, "redc")
    s.box(-9, 32, 2, -3, 34, 2, "furw_d")
    _bench(s, 6, 19, -8, 5, 20, 2)
    s.box(7, 21, -5, 15, 21, 3, "stonew")
    for (x, z, m) in ((8, -3, "redc"), (11, 0, "bluec"), (13, -3, "ochrec"), (9, 2, "greenc")):
        s.box(x, 22, z, x + 1, 22, z + 1, m)
    _pot(s, 17, 21, 2, 2, 4, "clayw")
    for i in range(3):
        s.box(16 + i, 25, 2, 16 + i, 31 + i, 2, "pine_l")
    s.box(7, 21, -8, 19, 40, -8, "oak_l")
    s.box(8, 23, -7, 18, 38, -7, "linen_d")
    s.blob((13.0, 31.0, -7.0), (3.0, 4.0, 1.0), "skinw")
    return s


def hw_healer():
    """A clean table with a cloth on it, bandages rolled and boiled, a bright lamp, a bench for who waits."""
    s = _h()
    _bench(s, -19, 7, -9, 5, 21, 3)
    s.box(-18, 22, -8, 6, 22, 4, "linen")
    s.box(-18, 15, 6, 6, 22, 6, "linen")
    s.box(-18, 22, 5, 6, 22, 5, "linen")
    for i in range(6):
        s.box(-16 + (i % 3) * 4, 23 + (i // 3) * 3, -6, -14 + (i % 3) * 4, 25 + (i // 3) * 3, -2, "wool" if i % 2 else "linen_d")
    _turned(s, 1, -2, [(23, 2.0), (27, 4.2)], "brassw", 1.4)
    for (a, b, d) in disc_cells(2.8):
        s.put(1 + a, 25, -2 + b, "waterw")
    s.box(-6, 23, 1, 0, 23, 1, "steelw")
    _rack(s, -19, 19, -10, 36, 48)
    s.box(-4, 38, -8, -2, 47, -8, "ironw")
    s.box(-5, 32, -8, -1, 38, -4, "glassw")
    s.box(-4, 33, -3, -2, 36, -3, "flamew")
    s.box(11, 0, -6, 12, 11, 6, "oak")
    s.box(17, 0, -6, 18, 11, 6, "oak")
    _planks(s, 10, 12, -7, 19, 13, 7, "pine", "pine_d", 4)
    s.box(7, 3, -2, 11, 4, -1, "oak")
    return s


def hw_spices():
    """A wall of small drawers, sacks with their mouths open, a pair of scales no bigger than a hand."""
    s = _h()
    s.box(-19, 0, -10, 19, 50, -7, "oak")
    for i in range(7):
        for k in range(6):
            x, y = -18 + i * 5 + i // 2, 14 + k * 6
            s.box(x, y, -6, x + 3, y + 3, -6, "oak_l" if hash3(i, k, 0, 3) % 4 else "pine")
            s.put(x + 1, y + 1, -5, "brassw")
    s.box(-19, 50, -10, 19, 51, -6, "oak_d")
    for i, m in enumerate(("ochrec", "redc", "crustw", "inkw")):
        x = -14 + i * 9
        for y in range(0, 10):
            for (a, b, d) in disc_cells(4.3 if 1 < y < 7 else 3.9):
                s.put(x + a, y, 1 + b, m if y == 9 and d < 3 else ("hemp" if (a + y) % 4 else "hemp_d"))
        s.box(x - 1, 10, 0, x, 10, 1, m)
    s.box(-18, 0, -6, 17, 0, -4, "oak_d")
    for x in (-14, -5, 4, 13):
        s.box(x, 0, -6, x, 1, -2, "oak_d")
    return s


def hw_cook():
    """Two pots over two fires, a ham and onions overhead, copper by size on the wall."""
    s = _h()
    s.box(-19, 0, -9, 9, 9, 7, "stonew")
    for x in (-13, 1):
        s.box(x - 4, 10, -6, x + 5, 10, 5, "stonew_d")
        s.box(x - 2, 11, -3, x + 3, 11, 2, "burntl")
        s.put(x, 11, 0, "flamew")
        s.put(x + 2, 11, -1, "flamew")
        for dx in (-3, 4):
            s.box(x + dx, 11, -1, x + dx, 13, 0, "ironw")
        _turned(s, x + 1, 0, [(14, 4.0), (18, 5.2), (22, 4.8)], "ironw" if x < 0 else "brassw", 1.5)
        for (a, b, d) in disc_cells(3.6):
            s.box(x + 1 + a, 15, b, x + 1 + a, 20, b, "crustw" if x < 0 else "leafw")
    _rack(s, -19, 19, -10, 38, 52)
    for i in range(4):
        r = 4.6 - i * 0.7
        x = -14 + i * 8
        for (a, b, d) in disc_cells(r):
            s.put(x + a, 43 + b, -8, "brassw" if d < r - 1.2 else "brassw_d")
        s.box(x, 43 + int(r), -8, x, 51, -8, "ironw")
    s.box(13, 30, -8, 16, 51, -8, "hemp")
    s.blob((15.0, 28.0, -6.0), (3.4, 5.0, 2.6), "redc")
    _basketw(s, 15, 0, 1, 4, 8, "wool")
    s.box(9, 0, 0, 11, 1, 1, "stonew_d")
    return s


def hw_nails():
    """A little anvil on its stump, trays of nails by size, rod iron in the corner."""
    s = _h()
    for (a, b, d) in disc_cells(5.6):
        s.box(-10 + a, 0, b, -10 + a, 13, b, "oak" if d < 4.8 else "oak_d")
    s.box(-13, 14, -2, -7, 15, 1, "ironw")
    s.box(-12, 16, -1, -8, 17, 0, "ironw")
    s.box(-15, 18, -2, -5, 20, 1, "iron_l")
    s.box(-4, 19, -1, -3, 19, 0, "iron_l")
    s.box(-12, 21, -1, -10, 23, 1, "steelw")
    s.box(-11, 22, 2, -11, 22, 7, "oak_l")
    _bench(s, 1, 19, -8, 5, 18, 6)
    for i in range(3):
        x = 2 + i * 6
        s.box(x, 19, -6, x + 4, 21, 3, "pine_d")
        s.box(x + 1, 20, -5, x + 3, 21, 2, None)
        for k in range(14):
            s.put(x + 1 + hash3(i, k, 0, 2) % 3, 20, -5 + hash3(i, k, 1, 2) % 8, "steelw" if k % 2 else "iron_l")
    _rack(s, -19, 19, -10, 32, 44)
    for i in range(5):
        s.line((-18 + i, 1, -4), (-18 + i, 42 - i * 3, -8), "ironw" if i % 2 else "iron_l")
    return s


def hw_lamps():
    """Lamps in every state of being made, one of them lit, sheets of horn and tin, snips and a brazier."""
    s = _h()
    _bench(s, -19, 19, -9, 5, 22, 8)
    def lamp(x, y, z, lit, done):
        s.box(x, y, z, x + 4, y, z + 4, "iron_l")
        for (a, b) in ((0, 0), (4, 0), (0, 4), (4, 4)):
            s.box(x + a, y + 1, z + b, x + a, y + 7, z + b, "ironw")
        if done:
            s.box(x + 1, y + 1, z + 1, x + 3, y + 7, z + 3, "waxw" if not lit else "honeyw")
            s.box(x, y + 8, z, x + 4, y + 8, z + 4, "ironw")
            s.box(x + 1, y + 9, z + 1, x + 3, y + 10, z + 3, "ironw")
        if lit:
            s.box(x + 2, y + 3, z + 4, x + 2, y + 4, z + 4, "flamew")
    lamp(-17, 23, -4, True, True)
    lamp(-9, 23, -5, False, True)
    lamp(-1, 23, -4, False, False)
    for i in range(3):
        s.box(7, 23 + i, -6 + i, 16, 23 + i, 2 + i, "waxw_d" if i % 2 else "steelw")
    s.line((6, 23, 4), (12, 23, 3), "ironw")
    s.line((6, 23, 3), (12, 23, 4), "ironw")
    _rack(s, -19, 19, -10, 40, 50)
    for i in range(4):
        x = -15 + i * 9
        s.box(x + 1, 47, -8, x + 1, 50, -7, "ironw")
        s.box(x, 41 - i % 2 * 2, -8, x + 3, 47, -6, "ironw" if i % 2 else "brassw")
        s.box(x + 1, 42, -5, x + 2, 45, -5, "waxw")
    return s


def hw_rope():
    """The wheel with its hooks at one end, the strand going out from it, coils by thickness, hemp in a bale."""
    s = _h()
    s.box(-17, 0, -6, -16, 30, -5, "oak")
    s.box(-17, 0, 3, -16, 30, 4, "oak")
    s.box(-17, 0, -6, -5, 1, -5, "oak_d")
    s.box(-17, 0, 3, -5, 1, 4, "oak_d")
    s.box(-17, 29, -6, -16, 30, 4, "oak")
    _wheel(s, -11, 20, -2, -1, 9, "oak_l", "pine", 8)
    s.box(-17, 19, -5, -10, 21, -4, "oak")
    s.box(-11, 19, -5, -10, 21, 0, "oak_d")
    for k, y in enumerate((18, 20, 22)):
        s.line((-2, y, -1), (18, 15 + k, -1), "hemp" if k % 2 else "hemp_d")
    s.box(17, 0, -3, 18, 20, 1, "oak")
    s.box(13, 0, -4, 18, 1, 3, "oak_d")
    for i, (x, r) in enumerate(((-2, 5.4), (9, 4.4))):
        for y in range(0, 8 - i * 2):
            for (a, b, d) in disc_cells(r):
                if d > r - 2.4:
                    s.put(x + a, y, 3 + b, "hemp" if (y + int(math.atan2(b, a) * 3)) % 2 else "hemp_d")
    s.box(0, 0, -9, 11, 9, -5, "straww")
    s.box(3, 0, -9, 4, 10, -4, "hemp_d")
    s.box(8, 0, -9, 9, 10, -4, "hemp_d")
    return s


def hw_cloth():
    """Bolts to the ceiling by colour, a measuring table with the yard cut into its edge, the book of orders."""
    s = _h()
    s.box(-19, 0, -10, -18, 52, -5, "oak")
    s.box(18, 0, -10, 19, 52, -5, "oak")
    s.box(-19, 0, -10, 19, 52, -10, "oak_d")
    cs = ("redc", "bluec", "greenc", "ochrec", "linen", "wool", "redc_d", "bluec_d")
    for k, y in enumerate((23, 33, 43, 52)):
        s.box(-19, y, -10, 19, y, -5, "oak")
        if k < 3:
            for i in range(6):
                x = -17 + i * 6
                if hash3(i, k, 0, 8) % 7:
                    s.rounded(x, y + 1, -9, x + 4, y + 5 + hash3(i, k, 1, 8) % 3, -5, cs[(i * 3 + k * 5) % 8])
    _bench(s, -19, 19, -4, 8, 20, 4)
    for i in range(7):
        s.put(-15 + i * 5, 20, 8, "inkw")
    s.box(-12, 21, -2, 2, 21, 6, "redc")
    s.box(-15, 21, -2, -11, 24, 6, "redc")
    s.box(-12, 9, 9, -2, 21, 9, "redc")
    s.box(-12, 21, 7, -2, 21, 9, "redc")
    _book(s, 8, 21, 0, 8, 5, 1, "leather")
    return s


def hw_keel():
    """A boat no longer than an arm on the table, ribs half in, the adzes in a row over it, tar and wool."""
    s = _h()
    _bench(s, -19, 19, -9, 6, 20, 6)
    for x in range(-15, 16):
        t = x / 15.5
        lift = int(5 * t * t)
        w = int(round(4.6 * math.sqrt(max(0.0, 1 - t * t))))
        s.box(x, 21, -2, x, 22 + lift, -1, "oak")
        for y in range(3):
            if x < 3:
                for side in (-1, 1):
                    z = -2 + (w * (y + 1) // 3) if side > 0 else -1 - (w * (y + 1) // 3)
                    s.box(x, 22 + y + lift // 2, min(z, -1), x, 23 + y + lift // 2, max(z, -2), "pine" if y % 2 else "pine_l")
        if x in (5, 9, 12):
            for side in (-1, 1):
                for y in range(5):
                    z = -1 + side * (w * (y + 1) // 5)
                    s.box(x, 22 + y + lift // 2, min(z, -1), x, 22 + y + lift // 2, max(z, -1), "pine_l")
    _rack(s, -19, 19, -10, 36, 48)
    for i in range(5):
        x = -15 + i * 7
        s.box(x, 33 - i % 2 * 2, -8, x, 47, -8, "oak_l")
        s.box(x - 1, 44, -8, x + 4, 46, -8, "steelw" if i % 2 else "iron_l")
    _pot(s, -12, 1, 2, 4, 6, "inkw")
    _basketw(s, 10, 0, 1, 5, 7, "wool")
    for (a, b, d) in disc_cells(4.0):
        s.put(-12 + a, 0, 2 + b, "oak_d")
    return s


# ------------------------------------------------------------------ the one odd thing

def ho_milestone():
    s = _h()
    for y in range(0, 24):
        w = 6 if y < 19 else 6 - (y - 18)
        s.box(-w, y, -4, w - 1, y, 3, "stonew" if hash3(y // 3, 0, 0, 5) % 3 else "stonew_d")
    for x0 in (-3, 0, 2):
        s.box(x0, 12, 4, x0, 17, 4, "inkw")
    s.box(-4, 9, 4, 3, 9, 4, "inkw")
    s.box(-8, 0, -6, 7, 0, 6, "straww")
    return s


def ho_cagedloaf():
    """A loaf burnt black, in a cage, the door of it locked."""
    s = _h()
    _stool(s, 0, 0, 14, 7)
    for (a, b, d) in disc_cells(6.0):
        s.put(a, 15, b, "ironw")
        if d > 4.9 and (a + b) % 2:
            s.box(a, 16, b, a, 27, b, "ironw")
    for y in range(28, 32):
        for (a, b, d) in disc_cells(6.0 - (y - 28) * 1.1):
            if d > 3.6 - (y - 28) * 1.1:
                s.put(a, y, b, "ironw")
    s.box(0, 32, 0, 0, 34, 0, "ironw")
    s.blob((0.0, 18.0, 0.0), (3.9, 3.0, 3.4), lambda a, b, c: "burntl" if hash3(int(a * 5), int(b * 5), 0, 3) % 5 else "crustw_d")
    return s


def ho_greatboot():
    s = _h()
    _boot(s, -5, 0, -7, 9, "leather", 2)
    s.box(-4, 18, -6, 0, 20, -3, "linen")
    return s


def ho_halfcoat():
    """A form that wears a soldier's coat on the one side and a wedding dress on the other."""
    s = _h()
    for (a, b, d) in disc_cells(6.0):
        s.put(a, 0, b, "oak")
    s.box(-1, 1, -1, 0, 20, 0, "oak")
    s.blob((0.0, 28.0, 0.0), (6.5, 10.0, 4.6), lambda a, b, c: "redc" if a < 0 else "linen", 2.6)
    for y in range(8, 22):
        r = 10.5 - (y - 8) * 0.35
        for (a, b, d) in disc_cells(min(r, 7.6)):
            if a >= 0 and d > r - 3.5:
                s.put(a, y, b, "linen" if (a + b) % 4 else "linen_d")
    s.box(0, 18, -1, 7, 21, 0, "linen")
    for y in (24, 28, 32):
        s.put(-2, y, 4, "brassw")
        s.put(-2, y, 3, "redc")
    s.box(-2, 37, -2, 1, 41, 1, "pine_l")
    return s


def ho_door():
    """A door in its frame against the wall, with a latch, and no opening behind it."""
    s = _h()
    s.box(-11, 0, -5, -10, 50, -2, "oak_d")
    s.box(10, 0, -5, 11, 50, -2, "oak_d")
    s.box(-11, 49, -5, 11, 51, -2, "oak_d")
    s.box(-11, 0, -6, 11, 1, 5, "oak_d")
    for x in range(-9, 10):
        s.box(x, 2, -4, x, 48, -3, "greenc" if ((x + 9) // 4) % 2 else "greenc_d")
    for y in (10, 38):
        s.box(-9, y, -2, 6, y + 1, -2, "ironw")
    s.box(6, 24, -2, 8, 26, 0, "brassw")
    return s


def ho_helmetplant():
    s = _h()
    _stool(s, 0, 0, 15, 6)
    _turned(s, 0, 0, [(16, 3.0), (20, 5.4), (23, 5.6)], "steelw", 1.5)
    s.box(-1, 16, 5, 0, 23, 5, "steelw")
    for (a, b, d) in disc_cells(4.2):
        s.put(a, 21, b, "burntl")
        s.put(a, 20, b, "burntl")
        s.box(a, 17, b, a, 19, b, "burntl") if d < 2.5 else None
    for i in range(7):
        ang = i * 0.9
        x, z = int(5 * math.cos(ang)), int(4 * math.sin(ang))
        s.line((0, 22, 0), (x, 30 + i, z), "leafw_d")
        s.blob((x + 0.5, 31.0 + i, z + 0.5), (1.9, 1.6, 1.9), "leafw" if i % 3 else "flowerw")
    return s


def ho_stockings():
    """A drying horse with nine stockings, no two a pair."""
    s = _h()
    for x in (-11, 10):
        s.line((x, 0, -6), (x, 30, 0), "pine_d")
        s.line((x, 0, 6), (x, 30, 0), "pine_d")
    s.box(-11, 29, 0, 10, 30, 0, "pine")
    s.box(-11, 12, 3, 10, 12, 3, "pine")
    cs = ("redc", "linen", "bluec", "greenc", "ochrec", "wool", "redc_d")
    for i in range(7):
        x = -10 + i * 3
        n = 8 + hash3(i, 0, 0, 4) % 7
        s.box(x, 29 - n, 1, x + 1, 29, 1, cs[i])
        s.box(x, 29 - n, 2, x + 1, 30 - n, 3, cs[i])
    return s


def ho_swordshare():
    """A ploughshare that is still a sword at its other end, stuck in its block."""
    s = _h()
    for (a, b, d) in disc_cells(6.8):
        s.box(a, 0, b, a, 11, b, "oak" if d < 5.8 else "oak_d")
    for y in range(9, 22):
        w = 5 - (y - 9) // 3
        s.box(-w, y, -1, w, y, 0, "iron_l")
    s.box(-1, 21, -1, 1, 34, 0, "steelw")
    s.box(-5, 35, -1, 5, 36, 0, "brassw")
    s.box(-1, 37, -1, 0, 42, 0, "leather")
    s.box(-1, 43, -1, 1, 45, 0, "brassw")
    return s


def ho_helmetnest():
    """The enemy's great helm upside down, full of straw, three eggs in it."""
    s = _h()
    s.box(-7, 0, -6, 6, 8, 5, "pine_d")
    s.box(-7, 4, 6, 6, 4, 6, "pine")
    _turned(s, 0, 0, [(9, 3.6), (13, 5.8), (20, 6.4)], lambda a, y, b, d, r: "brassw" if y == 20 else "iron_l", 1.5)
    for (a, b, d) in disc_cells(5.2):
        s.box(a, 14, b, a, 18 + (d > 3.4), b, "straww" if (a * 2 + b) % 3 else "straww_d")
        s.box(a, 10, b, a, 13, b, "straww_d") if d < 3.5 else None
    for (x, z) in ((-2, 0), (1, -1), (0, 2)):
        s.blob((x + 0.5, 19.5, z + 0.5), (1.5, 1.7, 1.5), "waxw")
    return s


def ho_goosesaddle():
    """A saddle finished to the last buckle, for something the size of a goose."""
    s = _h()
    _stool(s, 0, 0, 16, 7)
    s.box(-5, 17, -1, 4, 21, 0, "pine_l")
    for x in range(-5, 5):
        t = (x + 0.5) / 5.0
        y = 22 + int(3 * t * t)
        s.box(x, 21, -2, x, y, 1, "redc")
        s.put(x, y + 1, -1, "leather_l")
        s.put(x, y + 1, 0, "leather_l")
        if abs(t) < 0.65:
            s.box(x, 18, -3, x, 22, -3, "redc_d")
            s.box(x, 18, 2, x, 22, 2, "redc_d")
    for z in (-3, 2):
        s.box(0, 17, z, 0, 18, z, "brassw")
    return s


def ho_letters():
    """A chest that does not shut for letters, each bundle tied, none sent."""
    s = _h()
    s.box(-10, 0, -6, 9, 10, 5, "oak")
    s.box(-10, 11, -7, 9, 22, -6, "oak_l")
    for x in (-8, 6):
        s.box(x, 0, 6, x + 1, 10, 6, "ironw")
    for i in range(12):
        x, z = -9 + (i % 4) * 5, -5 + (i // 4) * 4
        h = 12 + hash3(i, 0, 0, 3) % 4
        s.box(x, 11, z, x + 3, h, z + 2, "paperw" if i % 3 else "paperw_d")
        s.box(x + 1, h, z, x + 1, h, z + 2, "redc")
    return s


def ho_wickerdog():
    """A dog of wicker, the size of a dog, sitting up."""
    s = _h()
    w = lambda a, b, c: ("wicker", "wicker_l", "wicker_d")[int((a * 4 + b * 6 + c * 4) + 30) % 3]
    s.blob((0.0, 6.0, -1.5), (4.6, 6.0, 6.0), w)
    s.blob((0.0, 14.0, 1.5), (3.8, 7.0, 3.8), w)
    s.blob((0.0, 23.0, 3.0), (3.4, 3.4, 3.6), w)
    s.box(-2, 21, 5, 1, 23, 7, "wicker_d")
    s.put(-1, 23, 7, "inkw")
    s.put(0, 23, 7, "inkw")
    for x in (-4, 2):
        s.box(x, 24, 1, x + 1, 28, 2, "wicker_d")
        s.box(x + (1 if x < 0 else 0) - 1, 0, 3, x + (1 if x < 0 else 0), 10, 4, "wicker_d")
    s.box(-3, 18, 4, 2, 19, 5, "redc")
    s.line((0, 1, -6), (4, 7, -7), "wicker_l")
    return s


def ho_handlestone():
    """A boulder with two iron handles let into it, the boards bowed beneath."""
    s = _h()
    s.box(-11, 0, -7, 10, 1, 6, "oak_d")
    s.blob((0.0, 8.0, 0.0), (8.5, 7.5, 6.4), lambda a, b, c: "stonew" if hash3(int(a * 3), int(b * 3), int(c * 3), 2) % 3 else "stonew_d", 2.5)
    for x in (-10, 9):
        s.box(x, 9, -2, x, 13, 1, "ironw")
        s.box(x if x < 0 else x - 2, 9, -2, x + 2 if x < 0 else x, 9, -2, "ironw")
        s.box(x if x < 0 else x - 2, 9, 1, x + 2 if x < 0 else x, 9, 1, "ironw")
    s.box(-5, 9, 6, 4, 9, 6, "chalk")
    return s


def ho_ducks():
    """Four wooden ducks on a board, in a row, and the fourth looks back."""
    s = _h()
    for x in (-10, 8):
        s.box(x, 0, -4, x + 1, 17, 3, "oak")
    _planks(s, -11, 18, -5, 10, 19, 4)
    for i in range(4):
        x = -8 + i * 5
        s.blob((x + 0.5, 22.0, 0.0), (2.0, 2.0, 3.4), "furw" if i != 3 else "glazew")
        dz = 2 if i != 3 else -3
        s.box(x, 23, dz, x + 1, 26, dz + 1, "glazew" if i != 3 else "furw_l")
        s.put(x, 25, dz + (2 if i != 3 else -1), "ochrec")
    return s


def ho_yarnball():
    s = _h()
    for (a, b, d) in disc_cells(6.0):
        if d > 4:
            s.box(a, 0, b, a, 2, b, "wicker")
    def m(a, b, c):
        k = int((a * 3 + b * 5 - c * 2) * 2.2 + 40)
        return ("redc", "wool", "bluec", "ochrec", "greenc", "wool_d")[(k // 3) % 6]
    s.blob((0.0, 9.5, 0.0), (8.4, 8.4, 7.8), m)
    s.polyline([(5, 5, 5), (8, 1, 5), (10, 0, 6)], "redc")
    return s


def ho_hivehouse():
    """A hive built as a house: a door, two windows, a chimney, a fence one could step over with a finger."""
    s = _h()
    s.box(-9, 0, -6, 8, 10, 5, "pine_d")
    s.box(-8, 11, -5, 7, 21, 4, "waxw")
    for k in range(7):
        s.box(-9 + k, 22 + k, -6, 8 - k, 22 + k, 5, "redc_d" if k % 2 else "redc")
    s.box(3, 25, -2, 5, 31, 0, "stonew")
    s.box(-2, 11, 5, 1, 16, 5, "greenc")
    for x in (-6, 4):
        s.box(x, 14, 5, x + 1, 17, 5, "honeyw")
    for x in range(-9, 9, 2):
        s.box(x, 11, 5, x, 12, 5, "chalk")
    return s


def ho_figurehead():
    """A ship's wooden woman leaning in the corner, one hand out, her paint gone where people touch it."""
    s = _h()
    s.box(-7, 0, -6, 6, 3, 5, "oak_d")
    for y in range(4, 34):
        t = (y - 4) / 30.0
        r = 5.5 - 1.8 * t
        for (a, b, d) in disc_cells(r):
            s.put(a, y, -1 + b, "bluec" if (a + y // 6) % 4 else "bluec_d")
    s.box(-5, 31, -3, 4, 35, 1, "bluec")
    s.box(-2, 36, -2, 1, 37, 0, "skinw")
    s.blob((0.0, 41.0, -0.5), (3.0, 4.0, 3.2), "skinw")
    s.blob((0.0, 42.0, -2.0), (3.8, 4.4, 3.2), "ochrec")
    s.box(-2, 39, 2, 1, 42, 2, "skinw")
    s.put(-2, 41, 3, "inkw")
    s.put(1, 41, 3, "inkw")
    s.put(-2, 41, 2, "skinw")
    s.box(4, 30, 0, 6, 32, 6, "bluec")
    s.box(4, 30, 7, 6, 31, 7, "skinw")
    return s


def ho_glassfloat():
    """A glass float the size of a head, in a ring of rope, a small boat shut up in it."""
    s = _h()
    _stool(s, 0, 0, 15, 6)
    for (a, b, d) in disc_cells(5.0):
        if d > 2.5:
            s.box(a, 16, b, a, 18, b, "hemp" if (a + b) % 2 else "hemp_d")
    s.blob((0.0, 23.0, 0.0), (6.2, 6.2, 6.2), lambda a, b, c: "glassw" if c < 0.72 or abs(a) > 0.45 or abs(b) > 0.35 else "waterw")
    s.box(-2, 22, 6, 1, 22, 6, "oak_d")
    s.box(0, 23, 6, 0, 25, 6, "linen")
    for x in range(-6, 6):
        s.put(x, 29 - abs(x) // 3, 0, "hemp") if s.get(x, 28 - abs(x) // 3, 0) else None
    return s


def ho_goodchair():
    """One chair out of a great house: red velvet, gilt, one foot of it a brick."""
    s = _h()
    for (x, z) in ((-7, -6), (5, -6), (-7, 4)):
        s.box(x, 0, z, x + 1, 11, z + 1, "brassw")
    s.box(4, 0, 3, 7, 3, 6, "clayw")
    s.box(5, 4, 4, 6, 11, 5, "brassw")
    s.box(-7, 12, -6, 6, 13, 5, "brassw")
    s.box(-6, 14, -5, 5, 15, 4, "redc")
    s.box(-7, 14, -6, 6, 34, -5, "brassw")
    s.box(-5, 17, -4, 4, 32, -4, "redc")
    for (x, y) in ((-3, 20), (2, 20), (0, 24), (-3, 28), (2, 28)):
        s.put(x, y, -4, "brassw_d")
    for k in range(4):
        s.box(-4 + k, 35 + k, -6, 3 - k, 35 + k, -5, "brassw")
    for x in (-7, 5):
        s.box(x, 14, 3, x + 1, 20, 4, "brassw")
        s.box(x, 20, -5, x + 1, 21, 4, "brassw")
    return s


def ho_trapcat():
    """An open iron trap, rusted open, and a cat asleep in it."""
    s = _h()
    for (a, b, d) in disc_cells(7.4):
        s.put(a, 0, b, "ironw" if d > 5.8 else "oak_d")
        if d > 6.2 and (a + b) % 2 and abs(b) > 1:
            s.box(a, 1, b, a, 3, b, "iron_l")
    s.box(-11, 0, -1, -7, 1, 0, "ironw")
    s.box(7, 0, -1, 10, 1, 0, "ironw")
    for k in range(40):
        t = k / 39.0 * 4.9
        x, z = 3.4 * math.cos(t), 2.7 * math.sin(t)
        s.blob((x, 3.0, z), (2.6, 2.6 - 0.3 * (k > 30), 2.4), "catw")
    s.blob((3.6, 4.6, 2.6), (2.5, 2.2, 2.2), "catw_d")
    for x in (2, 5):
        s.put(x, 7, 2, "catw_d")
        s.put(x, 6, 2, "catw_d")
    return s


# ------------------------------------------------------------------ an odd thing anybody may have

def ho_plates():
    """A tower of plates, every one of them mended with wire, on a small table."""
    s = _h()
    _stool(s, 0, 0, 16, 7)
    for k in range(9):
        for (a, b, d) in disc_cells(5.6 - (k % 3) * 0.5):
            s.put(a + (k % 2), 17 + k, b, ("waxw", "glazew", "bluec", "clayw")[k % 4] if (a + k) % 7 else "brassw")
    return s


def ho_game():
    """A board between two stools, a game stopped in the middle, dust on all but one piece."""
    s = _h()
    _bench(s, -7, 6, -6, 5, 17, 3)
    for x in range(-5, 5):
        for z in range(-5, 5):
            s.put(x, 18, z, "waxw" if (x // 2 + z // 2) % 2 else "oak_d")
    for i, (x, z) in enumerate(((-4, -4), (-2, 0), (2, -2), (0, 2), (4, 3), (-4, 3))):
        s.box(x, 19, z, x, 21 + i % 2, z, "redc" if i == 2 else ("inkw" if i % 2 else "pine_l"))
    for x in (-11, 10):
        s.box(x - 1, 0, -3, x + 1, 9, 2, "oak")
        s.box(-8 if x < 0 else 7, 3, -1, -9 if x < 0 else 8, 4, 0, "oak")
    for x in (-7, 4):
        s.box(x, 3, -3, x + 2, 4, 2, "oak")
    return s


def ho_stonehead():
    """The head of a statue, with somebody's hat on it."""
    s = _h()
    s.box(-7, 0, -6, 6, 12, 5, "oak")
    s.box(-7, 13, -6, 6, 13, 5, "oak_l")
    s.box(-3, 14, -3, 2, 17, 2, "stonew_d")
    s.blob((0.0, 23.0, 0.0), (5.2, 6.4, 5.2), "stonew")
    for x in (-3, 2):
        s.put(x, 24, 4, "stonew_d")
    s.box(-1, 21, 5, 0, 24, 5, "stonew")
    s.box(-2, 19, 4, 1, 19, 4, "stonew_d")
    for (a, b, d) in disc_cells(7.6):
        s.put(a, 27, b, "greenc_d")
    s.blob((0.0, 29.0, 0.0), (4.8, 4.0, 4.8), "greenc")
    s.line((3, 28, 2), (6, 36, 0), "redc")
    return s


def ho_wax():
    """Years of candle ends, burnt one on the other, a hill of wax with one lit on top."""
    s = _h()
    _stool(s, 0, 0, 13, 7)
    for y in range(14, 27):
        for (a, b, d) in disc_cells(5.8 - (y - 14) * 0.36):
            if d < 5.8 - (y - 14) * 0.36 - 0.9 or hash3(a, 0, b, 3) % 3:
                s.put(a, y, b, "waxw" if hash3(a, 0, b, 5) % 3 else "waxw_d")
    for (x, z) in ((5, 2), (-5, -2), (2, 6), (-3, 5)):
        s.box(x, 10, z, x, 14, z, "waxw_d")
    _candle(s, -1, 27, -1, 5)
    return s


def ho_keys():
    """A chest no larger than a loaf, chained to the floor's ring, eleven keys on the nail over it."""
    s = _h()
    s.box(-8, 0, -6, 7, 12, 5, "pine_d")
    s.box(-8, 13, -6, 7, 13, 5, "pine")
    s.box(-4, 14, -3, 3, 18, 2, "oak")
    s.box(-4, 19, -3, 3, 20, 2, "oak_l")
    for x in (-3, 2):
        s.box(x, 14, 3, x, 20, 3, "brassw")
    s.box(-1, 16, 3, 0, 18, 3, "ironw")
    s.box(-8, 14, -7, 7, 36, -7, "pine")
    s.box(-8, 0, -7, 7, 13, -7, "pine")
    for i in range(7):
        x = -7 + i * 2
        s.box(x, 32 - 4 - hash3(i, 0, 0, 3) % 4, -6, x, 32, -6, "iron_l" if i % 3 else "brassw")
    return s


def ho_clock():
    """A tall clock without hands. It ticks."""
    s = _h()
    s.box(-7, 0, -5, 6, 4, 4, "oak_d")
    s.box(-5, 5, -4, 4, 32, 2, "oak")
    s.box(-3, 9, 3, 2, 28, 3, "oak_d")
    s.box(0, 14, 4, 0, 27, 4, "brassw_d")
    for (a, b, d) in disc_cells(2.4):
        s.put(a, 13 + b, 4, "brassw")
    s.box(-7, 33, -5, 6, 46, 3, "oak")
    for (a, b, d) in disc_cells(5.6):
        s.put(a, 40 + b, 4, "waxw" if d < 4.8 else "brassw")
    for k in range(12):
        x, y = int(round(4.0 * math.cos(k * math.pi / 6) - 0.5)), int(round(4.0 * math.sin(k * math.pi / 6) - 0.5))
        s.put(x, 40 + y, 4, "inkw")
    s.put(-1, 39, 4, "brassw_d")
    for k in range(4):
        s.box(-6 + k * 2, 47 + k, -4, 5 - k * 2, 47 + k, 2, "oak_d")
    return s


def ho_birdcage():
    """A cage with its door wired open, and a nest on top of it, not in it."""
    s = _h()
    _stool(s, 0, 0, 13, 7)
    for (a, b, d) in disc_cells(5.6):
        s.put(a, 14, b, "brassw_d")
        s.put(a, 29, b, "brassw")
        if d > 4.5 and (a + b) % 2 and not (b > 3 and abs(a) < 3):
            s.box(a, 15, b, a, 28, b, "brassw")
    s.box(3, 14, 2, 3, 25, 6, "brassw_d")
    _turned(s, 0, 0, [(30, 3.6), (33, 5.2)], lambda a, y, b, d, r: "straww" if (a * 2 + y + b) % 3 else "oak_l", 1.6)
    for (x, z) in ((-1, 0), (1, 1)):
        s.blob((x + 0.5, 32.0, z + 0.5), (1.3, 1.5, 1.3), "glazew")
    return s


def ho_ship():
    """A ship in a kneading trough, rigged to the last rope, with cabbage leaves for a sea."""
    s = _h()
    for x in (-9, 7):
        s.box(x, 0, -5, x + 1, 13, 4, "oak")
    s.box(-11, 14, -7, 10, 18, 6, "pine_d")
    s.box(-10, 16, -6, 9, 18, 5, "leafw")
    for x in range(-8, 9):
        w = 3 - max(0, abs(x) - 4) // 2
        s.box(x, 18, -w, x, 21 + (1 if abs(x) > 5 else 0), w - 1, "oak" if x % 3 else "oak_d")
    for x, h in ((-4, 36), (3, 40)):
        s.box(x, 22, 0, x, h, 0, "pine")
        s.box(x - 3, 26, 1, x + 2, h - 3, 1, "linen")
        s.box(x, h, 0, x + 2, h + 1, 0, "redc")
    s.line((-8, 22, 0), (-4, 35, 0), "hemp")
    s.line((8, 22, 0), (3, 38, 0), "hemp")
    return s


def ho_ladder():
    """A ladder of three rungs, a pot on each, and nothing for it to lead to."""
    s = _h()
    for x in (-10, 8):
        s.line((x, 0, 6), (x, 40, -6), "pine_d")
        s.line((x + 1, 0, 6), (x + 1, 40, -6), "pine_d")
        s.box(x, 0, -6, x + 1, 1, 6, "pine_d")
    for k, y in enumerate((8, 20, 32)):
        z = 6 - int(y * 0.3)
        s.box(-10, y, z - 5, 9, y + 1, z + 1, "pine")
        x = -5 + k * 5
        _pot(s, x, y + 2, z - 2, 3, 5, ("clayw", "glazew", "clayw_d")[k])
        s.blob((x + 0.0, y + 9.0, z - 2.0), (3.4, 2.4, 2.6), ("leafw", "flowerw", "leafw_d")[k])
    return s


def ho_bell():
    """A bell on a frame with a wooden spoon for a clapper."""
    s = _h()
    for x in (-10, 8):
        s.box(x, 0, -2, x + 1, 32, 1, "oak")
        s.box(x, 0, -6, x + 1, 2, 5, "oak_d")
    s.box(-10, 31, -2, 9, 33, 1, "oak")
    _turned(s, 0, 0, [(12, 6.4), (15, 5.2), (22, 4.2), (27, 2.4)], lambda a, y, b, d, r: "brassw" if y > 14 else "brassw_d", 1.6)
    s.box(-1, 26, -1, 0, 31, 0, "ironw")
    s.box(0, 8, 0, 0, 27, 0, "pine_l")
    s.blob((0.5, 8.0, 0.5), (1.9, 2.4, 1.4), "pine_l")
    return s


# ------------------------------------------------------------------ who lives there

def hk_alone():
    """One stool, a box turned over for a table, one bowl, one spoon, one candle."""
    s = _h()
    s.box(-10, 0, -6, 2, 14, 4, "pine_d")
    s.box(-10, 15, -6, 2, 15, 4, "pine")
    _turned(s, -5, 0, [(16, 2.0), (18, 3.4)], "oak_l", 1.3)
    s.box(-1, 16, -2, -1, 16, 3, "oak_d")
    _candle(s, -8, 16, -5, 6)
    _stool(s, 7, 1, 10, 4)
    s.box(3, 0, 0, 5, 1, 1, "pine_d")
    return s


def hk_pair():
    """A bench with two cushions worn to two people, and one blanket."""
    s = _h()
    s.box(-11, 0, -5, -10, 11, 5, "oak")
    s.box(10, 0, -5, 11, 11, 5, "oak")
    _planks(s, -11, 12, -6, 11, 13, 5)
    s.box(-11, 14, -6, 11, 27, -6, "oak_l")
    s.blob((-5.0, 15.0, 0.0), (4.4, 2.4, 4.4), "redc", 3)
    s.blob((5.0, 14.6, 0.0), (4.4, 1.8, 4.4), "bluec", 3)
    s.box(-2, 14, -5, 8, 24, -5, "greenc")
    s.box(-2, 24, -6, 8, 28, -6, "greenc")
    for x in range(-2, 9, 2):
        s.box(x, 14, -5, x, 24, -5, "ochrec")
    return s


def hk_children():
    """A cart with three wheels, blocks, a wooden knight on his side."""
    s = _h()
    s.box(-11, 0, -6, 10, 0, 6, "greenc_d")
    s.box(-9, 4, -4, 1, 5, 2, "pine")
    for z in (-4, 2):
        s.box(-9, 6, z, 1, 8, z, "redc")
    s.box(-9, 6, -3, -9, 8, 1, "redc")
    for (x, z) in ((-8, 3), (-1, 3), (-8, -5)):
        for (a, b, d) in disc_cells(2.9):
            s.put(x + a + 1, 3 + b, z, "oak")
    s.box(-1, 1, -4, 0, 3, -4, "stonew")
    s.line((2, 5, -1), (7, 1, 1), "hemp")
    for i, (x, y, z, c) in enumerate(((4, 1, -5, "ochrec"), (8, 1, -5, "bluec"), (6, 4, -5, "redc"), (5, 1, 3, "pine_l"))):
        s.box(x, y, z, x + 2, y + 2, z + 2, c)
    s.box(-5, 1, 5, 1, 2, 6, "iron_l")
    s.box(2, 1, 5, 3, 2, 6, "skinw")
    return s


def hk_old():
    """A deep chair with a blanket in it, a stick against it, a footstool."""
    s = _h()
    for (x, z) in ((-9, -6), (3, -6), (-9, 3), (3, 3)):
        s.box(x, 0, z, x + 1, 9, z + 1, "oak")
    s.box(-9, 9, -6, 4, 11, 4, "oak_l")
    s.box(-9, 12, -7, 4, 33, -6, "oak_l")
    for x in (-9, 3):
        s.box(x, 12, -5, x + 1, 19, 4, "oak")
    s.box(-7, 12, -5, 2, 14, 4, "ochrec")
    s.box(-7, 6, 5, 0, 14, 5, "redc")
    s.box(-7, 14, -3, 0, 14, 5, "redc")
    for y in range(6, 14, 3):
        s.box(-7, y, 5, 0, y, 5, "linen")
    s.line((8, 0, 2), (6, 27, -2), "pine_d")
    s.box(4, 27, -3, 7, 28, -2, "pine_d")
    s.box(5, 18, -2, 7, 19, -1, "pine_d")
    return s


def hk_many():
    """Boots in a row by size, a peg board over them with as many caps."""
    s = _h()
    s.box(-11, 0, -7, 11, 1, 6, "oak_d")
    for i in range(4):
        _boot(s, -11 + i * 6, 2, -4 + i // 2, 10 - i * 2, ("leather", "leather_d", "leather_l", "leather")[i])
    for x in (-11, 10):
        s.box(x, 2, -7, x + 1, 34, -7, "oak")
    s.box(-11, 26, -7, 11, 34, -7, "pine")
    for i, c in enumerate(("bluec", "redc", "ochrec", "greenc", "wool")):
        x = -9 + i * 4
        s.box(x, 30, -6, x, 31, -5, "oak_d")
        s.box(x - 1, 27, -6, x + 1, 31, -5, c)
    return s


MODELS = [v for k, v in sorted(globals().items()) if k[:3] in ("hw_", "ho_", "hk_") and callable(v)]
ROOM = {"hw": (40, 20), "ho": (24, 16), "hk": (24, 16)}      # floor in voxels: HomeSpots.SLOTS times two


MATTED = ("hw_boat", "hw_carter", "hw_plough", "hw_saddler", "hw_scribe", "hw_shoemaker", "hw_stitcher", "hw_trapper", "hw_washer", "hw_baskets", "hw_joiner", "hw_shepherd", "hw_painter", "hw_rope", "hw_cloth", "hw_keel")


def _mat(s):
    """A rush mat under a work place: what stands apart in it stands on that."""
    for x in range(-19, 20):
        for z in range(-9, 9):
            edge = x in (-19, 19) or z in (-9, 8)
            if s.get(x, 0, z) is None and not (edge and hash3(x, 0, z, 6) % 3 == 0) and not (x in (-19, 19) and z == 8):
                s.put(x, 0, z, "straww" if (x // 3 + z // 2) % 2 else "straww_d")


def _finish(s, name=""):
    if name in MATTED:
        _mat(s)
    _hollow(s)
    s = _one_piece(s)
    used = {}
    for m in s.cells.values():
        used[m] = used.get(m, 0) + 1
    if len(used) > 16:                                                        # the rarest tones go into their lighter or darker sister
        for m in sorted(used, key=used.get):
            kin = [n for n in used if n != m and n.split("_")[0] == m.split("_")[0]]
            if kin:
                for k in [k for k, v in s.cells.items() if v == m]:
                    s.cells[k] = kin[0]
                used[kin[0]] += used.pop(m)
            if len(used) <= 16:
                break
    return s


def build():
    return {f.__name__: _finish(f(), f.__name__) for f in MODELS}


_N = [f.__name__ for f in MODELS]
SHEETS = [("hm_" + k + str(i // 5), "Homes: " + t, [n for n in _N if n.startswith(k)][i:i + 5])
          for k, t in (("hw_", "where they work"), ("ho_", "the one odd thing"), ("hk_", "who lives there"))
          for i in range(0, len([n for n in _N if n.startswith(k)]), 5)]
