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
    "hay": ("#b39c58", "LEAF"), "hay_d": ("#94803f", "LEAF"), "net": ("#6d7466", "CLOTH"), "cork": ("#b08a5a", "WOOD"),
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
MODELS = SIGNS


def build():
    return {f.__name__: _one_piece(f()) for f in MODELS}


def _names(fs):
    return [f.__name__ for f in fs]


SHEETS = [("fr_signs_%d" % (i + 1), "Trade signs %d" % (i + 1), _names(SIGNS[i * 5:i * 5 + 5])) for i in range(5)]
