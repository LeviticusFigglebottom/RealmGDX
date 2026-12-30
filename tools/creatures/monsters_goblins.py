"""Goblins, their cousins, and the big slow folk: trolls, giants, the yeti."""
from monster_kit import *                                           # noqa: F401,F403

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


def goblin_body(k, H, **o):
    P = dict(H=H, hip=.40, sh=H * .165, shy=.66, fore=(H * .045, H * .115), chest=(H * .115, H * .085), waist=(H * .085, H * .068), hips=(H * .092, H * .068), belly=(H * .105, H * .088, H * .02),
             head=(H * .125, H * .155, H * .125), neck_y=H * .70, arm=.40, thick=.86, splay=.9, hand=1.15, claw=.55, fingers=3, foot=(1.05, 2.5, .6), toes=3, toe_claw=.6, round=.5)
    P.update(o)
    biped(k, **P)


@monster
def goblin_tribe():
    k = Kit("goblin_tribe", "A cave goblin: bent-kneed and long-armed, a big hatchet-nosed head slung forward of its shoulders, leaf ears, yellow eyes. Four looks in one mesh: scavenger with a spear, cutter with a cleaver and a pot for a helmet, torchbearer in a hood, chief with a bone crown and a club.", .2)
    H = 19.5
    goblin_body(k, H)
    std_mats(k, skin="#6d7a45", deep="#414a28", light="#93a05f", inner="#a5684f", hide="#5a4230", hide_deep="#33251a", cloth="#6b3c2c", cloth_deep="#3d2119", iron="#74726c", rust="#6a4329", wood="#4c3826", wrap="#2f241b", bone="#b9ab88", flame="#f29a35", rope="#7d6a45")
    for m, kind in (("hide", "leather"), ("cloth", "matte"), ("iron", "metal"), ("wood", "matte"), ("wrap", "leather"), ("bone", "matte"), ("flame", "glow"), ("rope", "matte")):
        k.mat(m, kind)
    face(k, crown=.82, nose="hook", nose_size=(1.55, 1.15), ear="long", ear_len=1.25, ear_up=.42, eye=(.46, .06, .23, .17), jaw=(.86, .36, 1.0), brow=(.92, .28, .16), tusks=[(.52, .75, .16, True)], cheek=1.05)
    g, u = k.geo, k.u
    hip, wy, sy, fs = g["hip"], g["waist_y"], g["sy"], g["fs"]
    k.bone("sway", [0, hip + .6, 0], "body")
    # everyone: a hide loincloth on a cord
    skirt(k, "loin", "hide", "body", hip + 1.0, hip - 4.0, 2.25, 1.75, 2.35, 1.95, hem=.5, bone2="sway")
    k.slices("cord", "rope", "body", [(hip + 1.25, 0, .05, 2.3, 1.8), (hip + .75, 0, .05, 2.34, 1.84)], c=.7)
    k.block("pouch", "hide", "body", [-1.9, hip + .1, 1.0], (.55, .7, .4))
    # scavenger: a strap of rat skulls, a spear
    k.tube("strap", "hide", "chest", [[1.9, sy + .55, fs - .2, .5, .09], [.9, sy - 1.2, fs + 1.72, .5, .09], [-.6, wy + 1.1, 1.95, .5, .09], [-1.9, wy + .1, .7, .5, .09]], two_sided=True, up=[0, 0, 1])
    k.block("charm0", "bone", "chest", [.55, sy - 1.6, fs + 1.9], (.38, .34, .4), taper=.6)
    k.block("charm1", "bone", "chest", [-.35, wy + 1.35, 2.3], (.32, .3, .36), taper=.6)
    spear(k, "spear", length=17.0, head=2.2)
    # cutter: a dented pot, a hide vest, a cleaver
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("pot", "iron", "head", [(hy + hh * 1.12, 0, hz - .1, hw * .86, hd * .86), (hy + hh * .62, 0, hz - .05, hw * 1.13, hd * 1.10), (hy + hh * .38, 0, hz - .05, hw * 1.17, hd * 1.14)], c=.8, two_sided=True, caps=[True, False])
    k.tube("pot_handle", "iron", "head", [[hw * 1.05, hy + hh * .75, hz - hd * .5, .16, .12], [hw * 1.9, hy + hh * .9, hz - hd * 1.1, .16, .1], [hw * 2.5, hy + hh * .85, hz - hd * 1.6, .2, .1]])
    skirt(k, "vest", "hide", "chest", sy + .35, wy - .8, 2.75, 1.95, 2.25, 1.95, fs * .9, .25, hem=.3, open_front=.55, bone2="spine")
    cleaver(k, "cleaver", s=.95)
    # torchbearer: a ragged hood and cape
    skirt(k, "cape", "cloth", "chest", sy + 1.0, wy - 1.2, 2.2, 1.7, 2.9, 2.1, fs * .95, -.1, hem=.55, open_front=1.1, bone2="spine")
    k.slices("hood", "cloth", "head", [(hy + hh * 1.22, 0, hz - hd * .55, hw * .42, hd * .40), (hy + hh * .86, 0, hz - hd * .12, hw * 1.02, hd * .98), (hy + hh * .30, 0, hz - hd * .06, hw * 1.16, hd * 1.10), (hy - hh * .35, 0, hz - hd * .2, hw * 1.12, hd * 1.02), (hy - hh * .85, 0, hz - hd * .35, hw * 1.05, hd * .95)], c=.7, two_sided=True, caps=[True, False])
    k.cut("hood", z=[hz + hd * .42, 99], y=[0, hy + hh * .62])
    k.cut("hood", z=[hz - hd * .5, 99], y=[hy - hh * .45, hy + hh * .30], ax=[hw * .98, 9])
    torch(k, "torch", s=.9)
    # chief: a crown of bones, a wolfskin over the shoulders, a studded club
    for i, (x, l) in enumerate(((0, 2.6), (.8, 2.1), (1.45, 1.5))):
        nm = "crown%d" % i + ("_l" if x else "")
        k.tube(nm, "bone", "head", [[x, hy + hh * .5, hz + hd * (.98 - .30 * i), .24, .16], [x * 1.12, hy + hh * .72 + l * .5, hz + hd * (1.12 - .3 * i), .22, .15], [x * 1.3, hy + hh * .72 + l, hz + hd * (1.02 - .3 * i), .04, .04]])
    k.slices("crown_band", "hide", "head", [(hy + hh * .62, 0, hz, hw * 1.06, hd * 1.04), (hy + hh * .40, 0, hz, hw * 1.08, hd * 1.06)], c=.75)
    skirt(k, "mantle", "fur", "chest", sy + 1.5, sy - 2.6, 1.9, 1.7, 3.9, 2.5, fs * .9, fs * .8, hem=.55)
    k.mat("fur", "hair", grain=.22, streak=4)
    k.colors["fur"] = "#5b4c3e"
    club(k, "maul", length=8.0, s=1.0, r1=.95, studs=7, stud_mat="bone")
    # paint
    k.tint("light", .55, ["torso"], z=[.6, 99], y=[hip, sy - .5], soft=.6)
    k.tint("deep", .55, ["torso", "arm_*", "leg_*"], spots={"scale": 1.1, "min": .6, "seed": 5})
    k.tint("deep", .6, ["skull", "ear_*"], y=[hy + hh * .5, 99], soft=.6, spots={"scale": .6, "min": .45, "seed": 9})
    k.tint("light", .4, ["nose", "cheek_*", "jaw", "brow"])
    k.tint("inner", .35, ["nose"], y=[0, hy - hh * .12], soft=.3)
    k.tint("deep", .5, ["palm_*", "finger*", "toe*", "foot_*"])
    k.tint("hide_deep", .6, ["loin", "vest", "pouch", "strap", "crown_band"], spots={"scale": .9, "min": .55, "seed": 2})
    k.tint("cloth_deep", .6, ["cape", "hood"], spots={"scale": 1.0, "min": .55, "seed": 4})
    k.tint("rust", .75, mats=["iron"], spots={"scale": .8, "min": .5, "seed": 6})
    k.looks({"scavenger": {"parts": ["strap", "charm*", "spear_*"]},
             "cutter": {"parts": ["pot", "pot_handle", "vest", "cleaver_*"], "colors": {"skin": "#7b7744", "deep": "#4a4426", "light": "#a09a62"}},
             "torchbearer": {"parts": ["cape", "hood", "torch_*"], "colors": {"skin": "#5f7350", "deep": "#38452f", "light": "#87996d"}},
             "chief": {"parts": ["crown*", "mantle", "maul_*", "strap"], "colors": {"skin": "#66743c", "deep": "#39421f", "light": "#8c9950", "hide": "#4a2f22"}}})
    biped_clips(k, "sneak", {"upper_arm_*": [6, 0, 9], "lower_arm_l": [-34, 0, 0], "lower_arm_r": [-46, 0, 0], "hand_r": [-30, 0, 0], "chest": [6, 0, 0], "head": [-6, 0, 0]}, ("chop", "thrust"), rest="crouch", feed="gnaw", look=14)
    k.life["cast"] = True
    return k


@monster
def hill_troll():
    k = Kit("hill_troll", "A hill troll: a hillock on legs, moss and lichen down its back, arms to its knees, an underbite with two worn tusks and small patient eyes. Looks: mossy with a tree for a club, bridge-keeper with a toll chain, bare.", .5)
    H = 46.0
    biped(k, H=H, hip=.36, sh=8.0, shy=.72, fore=(3.6, 6.8), chest=(6.8, 5.2), waist=(5.6, 4.6), hips=(5.4, 4.2), belly=(6.6, 5.6, 1.6), head=(3.7, 4.3, 3.9), neck_y=H * .76, head_y=H * .79, arm=.50, thick=1.75, splay=1.3, hipx=3.1,
          hand=2.35, fingers=3, claw=.5, foot=(2.0, 3.3, .95), toes=3, toe_claw=.3, arm_r=(.98, .74, 1.0, .66), leg_r=(1.25, .95, 1.1, .85), round=.5)
    std_mats(k, skin="#77735a", deep="#454430", light="#9c9678", inner="#6e5140", moss="#4d6130", moss_deep="#2f3f1e", moss_pale="#7b8a4a", hide="#574130", hide_deep="#33261b", wood="#54402c", bark="#33271c", iron="#6f6c66", rust="#6a4329", rope="#7a6743", eye="#c98f2a", gold="#a8863c")
    for m, kind in (("moss", "hair"), ("hide", "leather"), ("wood", "matte"), ("iron", "metal"), ("rope", "matte"), ("gold", "metal")):
        k.mat(m, kind)
    k.finish["moss"] = {"grain": .26, "streak": 3, "top": .1, "under": .2, "edge": 0}
    face(k, crown=.62, front=.9, nose="broad", nose_size=(1.6, 1.35), ear="long", ear_len=.55, ear_up=-.1, eye=(.42, .02, .15, .10), jaw=(.98, .46, 1.12), brow=(.95, .30, .20), tusks=[(.60, 2.0, .42, True)], cheek=1.08)
    g = k.geo
    hip, wy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    k.bone("sway", [0, hip, 0], "body")
    k.slices("hump", "skin", "chest", [(sy + 3.4, 0, fs - 1.6, 4.2, 2.6), (sy + 1.6, 0, fs - 2.2, 6.6, 4.2), (sy - 3.4, 0, fs - 3.0, 6.4, 4.2), (sy - 8, 0, -1.6, 4.6, 3.2)], c=2.2)
    skirt(k, "mane", "moss", "chest", sy + 3.8, sy - 7.5, 4.6, 3.2, 8.6, 4.6, fs - 1.7, fs - 3.6, hem=.62)
    k.cut("mane", z=[fs + .9, 99])
    skirt(k, "moss_arm_l", "moss", "upper_arm_l", sy + 1.6, sy - 5.0, 2.0, 2.1, 2.5, 2.5, fs, fs - .3, hem=.75, x=g["sh"] + .5)
    skirt(k, "loin", "hide", "body", hip + 2.2, hip - 6.0, 5.9, 5.0, 6.2, 5.2, .5, .2, hem=.5, bone2="sway")
    k.slices("belt", "rope", "body", [(hip + 3.0, 0, .7, 6.1, 5.3), (hip + 1.8, 0, .6, 6.2, 5.3)], c=2.0)
    for i, x in enumerate((-3.6, 1.2, 3.9)):
        k.block("trophy%d" % i, "tooth", "sway", [x, hip + .2, 5.2 - abs(x) * .3], (.8, .9, .7), taper=.7, c=.2)
    # keeper: an iron toll chain with a coin box
    for i in range(7):
        t = i / 6
        k.block("chain%d" % i, "iron", "chest", [-5.4 + 10.8 * t, sy - 1.2 - 4.6 * math.sin(math.pi * t), fs + 2.6 + 3.2 * math.sin(math.pi * t)], (.75, .42, .3), rot=[0, 0, r(-46 * math.cos(math.pi * t))])
    k.block("tollbox", "gold", "chest", [0, sy - 7.0, fs + 6.0], (1.5, 1.2, .8), c=.25)
    # the club: a young tree, roots and all
    club(k, "tree", length=21.0, s=1.0, r0=.7, r1=1.75, back=3.0)
    x, y, z = grip_r(k)
    for i, a in enumerate((.2, 1.5, 2.7, 4.0, 5.2)):
        k.tube("tree_root%d" % i, "wood", "hand_r", [[x + math.cos(a) * .9, y + math.sin(a) * .9, z + 18.4, .5, .5], [x + math.cos(a) * 2.7, y + math.sin(a) * 2.7, z + 20.6, .32, .32], [x + math.cos(a) * 3.4, y + math.sin(a) * 3.2, z + 23.0, .06, .06]])
    k.tint("light", .5, ["torso"], z=[2.4, 99], y=[hip, sy - 2], soft=2.0)
    k.tint("deep", .5, ["torso", "hump", "arm_*", "leg_*", "skull", "jaw"], spots={"scale": 2.6, "min": .58, "seed": 5})
    k.tint("light", .35, ["arm_*", "leg_*", "brow", "nose", "jaw", "skull"], spots={"scale": 1.3, "min": .66, "seed": 12})
    k.tint("moss", .9, ["torso", "hump", "arm_*", "skull", "brow"], n=[0, 1, -.4], nmin=.3, spots={"scale": 2.2, "min": .44, "seed": 7})
    k.tint("moss_pale", .8, ["torso", "arm_*", "leg_*", "hump"], spots={"scale": 1.7, "min": .70, "seed": 21, "kind": "cells"})
    k.tint("moss_deep", .7, ["mane", "moss_arm_*"], spots={"scale": 1.4, "min": .5, "seed": 2})
    k.tint("moss_pale", .6, ["mane", "moss_arm_*"], spots={"scale": 1.1, "min": .68, "seed": 8})
    k.tint("deep", .5, ["finger*", "palm_*", "toe*", "foot_*"])
    k.tint("bark", .7, ["tree_*"], spots={"scale": 1.2, "min": .5, "seed": 3, "stretch": [1, 1, .3]})
    k.tint("hide_deep", .6, ["loin"], spots={"scale": 1.6, "min": .52, "seed": 2})
    k.tint("rust", .7, mats=["iron"], spots={"scale": 1.0, "min": .5, "seed": 6})
    k.looks({"mossy": {"parts": ["mane", "moss_arm_*", "tree_*", "trophy*"]},
             "keeper": {"parts": ["mane", "chain*", "tollbox", "tree_*"], "colors": {"skin": "#6d6f62", "deep": "#3e4138", "light": "#92957f"}},
             "bare": {"parts": ["trophy*"], "colors": {"skin": "#80755c", "deep": "#4c4230", "light": "#a79a78"}}})
    biped_clips(k, "heavy", {"upper_arm_*": [2, 0, 9], "lower_arm_*": [-14, 0, 0], "hand_r": [-6, 0, 0]}, ("slam", "sweep"), rest="sit", feed="gnaw", dead="front", roar=20)
    k.look = {"rim": .2}
    return k


@monster
def cave_troll():
    k = Kit("cave_troll", "A cave troll: grey, hairless and long in the arm, all shoulder and no neck, milk-blind eyes, a mouth too wide for its head. It goes on its knuckles. Looks: pale, slate, scarred with a broken shackle.", .5)
    H = 43.0
    biped(k, H=H, hip=.36, sh=7.4, shy=.68, fore=(5.6, 10.4), chest=(6.0, 4.6), waist=(4.2, 3.6), hips=(4.2, 3.4), belly=(4.5, 3.9, .8), head=(3.4, 3.7, 3.8), neck_y=H * .73, head_y=H * .75, arm=.42, thick=1.5, splay=1.6, hipx=2.7,
          hand=2.5, fingers=4, claw=1.9, grip=False, foot=(1.8, 3.2, .85), toes=3, toe_claw=.9, arm_r=(1.05, .74, 1.02, .66), leg_r=(1.25, .9, 1.05, .8), round=.46)
    std_mats(k, skin="#77787c", deep="#45474f", light="#a3a29c", inner="#8a5f5a", eye="#dcdccb", pupil="#a9a996", iron="#5b5754", rust="#6a4329", hide="#40362e", tooth="#b7ab86", vein="#6b5663")
    k.mat("iron", "metal")
    k.mat("hide", "leather")
    face(k, crown=.52, front=.86, nose="none", ear="round", eye=(.50, .05, .14, .11), jaw=(1.05, .54, 1.12), brow=(.90, .20, .12), tusks=[(.70, 1.3, .30, True), (.42, 1.0, .26, True), (.60, .9, .24, False)], cheek=1.12, snout=.5)
    g = k.geo
    hip, wy, sy, fs = g["hip"], g["waist_y"], g["sy"], g["fs"]
    for i in range(6):                                   # the spine stands up out of the back
        t = i / 5
        k.block("spine%d" % i, "skin", "chest" if i < 4 else "spine", [0, lerp(sy + 2.2, wy + 1, t), lerp(fs - 4.6, -3.9, t)], (.75, .95 - .3 * t, .7), rot=[-28, 0, 0], taper=.4)
    skirt(k, "loin", "hide", "body", hip + 1.6, hip - 4.4, 4.5, 3.7, 4.6, 3.8, hem=.6)
    for s in ("r",):
        wx, wyy, wz = g["wrist"]
        k.slices("cuff", "iron", "lower_arm_r", [(wyy + 2.0, -wx, wz, 1.6, 1.7), (wyy + .5, -wx, wz, 1.55, 1.65)], c=.6)
        for i in range(4):
            k.block("cuff_link%d" % i, "iron", "hand_r", [-wx - .9, wyy + .2 - 1.5 * i, wz - .9], (.5 if i % 2 else .25, .85, .25 if i % 2 else .5))
    k.tint("light", .55, ["torso", "arm_*"], z=[1.5, 99], soft=2.0, n=[0, 0, 1], nmin=.2)
    k.tint("deep", .5, ["torso", "arm_*", "leg_*", "skull", "jaw"], spots={"scale": 2.4, "min": .57, "seed": 5})
    k.tint("vein", .45, ["torso", "arm_*", "skull"], spots={"scale": 1.0, "min": .66, "seed": 14, "stretch": [1, .35, 1]})
    k.tint("deep", .55, ["spine*", "finger*", "palm_*", "foot_*", "toe*"])
    k.tint("inner", .5, ["jaw"], y=[g["mouth"][0] - .7, 99])
    k.tint("rust", .7, mats=["iron"], spots={"scale": 1.0, "min": .45, "seed": 6})
    k.looks({"pale": {"parts": []}, "slate": {"parts": [], "colors": {"skin": "#55585f", "deep": "#2f3238", "light": "#7d8085"}},
             "shackled": {"parts": ["cuff*"], "colors": {"skin": "#827a72", "deep": "#4d433e", "light": "#aba094"},
                          "paint": [{"color": "inner", "a": .8, "parts": ["torso"], "x": [-3.4, -2.6], "y": [wy, sy], "z": [0, 99]}, {"color": "inner", "a": .8, "parts": ["torso"], "x": [-1.9, -1.1], "y": [wy + 1, sy - 1], "z": [0, 99]}]}})
    biped_clips(k, "beast", {"upper_arm_*": [-14, 0, 14], "lower_arm_*": [-22, 0, 0], "chest": [8, 0, 0], "head": [-10, 0, 0]}, ("claw", "slam"), rest="crouch", feed="gnaw", dead="front", roar=30)
    k.look = {"rim": .28, "eye_shine": .5}
    return k


@monster
def hedge_goblin():
    k = Kit("hedge_goblin", "A hedge goblin: apple green, knee-high, pot-bellied, all ears and grin, in a patched tunic with somebody else's tools. Looks: tinker with a stolen hammer, gardener in a leaf hat, pedlar under a pack, scrumper with an apple sack.", .16)
    H = 16.5
    biped(k, H=H, hip=.36, sh=2.35, shy=.60, fore=(.3, .9), chest=(1.75, 1.35), waist=(1.6, 1.35), hips=(1.6, 1.25), belly=(1.95, 1.75, .45), head=(2.45, 2.75, 2.25), neck_y=H * .63, head_y=H * .80, arm=.33, thick=.95, splay=.8,
          hand=1.0, fingers=3, foot=(1.35, 3.2, .75), toes=3, toe_claw=.3, round=.55)
    std_mats(k, skin="#86a24a", deep="#587030", light="#b3c871", inner="#c58a68", tunic="#8a5a34", tunic_deep="#5c3a22", patch="#4f6a78", patch2="#a8823e", hide="#5b4230", iron="#83817b", rust="#77503a", wood="#6d5032", wrap="#3a2c20", leaf="#5f7f35", leaf_deep="#38521f", apple="#a8372a", sack="#a28b62", eye="#e8b63c", rope="#8a7046")
    for m, kind in (("tunic", "matte"), ("hide", "leather"), ("iron", "metal"), ("wood", "matte"), ("wrap", "leather"), ("leaf", "matte"), ("apple", "matte"), ("sack", "matte"), ("rope", "matte")):
        k.mat(m, kind)
    face(k, crown=.88, nose="bulb", nose_size=(1.15, 1.0), ear="long", ear_len=1.15, ear_up=.10, eye=(.40, .10, .19, .17), jaw=(.90, .32, .96), brow=(.84, .16, .08), tusks=[(.62, .5, .12, True)], cheek=1.08)
    g, u = k.geo, k.u
    hip, wy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    k.bone("sway", [0, hip + .5, 0], "body")
    k.slices("tunic", "tunic", "chest", [(sy + .55, 0, fs, 1.75, 1.25, {"bone": "chest"}), (sy - .9, 0, .25, 2.2, 1.65, {"bone": "chest"}), (wy, 0, .45, 2.2, 2.0, {"bone": "spine"}), (hip - .2, 0, .2, 2.25, 1.85, {"bone": "sway"}), (hip - 2.3, 0, .1, 2.5, 2.0, {"bone": "sway"})], c=.75, two_sided=True, caps=[False, False])
    k.fringe("tunic", hip - 1.6, hip - 2.4)
    k.slices("sleeve_l", "tunic", "upper_arm_l", [(sy + .75, g["sh"] - .1, fs, .85, .95), (sy - 1.4, g["sh"] + .25, fs - .1, .92, .95)], c=.3, two_sided=True, caps=[True, False])
    k.slices("belt", "hide", "body", [(hip + .75, 0, .4, 2.34, 2.05), (hip + .05, 0, .3, 2.36, 2.0)], c=.75)
    k.block("buckle", "iron", "body", [0, hip + .4, 2.45], (.42, .42, .12))
    club(k, "hammer", length=5.2, r0=.18, r1=.2, back=1.1)
    x, y, z = grip_r(k)
    k.block("hammer_head", "iron", "hand_r", [x, y, z + 4.9], (.48, 1.05, .5))
    # leaf hat
    for i in range(8):
        a = math.tau * i / 8
        cx, cz = math.sin(a), math.cos(a)
        k.tube("hat_leaf%d" % i, "leaf", "head", [[cx * .5, hy + hh * 1.18, hz + cz * .5, .9, .08], [cx * hw * 1.0, hy + hh * .95, hz + cz * hd * 1.0, 1.05, .07], [cx * hw * 1.75, hy + hh * (.62 + .08 * (i % 2)), hz + cz * hd * 1.8, .1, .05]], two_sided=True)
    k.tube("hat_stalk", "wood", "head", [[0, hy + hh * 1.1, hz, .2, .2], [.2, hy + hh * 1.45, hz - .2, .16, .16], [.75, hy + hh * 1.62, hz - .3, .14, .14]])
    # pedlar's pack: a frame, a bundle, a pan, a rolled blanket
    k.block("pack", "sack", "chest", [0, sy - .6, -2.6], (1.9, 2.3, 1.1), c=.4)
    k.along("pack_roll", "patchm", "chest", [(-3.1, 0, sy + 2.3, 2.3, .72), (-1.7, 0, sy + 2.3, 2.3, .72)], c=.3)
    k.mat("patchm", "matte", "patch")
    k.tube("pack_pan", "iron", "chest", [[2.0, sy - .2, -2.6, .75, .75], [2.35, sy - .2, -2.6, .75, .75]])
    k.tube("pack_strap_l", "hide", "chest", [[1.1, sy + .8, -1.4, .28, .08], [1.15, sy + .75, 1.0, .28, .08], [1.25, sy - 1.6, 1.95, .28, .08], [1.9, wy + .2, .4, .28, .08]], two_sided=True)
    # sack of apples
    k.slices("sack", "sack", "hand_l", [(g["wrist"][1] - 1.0, g["wrist"][0], g["wrist"][2], .5, .5), (g["wrist"][1] - 1.7, g["wrist"][0], g["wrist"][2], .9, .9), (g["wrist"][1] - 3.0, g["wrist"][0], g["wrist"][2], 1.15, 1.15), (g["wrist"][1] - 3.7, g["wrist"][0], g["wrist"][2], .8, .8)], c=.35, mirror=False)
    k.block("apple", "apple", "hand_r", [x - .2, y + .1, z + .9], (.6, .6, .6), c=.25)
    k.tint("light", .55, ["torso", "jaw", "cheek_*"], z=[.4, 99], soft=.5)
    k.tint("deep", .45, ["skull", "ear_*", "arm_*", "leg_*"], spots={"scale": .9, "min": .62, "seed": 5})
    k.tint("inner", .55, ["nose"], z=[hz + hd * 1.25, 99], soft=.3)
    k.tint("inner", .35, ["cheek_*"])
    k.tint("tunic_deep", .7, ["tunic", "sleeve_*"], spots={"scale": .5, "min": .62, "seed": 2, "stretch": [1, .3, 1]})
    k.tint("patch", 1, ["tunic"], x=[.5, 1.75], y=[wy - .6, wy + .9], z=[0, 9])
    k.tint("patch2", 1, ["tunic"], x=[-2.1, -1.0], y=[hip - 1.5, hip - .5], z=[0, 9])
    k.tint("tunic_deep", .7, ["tunic"], y=[hip - 2.6, hip - 1.8])
    k.tint("leaf_deep", .7, ["hat_leaf*"], spots={"scale": .7, "min": .52, "seed": 3})
    k.tint("rust", .6, mats=["iron"], spots={"scale": .6, "min": .58, "seed": 6})
    k.looks({"tinker": {"parts": ["hammer_*"]}, "gardener": {"parts": ["hat_*"], "colors": {"skin": "#93a552", "tunic": "#5f6d3a", "tunic_deep": "#3d4825", "patch": "#a8703e"}},
             "pedlar": {"parts": ["pack*", "hammer_*"], "colors": {"skin": "#78984c", "tunic": "#7a4a4a", "tunic_deep": "#4e2d2f", "patch": "#b08d4a"}},
             "scrumper": {"parts": ["sack", "apple"], "colors": {"skin": "#8ca13f", "tunic": "#6b5a72", "tunic_deep": "#463a4c", "patch": "#7f9152"}}})
    biped_clips(k, "sneak", {"upper_arm_*": [4, 0, 12], "lower_arm_l": [-20, 0, 0], "lower_arm_r": [-52, 0, 0], "hand_r": [-24, 0, 0], "head": [-4, 0, 0]}, ("chop", "throw"), rest="sit", feed="work", look=16, roar=12)
    return k


@monster
def redcap():
    k = Kit("redcap", "A redcap: a squat, wide-shouldered old murderer no higher than a hip, in iron boots, with a tall cap stiff with what it was dyed in, a grey beard and red-rimmed eyes. Looks: pike, billhook, bareheaded and grizzled.", .18)
    H = 19.0
    biped(k, H=H, hip=.36, sh=3.6, shy=.64, fore=(.9, 2.0), chest=(2.9, 1.9), waist=(2.5, 1.7), hips=(2.3, 1.6), belly=(2.6, 2.0, .3), head=(2.0, 2.4, 2.1), neck_y=H * .67, head_y=H * .79, arm=.40, thick=1.2, splay=.9, hand=1.35, claw=.5, fingers=4,
          foot=(1.45, 2.9, .95), foot_mat="iron", trouser="hide")
    std_mats(k, skin="#8d6f5a", deep="#5c4336", light="#b08f76", inner="#9a4a3c", hide="#3d3028", hide_deep="#241b16", cap="#5c1a15", cap_deep="#2e0d0b", iron="#55545a", rust="#5f3524", beard="#9a948a", beard_deep="#5e5953", wood="#46352a", wrap="#2a201a", eye="#d8432a", tooth="#b7a97e")
    for m, kind in (("hide", "leather"), ("cap", "matte"), ("iron", "metal"), ("beard", "hair"), ("wood", "matte"), ("wrap", "leather")):
        k.mat(m, kind)
    face(k, crown=.72, nose="hook", nose_size=(1.25, 1.35), ear="long", ear_len=.55, ear_up=.35, eye=(.42, .05, .17, .11), jaw=(.90, .40, 1.05), brow=(.96, .34, .24), tusks=[(.55, .7, .15, True)], cheek=1.08)
    g = k.geo
    hip, wy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    k.bone("sway", [0, hy + hh * .9, hz - .4], "head")
    k.slices("cap", "cap", "head", [(hy + hh * 3.1, 0, hz - 2.7, .35, .35, {"bone": "sway"}), (hy + hh * 2.4, 0, hz - 1.5, .95, .95, {"bone": "sway"}), (hy + hh * 1.5, 0, hz - .4, 1.65, 1.65, {"bone": "sway"}), (hy + hh * .62, 0, hz - .05, hw * 1.12, hd * 1.10), (hy + hh * .36, 0, hz - .05, hw * 1.18, hd * 1.16)], c=.7, two_sided=True, caps=[True, False])
    bx, by, bz = 0, hy - hh * .52, hz + hd * .62
    k.slices("beard", "beard", "jaw", [(by, bx, bz - .3, hw * .95, hd * .55), (by - 1.6, 0, bz + .1, hw * .92, hd * .42), (by - 4.2, 0, bz + .1, hw * .55, hd * .22)], c=.4, two_sided=True)
    k.fringe("beard", by - 1.6, by - 4.4)
    skirt(k, "coat", "hide", "chest", sy + .6, hip - 2.6, 2.9, 1.95, 2.9, 2.2, fs * .9, .1, hem=.25, bone2="body", mid=(2.95, 2.2))
    k.slices("belt", "wrap", "body", [(hip + 1.5, 0, .2, 2.95, 2.25), (hip + .5, 0, .15, 2.95, 2.25)], c=.8)
    k.block("buckle", "iron", "body", [0, hip + 1.0, 2.4], (.55, .55, .15))
    k.slices("boot_l", "iron", "leg_l1", [(4.6, g["hx"] * 1.12, -.1, 1.1, 1.25), (1.0, g["hx"] * 1.12, -.1, 1.0, 1.2)], c=.35)
    spear(k, "pike", length=21.0, head=3.4)
    axe(k, "bill", length=9.0, s=1.0)
    k.tint("deep", .5, ["skull", "arm_*", "torso"], spots={"scale": .8, "min": .55, "seed": 5})
    k.tint("inner", .6, ["nose"], z=[hz + hd * 1.1, 99], soft=.4)
    k.tint("cap_deep", .85, ["cap"], spots={"scale": 1.1, "min": .5, "seed": 3})
    k.tint("cap", .8, ["beard", "coat"], spots={"scale": .8, "min": .72, "seed": 8})
    k.tint("cap", .7, ["brow", "skull"], y=[hy + hh * .1, 99], spots={"scale": .5, "min": .62, "seed": 4, "stretch": [1, .3, 1]})
    k.tint("beard_deep", .7, ["beard"], spots={"scale": .5, "min": .5, "seed": 2, "stretch": [1, .2, 1]})
    k.tint("hide_deep", .6, ["coat"], spots={"scale": 1.0, "min": .55, "seed": 2})
    k.tint("rust", .7, mats=["iron"], spots={"scale": .8, "min": .5, "seed": 6})
    k.looks({"pike": {"parts": ["cap", "pike_*"]}, "bill": {"parts": ["cap", "bill_*"], "colors": {"beard": "#5b4a3c", "beard_deep": "#33281f", "skin": "#7f6656"}}, "bare": {"parts": ["bill_*"], "colors": {"skin": "#96796a", "beard": "#b8b2a6", "beard_deep": "#7a756c"}}})
    biped_clips(k, "man", {"upper_arm_*": [4, 0, 12], "lower_arm_l": [-26, 0, 0], "lower_arm_r": [-48, 0, 0], "hand_r": [-26, 0, 0], "chest": [4, 0, 0]}, ("chop", "thrust"), rest="sit", feed="gnaw", roar=18)
    k.look = {"eye_shine": .4}
    return k


def giant(sid, doc, extra, colors, looks, H=100.0, beard=True, **o):
    k = Kit(sid, doc, 1.0)
    P = dict(H=H, hip=.44, sh=14.5, shy=.755, fore=(2.4, 5.0), chest=(12.6, 8.2), waist=(10.2, 7.2), hips=(10.2, 7.0), belly=(11.2, 8.4, 1.6), head=(6.8, 8.2, 7.2), neck_y=H * .79, arm=.40, thick=1.32, splay=.75, hipx=5.7, hand=1.3, fingers=4,
             foot=(1.35, 2.7, .75), toes=4, arm_r=(1.0, .76, 1.0, .66), leg_r=(1.3, .95, 1.12, .8), round=.5)
    P.update(o)
    biped(k, **P)
    std_mats(k, **dict(dict(hide="#5a4838", hide_deep="#34281e", fur="#6a5a48", hair="#5f594f", hair_deep="#3b3630", wood="#53402c", wrap="#2c2119", iron="#64635f", rust="#5f3d28", rope="#75624a", rock="#6f6d66", rock_deep="#4a4842"), **colors))
    for m, kind in (("hide", "leather"), ("fur", "hair"), ("hair", "hair"), ("wood", "matte"), ("wrap", "leather"), ("iron", "metal"), ("rope", "matte"), ("rock", "matte")):
        k.mat(m, kind)
    k.finish["hair"] = k.finish["fur"] = {"grain": .22, "streak": 4, "top": .08, "under": .16, "edge": 0}
    face(k, crown=.84, nose="broad", nose_size=(1.15, .95), ear="round", eye=(.40, .10, .15, .09), jaw=(.92, .42, 1.02), brow=(.90, .30, .20), cheek=1.02, teeth=True)
    g = k.geo
    hip, wy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    k.bone("sway", [0, hip, 0], "body")
    if beard:
        by, bz = hy - hh * .42, hz + hd * .55
        k.slices("beard", "hair", "jaw", [(by, 0, bz - 1, hw * 1.02, hd * .66), (by - 7, 0, bz + 1.5, hw * 1.0, hd * .55), (by - 19, 0, bz + 1.5, hw * .5, hd * .26)], c=1.8, two_sided=True)
        k.fringe("beard", by - 8, by - 20)
        k.cut("beard", z=[bz + hd * .2, 99], ax=[0, hw * .42], y=[hy - hh * .66, 999])
    k.slices("hair", "hair", "head", [(hy + hh * .92, 0, hz - hd * .42, hw * .62, hd * .45), (hy + hh * .74, 0, hz - hd * .36, hw * .84, hd * .70), (hy + hh * .42, 0, hz - hd * .32, hw * 1.03, hd * .82), (hy - hh * .1, 0, hz - hd * .30, hw * 1.16, hd * .92), (hy - hh * 1.6, 0, hz - hd * .75, hw * 1.12, hd * .6)], c=2.0, two_sided=True, caps=[True, False])
    k.cut("hair", z=[hz + hd * .10, 99], y=[0, 999])
    k.fringe("hair", hy - hh * .5, hy - hh * 1.7)
    skirt(k, "kilt", "hide", "body", hip + 4, hip - 17, 11.0, 8.2, 12.2, 9.2, .6, .3, hem=.4, bone2="sway")
    k.slices("belt", "rope", "body", [(hip + 5.2, 0, 1.0, 11.4, 8.7), (hip + 2.0, 0, .9, 11.5, 8.7)], c=3.4)
    extra(k, g)
    k.tint("light", .45, ["torso"], z=[4, 99], y=[hip, sy - 3], soft=4)
    k.tint("deep", .5, ["torso", "arm_*", "leg_*", "skull"], spots={"scale": 5.0, "min": .57, "seed": 5})
    k.tint("hair_deep", .7, ["hair", "beard"], spots={"scale": 1.5, "min": .5, "seed": 2, "stretch": [1, .2, 1]})
    k.tint("hide_deep", .6, ["kilt"], spots={"scale": 3.2, "min": .52, "seed": 2})
    k.tint("rust", .6, mats=["iron"], spots={"scale": 2, "min": .5, "seed": 6})
    k.looks(looks)
    biped_clips(k, "heavy", {"upper_arm_*": [3, 0, 8], "lower_arm_*": [-14, 0, 0], "hand_r": [-10, 0, 0]}, ("slam", "sweep"), rest="sit", feed="gnaw", dead="front", roar=20)
    k.look = {"rim": .2}
    return k


@monster
def stone_giant():
    def extra(k, g):
        club(k, "menhir", length=40.0, s=1.0, r0=1.5, r1=4.2, mat="rock", back=6)
        x, y, z = grip_r(k)
        k.block("boulder", "rock", "hand_r", [x, y - 4, z + 3], (7, 6, 6.5), c=2.4)
        for i, (px, py) in enumerate(((9, 7), (13.0, 2), (5.5, 10))):
            k.block("slab%d_l" % i, "rock", "chest", [px, g["sy"] + 2.5 - i * .5, g["fs"] - 3.5 - i], (3.6 - i * .4, 2.0, 4.2), rot=[-14, 12, -18], c=.8)
        k.tint("rock", .75, ["torso", "arm_*", "leg_*"], spots={"scale": 4.2, "min": .60, "seed": 14})
        k.tint("rock_deep", .7, ["torso", "arm_*", "leg_*", "skull"], spots={"scale": 2.6, "min": .74, "seed": 9, "kind": "cells"})
        k.tint("rock_deep", .6, ["menhir_*", "boulder", "slab*"], spots={"scale": 2.4, "min": .52, "seed": 3})
        k.tint("lichen", .8, ["menhir_*", "slab*", "torso", "arm_*"], n=[0, 1, 0], nmin=.3, spots={"scale": 2.4, "min": .55, "seed": 4})
    return giant("stone_giant", "A stone giant, six metres of grey pass: slabs lie across its shoulders where the scree settled while it slept, its beard has gone to gravel and lichen, and it carries a standing stone. Looks: menhir, thrower with a boulder, elder with a white beard.",
                 extra, dict(skin="#7f7d76", deep="#56544f", light="#a3a096", inner="#7b6a62", eye="#c9c2a4", lichen="#8a8a52", hair="#77756c", hair_deep="#4d4b45"),
                 {"menhir": {"parts": ["menhir_*", "slab*"]}, "thrower": {"parts": ["boulder", "slab*"], "colors": {"skin": "#87796a", "deep": "#5b4f44", "light": "#ab9c89"}}, "elder": {"parts": ["menhir_*"], "colors": {"hair": "#bdb9ad", "hair_deep": "#8a877c"}}})


@monster
def frost_giant():
    def extra(k, g):
        axe(k, "axe", length=34.0, s=1.0, big=2.6, double=True)
        k.tube("axe_thick", "wood", "hand_r", [[grip_r(k)[0], grip_r(k)[1], grip_r(k)[2] - 8, .9, .9], [grip_r(k)[0], grip_r(k)[1], grip_r(k)[2] + 34, .85, .85]])
        skirt(k, "mantle", "fur", "chest", g["sy"] + 8, g["sy"] - 12, 8.0, 6.6, 18.2, 10.6, g["fs"] - .5, g["fs"] - .8, hem=.5)
        k.cut("mantle", z=[g["fs"] + 5, 99], ax=[0, 4.5])
        for i, (x, l) in enumerate(((6.4, 12), (5.0, 7))):
            k.tube("horn%d_l" % i, "horn", "head", [[x, g["hy"] + 4.5 - i * 2, g["hz"] - 1, 1.6 - .5 * i, 1.6 - .5 * i], [x + 5, g["hy"] + 7 - i, g["hz"], 1.3 - .4 * i, 1.3 - .4 * i], [x + 6.5, g["hy"] + 7 + l, g["hz"] + 2, .15, .15]])
        k.mat("horn", "matte")
        for i in range(5):
            k.tube("icicle%d" % i, "ice", "jaw", [[-4 + 2 * i, g["hy"] - 9 - (i % 2) * 2, g["hz"] + 7.8, .75, .6], [-4 + 2 * i, g["hy"] - 15 - (i % 2) * 4, g["hz"] + 7.6, .08, .08]])
        k.mat("ice", "metal")
        k.tint("frost", .8, ["hair", "beard", "mantle"], n=[0, 1, .3], nmin=.1, spots={"scale": 2.0, "min": .5, "seed": 11})
        k.tint("frost", .55, ["torso", "arm_*", "skull", "brow"], n=[0, 1, 0], nmin=.15, spots={"scale": 2.4, "min": .45, "seed": 12})
    return giant("frost_giant", "A frost giant: blue-grey and broad, horned, icicles in its beard, a white bearskin over its shoulders and a double axe. Looks: reaver, chieftain with a black beard, young and bare.",
                 extra, dict(skin="#7e93a3", deep="#556878", light="#a8bccb", inner="#6d7f94", eye="#9fd8ee", fur="#c4c6c2", hair="#b7bdc2", hair_deep="#7f878e", horn="#4b4640", ice="#a9cfe0", frost="#dfe9ee", iron="#5b6670", hide="#4b423c"),
                 {"reaver": {"parts": ["axe_*", "mantle", "horn*", "icicle*"]}, "chieftain": {"parts": ["axe_*", "mantle", "horn*", "icicle*"], "colors": {"hair": "#2f3338", "hair_deep": "#17191c", "fur": "#6b6560", "skin": "#8b9aa5"}},
                  "young": {"parts": ["axe_*", "horn1*"], "colors": {"skin": "#8aa3b5", "hair": "#8f7a52", "hair_deep": "#5f4f33"}}}, H=104.0)


@monster
def chalk_giant():
    def extra(k, g):
        club(k, "cudgel", length=42.0, s=1.0, r0=1.3, r1=3.4, mat="chalk", studs=9, stud_mat="chalk", back=6)
        k.mat("chalk", "matte", grain=.08)
        k.mat("turf", "hair", grain=.26, streak=2)
        skirt(k, "turf_mane", "turf", "chest", g["sy"] + 7.5, g["sy"] - 7, 8.4, 6.4, 17.0, 9.6, g["fs"] - .6, g["fs"] - 1.2, hem=.6)
        k.slices("turf_cap", "turf", "head", [(g["hy"] + 8.8, 0, g["hz"] - 1, 4.4, 4.6), (g["hy"] + 5.6, 0, g["hz"] - .4, 7.1, 7.3), (g["hy"] + 2.4, 0, g["hz"] - .4, 7.4, 7.6)], c=2.2, two_sided=True, caps=[True, False])
        k.fringe("turf_cap", g["hy"] + 5, g["hy"] + 2.4)
        # the lines men scoured: ribs, a belt, the rings of the eyes, in cut turf round bare chalk
        for i in range(4):
            y = g["chest_y"] + 5 - i * 4.4
            k.tint("cut", .9, ["torso"], y=[y - .8, y + .8], ax=[1.6, 9.5 - i], z=[2, 99])
        k.tint("cut", .9, ["torso"], ax=[0, .8], y=[g["waist_y"], g["sy"] - 3], z=[2, 99])
        k.tint("cut", .8, ["arm_*", "leg_*"], y=[g["elbow"][1] - 1, g["elbow"][1] + 1])
        k.tint("turf", .95, ["torso", "arm_*", "leg_*"], n=[0, 1, -.3], nmin=.3, spots={"scale": 3.2, "min": .44, "seed": 7})
        k.tint("turf_deep", .7, ["turf_*"], spots={"scale": 1.6, "min": .5, "seed": 3})
        k.tint("daisy", 1, ["turf_*"], spots={"scale": 1.5, "min": .82, "seed": 5, "kind": "cells"})
    k = giant("chalk_giant", "The chalk giant: the white figure off the hillside, got up. Bare chalk with the lines men scoured in it still showing green, turf and daisies on its head and shoulders, a great knotted club. Looks: scoured, overgrown.",
              extra, dict(skin="#cfcbbb", deep="#a7a28f", light="#e4e0d2", inner="#b5ab95", eye="#3f5a2c", pupil="#1c2612", chalk="#d6d2c2", turf="#5f7a35", turf_deep="#3f5624", cut="#6a8240", daisy="#ece7d2", socket="#54633a", maw="#3b4428", tooth="#c9c4ae"),
              {"scoured": {"parts": ["cudgel_*", "turf_cap"]}, "overgrown": {"parts": ["cudgel_*", "turf_cap", "turf_mane"], "colors": {"skin": "#b9b69f", "light": "#cfccb6", "deep": "#8b8a6b"}}}, H=112.0, beard=False)
    k.parts = [p for p in k.parts if p["name"] not in ("hair",)]
    return k


@monster
def yeti():
    k = Kit("yeti", "A yeti: a great white shag of fur with a dark bare face, ape-armed, shy small eyes under a heavy brow and short ice-blue horns. Looks: snow, old ivory, storm grey.", .5)
    H = 44.0
    biped(k, H=H, hip=.36, sh=7.4, shy=.73, fore=(2.2, 5.2), chest=(6.2, 4.8), waist=(5.2, 4.2), hips=(5.2, 4.0), belly=(5.8, 4.8, .8), head=(3.3, 3.9, 3.5), neck_y=H * .765, head_y=H * .83, arm=.47, thick=1.65, splay=1.2, hipx=2.9, hand=2.3, claw=.8, fingers=4,
          foot=(1.9, 3.4, .9), toes=4, trunk="fur", sleeve="fur", trouser="fur", arm_r=(1.05, .84, 1.05, .72), leg_r=(1.3, 1.0, 1.15, .9))
    std_mats(k, skin="#5a6069", deep="#3b4048", light="#7f868e", inner="#6d7078", eye="#5fa7c9", fur="#c9cdd0", fur_deep="#929ba3", fur_pale="#e6e9ea", horn="#6f8796", claw="#3a3f46", tooth="#d5cdb2")
    k.mat("fur", "hair", grain=.2, streak=4)
    k.mat("horn", "matte")
    face(k, crown=.70, nose="broad", nose_size=(.8, 1.0), ear="none", eye=(.40, .10, .14, .10), jaw=(.92, .44, 1.02), brow=(.92, .30, .20), tusks=[(.55, .9, .22, False)], cheek=1.02)
    g = k.geo
    hip, wy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    k.bone("sway", [0, sy, fs], "chest")
    k.slices("hood", "fur", "head", [(hy + hh * 1.12, 0, hz - hd * .25, hw * .75, hd * .70), (hy + hh * .72, 0, hz - hd * .12, hw * 1.24, hd * 1.12), (hy, 0, hz - hd * .30, hw * 1.42, hd * 1.06), (hy - hh * 1.35, 0, hz - hd * .35, hw * 1.55, hd * 1.15)], c=1.3, two_sided=True, caps=[True, False])
    k.cut("hood", z=[hz + hd * .30, 99], y=[hy - hh * .95, hy + hh * .52], ax=[0, hw * 1.05])
    k.fringe("hood", hy - hh * .7, hy - hh * 1.4)
    skirt(k, "ruff", "fur", "sway", sy + 3.6, sy - 6.5, 4.6, 3.8, 9.0, 6.0, fs, fs - .3, hem=.6)
    skirt(k, "flank", "fur", "chest", sy - 4, wy - 3, 6.6, 5.2, 6.8, 5.6, .4, .4, hem=.6, bone2="spine")
    skirt(k, "rump", "fur", "body", hip + 3.5, hip - 5, 6.0, 5.0, 6.6, 5.4, .4, 0, hem=.65)
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wy2, wz = g["wrist"]
    skirt(k, "shag_l", "fur", "upper_arm_l", ay + 1, ey - 2.5, 2.4, 2.5, 2.7, 2.8, az, ez, hem=.6, x=(ax + ex) / 2)
    skirt(k, "cuff_l", "fur", "lower_arm_l", ey - 1, wy2 - 1.8, 2.0, 2.2, 2.7, 2.8, ez, wz, hem=.7, x=(wx + ex) / 2)
    skirt(k, "gaiter_l", "fur", "leg_l1", g["knee"] + .5, 1.0, 2.0, 2.3, 2.5, 2.7, 0, 0, hem=.7, x=g["hx"] * 1.12)
    k.tube("horn_l", "horn", "head", [[hw * .75, hy + hh * .75, hz + .2, .75, .75], [hw * 1.35, hy + hh * 1.05, hz + .4, .6, .6], [hw * 1.5, hy + hh * 1.6, hz + 1.1, .1, .1]])
    k.tint("fur_deep", .75, mats=["fur"], spots={"scale": 1.6, "min": .52, "seed": 2, "stretch": [1, .3, 1]})
    k.tint("fur_pale", .8, mats=["fur"], n=[0, 1, .2], nmin=.2, spots={"scale": 1.4, "min": .4, "seed": 6})
    k.tint("deep", .5, ["skull", "palm_*", "finger*"], spots={"scale": 1.2, "min": .55, "seed": 5})
    k.coats = {"snow": {}, "ivory": {"colors": {"fur": "#c8bd9f", "fur_deep": "#93876a", "fur_pale": "#ded6bd", "skin": "#6b5a4c", "horn": "#5b5146"}}, "storm": {"colors": {"fur": "#6d7680", "fur_deep": "#474f59", "fur_pale": "#8d969e", "skin": "#3f454d"}}}
    biped_clips(k, "heavy", {"upper_arm_*": [-2, 0, 11], "lower_arm_*": [-18, 0, 0]}, ("claw", "slam"), rest="sit", feed="gnaw", dead="back", roar=26)
    k.look = {"rim": .2}
    return k
