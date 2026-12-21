"""Beasts: hounds, bear, great cats, boar, mammoth, crocodiles; griffin and great birds; harpies; wyvern and drakes."""
from beast_kit import *                                             # noqa: F401,F403
from monster_kit import biped, biped_clips, face, skirt, std_mats   # noqa: F401

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


# ------------------------------------------------------------------ hounds, from the wolf's page

def hound(sid, doc, size, colors, coats, paint=(), **kw):
    P = dict(ms.wolf, id=sid, doc=doc, colors=dict(ms.wolf["colors"], **colors), coats=coats, paint=ms.wolf["paint"] + list(paint), **kw)
    if size:
        P["size"] = size
    k = beast(P)
    fangs(k, upper=[(.42, -1.15, 5.9, 1.0, .14), (.5, -1.1, 4.4, .6, .12)], lower=[(.36, -1.25, 5.6, .8, .12)])
    claws(k, 3, .5, .14)
    return k


@monster
def carrion_hound():
    k = hound("carrion_hound", "A carrion hound: a lean black and dirty-cream cur that follows armies, hip bones and ribs showing, one ear gone, a muzzle never quite clean.", .94,
              {"coat": "#2f2a28", "deep": "#1a1716", "light": "#8d8069", "points": "#7f735d", "fur": "#26211f", "cream": "#94866c", "eye": "#c9b05a", "inner": "#5a3a34", "stain": "#54201a", "rib": "#181412"},
              {"black": {}, "brindle": {"colors": {"coat": "#4b3a2b", "deep": "#2a2019", "fur": "#392b20"}}, "mangy": {"colors": {"coat": "#5a4c43", "deep": "#3a302a", "light": "#94796a", "fur": "#453a34"}, "paint": [{"color": "inner", "a": .7, "parts": ["torso", "hind_*", "neck"], "spots": {"scale": 1.6, "min": .64, "seed": 4}}]}},
              [{"color": "stain", "a": .8, "parts": ["head", "chin", "fang*"], "space": "part", "z": [3.6, 99], "spots": {"scale": .7, "min": .4, "seed": 5}}] +
              [{"color": "rib", "a": .7, "parts": ["torso"], "z": [z, z + .28], "y": [10.4, 13.4], "ax": [1.2, 9]} for z in (.6, 1.5, 2.4, 3.3)],
              torso=[(-8.2, 12.7, 1.1, 1.3), (-7.0, 12.6, 1.8, 2.0), (-4.0, 12.7, 1.45, 1.5), (-.6, 12.5, 1.55, 1.9), (2.4, 12.1, 2.1, 2.9), (5.2, 12.3, 2.1, 3.1), (7.2, 12.4, 1.6, 2.4), (8.0, 12.4, 1.1, 1.7)], look={"rim": .35, "eye_shine": .6})
    k.block("scruff", "fur", "neck1", [0, 15.4, 7.4], (.5, .9, 2.2), dir=24, taper=.6)
    return beast_clips(k, ("bite", "pounce"), notice="howl")


@monster
def black_dog():
    k = hound("black_dog", "The black dog of the crossroads: calf-high at the shoulder of a man's chest, without a shadow of colour on it, a mane that lies like smoke, eyes like two lamps a long way off.", 1.45,
              {"coat": "#16151a", "deep": "#09090c", "light": "#26252d", "points": "#121116", "fur": "#0f0e13", "cream": "#201f27", "eye": "#ff5a2a", "eye_lit": "#ffd08a", "inner": "#1c1a20", "skin": "#0a0a0c", "tooth": "#c9c2b0"},
              {"coal": {}, "smoke": {"colors": {"coat": "#24242b", "deep": "#111115", "fur": "#1b1b21", "eye": "#ffb23a"}}}, look={"rim": .5, "eye_shine": 1.6})
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "lamp"
    k.mat("lamp", "glow", "eye", grain=0, top=0, under=0, edge=0)
    for i, (y, z, b, h) in enumerate(((14.6, 1.0, "body", 2.6), (15.2, 4.0, "chest", 3.4), (15.6, 6.6, "neck1", 3.4), (16.2, 8.6, "neck2", 2.4))):
        k.tube("smoke%d" % i, "fur", b, [[0, y - .6, z, .9, 1.4], [0, y + h * .5, z - 1.6, .7, 1.0], [0, y + h, z - 3.6, .06, .1]], up=[0, 0, 1])
    return beast_clips(k, ("bite", "pounce"), notice="howl")


@monster
def moor_hound():
    k = hound("moor_hound", "A moor hound: gaunt, mist-grey and rough-coated, longer in the leg than any dog, cold lamps for eyes and peat to its elbows.", 1.25,
              {"coat": "#6d7478", "deep": "#454b50", "light": "#969c9c", "points": "#2c2620", "fur": "#5c6367", "cream": "#8a9090", "eye": "#9fe4ff", "inner": "#4b5054"},
              {"mist": {}, "peat": {"colors": {"coat": "#4e463f", "deep": "#2f2a26", "fur": "#423b35", "light": "#786c60"}}}, look={"rim": .6, "eye_shine": 1.4}, fore=(1.4, 5.2, 12.2), hind=(1.45, -5.4, 13.0), body_y=11.6)
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "lamp"
    k.mat("lamp", "glow", "eye", grain=0, top=0, under=0, edge=0)
    skirt(k, "shag", "fur", "body", 12.8, 7.6, 2.0, 4.2, 2.4, 4.8, 1.0, 1.0, hem=.75, bone2="body", c=1.5)
    return beast_clips(k, ("pounce", "bite"), notice="howl")


@monster
def blight_hound():
    k = hound("blight_hound", "A blight hound: what the blight leaves of a dog. Skin split over ribs that glow violet from inside, no lips, no hair, a spine come through.", 1.12,
              {"coat": "#4a4048", "deep": "#2b242b", "light": "#6e606a", "points": "#241e24", "fur": "#2b242b", "cream": "#7a6870", "eye": "#d59bff", "vein": "#7a3f96", "glowin": "#b46cf0", "tooth": "#cfc6b4", "skin": "#1a151a"},
              {"ash": {}, "raw": {"colors": {"coat": "#6b4247", "deep": "#3f2529", "light": "#8f6064"}}},
              [{"color": "vein", "a": .8, "parts": ["torso", "neck", "fore_*", "hind_*", "head"], "spots": {"scale": 1.7, "max": .10, "min": -1, "kind": "cells", "seed": 4}}],
              torso=[(-8.2, 12.7, 1.1, 1.3), (-7.0, 12.6, 1.8, 2.0), (-4.0, 12.7, 1.4, 1.4), (-.6, 12.5, 1.5, 1.8), (2.4, 12.1, 2.0, 2.8), (5.2, 12.3, 2.1, 3.0), (7.2, 12.4, 1.6, 2.4), (8.0, 12.4, 1.1, 1.7)], look={"rim": .3, "eye_shine": 1.2})
    k.parts = [q for q in k.parts if q["name"] not in ("hackles",)]
    k.mat("glowin", "glow", grain=.15, top=0, under=0, edge=0)
    for i in range(4):
        z = .8 + i * 1.15
        k.tube("ribglow%d_l" % i, "glowin", "chest" if i > 0 else "body", [[1.75 + .1 * i, 13.4, z, .12, .22], [2.12 + .07 * i, 11.8, z + .25, .12, .26], [1.6, 10.2, z + .5, .1, .18]], up=[0, 0, 1])
    ridge(k, "bonespine", "tooth", [(15.0, 6.6, "chest"), (14.7, 2.0, "chest"), (14.2, -2.0, "body"), (14.4, -7.0, "hind")], 11, (.7, 1.3), .28, .6)
    return beast_clips(k, ("bite", "pounce"), notice="roar")


@monster
def hyena_spirit():
    k = hound("hyena_spirit", "A laughing spirit: a hyena made of dusk, sloping down from a great neck to low haunches, spotted with little cold lights, its grin too long.", 1.15,
              {"coat": "#8a7250", "deep": "#4f3f2c", "light": "#b59a70", "points": "#33291f", "fur": "#4a3b2b", "cream": "#b09870", "eye": "#c8fff0", "spot": "#2f251b", "ghost": "#8fe8d8", "inner": "#6b4a3a"},
              {"dusk": {}, "pale": {"colors": {"coat": "#9d9a86", "deep": "#5c5a4c", "light": "#c4c1aa", "fur": "#66634f"}}},
              [{"color": "spot", "a": .85, "mats": ["coat"], "parts": ["torso", "hind_*", "fore_*", "neck"], "spots": {"scale": 1.7, "min": .62, "seed": 6, "kind": "cells"}},
               {"color": "ghost", "a": .9, "mats": ["coat"], "parts": ["torso", "neck"], "spots": {"scale": 1.7, "min": .84, "seed": 6, "kind": "cells"}}],
              fore=(1.5, 5.2, 12.2), hind=(1.5, -5.0, 10.0), body_y=11.0,
              torso=[(-7.8, 10.8, 1.2, 1.5), (-6.6, 10.8, 2.0, 2.3), (-3.8, 11.4, 2.05, 2.4), (-.6, 12.0, 2.1, 2.6), (2.4, 12.6, 2.4, 3.3), (5.2, 13.2, 2.4, 3.5), (7.2, 13.4, 1.9, 2.9), (8.0, 13.4, 1.3, 2.0)], neck=((13.8, 6.0), (15.8, 10.6), [(-.2, 0, 2.6, 3.4), (.35, .1, 2.7, 3.3), (.75, .1, 2.3, 2.8), (1.0, 0, 1.7, 2.0)]),
              head_at=(16.0, 10.4, -12), tail=[(11.8, -7.6, .5, .5), (10.4, -8.6, .8, .8), (8.4, -9.2, .8, .9), (6.6, -9.4, .3, .3)], look={"rim": .6, "eye_shine": 1.3}, bones=[{"name": "hackle0", "parent": "chest", "at": [0, 16.6, 5.0]}, {"name": "hackle1", "parent": "neck1", "at": [0, 17.0, 6.6]}])
    return beast_clips(k, ("bite", "pounce"), notice="howl")


@monster
def giant_rat():
    P = dict(ms.SPECIES["rat"], id="giant_rat", doc="A giant rat: cat-sized, greasy and scarred, yellow teeth, a bald tail as long as itself. Looks: sewer brown, plague-grey with sores, pale.", size=.98,
             colors=dict(ms.SPECIES["rat"]["colors"], coat="#4a3d33", deep="#2a221c", light="#75654f", eye="#b8321f", tooth="#c9a94e", sore="#8a3f36"),
             coats={"brown": {}, "plague": {"colors": {"coat": "#5f5c56", "deep": "#3a3835", "light": "#87817a"}, "paint": [{"color": "sore", "a": .85, "mats": ["coat"], "parts": ["torso", "neck", "head"], "spots": {"scale": 1.2, "min": .72, "seed": 8}}]}, "pale": {"colors": {"coat": "#a89c88", "deep": "#7a6d5a", "light": "#c9bea9"}}},
             look={"rim": .3, "eye_shine": .9})
    k = beast(P)
    hr = P["head"][-1]
    z = hr[0]
    on_head(k, "incisors_l", "tooth", [[.14, hr[1] - hr[3] * .6, z - .15, .13, .1], [.14, hr[1] - hr[3] * .6 - .34, z - .05, .1, .08]])
    return beast_clips(k, ("bite", "pounce"), notice="roar")


# ------------------------------------------------------------------ bear, cats, boar, mammoth

@monster
def cave_bear():
    k = beast({
        "id": "cave_bear", "doc": "A cave bear: a hill of brown fur with a hump at the shoulder, a broad dished face, small close eyes and claws like chisels. Looks: brown, black, old and grizzled with a torn ear and a scar.",
        "limb": "paw", "fore": (3.1, 8.2, 13.6), "hind": (3.0, -8.8, 12.8), "k": 1.45, "c": 2.4, "paw": (1.9, 1.3, 4.6), "body_y": 13.6, "texel": .5,
        "torso": [(-13.0, 13.6, 2.2, 3.2), (-11.0, 14.0, 4.2, 5.2), (-6.0, 14.2, 5.0, 6.0), (0, 14.4, 5.1, 6.1), (5.0, 15.4, 5.0, 6.6), (8.6, 16.4, 4.6, 6.6), (12.0, 15.6, 3.6, 5.2)],
        "neck": ((15.6, 10.0), (17.4, 16.4), [(-.2, 0, 4.3, 5.4), (.4, .1, 4.0, 4.7), (1.0, 0, 3.1, 3.7)]),
        "head_at": (17.4, 15.8, -18), "head": [(-1.4, .2, 2.7, 2.9), (1.2, .1, 3.25, 3.1), (3.4, -.3, 2.7, 2.5), (4.7, -1.0, 1.6, 1.6), (7.4, -1.2, 1.45, 1.4), (8.4, -1.2, 1.1, 1.05)],
        "jaw": [(2.2, -2.9, 1.8, .7), (5.0, -2.75, 1.25, .6), (7.8, -2.65, 1.0, .45)], "nose": 1.2,
        "ear": {"at": [2.1, 2.5, -.2], "dir": 94, "rot": [0, 0, -24], "rings": [(-.4, 0, 1.0, .5), (1.0, 0, 1.1, .45), (1.9, 0, .55, .3)]},
        "eye": ([2.3, .55, 3.6], .4, .34), "shoulder": (2.5, 3.8), "thigh": (2.7, 4.4), "lie_h": 5.6,
        "tail": [(16.0, -12.6, .9, .9), (15.0, -13.8, .9, .9), (13.6, -14.2, .4, .4)], "tail_wag": 3, "belly": .15, "leg_dark": .7, "nod": 4, "muzzle_h": 1.4, "breath_s": 4.6, "run_duty": .3, "flex": 13, "bound_h": 1.0, "mottle": .3,
        "colors": {"coat": "#5a4030", "deep": "#37261c", "light": "#7f6047", "points": "#34241b", "skin": "#17120f", "inner": "#4a342a", "eye": "#1a0f08", "eye_lit": "#c9a070", "muzzle": "#8d7053", "paw": "points", "fur": "#4b3427", "claw": "#8a7c66"},
        "mats": {"fur": {"kind": "hair", "color": "fur"}}, "finish": {"fur": {"grain": .22, "streak": 4}},
        "paint": [{"color": "muzzle", "a": .85, "parts": ["head", "chin"], "space": "part", "z": [4.0, 7.4], "soft": .8}, {"color": "deep", "a": .6, "parts": ["head"], "space": "part", "ax": [1.4, 9], "z": [2.4, 4.6], "y": [-.4, 1.4], "soft": .5}],
        "coats": {"brown": {}, "black": {"colors": {"coat": "#2b2523", "deep": "#171312", "light": "#463c37", "points": "#1a1614", "fur": "#231d1b", "muzzle": "#7a614a"}},
                  "grizzled": {"colors": {"coat": "#6a5544", "deep": "#43342a", "light": "#a08c74", "fur": "#8a7863"}, "paint": [{"color": "scar", "a": 1, "parts": ["head"], "space": "part", "x": [1.2, 1.7], "z": [.4, 4.4], "y": [0, 9]}, {"color": "scar", "a": .9, "parts": ["torso"], "x": [3, 9], "z": [3.0, 3.5], "y": [13, 20]}, {"color": "scar", "a": .9, "parts": ["torso"], "x": [3, 9], "z": [4.4, 4.9], "y": [12, 19]}]}}})
    k.colors["scar"] = "#b08a7a"
    fangs(k, upper=[(.85, -2.0, 7.4, 1.5, .26)], lower=[(.7, -2.3, 7.0, 1.2, .22)])
    claws(k, 4, 2.0, .3)
    # the shag that hangs off neck, belly and haunch
    k.along("hump", "fur", "chest", [(1.5, 0, 20.4, 2.2, 1.0), (6.5, 0, 22.2, 3.0, 1.7), (10.5, 0, 21.0, 2.2, 1.0)], c=.8)
    skirt(k, "ruff", "fur", "neck1", 15.6, 7.6, 3.9, 4.0, 3.6, 4.0, 11.6, 11.2, hem=.6)
    skirt(k, "belly_shag", "fur", "body", 12.0, 5.8, 4.6, 8.6, 4.2, 8.2, -.6, -.6, hem=.75)
    return beast_clips(k, ("swipe", "slam"), rest_curl=1.4)


def great_cat(sid, doc, colors, coats, paint=(), **kw):
    P = {"id": sid, "doc": doc, "limb": "paw", "fore": (1.9, 6.8, 12.4), "hind": (1.8, -7.6, 12.8), "k": .92, "c": 1.4, "paw": (1.35, 1.1, 3.4), "texel": .5,
         "torso": [(-10.6, 13.2, 1.5, 2.0), (-9.2, 13.0, 2.7, 3.2), (-5.4, 13.0, 2.8, 3.1), (-1.0, 12.8, 2.9, 3.4), (3.6, 12.7, 3.1, 4.2), (7.2, 13.2, 2.9, 4.3), (9.6, 13.4, 2.0, 3.0)],
         "neck": ((14.2, 8.2), (17.0, 13.4), [(-.2, 0, 2.9, 3.8), (.4, .1, 2.5, 3.0), (1.0, 0, 2.0, 2.3)]),
         "head_at": (17.4, 13.0, -10), "head": [(-1.4, .1, 1.9, 2.0), (.6, .1, 2.4, 2.35), (2.4, -.2, 2.1, 1.9), (3.4, -.7, 1.45, 1.4), (5.4, -.9, 1.3, 1.25), (6.0, -.9, .95, .9)],
         "jaw": [(1.6, -2.2, 1.35, .55), (3.6, -2.15, 1.05, .5), (5.6, -2.05, .8, .4)], "nose": .7,
         "ear": {"at": [1.5, 1.9, -.1], "dir": 96, "rot": [0, 0, -20], "rings": [(-.3, 0, .8, .4), (.8, 0, .8, .35), (1.5, 0, .35, .2)]},
         "eye": ([1.9, .5, 2.75], .42, .34), "shoulder": (1.7, 3.0), "thigh": (1.85, 3.5), "lie_h": 4.2,
         "tail": [(14.2, -10.2, .6, .6), (12.0, -13.0, .55, .55), (9.0, -15.0, .5, .5), (6.6, -17.0, .5, .5), (6.8, -19.4, .45, .45)], "tail_wag": 7, "belly": .7, "leg_dark": .15, "nod": 2, "muzzle_h": 1.0, "flex": 16, "bound_h": 1.6, "run_duty": .2,
         "colors": dict({"white": "#e0d6c0", "paw": "coat"}, **colors), "coats": coats, "paint": list(paint) + [{"color": "white", "a": .8, "parts": ["chin"]}, {"color": "white", "a": .6, "parts": ["head"], "space": "part", "y": [-3, -.9], "z": [3.2, 9], "soft": .4},
                                                                                                                   {"color": "deep", "a": .8, "parts": ["head"], "space": "part", "ax": [1.2, 9], "z": [2.0, 3.6], "y": [.1, .95]}], "look": {"rim": .35, "eye_shine": .9}}
    P.update(kw)
    k = beast(P)
    fangs(k, upper=[(.75, -1.5, 5.4, 1.35, .22)], lower=[(.6, -1.8, 5.1, .9, .17)])
    claws(k, 4, .8, .17)
    return k


@monster
def lion():
    k = great_cat("lion", "A lion: gold in the gold grass, deep in the chest, a dark mane over neck and brisket. Looks: maned male, lioness, old black-mane.",
                  {"coat": "#a8814c", "deep": "#7a5a33", "light": "#cfb07c", "points": "#8f6c3e", "mane": "#6b4522", "mane_deep": "#3e2715", "eye": "#d59a2c", "eye_lit": "#140d06", "skin": "#3a2620", "inner": "#6b5236"}, {},
                  mats={"mane": {"kind": "hair", "color": "mane"}}, finish={"mane": {"grain": .22, "streak": 4}})
    k.slices("mane0", "mane", "neck1", [(22.4, 0, 8.6, 1.6, 2.2), (20.6, 0, 9.4, 3.4, 3.6), (16.0, 0, 9.6, 4.2, 4.4), (10.0, 0, 9.4, 2.9, 3.2)], c=1.3, two_sided=True)
    k.along("mane1", "mane", "head", [(10.2, 0, 17.0, 2.6, 3.2), (12.4, 0, 17.6, 3.7, 4.2), (14.0, 0, 17.6, 3.3, 3.9)], c=1.4)
    k.fringe("mane0", 14.0, 9.0)
    k.block("tuft", "mane", "tail3", [0, 6.8, -20.0], (.8, .8, 1.2), taper=.4, c=.3)
    k.tint("mane_deep", .7, ["mane*", "tuft"], spots={"scale": .9, "min": .5, "seed": 4, "stretch": [1, .3, 1]})
    k.looks({"maned": {"parts": ["mane0", "mane1"]}, "lioness": {"parts": [], "colors": {"coat": "#b08d5c", "light": "#d8bf90"}}, "blackmane": {"parts": ["mane0", "mane1"], "colors": {"coat": "#94703f", "mane": "#33231a", "mane_deep": "#1b120d"}}})
    return beast_clips(k, ("pounce", "swipe"))


ROSETTE = [{"color": "ring", "a": .9, "mats": ["coat"], "parts": ["torso", "hind_*", "fore_*", "neck"], "spots": {"scale": 2.7, "min": .46, "max": .66, "seed": 6, "kind": "cells"}},
           {"color": "deep", "a": .55, "mats": ["coat"], "parts": ["torso", "hind_*", "neck"], "spots": {"scale": 2.7, "min": .66, "seed": 6, "kind": "cells"}}, {"color": "ring", "a": .9, "mats": ["coat"], "parts": ["head", "tail"], "spots": {"scale": .8, "min": .66, "seed": 9}}]


@monster
def were_jaguar():
    k = great_cat("were_jaguar", "A were-jaguar by night: a jaguar too big and too thoughtful, a temple's jade and gold still at its throat, a man's eyes. Looks: spotted, black.",
                  {"coat": "#a87a3e", "deep": "#6b4822", "light": "#d6b67e", "points": "#8a622f", "ring": "#241a12", "eye": "#7fd46a", "eye_lit": "#0d140a", "skin": "#3a2620", "inner": "#6b5236", "jade": "#3f8a63", "gold": "#b08d3e"},
                  {"spotted": {}, "black": {"colors": {"coat": "#262124", "deep": "#171416", "light": "#3a3336", "ring": "#0d0b0c", "white": "#4a4144"}}}, ROSETTE, size=1.06,
                  mats={"gold": {"kind": "metal", "color": "gold"}, "jade": {"kind": "matte", "color": "jade"}})
    k.along("collar", "gold", "neck1", [(9.6, 0, 14.9, 2.8, 3.3), (10.6, 0, 15.3, 2.7, 3.2)], c=1.2)
    for i in range(5):
        x = (i - 2) * 1.0
        k.block("bead%d" % i, "jade" if i % 2 == 0 else "gold", "neck1", [x, 11.6 + abs(x) * .55, 11.2 - abs(x) * .1], (.42, .75, .3), taper=.7)
    return beast_clips(k, ("pounce", "swipe"))


@monster
def dire_boar():
    P = dict(ms.boar, id="dire_boar", size=1.62, doc="A dire boar: a boar the size of a pony, all shoulder, crest up, sickle tusks and old spear-scars. Looks: black, rust, hoary.",
             colors=dict(ms.boar["colors"], coat="#3c3029", deep="#1f1814", light="#5f4c3c", tusk="#d9cda8", eye="#a8321c", scar="#7d5a4c"), look={"rim": .35, "eye_shine": .8},
             coats={"black": {}, "rust": {"colors": {"coat": "#5a3a26", "light": "#7d583c", "deep": "#2f1e14"}}, "hoary": {"colors": {"coat": "#6b665e", "light": "#938c7f", "deep": "#3b3732"}}},
             paint=ms.boar["paint"] + [{"color": "scar", "a": .85, "parts": ["torso"], "x": [1.5, 9], "z": [z, z + .3], "y": [8.5, 13.0]} for z in (1.2, 2.2, -2.8)])
    k = beast(P)
    k.parts = [q for q in k.parts if not q["name"].startswith("tusk")]
    on_head(k, "tusk0_l", "tusk", [[1.0, -1.2, 6.2, .34, .34], [2.0, -.9, 7.4, .32, .32], [2.4, .8, 8.3, .25, .25], [1.9, 2.4, 8.4, .05, .05]])
    on_head(k, "tusk1_l", "tusk", [[1.05, -.9, 5.2, .24, .24], [1.75, -.4, 5.8, .2, .2], [1.8, .9, 5.9, .05, .05]])
    ridge(k, "bristle", "bristle", [(13.0, 9.6, "neck2"), (14.9, 5.0, "chest"), (13.9, -.5, "body"), (12.6, -6.0, "hind")], 15, (.8, 2.4), .3, .9)
    return beast_clips(k, ("gore", "bite"))


@monster
def mammoth_revenant():
    k = beast({
        "id": "mammoth_revenant", "doc": "A mammoth revenant: what the thawing ground lets go of. A dome of a skull half bare, one side's ribs open to the wind, matted fur to the knee, tusks that cross. Looks: red-brown, frost-white.",
        "fore": (5.0, 15.0, 27.0), "hind": (4.8, -14.0, 25.0), "k": 2.7, "c": 5.0, "body_y": 27.0, "texel": 1.0,
        "torso": [(-20, 27, 4, 6), (-17, 27.6, 8, 9.5), (-9, 28.6, 9.6, 11), (0, 30, 10, 12), (8, 32, 10, 12.6), (15, 33.5, 9, 12), (20, 32, 6, 8.5)],
        "neck": ((34, 17), (38, 25), [(-.3, 0, 8, 10), (.4, 0, 7, 8.6), (1.0, 0, 6, 7.4)]),
        "head_at": (38, 24, -52), "head": [(-6, .5, 5.0, 5.4), (0, .4, 7.0, 7.0), (6, 0, 6.2, 5.6), (11, -.4, 4.4, 3.8), (15, -.6, 3.0, 2.6)],
        "jaw": [(4, -6.0, 3.2, 1.4), (9, -5.0, 2.4, 1.2), (12, -4.2, 1.6, .8)], "nose": .1,
        "ear": {"at": [6.4, 2.0, 0], "dir": 200, "rot": [0, 0, -30], "rings": [(-.5, 0, 2.2, .5), (3, 0, 3.2, .4), (6, 0, 1.4, .3)]},
        "eye": ([5.9, 1.2, 5.4], .8, .7), "shoulder": (4.4, 6.6), "thigh": (4.6, 6.8), "lie_h": 11,
        "tail": [(30, -19.5, 1.2, 1.2), (24, -22, .9, .9), (16, -22.6, 1.1, 1.1)], "tail_wag": 4, "belly": 0, "leg_dark": .5, "nod": 2, "muzzle_h": 4, "breath_s": 6, "run_duty": .34, "flex": 4, "bound_h": .5, "mottle": .3,
        "colors": {"coat": "#54402f", "deep": "#2f231a", "light": "#7a6048", "points": "#3a2c21", "skin": "#2a211b", "inner": "#2f241d", "eye": "#9fe0ff", "hoof": "#6b5f50", "fur": "#5a3d28", "fur_deep": "#33221a", "bone": "#b5aa90", "bone_deep": "#6e6551", "tusk": "#c9bc98", "void": "#120e0c", "frost": "#cfdbe0"},
        "mats": {"fur": {"kind": "hair", "color": "fur"}, "bone": {"kind": "matte", "color": "bone"}, "tusk": {"kind": "matte", "color": "tusk"}, "void": {"kind": "matte", "color": "void"}, "lamp": {"kind": "glow", "color": "eye"}}, "finish": {"fur": {"grain": .24, "streak": 4}},
        "coats": {"russet": {}, "rime": {"colors": {"fur": "#8f958f", "fur_deep": "#5f6662", "coat": "#5f5b55"}, "paint": [{"color": "frost", "a": .8, "mats": ["fur", "bone", "tusk"], "n": [0, 1, 0], "nmin": .1, "spots": {"scale": 1.6, "min": .4, "seed": 4}}]}},
        "paint": [{"color": "bone", "a": 1, "parts": ["head"], "x": [0, 99]}, {"color": "bone_deep", "a": .7, "parts": ["head"], "x": [0, 99], "spots": {"scale": 2.4, "min": .55, "seed": 4}}, {"color": "void", "a": 1, "parts": ["torso"], "x": [4, 99], "z": [-5, 10], "y": [22, 38]}], "look": {"rim": .3, "eye_shine": .8}})
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "lamp"
    for i in range(5):                                    # the open side: ribs over a dark hollow
        z = -5 + i * 3.7
        k.tube("rib%d" % i, "bone", "chest" if z > 4 else "body", [[4.5, 41.4 + z * .15, z, .55, .6], [10.0, 37 + z * .12, z + .4, .5, .7], [11.0, 30 + z * .1, z + 1.2, .45, .62], [8.4, 22.0 + z * .1, z + 2.6, .25, .35]], up=[0, 0, 1])
    k.along("shag_top", "fur", "chest", [(-14, 0, 38, 5, 2), (-4, 0, 41, 6, 2.2), (8, 0, 45, 7, 2.6), (16, 0, 45, 6, 2.6)], c=1.6)
    skirt(k, "shag_side", "fur", "body", 30, 9.5, 9.8, 18.5, 9.0, 18.0, -.5, -.5, hem=.6, c=4.0)
    k.cut("shag_side", x=[2, 99], z=[-7, 13], y=[20, 99])
    skirt(k, "shag_neck", "fur", "neck1", 41, 15, 6.6, 6, 7.4, 6.4, 19, 19, hem=.6, c=3.0)
    k.along("topknot", "fur", "head", [(18, 0, 45, 3.4, 2.0), (22, 0, 47.5, 4.2, 2.6), (26, 0, 45, 3, 2)], c=1.2)
    for i in range(5):
        k.bone("trunk%d" % i, [0, 26 - i * 4.2, 36.2 + .5 * i], "head" if i == 0 else "trunk%d" % (i - 1))
    k.tube("trunk", "coat", None, [[0, 28, 34.6, 2.8, 2.8], [0, 22, 36.8, 2.4, 2.4], [0, 17.6, 37.4, 2.0, 2.0], [0, 13.4, 37.8, 1.7, 1.7], [0, 9.4, 38.4, 1.4, 1.4], [0, 5.2, 39.6, 1.1, 1.2]], bones=["trunk0", "trunk0", "trunk1", "trunk2", "trunk3", "trunk4"], up=[0, 0, 1])
    k.tube("tusk_l", "tusk", "head", [[3.2, 27, 33, 1.5, 1.5], [5.6, 18, 38, 1.5, 1.5], [7.6, 13, 45, 1.3, 1.3], [5.6, 14, 53, 1.0, 1.0], [.8, 20, 57, .12, .12]])
    k.tint("fur_deep", .7, mats=["fur"], spots={"scale": 2.2, "min": .5, "seed": 4, "stretch": [1, .3, 1]})
    beast_clips(k, ("gore", "slam"), rest_curl=0)
    sw = [{"bone": "trunk%d" % i, "ch": "rx", "amp": 5, "at": .1 * i, "k": 2} for i in range(5)] + [{"bone": "trunk%d" % i, "ch": "rz", "amp": 4, "at": .12 * i} for i in range(5)]
    for c in ("stand", "walk", "run", "feed"):
        k.clips[c]["osc"] += sw
    curl = {"trunk%d" % i: [-24, 0, 0] for i in range(5)}
    for c, i in (("notice", 1), ("notice", 2), ("notice", 3), ("rear2", 1), ("rear2", 2), ("strike2", 0)):
        k.clips[c]["keys"][i]["pose"].update(curl)
    k.clips["feed"] = {"cycle_s": 4.0, "pose": {"trunk1": [30, 0, 0], "trunk2": [40, 0, 0], "trunk3": [40, 0, 0], "neck1": [6, 0, 0]}, "osc": sw}
    return k


# ------------------------------------------------------------------ low and scaled

def low_reptile(sid, doc, colors, coats, paint=(), head=None, jaw=None, **kw):
    P = {"id": sid, "doc": doc, "limb": "paw", "fore": (3.3, 8.5, 5.2), "hind": (3.5, -8.5, 5.6), "k": .85, "c": 1.6, "paw": (1.4, .7, 3.0), "body_y": 5.0, "texel": .5,
         "torso": [(-12.5, 5.2, 2.0, 1.9), (-10, 5.2, 3.2, 2.6), (-5, 5.0, 4.0, 3.0), (1, 5.0, 4.2, 3.1), (7, 5.2, 3.8, 2.9), (11, 5.4, 2.9, 2.4)],
         "neck": ((5.5, 10), (5.8, 15), [(-.2, 0, 2.9, 2.3), (.5, 0, 2.6, 2.1), (1.0, 0, 2.5, 1.9)]),
         "head_at": (5.9, 14.6, -2), "head": head or [(-1, .1, 2.4, 1.7), (1.6, .3, 2.7, 1.7), (4.2, 0, 2.1, 1.1), (8, -.2, 1.5, .8), (12.5, -.2, 1.35, .75), (14.2, 0, 1.2, .8)],
         "jaw": jaw or [(.4, -1.5, 2.3, .6), (4, -1.4, 1.9, .5), (9, -1.3, 1.35, .42), (13.6, -1.2, 1.1, .38)], "nose": .8,
         "ear": {"at": [1.7, 1.9, 2.2], "dir": 90, "rot": [0, 0, -10], "rings": [(-.4, 0, .8, .9), (.5, 0, .7, .8), (.9, 0, .4, .5)]},
         "eye": ([1.95, 2.25, 2.6], .5, .34), "shoulder": (1.3, 1.9), "thigh": (1.5, 2.3), "lie_h": 3.1,
         "tail": [(5.4, -12, 2.0, 1.9), (4.9, -18, 1.6, 1.8), (4.0, -24, 1.1, 1.6), (3.1, -30, .7, 1.3), (2.4, -36, .25, .7)], "tail_wag": 5, "belly": .95, "leg_dark": .3, "nod": 1, "muzzle_h": .8, "flex": 5, "bound_h": .3, "run_duty": .34,
         "colors": dict({"paw": "coat"}, **colors), "coats": coats, "paint": list(paint), "look": {"rim": .25, "eye_shine": .7}}
    P.update(kw)
    k = beast(P)
    claws(k, 4, .9, .2)
    k.mat("scute", "matte")
    return k


def lizard_gait(k):
    """Low bodies snake as they go, belly just clear."""
    for c, a in (("walk", 9), ("run", 13)):
        k.clips[c]["osc"] += [{"bone": "chest", "ch": "ry", "amp": a}, {"bone": "hind", "ch": "ry", "amp": -a}, {"bone": "neck1", "ch": "ry", "amp": -a * .7}, {"bones": k.geo["tails"], "ch": "ry", "amp": a, "at": .3}]


def croc(sid, doc, colors, coats, **kw):
    k = low_reptile(sid, doc, colors, coats, [{"color": "deep", "a": .7, "mats": ["coat"], "parts": ["torso", "neck", "tail", "head"], "spots": {"scale": 2.2, "min": .55, "seed": 4, "stretch": [.4, 1, 1]}}, {"color": "scale", "a": .5, "mats": ["coat"], "spots": {"scale": .9, "max": .3, "min": -1, "kind": "cells", "seed": 7}}], **kw)
    H = k.P["head"]
    end = H[-1][0]
    for i in range(7):                                    # teeth along the lip, wherever this snout has it
        z = lerp(2.6, end - 1.0, i / 6)
        a = next(j for j in range(1, len(H)) if H[j][0] >= z)
        w = lerp(H[a - 1][2], H[a][2], (z - H[a - 1][0]) / (H[a][0] - H[a - 1][0])) * .92
        on_head(k, "tooth%d_l" % i, "tooth", [[w, -.5, z, .2, .2], [w * 1.06, -1.5 - .3 * (i % 2), z + .1, .04, .04]])
        if i < 6:
            on_head(k, "ltooth%d_l" % i, "tooth", [[w * .92, -1.2, z + .8, .18, .18], [w, -.2, z + .9, .04, .04]], bone="jaw")
    for side in (0, 1.5):
        nm = "scute" + ("m" if side == 0 else "s")
        for i in range(12):
            z = 10.5 - i * 2.0
            y = 8.0 if z > -9 else 7.6 + (z + 9) * .06
            k.block("%s%d" % (nm, i) + ("_l" if side else ""), "scute", "chest" if z > 3 else ("body" if z > -3.5 else "hind"), [side * 1.1, y - side * .25, z], (.5, .55, .62), rot=[-16, 0, 0], taper=.35)
    ridge(k, "tailfin", "scute", [(7.0, -13, "tail0"), (6.4, -19, "tail1"), (5.4, -25, "tail2"), (4.2, -31, "tail3"), (2.8, -36, "tail3")], 13, (.9, 1.6), .28, .7)
    beast_clips(k, ("bite", "pounce"), rest_curl=.3)
    lizard_gait(k)
    return k


@monster
def crocodile():
    return croc("crocodile", "A crocodile of the slow channels: five metres of patience, plated down the back, teeth outside its lips, a pale belly.",
                {"coat": "#5b6140", "deep": "#363b27", "light": "#b7ae85", "points": "#42472f", "scale": "#2c301f", "scute": "#454a31", "eye": "#c9a83a", "eye_lit": "#0e0e08", "skin": "#33372a", "inner": "#454a31", "tooth": "#d9d0b0"},
                {"river": {}, "old": {"colors": {"coat": "#4c4d3e", "scute": "#3a3b30", "deep": "#2b2c22"}}}, size=1.15)


@monster
def swamp_croc():
    return croc("swamp_croc", "A swamp crocodile: broad-snouted, mud-black, weed growing along its plates.",
                {"coat": "#3f3a2e", "deep": "#24211a", "light": "#8d8263", "points": "#2c281f", "scale": "#191711", "scute": "#4f5a30", "eye": "#d9782c", "eye_lit": "#0e0a06", "skin": "#24211a", "inner": "#2c281f", "tooth": "#c9bd92"},
                {"mud": {}, "weed": {"colors": {"coat": "#4b4f33", "scute": "#5d6c34"}}}, size=1.3, head=[(-1, .1, 2.6, 1.8), (1.6, .3, 3.0, 1.8), (4.2, 0, 2.6, 1.2), (8, -.2, 2.3, .9), (11, -.2, 2.1, .85), (12.4, 0, 1.7, .8)], jaw=[(.4, -1.5, 2.5, .6), (4, -1.4, 2.3, .5), (8, -1.3, 2.0, .45), (12.0, -1.2, 1.6, .4)])


@monster
def basilisk():
    k = low_reptile("basilisk", "A basilisk: a slab of a lizard the colour of the cave, six-horned, a crest like a cock's comb gone to stone, and pale eyes nobody has described twice. Looks: slate, sandstone.",
                    {"coat": "#6a6f66", "deep": "#3f433d", "light": "#a19f86", "points": "#4b4f48", "scale": "#363a35", "scute": "#8a8a7c", "eye": "#f2e27a", "eye_lit": "#2a2408", "skin": "#33362f", "inner": "#8a4a3a", "comb": "#8a3f33", "comb_deep": "#542720", "stone": "#9b988a"},
                    {"slate": {}, "sandstone": {"colors": {"coat": "#94785a", "deep": "#5f4a36", "light": "#c9b48c", "scute": "#b39d7c", "scale": "#4f3d2d"}}},
                    [{"color": "scale", "a": .6, "mats": ["coat"], "spots": {"scale": 1.1, "max": .28, "min": -1, "kind": "cells", "seed": 7}}, {"color": "stone", "a": .8, "mats": ["coat"], "n": [0, 1, 0], "nmin": .2, "spots": {"scale": 2.4, "min": .55, "seed": 3}}],
                    head=[(-1.4, .3, 2.5, 2.2), (1.4, .4, 3.0, 2.4), (4.0, 0, 2.5, 1.8), (6.6, -.5, 1.7, 1.2), (8.2, -.5, 1.3, 1.0)], jaw=[(.2, -2.0, 2.4, .8), (3.6, -2.0, 2.1, .7), (7.8, -1.8, 1.3, .5)], fore=(3.5, 8.0, 6.6), hind=(3.7, -8.5, 6.8), body_y=6.6, lie_h=3.6, size=1.1,
                    torso=[(-12.5, 6.6, 2.2, 2.2), (-10, 6.6, 3.6, 3.2), (-5, 6.6, 4.5, 3.8), (1, 6.6, 4.7, 3.9), (7, 6.8, 4.2, 3.6), (11, 7.0, 3.1, 2.8)], neck=((7.2, 10), (8.6, 15), [(-.2, 0, 3.2, 2.8), (.5, 0, 2.8, 2.5), (1.0, 0, 2.6, 2.3)]), head_at=(8.8, 14.6, -8),
                    tail=[(6.8, -12, 2.2, 2.1), (6.0, -18, 1.8, 1.8), (4.8, -24, 1.4, 1.4), (3.4, -30, 1.0, 1.0), (2.6, -35, 1.3, 1.1)], eye=([2.35, .9, 3.2], .75, .62), glint=.1)
    k.mat("lamp", "glow", "eye", grain=0, top=0, under=0, edge=0)
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "lamp"
    k.tint("eye_lit", 1, ["eye_*"], space="part", z=[-.12, .16])
    for i, (x, y, z, n) in enumerate(((2.3, 1.6, .2, 3.2), (2.7, .2, -.4, 2.6), (2.4, -1.0, -.6, 2.0))):
        on_head(k, "horn%d_l" % i, "horn", [[x, y, z, .55, .55], [x + n * .55, y + n * .25, z - n * .5, .4, .4], [x + n * .75, y + n * .55, z - n * 1.1, .06, .06]])
    k.mat("comb", "matte")
    for i in range(5):
        on_head(k, "comb%d" % i, "comb", [[0, 2.2, 3.6 - i * 1.3, .28, .8], [0, 4.0 + 1.0 * math.sin(i * .8), 3.2 - i * 1.35, .22, .6], [0, 5.0 + 1.5 * math.sin(i * .8), 2.6 - i * 1.4, .08, .15]], mirror=False, up=[0, 0, 1])
    k.tint("comb_deep", .7, ["comb*"], spots={"scale": .7, "min": .5, "seed": 4})
    ridge(k, "plate", "scute", [(10.2, 9, "chest"), (10.8, 2, "body"), (10.2, -6, "hind"), (8.6, -13, "tail0"), (6.4, -21, "tail1"), (4.6, -29, "tail3")], 14, (1.0, 2.6), .5, .5)
    for i, a in enumerate((-40, 0, 40)):
        k.tube("tailspike%d" % i, "horn", "tail3", [[math.sin(math.radians(a)) * .8, 3.2, -34.5, .45, .45], [math.sin(math.radians(a)) * 3.0, 4.6 + (1.2 if a == 0 else 0), -36.4, .06, .06]])
    beast_clips(k, ("bite", "breath"), rest_curl=.8)       # the second is the look
    lizard_gait(k)
    return k


# ------------------------------------------------------------------ wings

def beaked(P, k_, big=1.0):
    """An eagle's head for a quad page."""
    P.update({"head": [(-1.6, .1, 1.5, 1.6), (.2, .3, 2.0, 2.0), (2.0, .2, 1.7, 1.75), (3.0, 0, 1.15, 1.35), (3.4, 0, .9, 1.1)], "jaw": [(1.2, -1.5, 1.0, .35), (3.4, -1.35, .7, .3), (5.0, -1.3, .35, .2)], "nose": 0,
              "ear": {"at": [1.2, 1.6, -.6], "dir": 128, "rot": [0, 0, -18], "rings": [(-.3, 0, .5, .3), (1.4, 0, .6, .22), (3.0, 0, .08, .06)]}, "eye": ([1.72, .7, 1.7], .42, .36)})
    return P


def beak(k, s=1.0):
    k.mat("beak", "matte")
    on_head(k, "beak", "beak", [[0, .3 * s, 2.8 * s, 1.0 * s, 1.0 * s], [0, .5 * s, 4.4 * s, .75 * s, .85 * s], [0, .1 * s, 5.9 * s, .5 * s, .6 * s], [0, -1.0 * s, 6.7 * s, .22 * s, .22 * s], [0, -1.9 * s, 6.7 * s, .05, .05]], mirror=False)
    on_head(k, "browridge_l", "covert", [[1.0 * s, 1.5 * s, .2 * s, .5 * s, .22 * s], [1.6 * s, 1.35 * s, 2.0 * s, .4 * s, .2 * s], [1.3 * s, 1.0 * s, 3.1 * s, .2 * s, .12 * s]])


@monster
def griffin():
    k = beast(beaked({
        "id": "griffin", "doc": "A griffin: a white eagle's head and forehand on a tawny lion, wings that shade a cart, talons before and paws behind. Looks: white-headed, golden, storm-dark.",
        "limb": "paw", "fore": (2.1, 6.8, 13.4), "hind": (2.0, -7.6, 13.4), "k": .95, "c": 1.4, "paw": (1.4, 1.1, 3.4), "texel": .5, "size": 1.12,
        "torso": [(-10.6, 13.8, 1.6, 2.1), (-9.2, 13.6, 2.8, 3.4), (-5.4, 13.6, 2.9, 3.3), (-1.0, 13.6, 3.0, 3.7), (3.6, 13.8, 3.4, 4.6), (7.2, 14.4, 3.2, 4.7), (9.6, 14.8, 2.3, 3.4)],
        "neck": ((15.8, 8.0), (22.6, 12.0), [(-.2, 0, 3.2, 4.0), (.35, .1, 2.8, 3.2), (.75, .1, 2.2, 2.4), (1.0, 0, 1.8, 1.9)]), "head_at": (23.4, 11.8, -8), "shoulder": (1.8, 3.1), "thigh": (2.0, 3.7), "lie_h": 4.4,
        "tail": [(14.6, -10.2, .6, .6), (12.4, -13.0, .55, .55), (9.4, -15.0, .5, .5), (7.0, -17.0, .5, .5), (7.4, -19.6, .45, .45)], "tail_wag": 7, "belly": .3, "leg_dark": 0, "nod": 3, "muzzle_h": 1.6, "flex": 13, "bound_h": 1.6, "run_duty": .22, "mottle": .2,
        "colors": {"coat": "#a07a48", "deep": "#6f5030", "light": "#c9a976", "points": "#c9962e", "paw": "coat", "skin": "#3a2f22", "inner": "#b8ac94", "eye": "#e0962a", "eye_lit": "#120c06", "down": "#dcd6c6", "down_deep": "#a59c88", "feather": "#7d5e3c", "feather_deep": "#4a3622", "covert": "#c2b79c", "beak": "#c08f2f", "claw": "#231c16", "mane": "#6b4a28", "shank": "#c39a3a"},
        "paint": [{"color": "down", "a": 1, "parts": ["neck", "head", "ear_*"]}, {"color": "down", "a": 1, "parts": ["torso"], "z": [4.2, 99], "soft": 2.4}, {"color": "down_deep", "a": .7, "parts": ["neck", "head", "torso"], "z": [3.6, 99], "spots": {"scale": 1.0, "max": .24, "min": -1, "kind": "cells", "seed": 3}},
                  {"color": "shank", "a": 1, "parts": ["fore_*", "forepaw_*"], "y": [-1, 7.4]}, {"color": "deep", "a": .5, "parts": ["fore_*"], "y": [-1, 7.4], "spots": {"scale": .6, "max": .3, "min": -1, "kind": "cells", "seed": 3}}],
        "coats": {"white": {}, "golden": {"colors": {"down": "#c19a55", "down_deep": "#8a6a34", "covert": "#b38b4a", "feather": "#6b4a28"}}, "storm": {"colors": {"coat": "#5b5a5e", "deep": "#38373b", "light": "#86858a", "down": "#8f969c", "down_deep": "#5f666c", "feather": "#3b3f46", "feather_deep": "#22252a", "covert": "#6f757c"}}},
        "look": {"rim": .3, "eye_shine": .8}}, None))
    for n in ("covert", "feather"):
        k.mat(n, "coat")
    k.mat("mane", "hair")
    beak(k)
    claws(k, 3, 1.7, .3, ("fore",))
    claws(k, 4, .7, .16, ("hind",))
    k.block("tuft", "mane", "tail3", [0, 7.4, -20.2], (.8, .8, 1.3), taper=.4, c=.3)
    wings(k, [2.3, 18.0, 5.2], 9.5, 10.5, [20, 21, 18, 13], [2.6, 15.0, -5.0], "feather", bone_mat="covert", thick=.75)
    return beast_clips(k, ("bite", "stoop"), fly=True)


def bird(sid, doc, colors, coats, s=1.0, page=None, **kw):
    """A great bird of prey standing on its two legs, body carried level."""
    P = beaked({"id": sid, "doc": doc, "limb": "paw", "fore": (1.6, 5.0, 11.0), "hind": (1.9, -.6, 11.4), "k": .7, "c": 1.5, "paw": (1.5, .7, 4.2), "texel": .5, "body_y": 13.0,
                "torso": [(-8.6, 13.0, 1.0, 1.0), (-6.6, 13.2, 2.2, 2.1), (-3.0, 13.6, 3.2, 3.2), (1.0, 14.2, 3.6, 3.9), (4.6, 15.0, 3.3, 3.9), (7.0, 15.8, 2.4, 3.0)], "neck": ((16.6, 5.6), (21.8, 9.4), [(-.2, 0, 2.7, 3.2), (.4, .1, 2.2, 2.5), (1.0, 0, 1.75, 1.85)]),
                "head_at": (22.6, 9.2, -6), "shoulder": (1.4, 2.2), "thigh": (1.7, 2.9), "lie_h": 4.4, "tail": [(13.4, -8.0, 1.0, .4), (12.6, -11.0, 1.2, .35), (11.8, -15.0, .6, .2)], "tail_wag": 2, "belly": .4, "leg_dark": 0, "nod": 4, "muzzle_h": 1.6, "mottle": .2,
                "colors": dict({"points": "#b98f36", "paw": "shank", "shank": "#b98f36", "inner": "#5a4a38", "skin": "#3a2f22", "claw": "#1e1915", "beak": "#c08f2f", "eye": "#e8a32c", "eye_lit": "#120c06"}, **colors), "coats": coats,
                "paint": [{"color": "shank", "a": 1, "parts": ["hind_*", "hindpaw_*"], "y": [-1, 5.4]}, {"color": "deep", "a": .5, "parts": ["hind_*"], "y": [-1, 5.4], "spots": {"scale": .6, "max": .3, "min": -1, "kind": "cells", "seed": 3}},
                          {"color": "deep", "a": .6, "mats": ["coat"], "parts": ["torso", "neck", "hind_*"], "y": [5.4, 99], "spots": {"scale": 1.3, "max": .24, "min": -1, "kind": "cells", "seed": 5}}], "look": {"rim": .3, "eye_shine": .8}}, None)
    P.update(page or {})
    P.update(kw)
    k = beast(P, two=True)
    for n in ("covert", "feather"):
        k.mat(n, "coat")
    claws(k, 3, 2.0, .34, ("hind",))
    for q in k.legs:                                      # the hallux, behind
        x, _, z = q["joints"][-1]
        k.tube("hallux_l", "claw", "hind_l3", [[x, .7, z - 1.2, .4, .4], [x, .8, z - 2.4, .3, .3], [x, .1, z - 3.4, .05, .05]])
    n = 5
    for i in range(n):                                    # a fan of tail feathers
        a = math.radians(-26 + 52 * i / (n - 1))
        k.tube("tailf%d" % i, "feather", "tail0", [[math.sin(a) * 1.0, 13.2 - .05 * abs(i - 2), -7.6, .8, .08], [math.sin(a) * 5.0, 12.0 - .05 * abs(i - 2), -7.6 - math.cos(a) * 6.5, 1.25, .08], [math.sin(a) * 8.4, 11.0 - .05 * abs(i - 2), -7.6 - math.cos(a) * 11.0, .7, .06]], up=[0, 1, 0])
    k.tint("feather_deep", .7, ["tailf*"], spots={"scale": 1.4, "min": .55, "seed": 4, "stretch": [.3, 1, 1]})
    return k


@monster
def roc():
    k = bird("roc", "A roc: an eagle grown past sense, brown as a ploughed hill, its shadow the first thing you know of it. Looks: brown, white-ruffed.",
             {"coat": "#6b5138", "deep": "#3f2f20", "light": "#a08662", "feather": "#4f3a26", "feather_deep": "#2c2016", "covert": "#7d6144"}, {"brown": {}, "ruffed": {"paint": [{"color": "ruff", "a": 1, "parts": ["neck", "head"]}], "colors": {"ruff": "#d8d0bc"}}}, size=4.2, texel=.75)
    beak(k)
    wings(k, [2.7, 17.6, 3.6], 9.5, 11.0, [22, 23, 19, 13], [2.6, 14.6, -5.0], "feather", bone_mat="covert", thick=.8)
    return beast_clips(k, ("bite", "stoop"), fly=True, rest_curl=.5)


@monster
def thunderbird():
    k = bird("thunderbird", "The thunderbird: storm-blue and white-barred, a split crest that stands up when it is angry and pale fire along the edge of every wing-feather.",
             {"coat": "#3c4a63", "deep": "#232c3e", "light": "#aebccb", "feather": "#2c3a55", "feather_deep": "#161e2f", "covert": "#5f7391", "spark": "#bfe6ff", "shank": "#8f8a70", "points": "#8f8a70", "beak": "#d0a63c", "eye": "#c9f0ff"}, {"storm": {}, "dusk": {"colors": {"coat": "#4c3a58", "deep": "#2d2236", "feather": "#392a47", "feather_deep": "#1f1628", "covert": "#7a5f8a", "spark": "#ffd9a0"}}}, size=2.5, texel=.5,
             page=None)
    beak(k)
    k.mat("spark", "glow", grain=.1, top=0, under=0, edge=0)
    for i, (x, z) in enumerate(((.5, -.4), (.9, -1.2))):
        on_head(k, "crest%d_l" % i, "feather", [[x, 1.8, z, .4, .12], [x * 1.8, 4.2 - i, z - 2.2, .45, .1], [x * 3.0, 6.2 - i * 1.6, z - 4.6, .05, .05]])
    wings(k, [2.7, 17.6, 3.6], 9.5, 11.0, [22, 23, 19, 13], [2.6, 14.6, -5.0], "feather", bone_mat="covert", thick=.8)
    for q in [q for q in k.parts if q["name"].startswith("prim")]:      # the last hand of each quill burns
        t = q["tube"]
        k.tube(q["name"].replace("prim", "quill"), "spark", q["bone"], [[t[1][0], t[1][1] + .1, t[1][2], .12, .05], [t[2][0], t[2][1] + .1, t[2][2], .12, .05], [t[3][0], t[3][1] + .1, t[3][2], .05, .05]])
    k.tint("light", .85, ["cov*", "torso"], spots={"scale": 1.5, "min": .72, "seed": 9, "stretch": [.3, 1, 1]})
    return beast_clips(k, ("breath", "stoop"), fly=True, rest_curl=.5)


def birdwoman(sid, doc, colors, coats, H=25.0, kind="harpy", **o):
    """A woman to the ribs, a bird below them, wings where her arms would be."""
    k = Kit(sid, doc, .25)
    biped(k, **dict(dict(H=H, hip=.46, sh=2.9, shy=.755, fore=(1.2, 2.6), chest=(2.35, 1.65), waist=(1.7, 1.3), hips=(2.3, 1.9), head=(1.6, 1.95, 1.75), arm=.32, thick=.85, beast_legs=True, foot=(1.0, 2.6, .5), toes=3, toe_claw=1.5, trouser="down", foot_mat="shank", leg_r=(1.7, 1.0, .72, .5), round=.45), **o))
    k.parts = [q for q in k.parts if not q["name"].startswith(("arm_", "palm", "finger", "thumb", "claw"))]
    std_mats(k, **colors)
    for m, kd in (("down", "coat"), ("feather", "coat"), ("covert", "coat"), ("shank", "matte"), ("hair", "hair")):
        k.mat(m, kd)
    k.colors["claw"] = colors.get("claw", "#1e1915")
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    # feathers climb the hips and breast and make a ruff
    k.slices("breast", "down", "chest", [(g["sy"] + .5, 0, g["fs"] * .9, 2.3, 1.7, {"bone": "chest"}), (g["chest_y"] + .6, 0, g["fs"] * .7 + .2, 2.7, 2.1, {"bone": "chest"}), (g["waist_y"], 0, .3, 2.1, 1.75, {"bone": "spine"}), (g["hip"], 0, .1, 2.6, 2.2, {"bone": "body"}), (g["hip"] - 2.4, 0, -.2, 2.2, 2.0, {"bone": "body"})], c=.9, two_sided=True, caps=[False, False])
    k.fringe("breast", g["hip"] - .6, g["hip"] - 2.6)
    skirt(k, "collar", "down", "chest", g["neck_y"] + .9, g["sy"] - 1.6, 1.3, 1.25, 3.3, 2.3, g["fs"] + .1, g["fs"] * .8, hem=.55)
    k.bone("tail0", [0, g["hip"] + .4, -1.6], "body")
    for i in range(5):
        a = math.radians(-24 + 48 * i / 4)
        k.tube("tailf%d" % i, "feather", "tail0", [[math.sin(a) * .7, g["hip"] + .3 - .06 * abs(i - 2), -1.4, .5, .07], [math.sin(a) * 3.0, g["hip"] - 1.6 - .06 * abs(i - 2), -1.4 - math.cos(a) * 4.4, .85, .06], [math.sin(a) * 5.2, g["hip"] - 3.6 - .06 * abs(i - 2), -1.4 - math.cos(a) * 7.6, .4, .05]], up=[0, 1, 0])
    k.tint("down_deep", .7, ["breast", "collar", "leg_*"], spots={"scale": .8, "max": .26, "min": -1, "kind": "cells", "seed": 3})
    k.tint("feather_deep", .7, ["tailf*"], spots={"scale": 1.0, "min": .55, "seed": 4, "stretch": [.3, 1, 1]})
    return k


def bird_clips(k, attacks, hold, **kw):
    """The two-legged clips, with wings for arms."""
    biped_clips(k, "sneak", {"head": [0, 0, 0]}, attacks, **kw)
    arm = ("upper_arm_", "lower_arm_", "hand_")
    fold, show, up, down, flat = [k.wing[n] for n in ("fold", "show", "up", "down", "flat")]
    by = {"notice": [fold, show, show, show, fold], "rear": [fold, up, up], "strike": [up, down, down, fold], "rear2": [fold, show, show], "strike2": [show, up, up, fold], "hurt": [fold, show, fold], "dead": [fold, show, flat, flat]}
    for n, c in k.clips.items():
        for i, q in enumerate(c["keys"] if "keys" in c else [c]):
            q["pose"] = {b: v for b, v in q.get("pose", {}).items() if not b.startswith(arm)}
            q["pose"].update(by[n][i] if n in by else fold)
        if "osc" in c:
            c["osc"] = [o for o in c["osc"] if not str(o.get("bone", "")).startswith(arm)]
    k.bones = [b for b in k.bones if not b["name"].startswith(arm)]
    k.life["points"].pop("weapon_l"), k.life["points"].pop("weapon_r")
    o = []
    for n, v, at in (("wing0", 36, 0), ("wing1", 10, .12), ("wing2a", 9, .22), ("wing2b", 9, .22), ("wing2c", 9, .22), ("wing2d", 9, .22)):
        o += [{"bone": n + "_l", "ch": "rz", "amp": v, "at": at}, {"bone": n + "_r", "ch": "rz", "amp": -v, "at": at}]
    k.clips["fly"] = {"cycle_s": .62, "attach": 1, "pose": mix({"body": [34, 0, 0], "chest": [8, 0, 0], "head": [-34, 0, 0], "tail0": [-10, 0, 0]}, flat), "osc": o + [{"bone": "body", "ch": "y", "amp": -1.3, "at": .2}], "feet": {"leg_l": [.2, 2.4, -2.6], "leg_r": [-.2, 2.0, -3.0]}}
    return k


@monster
def harpy():
    k = birdwoman("harpy", "A harpy: a lean, filthy woman to the ribs and a kite below them, hooked nose, wild hair full of stolen spoons, wings for arms. Looks: brown, carrion-black, grey hag.",
                  dict(skin="#96755c", deep="#5f4636", light="#b8967a", inner="#9a5a48", down="#6b4f36", down_deep="#3f2d1e", feather="#4f3826", feather_deep="#2b1e14", covert="#7a5d40", shank="#a5823c", hair="#33261c", hair_deep="#1b130d", eye="#e6b52c", tooth="#c4b58a", spoon="#b5b4ac"), {})
    face(k, crown=.80, nose="hook", nose_size=(1.35, 1.0), ear="long", ear_len=.5, ear_up=.35, eye=(.44, .06, .19, .13), jaw=(.76, .40, .98), brow=(.86, .22, .16), tusks=[(.5, .4, .1, False)], cheek=.96)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    for i, (x, y, z, n) in enumerate(((0, 1.0, -.2, 4.2), (1.0, .8, -.4, 3.6), (1.5, .3, -.7, 4.0), (1.4, -.4, -.9, 4.4), (.5, .6, -1.3, 5.0))):
        k.tube("lock%d" % i + ("_l" if x else ""), "hair", "head", [[x, hy + hh * y * .8, hz + z, .75, .5], [x * 1.7, hy + hh * y * .8 + n * .22, hz + z - n * .45, .6, .35], [x * 2.1, hy + hh * y * .8 - n * .1, hz + z - n * .95, .06, .06]])
    k.slices("scalp", "hair", "head", [(hy + hh * .98, 0, hz - .3, hw * .66, hd * .64), (hy + hh * .5, 0, hz - .25, hw * 1.05, hd * .92), (hy - hh * .4, 0, hz - .7, hw * 1.02, hd * .62)], c=.5)
    k.mat("spoon", "metal")
    k.tube("spoon", "spoon", "head", [[1.3, hy + hh * .5, hz - .8, .1, .08], [2.4, hy + hh * 1.5, hz - 1.2, .1, .08], [2.7, hy + hh * 1.8, hz - 1.3, .34, .1], [2.9, hy + hh * 2.1, hz - 1.4, .2, .08]])
    k.tint("hair_deep", .7, ["lock*", "scalp"], spots={"scale": .5, "min": .5, "seed": 3})
    k.tint("deep", .5, ["skull", "jaw", "neck", "torso"], spots={"scale": .8, "min": .56, "seed": 6})
    wings(k, [2.5, g["sy"] - .1, g["fs"]], 7.2, 8.0, [14, 15, 13, 9.5], [2.0, g["hip"] + 1, -1.0], "feather", bone_mat="covert", thick=.6, fold=(128, -14, 158))
    k.coats = {"brown": {}, "carrion": {"colors": {"down": "#2b282a", "down_deep": "#151315", "feather": "#1f1c1f", "feather_deep": "#0e0c0e", "covert": "#3a3639", "skin": "#8a7a70", "deep": "#54463f", "hair": "#5c5650", "hair_deep": "#35312d"}}, "grey": {"colors": {"down": "#7a7872", "down_deep": "#4c4b47", "feather": "#5c5a55", "feather_deep": "#35332f", "covert": "#98958c", "hair": "#b5b0a4", "hair_deep": "#7d786c"}}}
    bird_clips(k, ("claw", "bite"), None, rest="crouch", feed="gnaw", roar=34, look=16)
    k.look = {"rim": .3, "eye_shine": .7}
    return k


@monster
def siren():
    k = birdwoman("siren", "A siren: a pale, grave woman's face and long wet hair above a gull's white breast and wings. Lovely until the eyes, which do not blink, and the talons, which hold. Looks: white, storm-petrel, gold.",
                  dict(skin="#c4a48c", deep="#94745f", light="#ddc2aa", inner="#a86a5c", down="#d5d2c6", down_deep="#9c998c", feather="#a8a89e", feather_deep="#66665e", covert="#dedbd0", shank="#8d8468", hair="#5b3a26", hair_deep="#33200f", eye="#5fc3c9", tooth="#ddd6c2", shell="#d9b7a4", pearl="#e8e4da"), {}, H=26.5, fore=(.5, 1.1), sh=2.7)
    face(k, crown=.94, nose="small", nose_size=(1.0, .9), ear="none", eye=(.42, .02, .17, .11), jaw=(.66, .36, .90), brow=(.72, .10, .03), teeth=False, cheek=.96)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("scalp", "hair", "head", [(hy + hh * 1.04, 0, hz - .25, hw * .68, hd * .68), (hy + hh * .62, 0, hz - .15, hw * 1.08, hd * 1.0), (hy - hh * .2, 0, hz - .55, hw * 1.12, hd * .82), (hy - hh * 2.2, 0, hz - 1.5, hw * 1.25, hd * .55), (hy - hh * 4.0, 0, hz - 2.1, hw * .8, hd * .3)], c=.55, two_sided=True)
    k.cut("scalp", z=[hz + hd * .30, 99], y=[0, hy + hh * .62])
    k.fringe("scalp", hy - hh * 2.8, hy - hh * 4.1)
    k.tube("tress_l", "hair", "head", [[hw * .95, hy + hh * .3, hz + .5, .35, .3], [hw * 1.25, hy - hh * .8, hz + .8, .42, .34], [hw * 1.1, hy - hh * 2.2, hz + 1.1, .36, .3], [hw * .9, hy - hh * 3.6, hz + 1.2, .06, .06]])
    for i in range(5):
        a = (i - 2) * .55
        k.block("pearl%d" % i, "pearl", "head", [math.sin(a) * hw * 1.05, hy + hh * .66, hz - .15 + math.cos(a) * hd * 1.05], (.17, .17, .17), c=.06)
    k.mat("pearl", "matte")
    k.tint("inner", .8, ["jaw"], y=[g["mouth"][0] - .35, 99], z=[g["mouth"][1] - .6, 99], ax=[0, .6])
    k.tint("hair_deep", .65, ["scalp", "tress_*"], spots={"scale": .5, "min": .5, "seed": 3, "stretch": [1, .2, 1]})
    wings(k, [2.4, g["sy"] - .1, g["fs"]], 7.4, 8.4, [15, 16, 14, 10], [2.0, g["hip"] + 1, -1.0], "feather", bone_mat="covert", thick=.55, fold=(128, -14, 158))
    k.coats = {"white": {}, "petrel": {"colors": {"down": "#5a626b", "down_deep": "#3a4048", "feather": "#3c434c", "feather_deep": "#22272e", "covert": "#7c858e", "hair": "#1f1c22", "hair_deep": "#0f0d11"}}, "gold": {"colors": {"hair": "#b98d45", "hair_deep": "#7d5b27", "down": "#e0d4b4", "down_deep": "#b09f74", "covert": "#e6dcc0"}}}
    bird_clips(k, ("cast", "claw"), None, rest="crouch", feed="still", roar=26, look=10)
    k.look = {"rim": .4, "eye_shine": .8}
    return k


# ------------------------------------------------------------------ dragons

DRAKE = {"limb": "paw", "fore": (3.2, 10.5, 16.0), "hind": (3.4, -10.5, 17.0), "k": 1.35, "c": 2.2, "paw": (2.0, 1.4, 5.0), "texel": .75, "body_y": 17.0,
         "torso": [(-16.0, 18.4, 2.2, 2.6), (-13.5, 18.2, 3.8, 4.4), (-8.0, 18.0, 4.4, 4.9), (-1.5, 17.8, 4.8, 5.4), (5.0, 17.8, 5.0, 6.2), (10.5, 18.8, 4.4, 5.9), (13.6, 19.6, 3.2, 4.4)],
         "neck": ((21.0, 11.5), (33.0, 20.5), [(-.12, 0, 3.7, 4.6), (.25, .1, 2.9, 3.4), (.6, .1, 2.3, 2.6), (1.0, 0, 2.0, 2.2)]),
         "head_at": (34.0, 20.0, -14), "head": [(-2.0, .2, 2.0, 2.0), (.8, .3, 2.7, 2.4), (3.4, 0, 2.2, 1.9), (5.4, -.5, 1.6, 1.3), (9.2, -.6, 1.4, 1.15), (10.8, -.4, 1.05, .95)],
         "jaw": [(.8, -2.2, 2.1, .7), (4.6, -2.1, 1.6, .6), (10.0, -1.9, 1.0, .45)], "nose": 0,
         "ear": {"at": [2.2, .9, -.6], "dir": 170, "rot": [0, 34, 0], "rings": [(-.4, 0, .5, 1.1), (2.4, 0, .2, 1.8), (5.0, 0, .08, .3)]}, "eye": ([2.2, 1.0, 3.4], .6, .42), "shoulder": (2.2, 3.8), "thigh": (2.6, 5.0), "lie_h": 5.6,
         "tail": [(18.6, -15.0, 2.4, 2.6), (16.0, -23.0, 1.9, 2.0), (12.4, -31.0, 1.4, 1.5), (9.4, -39.0, 1.0, 1.0), (8.4, -47.0, .6, .6), (9.4, -54.0, .25, .25)], "tail_wag": 4, "belly": .95, "leg_dark": .3, "nod": 4, "muzzle_h": 2.4, "breath_s": 5.0, "flex": 8, "bound_h": 1.0, "run_duty": .28, "mottle": .25}


def drake(sid, doc, colors, coats, paint=(), wing=(15, 17, (33, 33, 29, 22)), horns=True, two=False, plates=(1.0, 2.6), web_deep=None, **kw):
    P = dict(DRAKE, id=sid, doc=doc, coats=coats, look={"rim": .35, "eye_shine": .9}, colors=dict({"paw": "coat", "inner": "membrane", "eye": "#f0b030", "eye_lit": "#140c04", "skin": "#241a16", "scute": "deep", "web_deep": "deep"}, **colors),
             paint=[{"color": "scale", "a": .55, "mats": ["coat"], "spots": {"scale": 1.5, "max": .26, "min": -1, "kind": "cells", "seed": 7}}, {"color": "light", "a": .9, "parts": ["neck"], "space": "part", "n": [0, -1, 0], "nmin": .5}, {"color": "light", "a": .8, "parts": ["tail"], "n": [0, -1, 0], "nmin": .6},
                    {"color": "deep", "a": .8, "parts": ["head"], "space": "part", "ax": [1.5, 9], "y": [.4, 1.9], "z": [2.2, 5.0]}] + list(paint))
    P.update(kw)
    k = beast(P, two)
    k.mat("membrane", "leather", grain=.1)
    k.mat("scute", "matte")
    fangs(k, upper=[(1.05, -1.4, 9.6, 1.7, .26), (1.35, -1.5, 7.0, 1.2, .22), (1.5, -1.6, 4.8, .9, .2)], lower=[(.85, -1.8, 9.0, 1.5, .24), (1.2, -1.8, 6.2, 1.0, .2)])
    claws(k, 3, 2.4, .42)
    if horns:
        on_head(k, "horn0_l", "horn", [[1.7, 1.9, -.6, .75, .75], [2.6, 3.6, -3.6, .6, .6], [3.0, 4.4, -7.0, .4, .4], [2.6, 6.2, -9.6, .06, .06]])
        on_head(k, "horn1_l", "horn", [[2.4, .4, -.8, .45, .45], [4.0, .4, -3.0, .3, .3], [4.6, 1.2, -5.0, .05, .05]])
    if plates:
        ridge(k, "plate", "scute", topline(k), 26, plates, .4, .8)
    if wing:
        a, f, fi = wing
        wings(k, [3.4, 22.4, 6.6], a, f, list(fi), [3.8, 19.5, -8.0], "skin", thick=.95)
        k.tint("web_deep", .6, ["web_*"], spots={"scale": 3.0, "min": .55, "seed": 31})
    return k


@monster
def salamander_drake():
    k = drake("salamander_drake", "A salamander drake: black hide cracked red like cooling slag, a throat that lights before it breathes, soot-dark wings. Looks: slag, ember-red.",
              {"coat": "#3a2a27", "deep": "#1c1413", "light": "#7a3d26", "points": "#241a18", "scale": "#120d0c", "membrane": "#5f2a1e", "horn": "#2a211d", "glowin": "#ff7a2a", "claw": "#17110f"},
              {"slag": {}, "ember": {"colors": {"coat": "#6b2a1e", "deep": "#3a1511", "light": "#b8693a", "membrane": "#8a3f26", "scale": "#2a0f0c"}}}, [{"color": "glowin", "a": .85, "mats": ["coat"], "parts": ["torso", "neck", "tail", "hind_*", "fore_*"], "spots": {"scale": 2.6, "max": .07, "min": -1, "kind": "cells", "seed": 12}}])
    k.mat("glowin", "glow", grain=.2, top=0, under=0, edge=0)
    for i in range(6):
        t = i / 5
        k.block("gill%d_l" % i, "glowin", "neck1" if i < 3 else "neck2", [lerp(3.0, 1.95, t), lerp(20.6, 29.6, t), lerp(14.0, 20.2, t)], (.12, 1.1, .22), rot=[-40, 0, 0])
    k.block("throat", "glowin", "jaw", [0, 32.4, 24.4], (1.2, .25, 3.0), rot=[14, 0, 0])
    return beast_clips(k, ("breath", "bite"), fly=True)


@monster
def river_drake():
    k = drake("river_drake", "A river drake: long, sleek and otter-flat, green as a deep pool, finned along the spine, whiskered, its wings half-way to being fins. Looks: green, brown trout.",
              {"coat": "#3f6b58", "deep": "#234237", "light": "#c0bd8a", "points": "#2f5345", "scale": "#1d382f", "membrane": "#5f9a86", "horn": "#8a8560", "scute": "membrane", "eye": "#f0d24a", "gold": "#b8a24c"},
              {"green": {}, "trout": {"colors": {"coat": "#6b5a3a", "deep": "#3f3421", "light": "#d0bf8c", "membrane": "#a07a45", "scale": "#33291a"}, "paint": [{"color": "spot", "a": .9, "mats": ["coat"], "parts": ["torso", "tail", "neck"], "spots": {"scale": 2.2, "min": .70, "seed": 5, "kind": "cells"}}]}},
              [{"color": "gold", "a": .5, "mats": ["coat"], "parts": ["torso", "neck", "tail"], "spots": {"scale": 1.5, "min": .70, "kind": "cells", "seed": 7}}], wing=(11, 12, (22, 23, 21, 17)), plates=None, size=.95)
    k.colors["spot"] = "#8a2f22"
    ridge(k, "fin", "membrane", topline(k), 26, (2.0, 4.6), .16, .9)
    k.tube("tailfin", "membrane", "tail4", [[0, 9.4, -46, .14, 1.0], [0, 9.8, -53, .12, 4.2], [0, 11.0, -60, .08, 5.0], [0, 12.0, -62, .06, 1.2]], up=[0, 1, 0])
    on_head(k, "whisker_l", "horn", [[1.0, -.9, 10.0, .22, .22], [3.4, -1.6, 9.0, .16, .16], [5.4, -.6, 5.6, .1, .1], [6.2, -2.0, 2.0, .04, .04]])
    return beast_clips(k, ("breath", "bite"), fly=True)


@monster
def prism_drake():
    k = drake("prism_drake", "A prism drake: pale and faceted, clear crystal grown down its spine and through its brow, light breaking in its wings. Looks: rose, ice, violet.",
              {"coat": "#a9a3b5", "deep": "#6f6883", "light": "#dcd6e2", "points": "#8a8299", "scale": "#5c5670", "membrane": "#c3a9cf", "horn": "#d9c2e0", "crystal": "#dab6ea", "crystal_deep": "#8f6fb0", "eye": "#8ff0e4", "claw": "#5c5670"},
              {"rose": {"colors": {"membrane": "#d6a5b4", "crystal": "#eab9c6", "crystal_deep": "#b0708a", "coat": "#b5a3a8"}}, "ice": {"colors": {"membrane": "#a5cbd9", "crystal": "#bfe6f2", "crystal_deep": "#6fa3bd", "coat": "#a3b0b8", "deep": "#667680"}}, "violet": {}}, plates=None, horns=False, size=.92)
    k.mat("crystal", "metal", grain=.05, top=.14)
    ridge(k, "shard", "crystal", topline(k), 20, (1.6, 5.0), .7, .6)
    for i, (x, y, z, dx, dy, dz) in enumerate(((1.0, 2.0, 1.4, .8, 5.4, -2.6), (2.0, 1.2, -.4, 2.6, 4.0, -4.6), (2.4, -.2, -1.0, 3.0, .8, -4.6), (.3, 1.6, 3.4, .1, 2.6, -.8))):
        on_head(k, "crysthorn%d_l" % i, "crystal", [[x, y, z, .6, .6], [x + dx * .6, y + dy * .6, z + dz * .6, .5, .5], [x + dx, y + dy, z + dz, .05, .05]])
    for i in range(3):
        k.tube("tailcryst%d" % i, "crystal", "tail4", [[0, 9.4, -52, .6, .6], [(i - 1) * 2.0, 11.0 + (i % 2) * 1.6, -56, .5, .5], [(i - 1) * 3.2, 12.0 + (i % 2) * 3, -60 - (i % 2) * 2, .05, .05]])
    k.tint("crystal_deep", .5, mats=["crystal"], spots={"scale": 1.0, "min": .55, "seed": 4})
    k.tint("crystal", .5, ["web_*"], spots={"scale": 3.4, "min": .6, "seed": 14})
    return beast_clips(k, ("breath", "bite"), fly=True)


@monster
def hearth_drake():
    k = drake("hearth_drake", "A hearth drake: a cat-sized dragon the red of a warm brick, round-eyed and round-bellied, soot on its nose, wings no bigger than oven gloves. Looks: brick, soot, copper.",
              {"coat": "#9a4a32", "deep": "#64291c", "light": "#dba968", "points": "#7a3626", "scale": "#4f2017", "membrane": "#cf8a45", "horn": "#d9c08a", "eye": "#ffd25a", "eye_lit": "#1a0d05", "soot": "#2a1f1c", "claw": "#3a2820"},
              {"brick": {}, "soot": {"colors": {"coat": "#4a4242", "deep": "#292424", "light": "#b89a74", "membrane": "#9a5a38", "scale": "#1f1a1a"}}, "copper": {"colors": {"coat": "#b0713a", "deep": "#74441f", "light": "#ecc98a", "membrane": "#6f8f74"}}},
              [{"color": "soot", "a": .8, "parts": ["head", "chin"], "space": "part", "z": [7.6, 99], "soft": 1.2}, {"color": "soot", "a": .7, "parts": ["forepaw_*", "hindpaw_*"]}], size=.2, wing=(9, 10, (18, 18, 16, 12)), plates=(1.4, 2.4), fore=(3.2, 8.6, 11.0), hind=(3.4, -8.6, 12.0), body_y=12.4, lie_h=5.8,
              torso=[(-14.0, 13.4, 2.4, 2.8), (-11.0, 13.0, 4.6, 5.0), (-6.0, 12.6, 5.4, 5.8), (0, 12.6, 5.6, 6.0), (5.0, 13.2, 5.0, 5.8), (9.0, 14.4, 4.0, 5.0), (11.6, 15.4, 3.0, 3.8)],
              neck=((16.6, 9.6), (24.0, 15.0), [(-.12, 0, 3.6, 4.2), (.25, .1, 3.0, 3.3), (.6, .1, 2.6, 2.8), (1.0, 0, 2.5, 2.6)]), head_at=(25.4, 14.6, -8), head=[(-2.4, .3, 2.9, 2.8), (.8, .5, 4.0, 3.6), (3.6, .1, 3.5, 3.0), (5.6, -.7, 2.5, 2.0), (8.0, -.9, 2.2, 1.7), (9.0, -.8, 1.7, 1.3)],
              jaw=[(.8, -3.0, 2.9, .8), (4.6, -2.9, 2.3, .7), (8.6, -2.7, 1.5, .5)], eye=([3.35, 1.0, 3.6], 1.15, 1.15), glint=.2, ear={"at": [3.2, 1.6, -.6], "dir": 150, "rot": [0, 40, 0], "rings": [(-.4, 0, .5, 1.4), (2.8, 0, .2, 2.4), (5.4, 0, .08, .4)]},
              tail=[(13.6, -13.0, 2.4, 2.5), (10.6, -19.0, 1.8, 1.9), (7.4, -25.0, 1.3, 1.4), (6.0, -31.0, .9, .9), (7.4, -36.0, .5, .5), (10.0, -39.0, .3, .3)])
    # its spines and wings sit on a smaller back
    k.parts = [q for q in k.parts if not q["name"].startswith(("plate", "fang0", "fang2", "lfang"))]
    ridge(k, "spine", "scute", topline(k), 16, (1.6, 2.6), .5, .4)
    k.block("spade", "scute", "tail4", [0, 10.8, -40.4], (2.0, .3, 1.8), rot=[-30, 0, 0], taper=.3)
    k.paint = [q for q in k.paint if not (q.get("color") == "eye_lit" and q.get("mats") == ["eye"])]
    k.tint("eye_lit", 1, ["eye_*"], space="part", z=[-.3, .3], y=[-.85, .85])
    k.tint("spark", 1, ["eye_*"], space="part", z=[.1, .8], y=[.35, .95])
    k.colors["spark"] = "#fff3d0"
    return beast_clips(k, ("breath", "pounce"), fly=True, rest_curl=1.6)


@monster
def canyon_wyvern():
    k = drake("canyon_wyvern", "A canyon wyvern: two legs, two wings, a barbed tail carried over its back like a scorpion's, red as the rock it drops from. Looks: canyon red, dust, banded black.",
              {"coat": "#8a3f2c", "deep": "#4f2218", "light": "#d0a06a", "points": "#5f2a1d", "scale": "#3a1811", "membrane": "#b5653a", "horn": "#3a2c22", "eye": "#ffd84a", "venom": "#8fae3c"},
              {"red": {}, "dust": {"colors": {"coat": "#9a7a54", "deep": "#5f4830", "light": "#dcc698", "membrane": "#c09a62", "scale": "#4a3724"}}, "black": {"colors": {"coat": "#38302f", "deep": "#1c1817", "light": "#a0785a", "membrane": "#7a3a2a", "scale": "#0f0d0c"}, "paint": [{"color": "band", "a": .9, "parts": ["tail", "neck", "torso"], "spots": {"scale": 5, "min": .55, "seed": 3, "stretch": [0, .2, 1]}}]}},
              two=True, hind=(3.4, -1.0, 17.0), wing=(16, 19, (37, 37, 32, 23)), plates=(.8, 2.0),
              torso=[(-12.0, 18.0, 2.2, 2.6), (-9.5, 17.8, 3.6, 4.2), (-4.0, 18.0, 4.2, 4.8), (2.0, 18.4, 4.6, 5.4), (7.0, 19.2, 4.3, 5.6), (11.0, 20.4, 3.4, 4.6)],
              tail=[(18.4, -11.0, 2.4, 2.6), (17.6, -19.0, 2.0, 2.1), (17.0, -27.0, 1.6, 1.7), (18.0, -35.0, 1.2, 1.3), (20.4, -42.0, .9, .9), (23.0, -47.0, .6, .6)])
    k.colors["band"] = "#a03f26"
    k.mat("venom", "metal")
    k.block("stingbulb", "coat", "tail4", [0, 23.6, -48.4], (1.4, 1.5, 1.8), c=.5, rot=[-30, 0, 0])
    k.tube("sting", "horn", "tail4", [[0, 24.4, -50, .8, .8], [0, 26.4, -52.4, .6, .6], [0, 29.2, -52.6, .4, .4], [0, 31.4, -50.6, .05, .05]])
    k.tube("stingdrop", "venom", "tail4", [[0, 29.8, -52.3, .42, .42], [0, 31.6, -50.4, .1, .1]])
    beast_clips(k, ("bite", "sting"), fly=True, rest_curl=1.0)
    for c in ("stand", "walk", "run"):                    # the tail rides high, ready
        k.clips[c]["pose"].update({"tail1": [10, 0, 0], "tail2": [18, 0, 0], "tail3": [22, 0, 0], "tail4": [18, 0, 0]})
    return k


@monster
def bone_dragon():
    k = drake("bone_dragon", "A bone dragon: a fossil hauled up out of the badlands and walked by a cult's will. Bare skull, bare ribs, wings with no web left but rags, and corpse-light where the heart was. Looks: ivory, iron-stained.",
              {"coat": "#b3a889", "deep": "#6b6250", "light": "#d0c6a8", "points": "#7f7560", "scale": "#4a4336", "membrane": "#4b4238", "horn": "#8a7d62", "eye": "#8dffd0", "ghost": "#7df2c0", "claw": "#5c5340", "tooth": "#d9cfae", "void": "#14110e"},
              {"ivory": {}, "iron": {"colors": {"coat": "#8a7058", "deep": "#4f3d2e", "light": "#ab8f72", "ghost": "#b48cff", "eye": "#c4a0ff"}}}, plates=None, size=1.9, texel=1.0)
    keep = ("head", "chin", "ear_l", "eye_l", "horn", "fang", "lfang", "claw", "wing", "web", "foreclaw", "hindclaw", "forepaw", "hindpaw")
    k.parts = [q for q in k.parts if q["name"].startswith(keep)]
    k.mat("ghost", "glow", grain=.2, top=0, under=0, edge=0)
    k.mat("void", "matte")
    k.mat("bone", "matte", "coat")
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "ghost"
    line = [(33.4, 20.4, "head"), (31.4, 19.4, "neck2"), (28.6, 17.4, "neck2"), (25.6, 15.2, "neck1"), (23.0, 12.6, "neck1"), (21.6, 9.4, "chest"), (21.2, 6.0, "chest"), (21.0, 2.4, "chest"), (20.9, -1.4, "body"), (20.8, -5.2, "body"), (20.4, -9.0, "hind"), (19.6, -12.8, "hind"), (18.4, -17.0, "tail0"), (16.8, -21.4, "tail0"), (15.0, -25.8, "tail1"),
            (13.2, -30.0, "tail1"), (11.6, -34.2, "tail2"), (10.2, -38.4, "tail2"), (9.2, -42.4, "tail3"), (8.7, -46.4, "tail3"), (8.8, -50.2, "tail4"), (9.4, -53.8, "tail4")]
    for i in range(len(line) - 1):                        # the cord that strings them, so none hangs in the air
        (ya, za, ba), (yb, zb, bb) = line[i], line[i + 1]
        w = .75 if i < 12 else .75 * (1 - (i - 11) / 13)
        k.tube("cord%d" % i, "bone", None, [[0, ya, za, w, w], [0, yb, zb, w, w]], bones=[ba, bb], up=[1, 0, 0])
    for i, (y, z, b) in enumerate(line):                  # vertebrae, each with its spine
        s = 1.35 if i < 12 else 1.35 * (1 - (i - 11) / 13)
        k.block("vert%d" % i, "bone", b, [0, y, z], (s, s * .8, s * 1.0), c=s * .3)
        k.tube("proc%d" % i, "bone", b, [[0, y + s * .6, z, .3, s * .7], [0, y + s * 2.0, z - s * .8, .18, s * .35]], up=[0, 0, 1])
    for i in range(8):
        z = 9.0 - i * 2.5
        d = 1.0 - abs(i - 2.6) * .10
        k.tube("rib%d_l" % i, "bone", "chest" if i < 4 else "body", [[.8, 21.0, z, .5, .5], [4.6 * d, 20.2, z - .4, .5, .55], [5.6 * d, 16.0, z - .2, .45, .5], [4.0 * d, 11.8 + i * .25, z + .8, .35, .4], [1.2, 10.8 + i * .5, z + 1.4, .22, .25]], up=[0, 0, 1])
    k.along("sternum", "bone", "chest", [(-2, 0, 11.6, .7, .4), (10, 0, 10.6, 1.0, .5)])
    k.block("heart", "ghost", "chest", [0, 16.0, 3.4], (1.7, 1.9, 1.9), c=.8, rot=[20, 30, 0])
    k.tube("shoulder_l", "bone", "chest", [[1.0, 21.6, 8.0, .8, .5], [3.6, 20.2, 8.6, 1.4, .5], [3.6, 16.6, 10.0, .9, .6]], up=[0, 0, 1])
    k.tube("pelvis_l", "bone", "hind", [[.8, 20.4, -9.0, .8, .6], [3.4, 20.6, -11.4, 1.6, .5], [3.6, 17.4, -11.0, 1.0, .7]], up=[0, 0, 1])
    for q in k.legs:                                      # long bones, knobbed at the joints
        j, n = q["joints"], q["name"]
        for i in range(3):
            a, b = j[i], j[i + 1]
            w = (1.0, .8, .75)[i]
            m = [lerp(a[c], b[c], .5) for c in range(3)]
            k.tube("%s_bone%d_l" % (n[:-2], i), "bone", "%s%d" % (n, i), [a + [w * 1.25, w * 1.25], [lerp(a[c], b[c], .18) for c in range(3)] + [w * .7, w * .7], m + [w * .6, w * .6], [lerp(a[c], b[c], .84) for c in range(3)] + [w * .7, w * .7], b + [w * 1.1, w * 1.1]], up=[1, 0, 0])
    k.cut(["web_*"], spots={"scale": 6.0, "min": .44, "seed": 9})
    k.cut(["web_*"], spots={"scale": 2.0, "min": .66, "seed": 19})
    k.tint("deep", .6, spots={"scale": 1.8, "min": .55, "seed": 4}, mats=["bone"])
    k.tint("void", .95, ["head"], space="part", ax=[1.3, 9], y=[.1, 2.0], z=[2.4, 4.8])
    k.tint("void", .9, ["head"], space="part", ax=[.3, 1.0], y=[.2, 9], z=[9.2, 10.4])
    return beast_clips(k, ("breath", "slam"), fly=True, rest_curl=1.0)


# ------------------------------------------------------------------ two legs, a wolf's head

@monster
def werewolf():
    k = Kit("werewolf", "A werewolf: a man's height and a half of him again, wolf from the neck up and from the knee down, a man's torn shirt still on it. Looks: grey, black, russet.", .4)
    H = 38.0
    biped(k, H=H, hip=.45, sh=6.0, shy=.745, fore=(3.0, 6.4), chest=(4.8, 3.6), waist=(2.9, 2.3), hips=(3.2, 2.5), head=(2.2, 2.4, 2.4), neck_y=H * .80, head_y=H * .86, arm=.42, thick=1.3, splay=1.1, hipx=2.1, hand=1.8, claw=1.5, grip=False, foot=(1.4, 3.0, .75), toes=3, toe_claw=1.0, beast_legs=True, arm_r=(1.05, .74, .95, .6), leg_r=(1.5, 1.0, .85, .6))
    std_mats(k, skin="#5f5a55", deep="#36322f", light="#8d857a", inner="#5a3f38", fur="#4f4a46", fur_deep="#2c2826", cream="#a2967f", rag="#6a5a48", rag_deep="#3d3328", eye="#f0b02c", muz="#141110", claw="#191512", tooth="#ddd3b4")
    k.mats["skin"]["kind"] = "coat"
    k.mat("fur", "hair", grain=.24, streak=4)
    k.mat("rag", "matte")
    g = k.geo
    hy, hz = g["hy"], g["hz"]
    k.parts = [q for q in k.parts if q["name"] != "neck"]
    k.along("neck", "skin", "neck", [(g["fs"] - 1.4, 0, g["neck_y"] - 1.0, 3.0, 2.8, {"bone": "chest"}), (g["fs"] + 1.2, 0, g["neck_y"] + .4, 2.7, 2.8, {"bone": "neck"}), (hz - 1.0, 0, hy, 2.2, 2.4, {"bone": "head"})], c=.9)
    k.along("skull", "skin", "head", [(hz - 2.0, 0, hy + .2, 1.9, 2.0), (hz + .4, 0, hy + .3, 2.5, 2.3), (hz + 2.4, 0, hy + .1, 2.1, 1.8), (hz + 3.6, 0, hy - .5, 1.25, 1.2), (hz + 7.0, 0, hy - .9, 1.05, .95), (hz + 8.0, 0, hy - .9, .8, .75)], c=.6)
    k.along("jaw", "skin", "jaw", [(hz + 1.0, 0, hy - 1.9, 1.4, .6), (hz + 3.8, 0, hy - 2.1, 1.0, .5), (hz + 7.2, 0, hy - 2.1, .75, .4)], c=.2)
    k.along("maw", "maw", "head", [(hz + 1.0, 0, hy - 1.5, 1.1, .4), (hz + 6.8, 0, hy - 1.6, .7, .3)])
    k.along("eye_l", "eye", "head", [(hz + 2.3, 1.75, hy + .75, .42, .34), (hz + 3.1, 1.35, hy + .7, .42, .34)])
    k.tint("pupil", 1, ["eye_*"], z=[hz + 2.75, 99], ax=[1.3, 1.55])
    k.along("brow_l", "skin", "head", [(hz + .8, 1.6, hy + 1.5, 1.0, .4), (hz + 3.3, 1.2, hy + 1.15, .7, .3)])
    k.tube("ear_l", "skin", "head", [[1.6, hy + 1.6, hz - .4, .9, .4], [2.1, hy + 3.4, hz - 1.0, .8, .35], [2.3, hy + 5.4, hz - 1.6, .06, .06]], up=[0, 0, 1])
    for i, (x, z, n, up) in enumerate(((.75, 7.2, 1.2, 0), (.95, 5.6, .7, 0), (.65, 6.8, 1.1, 1), (.85, 5.0, .6, 1))):
        y = hy - (1.7 if not up else 1.8)
        k.tube("fang%d_l" % i, "tooth", "jaw" if up else "head", [[x, y, hz + z, .2, .2], [x, y + (n if up else -n), hz + z + .1, .04, .04]])
    k.tint("cream", .8, ["jaw"])
    k.tint("cream", .7, ["skull"], y=[0, hy - .4], z=[hz + 1.4, hz + 7.0], soft=.5)
    k.tint("muz", 1, ["skull", "jaw"], z=[hz + 7.3, 99])
    k.tint("inner", .8, ["ear_*"], n=[0, 0, 1], nmin=.3)
    k.tint("light", .5, ["torso"], z=[1.0, 99], y=[g["hip"], g["sy"]], soft=1.0)
    k.tint("deep", .6, ["torso", "arm_*", "leg_*", "skull", "neck"], spots={"scale": 1.4, "min": .54, "seed": 5, "stretch": [1, .5, 1]})
    skirt(k, "ruff", "fur", "chest", g["sy"] + 5.0, g["sy"] - 4.5, 2.9, 2.7, 6.0, 4.2, g["fs"] + .4, g["fs"] - .2, hem=.6)
    k.cut("ruff", z=[g["fs"] + 1.4, 99], y=[g["sy"] - .4, 99], ax=[0, 2.2])
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wy, wz = g["wrist"]
    skirt(k, "shag_l", "fur", "lower_arm_l", ey + .4, wy - .8, 1.35, 1.5, 1.7, 1.9, ez, wz - .3, hem=.7, x=(wx + ex) / 2)
    skirt(k, "haunch_l", "fur", "leg_l0", g["hip"] + 1.6, g["hip"] * .56, 2.1, 2.7, 2.2, 2.9, .3, 1.4, hem=.6, x=g["hx"] * 1.05)
    for i in range(3):
        k.bone("tail%d" % i, [0, g["hip"] + 1.5 - 2.6 * i, -2.2 - 1.7 * i], "body" if i == 0 else "tail%d" % (i - 1))
    k.tube("tail", "fur", None, [[0, g["hip"] + 1.6, -1.8, .8, .8], [0, g["hip"] - 1.2, -3.9, 1.3, 1.3], [0, g["hip"] - 4.8, -5.6, 1.4, 1.4], [0, g["hip"] - 8.0, -6.6, .15, .15]], bones=["tail0", "tail1", "tail2", "tail2"], up=[0, 0, 1])
    skirt(k, "shirt", "rag", "spine", g["chest_y"] + .6, g["hip"] - 3.2, 5.0, 3.8, 3.9, 3.0, .9, .2, hem=.7, bone2="body")
    k.cut("shirt", spots={"scale": 1.6, "min": .62, "seed": 3, "kind": "cells"})
    k.tint("rag_deep", .6, ["shirt"], spots={"scale": 1.3, "min": .5, "seed": 11})
    k.tint("fur_deep", .7, mats=["fur"], spots={"scale": 1.0, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    k.looks({"grey": {"parts": ["shirt"]}, "black": {"parts": ["shirt"], "colors": {"skin": "#332e2e", "deep": "#1b1818", "light": "#57504c", "fur": "#262222", "fur_deep": "#121010", "cream": "#6b6058"}}, "russet": {"parts": [], "colors": {"skin": "#6b4a34", "deep": "#3f2a1d", "light": "#9a7452", "fur": "#5a3a26", "fur_deep": "#321f14"}}})
    biped_clips(k, "beast", {"upper_arm_*": [-6, 0, 10], "lower_arm_*": [-34, 0, 0], "head": [2, 0, 0]}, ("claw", "bite"), rest="crouch", feed="gnaw", dead="back", roar=36)
    k.look = {"rim": .4, "eye_shine": 1.0}
    return k


# ------------------------------------------------------------------ water horses, from Bramble's own frame

def water_horse(sid, doc, colors, coats, size):
    import json
    import os
    with open(os.path.join(ms.OUT, "horse.json"), encoding="utf8") as f:
        d = json.load(f)
    k = Kit(sid, doc, .5, size)
    drop = ("stirrup_l", "leather_l", "rein_l")
    k.bones, k.legs, k.parts, k.paint = [b for b in d["bones"] if b["name"] not in drop], d["legs"], d["parts"], [q for q in d["paint"] if "white" not in str(q)]
    k.mats, k.finish = d["mats"], d["finish"]
    k.colors = dict(d["colors"], **colors)
    k.life = {q: v for q, v in d["life"].items() if q in ("body", "head", "look", "ears", "ears_flat", "tail", "tail_stream")}
    k.look = {"rim": .45, "eye_shine": 1.4}
    k.coats = coats
    k.mats["eye"] = {"kind": "glow", "color": "eye"}
    k.mat("weed", "hair", grain=.25, streak=3)
    k.mat("tooth", "matte")
    k.colors.setdefault("tooth", "#cfc6a8")
    fj, hj = k.legs[0]["joints"], k.legs[1]["joints"]
    k.geo = dict(fH=fj[0][1], hH=hj[0][1], body_y=20, tails=["tail0", "tail1", "tail2", "tail3"], u=fj[0][1] / 11.0)
    k.u, k.two, k.wing, k.P = k.geo["u"], False, None, {"lie_h": 6.4}
    c = d["clips"]
    k.base = {"stand": c["stand"], "walk": c["walk"], "run": c["gallop"], "graze": c["graze"], "dead": {"once": True, "cycle_s": .8, "keys": [{"t": 0}, {"t": .35, "attach": .5, "pose": {"body": [6, 0, 30, 0, -7, 0], "neck1": [14, 0, 0]}}, {"t": 1, "attach": 1, "pose": {"body": [0, 0, 86, 3, -15.4, 0], "neck1": [16, 0, 6], "neck2": [8, 0, 4]}, "feet": {"fore_l": [0, 1.1, 2.2], "hind_l": [0, 1.5, -1.8]}}]}}
    # weed through mane and tail and off the belly, and teeth no horse has
    for i, (b, x, y, z, n) in enumerate((("neck1", 1.6, 27.0, 9.6, 11), ("neck1", 1.2, 30.0, 11.6, 13), ("neck2", 1.2, 33.0, 13.6, 13), ("neck2", .9, 35.4, 15.4, 11), ("chest", 3.4, 22.0, 5.0, 12), ("hind", 3.2, 23.0, -9.0, 13), ("body", 4.0, 20.0, -2.0, 9))):
        for m, s in (("_l", 1), ("_x", -1)):
            q = n * (1.0 if m == "_l" else .8)
            k.tube("weed%d%s" % (i, "a" if s > 0 else "b"), "weed", b, [[s * x, y, z, .7, .12], [s * (x + 1.1), y - q * .5, z + .5 * s, .8, .12], [s * (x + .6), y - q, z - .3, .1, .06]], two_sided=True, up=[0, 0, 1])
    for i in range(4):
        on_head(k, "fang%d_l" % i, "tooth", [[.85 - .05 * i, -1.5, 5.2 + i * .85, .2, .2], [.85 - .05 * i, -2.7 - .2 * (i % 2), 5.3 + i * .85, .04, .04]])
    k.tint("weed_deep", .7, ["weed*"], spots={"scale": 1.0, "min": .5, "seed": 3, "stretch": [1, .3, 1]})
    k.tint("wet", .5, mats=["coat"], n=[0, 1, 0], nmin=.3, spots={"scale": 1.6, "min": .58, "seed": 9, "stretch": [1, .3, 1]})
    beast_clips(k, ("bite", "slam"))
    return k


@monster
def kelpie():
    return water_horse("kelpie", "A kelpie: a fine black horse by the loch, always wet, weed in its mane, and a mouth that opens too far back. Looks: loch black, peat brown.",
                       {"coat": "#1f2426", "deep": "#101416", "light": "#35403f", "points": "#0d1011", "mane": "#25392b", "skin": "#0d1011", "eye": "#8ff2d0", "eye_lit": "#d8fff0", "eye_brown": "#8ff2d0", "weed": "#3d5a35", "weed_deep": "#22361f", "wet": "#5a6f70", "hoof": "#33392f", "hoof_band": "#4b5244", "inner": "#141819", "pale_hoof": "#4b5244"},
                       {"loch": {}, "peat": {"colors": {"coat": "#37291f", "deep": "#1f1711", "light": "#584535", "mane": "#2f3a22"}}}, 1.06)


@monster
def marsh_kelpie():
    return water_horse("marsh_kelpie", "A marsh kelpie: a sad grey pony out on the flats, salt dried on its flanks, that only wants to be ridden home. Looks: salt grey, dun.",
                       {"coat": "#8a8f8c", "deep": "#5f6563", "light": "#b3b6ae", "points": "#4f5553", "mane": "#6b6f5c", "skin": "#3a3f3e", "eye": "#cfe8a0", "eye_lit": "#f4ffd8", "eye_brown": "#cfe8a0", "weed": "#6f6a3a", "weed_deep": "#454222", "wet": "#d8d8cc", "hoof": "#4b4a42", "hoof_band": "#5f5e54", "inner": "#4f5553", "pale_hoof": "#6b6a5e"},
                       {"salt": {}, "dun": {"colors": {"coat": "#94856a", "deep": "#645843", "light": "#bcae90", "mane": "#5a5340"}}}, .8)
