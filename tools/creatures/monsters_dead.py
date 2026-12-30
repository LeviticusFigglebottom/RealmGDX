"""The dead that walk: ghouls, drowned, bog bodies, mummies, wights, draugar, soldiers, the lich and the plague lord."""
from monster_kit import *                                           # noqa: F401,F403

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


MATS = (("rag", "matte"), ("hide", "leather"), ("iron", "metal"), ("mail", "metal"), ("gold", "metal"), ("wood", "matte"), ("wrap", "leather"), ("bone", "matte"), ("hair", "hair"), ("rope", "matte"), ("glow", "glow"))


def corpse(sid, doc, colors, H=27.5, eye="glow", skull=None, **o):
    """A dead person: a villager's height and joints, dried or bloated, with ribs that show and a jaw that hangs."""
    k = Kit(sid, doc, o.pop("texel", .25))
    P = dict(H=H, hip=.47, sh=3.75, shy=.765, fore=(.5, 1.3), chest=(2.75, 1.75), waist=(1.75, 1.2), hips=(2.15, 1.4), head=(1.62, 2.05, 1.8), arm=.325, thick=.72, splay=.5, hand=1.02, claw=.5, fingers=4, foot=(.85, 2.0, .55), toes=4, round=.42,
             arm_r=(1.0, .78, .86, .6), leg_r=(1.3, .95, .98, .68))
    P.update(o)
    biped(k, **P)
    std_mats(k, **dict(dict(rag="#4c4a44", rag_deep="#2c2a27", rag_pale="#6a675e", hide="#463628", hide_deep="#271d15", iron="#5d5a55", mail="#484b50", mail_deep="#1e1f22", ring="#777b82", gold="#9c7c38", wood="#463729", wrap="#2c221a", bone="#a59d86",
                            hair="#5a554a", hair_deep="#35312a", rope="#6f5f42", rust="#6a4329", glow="#7cc4e8", eye="#d8d2b2", wound="#4a1f1a"), **colors))
    for m, kind in MATS:
        k.mat(m, kind)
    k.finish["hair"] = {"grain": .22, "streak": 4, "top": .06, "under": .2, "edge": 0}
    k.finish["glow"] = {"grain": 0, "top": 0, "under": 0, "edge": 0}
    face(k, **dict(dict(crown=.92, nose="none", ear="round", eye=(.43, .06, .15, .10), eye_mat=eye, jaw=(.76, .38, .94), brow=(.86, .20, .12), cheek=.94, front=.84), **(skull or {})))
    if eye == "glow":                                    # a lamp in a dark socket, not a lit window
        x, y, z, w, h = k.geo["eye"]
        k.tint("socket", 1, ["eye_*"], ax=[x + w * .35, 99])
        k.tint("socket", 1, ["eye_*"], ax=[0, x - w * .55])
    g = k.geo
    k.bone("sway", [0, g["hip"], 0], "body")
    k.tint("deep", .6, ["torso", "arm_*", "leg_*", "skull", "jaw", "neck"], spots={"scale": 1.3, "min": .55, "seed": 5})
    k.tint("light", .4, ["torso", "arm_*", "leg_*", "skull", "cheek_*", "brow"], spots={"scale": .9, "min": .66, "seed": 11})
    for i in range(5):                                   # ribs, dark between
        y = g["chest_y"] + 1.35 - i * .8
        k.tint("deep", .85, ["torso"], y=[y - .2, y + .14], ax=[.45, g["cw"] * .95], z=[-.4, 99])
    k.tint("deep", .6, ["torso"], ax=[0, .28], y=[g["waist_y"], g["sy"] - .8], z=[.5, 99])
    k.tint("deep", .7, ["palm_*", "finger*", "toe*", "foot_*"], spots={"scale": .6, "min": .4, "seed": 9})
    return k


def ragged(k, name, mat="rag", y0=None, y1=None, w=None, hem=.45, bone2="sway", **kw):
    """A long torn shift from the shoulders to about the knee."""
    g = k.geo
    y0 = y0 or g["sy"] + .75
    y1 = y1 or g["hip"] - 5.5
    w = w or 1.0
    k.slices(name, mat, "chest", [(y0, 0, g["fs"] * .9, g["sh"] * .72, g["cd"] * 1.0, {"bone": "chest"}), (g["sy"] - .6, 0, g["fs"] * .8, g["sh"] * .98, g["cd"] * 1.22, {"bone": "chest"}), (g["waist_y"], 0, .15, g["ww"] * 1.32 * w, g["wd"] * 1.4 * w, {"bone": "spine"}),
                                  (g["hip"], 0, .05, g["pw"] * 1.2 * w, g["pd"] * 1.3 * w, {"bone": "body"}), (y1, 0, 0, g["pw"] * 1.35 * w, g["pd"] * 1.6 * w, {"bone": bone2})], c=.9, two_sided=True, caps=[False, False], **kw)
    k.fringe(name, lerp(y1, y0, hem), y1 - .01)
    k.tint(mat + "_deep", .6, [name], spots={"scale": 1.3, "min": .5, "seed": 11})
    k.tint(mat + "_deep", .6, [name], y=[0, y1 + 3.5], soft=2.0)


def sleeves(k, name, mat, end=.6, hem=.4):
    g = k.geo
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    ua = g["ua"]
    b = lerp(ay, ey, end * 2) if end <= .5 else lerp(ey, g["wrist"][1], end * 2 - 1)
    rings = [(ay + ua * 1.05, ax - .1, az, ua * .95, ua * 1.05, {"bone": "upper_arm_l"}), (ay - ua * .6, ax + .12, az, ua * 1.32, ua * 1.4, {"bone": "upper_arm_l"})]
    if end > .5:
        rings.append((ey, ex, ez, ua * 1.25, ua * 1.3, {"bone": "upper_arm_l"}))
    rings.append((b, ex, lerp(ez, g["wrist"][2], max(0, end * 2 - 1)), ua * 1.35, ua * 1.45, {"bone": "lower_arm_l" if end > .5 else "upper_arm_l"}))
    k.slices(name, mat, "upper_arm_l", rings, c=.3, two_sided=True, caps=[True, False])
    if hem:
        k.fringe([name[:-1] + "*"], lerp(b, ay, hem), b - .01)


def mailcoat(k, name="mail", hem=3.6):
    """A shirt of rusted rings to the thigh, its hem eaten away."""
    g = k.geo
    k.slices(name, "mail", "chest", [(g["sy"] + .9, 0, g["fs"] * .8, g["sh"] * .74, g["cd"] * 1.05, {"bone": "chest"}), (g["sy"] - .5, 0, g["fs"] * .8, g["sh"] * 1.0, g["cd"] * 1.32, {"bone": "chest"}), (g["waist_y"], 0, .1, g["cw"] * 1.0, g["cd"] * 1.12, {"bone": "spine"}),
                                     (g["hip"] - hem, 0, .05, g["pw"] * 1.38, g["pd"] * 1.55, {"bone": "body"})], c=.9, two_sided=True, caps=[False, False])
    sleeves(k, name + "_sleeve_l", "mail", .5, .15)
    ps = [name, name + "_sleeve_*"]
    k.tint("mail_deep", .85, ps, spots={"scale": 2, "max": .25, "min": -1, "kind": "weave"})
    k.tint("ring", .6, ps, spots={"scale": 2, "min": .75, "kind": "weave"})
    k.tint("rust", .8, ps, y=[0, g["hip"] - hem + 2.4], soft=1.4, spots={"scale": 1.0, "min": .4, "seed": 17})
    k.tint("rust", .6, ps, spots={"scale": 1.1, "min": .62, "seed": 8})
    k.cut([name], y=[0, g["hip"] - hem + 1.0], spots={"scale": .8, "min": .46, "seed": 12, "stretch": [1, .35, 1]})


def longhair(k, name="hair", y1=None, mat="hair", w=1.0):
    # it grows out of the brow: a cap that reaches past the forehead stands off it, and from below one sees the sky between
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    y1 = y1 or hy - hh * 2.2
    k.slices(name, mat, "head", [(hy + hh * .94, 0, hz - hd * .40, hw * .60, hd * .44), (hy + hh * .76, 0, hz - hd * .34, hw * .84, hd * .68), (hy + hh * .42, 0, hz - hd * .30, hw * 1.05, hd * .80), (hy - hh * .2, 0, hz - hd * .28, hw * 1.14, hd * .92), (y1, 0, hz - hd * .85, hw * 1.15 * w, hd * .5)], c=hw * .35, two_sided=True, caps=[True, False])
    k.cut(name, z=[hz + hd * .12, 99], y=[0, 999])
    k.fringe(name, hy - hh * .5, y1 - .1)
    k.tint(mat + "_deep", .7, [name], spots={"scale": .5, "min": .48, "seed": 2, "stretch": [1, .2, 1]})


def helm(k, name="helm", kind="nasal", mat="iron"):
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    top = 1.62 if kind == "spike" else 1.22
    k.slices(name, mat, "head", [(hy + hh * top, 0, hz - hd * .08, hw * .30, hd * .30), (hy + hh * .92, 0, hz - hd * .06, hw * .88, hd * .88), (hy + hh * .42, 0, hz - hd * .02, hw * 1.12, hd * 1.10), (hy + hh * .28, 0, hz - hd * .02, hw * 1.15, hd * 1.13)], c=hw * .42, two_sided=True, caps=[True, False])
    if kind in ("nasal", "spike"):
        k.tube(name + "_nasal", mat, "head", [[0, hy + hh * .40, hz + hd * 1.12, .22, .10], [0, hy - hh * .16, hz + hd * 1.18, .18, .09]], up=[0, 0, 1])
    k.slices(name + "_band", mat, "head", [(hy + hh * .50, 0, hz - hd * .02, hw * 1.18, hd * 1.16), (hy + hh * .30, 0, hz - hd * .02, hw * 1.19, hd * 1.17)], c=hw * .42)
    k.tint("rust", .75, [name + "*"], spots={"scale": .8, "min": .52, "seed": 6})


def crown(k, name="crown", mat="gold", points=8, up=1.5):
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    y = hy + hh * .52
    k.slices(name, mat, "head", [(y + .55, 0, hz - .05, hw * 1.14, hd * 1.12), (y - .2, 0, hz - .05, hw * 1.16, hd * 1.14)], c=hw * .4)
    for i in range(points):
        a = math.tau * (i + .5) / points
        x, z = math.sin(a) * hw * 1.1, hz + math.cos(a) * hd * 1.08
        h = up * (1.25 if i in (0, points - 1) else .8 + .3 * (i % 2))
        k.tube(name + "_p%d" % i, mat, "head", [[x, y + .3, z, .26, .14], [x * 1.06, y + .3 + h * .5, z + math.cos(a) * .1, .2, .12], [x * 1.1, y + .3 + h, z + math.cos(a) * .15, .04, .04]])


def shield(k, name="shield", r_=3.2, mat="wood", boss="iron"):
    g = k.geo
    x, y, z = g["wrist"][0] + 1.0, g["wrist"][1] + 1.2, g["wrist"][2] + .2
    k.block(name + "_board", mat, "lower_arm_l", [x, y, z], (r_, r_, .22), rot=[0, 90, 0], c=r_ * .58, mirror=False)
    k.block(name + "_rim", boss, "lower_arm_l", [x - .02, y, z], (r_ * 1.05, r_ * 1.05, .13), rot=[0, 90, 0], c=r_ * .6, mirror=False)
    k.block(name + "_boss", boss, "lower_arm_l", [x + .4, y, z], (r_ * .28, r_ * .28, .4), rot=[0, 90, 0], c=r_ * .14, taper=.6, mirror=False)


@monster
def ghoul():
    k = corpse("ghoul", "A ghoul: grey-green, starved to cord and rib, long arms and digging claws, a dog's jut to its jaw and lamp-pale eyes. It goes bent over and lopes. Looks: bare, shrouded, bloated with a burst belly.",
               dict(skin="#76806a", deep="#434b3d", light="#9da58c", inner="#8d5a4e", eye="#e6dc9a", pupil="#1a1610", claw="#2a231c", tooth="#c2b588", gut="#5e2a22"),
               eye="eye", fore=(3.2, 6.0), neck_y=21.0, head_y=22.6, arm=.47, claw=1.35, grip=False, splay=1.0, foot=(.85, 2.4, .5), toe_claw=.7, head=(1.65, 1.9, 1.95), beast_legs=True, hand=1.2,
               skull=dict(crown=.62, ear="long", ear_len=.55, ear_up=.35, eye=(.48, .06, .17, .11), jaw=(.90, .50, 1.14), snout=.6, tusks=[(.55, .55, .13, True), (.62, .6, .13, False)], cheek=1.0))
    g = k.geo
    k.mat("gut", "matte")
    for i in range(6):
        t = i / 5
        k.block("spine%d" % i, "skin", "chest" if i < 4 else "spine", [0, lerp(g["sy"] + .5, g["waist_y"] + .3, t), lerp(g["fs"] - 1.75, -1.35, t)], (.3, .4, .34), rot=[-30, 0, 0], taper=.4)
    k.tint("deep", .6, ["spine*"])
    skirt(k, "loin", "rag", "body", g["hip"] + .8, g["hip"] - 3.6, 2.3, 1.55, 2.4, 1.8, hem=.7, bone2="sway")
    ragged(k, "shroud", y1=g["hip"] - 4.5)
    k.cut("shroud", x=[.3, 9], y=[g["sy"] - 3.0, 99])
    k.cut("shroud", spots={"scale": 1.0, "min": .66, "seed": 3, "kind": "cells"})
    k.slices("paunch", "skin", "spine", [(g["waist_y"] + 2.6, 0, 1.0, 1.7, 1.2), (g["waist_y"] + .6, 0, 1.25, 2.4, 2.1), (g["waist_y"] - 1.4, 0, 1.0, 2.0, 1.7)], c=.8)
    k.tint("gut", .9, ["paunch"], ball={"at": [.4, g["waist_y"] + .3, 3.3], "r": [1.1, 1.5, 1.2]}, soft=.4)
    k.tint("wound", .5, ["jaw", "maw", "teeth_*", "palm_*", "finger*"], spots={"scale": .6, "min": .5, "seed": 8})
    k.looks({"bare": {"parts": ["loin"]}, "shrouded": {"parts": ["shroud"], "colors": {"skin": "#6d7472", "deep": "#3c4345", "light": "#949c96"}}, "bloated": {"parts": ["loin", "paunch"], "colors": {"skin": "#7f8359", "deep": "#4b4d32", "light": "#a6a97b"}}})
    biped_clips(k, "beast", {"upper_arm_*": [-10, 0, 9], "lower_arm_*": [-26, 0, 0], "hand_*": [-6, 0, 0], "head": [-8, 0, 0]}, ("claw", "bite"), rest="crouch", feed="gnaw", dead="back", roar=34)
    k.look = {"rim": .25, "eye_shine": .8}
    return k


@monster
def ash_ghoul():
    k = corpse("ash_ghoul", "An ash ghoul: a body cast in the ash that buried its village, cracked where it has moved and still red in the cracks. Looks: cast, crusted.",
               dict(skin="#6b6763", deep="#3d3a38", light="#928d86", inner="#7c4a38", glow="#ff7a2a", ember="#ff7a2a", ash="#a29d95", claw="#2a2624", dark="#1f1b1a"), fore=(1.6, 2.8), arm=.36, claw=.8, grip=False, thick=.86, waist=(2.0, 1.4),
               skull=dict(ear="none", jaw=(.80, .46, .98)))
    g = k.geo
    k.mat("ember", "glow", grain=.2, top=0, under=0, edge=0)
    # the fire inside shows where the cast has broken: slivers of ember just under the skin
    for i, (b, x, y, z, w, h) in enumerate((("chest", .6, g["chest_y"] + .6, g["cd"] + .3, .5, 1.6), ("chest", -1.3, g["chest_y"] - .8, g["cd"] - .02, .35, .9), ("spine", .2, g["waist_y"], g["wd"] - .02, .7, .3), ("chest", 0, g["sy"] - 1, -g["cd"] + .55, .3, 2.2))):
        k.block("crack%d" % i, "ember", b, [x, y, z], (w, h, .12), rot=[0, 0, 22 - 30 * (i % 2)])
    k.block("crack_arm_l", "ember", "upper_arm_l", [g["shoulder"][0] + .15, g["sy"] - 2, g["fs"] + g["ua"] * 1.0], (.16, 1.0, .1), rot=[0, 0, 12])
    k.block("crack_leg_l", "ember", "leg_l0", [g["hx"] * 1.04, g["hip"] - 3, 1.0], (.2, 1.3, .12), rot=[0, 0, -14])
    k.mat("ashm", "matte", "ash")
    skirt(k, "crust", "ashm", "body", g["hip"] + 1.4, g["hip"] - 5.0, 2.7, 1.8, 3.0, 2.2, hem=.55, bone2="sway")
    k.slices("crust_cowl", "ashm", "chest", [(g["sy"] + 1.3, 0, g["fs"], 1.9, 1.5), (g["sy"] - 2.2, 0, g["fs"] * .7, 3.9, 2.35)], c=.9, two_sided=True, caps=[False, False])
    k.fringe("crust_cowl", g["sy"] - .4, g["sy"] - 2.4)
    k.tint("ash", .75, ["torso", "arm_*", "leg_*", "skull", "jaw", "brow"], n=[0, 1, .1], nmin=.05, spots={"scale": 1.2, "min": .42, "seed": 21})
    k.tint("dark", .85, ["torso", "arm_*", "leg_*", "skull", "crust*"], spots={"scale": 1.6, "max": .07, "min": -1, "kind": "cells", "seed": 4})
    k.looks({"cast": {"parts": []}, "crusted": {"parts": ["crust*"], "colors": {"skin": "#5a5654", "light": "#7d7873"}}})
    biped_clips(k, "stiff", {"upper_arm_*": [-22, 0, 8], "lower_arm_*": [-44, 0, 0]}, ("claw", "slam"), rest="crouch", feed="still", dead="front", roar=30)
    k.look = {"rim": .15}
    return k


@monster
def bog_body():
    k = corpse("bog_body", "A bog body: tanned black-brown and shrunk on its bones, the rope that killed it still round its neck, reed and peat hanging from it, its red hair kept by the peat. Looks: hanged, staked, capped.",
               dict(skin="#4f3524", deep="#2a1b12", light="#7a573b", inner="#5a3020", eye="#b9a071", pupil="#2a1a0e", hair="#8a4420", hair_deep="#4c2410", rag="#3c3a24", rag_deep="#201f13", moss="#4d5a2a", tooth="#a08a5a", peat="#1d1510"),
               eye="eye", fore=(1.2, 2.6), head_y=24.6, thick=.66, skull=dict(eye=(.43, .06, .17, .07), jaw=(.74, .40, .92), cheek=.88, ear="round"))
    g = k.geo
    longhair(k, y1=g["hy"] - g["hh"] * 1.7)
    k.mat("moss", "hair", grain=.25, streak=3)
    ny = g["neck_y"]
    k.slices("noose", "rope", "chest", [(ny + .75, 0, g["fs"] + .2, 1.45, 1.3), (ny + .2, 0, g["fs"] + .25, 1.5, 1.35)], c=.6)
    k.tube("noose_end", "rope", "chest", [[.5, ny + .4, g["fs"] + 1.5, .26, .26], [.75, ny - 2.5, g["fs"] + 2.0, .24, .24], [.6, ny - 6.0, g["fs"] + 1.4, .3, .3]])
    skirt(k, "loin", "rag", "body", g["hip"] + 1.0, g["hip"] - 5.4, 2.4, 1.6, 2.8, 2.0, hem=.6, bone2="sway")
    skirt(k, "weed", "moss", "chest", g["sy"] + .9, g["sy"] - 6.5, 2.6, 1.7, 4.3, 2.4, g["fs"] * .9, .4, hem=.85, bone2="spine")
    k.tube("stake", "wood", "chest", [[-1.0, g["chest_y"] + 2.6, 4.4, .5, .5], [-.7, g["chest_y"] + .6, .5, .42, .42], [-.4, g["chest_y"] - 1.6, -3.6, .06, .06]])
    k.slices("cap", "hide", "head", [(g["hy"] + 2.5, 0, g["hz"] - .4, .9, .9), (g["hy"] + 1.6, 0, g["hz"] - .1, 1.85, 1.95), (g["hy"] + .75, 0, g["hz"] - .1, 1.95, 2.05)], c=.7, two_sided=True, caps=[True, False])
    k.tint("light", .55, ["torso", "arm_*", "leg_*", "skull", "brow", "cheek_*"], n=[0, .5, 1], nmin=.6, spots={"scale": 1.4, "min": .42, "seed": 31})
    k.tint("peat", .8, ["leg_*", "foot_*", "toe*"], y=[0, 7], soft=5)
    k.tint("moss", .8, ["torso", "arm_*", "leg_*", "skull"], spots={"scale": 1.0, "min": .73, "seed": 15})
    k.looks({"hanged": {"parts": ["noose*", "hair", "loin"]}, "staked": {"parts": ["stake", "weed", "loin", "hair"], "colors": {"hair": "#5c3420", "hair_deep": "#311b10"}}, "capped": {"parts": ["cap", "loin", "weed"], "colors": {"skin": "#5c402b"}}})
    biped_clips(k, "shamble", {"upper_arm_l": [-34, 0, 8], "upper_arm_r": [-14, 0, -6], "lower_arm_*": [-28, 0, 0], "head": [2, 0, 14]}, ("claw", "slam"), rest="tomb", feed="still", dead="back", roar=24)
    return k


@monster
def drowned_dead():
    k = corpse("drowned_dead", "The drowned dead: swollen and blue-green, eyes gone to pearl, weed for hair, barnacles on the shoulder, water always running out of its sleeves. Looks: sailor with a boathook, villager wrapped in net, captain in a rotted coat.",
               dict(skin="#6f8a86", deep="#3e5654", light="#9db3aa", inner="#5c6f72", eye="#dfe8dd", pupil="#b9c9c0", hair="#3c5236", hair_deep="#223220", rag="#3f4a4e", rag_deep="#22292c", coat="#2f3b52", coat_deep="#1a2130", net="#7a6f52", barnacle="#b9b4a0", cloth="#6b5b4a", cloth_deep="#3f352b"),
               eye="eye", thick=1.0, chest=(3.1, 2.1), waist=(2.8, 2.1), hips=(2.6, 1.8), belly=(3.0, 2.5, .5), head=(1.9, 2.1, 1.95), fore=(.9, 1.9), claw=.35, skull=dict(nose="broad", nose_size=(.7, .9), jaw=(.90, .40, .98), cheek=1.08, eye=(.42, .06, .18, .12)))
    g = k.geo
    longhair(k, y1=g["hy"] - g["hh"] * 2.3, w=1.1)
    ragged(k, "shirt", y1=g["hip"] - 2.6, w=1.05)
    for m in ("coat", "cloth", "net", "barnacle"):
        k.mat(m, "matte")
    ragged(k, "coatbody", "coat", y1=g["hip"] - 8.2, w=1.12)
    k.cut("coatbody", z=[.4, 99], ax=[0, .8])
    sleeves(k, "coat_sleeve_l", "coat", .85, .2)
    k.tint("coat_deep", .6, ["coat_sleeve_*"], spots={"scale": 1.2, "min": .5, "seed": 3})
    for i in range(4):
        k.block("coat_button%d_l" % i, "gold", "chest" if i < 2 else "spine", [1.15, g["sy"] - 1.8 - 1.7 * i, g["cd"] * 1.24 + .35], (.2, .2, .1))
    skirt(k, "netting", "net", "chest", g["sy"] + 1.0, g["hip"] - 4, 2.9, 2.0, 3.7, 2.9, g["fs"] * .8, .3, hem=.4, bone2="body")
    k.cut("netting", spots={"scale": .95, "min": .30, "seed": 3, "kind": "cells"})
    skirt(k, "breeches_l", "cloth", "leg_l0", g["hip"] + .6, g["knee"] - 1.5, 1.6, 1.7, 1.45, 1.6, 0, .2, hem=.35, x=g["hx"] * 1.06, bone2="leg_l1")
    k.tint("cloth_deep", .6, ["breeches_*"], spots={"scale": 1.1, "min": .5, "seed": 3})
    spear(k, "hook", length=22.0, head=1.7)
    x, y, z = grip_r(k)
    k.tube("hook_barb", "iron", "hand_r", [[x, y, z + 12.6, .18, .18], [x, y - 1.2, z + 13.2, .16, .16], [x, y - 1.5, z + 12.0, .05, .05]])
    for i, (bx, by, bz, bs) in enumerate(((3.2, .8, .6, .5), (3.9, .3, .2, .42), (3.5, -.1, 1.0, .36), (2.6, 1.0, -.4, .4))):
        k.block("barnacle%d" % i, "barnacle", "chest", [bx, g["sy"] + by, g["fs"] + bz], (bs, bs, bs), rot=[-60, 20 * i, 0], taper=.5, c=.1)
    k.tint("hair", .55, ["torso", "arm_*", "leg_*", "shirt", "coatbody"], spots={"scale": .8, "min": .72, "seed": 13, "stretch": [1, .3, 1]})
    k.tint("rust", .8, mats=["iron"], spots={"scale": .8, "min": .42, "seed": 6})
    k.looks({"sailor": {"parts": ["hair", "shirt", "hook_*", "barnacle*"]}, "netted": {"parts": ["hair", "netting", "barnacle*"], "colors": {"skin": "#7b8f7a", "deep": "#475a47", "light": "#a8b69c"}},
             "captain": {"parts": ["coatbody", "coat_*", "hair", "hook_*"], "colors": {"skin": "#67808a", "hair": "#59604f", "hair_deep": "#353a2e"}}})
    biped_clips(k, "shamble", {"upper_arm_l": [-30, 0, 9], "upper_arm_r": [-6, 0, -7], "lower_arm_*": [-24, 0, 0], "head": [4, 0, -10]}, ("claw", "slam"), rest="tomb", feed="gnaw", dead="front", roar=26)
    return k


@monster
def mummy():
    k = corpse("mummy", "A mummy: wound in resin-brown linen that has slipped from half its face, a painted collar, one arm bound still, its bandages trailing. Looks: servant, priest in a gold collar, king with a crook and headcloth.",
               dict(skin="#5c452f", deep="#33251a", light="#7e6347", linen="#a8966c", linen_deep="#6b5a3c", linen_pale="#c4b48a", glow="#ffc85a", gold="#b08d3e", lapis="#2f4f86", cloth="#8f7d57"),
               thick=.95, chest=(2.85, 1.85), waist=(2.1, 1.5), claw=.3, trunk="linen", sleeve="linen", trouser="linen", hand_mat="linen", foot_mat="linen", toes=0, skull=dict(jaw=(.78, .38, .92), ear="none"))
    k.mat("linen", "matte", grain=.12, streak=1)
    k.mat("lapis", "matte")
    k.mat("cloth", "matte")
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("wrap_head", "linen", "head", [(hy + hh * 1.0, 0, hz - hd * .13, hw * .72, hd * .70), (hy + hh * .55, 0, hz - hd * .02, hw * 1.08, hd * 1.05), (hy - hh * .1, 0, hz - hd * .02, hw * 1.08, hd * 1.02), (hy - hh * .75, 0, hz, hw * 1.0, hd * .98)], c=hw * .42, two_sided=True, caps=[True, False])
    k.cut("wrap_head", z=[hz + hd * .3, 99], x=[-.95 * hw, .72 * hw], y=[hy - hh * .22, hy + hh * .30])
    k.cut("wrap_head", z=[hz + hd * .1, 99], x=[-9, .1], y=[0, hy - hh * .34])
    for i, (b, x0, y0, z0, n) in enumerate((("lower_arm_r", -g["wrist"][0], g["wrist"][1] + 1.2, .4, 7), ("hand_l", g["wrist"][0], g["wrist"][1], .2, 5), ("sway", 1.4, g["hip"], 1.4, 8), ("head", -.9, hy - .3, hz - hd, 6))):
        k.tube("trail%d" % i, "linen", b, [[x0, y0, z0, .42, .05], [x0 + .25, y0 - n * .5, z0 + (.3 if i != 3 else -.5), .42, .05], [x0 - .1, y0 - n, z0 + (.1 if i != 3 else -.4), .3, .04]], two_sided=True)
    for i in range(30):                                  # windings: bands that run round, each with a dark edge
        y = .4 + i * .92
        k.tint("linen_deep", .8, mats=["linen"], y=[y - .11, y + (.09 if i % 2 else .05)], spots={"scale": 2.2, "min": .28, "seed": 40 + i})
        if i % 3 == 0:
            k.tint("linen_pale", .5, mats=["linen"], y=[y + .1, y + .7], spots={"scale": 1.6, "min": .4, "seed": 80 + i})
    k.tint("linen_deep", .6, mats=["linen"], spots={"scale": 1.8, "min": .60, "seed": 3})
    k.slices("collar", "gold", "chest", [(g["neck_y"] + .4, 0, g["fs"] + .1, 1.5, 1.35), (g["sy"] - 1.6, 0, g["fs"] * .8, 3.4, 2.35)], c=.9, caps=[False, False], two_sided=True)
    for i in range(3):
        y = g["neck_y"] - .4 - i * .85
        k.tint("lapis", 1, ["collar"], y=[y - .2, y + .2])
    skirt(k, "kilt", "cloth", "body", g["hip"] + 1.4, g["hip"] - 5, 2.6, 1.9, 3.0, 2.4, hem=.2, bone2="sway")
    k.block("kilt_panel", "gold", "sway", [0, g["hip"] - 1.6, 2.1], (.75, 2.8, .14))
    k.tint("lapis", 1, ["kilt_panel"], spots={"scale": .9, "min": .5, "seed": 3, "stretch": [0, 1, 0]})
    # the king's headcloth and crook
    k.slices("nemes", "gold", "head", [(hy + hh * 1.12, 0, hz - .1, hw * .85, hd * .85), (hy + hh * .6, 0, hz - .05, hw * 1.2, hd * 1.14), (hy - hh * .2, 0, hz - .4, hw * 1.62, hd * .82), (hy - hh * 1.35, 0, hz - .3, hw * 1.35, hd * .62)], c=.6, two_sided=True, caps=[True, False])
    k.cut("nemes", z=[hz + hd * .02, 99], y=[0, hy + hh * .36], ax=[0, hw * 1.0])
    for i in range(12):
        y = hy + hh * 1.0 - i * .42
        k.tint("lapis", .95, ["nemes"], y=[y - .1, y + .1])
    k.tube("cobra", "gold", "head", [[0, hy + hh * .6, hz + hd * 1.1, .2, .2], [0, hy + hh * 1.0, hz + hd * 1.3, .32, .14], [0, hy + hh * 1.2, hz + hd * 1.5, .1, .1]])
    x, y, z = staff(k, "crook", length=20, back=.45, mat="gold")
    k.tube("crook_hook", "gold", "hand_r", [[x, y, z - .3, .24, .24], [x, y + 1.0, z + 1.2, .24, .24], [x, y + 2.3, z + .9, .22, .22], [x, y + 2.5, z - .6, .16, .16]])
    k.looks({"servant": {"parts": ["trail*"]}, "priest": {"parts": ["trail*", "collar", "kilt*"], "colors": {"linen": "#b3a27a"}}, "king": {"parts": ["collar", "kilt*", "nemes", "cobra", "crook_*"], "colors": {"linen": "#9d8a5f"}}})
    biped_clips(k, "shamble", {"upper_arm_l": [-58, 0, 6], "lower_arm_l": [-24, 0, 0], "upper_arm_r": [-12, 0, -7], "lower_arm_r": [-34, 0, 0], "hand_r": [-30, 0, 0]}, ("slam", "claw"), rest="tomb", feed="still", dead="front", roar=22)
    return k


def lordly(sid, doc, colors, looks, H=30.0, style="stiff", attacks=("chop", "sweep"), icy=False, **o):
    """A dead man of rank: mail, helm or crown, a grave cloak, blue lamps for eyes, a blade from his own mound."""
    k = corpse(sid, doc, colors, H=H, **dict(dict(sh=4.3, thick=.9, chest=(3.1, 2.0), waist=(2.2, 1.6), hips=(2.4, 1.7)), **o))
    g = k.geo
    mailcoat(k, hem=4.6)
    longhair(k, "hair", y1=g["hy"] - g["hh"] * 2.6)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    by = hy - hh * .5
    k.slices("beard", "hair", "jaw", [(by, 0, hz + hd * .40, hw * .95, hd * .62), (by - 1.7, 0, hz + hd * .62, hw * .85, hd * .45), (by - 6.0, 0, hz + hd * .7, hw * .34, hd * .18)], c=.4, two_sided=True)
    k.cut("beard", z=[hz + hd * .5, 99], ax=[0, hw * .45], y=[by - .5, 99])
    k.fringe("beard", by - 2.4, by - 6.2)
    k.tint("hair_deep", .7, ["beard"], spots={"scale": .5, "min": .48, "seed": 4, "stretch": [1, .2, 1]})
    helm(k)
    crown(k)
    k.bone("sway2", [0, g["sy"] + .5, g["fs"] - 1.8], "chest")
    k.tube("cloak", "rag", "sway2", [[0, g["sy"] + 1.1, g["fs"] - 1.7, 3.7, .12], [0, g["sy"] - 5, g["fs"] - 3.0, 4.4, .12], [0, g["hip"] - 3, -3.3, 4.7, .12], [0, 2.6, -3.9, 5.0, .12]], two_sided=True, up=[0, 0, 1])
    k.cut("cloak", y=[0, 7.5], spots={"scale": .8, "min": .46, "seed": 9, "stretch": [1, .25, 1]})
    k.cut("cloak", spots={"scale": 1.4, "min": .74, "seed": 3, "kind": "cells"})
    k.mat("fur", "hair", grain=.24, streak=3)
    k.colors.setdefault("fur", "#5c5348")
    k.tube("cloak_collar", "fur", "chest", [[3.9, g["sy"] + .8, g["fs"] + .8, .9, .8], [2.6, g["sy"] + 1.5, g["fs"] - 1.5, 1.0, .9], [0, g["sy"] + 1.7, g["fs"] - 2.1, 1.0, .9], [-2.6, g["sy"] + 1.5, g["fs"] - 1.5, 1.0, .9], [-3.9, g["sy"] + .8, g["fs"] + .8, .9, .8]])
    k.tint("rag_deep", .6, ["cloak"], spots={"scale": 1.6, "min": .5, "seed": 11})
    k.slices("belt", "hide", "body", [(g["hip"] + 1.6, 0, .1, 2.95, 2.1), (g["hip"] + .7, 0, .1, 3.0, 2.15)], c=.8)
    k.block("belt_buckle", "gold", "body", [0, g["hip"] + 1.15, 2.3], (.6, .55, .15))
    sword(k, "sword", length=13.5, width=.5, s=1.1)
    axe(k, "axe", length=11.0, s=1.1, big=1.15)
    shield(k)
    k.tint("rust", .75, ["sword_*", "axe_*", "shield_rim", "shield_boss"], spots={"scale": .9, "min": .5, "seed": 3})
    k.tint("hide_deep", .7, ["shield_board"], spots={"scale": 1.3, "min": .5, "seed": 5, "stretch": [1, .2, .8]})
    if icy:
        k.mat("ice", "metal")
        k.tint("frost", .55, ["skull", "brow", "hair", "beard", "helm*", "crown*", "mail", "mail_sleeve_*", "cloak", "cloak_collar", "arm_*"], n=[0, 1, .25], nmin=.12, spots={"scale": 2.6, "min": .56, "seed": 21})
        for i in range(4):
            k.tube("icicle%d" % i, "ice", "jaw", [[-.9 + .6 * i, by - 2.0, hz + hd * 1.0, .2, .2], [-.9 + .6 * i, by - 3.6 - (i % 2), hz + hd * 1.0, .03, .03]])
    k.looks(looks)
    biped_clips(k, style, {"upper_arm_*": [4, 0, 8], "lower_arm_l": [-46, 0, 0], "lower_arm_r": [-30, 0, 0], "hand_r": [-6, 0, 0], "chest": [2, 0, 0]}, attacks, rest="tomb", feed="still", dead="front", roar=20, look=8)
    k.look = {"rim": .35}
    return k


@monster
def barrow_wight():
    k = lordly("barrow_wight", "A barrow-wight: a dead king's man, tall and dry, cold lamps in his sockets, gold on his brow and at his belt, mail gone to rust and a cloak the worms have had. Looks: king in his crown, champion helmed with a shield, thane bareheaded with an axe.",
                  dict(skin="#7b7a6d", deep="#45443c", light="#a5a391", glow="#69c8f2", rag="#33394a", rag_deep="#1c202b", hair="#8d897b", hair_deep="#58554b", fur="#4b443b", gold="#b08c3c"),
                  {"king": {"parts": ["crown*", "cloak*", "sword_*", "hair", "beard", "belt*"]}, "champion": {"parts": ["helm*", "shield*", "sword_*", "beard", "belt*"], "colors": {"rag": "#4a2c2a", "rag_deep": "#291716"}},
                   "thane": {"parts": ["hair", "beard", "axe_*", "cloak*", "belt*"], "colors": {"hair": "#6b5236", "hair_deep": "#3e2f1f", "rag": "#3a4032", "rag_deep": "#20241b"}}}, H=30.5)
    guard_clips(k, {"upper_arm_*": [4, 0, 8], "chest": [2, 0, 0]})
    return k


@monster
def draugr():
    return lordly("draugr", "A draugr: swollen dark and strong as three, rime in its beard, in the mail it was buried in. It walks out of its mound in winter. Looks: reaver with axe and shield, jarl in a wolfskin, huscarl helmed.",
                  dict(skin="#4e5f6b", deep="#2a363f", light="#788b96", glow="#9fe0ff", rag="#3b3a36", rag_deep="#201f1d", hair="#7a5a34", hair_deep="#463219", fur="#7b7d7c", frost="#cfdde4", ice="#a9cfe0"),
                  {"reaver": {"parts": ["axe_*", "shield*", "hair", "beard", "icicle*", "belt*"]}, "jarl": {"parts": ["cloak*", "sword_*", "beard", "hair", "crown*", "icicle*", "belt*"], "colors": {"hair": "#a09a8c", "hair_deep": "#696459"}},
                   "huscarl": {"parts": ["helm*", "axe_*", "beard", "belt*"], "colors": {"skin": "#5b6468", "hair": "#33302c", "hair_deep": "#1a1816"}}}, H=29.5, style="heavy", attacks=("chop", "slam"), icy=True,
                  belly=(2.7, 2.0, .3), thick=1.08)


@monster
def ice_wight():
    k = corpse("ice_wight", "An ice wight: a dead thing the glacier kept, clear blue at the edges, spines of ice grown out through its back and one arm sheathed in a blade of it. Looks: spined, hooded in rime.",
               dict(skin="#8fb3c4", deep="#52788c", light="#c4dde6", glow="#e4fbff", ice="#b4dcec", ice_deep="#6fa6c2", frost="#e6f2f6", rag="#4d6270", rag_deep="#2c3b45", claw="#cfe9f2", tooth="#d7e6ea", socket="#1a2a34", maw="#22343f"), H=29.0,
               fore=(1.0, 2.2), claw=1.2, grip=False, arm=.37, skull=dict(ear="none", jaw=(.72, .42, .92)))
    g = k.geo
    k.mat("ice", "metal", grain=.05, top=.12)
    for i, (x, y, z, dx, dy, dz, w) in enumerate(((0, .2, -1.5, .3, 6.2, -4.2, .75), (1.6, .3, -1.2, 3.2, 5.4, -3.2, .62), (-1.6, .3, -1.2, -2.6, 6.4, -2.6, .6), (.4, -2.6, -1.8, .8, 1.4, -5.4, .62), (-.8, -4.4, -1.6, -1.6, .2, -4.6, .5), (3.6, .4, 0, 3.6, 3.6, -.6, .55), (-3.6, .4, 0, -4.4, 2.6, -.8, .5))):
        k.tube("spike%d" % i, "ice", "chest", [[x, g["sy"] + y, g["fs"] + z, w, w], [x + dx * .5, g["sy"] + y + dy * .5, g["fs"] + z + dz * .5, w * .7, w * .7], [x + dx, g["sy"] + y + dy, g["fs"] + z + dz, .04, .04]])
    wx, wy, wz = g["wrist"]
    k.tube("blade", "ice", "lower_arm_r", [[-wx - .3, wy + 4, wz - .4, .9, .8], [-wx - .2, wy, wz + .2, 1.0, .95], [-wx, wy - 4.5, wz + 1.3, .6, .75], [-wx, wy - 9.0, wz + 2.2, .04, .05]])
    skirt(k, "loin", "rag", "body", g["hip"] + 1.0, g["hip"] - 7, 2.4, 1.6, 2.9, 2.1, hem=.6, bone2="sway")
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("cowl", "rag", "chest", [(g["neck_y"] + 1.2, 0, g["fs"] + .1, 1.9, 1.8), (g["sy"] - 3.6, 0, .4, 4.3, 2.5)], c=.9, two_sided=True, caps=[False, False])
    k.fringe("cowl", g["sy"] - 1, g["sy"] - 3.8)
    k.slices("cowl_hood", "rag", "head", [(hy + hh * 1.25, 0, hz - hd * .3, hw * .6, hd * .6), (hy + hh * .7, 0, hz - .15, hw * 1.2, hd * 1.15), (hy - hh * .9, 0, hz - .4, hw * 1.25, hd * 1.1)], c=.6, two_sided=True, caps=[True, False])
    k.cut("cowl_hood", z=[hz + hd * .35, 99], y=[0, hy + hh * .52])
    k.tint("ice_deep", .6, mats=["ice"], spots={"scale": .8, "min": .55, "seed": 4, "stretch": [1, .4, 1]})
    k.tint("frost", .8, ["torso", "arm_*", "leg_*", "skull", "cowl*", "loin", "brow"], n=[0, 1, .1], nmin=.05, chance=.65, spots={"scale": .7, "min": .42, "seed": 21})
    k.tint("rag_deep", .6, ["cowl*", "loin"], spots={"scale": 1.2, "min": .52, "seed": 21})
    k.looks({"spined": {"parts": ["spike*", "blade"]}, "hooded": {"parts": ["cowl*", "blade"], "colors": {"skin": "#7e9cb0"}}})
    biped_clips(k, "stiff", {"upper_arm_*": [-6, 0, 10], "lower_arm_*": [-22, 0, 0]}, ("sweep", "claw"), rest="tomb", feed="still", dead="front", roar=26)
    k.look = {"rim": .5}
    return k


@monster
def revenant_soldier():
    k = corpse("revenant_soldier", "A revenant soldier: still in his line and in his colours, the wound that killed him open in his breast. Looks: pikeman of the red, swordsman of the blue with a shield, standard-bearer, serjeant in a kettle hat.",
               dict(skin="#7d7566", deep="#443d34", light="#a29a86", glow="#cfe08a", livery="#6b2a26", livery_deep="#3a1614", livery2="#8d7d55", rag="#4a463c", rag_deep="#29261f"), thick=.86, chest=(2.95, 1.9), waist=(2.1, 1.5), hips=(2.35, 1.6), trouser="rag", foot_mat="hide", toes=0)
    g = k.geo
    k.mat("livery", "matte")
    mailcoat(k, hem=2.2)
    k.slices("tabard", "livery", "chest", [(g["sy"] + 1.0, 0, g["fs"] * .8, 2.0, 2.35, {"bone": "chest"}), (g["sy"] - 1.0, 0, g["fs"] * .7, 2.5, 2.75, {"bone": "chest"}), (g["waist_y"], 0, .1, 2.6, 2.4, {"bone": "spine"}), (g["hip"], 0, .05, 2.9, 2.55, {"bone": "body"}), (g["hip"] - 6.2, 0, 0, 3.0, 2.7, {"bone": "sway"})], c=.7, two_sided=True, caps=[False, False])
    k.cut("tabard", n=[1, 0, 0], nmin=.8)
    k.cut("tabard", n=[-1, 0, 0], nmin=.8)
    k.fringe("tabard", g["hip"] - 3, g["hip"] - 6.4)
    k.tint("livery2", .95, ["tabard"], x=[0, 9], y=[g["waist_y"] + 1.5, 99])
    k.tint("livery2", .95, ["tabard"], x=[-9, 0], y=[0, g["waist_y"] + 1.5])
    k.tint("livery_deep", .6, ["tabard"], spots={"scale": 1.3, "min": .5, "seed": 11})
    k.cut("tabard", ball={"at": [.9, g["chest_y"] + .4, 3.2], "r": [1.1, 1.5, 2.0]}, spots={"scale": .7, "min": .35, "seed": 3})
    k.tint("wound", .95, ["torso", "mail"], ball={"at": [.9, g["chest_y"] + .4, 2.6], "r": [1.2, 1.6, 1.6]}, soft=.3)
    k.tint("wound", .8, ["tabard"], ball={"at": [.9, g["chest_y"] - .6, 3.0], "r": [1.6, 3.2, 2.0]}, soft=1.0)
    k.slices("belt", "hide", "body", [(g["hip"] + 1.9, 0, .1, 2.95, 2.6), (g["hip"] + 1.1, 0, .1, 3.0, 2.62)], c=.7)
    helm(k)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("kettle", "iron", "head", [(hy + hh * 1.2, 0, hz - .1, hw * .55, hd * .55), (hy + hh * .85, 0, hz - .08, hw * 1.02, hd * 1.0), (hy + hh * .52, 0, hz - .05, hw * 1.12, hd * 1.08), (hy + hh * .40, 0, hz - .05, hw * 1.85, hd * 1.75), (hy + hh * .32, 0, hz - .05, hw * 1.88, hd * 1.78)], c=.8, two_sided=True)
    k.tint("rust", .7, ["kettle"], spots={"scale": .8, "min": .52, "seed": 6})
    spear(k, "pike", length=36.0, back=.38, head=2.8)
    sword(k, "sword", length=12.0)
    shield(k, r_=3.0)
    spear(k, "banner", length=36.0, back=.38, head=1.8)
    x, y, z = grip_r(k)
    k.tube("banner_flag", "livery", "hand_r", [[x, y - .2, z + 20.0, .06, 2.6], [x + .2, y - 3.6, z + 20.2, .06, 2.5], [x - .2, y - 7.4, z + 19.8, .06, 2.3], [x, y - 10.0, z + 20, .05, 1.8]], two_sided=True, up=[0, 0, 1])
    k.cut("banner_flag", y=[-99, y - 7.6], spots={"scale": .8, "min": .45, "seed": 9})
    k.cut("banner_flag", spots={"scale": 1.2, "min": .72, "seed": 3, "kind": "cells"})
    k.tint("livery2", .95, ["banner_flag"], y=[y - 5.2, y - 3.0])
    k.tint("rust", .75, ["sword_*", "pike_head", "banner_head", "shield_*"], spots={"scale": .8, "min": .5, "seed": 3})
    blue = {"livery": "#2f4059", "livery_deep": "#19222f", "livery2": "#8a8778"}
    k.looks({"pikeman": {"parts": ["pike_*", "kettle", "tabard", "belt"]}, "swordsman": {"parts": ["sword_*", "shield*", "helm*", "tabard", "belt"], "colors": blue},
             "standard": {"parts": ["banner_*", "helm*", "tabard", "belt"]}, "serjeant": {"parts": ["sword_*", "kettle", "tabard", "belt"], "colors": blue}})
    biped_clips(k, "stiff", {"upper_arm_*": [2, 0, 7], "lower_arm_l": [-38, 0, 0], "lower_arm_r": [-52, 0, 0], "hand_r": [-34, 0, 0]}, ("chop", "thrust"), rest="tomb", feed="still", dead="front", roar=20)
    k.look = {"rim": .3}
    return k


@monster
def lich():
    k = corpse("lich", "A lich: a sorcerer who would not die. A crowned skull in a high collar, robes that end in tatters above the floor, green-white fire in the sockets and a staff that keeps a soul in its cage. Looks: violet, black and gold, bone-white.",
               dict(skin="#a39b84", deep="#5c5647", light="#c6bea6", glow="#9bf0c0", robe="#33264a", robe_deep="#19122a", robe_pale="#4e3d6b", gold="#a88640", soul="#8df2c4", wood="#2c2430"), H=31.0, sh=4.0, thick=.62, fore=(.8, 2.0), arm=.36, claw=.9,
               skull=dict(crown=1.02, ear="none", jaw=(.68, .38, .90), cheek=.9, eye=(.42, .04, .19, .15)))
    g = k.geo
    k.mat("robe", "matte", grain=.1, streak=4)
    k.mat("soul", "glow", grain=.1, top=0, under=0, edge=0)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("robe", "robe", "chest", [(g["sy"] + .8, 0, g["fs"] * .9, 2.9, 1.9, {"bone": "chest"}), (g["sy"] - 1.0, 0, g["fs"] * .8, 3.6, 2.4, {"bone": "chest"}), (g["waist_y"], 0, .1, 2.3, 1.8, {"bone": "spine"}), (g["hip"], 0, 0, 2.7, 2.1, {"bone": "body"}), (g["hip"] - 6, 0, -.2, 3.5, 3.0, {"bone": "sway"}), (.9, 0, -.8, 4.6, 4.2, {"bone": "sway"})], c=1.0, two_sided=True, caps=[False, False])
    k.fringe("robe", 5.5, .8)
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wy, wz = g["wrist"]
    k.slices("robe_sleeve_l", "robe", "upper_arm_l", [(ay + 1.0, ax, az, .95, 1.05, {"bone": "upper_arm_l"}), (ay - .8, ax + .1, az, 1.25, 1.3, {"bone": "upper_arm_l"}), (ey, ex, ez, 1.25, 1.35, {"bone": "upper_arm_l"}), (wy + .6, wx, wz - .3, 1.5, 2.3, {"bone": "lower_arm_l"}), (wy - 1.6, wx, wz - 1.4, .9, 2.3, {"bone": "lower_arm_l"})], c=.4, two_sided=True, caps=[True, False])
    k.fringe(["robe_sleeve_*"], wy + .4, wy - 1.8)
    for i, (x, h) in enumerate(((0, 4.6), (1.6, 4.2), (2.9, 3.0))):                 # the collar: a fan of stiff blades behind the skull
        side = "_l" if x else ""
        k.tube("collar%d" % i + side, "robe", "chest", [[x * .9, g["sy"] + .2, g["fs"] - 1.7 + i * .5, .95, .12], [x * 1.15, g["sy"] + h * .6, g["fs"] - 2.3 + i * .7, .9, .1], [x * 1.35, g["sy"] + h, g["fs"] - 2.2 + i * .9, .12, .06]], two_sided=True, up=[0, 0, 1])
        k.tube("collar_rib%d" % i + side, "gold", "chest", [[x * .9, g["sy"] + .3, g["fs"] - 1.5 + i * .5, .1, .1], [x * 1.35, g["sy"] + h + .3, g["fs"] - 2.1 + i * .9, .05, .05]])
    k.tube("stole_l", "gold", "chest", [[1.2, g["sy"] + .9, g["fs"] + 1.0, .45, .08], [1.15, g["sy"] - 1.6, g["fs"] + 2.35, .45, .08], [.9, g["waist_y"], 2.05, .4, .08], [1.0, g["hip"] - 5, 2.95, .45, .07]], bones=["chest", "chest", "spine", "sway"], two_sided=True)
    crown(k, points=8, up=2.3)
    k.block("gem", "soul", "head", [0, hy + hh * .58, hz + hd * 1.18], (.28, .32, .14), rot=[0, 0, 45])
    x, y, z = staff(k, "staff", length=33, back=.52)
    for i in range(4):
        a = math.tau * i / 4 + .4
        k.tube("staff_cage%d" % i, "gold", "hand_r", [[x, y, z - .3, .16, .16], [x + math.cos(a) * 1.15, y + math.sin(a) * 1.15, z + 1.3, .15, .15], [x + math.cos(a) * .9, y + math.sin(a) * .9, z + 3.0, .12, .12], [x, y, z + 4.0, .1, .1]])
    k.block("staff_soul", "soul", "hand_r", [x, y, z + 1.7], (.62, .62, .75), c=.3)
    cloth = ["robe", "robe_sleeve_*", "collar0", "collar1_*", "collar2_*"]
    k.tint("robe_deep", .65, cloth, spots={"scale": 1.3, "min": .5, "seed": 11, "stretch": [1, .3, 1]})
    k.tint("robe_pale", .5, cloth[:2], spots={"scale": 1.0, "min": .7, "seed": 5, "stretch": [1, .2, 1]})
    k.tint("gold", .9, ["robe"], y=[g["hip"] + .8, g["hip"] + 1.6])
    k.tint("gold", .8, ["robe_sleeve_*"], y=[wy - .1, wy + .5])
    k.coats = {"violet": {}, "black": {"colors": {"robe": "#1f1d22", "robe_deep": "#0f0e12", "robe_pale": "#38343c", "glow": "#ffb14a", "soul": "#ffa63c"}}, "bone": {"colors": {"robe": "#8a8371", "robe_deep": "#575142", "robe_pale": "#a59d88", "glow": "#7cc6ff", "soul": "#7cc6ff", "gold": "#6e5a38"}}}
    biped_clips(k, "stiff", {"upper_arm_l": [-34, 0, 12], "lower_arm_l": [-62, 0, 0], "hand_l": [30, 0, 0], "upper_arm_r": [-20, 0, -14], "lower_arm_r": [-42, 0, 0], "hand_r": [-26, 0, 0]}, ("cast", "sweep"), rest="tomb", feed="still", dead="front", roar=22, look=9)
    k.look = {"rim": .4}
    return k


@monster
def plague_lord():
    k = corpse("plague_lord", "The plague lord: the blight's own heart in a body it has nearly used up. Bloated, violet-veined, sores that glow, a ruin of a mitre and robe, and a censer of rot swinging from its fist. Looks: mitred, bare-headed.",
               dict(skin="#7c7a56", deep="#625f43", light="#918d68", vein="#6b3a78", glow="#c89bff", sore="#c47bf0", rag="#4a4a30", rag_deep="#27281a", gold="#7f7038", claw="#38302a", pus="#b7b05c"), H=36.0, sh=5.4, thick=1.25, fore=(2.2, 4.6), neck_y=28.4, head_y=30.8,
               chest=(4.6, 3.3), waist=(4.6, 3.8), hips=(4.2, 3.3), belly=(5.4, 4.8, 1.6), head=(2.3, 2.6, 2.4), arm=.40, hand=1.4, claw=.9, hipx=2.2, skull=dict(jaw=(.96, .46, 1.0), cheek=1.08, nose="broad", nose_size=(.7, 1.0), ear="round"))
    g = k.geo
    k.mat("sore", "glow", grain=.2, top=0, under=0, edge=0)
    k.mat("pus", "matte")
    for i, (b, x, y, z, s) in enumerate((("spine", 1.9, g["waist_y"] + 1.2, 5.6, .8), ("spine", -2.4, g["waist_y"] - 1.2, 5.2, .95), ("chest", -2.4, g["sy"] - 2.2, g["fs"] + 2.8, .65), ("chest", 3.6, g["sy"] + 1.2, g["fs"] + .6, .8), ("chest", -3.2, g["sy"] + 1.0, g["fs"] - 1.8, 1.0), ("head", 1.6, g["hy"] + 1.6, g["hz"] + 1.2, .5))):
        turn = 20 if x > 0 else -20
        k.block("boil%d" % i, "pus", b, [x, y, z], (s * 1.25, s * 1.25, s * .8), c=s * .5, rot=[0, turn, 0], taper=.8)
        k.block("sore%d" % i, "sore", b, [x * 1.04, y, z + s * .75], (s * .55, s * .55, s * .2), c=s * .25, rot=[0, turn, 0])
    ragged(k, "robe", y1=3.0, w=1.05, hem=.35)
    k.cut("robe", z=[1.0, 99], ax=[0, 3.0])
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("mitre", "rag", "head", [(hy + hh * 2.7, 0, hz - .6, .25, hd * .5), (hy + hh * 1.7, 0, hz - .4, hw * 1.15, hd * .9), (hy + hh * .45, 0, hz - .1, hw * 1.14, hd * 1.12)], c=.5, two_sided=True, caps=[True, False])
    k.tint("gold", .85, ["mitre"], ax=[0, .4])
    k.tint("gold", .85, ["mitre"], y=[hy + hh * .45, hy + hh * .72])
    k.tint("rag_deep", .7, ["mitre"], spots={"scale": 1.0, "min": .55, "seed": 11})
    x, y, z = grip_r(k)
    for i in range(6):
        k.block("censer_link%d" % i, "gold", "hand_r", [x, y - 1.2 - 1.1 * i, z], (.3 if i % 2 else .12, .55, .12 if i % 2 else .3))
    k.slices("censer_pot", "gold", "hand_r", [(y - 7.4, x, z, .5, .5), (y - 8.4, x, z, 1.5, 1.5), (y - 10.2, x, z, 1.4, 1.4), (y - 11.0, x, z, .6, .6)], c=.5)
    k.slices("censer_fire", "sore", "hand_r", [(y - 8.8, x, z, 1.56, 1.56), (y - 9.4, x, z, 1.56, 1.56)], c=.5)
    k.tint("vein", .8, ["torso", "arm_*", "skull", "neck", "leg_*", "jaw"], spots={"scale": 2.0, "max": .10, "min": -1, "kind": "cells", "seed": 8})
    k.tint("pus", .4, ["torso", "arm_*"], spots={"scale": 1.4, "min": .70, "seed": 18})
    k.looks({"mitred": {"parts": ["mitre", "robe", "censer_*"]}, "bare": {"parts": ["censer_*"], "colors": {"skin": "#6d7558"}}})
    biped_clips(k, "heavy", {"upper_arm_l": [-8, 0, 12], "upper_arm_r": [-34, 0, -14], "lower_arm_*": [-34, 0, 0], "hand_r": [62, 0, 10]}, ("sweep", "claw"), rest="sit", feed="still", dead="front", roar=28)
    k.look = {"rim": .25}
    return k
