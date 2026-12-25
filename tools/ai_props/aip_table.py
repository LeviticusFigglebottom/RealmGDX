"""Cloud CT: what stands on an inn's table, seen from half a metre by one who sits at it. 1 voxel = 1 CENTIMETRE here: the game draws
these at TABLE_SCALE (16 / 100) of a prop's size (TableSets, game/world/townlife/table_sets.gd), so a mug is ten voxels wide and has a
rim, a handle and beer in it. One draw for a whole table: the pieces are merged there. Front (the side of him who eats) toward -z.

    mug_<ware>, mug_<ware>_e      a full one and an empty one: wood, clay, pewter, horn, cup (wine), glass (tea), bowl (kumis), cane
    dish_<what>                   one man's food with what he eats it with; dish_done is what is left of it
    loaf_*, cheese_cut, jug_*, candle_lit, candle_out, dice_cup, card_game      in the middle, for all who sit there
    stand_<kind>                  a small table for a bench that has none (a prop of its full size, 1 voxel = 1/16 m)"""
import math

from aip_prides import PAL as PRIDES_PAL, _turned
from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = dict(PRIDES_PAL)
PAL.update({
    "beer": ("#a47a44", "GLASS"), "froth": ("#e2d8bb", "MATTE"), "froth_d": ("#cdbf9a", "MATTE"), "wine": ("#5c1d28", "GLASS"), "tea": ("#8c5434", "GLASS"),
    "milk": ("#ded9c9", "MATTE"), "clay": ("#a0623f", "MATTE"), "clay_d": ("#7f4a30", "MATTE"), "clay_l": ("#b97b55", "MATTE"),
    "glz": ("#4f6f5c", "MATTE"), "glz_l": ("#6c8d77", "MATTE"), "pewter": ("#8d9094", "METAL"), "pewter_d": ("#696c71", "METAL"), "pewter_l": ("#aeb1b4", "METAL"),
    "horn": ("#7a6145", "MATTE"), "horn_d": ("#473626", "MATTE"), "horn_l": ("#a88d66", "MATTE"), "tglass": ("#9fb8a6", "GLASS"), "gild": ("#b3954f", "METAL"),
    "stave": ("#8a6238", "WOOD"), "stave_d": ("#6f4d2b", "WOOD"), "stave_l": ("#a57a49", "WOOD"), "hoop": ("#4b4b4f", "METAL"), "dregs": ("#4a3018", "MATTE"),
    "board": ("#a98455", "WOOD"), "board_d": ("#8f6d43", "WOOD"), "board_l": ("#c0a071", "WOOD"), "cane": ("#8f9a4e", "WOOD"), "cane_d": ("#717c3a", "WOOD"),
    "leaf_t": ("#466b38", "LEAF"), "leaf_l": ("#5f8648", "LEAF"), "rice": ("#e0dccb", "MATTE"), "rice_d": ("#c9c4b0", "MATTE"),
    "meat": ("#7a4129", "MATTE"), "meat_d": ("#57301f", "MATTE"), "fat": ("#d3b98c", "MATTE"), "gravy": ("#6b4420", "GLASS"), "root": ("#b57f4c", "MATTE"),
    "onion": ("#d8c9a0", "MATTE"), "herb": ("#5d8040", "LEAF"), "bone": ("#d8d0b8", "MATTE"), "oats": ("#cdbb92", "MATTE"), "honey": ("#b08a4c", "GLASS"),
    "olive": ("#4f5a2c", "MATTE"), "date": ("#4a2c1b", "MATTE"), "flat": ("#d0ad74", "MATTE"), "flat_d": ("#93693a", "MATTE"),
    "wax_t": ("#ded3b0", "MATTE"), "wax_td": ("#c4b78f", "MATTE"), "wick": ("#241d18", "MATTE"), "flame_t": ("#ffb347", "MATTE", True), "flame_c": ("#ffe9a8", "MATTE", True),
    "ivory": ("#ddd5bd", "MATTE"), "pip": ("#26211d", "MATTE"), "leath": ("#5d3a22", "CLOTH"), "leath_d": ("#452a18", "CLOTH"), "card": ("#dcd2b4", "CLOTH"),
    "card_b": ("#7d2f2c", "CLOTH"), "card_k": ("#2f3a52", "CLOTH"), "copper_c": ("#a1623f", "METAL"),
    "scale_t": ("#93a0a6", "METAL"), "scale_td": ("#667077", "METAL"),
})

TABLE_SCALE = 0.16


def _s():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


def _handle(s, r, y0, y1, out, mat):
    """A handle toward +x: two lugs and the bar, two voxels wide, with room for fingers."""
    x = int(r)
    for y in (y0, y0 + 1, y1 - 1, y1):
        s.box(x - 1, y, -1, x + out - 1, y, 0, mat)
    s.box(x + out - 1, y0 + 1, -1, x + out, y1 - 1, 0, mat)


def _pour(s, r, y, mat, foam=None, over=0):
    """What is in it, up to y; the foam stands `over` above the rim."""
    for (a, b, d) in disc_cells(r):
        s.put(a, y, b, mat)
        if foam:
            for k in range(1, over + 1 + (hash3(a // 2, 0, b // 2, 5) % 2)):
                s.put(a, y + k, b, foam if hash3(a // 2, k, b // 2, 7) % 4 else foam + "_d")


def _mug(ware, full):
    s = _s()
    if ware == "wood":                                                    # staves and two hoops
        def m(a, y, b, d, r):
            if d > r - 1.2 and y in (2, 3, 8):
                return "hoop"
            return ("stave", "stave_d", "stave_l")[int((math.atan2(b, a) + math.pi) * 1.75) % 3]
        _turned(s, 0, 0, [(0, 5.2), (11, 4.6)], m, 1.6)
        _handle(s, 5, 2, 9, 4, "stave_d")
        _pour(s, 3.3, 9 if full else 1, "beer" if full else "dregs", "froth" if full else None, 2)
    elif ware == "clay":                                                  # thrown, a glazed upper half that ran
        def m(a, y, b, d, r):
            run = 5 + hash3(a, 0, b, 3) % 3
            return ("glz_l" if hash3(a, y, b, 1) % 6 == 0 else "glz") if y > run else ("clay_d" if y == 0 else "clay")
        _turned(s, 0, 0, [(0, 3.9), (3, 5.0), (7, 4.9), (10, 4.3), (11, 4.5)], m, 1.5)
        _handle(s, 5, 2, 9, 4, "glz")
        _pour(s, 3.1, 9 if full else 1, "beer" if full else "dregs", "froth" if full else None, 2)
    elif ware == "pewter":                                                # a foot, a waist, a lid thrown back
        def m(a, y, b, d, r):
            return "pewter_l" if y in (0, 11) or (y == 5 and d > r - 1) else ("pewter_d" if b > 2 else "pewter")
        _turned(s, 0, 0, [(0, 5.4), (1, 4.6), (5, 4.4), (11, 4.8)], m, 1.4)
        _handle(s, 5, 2, 10, 4, "pewter_d")
        s.box(5, 12, -1, 6, 13, 0, "pewter_l")
        for (a, b, d) in disc_cells(4.3):
            s.box(6, 17 + a, b, 7, 17 + a, b, "pewter" if d < 3.3 else "pewter_l")
        s.box(4, 11, -1, 7, 13, 0, "pewter_d")
        _pour(s, 3.5, 9 if full else 1, "beer" if full else "dregs", "froth" if full else None, 2)
    elif ware == "horn":                                                  # a drinking horn in its little iron stand
        s.box(-4, 0, -3, 4, 0, 2, "hoop")
        for x in (-3, 3):
            s.box(x, 1, -1, x, 5, 0, "hoop")
        pts = [(-9, 11, 3.6), (-5, 7, 3.4), (0, 5, 2.8), (5, 5, 2.0), (9, 8, 1.3), (11, 12, 0.8)]
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            for i in range(12):
                t = i / 11.0
                s.blob((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 1, -0.5), (r0 + (r1 - r0) * t,) * 3, "horn" if x0 > -5 else "horn_l")
        s.recolor("horn_d", lambda x, y, z, m: x > 5)
        for (a, b, d) in disc_cells(3.0):
            s.put(-9 + a, 15, b, "gild" if d > 2.2 else ("beer" if full else "horn_d"))
            s.put(-9 + a, 14, b, "gild" if d > 2.2 else ("beer" if full else "horn_d"))
            if full and d <= 2.2:
                s.put(-9 + a, 16, b, "froth")
    elif ware == "cup":                                                   # a wine cup on a stem
        _turned(s, 0, 0, [(0, 3.8), (1, 1.4), (5, 1.2), (6, 3.4), (8, 4.4), (12, 4.2)], lambda a, y, b, d, r: "pewter_l" if y in (0, 3, 12) else ("pewter_d" if b > 2 else "pewter"), None)
        for (a, b, d) in disc_cells(3.1):
            for y in range(8, 13):
                s.cells.pop((a, y, b), None)
        _pour(s, 3.1, 11 if full else 8, "wine" if full else "pewter_d")
    elif ware == "glass":                                                 # tea in a glass on a brass saucer
        for (a, b, d) in disc_cells(6.0):
            s.put(a, 0, b, "gild")
            if d > 5.0:
                s.put(a, 1, b, "gild")
        _turned(s, 0, 0, [(1, 2.9), (4, 2.6), (8, 3.6)], lambda a, y, b, d, r: ("tea" if full else "tglass") if y < 7 or (full and d < r - 1.2) else ("gild" if y == 8 else "tglass"), None if full else 1.3)
        s.box(4, 1, -4, 5, 1, -3, "rice")
    elif ware == "bowl":                                                  # a broad bowl held in both hands
        _turned(s, 0, 0, [(0, 3.4), (1, 4.6), (4, 7.0), (6, 7.4)], lambda a, y, b, d, r: "board_d" if y < 2 else ("card_b" if y == 5 and d > r - 1.4 else "board"), 1.8)
        _pour(s, 5.6, 5 if full else 2, "milk" if full else "board_l")
    else:                                                                 # a joint of cane
        _turned(s, 0, 0, [(0, 3.8), (12, 3.8)], lambda a, y, b, d, r: "cane_d" if y in (0, 1, 7) else ("board_l" if y == 12 else "cane"), 1.4)
        s.box(3, 8, -1, 6, 9, 0, "cane_d")
        _pour(s, 2.6, 10 if full else 2, "wine" if full else "cane_d")
    return s


# ------------------------------------------------------------------ a man's food

def _spoon(s, x, y, z0, z1, mat="board_l"):
    s.box(x, y, z0, x, y, z1, mat)
    s.box(x - 1, y, z1 + 1, x + 1, y, z1 + 4, mat)
    s.box(x, y, z1 + 5, x, y, z1 + 5, mat)


def _knife(s, x, y, z0):
    s.box(x, y, z0, x, y + 1, z0 + 6, "leath")
    s.box(x, y, z0 + 7, x, y, z0 + 17, "pewter_l")
    s.box(x + 1, y, z0 + 7, x + 1, y, z0 + 14, "pewter")


def _trencher(s, hx=11, hz=9):
    """A squared board of its own wood, a rim cut round it."""
    for x in range(-hx, hx):
        for z in range(-hz, hz):
            if (x in (-hx, hx - 1)) and (z in (-hz, hz - 1)):
                continue
            edge = x in (-hx, hx - 1) or z in (-hz, hz - 1)
            s.put(x, 0, z, "board_d")
            s.put(x, 1, z, "board_l" if edge else ("board" if hash3(x // 6, 0, z, 2) % 5 else "board_d"))


def _bowl(s, r=8.0, a="board", b="board_d"):
    _turned(s, 0, 0, [(0, r * 0.5), (1, r * 0.62), (4, r * 0.92), (6, r)], lambda x, y, z, d, q: b if y < 2 or d < q - 1.2 else a, 2.0)


def _bits(s, r, y, mats, n, salt):
    for i in range(n):
        an, d = hash3(i, 1, salt, 1) % 628 / 100.0, r * (hash3(i, 2, salt, 1) % 100) / 100.0
        x, z = int(math.cos(an) * d), int(math.sin(an) * d)
        m = mats[i % len(mats)]
        s.box(x, y, z, x + 1 + i % 2, y + (i % 3 == 0), z + 1, m)


def _dish(what):
    s = _s()
    if what == "trencher":                                                # meat off the joint, bread under it, a knife
        _trencher(s)
        s.rounded(-8, 2, -6, 2, 2, 5, "crumb", 2)
        for k in range(3):
            s.rounded(-7 + k * 2, 3 + k, -4 + k, 0 + k, 3 + k, 3 + k, "meat", 1)
            s.box(-7 + k * 2, 3 + k, -4 + k, -7 + k * 2, 3 + k, 2 + k, "fat")
        s.rounded(4, 2, -5, 8, 4, -1, "onion", 1)
        s.box(4, 2, 2, 8, 3, 3, "root")
        s.box(5, 2, 5, 8, 3, 6, "root")
        s.box(2, 2, 5, 3, 2, 6, "herb")
        s.box(11, 0, -8, 13, 0, 11, "board_d")
        _knife(s, 12, 1, -8)
    elif what == "stew":
        _bowl(s)
        _pour(s, 6.4, 4, "gravy")
        _bits(s, 5.0, 5, ["root", "meat", "onion", "meat_d", "herb"], 14, 3)
        s.box(0, 0, -9, 11, 0, 8, "board_d")
        _spoon(s, 10, 1, -9, 2)
    elif what == "porridge":
        _bowl(s, 7.4, "clay", "clay_d")
        _pour(s, 5.8, 4, "oats")
        s.rounded(-2, 5, -2, 1, 5, 1, "honey", 1)
        s.box(0, 0, -9, 10, 0, 8, "board_d")
        _spoon(s, 9, 1, -9, 2)
    elif what == "fish":                                                  # a whole one, scored, its head on
        _trencher(s, 13, 8)
        for i in range(-10, 9):
            w = 3.2 * math.sqrt(max(0.0, 1.0 - (i / 10.5) ** 2)) + 0.4
            for z in range(-int(w), int(w) + 1):
                s.box(i, 2, z, i, 3 if abs(z) < w - 1 else 2, z, "burnt" if i % 4 == 0 and abs(z) < 3 else ("scale_t" if z < 0 else "scale_td"))
        s.box(9, 2, -3, 11, 2, 2, "scale_td")
        s.put(-8, 4, -1, "pip")
        s.box(-8, 3, -1, -8, 3, -1, "scale_t")
        s.box(-4, 2, 5, 5, 3, 5, "onion")
        s.box(-6, 2, -6, 3, 2, -6, "herb")
    elif what == "rice":                                                  # rice balls on a leaf
        for x in range(-12, 12):
            w = 7.0 * (1.0 - (x / 12.5) ** 2) ** 0.5
            for z in range(-int(w), int(w) + 1):
                s.put(x, 0, z, "leaf_l" if z in (0, -1) or (x + abs(z)) % 5 == 0 else "leaf_t")
        for (x, z) in ((-6, -2), (0, 2), (1, -4)):
            s.blob((x, 3, z), (3.4, 2.9, 3.4), "rice")
        s.patches("rice", "rice_d", 25, 2, 4)
        s.box(6, 1, -3, 8, 2, -1, "meat")
        s.box(6, 1, 1, 8, 2, 2, "root")
        s.box(5, 1, -4, 9, 1, 3, "herb")
    elif what == "flat":                                                  # flat bread, olives, dates, a bowl of beans
        for (cx, cz, r, y) in ((-3, 0, 9.0, 0), (-2, 1, 8.4, 1), (-4, -1, 7.8, 2)):
            for (a, b, d) in disc_cells(r):
                s.put(cx + a, y, cz + b, "flat_d" if hash3((cx + a) // 2, y, (cz + b) // 2, 9) % 6 == 0 or d > r - 0.8 else "flat")
        for (a, b, d) in disc_cells(4.6):
            s.put(8 + a, 0, 2 + b, "clay_d")
            for y in range(1, 4):
                if d > 3.4:
                    s.put(8 + a, y, 2 + b, "clay" if y < 3 else "clay_l")
                elif y < 3:
                    s.put(8 + a, y, 2 + b, "olive" if hash3(a // 2, 0, b // 2, 2) % 3 else "date")
        for (x, z) in ((-6, -3), (-3, 2), (0, -2)):
            s.box(x, 3, z, x + 1, 4, z + 2, "date")
    elif what == "pie":                                                   # a small raised pie, a slice out of it
        _trencher(s, 10, 9)
        for (a, b, d) in disc_cells(7.0):
            cut = a > 0 and b < 0 and a > -b * 0.3
            if cut and a > 1:
                continue
            s.box(a, 2, b, a, 6, b, "crust" if d > 5.6 else ("meat" if hash3(a, 1, b, 1) % 3 else "gravy"))
            s.put(a, 7, b, "crust_l" if (a + b) % 4 else "crust_d")
            if d > 5.8 and (a * 3 + b) % 5 < 3:
                s.put(a, 8, b, "crust_d")
        s.box(3, 2, -5, 5, 2, -4, "crumb")
    else:                                                                 # what is left
        _trencher(s)
        s.box(-6, 2, -3, 3, 2, -2, "bone")
        for x in (-7, 4):
            s.box(x, 2, -4, x + 1, 3, -1, "bone")
        s.box(-2, 2, 3, 1, 2, 4, "bone")
        for i in range(9):
            s.put(hash3(i, 0, 1, 1) % 16 - 8, 2, hash3(i, 0, 2, 1) % 12 - 6, "crumb")
        s.box(5, 2, 2, 8, 2, 5, "gravy")
    return s


# ------------------------------------------------------------------ in the middle

def _loaf(kind):
    s = _s()
    if kind == "cut":                                                     # a long loaf, its cut end white, two slices off it
        for z in range(-9, 7):
            r = 5.2 if z > -9 else 5.0
            if z > 3:
                r = 5.2 * math.sqrt(max(0.05, 1.0 - ((z - 3) / 4.2) ** 2))
            for (a, b, d) in disc_cells(r):
                y = b + 4
                if y < 0:
                    continue
                m = "crumb" if z == -9 and d < r - 1 else ("crust_d" if d > r - 1 and (z % 5 == 0 and y > 5) else ("crust_l" if y > 7 and hash3(a, z, 0, 3) % 4 == 0 else "crust"))
                s.put(a, y, z, m)
        for (k, z0) in ((0, -14), (1, -19)):
            for (a, b, d) in disc_cells(5.0):
                if b + 4 >= 0:
                    s.box(a + k * 2, (b + 4) // 5, z0 + int((b + 5) * 0.7), a + k * 2, (b + 4) // 5 + 1, z0 + int((b + 5) * 0.7), "crust" if d > 3.9 else "crumb")
        s.box(-7, 0, -18, 8, 0, 8, "board_d")
    elif kind == "round":                                                 # a dark round one, broken
        for (a, b, d) in disc_cells(9.0):
            if a > 1 and b < -1:
                continue
            h = int(6.5 * math.sqrt(max(0.0, 1.0 - (d / 9.4) ** 2)))
            inner = (a in (0, 1) and b < -1) or (b in (-1, 0) and a > 1)
            s.box(a, 0, b, a, h, b, "crumb" if inner and h > 1 else "crust_d")
            s.put(a, h, b, "crust" if (a + b) % 5 else "crust_l")
        s.rounded(4, 0, -7, 8, 3, -4, "crumb", 1)
        s.box(4, 0, -7, 8, 0, -4, "crust_d")
        s.box(2, 0, -5, 4, 0, -3, "crumb")
    else:                                                                 # flat breads in a cloth
        for k in range(4):
            for (a, b, d) in disc_cells(9.0 - k * 0.5):
                s.put(a + k % 2, k + 1, b - k % 2, "flat_d" if hash3(a // 2, k, b // 2, 4) % 6 == 0 or d > 8.0 - k * 0.5 else "flat")
        for (a, b, d) in disc_cells(10.6):
            s.put(a, 0, b, "card_b" if (a // 3 + b // 3) % 2 else "card")
    return s


def _cheese():
    s = _s()
    _wheel = disc_cells(9.0)
    for (a, b, d) in disc_cells(11.0):
        s.put(a, 0, b, "board" if hash3(a // 5, 0, 0, 1) % 3 else "board_d")
    for (a, b, d) in _wheel:
        if a > 0 and b < 0 and -b < a * 1.4:
            continue
        inner = (b in (-1, 0) and a > 0) or (0 <= -b - a * 1.4 < 2.0 and a > 0)
        s.box(a, 1, b, a, 6, b, "cheese" if inner or d < 8.0 else "rind")
        if inner and hash3(a, 3, b, 1) % 4 == 0:
            s.put(a, 3, b, "cheese_d")
        s.put(a, 6, b, "rind_l" if hash3(a // 2, 0, b // 2, 2) % 4 else "rind")
    s.box(4, 1, -6, 8, 2, -4, "cheese")
    return s


def _jug(ware):
    s = _s()
    if ware == "wine":                                                    # two ears, a narrow neck
        _turned(s, 0, 0, [(0, 4.0), (6, 7.0), (12, 6.8), (17, 3.4), (22, 3.0), (24, 4.2)], lambda a, y, b, d, r: "clay_l" if y in (12, 13) else ("card_k" if y == 10 and d > r - 1.4 else ("clay_d" if y < 1 else "clay")), 1.8)
        for x in (1, -1):
            s.box(x * 4, 21, -1, x * 7, 22, 0, "clay_d")
            s.box(x * 7, 13, -1, x * 7, 22, 0, "clay_d")
            s.box(x * 6, 12, -1, x * 7, 13, 0, "clay_d")
        _pour(s, 2.0, 22, "wine")
        return s
    body = {"clay": ("clay", "clay_d", "glz"), "pewter": ("pewter", "pewter_d", "pewter_l")}[ware]
    _turned(s, 0, 0, [(0, 5.4), (6, 7.6), (12, 6.6), (17, 4.4), (21, 5.2)], lambda a, y, b, d, r: body[2] if y > 13 + hash3(a, 0, b, 1) % 3 else (body[1] if y < 1 else body[0]), 1.8)
    s.box(-1, 20, -7, 0, 21, -5, body[2])                                 # the lip
    s.box(-1, 18, 5, 0, 19, 9, body[1])                                   # the handle at the back
    s.box(-1, 8, 9, 0, 19, 10, body[1])
    s.box(-1, 7, 6, 0, 8, 9, body[1])
    _pour(s, 3.6, 18, "beer")
    return s


def _candle(lit):
    s = _s()
    for (a, b, d) in disc_cells(6.0):
        s.put(a, 0, b, "copper_c")
        if d > 5.0:
            s.put(a, 1, b, "copper_c")
    s.box(5, 1, -1, 8, 2, 0, "copper_c")
    for (a, b, d) in disc_cells(3.4):
        s.put(a, 1, b, "wax_td")
    tall = 11
    for (a, b, d) in disc_cells(2.0):
        s.box(a, 1, b, a, tall - (hash3(a, 0, b, 1) % 2), b, "wax_t" if a < 1 else "wax_td")
    s.box(2, 4, 0, 2, 8, 0, "wax_td")
    s.box(0, tall, 0, 0, tall + 1, 0, "wick")
    if lit:
        s.box(0, tall + 2, 0, 0, tall + 6, 0, "flame_t")
        for (a, b) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            s.put(a, tall + 3, b, "flame_t")
        s.box(0, tall + 2, 0, 0, tall + 3, 0, "flame_c")
    return s


def _dice():
    s = _s()
    for x in range(-13, 13):                                              # a hide to throw on
        for z in range(-9, 9):
            if (x / 13.0) ** 2 + (z / 9.0) ** 2 < 0.96 - 0.06 * (hash3(x // 3, 0, z // 3, 1) % 3):
                s.put(x, 0, z, "leath_d")
    for (z, w) in ((0, 1),):                                              # the cup on its side
        for x in range(-11, -1):
            for (a, b, d) in disc_cells(4.0):
                if d > 2.7 or x == -11:
                    s.put(x, a + 5, z + b, "leath" if x % 4 else "leath_d")
    for (x, z, t) in ((3, -4, 1), (7, 1, 2), (3, 4, 0)):
        s.box(x, 1, z, x + 2, 3, z + 2, "ivory")
        s.put(x + 1, 3, z + 1, "pip")
        if t:
            s.put(x, 3, z, "pip")
            s.put(x + 2, 3, z + 2, "pip")
        s.put(x, 2, z, "pip")
    s.box(9, 1, -5, 10, 1, -4, "copper_c")
    s.box(10, 1, -2, 11, 1, -1, "copper_c")
    return s


def _cards():
    s = _s()
    s.box(-4, 0, -5, 1, 2, 3, "card")                                     # the pack, a pattern on its back
    for x in range(-4, 2):
        for z in range(-5, 4):
            s.put(x, 3, z, "card_b" if (x + z) % 2 else "card")
    for (k, x0, z0) in ((0, 3, -6), (1, 6, -2), (2, 2, 1)):               # three played, faces up, each on the last
        s.box(x0 - 1, k, z0, x0 + 5, k, z0 + 8, "card")
        m = ("card_b", "card_k", "herb")[k]
        s.box(x0 + 1, k, z0 + 3, x0 + 3, k, z0 + 5, m)
        s.put(x0, k, z0 + 1, m)
    return s


# ------------------------------------------------------------------ the small table itself, 1 voxel = 1/16 m like the house it stands in

def _stand(kind):
    """What stands before a bench in a house that has no table there. The top is flat and 9 voxels square, STANDS[kind] high."""
    s = _s()
    top = STANDS[kind] - 1
    if kind == "barrel":
        _turned(s, 0, 0, [(0, 3.2), (4, 4.2), (top - 1, 3.6)], lambda a, y, b, d, r: "hoop" if y in (1, 7) and d > r - 1 else ("stave", "stave_d", "stave_l")[(a * 2 + b * 3) % 3], None)
        for (a, b, d) in disc_cells(4.6):
            s.put(a, top, b, "stave_l" if (a // 2) % 2 else "stave")
    elif kind == "stump":
        _turned(s, 0, 0, [(0, 4.8), (2, 4.0), (top - 1, 3.8)], lambda a, y, b, d, r: "bark" if d > r - 1 else "wood_d", None)
        for (a, b, d) in disc_cells(4.6):
            s.put(a, top, b, "bark" if d > 3.9 else ("ring" if int(d) % 2 else "raw"))
    elif kind == "round":                                                 # turned, on one foot
        for (a, b, d) in disc_cells(4.6):
            s.put(a, top, b, "marble" if (a + b * 2) % 7 else "marble_d")
        _turned(s, 0, 0, [(0, 3.4), (1, 1.4), (top - 1, 1.4)], "bronze", None)
    elif kind == "tray":                                                  # a brass tray on crossed legs
        for (a, b, d) in disc_cells(4.6):
            s.put(a, top, b, "brass_l" if d > 3.7 or d < 1.4 else "gild")
        for z in (-3, 2):
            s.line((-4, 0, z), (3, top - 1, z), "wood_d")
            s.line((3, 0, z), (-4, top - 1, z), "wood_d")
        s.box(-4, top - 1, -4, 3, top - 1, 3, "wood_d")
    else:                                                                 # a board on four legs: painted, or of cane, or plain
        a, b, leg = {"painted": ("card_b", "gild", "card_k"), "cane": ("cane", "cane_d", "cane_d"), "board": ("board", "board_d", "wood_d")}[kind]
        for x in range(-5, 5):
            for z in range(-4, 5):
                s.put(x, top, z, b if x in (-5, 4) or z in (-4, 4) or (kind == "cane" and x % 2) else a)
        for x in (-4, 3):
            for z in (-3, 3):
                s.box(x, 0, z, x, top - 1, z, leg)
        s.box(-4, top - 1, -3, 3, top - 1, -3, leg)
        s.box(-4, top - 1, 3, 3, top - 1, 3, leg)
    return s


STANDS = {"barrel": 11, "stump": 9, "round": 11, "tray": 8, "painted": 7, "cane": 7, "board": 10}      # voxels high; towns/table.json has the metres

WARES = ["wood", "clay", "pewter", "horn", "cup", "glass", "bowl", "cane"]
DISHES = ["trencher", "stew", "porridge", "fish", "rice", "flat", "pie", "done"]


def build():
    out = {}
    for w in WARES:
        out["mug_" + w] = _mug(w, True)
        out["mug_%s_e" % w] = _mug(w, False)
    for d in DISHES:
        out["dish_" + d] = _dish(d)
    for k in ("cut", "round", "flat"):
        out["loaf_" + k] = _loaf(k)
    for k in STANDS:
        out["stand_" + k] = _stand(k)
    out["cheese_cut"] = _cheese()
    for w in ("clay", "pewter", "wine"):
        out["jug_" + w] = _jug(w)
    out["candle_lit"], out["candle_out"] = _candle(True), _candle(False)
    out["dice_cup"], out["card_game"] = _dice(), _cards()
    return out
