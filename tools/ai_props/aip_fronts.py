"""Cloud CT: what stands before a business's door and says from twenty metres what is sold there, 1 voxel = 1/16 m.

Signs (sign_<trade>): a post of its own, because the houses differ (a cottage, a yurt, a house on stilts, a burrow), with an arm
toward +x and the trade's own thing hanging from it, big, in its true colours, the same from both sides; never a letter. What
hangs is clear of a tall man's head (SIGN_UNDER). Fronts (front_<kind>): a counter, a bench or a yard set with a flat back (-z)
that stands against any wall and an open side to +z. Same moves and rules as aip_prides.py."""
import math

from aip_places import _one_piece
from aip_prides import PAL as PRIDES_PAL, _basket, _chain, _few, _hollow, _rod, _turned
from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = dict(PRIDES_PAL)
PAL.update({
    "gilt": ("#c2a253", "METAL"), "gilt_l": ("#dcc68e", "METAL"), "cream": ("#d6cba9", "WOOD"), "night": ("#2c3b52", "WOOD"),
    "sky": ("#40618a", "WOOD"), "die": ("#9a2f2c", "WOOD"), "die_d": ("#7a2322", "WOOD"), "drop": ("#3f74a6", "GLASS"),
    "drop_l": ("#8fb4cf", "GLASS"), "elixir": ("#4a9160", "GLASS"), "elixir_l": ("#86bf8e", "GLASS"), "pane": ("#a9bfb8", "GLASS"),
    "glaze": ("#3f7a78", "MATTE"), "glaze_l": ("#6aa39b", "MATTE"), "bay": ("#75472b", "MATTE"), "bay_d": ("#5a3520", "MATTE"),
    "mane": ("#231a15", "MATTE"), "tan": ("#a87b4f", "MATTE"), "hide_l": ("#c9a373", "MATTE"), "tan_d": ("#8b623c", "MATTE"), "hop": ("#7d9a4a", "LEAF"),
    "hop_l": ("#a5b56a", "LEAF"), "red_g": ("#a13c3a", "GLASS"), "amber_g": ("#bd8a4c", "GLASS"), "blue_g": ("#46699e", "GLASS"),
    "hay": ("#b39c58", "LEAF"), "hay_d": ("#94803f", "LEAF"), "net": ("#8f8d70", "CLOTH"), "cork": ("#b08a5a", "WOOD"),
    "scale": ("#93a0a6", "METAL"), "scale_d": ("#667077", "METAL"), "moss_c": ("#4f6b48", "CLOTH"),
})

SIGN_UNDER = 33             # the lowest voxel of what hangs: 2.06 m
SIGN_TOP = 47               # the last voxel of the post: 3.0 m


def _new():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


# ------------------------------------------------------------------ signs

def _post(s, kind, hang):
    """The post at x -1..0 with its foot and its arm, and the hangers down to the thing at the columns `hang`."""
    y1 = SIGN_TOP
    if kind == "oak":                                                      # turned oak on a stone
        s.box(-1, 0, -3, 4, 1, 2, "stone_d")
        s.box(-1, 2, -2, 1, 6, 1, "wood_d")
        s.box(-1, 7, -1, 0, y1, 0, "wood")
        for y in (12, 13, 24, 25, 36, 37):
            s.box(-1, y, -2, 0, y, 1, "wood_l")
        s.box(-1, 45, -1, 11, 46, 0, "wood_d")
        s.box(12, 45, -1, 12, 46, 0, "wood_l")
        s.box(1, 44, -1, 1, 44, 0, "wood_d")
        s.box(-1, y1, -2, 0, y1, 1, "wood_l")
    elif kind == "pole":                                                   # a rough pole wedged with stones
        s.rounded(-1, 0, -3, 6, 2, 2, "stone")
        s.box(1, 0, -3, 2, 3, -2, "stone_d")
        s.box(1, 0, 0, 2, 3, 2, "stone_d")
        s.box(-1, 1, -1, 0, y1, 0, "bark")
        for y in (9, 19, 30, 40):
            s.box(-1, y, -1 + (y % 2), 0, y + 2, -1 + (y % 2), "bark_d")
        s.box(-1, 45, -1, 12, 46, 0, "bark_d")
        s.box(-1, 44, -2, 0, y1, 1, "rope")
        s.box(-1, y1, -1, 0, y1, 0, "raw")
    else:                                                                  # wrought iron
        s.box(-1, 0, -3, 5, 2, 2, "stone_d")
        s.box(-1, 3, -1, 0, y1, 0, "iron")
        for y in (4, 22, 38):
            s.box(-1, y, -2, 0, y + 1, 1, "iron_d")
        s.box(-1, 45, -1, 11, 45, 0, "iron")
        for (x, y) in ((1, 47), (2, 47), (3, 47), (3, 46), (4, 46), (12, 45), (12, 46), (12, 47), (11, 47), (10, 47), (10, 46)):
            s.box(x, y, -1, x, y, 0, "iron")
        s.box(-1, y1, -2, 0, y1, 1, "iron_d")
    for x in hang:
        y = 44
        while y >= SIGN_UNDER and (x, y, 0) not in s.cells:
            s.box(x, y, -1, x, y, 0, "iron_d")
            y -= 1


def _shape(shape, i, j):
    """Whether the board has wood at column i, row j (0 the top) of its 11 x 11."""
    if shape == "round":
        return math.hypot(i - 5, j - 5) <= 5.4
    if shape == "shield":
        return j < 6 or abs(i - 5) <= (5, 5, 5, 5, 5, 5, 5, 4, 3, 2, 1)[j]
    return shape == "board"


def _sign(kind, art, tones, back=None, shape="board", hang=(4, 10), rim=None):
    """art = eleven rows of eleven characters, the top row first, seen from the front; tones = character -> (material, half
    thickness). With `back` the thing lies on a board of that colour; thick things are taken in by one at their outline."""
    s = _new()

    def at(i, j):
        return art[j][i] if 0 <= j < len(art) and 0 <= i < 11 else "."
    for j in range(11):
        for i in range(11):
            x, y, c = 2 + i, SIGN_UNDER + 10 - j, at(i, j)
            if back and _shape(shape, i, j):
                edge = not all(0 <= i + a < 11 and 0 <= j + b < 11 and _shape(shape, i + a, j + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                s.box(x, y, -1, x, y, 0, rim if rim and edge else back)
            if c != ".":
                mat, d = tones[c]
                if d > 2 and "." in (at(i - 1, j), at(i + 1, j)):
                    d -= 1
                s.box(x, y, -d, x, y, d - 1, mat)
    _post(s, kind, hang)
    s.markers = {"use": (0, 0, 10)}
    return s


def sign_shop():
    """A pair of brass scales: a tied sack in the lower pan, a block of weights in the higher."""
    return _sign("oak", (".....b.....", "bbbbbbbbbbb", ".i...b...i.", ".r...b...i.", "sss..b..ww.", "sss..b..ww.", "ssss.b.bbbb", "ssss.b..bb.",
                         "bbbb.b.....", ".bb..b.....", "...bbbbb..."),
                 {"b": ("gilt", 2), "i": ("iron", 1), "r": ("rope", 2), "s": ("canvas", 3), "w": ("steel", 2)}, hang=(7,))


def sign_inn():
    """A made bed with a red blanket and a white pillow under a lit lantern, on a night-blue board."""
    return _sign("oak", ("fffffffffff", "nnnnnlnnnnn", "nnnnlGlnnnn", "nnnnlGlnnnn", "nnnnnlnnnnn", "hnnnnnnnnnn", "hppnnnnnnnn", "hppprrrrrrh", "hwwwrrrrrrh",
                         "hhhhhhhhhhh", "hfffffffffh"),
                 {"f": ("wood", 1), "n": ("night", 1), "l": ("gilt", 2), "G": ("glow", 2), "h": ("raw", 2), "p": ("cream", 3), "w": ("cream", 2), "r": ("die", 3)}, "night")


def sign_tavern():
    """A wooden tankard with iron hoops, its foam standing over the rim and running down one side."""
    return _sign("pole", ("..ffffff...", ".ffffffff..", ".fffffffff.", ".fwfwwfw.hh", ".fdwwdfw..h", ".iiiiiii..h", ".wdwwdww..h", ".wdwwdww..h", ".iiiiiii.hh",
                          ".wdwwdwwhh.", ".wdwwdww..."),
                 {"f": ("foam", 3), "w": ("raw_d", 3), "d": ("wood", 3), "i": ("iron", 3), "h": ("wood", 1)}, hang=(5, 9))


def sign_smith():
    """A black horseshoe with a hammer standing in it, on a pale board."""
    return _sign("iron", ("ii.......ii", "ii.sssss.ii", "ni.sssss.in", "ii.sssss.ii", "in...w...ni", "ii...w...ii", "ni...w...in", "iii..w..iii", ".iii.w.iii.",
                         "..iiiwiii..", "...iiwii..."),
                 {"i": ("iron_d", 2), "n": ("steel", 2), "s": ("scale_d", 3), "w": ("wood", 3)}, "cream")


def sign_cookshop():
    """A big red-brown bowl with a pale band, soup to the brim, two curls of steam and a ladle standing in it."""
    return _sign("pole", ("..s...s...l", ".ss..ss...l", ".s...s....l", ".ss..ss...l", "..s...s...l", "ooooooooool", "ccccccccccc", "fffffffffff", ".ccccccccc.",
                          "..ccccccc..", "...ccccc..."),
                 {"s": ("white", 1), "l": ("wood_l", 1), "o": ("soup", 2), "c": ("clay", 3), "f": ("face", 3)}, hang=(4, 12))


def sign_bakery():
    """A pretzel as wide as a man's shoulders, golden brown, with coarse salt."""
    return _sign("oak", ("..ppp.ppp..", ".psp.p.psp.", "pp..ppp..pp", "ps...p...sp", "pp..ppp..pp", "pp.pp.pp.pp", "spppp.pppps", ".pps...spp.", ".ppp...ppp.",
                         "..ppspspp..", "...ppppp..."),
                 {"p": ("crust", 2), "s": ("foam", 2)}, hang=(5, 9))


def sign_apothecary():
    """A white stone mortar with a green leaf on it and its pestle leaning out."""
    return _sign("oak", (".......www.", ".......ww..", "......ww...", ".....ww....", "mmmmmmmmmmm", "mmmmmmmmmmm", ".mmmggmmmm.", ".mmgggmmmm.", "..mggmmmm..",
                         "...mmmmm...", ".mmmmmmmmm."),
                 {"w": ("raw_d", 2), "m": ("foam", 3), "g": ("hop", 3)}, hang=(10,))


def sign_alchemist():
    """A round flask, corked, half full of something green that is still bubbling."""
    return _sign("iron", ("....ccc....", "....www....", "....www....", "....www....", "...wwwww...", "..wwwwwww..", ".wgglgggww.", "wgggggglggw", "wglgggggggw",
                          ".wgggglggw.", "..wgggggw.."),
                 {"c": ("cork", 2), "w": ("pane", 2), "g": ("elixir", 3), "l": ("elixir_l", 3)}, hang=(7,))


def sign_armourer():
    """A steel helmet with a brass ridge, eye slits and a red crest."""
    return _sign("iron", ("....rrr....", "...rrrrr...", "...ssbss...", "..sssbsss..", ".ssssbssss.", ".bbbbbbbbb.", ".sddsbsdds.", ".ssssbssss.", ".sdssbssds.",
                         ".ssssbssss.", "..sssbsss.."),
                 {"r": ("die", 2), "s": ("silver", 3), "b": ("gilt", 3), "d": ("dark", 3)}, hang=(7,))


def sign_bowyer():
    """A strung bow with an arrow on the string, dark on a pale board."""
    return _sign("pole", ("..ww.......", "..twww.....", "..t..ww....", "..t...ww...", "..t....w.i.", "rraaaaaaaii", "..t....w.i.", "..t...ww...", "..t..ww....",
                          "..twww.....", "..ww......."),
                 {"w": ("wood", 2), "t": ("seam", 2), "a": ("bark_d", 2), "i": ("slate", 2), "r": ("die", 3)}, "cream")


def sign_tailor():
    """Open shears, bright blades up and brass bows down, on a wine-red board."""
    return _sign("oak", (".s.......s.", ".ss.....ss.", "..ss...ss..", "...ss.ss...", "....sss....", "....sbs....", "...bb.bb...", "..bb...bb..", ".bbbb.bbbb.",
                         ".b..b.b..b.", ".bbbb.bbbb."),
                 {"s": ("silver", 2), "b": ("gilt", 2)}, "wine", rim="wine_d")


def sign_brewery():
    """The end of a barrel with a wreath of hops round it."""
    art = []
    for j in range(11):
        row = ""
        for i in range(11):
            d = math.hypot(i - 5, j - 5)
            leaf = hash3(i, j, 0, 5) % 5
            row += "." if d > 5.45 else ("i" if d > 4.6 else ("LhLhh"[leaf] if d > 3.0 or (abs(i - 5) < 2 and j == 8) else ("b" if j == 5 else ("w" if i % 2 else "d"))))
        art.append(row)
    return _sign("pole", art, {"i": ("iron", 2), "L": ("hop_l", 3), "h": ("hop", 3), "b": ("wood_d", 2), "w": ("polish", 2), "d": ("raw_d", 2)}, hang=(5, 9))


def sign_bank():
    """Three gilt balls on a gilt bracket, two over one."""
    s = _sign("iron", (), {}, hang=())
    s.box(2, 43, -1, 12, 43, 0, "iron")
    s.box(7, 38, -1, 7, 43, 0, "iron")
    for (x, y) in ((4.5, 40.5), (10.5, 40.5), (7.5, 35.5)):
        s.blob((x, y, 0.0), (2.6, 2.6, 3.0), lambda a, b, c: "gilt_l" if a < 0 < b and abs(a) + b > 0.9 else "gilt")
    s.box(4, 44, -1, 4, 44, 0, "iron_d")
    s.box(10, 44, -1, 10, 44, 0, "iron_d")
    return s


def sign_pawnbroker():
    """A ring with a red stone and a watch with its white face, both dull brass, on one chain over a dark cloth board."""
    return _sign("oak", ("..bbbbbbb..", "..b.....b..", "..b.....b..", ".ggg....b..", ".ggg...bbb.", "bbbbb.bfffb", "bb.bb.bfkfb", "b...b.bfkkb", "bb.bb.bfffb",
                         ".bbb...bbb.", "..........."),
                 {"b": ("brass_l", 2), "g": ("red_g", 3), "f": ("foam", 2), "k": ("dark", 2)}, "felt_d")


def sign_stable():
    """A bay horse's head in profile with a white blaze, a black mane and a headstall."""
    return _sign("oak", ("...m.b.b...", "..mmbbbb...", ".mmbbbbbw..", ".mmbbebbww.", "mmbbblbbbww", "mmbbbblbbbw", "mmbbbbblbbd", "mmbbbb.lbbb", "mbbbbb..dd.",
                         "mbbbbbb....", "mbbbbbb...."),
                 {"m": ("mane", 3), "b": ("bay", 2), "e": ("dark", 2), "w": ("foam", 2), "l": ("gilt", 2), "d": ("bay_d", 2)}, hang=(7, 9))


def sign_hospital():
    """A white open hand on a blue board."""
    return _sign("oak", ("....w.w....", "..w.w.w.w..", "..w.w.w.w..", "..w.w.w.w..", "..w.w.w.w..", "w.wwwwwww..", "wwwwwwwww..", ".wwwwwwww..", "..wwwwwww..",
                         "...wwwww...", "...wwwww..."), {"w": ("foam", 2)}, "sky", rim="night")


def sign_bathhouse():
    """A great blue drop falling into a hooped tub."""
    return _sign("pole", (".....d.....", ".....d.....", "....ddd....", "...dlddd...", "...ddddd...", "....ddd....", "...........", "vvvvvvvvvvv", "wtwwtwwtwww",
                         "iiiiiiiiiii", ".wtwwtwwtw."),
                 {"d": ("drop", 3), "l": ("drop_l", 3), "v": ("drop_l", 2), "w": ("wood_l", 3), "t": ("wood", 3), "i": ("iron", 3)}, "cream")


def sign_gaming_house():
    """A red die, its corners worn round, showing a white five."""
    return _sign("iron", ("...........", ".rrrrrrrr..", "rwwrrrrwwr.", "rwwrrrrwwr.", "rrrrrrrrrr.", "rrrrwwrrrr.", "rrrrwwrrrr.", "rrrrrrrrrr.", "rwwrrrrwwr.",
                          "rwwrrrrwwr.", ".dddddddd.."), {"r": ("die", 3), "d": ("die_d", 3), "w": ("foam", 3)}, hang=(4, 9))


def sign_library():
    """An open book in a wine-red cover, lines on both pages, a gilt ribbon."""
    return _sign("oak", (".pppp.pppp.", "ppppprppppp", "pkkkprpkkkp", "ppppprppppp", "pkkkprpkkkp", "ppppprppppp", "pkkpprpkkkp", "ppppprppppp", "ccpppspppcc",
                         "ccccccccccc", ".....r....."),
                 {"p": ("foam", 2), "k": ("ink", 2), "r": ("gilt", 2), "s": ("gilt", 2), "c": ("die", 3)}, hang=(5, 9))


def sign_goldsmith():
    """A gold ring with a blue stone as big as a fist."""
    return _sign("iron", ("...jjjjj...", "..jljjjjj..", "...jjjjj...", "....ojo....", "..ooooooo..", ".ool...ooo.", ".ol.....oo.", ".oo.....oo.", ".oo.....oo.",
                          ".ooo...ooo.", "..ooooooo.."), {"j": ("drop", 3), "l": ("gilt_l", 2), "o": ("gilt", 2)}, hang=(7,))


def sign_guildhall():
    """A gilt cogwheel with a hammer in it on a blue shield."""
    return _sign("oak", ("...o.o.o...", "..ooooooo..", ".oo.....oo.", "..ossssso..", ".oosssssoo.", "..o..w..o..", ".oo..w..oo.", "..ooowooo..", "...o.w.o...", "...........",
                         "..........."), {"o": ("gilt", 2), "s": ("silver", 3), "w": ("raw", 3)}, "sky", "shield", rim="night")


def sign_barracks():
    """Two crossed spears on a red shield."""
    return _sign("iron", ("ss.......ss", "sss.....sss", ".sw.....ws.", "..ww...ww..", "...ww.ww...", "....www....", "...ww.ww...", "..ww...ww..", ".ww.....ww.",
                          "ww.......ww", "w.........w"), {"s": ("silver", 3), "w": ("raw", 3)}, "die", "shield", rim="die_d")


def sign_cooper():
    """A whole small barrel, new pale staves and four black hoops."""
    return _sign("pole", ("..rrrrrrr..", ".iiiiiiiii.", ".rdrrdrrdr.", "rrdrrdrrdrr", "iiiiiiiiiii", "rrdrrdrrdrr", "iiiiiiiiiii", "rrdrrdrrdrr", ".rdrrdrrdr.",
                          ".iiiiiiiii.", "..rrrrrrr.."), {"r": ("raw", 3), "d": ("raw_d", 3), "i": ("iron_d", 3)})


def sign_potter():
    """A fat jug, glazed green-blue to the shoulder over red clay."""
    return _sign("pole", ("gggggg.....", ".ggggg.....", "..ggg.hhh..", "..ggg...hh.", ".glggg...h.", "glggggg..h.", "glgggggghh.", "gggggggg...", "cgccgccc...",
                         ".cccccc....", "..cccc....."), {"g": ("glaze", 3), "l": ("glaze_l", 3), "h": ("glaze", 1), "c": ("clay", 3)}, hang=(5,))


def sign_tannery():
    """A hide laced into a square frame of poles, legs to the corners."""
    return _sign("pole", ("fffffffffff", "fhr.....rhf", "fhhh.h.hhhf", "f.hhhhhhh.f", "f..hhhhh..f", "fr.hhdhh.rf", "f..hhhhh..f", "f.hhhhhhh.f", "fhhh.h.hhhf",
                         "fhr..h..rhf", "fffffffffff"), {"f": ("bark_d", 2), "h": ("hide_l", 1), "d": ("tan", 1), "r": ("rope", 1)})


SIGNS = (sign_shop, sign_inn, sign_tavern, sign_smith, sign_cookshop, sign_bakery, sign_apothecary, sign_alchemist, sign_armourer, sign_bowyer, sign_tailor,
         sign_brewery, sign_bank, sign_pawnbroker, sign_stable, sign_hospital, sign_bathhouse, sign_gaming_house, sign_library, sign_goldsmith, sign_guildhall,
         sign_barracks, sign_cooper, sign_potter, sign_tannery)
# ------------------------------------------------------------------ fronts: x -19..18, z -10..8, the back flat at z -10

def _awning(s, a, b, c=None):
    """Four posts and a striped cloth falling to the front; under its hem a rider's groom walks upright (2.06 m)."""
    def top(z):
        return 42 - int(round((z + 10) * 6 / 18.0))
    for x in (-19, 17):
        s.box(x, 0, -10, x + 1, top(-9) - 1, -9, "wood_d")
        s.box(x, 0, 6, x + 1, top(7) - 1, 7, "wood_d")
        s.box(x, 1, -8, x + 1, 2, 5, "wood_d")
    s.box(-17, 38, -10, 16, 39, -10, "wood_d")
    for x in range(-19, 19):
        k = (x + 19) // 4 if x < 0 else (18 - x) // 4                      # the stripes answer each other from both ends
        m = a if k % 2 == 0 else (c if c and k % 4 == 3 else b)
        for z in range(-10, 9):
            s.box(x, top(z), z, x, max(top(z), top(z - 1) if z > -10 else 0), z, m)
        s.box(x, 33 + ((x + 19) % 4 in (0, 3)), 8, x, 36, 8, m)


def _counter(s, x0, x1, z0, z1, h, front="wood", top="wood_l", salt=0):
    """A boarded counter, open to whoever stands behind it, its top at y = h with a lip to the front."""
    for x in range(x0 + 1, x1):
        m = (front, "wood_d", front, "raw_d")[hash3((x - x0) // 4, salt, 0, 4) % 4]
        s.box(x, 0, z1 - 1, x, h - 1, z1 - 1, m)
    for x in (x0 + 1, x1 - 1):
        s.box(x, 0, z0 + 1, x, h - 1, z1 - 1, "wood_d")
    for z in range(z0, z1 + 1):
        s.box(x0, h - (z in (z0, z1 - 1, z1)), z, x1, h, z, top if (z - z0) // 3 % 2 == 0 else "raw_d")


def _sack(s, cx, cz, h, r, fill, cloth="sack", y0=0):
    """A sack open at the neck, rolled down, full of something."""
    _turned(s, cx, cz, [(y0, r - 0.7), (y0 + h // 2, r + 0.3), (y0 + h - 2, r - 0.4), (y0 + h, r + 0.1)], lambda a, y, b, d, q: "sack_d" if (y == y0 + h - 1 or hash3(a // 2, y // 3, b // 2, 7) % 5 == 0) and cloth == "sack" else cloth)
    for (a, b, d) in disc_cells(r - 0.9):
        s.put(cx + a, y0 + h + (d < r - 2.0), cz + b, fill)
        s.put(cx + a, y0 + h, cz + b, fill)


def _jar(s, cx, cz, y, prof, mat, neck=None):
    """A small turned vessel standing at y."""
    n = len(prof)
    for k, r in enumerate(prof):
        for (a, b, d) in disc_cells(r):
            s.put(cx + a, y + k, cz + b, neck if neck and k >= n - 2 else mat)


def _coil(s, cx, cy, z, r, mat="rope"):
    """A coil of rope hung flat against something."""
    for (a, b, d) in disc_cells(r, r - 2.2):
        s.box(cx + a, cy + b, z, cx + a, cy + b, z + 1, "straw_d" if (a + b) % 5 == 0 else mat)


def _shoe(s, x, y, z, mat="iron"):
    """A horseshoe, five by six, its toe down."""
    s.box(x, y, z, x, y + 5, z, mat)
    s.box(x + 4, y, z, x + 4, y + 5, z, mat)
    s.box(x + 1, y - 1, z, x + 3, y, z, mat)


def front_goods():
    """The general shop: a counter under a green and cream awning with a pair of scales and pots on it, open sacks of grain, beans
    and meal before it, a coil of rope, a copper pan and a lantern hung behind."""
    s = _new()
    _awning(s, "moss_c", "canvas")
    _counter(s, -17, 16, -3, 3, 13)
    s.box(-17, 28, -10, 16, 29, -9, "wood")                                # the rail behind
    _coil(s, -11, 22, -9, 5.6)
    s.box(-12, 26, -9, -11, 28, -8, "rope")
    for (a, b, d) in disc_cells(4.0):
        s.put(9 + a, 22 + b, -9, "copper" if d < 3 else "copper_d")
    s.box(8, 26, -9, 9, 28, -9, "iron")
    s.box(13, 22, -9, 15, 26, -7, "iron")
    s.box(14, 23, -8, 14, 25, -6, "glow")
    s.box(14, 27, -9, 14, 28, -8, "iron")
    s.box(-1, 14, -1, 1, 14, 1, "iron")                                    # the scales
    s.box(0, 15, 0, 0, 23, 0, "gilt")
    s.box(-6, 22, 0, 6, 22, 0, "gilt")
    for x in (-6, 6):
        s.box(x, 18, 0, x, 22, 0, "iron")
        for (a, b, d) in disc_cells(2.6):
            s.put(x + a, 17, b, "gilt")
    s.box(5, 18, -1, 6, 19, 0, "iron")
    s.blob((-6.0, 19.0, 0.0), (2.0, 1.6, 2.0), "canvas")
    _jar(s, -13, 0, 14, (1.8, 2.8, 3.2), "clay", "face")
    _jar(s, 13, 0, 14, (1.6, 2.4, 2.4, 1.4), "clay", "face")
    for (x, f, h, r) in ((-12, "straw", 8, 4.2), (-3, "apple", 7, 4.0), (6, "foam", 9, 4.2)):
        _sack(s, x, 4, h, r, f)
    s.box(11, 0, 3, 16, 5, 8, "wood")
    s.box(12, 5, 4, 15, 5, 7, "turnip")
    s.box(12, 1, 8, 15, 4, 8, "wood_l")
    s.box(12, 2, 8, 15, 2, 8, "seam")
    _few(s, apple="clay", turnip="foam", raw_d="wood", copper_d="copper", face="canvas", sack_d="sack", iron_d="iron", seam="wood_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def _loaf_at(s, cx, y, cz, rx, ry, rz, tone):
    """A loaf set down on y, two slashes across it."""
    m, cut = (("crust", "crumb"), ("crust_d", "crust_l"), ("crust_l", "foam"))[tone]
    p = Sculpt(PAL)
    p.blob((cx, y + ry * 0.45, cz), (rx, ry, rz), lambda a, b, c: cut if b > 0.3 and int(a * rx + c * rz * 0.5 + 20.5) % 4 == 0 else m, 2.3)
    s.cells.update({k: v for k, v in p.cells.items() if k[1] >= y})


def front_bread():
    """The baker's: three boards one above the other like stairs, white cloths on them, round loaves, long loaves and buns in
    rows, and a wheat-and-wine awning over all."""
    s = _new()
    _awning(s, "wine", "canvas", "straw")
    for k, (z0, z1, h) in enumerate(((3, 8, 9), (-3, 2, 15), (-9, -4, 21))):
        for x in range(-16, 16):
            s.box(x, 0 if k == 0 else (9, 9, 15)[k], z1 - 1, x, h - 1, z1 - 1, ("wood", "wood_d", "raw_d")[hash3((x + 16) // 4, k, 0, 3) % 3])
        s.box(-17, h, z0, 16, h, z1, "wood_l")
        s.box(-17, h - 1, z1, 16, h - 1, z1, "wood_l")
        s.box(-14, h, z0, 13, h, z1, "foam")
        s.box(-14, h - 3, z1, 13, h, z1, "foam")
        s.box(-14, h - 2, z1, 13, h - 2, z1, "dye")
        for x in (-17, 16):
            s.box(x, 0, z0, x, h, z1 - 1, "wood_d")
    for x in (-11, -4, 3, 10):                                             # round ones low, long ones, buns high
        _loaf_at(s, x, 10, 5, 3.0, 3.8, 2.8, 0)
    for x in (-8, 7):
        _loaf_at(s, x, 16, 0, 5.8, 3.6, 2.6, 1)
    for i, x in enumerate(range(-12, 13, 5)):
        _loaf_at(s, x, 22, -6, 2.0, 3.0, 2.2, 2 if i % 2 else 0)
    _hollow(s)
    s.markers = {"use": (0, 0, 14)}
    return s


def front_food():
    """The cook's: two pots on a small brick stove with fire in both mouths, and at its side a board with stacked bowls, a loaf
    and a ladle on its hook."""
    s = _new()
    for x in range(-19, 5):
        for y in range(0, 10):
            for z in range(-10, 5):
                c = y // 2
                i = (x + 19 + z + 3 * (c % 2)) // 6
                s.put(x, y, z, "brick_d" if (x + 19 + z + 3 * (c % 2)) % 6 == 0 or hash3(i, c, 0, 3) % 3 == 0 else "brick")
    s.box(-19, 10, -10, 4, 10, 5, "stone")
    for cx in (-13, -1):
        s.box(cx - 3, 1, -2, cx + 2, 6, 4, None)
        s.box(cx - 2, 7, -2, cx + 1, 7, 4, None)
        s.box(cx - 3, 1, -3, cx + 2, 7, -3, "dark")
        s.box(cx - 3, 1, -2, cx + 2, 1, 3, "char")
        for (x, y, z) in ((-2, 2, 2), (0, 2, 3), (1, 2, 1), (-1, 3, 0), (1, 2, 2)):
            s.put(cx + x, y, z, "coal")
        s.box(cx - 1, 2, 0, cx, 2, 0, "char")
        _turned(s, cx, -3, [(11, 4.0), (13, 5.4), (16, 5.6), (17, 5.0), (18, 5.8)], lambda a, y, b, d, r: "iron" if y == 18 else ("burnt" if hash3(a // 2, 0, b, 5) % 5 == 0 and y > 14 else "soot"))
        for (a, b, d) in disc_cells(4.4):
            s.put(cx + a, 18, -3 + b, None)
            s.put(cx + a, 17, -3 + b, "soup" if cx < -5 else "herb")
        for sg in (-1, 1):
            s.box(cx + (5 if sg > 0 else -6), 15, -4, cx + (6 if sg > 0 else -6), 16, -3, "iron")
    _rod(s, (-12.0, 17.0, -3.0), (-8.0, 19.0, -1.0), 0.95, "raw")
    s.box(5, 9, -8, 18, 10, 6, "wood_l")                                   # the board
    for (x, z) in ((17, -8), (17, 5)):
        s.box(x, 0, z, x + 1, 8, z + 1, "wood_d")
    s.box(5, 3, -7, 18, 4, 5, "wood")
    for (x, z, n) in ((8, 2, 5), (14, 2, 3), (9, -5, 4)):
        for k in range(n):
            for (a, b, d) in disc_cells(2.7 if k % 2 else 2.1):
                s.put(x + a, 11 + k, z + b, "clay" if k % 2 else "face")
    _loaf_at(s, 15, 11, -5, 3.2, 3.2, 2.6, 0)
    _basket(s, 12, -1, 4.0, 4, 5)
    s.blob((12.0, 9.0, -1.0), (3.0, 1.4, 3.0), "turnip")
    s.box(5, 9, -8, 18, 10, 6, "wood_l")
    _few(s, crust_l="crust", brass="gilt", char="soot", wicker_d="wicker", turnip="face", crumb="face", stone_d="stone", raw="wood_l", dark="soot")
    _hollow(s)
    s.markers = {"use": (0, 0, 14)}
    return s


def front_herbs():
    """The herb-wife's: a rail with bunches hung head down to dry, green, violet, gold and grey, and before it a low bench with a
    row of stoppered jars and a stone mortar."""
    s = _new()
    for x in (-19, 17):
        s.box(x, 0, -10, x + 1, 19, -9, "wood_d")
        s.box(x, 0, -8, x + 1, 1, 7, "wood_d")
    s.box(-19, 18, -10, 18, 19, -9, "wood")
    s.box(-17, 9, -10, 16, 10, -10, "wood_d")
    tones = (("herb", "herb_d"), ("lavender", "herb_d"), ("flower", "herb_d"), ("sage", "sage"), ("pink", "herb_d"), ("herb", "herb_d"), ("lavender", "herb_d"))
    for k, (m, stem) in enumerate(tones):
        x = -15 + k * 5
        n = 8 + hash3(k, 0, 0, 3) % 3
        s.box(x - 1, 16, -8, x, 19, -8, stem)
        s.box(x - 1, 16, -7, x, 16, -7, "rope")
        for y in range(17 - n, 16):
            w = 1 if y > 13 else 2
            for a in range(-w, w):
                for z in range(-9, -6 + (w > 1)):
                    if y > 18 - n or hash3(x + a, y, z, 6) % 3:
                        s.put(x + a, y, z, stem if y > 13 or hash3(x + a, y // 2, z, 8) % 6 == 0 else m)
    for x in range(-18, 18):                                               # the bench
        s.box(x, 3, -5, x, 4, 5, "wood_l")
        s.box(x, 3, 5, x, 3, 5, "wood")
    for x in (-17, 14):
        s.box(x, 0, -4, x + 2, 2, 4, "wood_d")
    for k, (x, m) in enumerate(((-15, "face"), (-10, "glaze"), (-5, "clay"), (0, "face"))):
        _jar(s, x, 1, 5, (1.6, 2.2, 2.3, 2.2, 1.4, 1.4), m, "cork")
    _jar(s, 14, 0, 5, (2.4, 1.6, 2.4, 3.0, 3.2, 3.2), "stone")
    for (a, b, d) in disc_cells(2.2):
        s.put(14 + a, 10, b, "herb")
    _rod(s, (14.0, 9.0, 0.0), (17.0, 15.0, 1.0), 0.95, "raw")
    _basket(s, 6, 1, 4.0, 3, 5)
    s.blob((6.0, 8.5, 1.0), (3.4, 2.2, 3.4), "flower")
    _few(s, wicker_d="wicker", raw="wood_l", wood="wood_l")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_cloth():
    """The cloth seller's: four bolts, red, blue, gold and green, each lying on the counter with an arm's length let down over the
    front, more of them standing in a rack behind, under a blue and cream awning."""
    s = _new()
    _awning(s, "blue_f", "canvas")
    _counter(s, -17, 16, -2, 6, 13)
    for k, (m, d) in enumerate((("dye", "dye_d"), ("sky", "night"), ("gilt", "gold"), ("moss_c", "turf_d"))):
        x0 = -16 + k * 8
        for x in range(x0, x0 + 7):
            for (a, b, r) in disc_cells(3.0, 0.0 if x in (x0, x0 + 6) else 1.8):
                s.put(x, 17 + a, 1 + b, "wood_l" if r < 1 and x in (x0, x0 + 6) else (d if 1.6 < r < 2.3 and x in (x0, x0 + 6) else m))
            low = 3 + (hash3(k, 0, 0, 5) % 3)
            f = d if (x - x0) % 3 == 1 else m
            s.box(x, 14, 3, x, 14, 6, f)
            s.box(x, low, 7, x, 14, 7, f)
            s.put(x, low, 7, d)
            if x0 < x < x0 + 6:                                            # nobody sees the boards behind the cloth
                s.box(x, low + 2, 5, x, 11, 5, None)
            s.put(x, low + 2, 7, "foam" if k % 2 else d)
    s.box(-17, 12, -10, 16, 12, -5, "wood_d")                                # the rack behind
    s.box(-17, 18, -10, 16, 19, -9, "wood")
    for k, (m, h) in enumerate((("sky", 28), ("canvas", 25), ("dye", 30), ("moss_c", 27), ("wine", 24), ("gilt", 29), ("dye", 25))):
        cx = -14 + k * 4 + k // 2
        for (a, b, r) in disc_cells(2.0):
            s.box(cx + a, 13 if r > 1.0 else h, -7 + b, cx + a, h, -7 + b, m)
        s.box(cx - 1, h + 1, -8, cx, h + 1, -7, "wood_l")
    _hollow(s)
    s.markers = {"use": (0, 0, 14)}
    return s


def front_smith():
    """The smith's: an anvil on an oak stump with a hammer on it, beside it a rack of new horseshoes with two pairs of tongs, and
    a slack tub."""
    s = _new()
    for x in range(-19, 19):                                               # cinders underfoot
        for z in range(-10, 9):
            if max(abs(x + 0.5) / 19, abs(z + 1) / 9.6) < 0.9 or hash3(x // 2, 0, z // 2, 3) % 2:
                s.put(x, 0, z, "ash_d" if hash3(x // 3, 0, z // 3, 3) % 3 else "char_l")
    cx = -9                                                                # the stump and the anvil
    _turned(s, cx, 1, [(0, 6.4), (2, 5.6), (8, 5.4)], lambda a, y, b, d, r: ("bark" if hash3(a, 0, b, 3) % 3 else "bark_d") if d > r - 1.2 else ("ring" if int(d) % 2 else "raw"))
    for (a, b, d) in disc_cells(6.0, 4.6):
        s.put(cx + a, 7, 1 + b, "iron")
    s.box(cx - 5, 9, -2, cx + 4, 10, 3, "iron_d")
    s.box(cx - 3, 11, -1, cx + 2, 13, 2, "iron_d")
    s.box(cx - 5, 14, -2, cx + 4, 16, 3, "iron")
    s.box(cx - 5, 17, -2, cx + 4, 17, 3, "steel")
    s.box(cx + 5, 15, -2, cx + 6, 17, 3, "iron")
    for k in range(5):                                                     # the horn
        s.box(cx - 6 - k, 15 + (k > 2), -1 + (k > 1), cx - 6 - k, 17 - (k > 3), 2 - (k > 1), "steel" if k < 4 else "iron")
    s.box(cx - 2, 18, -1, cx + 1, 19, 1, "scale_d")
    s.box(cx, 18, 2, cx, 18, 8, "raw")
    for x in (2, 17):                                                      # the rack
        s.box(x, 0, -10, x + 1, 19, -9, "wood_d")
        s.box(x, 0, -8, x + 1, 1, -4, "wood_d")
    for y in (17, 8):
        s.box(1, y, -10, 18, y + 1, -9, "wood_l")
    for k, x in enumerate((4, 10)):
        _shoe(s, x, 12, -8, "steel" if k else "iron")
        s.box(x, 17, -8, x, 18, -8, "iron")
        s.box(x + 4, 17, -8, x + 4, 18, -8, "iron")
    _shoe(s, 4, 4, -8, "steel")
    s.box(4, 9, -8, 4, 9, -8, "iron")
    s.box(8, 9, -8, 8, 9, -8, "iron")
    for x in (12, 15):                                                     # tongs
        s.box(x, 1, -8, x, 9, -8, "iron")
        s.box(x + 1, 1, -8, x + 1, 9, -8, "iron_d")
        s.put(x + 1, 7, -8, None)
        s.put(x + 1, 3, -8, None)
    s.box(16, 11, -8, 16, 18, -8, "iron")
    s.box(15, 11, -8, 17, 12, -8, "iron")
    _turned(s, 11, 2, [(0, 5.0), (8, 5.6)], lambda a, y, b, d, r: "iron" if y in (2, 6) else ("wood", "wood_d", "wood_l")[hash3(int(math.atan2(b, a) * 3 + 9), 0, 0, 5) % 3])
    for (a, b, d) in disc_cells(4.4):
        s.put(11 + a, 8, 2 + b, None)
        s.put(11 + a, 7, 2 + b, "water")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_arms():
    """The armourer's: a breastplate on its stand with a helmet over it, and against a rail three shields, a round one in red and
    cream, a tall blue one, a small bossed one."""
    s = _new()
    for z in (-10, 5):
        s.box(-19, 0, z, 18, 1, z + 2, "wood_d")
    for x in (-18, -2, 16):
        s.box(x, 0, -9, x + 1, 1, 6, "wood")
    s.box(-13, 2, -3, -12, 9, -2, "wood_d")                                # the stand and the harness
    s.box(-16, 1, -5, -9, 2, 0, "wood")
    s.box(-13, 1, -10, -12, 1, 7, "wood")
    for y in range(6, 15):
        rx = (4.6, 4.2, 3.8, 4.4, 5.2, 5.6, 5.8, 5.4, 4.0)[y - 6]
        for x in range(-6, 6):
            for z in range(-4, 5):
                if math.hypot((x + 0.5) / rx, (z + 0.5) / (rx * 0.72)) <= 1.0:
                    m = "gilt" if y == 8 else ("silver" if x in (-1, 0) and z > 1 else ("scale_d" if abs(x + 0.5) > 4 or y == 6 else "steel"))
                    s.put(-12 + x, y, -2 + z, m)
    for sg in (-1, 1):
        s.blob((-12 + sg * 5.5, 13.0, -2.0), (2.0, 2.2, 2.8), "silver")
    s.box(-13, 15, -3, -12, 15, -2, "wood_d")
    s.blob((-12.0, 17.0, -2.0), (3.0, 3.0, 3.2), "silver")
    s.box(-14, 16, 0, -11, 16, 2, "dark")
    s.box(-13, 16, 1, -12, 17, 1, "gilt")
    s.box(-13, 19, -4, -12, 19, 1, "die")
    s.box(-4, 15, -10, 18, 16, -9, "wood_l")                               # the rail and the shields
    for x in (-4, 17):
        s.box(x, 0, -10, x + 1, 19, -9, "wood_d")

    def lean(y):
        return 1 - y // 3 + (y > 14)
    for (a, b, d) in disc_cells(7.2):
        y = 9 + b
        m = "iron" if d > 6.2 else ("gilt" if d < 1.9 else ("die" if (a < 0) == (b < 0) else "cream"))
        for z in (0, 1):
            s.put(3 + a, y, -4 - y // 4 + z, m)
        if d < 1.9:
            s.put(3 + a, y, -2 - y // 4, m)
    for y in range(2, 19):
        w = 4 if y > 8 else (y - 1) // 2 + 1
        for x in range(13 - w, 13 + w):
            edge = x in (13 - w, 12 + w) or y == 18
            m = "steel" if edge else ("gilt" if x in (12, 13) or y in (13, 14) else "sky")
            for z in (0, 1):
                s.put(x, y, -4 - y // 4 + z, m)
    for (a, b, d) in disc_cells(4.6):                                      # the small one lies nearest
        s.box(-4 + a, 5 + b, 5 - (5 + b) // 4, -4 + a, 5 + b, 6 - (5 + b) // 4, "gilt" if d < 1.6 else ("wood_d" if d > 3.6 else "leather"))
    s.box(-5, 4, 5, -4, 5, 6, "gilt")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_bows():
    """The bowyer's: a rack of staves and finished bows standing in a row, and a small straw butt with three arrows in the red."""
    s = _new()
    for x in (-19, 2):
        s.box(x, 0, -10, x + 1, 18, -9, "wood_d")
        s.box(x, 0, -8, x + 1, 1, 6, "wood_d")
    s.box(-19, 14, -10, 3, 15, -9, "wood")
    s.box(-19, 2, -10, 3, 3, -4, "wood")
    s.box(-19, 4, -4, 3, 4, -4, "wood_l")
    for k in range(3):                                                     # staves, straight and pale
        x = -17 + k * 2
        s.box(x, 4, -8, x, 17 + (k * 7) % 3, -7, ("raw", "ring", "raw_d", "polish")[k])
    for k, x in enumerate((-11, -4)):                                       # bows, strung
        for y in range(4, 20):
            b = int(round(4.6 * math.sin(math.pi * (y - 4) / 15.0) - 0.2))
            s.box(x + b, y, -8, x + b + 1, y, -7, "leather" if y in (11, 12) else ("wood_l" if k else "bay"))
        s.box(x, 4, -7, x, 19, -7, "foam")
    for sg in (-1, 1):                                                     # the butt on its legs
        s.line((11 + sg * 5, 0.5, -1.5), (11 + sg * 3, 9.5, -4.5), "wood_d")
        s.line((11 + sg * 5 + 1, 0.5, -1.5), (11 + sg * 3 + 1, 9.5, -4.5), "wood_d")
    s.box(10, 0, -10, 12, 1, -8, "wood_d")
    s.line((11.5, 1.5, -9.5), (11.5, 14.5, -6.5), "wood_d")
    s.box(2, 0, -2, 18, 1, 0, "wood_d")
    for (a, b, d) in disc_cells(7.6):
        y = 11 + b
        z = -4 - y // 6
        m = "die" if d < 1.8 else ("foam" if d < 3.4 else ("sky" if d < 5.0 else ("straw" if d < 6.7 else "straw_d")))
        s.box(11 + a, y, z - 2, 11 + a, y, z - 1, "straw_d")
        s.put(11 + a, y, z, m)
    for (x, y) in ((10, 12), (12, 11), (14, 14)):
        s.box(x, y, -5, x, y, 1, "raw")
        s.box(x, y - 1, 0, x, y + 1, 1, "wine" if x != 12 else "foam")
    _turned(s, 2, 4, [(1, 2.4), (7, 2.8)], lambda a, y, b, d, r: "iron" if y == 6 else "leather")     # arrows in a tub
    s.box(2, 0, 0, 3, 1, 4, "wood_d")
    for k, (a, b) in enumerate(((-2, 0), (0, -2), (1, 1), (-1, 1), (0, 0))):
        s.box(2 + a, 6, 4 + b, 2 + a, 11 + k % 3, 4 + b, "raw")
        s.box(2 + a, 10 + k % 3, 4 + b, 2 + a, 12 + k % 3, 4 + b, ("foam", "die", "foam")[k % 3])
    _few(s, raw_d="raw", straw_d="straw")
    s.markers = {"use": (0, 0, 14)}
    return s


def _cask(s, cx, cy, z0, z1, r, salt):
    """A barrel lying with its head to the front."""
    mid, half = (z0 + z1) / 2.0, (z1 - z0) / 2.0
    for z in range(z0, z1 + 1):
        rr = r - 0.7 * ((z - mid) / half) ** 2
        for (a, b, d) in disc_cells(rr):
            hoop = z in (z0 + 1, z1 - 1, z0 + 4, z1 - 4)
            if d > rr - 1.3:
                m = "iron_d" if hoop else ("wood", "wood_d", "wood_l")[hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.4 + 9), salt, 0, 5) % 3]
            elif z in (z0, z1 - 1):
                m = ("raw_d", "raw")[((cx + a) // 2 + salt) % 2]
            elif z == z1:
                continue
            else:
                continue
            s.put(cx + a, cy + b, z, m)


def front_barrels():
    """The ale-seller's: barrels lying on a chock in two rows, a tap in one of them, and a bench before them with two foaming
    mugs."""
    s = _new()
    s.box(-19, 0, -9, 18, 0, -7, "wood_d")
    s.box(-19, 0, -3, 18, 0, -1, "wood_d")
    for k, cx in enumerate((-13, -3, 7)):
        _cask(s, cx, 6, -10, 1, 5.0, k)
    for k, cx in enumerate((-8, 2)):
        _cask(s, cx, 14, -10, 1, 5.0, k + 4)
    s.box(6, 4, 0, 7, 5, 3, "gilt")                                        # the tap, and the spigots
    s.box(6, 3, 3, 7, 3, 3, "gilt")
    s.box(5, 6, 2, 8, 6, 2, "gilt")
    for (x, y) in ((-13, 4), (-3, 4), (-8, 12), (2, 12)):
        s.box(x, y, 0, x, y, 1, "cork")
    _turned(s, 15, -5, [(0, 3.4), (5, 4.0), (10, 3.4)], lambda a, y, b, d, r: "iron_d" if y in (2, 8) and d > r - 1.2 else ("wood_l", "raw_d")[hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.4 + 9), 2, 0, 5) % 2])
    for x in (-17, -4):                                                    # the bench
        s.box(x, 0, -1, x + 2, 1, 7, "wood_d")
        s.box(x, 0, 4, x + 2, 3, 7, "wood_d")
    s.box(-19, 4, 3, 1, 5, 8, "raw_d")
    s.box(-19, 5, 5, 1, 5, 6, "polish")
    for cx in (-14, -7):
        for (a, b, d) in disc_cells(2.1):
            s.box(cx + a, 6, 5 + b, cx + a, 10, 5 + b, "raw")
            s.put(cx + a, 7, 5 + b, "iron_d")
            s.put(cx + a, 11, 5 + b, "foam")
        s.box(cx - 1, 12, 4, cx, 12, 5, "foam")
        s.box(cx + 2, 7, 5, cx + 3, 7, 5, "raw")
        s.box(cx + 3, 8, 5, cx + 3, 9, 5, "raw")
        s.box(cx + 2, 10, 5, cx + 3, 10, 5, "raw")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_pawn():
    """The pawnbroker's: a counter with too much on it, a lute, a boot, a clock, a candlestick, a picture turned to the wall and a
    sword that somebody means to fetch."""
    s = _new()
    _counter(s, -19, 18, -10, 5, 9, "wood", "wood_l", 3)
    s.box(-18, 9, -9, 17, 9, 4, "wine_d")
    for x in range(-18, 18):
        s.box(x, 6 + (x % 4 in (0, 3)), 6, x, 9, 6, "wine")
    s.box(-19, 9, 5, 18, 9, 6, "wine")
    bx = -13                                                               # the lute, leaning
    for y in range(10, 17):
        w = (2, 3, 4, 4, 3, 3, 2)[y - 10]
        z = -3 - (y - 10) // 3
        s.box(bx - w, y, z - 1, bx + w - 1, y, z, "lute")
        s.box(bx - w + 1, y, z - 2, bx + w - 2, y, z - 2, "lute_d")
    s.box(bx - 1, 12, -3, bx, 13, -3, "dark")
    s.box(bx - 1, 17, -7, bx, 19, -5, "bark_d")
    s.box(bx - 1, 14, -4, bx, 16, -4, "bark_d")
    s.box(bx - 3, 19, -7, bx + 2, 19, -6, "wood_l")
    s.box(bx - 1, 10, -9, bx, 17, -7, "wood_d")
    s.box(-9, 10, 0, -3, 10, 3, "bark_d")                                  # the boot, its toe along the counter
    s.box(-9, 11, 0, -3, 12, 3, "leather")
    s.box(-9, 13, 0, -6, 18, 3, "leather")
    s.box(-9, 15, 0, -6, 15, 3, "bark_d")
    s.box(-9, 19, 0, -6, 19, 3, "tan")
    s.box(-8, 19, 1, -7, 19, 2, "dark")
    s.box(-2, 10, -5, 7, 17, -1, "wood")                                   # the clock
    s.box(-3, 10, -6, 8, 10, 0, "wood_d")
    s.box(-3, 18, -6, 8, 18, 0, "wood_d")
    s.box(0, 19, -5, 5, 19, -1, "gilt")
    for (a, b, d) in disc_cells(3.4):
        s.put(3 + a, 14 + b, 0, "gilt" if d > 2.9 else "foam")
    s.box(2, 14, 1, 3, 14, 1, "dark")
    s.box(2, 14, 1, 2, 16, 1, "dark")
    for (a, b, d) in disc_cells(2.4):                                      # the candlestick
        s.put(12 + a, 10, 1 + b, "gilt")
    s.box(11, 11, 0, 12, 15, 1, "gilt")
    for (a, b, d) in disc_cells(1.6):
        s.put(12 + a, 13, 1 + b, "gilt")
        s.put(12 + a, 16, 1 + b, "gilt")
    s.box(11, 17, 0, 12, 19, 1, "foam")
    s.box(10, 10, -9, 17, 18, -9, "wood_d")                                # a picture
    s.box(11, 11, -8, 16, 17, -8, "sky")
    s.box(11, 11, -8, 16, 13, -8, "moss_c")
    s.box(15, 10, 2, 17, 11, 4, "gilt")                                    # a ring box
    s.put(16, 12, 3, "die")
    s.box(-2, 10, 4, 9, 10, 4, "silver")                                   # the sword
    s.box(8, 10, 3, 8, 10, 5, "gilt")
    _few(s, raw_d="wood_l", lute_d="leather", bark_d="wood_d", wine_d="wine", moss_c="sky", tan="lute")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_coin():
    """The money changer's: a small counter with a green cloth, an iron grille over it with a gap to push coins through, and an
    iron-bound strongbox chained to its leg."""
    s = _new()
    _counter(s, -19, 6, -8, 3, 10, "wood", "wood_l", 1)
    s.box(-18, 10, -7, 5, 10, 3, "moss_c")
    s.box(-13, 3, 3, 0, 7, 3, "wood_d")
    s.box(-11, 4, 3, -2, 6, 3, "raw_d")
    s.box(-19, 11, -1, -18, 19, 0, "wood_d")                               # the grille
    s.box(5, 11, -1, 6, 19, 0, "wood_d")
    s.box(-19, 18, -1, 6, 19, 0, "wood_d")
    for x in range(-17, 5):
        if (x + 17) % 3 == 1:
            s.box(x, 14 if -11 < x < -1 else 11, 0, x, 17, 0, "iron")
    s.box(-17, 14, 0, 4, 14, 0, "iron")
    s.box(-10, 11, 0, -10, 14, 0, "iron")
    s.box(-2, 11, 0, -2, 14, 0, "iron")
    for (x, z, h, m) in ((-15, 2, 3, "gilt"), (-12, 2, 1, "gilt"), (-8, 2, 1, "silver"), (1, 2, 2, "silver"), (-5, -4, 4, "gilt"), (3, 2, 1, "gilt")):
        s.box(x, 11, z - 1, x + 1, 10 + h, z, m)
    s.box(-1, 11, -6, 3, 11, -3, "foam")
    s.box(9, 0, -9, 18, 1, 4, "stone_d")                                   # the strongbox
    s.box(9, 2, -8, 18, 10, 3, "wood_d")
    s.box(10, 11, -7, 17, 12, 2, "wood_d")
    for x in (10, 16):
        s.box(x, 2, 4, x + 1, 9, 4, "iron")
        s.box(x, 10, -8, x + 1, 11, 3, "iron")
        s.box(x, 12, -7, x + 1, 13, 2, "iron")
    s.box(9, 9, 4, 18, 9, 4, "iron")
    s.box(9, 2, 4, 18, 2, 4, "iron")
    s.box(12, 5, 4, 15, 9, 5, "gilt")
    s.box(13, 6, 5, 14, 7, 5, "dark")
    s.box(6, 0, -9, 9, 0, 4, "stone_d")
    s.box(3, 5, 3, 5, 8, 4, "iron_d")
    for z in (5.5, 6.5):
        _chain(s, [(4.5, 6.5, z), (5.5, 3.0, z), (8.5, 2.0, z), (10.5, 5.5, z)], None, ("steel",), 4, 1)
    s.box(4, 5, 4, 5, 7, 5, "iron_d")
    s.box(10, 4, 4, 11, 6, 6, "iron_d")
    s.markers = {"use": (-6, 0, 14)}
    return s


def front_pots():
    """The potter's: three broad steps of jugs, bowls and jars, green-blue, cream and red, big ones above and small ones in front."""
    s = _new()
    for k, (z0, z1, h) in enumerate(((3, 8, 3), (-3, 2, 7), (-10, -4, 11))):
        for x in (-18, 0, 16):
            s.box(x, 0, z0, x + 1, h - 1, z1 - 1, "wood_d")
        for x in range(-19, 19):
            s.box(x, h - 1, z0, x, h, z1, "wood_l" if hash3(k, 0, 0, 3) % 2 else "raw_d")
        s.box(-19, h - 1, z1, 18, h - 1, z1, "wood")
        s.box(-19, 1, z0, 18, 1, z0, "wood_d")
    jug, bowl, big = (1.6, 2.4, 2.8, 2.4, 1.6, 1.8), (1.4, 2.4, 3.0), (2.0, 3.2, 3.8, 3.8, 3.2, 2.2, 1.8, 2.4)
    for k, (m, n) in enumerate((("glaze", "glaze_l"), ("clay", "face"), ("glaze", None), ("face", "clay"))):
        x = -14 + k * 9
        _jar(s, x, -6, 12, big, m, n)
        s.box(x + 2, 18, -8, x + 3, 18, -7, m)
        s.box(x + 3, 15, -8, x + 4, 18, -7, m)
    for k, m in enumerate(("clay", "face", "glaze", "clay", "glaze_l")):
        x = -15 + k * 7 + (k > 2)
        if k % 2:
            _jar(s, x, 0, 8, bowl, m)
            for (a, b, d) in disc_cells(2.0):
                s.put(x + a, 10, b, None)
        else:
            _jar(s, x, 0, 8, jug, m, "glaze" if m == "clay" else None)
    for k, m in enumerate(("face", "glaze", "clay", "glaze_l", "face", "clay")):
        x = -16 + k * 6 + (k > 2)
        if k % 3 == 1:
            _jar(s, x, 6, 4, jug[:5], m)
            continue
        _jar(s, x, 6, 4, (1.4, 2.2, 2.8), m)
        for (a, b, d) in disc_cells(1.9):
            s.put(x + a, 6, 6 + b, None)
            s.put(x + a, 5, 6 + b, "clay_d" if m != "clay" else "face")
    s.markers = {"use": (0, 0, 14)}
    return s


def _hide(s, cx, w, tones, spots, salt):
    """One hide laced into a frame of poles that leans back against whatever is behind."""
    def z_at(y):
        return 0 - y * 8 // 19
    for y in range(0, 20):
        for x in (cx - w, cx + w - 1):
            s.box(x, y, z_at(y) - 1, x, y, z_at(y), "bark")
        if y > 0 and z_at(y) != z_at(y - 1):
            for x in (cx - w, cx + w - 1):
                s.put(x, y, z_at(y - 1), "bark")
    for y in (2, 18):
        s.box(cx - w, y, z_at(y) - 1, cx + w - 1, y, z_at(y), "bark_d")
    half = {3: 7, 4: 7, 5: 5, 6: 4, 7: 4, 8: 4, 9: 5, 10: 5, 11: 5, 12: 5, 13: 5, 14: 7, 15: 7, 16: 6, 17: 2}
    for y, h in half.items():
        for x in range(-h, h):
            if y in (3, 4) and abs(x + 0.5) < 3 and not (y == 4 and abs(x + 0.5) < 1):
                continue
            m = tones[0]
            if spots and hash3((x + 9) // 3, y // 3, salt, 9) % 5 < 2:
                m = tones[1]
            elif not spots and abs(x + 0.5) < 1:
                m = tones[1]
            s.put(cx + x, y, z_at(y) + 1, m)
            s.put(cx + x, y, z_at(y), tones[1])
    for y in (5, 9, 12):
        for sg in (-1, 1):
            a, b = (cx - w, cx - half[y] - 1) if sg < 0 else (cx + half[y], cx + w - 1)
            s.box(a, y, z_at(y) + 1, b, y, z_at(y) + 1, "rope")
            s.box(a, y, z_at(y), b, y, z_at(y), "rope")
    for sg in (-1, 1):                                                     # the prop behind
        x = cx - w if sg < 0 else cx + w - 1
        s.box(x, 0, -10, x, 1, 1, "bark_d")
        s.box(x, 0, -10, x, 17, -10, "bark_d")
        s.box(x, 16, -10, x, 17, -7, "bark_d")


def front_hides():
    """The tanner's: two hides laced into leaning frames, one tawny, one dappled brown and white, a scraping knife and a heap of
    trimmed skins before them."""
    s = _new()
    _hide(s, -10, 9, ("hide_l", "tan"), False, 1)
    _hide(s, 9, 9, ("foam", "bay"), True, 2)
    s.box(-19, 0, -10, 17, 1, -9, "bark_d")
    s.box(-19, 0, 0, 17, 0, 2, "bark_d")
    for k, (m, w) in enumerate((("tan", 6), ("leather", 6), ("hide_l", 5), ("bay", 5))):
        s.box(-w - 1, k, 3, w, k, 8 - (k > 1), m)
    s.box(-4, 4, 4, 3, 4, 4, "silver")
    s.box(-6, 4, 4, -5, 5, 4, "wood_d")
    s.box(4, 4, 4, 5, 5, 4, "wood_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_glass():
    """The glass seller's: an open shelf with the light coming through it, bottles, flasks and balls of glass in two rows, green,
    amber, blue, red and clear, the light caught on every shoulder."""
    s = _new()
    for x in (-19, 17):
        s.box(x, 0, -8, x + 1, 19, -7, "wood_d")
        s.box(x, 0, 2, x + 1, 11, 3, "wood_d")
        s.box(x, 0, -10, x + 1, 1, 8, "wood_d")
        s.box(x, 10, -7, x + 1, 11, 2, "wood_d")
    s.box(-19, 18, -8, 18, 19, -7, "wood")
    s.box(-19, 10, -9, 18, 11, -3, "wood_l")
    s.box(-19, 3, -3, 18, 4, 5, "wood_l")
    s.box(-19, 0, 6, 18, 0, 8, "wood_d")
    tones = (("elixir", "elixir_l"), ("amber_g", "gilt_l"), ("blue_g", "drop_l"), ("pane", "foam"), ("red_g", "pink"))
    shapes = ((2.2, 2.8, 2.8, 2.2, 1.2, 1.2, 1.4), (2.0, 2.0, 2.0, 2.0, 1.2, 1.2, 1.5), (1.4, 2.6, 3.2, 3.2, 2.6, 1.2), (1.4, 1.4, 1.4, 1.4, 1.4, 1.2, 1.2))
    for row, (y, z, xs) in enumerate(((12, -6, (-15, -9, -3, 3, 9, 14)), (5, 1, (-15, -8, -2, 5, 11)))):
        for k, x in enumerate(xs):
            m, light = tones[(k * 2 + row) % 5]
            sh = shapes[(k + row) % 4]
            if row == 0:
                sh = sh[:6]
            _jar(s, x, z, y, sh, m)
            w = int(sh[2])
            f = max(q[2] for q in s.cells if q[0] == x - w and q[1] == y + 2 and z - 5 < q[2] < z + 5)
            s.box(x - w, y + 2, f, x - w, y + 3, f, light)
            s.put(x - w + 1, y + 3, f if (x - w + 1, y + 3, f) in s.cells else f, light)
            s.box(x - 1, y + len(sh) - 1, z - 1, x, y + len(sh) - 1, z, "cork" if (k + row) % 3 else light)
    _basket(s, 12, 5, 4.2, 5, 0)                                           # a crate of straw with one ball in it
    s.blob((12.0, 7.0, 5.0), (3.2, 3.2, 3.2), "blue_g")
    s.box(11, 9, 6, 12, 9, 7, "drop_l")
    s.box(-19, 3, -3, 18, 4, 0, "wood_l")
    _few(s, wicker_d="wicker", pink="foam")
    s.markers = {"use": (0, 0, 14)}
    return s


def _crate(s, x0, y0, z0, w, h, d, salt):
    """A slatted crate, hollow, its edges darker."""
    for x in range(x0, x0 + w):
        for y in range(y0, y0 + h):
            for z in range(z0, z0 + d):
                e = (x in (x0, x0 + w - 1)) + (y in (y0, y0 + h - 1)) + (z in (z0, z0 + d - 1))
                if e == 0:
                    continue
                c = (y - y0) // 3
                m = "wood_d" if e > 1 else ("seam" if (y - y0) % 3 == 0 and z == z0 + d - 1 else ("raw_d", "wood_l", "raw")[hash3(c, salt, 0, 4) % 3])
                s.put(x, y, z, m)


def front_crates():
    """The carrier's: crates of three sizes stacked and roped, and a two-wheeled sack barrow standing with its load."""
    s = _new()
    _crate(s, -19, 0, -10, 14, 11, 12, 1)
    _crate(s, -4, 0, -10, 9, 8, 10, 2)
    _crate(s, -16, 11, -9, 10, 8, 9, 3)
    _crate(s, -5, 8, -10, 8, 6, 8, 4)
    s.box(-13, 11, -10, -12, 19, -10, "rope")                              # the rope over the top one
    s.box(-13, 19, -10, -12, 19, 0, "rope")
    s.box(-13, 1, 2, -12, 11, 2, "rope")
    s.box(-13, 11, 0, -12, 19, 0, "rope")
    s.box(-13, 11, 0, -12, 11, 2, "rope")
    for (a, b) in ((0, 0), (1, 1), (-1, 1), (0, 2), (-1, 0), (1, 0), (1, 2), (-1, 2), (0, 1)):
        s.put(-11 + a, 5 + b, 2, "wine_d")
    s.box(-10, 0, 3, 5, 0, 5, "wood_d")                                    # a plank for the barrow
    for x in (8, 15):                                                      # the barrow
        for t in range(0, 19):
            z = 3 - t * 9 // 18
            s.box(x, 1 + t, z - 1, x, 1 + t, z, "wood_d")
        s.box(x, 18, -9, x, 19, -7, "wood_d")
    for y in (5, 10, 15):
        z = 3 - (y - 1) // 2
        s.box(8, y, z - 1, 15, y, z, "wood")
    s.box(6, 1, 2, 17, 2, 7, "iron")
    for x in (6, 16):
        for (a, b, d) in disc_cells(3.0):
            s.box(x, 3 + a, 1 + b, x + 1, 3 + a, 1 + b, "iron_d" if d > 2.1 else "wood_l")
    for y in range(3, 15):
        z = 5 - y // 2
        for x in range(8, 16):
            if y in (3, 14) and x in (8, 15):
                continue
            s.box(x, y, z, x, y, z + (3 if x in (8, 15) or y in (3, 14) else 4), "sack" if hash3(x // 3, y // 3, 0, 4) % 4 else "sack_d")
    s.box(10, 15, -2, 13, 16, 1, "canvas_d")
    s.box(-10, 0, -1, 7, 0, 5, "wood_d")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_hay():
    """The livery yard's: a rick of hay with a fork in it, a rail to tie to and a long trough of water."""
    s = _new()
    for x in range(-19, 3):                                                # the rick
        for z in range(-10, 4):
            for y in range(0, 20):
                a, b = (x + 8.5) / 10.8, (z + 3.5) / 7.6
                r = 1.0 - max(0.0, (y - 9) / 11.0) ** 1.6
                if abs(a) ** 3 + abs(b) ** 3 <= r ** 3 + (hash3(x // 2, y // 2, z // 2, 3) % 3) * 0.04 and z >= -10:
                    s.put(x, y, z, "hay_d" if hash3(x // 3, y, z // 3, 5) % 3 == 0 else ("straw" if hash3(x // 4, y // 2, z // 4, 6) % 4 == 0 else "hay"))
    s.box(-14, 13, 4, -13, 13, 4, None)
    _rod(s, (-4.0, 13.0, 2.0), (4.0, 19.0, 4.0), 0.95, "raw")
    for x in (3, 17):                                                      # the rail
        s.box(x, 0, -9, x + 1, 17, -8, "bark")
    s.box(2, 14, -9, 18, 15, -8, "bark_d")
    s.box(9, 12, -10, 10, 16, -7, "rope")
    s.box(10, 6, -7, 10, 12, -7, "rope")
    s.box(-6, 0, 2, 18, 0, 8, "mud")                                       # the trough
    s.box(3, 0, -10, 18, 0, 2, "mud")
    s.box(-5, 1, 3, 18, 2, 8, "stone_d")
    s.box(-6, 3, 3, 18, 7, 8, "wood")
    s.box(-6, 7, 3, 18, 7, 8, "wood_l")
    s.box(-4, 5, 4, 16, 7, 7, None)
    s.box(-4, 5, 4, 16, 6, 7, "water")
    for x in (-3, 6, 15):
        s.box(x, 3, 8, x + 1, 6, 8, "iron")
    for x in range(-18, -6):
        if hash3(x // 2, 0, 0, 7) % 3:
            s.box(x, 0, 4, x, 0, 4 + hash3(x // 2, 1, 0, 7) % 4, "hay")
    _hollow(s)
    s.markers = {"use": (0, 0, 14)}
    return s


def front_nets():
    """The fisher's: a net hung in two bights over three poles, corks along its edge, and in front of it two baskets full of silver
    fish."""
    s = _new()
    for x in (-19, -1, 17):
        s.box(x, 0, -10, x + 1, 19, -9, "bark" if x != -1 else "bark_d")
        s.box(x, 0, -8, x + 1, 1, 7, "bark_d")
    s.box(-19, 0, -5, 18, 0, -4, "bark_d")
    for x in range(-19, 19):
        t = ((x + 19) % 18) / 18.0
        sag = int(round(3.0 * 4.0 * t * (1.0 - t)))
        top = 18 - sag
        low = 3 + int(round(2.0 * math.sin(x * 0.5)))
        for y in range(low, top + 1):
            z = -8 + (1 if y < 10 else 0) + (1 if y < 5 else 0)
            if (x + 19) % 3 == 0 or (y - low) % 3 == 0 or y >= top - 1:
                s.put(x, y, z, "rope" if y >= top - 1 else "net")
                if y in (9, 4):
                    s.put(x, y, z - 1, "net")
        if (x + 19) % 6 in (3, 4):
            s.box(x, top - 1, -7, x, top + 1, -6, "cork")
            s.box(x, top - 1, -8, x, top + 1, -8, "cork")
    for (cx, cz, r, h) in ((-13, 3, 4.6, 4), (6, 3, 4.6, 4)):
        _basket(s, cx, cz, r, h, 1)
        s.box(cx - 3, 0, cz - 8, cx + 2, 0, cz + 2, "bark_d")
        for k in range(6):                                                 # fish, every which way
            a = k * 1.1 + cx
            x, z = cx + 2.6 * math.cos(a), cz + 2.6 * math.sin(a)
            s.blob((x, h + 2.0 + (k % 3) * 0.7, z), (3.2, 1.3, 1.5) if k % 2 else (1.5, 1.3, 3.2), lambda p, q, w: "scale_d" if q > 0.3 else "silver")
        _rod(s, (cx - 1.0, h + 2.0, cz + 3.0), (cx - 5.0 if cx > 0 else cx + 5.0, h + 5.0, cz + 4.0), 0.95, "silver")
    s.markers = {"use": (0, 0, 14)}
    return s


def front_poor():
    """All that a poor place has to sell: a plank on two old barrels, a few turnips, a cracked bowl, a candle end and one egg on a
    rag, with a lot of plank between them."""
    s = _new()
    for k, cx in enumerate((-12, 11)):
        _turned(s, cx, -2, [(0, 4.6), (5, 5.6), (10, 4.8)], lambda a, y, b, d, r: ("rust" if k == 0 or y == 2 else "bark") if y in (2, 8) and d > r - 1.2 else ("bark", "wood_d", "feather")[hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.4 + 9), k, 0, 5) % 3])
    s.box(8, 3, 2, 9, 6, 3, "dark")                                        # a stave gone
    for x in range(-19, 19):
        for z in range(-6, 3):
            if x == 18 and z > -1 or x == -19 and z < -4:
                continue
            s.box(x, 11, z, x, 12, z, "feather" if hash3(x // 12, 0, (z + 6) // 3, 4) % 3 else "wood_l")
    s.box(-6, 12, -2, 4, 12, -2, "seam")
    for (x, z) in ((-16, -2), (-12, -3), (-8, -1)):                        # turnips
        s.blob((x + 0.0, 14.4, z + 0.0), (1.9, 1.7, 1.9), lambda a, b, c: "turnip_p" if b > 0.2 else "turnip")
        s.box(x, 16, z, x, 17, z, "green_d")
    _jar(s, 0, -2, 13, (1.6, 2.6, 3.2), "clay")
    for (a, b, d) in disc_cells(2.2):
        s.put(a, 15, -2 + b, None)
    s.box(1, 14, 0, 2, 15, 1, None)
    s.box(6, 13, -4, 12, 13, 1, "sack_d")                                  # the rag and the egg
    s.box(7, 11, 3, 11, 12, 3, "sack_d")
    s.box(6, 13, 2, 12, 13, 2, "sack_d")
    s.box(7, 9, 3, 10, 13, 3, "sack_d")
    s.blob((9.0, 14.8, -2.0), (1.4, 1.8, 1.4), "foam")
    s.box(15, 13, -3, 16, 15, -2, "wax")
    s.put(15, 16, -3, "dark")
    s.box(-19, 0, -10, 18, 0, -8, "mud")
    for x in range(-19, 19):
        for z in range(-8, 6):
            if math.hypot((x + 0.5) / 19.0, (z + 1) / 8.0) < 0.95:
                if (x, 0, z) not in s.cells:
                    s.put(x, 0, z, "mud" if hash3(x // 4, 0, z // 4, 3) % 3 else "earth")
    s.markers = {"use": (0, 0, 14)}
    return s


FRONTS = (front_goods, front_bread, front_food, front_herbs, front_cloth, front_smith, front_arms, front_bows, front_barrels, front_pawn, front_coin,
          front_pots, front_hides, front_glass, front_crates, front_hay, front_nets, front_poor)
MODELS = SIGNS + FRONTS


def build():
    return {f.__name__: _one_piece(f()) for f in MODELS}


def _names(fs):
    return [f.__name__ for f in fs]


SHEETS = [("fr_%d" % (i + 1), "Trade fronts %d" % (i + 1), _names(FRONTS[i * 3:i * 3 + 3])) for i in range(6)]
SHEETS += [("fr_signs_%d" % (i + 1), "Trade signs %d" % (i + 1), _names(SIGNS[i * 5:i * 5 + 5])) for i in range(5)]
