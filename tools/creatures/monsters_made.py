"""Made things, elements, slimes, crawling and flying things, wisps, and the centaur."""
import random

import beast_kit as bk
from monster_kit import *                                           # noqa: F401,F403
from odd_kit import *                                               # noqa: F401,F403

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


def glow(k, name, **kw):
    k.mat(name, "glow", **dict(dict(grain=.12, top=0, under=0, edge=0), **kw))


# ------------------------------------------------------------------ men of stone, straw and glass

@monster
def crystal_golem():
    k = Kit("crystal_golem", "A crystal golem: a walking geode. Rough grey stone without, and wherever it is broken or bends, clear violet crystal that hums. Looks: amethyst, citrine, ice.", .5)
    H = 44.0
    biped(k, H=H, hip=.38, sh=7.6, shy=.70, fore=(2.0, 3.6), chest=(6.4, 4.8), waist=(4.4, 3.6), hips=(4.6, 3.6), head=(2.5, 2.7, 2.5), neck_y=H * .74, head_y=H * .81, arm=.45, thick=1.6, splay=1.4, hipx=2.9, hand=2.1, foot=(1.9, 2.8, 1.0))
    k.colors.update({"rock": "#5c5a5f", "rock_deep": "#38363b", "rock_pale": "#807d80", "crystal": "#b58ad9", "crystal_deep": "#6f479c", "crystal_pale": "#e6cff5", "core": "#d9a8ff"})
    k.mat("rock", "matte", grain=.14)
    k.mat("crystal", "metal", grain=.05, top=.16)
    glow(k, "core")
    blockman(k, "rock", "crystal", seed=11)
    g = k.geo
    rng = random.Random(3)

    def cluster(name, bone, at, n, size, up=(0, 1, 0), mirror=None):
        for i in range(n):
            a, t = rng.uniform(0, math.tau), rng.uniform(.15, .75)
            d = [up[0] + math.cos(a) * t, up[1] + rng.uniform(-.1, .3), up[2] + math.sin(a) * t]
            q = math.sqrt(sum(v * v for v in d))
            s = size * rng.uniform(.6, 1.25)
            kw = {} if mirror is None else {"mirror": mirror}
            nm = name + str(i) + ("_l" if name.endswith("_") else "")
            p1 = [at[j] + d[j] / q * s * .72 for j in range(3)]
            p2 = [at[j] + d[j] / q * s for j in range(3)]
            w = s * rng.uniform(.13, .2)
            k.tube(nm, "crystal", bone, [[at[0] + d[0] * .4, at[1] - .3, at[2] + d[2] * .4, w, w], p1 + [w * .92, w * .92], p2 + [.05, .05]], **kw)
    cluster("backcryst", "chest", [0, g["sy"] + 1.0, g["fs"] - 3.6], 8, 8.5, (0, .8, -.8))
    cluster("shcryst_", "chest", [g["sh"] + .4, g["sy"] + 2.4, g["fs"]], 4, 5.0, (.5, 1, -.1))
    cluster("armcryst_", "lower_arm_l", [g["wrist"][0] + 1.4, g["wrist"][1] + 3.4, g["wrist"][2]], 4, 4.6, (1, .5, -.2))
    cluster("headcryst", "head", [0, g["hy"] + 2.0, g["hz"] - .8], 5, 4.6, (0, 1, -.3))
    # its breast is broken open on the geode
    k.block("cavity", "crystal", "chest", [.6, g["chest_y"] + 1.0, g["fs"] * .7 + g["cd"] * 1.22], (2.7, 3.0, .35), c=1.0, rot=[0, 0, 12])
    k.block("heart", "core", "chest", [.6, g["chest_y"] + 1.0, g["fs"] * .7 + g["cd"] * 1.32], (1.0, 1.3, .35), c=.4, rot=[0, 0, 40])
    k.block("eye_l", "core", "head", [.95, g["hy"] + .3, g["hz"] + g["hd"] * 1.12], (.55, .3, .2), rot=[0, 0, -12])
    k.tint("rock_deep", .6, mats=["rock"], spots={"scale": 2.0, "min": .55, "seed": 5})
    k.tint("rock_pale", .5, mats=["rock"], spots={"scale": 1.2, "min": .68, "seed": 15})
    k.tint("crystal", .9, mats=["rock"], spots={"scale": 3.0, "max": .10, "min": -1, "kind": "cells", "seed": 8})
    k.tint("crystal_deep", .6, mats=["crystal"], spots={"scale": 1.2, "min": .54, "seed": 4})
    k.tint("crystal_pale", .7, mats=["crystal"], n=[0, 1, 0], nmin=.4)
    k.coats = {"amethyst": {}, "citrine": {"colors": {"crystal": "#d9a23c", "crystal_deep": "#94631c", "crystal_pale": "#f7e0a8", "core": "#ffd27a", "rock": "#6b6050", "rock_deep": "#423a30"}}, "ice": {"colors": {"crystal": "#9ad4e6", "crystal_deep": "#4f8fae", "crystal_pale": "#e4f7fb", "core": "#b8f2ff", "rock": "#6f7a82", "rock_deep": "#444d54"}}}
    biped_clips(k, "heavy", {"upper_arm_*": [0, 0, 10], "lower_arm_*": [-16, 0, 0]}, ("slam", "sweep"), rest="crouch", feed="still", dead="front", roar=12, look=5)
    k.look = {"rim": .3}
    return k


@monster
def obsidian_golem():
    k = Kit("obsidian_golem", "An obsidian golem: black glass knapped to edges a hand wide, orange fire in every joint, blades where its forearms end. Looks: black, mahogany, snowflake.", .5)
    H = 46.0
    biped(k, H=H, hip=.42, sh=7.0, shy=.735, fore=(1.6, 3.0), chest=(5.6, 4.0), waist=(3.6, 2.9), hips=(3.9, 3.0), head=(2.2, 2.8, 2.4), neck_y=H * .775, head_y=H * .85, arm=.42, thick=1.35, splay=1.1, hipx=2.5, hand=1.7, foot=(1.6, 2.8, .9))
    k.colors.update({"glass": "#1d1a20", "glass_deep": "#0c0b0e", "glass_pale": "#5b5566", "fire": "#ff7a26", "flake": "#b5b0b8"})
    k.mat("glass", "metal", grain=.04, top=.22, edge=-.10)
    glow(k, "fire", grain=.25)
    blockman(k, "glass", "fire", seed=5, rough=.1)
    g = k.geo
    ex, ey, ez = g["elbow"]
    wx, wy, wz = g["wrist"]
    k.tube("armblade_l", "glass", "lower_arm_l", [[ex + .6, ey + 1.5, ez - 1.6, .5, .5], [ex + 1.6, ey - 1.5, ez - 3.0, .3, 1.7], [wx + 1.4, wy - 1.0, wz - 2.2, .2, 1.5], [wx + 1.2, wy - 6.5, wz - .4, .04, .06]], up=[1, 0, 0])
    for i, (x, y, z, dx, dy, dz) in enumerate(((2.0, 2.2, -3.0, 1.6, 7.5, -4.0), (4.6, 1.8, -2.4, 3.4, 6.0, -3.0), (6.8, 1.6, -.8, 4.2, 4.2, -1.4))):
        k.tube("backblade%d_l" % i, "glass", "chest", [[x, g["sy"] + y, g["fs"] + z, 1.3, .4], [x + dx * .5, g["sy"] + y + dy * .5, g["fs"] + z + dz * .5, 1.1, .3], [x + dx, g["sy"] + y + dy, g["fs"] + z + dz, .05, .05]], up=[0, 0, 1])
    k.tube("crest", "glass", "head", [[0, g["hy"] + 1.6, g["hz"] + 2.0, .4, 1.0], [0, g["hy"] + 4.6, g["hz"] - .4, .3, 1.6], [0, g["hy"] + 7.0, g["hz"] - 3.6, .05, .2]], up=[0, 0, 1])
    k.block("eyeslit", "fire", "head", [0, g["hy"] + .3, g["hz"] + g["hd"] * 1.1], (1.7, .24, .2))
    k.block("chestseam", "fire", "chest", [0, g["chest_y"] + 1.4, g["fs"] * .7 + g["cd"] * 1.2], (.3, 3.2, .3), rot=[0, 0, 14])
    k.block("chestseam2", "fire", "chest", [1.2, g["chest_y"] + 2.2, g["fs"] * .7 + g["cd"] * 1.18], (.22, 2.0, .3), rot=[0, 0, -48])
    k.tint("glass_pale", .55, mats=["glass"], spots={"scale": 2.6, "min": .58, "max": .66, "seed": 5, "stretch": [1, .4, 1]})
    k.tint("glass_deep", .6, mats=["glass"], spots={"scale": 2.2, "min": .55, "seed": 15})
    k.tint("glass_pale", .8, mats=["glass"], n=[0, 1, .2], nmin=.7)
    k.coats = {"black": {}, "mahogany": {"colors": {"glass": "#3a1a14", "glass_deep": "#1a0b09", "glass_pale": "#8a4a38", "fire": "#ffb040"}}, "snowflake": {"paint": [{"color": "flake", "a": .85, "mats": ["glass"], "spots": {"scale": 1.6, "min": .70, "kind": "cells", "seed": 3}}]}}
    biped_clips(k, "heavy", {"upper_arm_*": [2, 0, 10], "lower_arm_*": [-22, 0, 0]}, ("sweep", "slam"), rest="crouch", feed="still", dead="front", roar=0, look=6)
    k.look = {"rim": .5}
    return k


@monster
def kurgan_guardian():
    k = Kit("kurgan_guardian", "A kurgan guardian: a mound-stone carved as a man, broad moustached face, plaited hair, hands folded on a cup. It stands so for a thousand years, and then you take the gold. Looks: grey, red sandstone, lichened.", .4)
    H = 38.0
    biped(k, H=H, hip=.36, sh=5.6, shy=.70, fore=(.5, 1.0), chest=(4.8, 3.4), waist=(4.4, 3.3), hips=(4.4, 3.3), head=(2.7, 3.4, 2.8), neck_y=H * .74, head_y=H * .85, arm=.34, thick=1.35, splay=.6, hipx=2.4, hand=1.5, foot=(1.7, 2.4, .9))
    std_mats(k, skin="#77766f", deep="#4b4a45", light="#a09e93", inner="#6a6962", lips="#5a5953", hair="#6a6962", hair_deep="#45443f", eye="#77766f", white="#3a3935", pupil="#8fd6ff", gold="#b08d3e", lichen="#8a8a4a", moss="#566b2f", lash="#3f3e3a")
    k.mat("gold", "metal")
    k.mat("moss", "hair")
    k.mat("hair", "matte")
    fairface(k, stern=1.8)
    parts = k.parts
    blockman(k, "skin", "skin", head=False, seed=2, rough=.05)
    k.parts = [q for q in parts if q["name"] in ("skull", "nose", "eye_l", "lid_l", "browline_l")] + k.parts
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    glow(k, "wake")
    k.colors["wake"] = "#8fd6ff"
    k.block("wake_l", "wake", "head", [hw * .42, hy + hh * .02, hz + hd * 1.0], (.26, .2, .12))
    k.tube("moustache_l", "hair", "head", [[.1, hy - hh * .32, hz + hd * 1.04, .5, .3], [1.4, hy - hh * .42, hz + hd * .96, .42, .26], [2.4, hy - hh * .74, hz + hd * .74, .12, .12]])
    k.slices("cap", "skin", "head", [(hy + hh * 1.5, 0, hz - .3, hw * .5, hd * .5), (hy + hh * .9, 0, hz - .1, hw * 1.05, hd * 1.02), (hy + hh * .42, 0, hz, hw * 1.16, hd * 1.12)], c=1.0)
    k.tube("plait", "hair", "head", [[0, hy, hz - hd * 1.0, 1.0, .5], [0, hy - hh * 1.4, hz - hd * 1.3, .9, .5], [0, hy - hh * 3.0, hz - hd * 1.35, .5, .4]])
    k.slices("belt", "skin", "body", [(g["hip"] + 2.6, 0, .1, 5.5, 4.1), (g["hip"] + 1.0, 0, .1, 5.5, 4.1)], c=1.7)
    for i in range(5):
        a = (i - 2) * .55
        k.block("plaque%d" % i, "gold", "body", [math.sin(a) * 5.2, g["hip"] + 1.8, math.cos(a) * 4.1], (.6, .55, .25), rot=[0, r(math.degrees(a)), 0], c=.15)
    x, y, z = grip_r(k)
    k.armed = False
    k.slices("cup", "gold", "hand_r", [(y + 1.9, x + 1.2, z + 1.2, 1.15, 1.15), (y + .6, x + 1.2, z + 1.2, .95, .95), (y - .4, x + 1.2, z + 1.2, .4, .4), (y - .9, x + 1.2, z + 1.2, .8, .8)], c=.35)
    for i in range(4):
        k.tint("deep", .8, ["chestblock", "bellyblock"], y=[r(g["chest_y"] + 3 - i * 2.2), r(g["chest_y"] + 3.3 - i * 2.2)], z=[0, 99])
    k.tint("deep", .55, mats=["skin", "hair"], spots={"scale": 1.4, "min": .55, "seed": 5})
    k.tint("light", .45, mats=["skin", "hair"], spots={"scale": 1.0, "min": .66, "seed": 15})
    k.tint("lichen", .8, mats=["skin", "hair"], spots={"scale": 1.8, "min": .74, "kind": "cells", "seed": 25})
    k.coats = {"grey": {}, "red": {"colors": {"skin": "#8f5f48", "deep": "#5c3a2c", "light": "#b58468", "hair": "#7f523e", "hair_deep": "#543428", "lichen": "#c4b88a"}}, "mossed": {"paint": [{"color": "moss", "a": .9, "mats": ["skin", "hair"], "n": [0, 1, 0], "nmin": -.1, "spots": {"scale": 1.8, "min": .44, "seed": 7}}]}}
    fold = {"upper_arm_l": [-24, 0, 4], "lower_arm_l": [-78, -40, 0], "upper_arm_r": [-24, 0, -4], "lower_arm_r": [-78, 40, 0]}
    biped_clips(k, "stiff", fold, ("sweep", "slam"), rest="none", feed="still", dead="front", roar=0, look=2)
    k.loop("rest", fold, [], 6.0)                         # as it was set up: not a hair moves
    k.look = {"rim": .2}
    return k


@monster
def scarecrow_thing():
    k = Kit("scarecrow_thing", "A scarecrow: sacking and straw on a crossed pole, a stitched mouth, a farmer's coat and hat, and this morning it is facing the house. Looks: brown coat with a sickle, black coat with a hayfork, headless-pumpkin.", .25)
    H = 30.0
    biped(k, H=H, hip=.47, sh=4.4, shy=.76, fore=(.3, .9), chest=(2.5, 1.7), waist=(1.9, 1.4), hips=(2.1, 1.5), head=(2.0, 2.3, 2.0), arm=.38, thick=.62, splay=.6, hand=.95, foot=(.5, .7, .4), toes=0, round=.5)
    std_mats(k, skin="#a08a5f", deep="#6b5a3a", light="#c4b084", straw="#c9a84f", straw_deep="#8a6c2a", coat="#5a4632", coat_deep="#35281b", hat="#4a3a2c", hat_deep="#2b2119", stitch="#241a12", wood="#6b553c", iron="#7a7770", rust="#6a4329", wrap="#2c221a", lamp="#ffb23a", pump="#b8682a", pump_deep="#7a3f16", patch="#7a3a32", crow="#17161a")
    for m, kd in (("straw", "hair"), ("coat", "matte"), ("hat", "matte"), ("wood", "matte"), ("iron", "metal"), ("wrap", "leather"), ("pump", "matte"), ("patch", "matte"), ("crow", "coat")):
        k.mat(m, kd)
    glow(k, "lamp")
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("sack", "skin", "head", [(hy + hh * 1.0, 0, hz - .2, hw * .62, hd * .62), (hy + hh * .5, 0, hz, hw * 1.05, hd * 1.02), (hy - hh * .3, 0, hz, hw * 1.0, hd * 1.0), (hy - hh * .85, 0, hz - .1, hw * .62, hd * .62)], c=.8)
    k.block("jaw", "skin", "jaw", [0, hy - hh * .6, hz + hd * .7], (hw * .5, hh * .12, hd * .28), c=.15)
    k.slices("neckrope", "wrap", "head", [(hy - hh * .8, 0, hz - .1, hw * .68, hd * .68), (hy - hh * 1.0, 0, hz - .1, hw * .68, hd * .68)], c=.5)
    k.slices("ruff", "straw", "neck", [(hy - hh * .9, 0, hz - .1, hw * .6, hd * .6), (hy - hh * 1.6, 0, hz * .5, hw * 1.5, hd * 1.4)], c=.6, two_sided=True)
    k.fringe("ruff", hy - hh * 1.2, hy - hh * 1.65)
    k.tint("stitch", 1, ["sack"], z=[hz, 99], y=[hy - hh * .40, hy - hh * .30], ax=[0, hw * .72])
    for i in range(6):
        x = (i - 2.5) * hw * .26
        k.tint("stitch", 1, ["sack"], z=[hz, 99], y=[hy - hh * .54, hy - hh * .16], x=[r(x - .11), r(x + .11)])
    k.block("eye_l", "lamp", "head", [hw * .42, hy + hh * .16, hz + hd * .98], (.34, .30, .12), rot=[0, 0, 45])
    k.tint("patch", 1, ["sack"], x=[hw * .3, 9], y=[hy + hh * .4, hy + hh * .85], z=[0, 99])
    k.slices("coatbody", "coat", "chest", [(g["sy"] + .8, 0, g["fs"], 3.1, 1.6, {"bone": "chest"}), (g["sy"] - .6, 0, g["fs"], 4.0, 2.2, {"bone": "chest"}), (g["waist_y"], 0, .1, 2.6, 1.9, {"bone": "spine"}), (g["hip"] - 1, 0, 0, 3.0, 2.2, {"bone": "body"}), (g["hip"] - 7, 0, 0, 3.7, 2.9, {"bone": "body"})], c=.9, two_sided=True, caps=[False, False])
    k.fringe("coatbody", g["hip"] - 4.5, g["hip"] - 7.1)
    k.cut("coatbody", z=[.8, 99], ax=[0, .55], y=[0, g["chest_y"]])
    ax, ay, az = g["shoulder"]
    wx, wy, wz = g["wrist"]
    k.slices("coat_sleeve_l", "coat", "upper_arm_l", [(ay + 1.0, ax - .2, az, .9, 1.0, {"bone": "upper_arm_l"}), (ay - 1.0, ax, az, 1.1, 1.15, {"bone": "upper_arm_l"}), (g["elbow"][1], g["elbow"][0], g["elbow"][2], 1.0, 1.05, {"bone": "upper_arm_l"}), (wy + .6, wx, wz, 1.2, 1.3, {"bone": "lower_arm_l"})], c=.35, two_sided=True, caps=[True, False])
    k.slices("strawcuff_l", "straw", "lower_arm_l", [(wy + 1.6, wx, wz, .8, .9), (wy - 1.4, wx, wz, 1.3, 1.5)], c=.3, two_sided=True)
    k.fringe(["strawcuff_*"], wy + .4, wy - 1.5)
    k.slices("strawleg_l", "straw", "leg_l1", [(5.5, g["hx"] * 1.12, 0, .9, .95), (1.6, g["hx"] * 1.12, 0, 1.5, 1.6)], c=.4, two_sided=True)
    k.fringe(["strawleg_*"], 4.0, 1.5)
    k.slices("breeches_l", "patch", "leg_l0", [(g["hip"] + .5, g["hx"], 0, 1.25, 1.3), (g["knee"] - 2.2, g["hx"] * 1.1, .1, 1.05, 1.1, {"bone": "leg_l1"})], c=.4)
    k.tube("polearm", "wood", "chest", [[-7.4, g["sy"] + .4, g["fs"] - 1.3, .38, .38], [0, g["sy"] + .7, g["fs"] - 1.4, .4, .4], [7.4, g["sy"] + .3, g["fs"] - 1.3, .36, .36]])
    k.tube("polespine", "wood", "chest", [[0, hy - hh * .4, hz - 1.7, .4, .4], [0, g["waist_y"] - 2, -1.8, .42, .42]])
    k.slices("hat", "hat", "head", [(hy + hh * 2.3, .4, hz - .9, .35, .35), (hy + hh * 1.6, .1, hz - .4, hw * .62, hd * .62), (hy + hh * .82, 0, hz - .1, hw * 1.0, hd * 1.0), (hy + hh * .72, 0, hz - .1, hw * 1.95, hd * 1.9), (hy + hh * .62, 0, hz - .1, hw * 2.0, hd * 1.95)], c=.9)
    k.slices("hatband", "patch", "head", [(hy + hh * 1.05, 0, hz - .15, hw * .96, hd * .96), (hy + hh * .84, 0, hz - .1, hw * 1.03, hd * 1.03)], c=.8)
    k.slices("pumpkin", "pump", "head", [(hy + hh * 1.15, 0, hz, hw * .7, hd * .7), (hy + hh * .7, 0, hz, hw * 1.3, hd * 1.3), (hy - hh * .1, 0, hz, hw * 1.5, hd * 1.45), (hy - hh * .8, 0, hz, hw * 1.05, hd * 1.05)], c=1.0)
    k.tube("pumpstalk", "wood", "head", [[0, hy + hh * 1.1, hz, .4, .4], [.3, hy + hh * 1.6, hz - .3, .3, .3], [1.0, hy + hh * 1.8, hz - .5, .25, .25]])
    for nm, x, y, w, h, a in (("pumpeye_l", hw * .55, hy + hh * .22, .5, .45, 45), ("pumpnose", 0, hy - hh * .1, .24, .24, 45), ("pumpmouth", 0, hy - hh * .42, 1.5, .28, 0)):
        k.block(nm, "lamp", "head", [x, y, hz + hd * 1.42], (w, h, .12), rot=[0, 0, a])
    for i in range(3):
        k.block("pumptooth%d" % i, "pump", "head", [(i - 1) * .9, hy - hh * (.36 + .1 * (i % 2)), hz + hd * 1.47], (.2, .16, .12))
    for i in range(8):
        a = math.tau * i / 8
        k.tint("pump_deep", .8, ["pumpkin"], ball={"at": [r(math.sin(a) * hw * 1.5), r(hy), r(hz + math.cos(a) * hd * 1.45)], "r": [.28, 6, .28]})
    sickle = grip_r(k)
    x, y, z = sickle
    k.tube("sickle_grip", "wood", "hand_r", [[x, y, z - 1.2, .24, .24], [x, y, z + 1.4, .22, .22]])
    k.tube("sickle_blade", "iron", "hand_r", [[x, y, z + 1.4, .1, .3], [x, y - .9, z + 3.6, .09, .5], [x, y - 3.4, z + 5.4, .08, .5], [x, y - 6.0, z + 4.6, .06, .35], [x, y - 7.2, z + 2.8, .02, .03]])
    k.tube("fork_haft", "wood", "hand_r", [[x, y, z - 10, .2, .2], [x, y, z + 11, .2, .2]])
    for i in (-1, 0, 1):
        k.tube("fork_tine%d" % (i + 1), "iron", "hand_r", [[x, y, z + 10.6, .16, .16], [x + i * 1.1, y, z + 12.0, .13, .13], [x + i * 1.1, y - .3, z + 15.6, .03, .03]])
    k.along("crow", "crow", "chest", [(g["fs"] - 3.2, 4.9, g["sy"] + 1.15, .2, .2), (g["fs"] - 1.6, 4.9, g["sy"] + 1.25, .65, .6), (g["fs"] - .2, 4.9, g["sy"] + 1.9, .55, .55), (g["fs"] + .6, 4.9, g["sy"] + 2.3, .4, .4), (g["fs"] + 1.5, 4.9, g["sy"] + 2.1, .08, .08)], c=.2)
    k.tint("straw_deep", .6, mats=["straw"], spots={"scale": .7, "min": .5, "seed": 3, "stretch": [1, .3, 1]})
    k.tint("coat_deep", .6, mats=["coat"], spots={"scale": 1.4, "min": .52, "seed": 5})
    k.tint("patch", .95, ["coatbody"], x=[1.0, 2.6], y=[r(g["hip"] - 4), r(g["hip"] - 2)], z=[0, 99])
    k.tint("deep", .5, ["sack", "torso", "palm_*", "finger*"], spots={"scale": .9, "min": .55, "seed": 5})
    k.tint("hat_deep", .6, ["hat"], spots={"scale": 1.2, "min": .52, "seed": 5})
    k.tint("rust", .7, mats=["iron"], spots={"scale": .8, "min": .5, "seed": 6})
    k.looks({"brown": {"parts": ["hat", "hatband", "sack", "eye_*", "jaw", "neckrope", "sickle_*", "crow"]}, "black": {"parts": ["hat", "hatband", "sack", "eye_*", "jaw", "neckrope", "fork_*"], "colors": {"coat": "#24222a", "coat_deep": "#121116", "hat": "#1f1d22", "hat_deep": "#0f0e11", "patch": "#4a3a5a"}},
             "pumpkin": {"parts": ["pumpkin", "pump*", "sickle_*", "crow"], "colors": {"coat": "#4a4a34", "coat_deep": "#29291c"}}})
    biped_clips(k, "stiff", {"upper_arm_*": [0, 0, 26], "lower_arm_*": [-16, 0, 0], "hand_r": [-20, 0, 0], "head": [6, 0, 12]}, ("sweep", "chop"), rest="none", feed="still", dead="back", roar=22, look=4)
    k.loop("rest", {"upper_arm_*": [0, 0, 82], "lower_arm_*": [0, 0, -8], "head": [18, 0, 16]}, [], 6.0)      # on its pole, as it should be
    k.look = {"rim": .3, "eye_shine": .8}
    return k


@monster
def mimic():
    k = Kit("mimic", "A mimic: an iron-bound chest, exactly like the others until it opens the wrong way, all teeth and tongue, on four crooked little legs. Looks: oak, painted, gilt.", .25)
    k.colors.update({"wood": "#6b4a2f", "wood_deep": "#3f2a1a", "iron": "#5d5c5e", "rust": "#6a4329", "maw": "#5a1c26", "gum": "#8a3a44", "tooth": "#ddd0a8", "tongue": "#a04a5a", "tongue_deep": "#6b2a38", "eye": "#f0d04a", "pupil": "#0d0a06", "flesh": "#7a5a4a", "gold": "#b8923c", "claw": "#241c16"})
    for m, kd in (("wood", "matte"), ("iron", "metal"), ("maw", "matte"), ("gum", "matte"), ("tooth", "matte"), ("tongue", "matte"), ("flesh", "coat"), ("gold", "metal"), ("claw", "matte")):
        k.mat(m, kd)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    k.u, k.geo = 1.0, {}
    B, W, D, T = 3.4, 6.6, 4.4, 5.4                        # the box: floor height, half width, half depth, wall height
    k.bone("body", [0, B + 1, 0])
    k.bone("head", [0, B + T, -D], "body")                 # the lid, on its hinge
    k.bone("jaw", [0, B + 1, 0], "body")
    gait = {}
    for n, x, z, sg in (("fl_l", 4.6, 2.8, 1), ("bl_l", 4.6, -2.8, -1)):
        k.leg(n, "body", [[x, B + .8, z], [x + 2.2, B + 1.4, z + 1.2 * sg], [x + 2.0, .9, z + 1.6 * sg], [x + 2.0, 0, z + 1.9 * sg]], [34, -74], .05, axis=[0, 0, 1])
        k.tube(n[:-2] + "leg_l", "flesh", None, [[x, B + .8, z, .8, .8], [x + 2.2, B + 1.4, z + 1.2 * sg, .7, .7], [x + 2.0, .9, z + 1.6 * sg, .45, .45]], bones=[n + "0", n + "1", n + "2"])
        for i in range(3):
            k.tube(n[:-2] + "claw%d_l" % i, "claw", n + "2", [[x + 2.0 + (i - 1) * .4, .6, z + 1.6 * sg, .3, .3], [x + 2.0 + (i - 1) * .9, .1, z + 1.6 * sg + 1.5, .05, .05]])
        gait[n], gait[n[:-1] + "r"] = (0, .5) if sg > 0 else (.5, 0)
    k.gait = gait
    t = .5
    k.block("floor", "wood", "body", [0, B + .3, 0], (W, .4, D))
    for nm, at, half in (("front", [0, B + T / 2, D - t / 2], (W, T / 2, t / 2)), ("back", [0, B + T / 2, -D + t / 2], (W, T / 2, t / 2)), ("side_l", [W - t / 2, B + T / 2, 0], (t / 2, T / 2, D))):
        k.block(nm, "wood", "body", at, half)
    k.block("gullet", "maw", "body", [0, B + T * .62, 0], (W - t, .3, D - t))
    k.along("lid", "wood", "head", [(-D, 0, B + T + 1.3, W, 1.3), (D, 0, B + T + 1.3, W, 1.3)])
    k.along("lidtop", "wood", "head", [(-D * .8, 0, B + T + 2.9, W, .5), (D * .8, 0, B + T + 2.9, W, .5)])
    k.block("palate", "gum", "head", [0, B + T + .02, 0], (W - t, .12, D - t))
    for x in (-4.4, 4.4):                                 # iron: straps, corners, a lock
        k.block("strap_f%d" % (x > 0), "iron", "body", [x, B + T / 2, D + .02], (.55, T / 2 + .02, .14))
        k.along("strap_t%d" % (x > 0), "iron", "head", [(-D - .1, x, B + T + 1.4, .55, 1.42), (D + .14, x, B + T + 1.4, .55, 1.42)])
        k.block("strap_u%d" % (x > 0), "iron", "head", [x, B + T + 2.95, 0], (.55, .6, D * .82))
    k.block("rim_f", "iron", "body", [0, B + T - .35, D + .02], (W + .04, .35, .12))
    k.block("lockplate", "gold", "head", [0, B + T + .7, D + .16], (1.0, .9, .16), c=.25)
    k.block("hasp", "gold", "body", [0, B + T - .8, D + .16], (.7, .8, .16), c=.2)
    k.block("keyhole", "maw", "head", [0, B + T + .6, D + .34], (.18, .34, .04))
    k.block("ring_l", "iron", "body", [W + .3, B + T * .6, 0], (.18, .7, 1.1), c=.2)
    for i in range(9):
        x = -W + 1.0 + i * (2 * W - 2) / 8
        k.tube("tup%d" % i, "tooth", "head", [[x, B + T + .1, D - .7, .42, .3], [x, B + T - 1.6 - .5 * (i % 2), D - .6, .04, .04]])
        k.tube("tlo%d" % i, "tooth", "body", [[x + .6 if i < 8 else x, B + T - .6, D - .9, .4, .3], [x + .6 if i < 8 else x, B + T + .9 + .4 * (i % 2), D - .9, .04, .04]])
    for i in range(3):
        z = -D + 1.6 + i * 2.4
        k.tube("tside%d_l" % i, "tooth", "head", [[W - .8, B + T + .1, z, .3, .4], [W - .8, B + T - 1.7, z, .04, .04]])
    k.block("eye_l", "eye", "head", [2.6, B + T - .1, D - 2.2], (.85, .7, .6), c=.3)
    k.tint("pupil", 1, ["eye_*"], ax=[2.4, 2.8])
    p = None
    for i in range(4):
        k.bone("tongue%d" % i, [0, B + T * .72, -1.5 + i * 2.2], "body" if i == 0 else p)
        p = "tongue%d" % i
    k.tube("tongue", "tongue", None, [[0, B + T * .72, -2, 1.5, .4], [0, B + T * .74, .7, 1.6, .4], [0, B + T * .74, 2.9, 1.5, .36], [0, B + T * .72, 5.1, 1.2, .3], [0, B + T * .68, 7.4, .2, .1]], bones=["tongue0", "tongue1", "tongue2", "tongue3", "tongue3"])
    k.cut(["tongue"], z=[99, 100])
    for i in range(4):
        k.tint("wood_deep", .85, ["front", "back", "side_*"], y=[r(B + 1.3 + i * 1.35), r(B + 1.5 + i * 1.35)])
        k.tint("wood_deep", .85, ["lid", "lidtop"], z=[r(-D + 1.7 + i * 1.8), r(-D + 1.9 + i * 1.8)])
    k.tint("wood_deep", .5, mats=["wood"], spots={"scale": 1.2, "min": .55, "seed": 5, "stretch": [.25, 1, 1]})
    k.tint("rust", .6, mats=["iron"], spots={"scale": .8, "min": .56, "seed": 6})
    k.tint("tongue_deep", .7, ["tongue"], ax=[0, .22])
    k.coats = {"oak": {}, "painted": {"colors": {"wood": "#3f5a5f", "wood_deep": "#22363a"}}, "gilt": {"colors": {"wood": "#4a2a22", "wood_deep": "#291611", "iron": "#a8843a", "rust": "#6b5220"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, r(B + T), 3]}}}
    out = {"tongue1": [-8, 0, 0], "tongue2": [24, 0, 0], "tongue3": [44, 0, 0]}
    inn = {"tongue0": [0, 0, 0, 0, -.6, 0], "tongue1": [-60, 0, 0], "tongue2": [-110, 0, 0], "tongue3": [-60, 0, 0]}
    legs = {"contact": gait, "duty": .56, "tuck": 26}
    ajar = mix({"head": [-26, 0, 0]}, out)
    k.loop("stand", ajar, [{"bone": "head", "ch": "rx", "amp": 5, "k": 2}, {"bone": "tongue3", "ch": "ry", "amp": 16}, {"bone": "tongue2", "ch": "ry", "amp": 10, "at": .1}, {"bone": "body", "ch": "rz", "amp": 2}], 2.4)
    k.loop("walk", ajar, [{"bone": "head", "ch": "rx", "amp": 9, "k": 2}, {"bone": "body", "ch": "y", "amp": .2, "k": 2}, {"bone": "body", "ch": "rz", "amp": 2.5}, {"bone": "body", "ch": "ry", "amp": 4, "at": .25}, {"bone": "tongue3", "ch": "ry", "amp": 26}], 1, stride=.5, legs=dict(legs, lift=1.4))
    k.loop("run", mix(ajar, {"head": [-14, 0, 0]}), [{"bone": "head", "ch": "rx", "amp": 16, "k": 2}, {"bone": "body", "ch": "y", "amp": .3, "k": 2}, {"bone": "body", "ch": "rx", "amp": 3, "k": 2, "at": .2}, {"bone": "body", "ch": "rz", "amp": 3}], 1, stride=.95, legs=dict(legs, duty=.42, lift=2.4))
    shut = dict(inn, body=[0, 0, 0, 0, -B + .08, 0])
    tucked = {n: [(-2.6 if n.endswith("_l") else 2.6), .7, (-1.6 if n.startswith("fl") else 1.6)] for n in gait}
    k.loop("rest", shut, [], 4.0, feet=tucked)             # a chest
    k.once("notice", [(0, shut, tucked), (.25, mix(shut, {"head": [-6, 0, 0]}), tucked), (.42, mix(shut, {"head": [0, 0, 0]}), tucked), (.62, mix(out, {"head": [-78, 0, 0], "body": [-14, 0, 0, 0, 1.0, 0]})), (.82, mix(out, {"head": [-64, 0, 0], "body": [6, 0, 0]})), (1, ajar)], 1.2)
    k.attack(1, mix(inn, {"head": [-84, 0, 0], "body": [-22, 0, 0, 0, .4, -2.2]}), {n: [0, 0, -.6] for n in gait}, mix(inn, {"head": [-4, 0, 0], "body": [16, 0, 0, 0, 1.6, 4.0]}), {n: [0, .8 if n.startswith("fl") else 0, 2.4] for n in gait}, .55, .28)
    k.attack(2, mix(inn, {"head": [-60, 0, 0], "body": [-10, 0, 0, 0, 0, -1.0]}), None, mix({"tongue0": [0, 0, 0, 0, .4, 3.4], "tongue1": [-6, 0, 0, 0, 0, 3.4], "tongue2": [-4, 0, 0, 0, 0, 3.4], "tongue3": [0, 0, 0, 0, 0, 3.4], "head": [-50, 0, 0], "body": [6, 0, 0]}), None, .6, .34)
    k.once("hurt", [(0, ajar), (.35, mix({"head": [-50, 0, 10], "body": [-14, 10, 12, 0, 0, -1.6]}, out)), (1, ajar)], .3)
    k.once("dead", [(0, ajar), (.4, mix(out, {"head": [-100, 0, 0], "body": [-10, 0, 8]})), (.75, mix({"tongue2": [20, 10, 0], "tongue3": [30, 24, 0], "head": [-120, 0, 0], "body": [0, 0, 0, 0, -B + .1, 0]}), {n: [1.6 if n.endswith("_l") else -1.6, .3, 0] for n in gait}), (1, mix({"tongue2": [20, 10, 0], "tongue3": [30, 24, 0], "head": [-124, 0, 4], "body": [0, 0, 0, 0, -B + .1, 0]}), {n: [1.6 if n.endswith("_l") else -1.6, .3, 0] for n in gait})], .8)
    k.loop("feed", mix(inn, {"head": [-10, 0, 0]}), [{"bone": "head", "ch": "rx", "amp": 10, "k": 3}, {"bone": "body", "ch": "rz", "amp": 3, "k": 3}], 1.6)
    k.unsettled = True
    k.look = {"rim": .2, "eye_shine": .8}
    return k


# ------------------------------------------------------------------ elements and slimes

@monster
def fire_elemental():
    k = Kit("fire_elemental", "A fire elemental: a man's outline in flame round a core of slag, no feet, no face but three holes where it burns hottest. Looks: orange, white-hot, green witch-fire.", .5)
    H = 38.0
    biped(k, H=H, hip=.42, sh=5.4, shy=.72, fore=(1.0, 2.0), chest=(4.0, 3.0), waist=(2.7, 2.2), hips=(3.0, 2.4), head=(2.2, 2.6, 2.3), arm=.38, thick=1.05, splay=1.0, hand=1.5, claw=1.6, grip=False, fingers=3, hand_mat="flame")
    no_legs(k)
    k.colors.update({"skin": "#2a1a14", "deep": "#140c09", "light": "#6b3018", "flame": "#f2762a", "flame_hot": "#ffd06a", "flame_low": "#b53a16", "heart": "#fff0b8", "claw": "#ffcf6a"})
    k.mat("skin", "matte")
    for m in ("flame", "heart"):
        glow(k, m, grain=.3)
    k.mats["claw"] = {"kind": "glow", "color": "claw"}
    k.parts = [q for q in k.parts if q["name"] != "neck"]
    g = k.geo
    hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
    for i in range(3):
        k.bone("lick%d" % i, [0, (hip, g["sy"], hy)[i], (0, g["fs"], hz)[i]], ("body", "chest", "head")[i])
        k.bone("tip%d" % i, [0, (hip + 6, g["sy"] + 5, hy + 4)[i], (0, g["fs"], hz)[i]], "lick%d" % i)
    k.slices("skull", "skin", "head", [(hy + hh, 0, hz - .3, hw * .6, hd * .6), (hy + hh * .3, 0, hz, hw * .95, hd * .95), (hy - hh * .5, 0, hz, hw * .85, hd * .9), (hy - hh, 0, hz + .3, hw * .5, hd * .6)], c=.8)
    k.block("eye_l", "heart", "head", [hw * .42, hy + hh * .15, hz + hd * .93], (.5, .36, .2), rot=[0, 0, -18])
    k.slices("throat", "flame", "head", [(hy - hh * .4, 0, hz - .2, hw * .42, hd * .42), (lerp(g["sy"], hy - hh, .5), 0, lerp(g["fs"], hz, .5) - .1, hw * .34, hd * .34), (g["sy"] - .8, 0, g["fs"], hw * .7, hd * .6)], c=.4)
    k.bone("jaw2", [0, hy, hz], "head")
    k.block("mouthfire", "heart", "head", [0, hy - hh * .5, hz + hd * .92], (.85, .4, .2), c=.2)
    k.block("heartfire", "heart", "chest", [0, g["chest_y"] + 1, g["fs"] * .6 + g["cd"] * .92], (1.6, 2.0, .5), c=.7)
    rng = random.Random(9)

    def tongues(root, tip, y, z, n, w, d, L, out=.35):
        for i in range(n):
            a = math.tau * (i + rng.uniform(-.25, .25)) / n
            s, c = math.sin(a), math.cos(a)
            ll = L * rng.uniform(.65, 1.25)
            t = rng.uniform(.8, 1.3)
            k.tube("%s_%d" % (root, i), "flame", None, [[s * w * .8, y - ll * .25, z + c * d * .8, t * .5, t * .5], [s * w * (1 + out), y + ll * .15, z + c * d * (1 + out), t * 1.15, t], [s * w * (.9 + out), y + ll * .55, z + c * d * (.9 + out) - .4, t * .75, t * .65], [s * w * .6, y + ll, z + c * d * .5 - 1.4, .06, .06]], bones=[root, root, tip, tip], up=[0, 0, 1])
    tongues("lick2", "tip2", hy + hh * .5, hz, 8, hw * .9, hd * .9, 7.5, .15)
    tongues("lick1", "tip1", g["sy"] - 1.0, g["fs"], 9, 4.6, 2.8, 7.0)
    tongues("lick0", "tip0", hip + .5, 0, 9, 3.2, 2.6, 8.5)
    k.bone("foot0", [0, hip * .55, 0], "body")
    k.bone("foot1", [0, hip * .22, 0], "foot0")
    for q in range(3):                                    # below, it is a funnel of fire
        pts = []
        for i in range(8):
            t = i / 7
            a = q * math.tau / 3 + t * 3.4
            rr = 1.9 * (1 - t) + .4
            pts.append([math.sin(a) * rr, lerp(hip + 1, .3, t), math.cos(a) * rr, r(2.4 * (1 - t) + .5), r(2.4 * (1 - t) + .5)])
        k.tube("funnel%d" % q, "flame", None, pts, bones=["body", "body", "foot0", "foot0", "foot0", "foot1", "foot1", "foot1"], up=[0, 0, 1])
    for i in range(7):
        a = math.tau * i / 7
        k.tube("skirtfire%d" % i, "flame", "foot1", [[math.sin(a) * 2.2, 0, math.cos(a) * 2.2, .9, .9], [math.sin(a) * 3.6, 2.2, math.cos(a) * 3.6, .8, .8], [math.sin(a) * 3.2, 5.0 + (i % 3), math.cos(a) * 3.2, .05, .05]], up=[0, 0, 1])
    k.tint("flame_low", .8, ["lick*"], spots={"scale": 1.4, "min": .55, "seed": 4, "stretch": [1, .4, 1]})
    k.tint("flame_hot", .85, ["lick*", "funnel*", "skirtfire*", "palm_*", "finger*", "thumb_*"], spots={"scale": 1.6, "min": .56, "seed": 14, "stretch": [1, .35, 1]})
    k.tint("flame_hot", .8, ["skull", "torso", "arm_*"], spots={"scale": 2.0, "max": .16, "min": -1, "kind": "cells", "seed": 7})
    k.tint("light", .6, ["torso", "arm_*", "skull"], spots={"scale": 1.4, "min": .55, "seed": 5})
    k.coats = {"orange": {}, "white": {"colors": {"flame": "#ffb85a", "flame_hot": "#fff4d0", "flame_low": "#f2762a", "heart": "#ffffff"}}, "witch": {"colors": {"flame": "#4fc47a", "flame_hot": "#d0ffc4", "flame_low": "#1f7a5a", "heart": "#f0ffe0", "claw": "#a8ffb8", "light": "#1f4a34"}}}
    biped_clips(k, "stiff", {"upper_arm_*": [-14, 0, 16], "lower_arm_*": [-40, 0, 0]}, ("claw", "cast"), rest="none", feed="still", dead="front", roar=0, look=8)
    burn = []
    for i in range(3):
        burn += [{"bone": "tip%d" % i, "ch": "rx", "amp": 11, "k": 3, "at": .2 * i}, {"bone": "tip%d" % i, "ch": "rz", "amp": 12, "k": 2, "at": .3 * i}, {"bone": "lick%d" % i, "ch": "ry", "amp": 12, "k": 2, "at": .15 * i}, {"bone": "tip%d" % i, "ch": "y", "amp": .8, "k": 5, "at": .1 * i}]
    burn += [{"bone": "foot0", "ch": "ry", "amp": 20, "k": 2}, {"bone": "foot1", "ch": "ry", "amp": 30, "k": 2, "at": .2}, {"bone": "foot1", "ch": "x", "amp": .8, "k": 1}]
    element_ends(k, burn, hip, flat=.22)
    goes_out(k, 40)
    k.look = {"rim": 0}
    return k


def element_ends(k, osc, hip, flat=.2):
    """What a body of fire or air does with its loops, and how it goes out."""
    for c in ("stand", "walk", "run", "feed"):
        k.clips[c].pop("legs", None)
        k.clips[c]["osc"] = [o for o in k.clips[c]["osc"] if not (o.get("bone") == "body" and o["ch"] == "x")] + osc
        k.clips[c]["cycle_s"] = {"stand": 2.6, "feed": 2.6}.get(c, 1.0)
    for n, c in k.clips.items():
        for q in (c["keys"] if "keys" in c else [c]):
            q.pop("feet", None)
    first = k.clips["dead"]["keys"][0].get("pose", {})
    k.once("dead", [(0, first), (.3, {"chest": [-20, 0, 0], "head": [-30, 0, 0], "upper_arm_*": [-140, 0, 30], "body": [0, 0, 0, 0, 3, 0]}), (1, {"chest": [50, 0, 0], "spine": [40, 0, 0], "head": [60, 0, 0], "upper_arm_*": [-60, 0, 20], "body": [30, 90, 0, 0, r(-hip * (1 - flat)), 0], "foot0": [0, 0, 0, 0, r(hip * .4), 0], "foot1": [0, 0, 0, 0, r(hip * .3), 0]}, None, 1)], 1.0)
    k.loop("rest", {"chest": [30, 0, 0], "head": [30, 0, 0], "upper_arm_*": [-40, 0, 4], "lower_arm_*": [-90, 0, 0], "body": [0, 0, 0, 0, r(-hip * .55), 0], "foot0": [0, 0, 0, 0, r(hip * .30), 0], "foot1": [0, 0, 0, 0, r(hip * .2), 0]}, osc, 4.0)
    k.unsettled = True


@monster
def wind_elemental():
    k = Kit("wind_elemental", "A wind elemental: a tall gust with shoulders. Ribbons of pale air going round and round what might be a person, and everything it has picked up on the way going round with them. Looks: clear, dust, storm, autumn.", .5)
    H = 42.0
    biped(k, H=H, hip=.42, sh=5.2, shy=.74, fore=(1.0, 2.2), chest=(3.2, 2.4), waist=(2.0, 1.7), hips=(2.0, 1.7), head=(1.9, 2.5, 2.1), arm=.40, thick=.62, splay=1.0, hand=1.3, grip=False, fingers=3)
    no_legs(k)
    std_mats(k, skin="#b9cdd4", deep="#86a2ae", light="#e2eef0", inner="#9fb8c0", air="#c9dbe0", air_deep="#8fabb8", lamp="#f4fdff", leaf="#8a7a3a", chip="#7a6a54", socket="#5a7886", maw="#5a7886")
    k.mat("air", "coat")
    k.mat("leaf", "matte")
    k.mat("chip", "matte")
    glow(k, "lamp")
    g = k.geo
    hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
    k.slices("skull", "skin", "head", [(hy + hh * 1.1, 0, hz - 1.4, hw * .4, hd * .4), (hy + hh * .5, 0, hz - .2, hw * .95, hd * .95), (hy - hh * .4, 0, hz, hw * .9, hd * .9), (hy - hh, 0, hz + .4, hw * .45, hd * .55)], c=.7)
    k.block("eye_l", "lamp", "head", [hw * .42, hy + hh * .1, hz + hd * .93], (.42, .22, .16), rot=[0, 0, 16])
    k.block("mouth", "maw", "head", [0, hy - hh * .5, hz + hd * .88], (.5, .5, .2), c=.2)
    for i in range(6):
        k.tube("hair%d" % i, "air", "head", [[(i - 2.5) * .5, hy + hh * .8, hz - .6, .55, .3], [(i - 2.5) * 1.0, hy + hh * (1.3 + .2 * (i % 2)), hz - 3.4, .5, .25], [(i - 2.5) * 1.5, hy + hh * (.9 + .4 * (i % 2)), hz - 7.4, .05, .05]])
    rng = random.Random(5)

    def ribbon(name, bone, y0, y1, r0, r1, turns, w, at):
        n = 14
        k.tube(name, "air", bone, [[math.sin(at + turns * math.tau * i / n) * lerp(r0, r1, i / n), lerp(y0, y1, i / n), math.cos(at + turns * math.tau * i / n) * lerp(r0, r1, i / n), .16 if 0 < i < n else .05, w if 0 < i < n else .08] for i in range(n + 1)], up=[0, 1, 0], two_sided=True)
    for i, (nm, y, y0, y1, r0, r1, tn, w) in enumerate((("whirl0", hip * .4, .4, hip * 1.05, 5.4, 3.0, 1.15, 1.6), ("whirl1", hip + 2, hip * .5, g["sy"] - 3, 3.0, 4.6, .95, 1.3), ("whirl2", g["chest_y"], g["waist_y"], g["sy"] + 3.4, 4.6, 6.0, .9, 1.0))):
        k.bone(nm, [0, y, 0], "body")
        for j in range(2 + (i == 0)):
            ribbon("%s_r%d" % (nm, j), nm, y0, y1, r0, r1, tn, w, math.tau * j / (2 + (i == 0)))
        for j in range(5):
            a = math.tau * j / 5 + i
            q = rng.uniform(0, 1)
            rr = lerp(r0, r1, q) + 1.0
            k.block("%s_leaf%d" % (nm, j), "leaf" if j % 2 else "chip", nm, [math.sin(a) * rr, lerp(y0, y1, q), math.cos(a) * rr], (.55, .10, .4) if j % 2 else (.35, .3, .4), rot=[rng.uniform(-60, 60), rng.uniform(0, 180), rng.uniform(-60, 60)])
    stipple(k, ["whirl0_r*", "whirl1_r*", "whirl2_r*", "torso", "arm_*", "hair*"], H, 0, .22, .42, 3)
    k.tint("air_deep", .6, mats=["air", "skin"], spots={"scale": 1.8, "min": .52, "seed": 4, "stretch": [1, 3, 1]})
    k.coats = {"clear": {}, "dust": {"colors": {"skin": "#c4a878", "deep": "#94794f", "light": "#e4d0a8", "air": "#cfb588", "air_deep": "#a0865a", "socket": "#6b5434", "maw": "#6b5434"}}, "storm": {"colors": {"skin": "#6f7c8a", "deep": "#454f5c", "light": "#a4b0bc", "air": "#7f8c9a", "air_deep": "#525d6b", "lamp": "#cfe8ff", "socket": "#2f3843", "maw": "#2f3843"}}, "autumn": {"colors": {"leaf": "#b5602a", "chip": "#c4963a", "air": "#d6d0bc", "air_deep": "#a8a088", "skin": "#c9c4b0"}}}
    biped_clips(k, "stiff", {"upper_arm_*": [-6, 0, 24], "lower_arm_*": [-30, 0, 0]}, ("sweep", "cast"), rest="none", feed="still", dead="front", roar=0, look=8)
    k.bone("foot0", [0, hip * .5, 0], "body")
    k.bone("foot1", [0, hip * .3, 0], "foot0")
    element_ends(k, [{"bone": "body", "ch": "x", "amp": .9}, {"bone": "body", "ch": "z", "amp": .7, "at": .25}], hip)
    hover(k, 1.4, .8)
    for i, n in enumerate(("whirl0", "whirl1", "whirl2")):
        spin(k, n, (2, -1, 1)[i])
    goes_out(k, 44)
    k.look = {"rim": .6}
    return k


@monster
def ooze():
    k = Kit("ooze", "An ooze: a cartload of clear green slime with a skin on it, slumping along with whatever it last ate still drifting inside: a skull, a boot, a sword it has not finished with. Looks: green, amber, black tar.", .5)
    k.colors.update({"skin": "#6f9a3a", "deep": "#44661f", "light": "#a8cc62", "bubble": "#cfe88a", "bone": "#c9bd9a", "bone_deep": "#7f745a", "iron": "#8a8a86", "rust": "#6a4329", "void": "#1a240e", "hide": "#5a4230", "nucleus": "#d6f07a"})
    for m, kd in (("skin", "metal"), ("bone", "matte"), ("iron", "metal"), ("void", "matte"), ("hide", "leather")):
        k.mat(m, kd)
    k.finish["skin"] = {"grain": .06, "streak": 1, "top": .16, "under": .2, "edge": .06}
    glow(k, "nucleus")
    k.u, k.geo = 1.8, {}
    k.bone("body", [0, 1, 0])
    k.bone("head", [0, 6, 1], "body")                     # the crown of it
    lobes = [("lobe0", 0, 4.5, 5.6), ("lobe1", 6.2, 1.5, 4.8), ("lobe2", -6.0, 2.2, 4.6), ("lobe3", 4.6, -5.4, 5.0), ("lobe4", -4.4, -5.8, 5.2), ("lobe5", 0, -8.4, 4.4)]
    k.slices("dome", "skin", "head", [(12.6, 0, -.4, 2.4, 2.4), (11.4, 0, -.4, 5.0, 4.8), (8.0, 0, -.6, 7.2, 7.0), (4.0, 0, -.8, 8.2, 8.2), (1.0, 0, -1, 8.0, 8.2)], c=2.9)
    for i, (n, x, z, s) in enumerate(lobes):
        k.bone(n, [x, 1, z], "body")
        h = s * (1.05 + .12 * (i % 3))
        k.slices(n, "skin", n, [(h, x, z, s * .45, s * .45), (h * .82, x, z, s * .85, s * .85), (h * .4, x, z, s * 1.1, s * 1.1), (0, x, z, s * 1.2, s * 1.2)], c=s * .42)
    k.slices("skirtslime", "skin", "body", [(1.5, 0, -1.4, 10.8, 11.0), (0, 0, -1.4, 12.2, 12.4)], c=4.6)
    # what it has eaten: shown through where the skin is thin
    k.block("windowskull", "void", "head", [2.6, 6.6, 6.35], (2.0, 2.0, .2), c=.8, rot=[-14, 16, 0])
    k.block("eatenskull", "bone", "head", [2.6, 6.8, 6.55], (1.15, 1.05, .4), c=.4, rot=[-14, 16, 14])
    k.block("eatenjaw", "bone", "head", [2.5, 5.5, 6.75], (.8, .32, .35), c=.1, rot=[-14, 16, 14])
    k.block("socketa", "void", "head", [2.2, 6.95, 6.95], (.3, .3, .1), rot=[-14, 16, 14])
    k.block("socketb", "void", "head", [3.1, 7.1, 6.72], (.3, .3, .1), rot=[-14, 16, 14])
    k.tube("eatensword", "iron", "head", [[-3.0, 12.5, 1.0, .2, .5], [-5.2, 16.5, 1.6, .2, .45], [-6.6, 19.0, 2.0, .04, .05]])
    k.tube("eatenrib_l", "bone", "head", [[5.6, 4.6, 4.6, .3, .3], [7.6, 5.6, 2.6, .3, .3], [8.6, 5.0, 0, .15, .15]])
    k.block("boot", "hide", "lobe2", [-7.4, 4.6, 4.6], (.9, 1.5, .8), rot=[20, -20, 40], c=.2)
    k.block("nucleus", "nucleus", "head", [-2.6, 8.4, 6.0], (1.1, 1.0, .5), c=.4, rot=[-26, -18, 0])
    k.tint("deep", .55, mats=["skin"], spots={"scale": 2.6, "min": .54, "seed": 5})
    k.tint("light", .7, mats=["skin"], n=[0, 1, .2], nmin=.45, spots={"scale": 2.0, "min": .36, "seed": 9})
    k.tint("bubble", .9, mats=["skin"], spots={"scale": 1.9, "min": .80, "kind": "cells", "seed": 12})
    k.tint("deep", .8, mats=["skin"], y=[0, 1.4], soft=1.4)
    k.tint("bone_deep", .6, mats=["bone"], spots={"scale": .8, "min": .55, "seed": 2})
    k.tint("rust", .7, mats=["iron"], spots={"scale": .8, "min": .5, "seed": 2})
    k.coats = {"green": {}, "amber": {"colors": {"skin": "#b0782a", "deep": "#744a16", "light": "#e0b45c", "bubble": "#ffe0a0", "nucleus": "#ffd070", "void": "#2c1a08"}}, "tar": {"colors": {"skin": "#2c2a30", "deep": "#141318", "light": "#5f5a68", "bubble": "#8a8496", "nucleus": "#a86af0", "void": "#08070a"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 8, 4]}}}
    names = [q[0] for q in lobes]
    heave = lambda a, kk=1: [{"bone": n, "ch": ch, "amp": r(a * (.8 if ch == "z" else 1)), "k": kk, "at": r(i / 6 + (.25 if ch == "z" else 0), 3)} for i, n in enumerate(names) for ch in ("y", "z")] + [{"bone": "head", "ch": "y", "amp": r(a * .7), "k": kk, "at": .4}, {"bone": "head", "ch": "rx", "amp": r(a * 3.4), "k": kk, "at": .15}, {"bone": "head", "ch": "rz", "amp": r(a * 2.6), "k": kk, "at": .5}]   # noqa: E731
    down = {n: [0, 0, 0, 0, -.8, 0] for n in names}
    base = dict(down)
    k.loop("stand", base, heave(.8), 3.6)
    k.loop("walk", mix(base, {"head": [6, 0, 0, 0, 0, 1.0]}), heave(1.5), 1.4, stride=.8)
    k.loop("run", mix(base, {"head": [12, 0, 0, 0, 0, 2.0]}), heave(2.1), 1, stride=1.2)
    tall = mix(base, {"head": [-10, 0, 0, 0, 5.0, -1.0]}, {n: [0, 0, 0, 0, -1.2, 0] for n in names})
    k.once("notice", [(0, base), (.5, tall), (.8, mix(tall, {"head": [16, 0, 0]})), (1, base)], 1.1)
    k.attack(1, mix(base, {"head": [-18, 0, 0, 0, 5.4, -3.0], "lobe0": [0, 0, 0, 0, 3.0, -2.0]}), None, mix(base, {"head": [26, 0, 0, 0, -2.4, 5.4], "lobe0": [0, 0, 0, 0, .6, 6.6], "lobe1": [0, 0, 0, 0, 0, 3.0], "lobe2": [0, 0, 0, 0, 0, 3.0]}), None, .75, .4)
    k.attack(2, mix(base, {"head": [0, -30, 10, 0, 1.0, 0], "lobe1": [0, 0, 0, 2.6, 3.4, -3.0]}), None, mix(base, {"head": [6, 26, -8, 0, 0, 1.6], "lobe1": [0, 0, 0, -1.5, 1.6, 8.0], "lobe0": [0, 0, 0, 0, 0, 2.0]}), None, .6, .34)
    k.once("hurt", [(0, base), (.35, mix(base, {"head": [-16, 10, 8, 0, -1.6, -2.4]}, {n: [0, 0, 0, 0, -.8, 0] for n in names})), (1, base)], .3)
    flat = mix({n: [0, 0, 0, r(q[1] * .35), -4.6, r(q[2] * .35)] for n, q in zip(names, lobes)}, {"head": [0, 0, 0, 0, -9.6, 0]})
    k.once("dead", [(0, base), (.3, tall), (.8, flat), (1, mix(flat, {"head": [0, 0, 0, 0, -.8, 0]}))], 1.1)
    k.loop("rest", mix({n: [0, 0, 0, 0, -3.2, 0] for n in names}, {"head": [0, 0, 0, 0, -5.4, 0]}), heave(.25), 6.0)
    k.loop("feed", mix(base, {"head": [10, 0, 0, 0, -2.0, 2.0]}), heave(1.2, 2), 3.0)
    k.unsettled = True
    k.look = {"rim": .7}
    return k


# ------------------------------------------------------------------ crawling and flying

def bug_mats(k, **c):
    k.colors.update(dict(dict(shell="#8a4a26", shell_deep="#542a14", light="#c48a54", leg="#6b3a1e", jaw="#241610", eye="#120c0a", eye_lit="#8a7a6a", wing="#cfd8d2", vein="#8a968e", pupil="#0a0808"), **c))
    for m, kd in (("shell", "coat"), ("leg", "coat"), ("jaw", "matte"), ("wing", "metal")):
        k.mat(m, kd)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)


@monster
def giant_termite():
    k = Kit("giant_termite", "A giant termite: a dog's length of soft amber belly behind a horn-brown helmet of a head, jaws like shears, blind. Looks: soldier, worker, king.", .3, .72)
    bug_mats(k, shell="#c49a5c", shell_deep="#8a6434", light="#e8cc94", leg="#b5823f", helm="#6b3216", helm_deep="#3d1a0b")
    k.mat("helm", "coat")
    k.u, k.geo = 1.0, {}
    k.bone("body", [0, 4.4, 0])
    k.bone("head", [0, 4.8, 3.6], "body")
    k.bone("abdomen", [0, 4.6, -2.0], "body")
    k.bone("mand_l", [1.0, 4.4, 8.4], "head", True)
    k.along("thorax", "shell", "body", [(-2.6, 0, 4.5, 1.6, 1.3), (-.4, 0, 4.7, 2.1, 1.6), (2.0, 0, 4.7, 2.0, 1.6), (3.4, 0, 4.7, 1.3, 1.2)], c=.6)
    k.along("skull", "helm", "head", [(3.0, 0, 4.8, 1.6, 1.4), (5.0, 0, 5.0, 2.7, 2.1), (7.4, 0, 4.8, 2.6, 1.9), (8.8, 0, 4.5, 1.8, 1.3)], c=.8)
    k.along("abdomen", "shell", "abdomen", [(-13.6, 0, 4.0, .5, .5), (-12.2, 0, 4.2, 1.9, 1.7), (-8.8, 0, 4.7, 3.3, 2.9), (-5.0, 0, 4.9, 3.2, 2.8), (-2.2, 0, 4.6, 1.6, 1.4)], c=1.2)
    k.tube("mand_l", "jaw", "mand_l", [[1.0, 4.3, 8.2, .7, .5], [2.4, 4.3, 10.6, .55, .4], [1.7, 4.2, 13.0, .35, .3], [.3, 4.2, 13.8, .05, .05]], up=[0, 1, 0])
    k.tube("feeler_l", "leg", "head", [[1.2, 5.8, 8.2, .18, .18], [2.6, 7.0, 10.4, .14, .14], [4.0, 6.4, 13.0, .05, .05]])
    k.block("palp_l", "helm", "head", [.8, 3.6, 8.8], (.3, .3, .7))
    crawler(k, [(2.2, 42, 1.0), (.2, 88, .95), (-1.6, 136, 1.1)], 4.4, 7.6, 3.4, .42)
    for i in range(5):
        k.tint("shell_deep", .7, ["abdomen"], z=[r(-11.6 + i * 2.0), r(-11.1 + i * 2.0)])
    k.tint("light", .6, ["abdomen"], n=[0, -1, 0], nmin=.3)
    k.tint("shell_deep", .5, mats=["shell"], spots={"scale": 1.2, "min": .58, "seed": 5})
    k.tint("helm_deep", .6, ["skull"], spots={"scale": 1.0, "min": .55, "seed": 5})
    for i, z in enumerate((-1.4, .6)):
        k.tube("wing%d_l" % i, "wing", "body", [[.8, 6.4, z, .9, .06], [2.2, 7.0, z - 6, 1.5, .05], [2.6, 6.8, z - 13, .7, .04]], up=[0, 1, 0], two_sided=True)
    k.tint("vein", .7, ["wing*"], spots={"scale": 1.2, "max": .22, "min": -1, "kind": "cells", "seed": 4})
    k.looks({"soldier": {"parts": []}, "worker": {"parts": [], "colors": {"helm": "#b0854a", "helm_deep": "#7f5a2c", "shell": "#d6bd8c"}}, "king": {"parts": ["wing*"], "colors": {"shell": "#5a3018", "shell_deep": "#331a0c", "helm": "#33180b"}}})
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 5, 7]}}}
    plain_clips(k, legs=True, walk=.62, dart=5.0, spin_dead=180, lean=4, drop=1.8, extra=[{"bone": "mand_l", "ch": "ry", "amp": 7, "k": 2}, {"bone": "mand_r", "ch": "ry", "amp": -7, "k": 2}, {"bone": "abdomen", "ch": "rx", "amp": 3, "k": 2, "at": .2}])
    bite(k)
    k.look = {"rim": .4}
    return k


def bite(k, open_=30):
    """Jaws that open on the wind-up and meet on the blow."""
    for n in ("rear", "rear2", "notice"):
        for q in k.clips[n]["keys"][1:-1] + ([k.clips[n]["keys"][-1]] if n != "notice" else []):
            q["pose"] = mix(q.get("pose", {}), {"mand_l": [0, open_, 0], "mand_r": [0, -open_, 0]})
    for n in ("strike", "strike2"):
        k.clips[n]["keys"][0]["pose"] = dict(k.clips["rear" + n[6:]]["keys"][-1]["pose"])
        for q in k.clips[n]["keys"][1:3]:
            q["pose"] = mix(q.get("pose", {}), {"mand_l": [0, -14, 0], "mand_r": [0, 14, 0]})


@monster
def ettercap():
    k = Kit("ettercap", "An ettercap: something that was once shaped like a man and has been too long with spiders. Swollen grey-violet belly, too many eyes, hooked fangs, four spare legs folded over its back. Looks: violet, brown, bone-pale.", .3)
    H = 30.0
    biped(k, H=H, hip=.42, sh=4.0, shy=.68, fore=(3.0, 6.2), chest=(3.0, 2.3), waist=(2.6, 2.4), hips=(2.4, 1.9), belly=(3.6, 3.4, -.8), head=(2.0, 2.0, 2.0), neck_y=H * .72, head_y=H * .76, arm=.44, thick=.74, splay=1.1, hand=1.3, claw=1.7, grip=False, fingers=3, foot=(1.0, 2.6, .55), toes=2, toe_claw=1.6, beast_legs=True, round=.5)
    std_mats(k, skin="#6b5a6f", deep="#3b303e", light="#95829a", inner="#7a4a5a", bristle="#1f181f", lamp="#e03a2a", fang="#1c1310", silk="#d6d2c4", brand="#b8a274", claw="#1c1413")
    k.mat("bristle", "hair")
    k.mat("fang", "leather")
    k.mat("silk", "matte")
    glow(k, "lamp")
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.along("skull", "skin", "head", [(hz - 2.0, 0, hy, 1.5, 1.5), (hz, 0, hy + .3, 2.3, 2.0), (hz + 1.8, 0, hy, 1.9, 1.6), (hz + 2.6, 0, hy - .3, 1.3, 1.1)], c=.6)
    for i, (x, y, z, s) in enumerate(((.55, .55, 2.42, .42), (1.35, .75, 1.9, .34), (.45, 1.35, 1.75, .26), (1.75, .1, 1.7, .24))):
        k.block("eye%d_l" % i, "lamp", "head", [x, hy + y, hz + z], (s, s, .22), c=s * .35)
    k.bone("fang_l", [.7, hy - .8, hz + 2.2], "head", True)
    k.tube("chelicer_l", "skin", "fang_l", [[.75, hy - .6, hz + 2.2, .55, .55], [.85, hy - 1.6, hz + 2.9, .5, .5]])
    k.tube("fang_l", "fang", "fang_l", [[.85, hy - 1.5, hz + 2.9, .34, .34], [.95, hy - 2.7, hz + 2.8, .24, .24], [.6, hy - 3.7, hz + 2.2, .04, .04]])
    k.bone("sac", [0, g["waist_y"] + .5, -2.6], "spine")
    k.along("sac", "skin", "sac", [(-10.6, 0, g["waist_y"] + 1.2, .6, .6), (-9.4, 0, g["waist_y"] + 1.0, 2.4, 2.2), (-6.4, 0, g["waist_y"] + .8, 4.0, 3.7), (-3.4, 0, g["waist_y"] + .4, 3.2, 3.0), (-1.4, 0, g["waist_y"] + .2, 1.6, 1.8)], c=1.5)
    k.tint("brand", .9, ["sac"], ax=[0, .7], n=[0, 1, 0], nmin=-.2)
    k.tint("brand", .9, ["sac"], ax=[0, 2.2], z=[-6.9, -6.0], n=[0, 1, 0], nmin=-.2)
    for i, (y, a, up, out) in enumerate(((g["sy"] + .4, -30, 7.0, 6.0), (g["sy"] - 2.6, -12, 5.0, 8.2))):       # the spare legs, arched over its shoulders
        n = "limb%d" % i
        x0, z0 = 1.6, g["fs"] - 2.0 - i
        p1 = [x0 + out * .6, y + up, z0 - 2.0]
        p2 = [x0 + out * 1.25, y + up * .3, z0 + 3.4]
        p3 = [x0 + out * 1.1, y - up * .7, z0 + 7.4]
        k.bone(n + "a_l", [x0, y, z0], "chest", True)
        k.bone(n + "b_l", p1, n + "a_l", True)
        k.tube(n + "_l", "skin", None, [[x0, y, z0, .55, .55], p1 + [.5, .5], p2 + [.36, .36], p3 + [.05, .05]], bones=[n + "a_l", n + "b_l", n + "b_l", n + "b_l"])
    for i in range(9):
        a = math.tau * i / 9
        k.tube("bristle%d" % i, "bristle", "chest", [[math.sin(a) * 2.4, g["sy"] + .6, g["fs"] - .6 + math.cos(a) * 1.6, .3, .3], [math.sin(a) * 3.8, g["sy"] + 2.8, g["fs"] - 1.4 + math.cos(a) * 2.8, .04, .04]])
    k.tint("deep", .6, ["torso", "arm_*", "leg_*", "sac", "skull", "limb*"], spots={"scale": 1.3, "min": .54, "seed": 5})
    k.tint("light", .45, ["torso", "arm_*", "sac"], spots={"scale": .9, "min": .70, "kind": "cells", "seed": 11})
    k.tint("bristle", .8, ["limb*", "arm_*"], spots={"scale": 2.6, "min": .60, "seed": 3, "stretch": [.2, 1, .2]})
    k.coats = {"violet": {}, "brown": {"colors": {"skin": "#5a4636", "deep": "#33261c", "light": "#836a52"}}, "bone": {"colors": {"skin": "#a89d8c", "deep": "#6b6152", "light": "#cfc5b2", "brand": "#6b2a26"}}}
    biped_clips(k, "beast", {"upper_arm_*": [-14, 0, 12], "lower_arm_*": [-44, 0, 0], "head": [2, 0, 0]}, ("claw", "bite"), rest="crouch", feed="gnaw", dead="back", roar=0, look=14)
    for n, c in k.clips.items():
        if "osc" in c:
            c["osc"] += [{"bone": "limb%da_%s" % (i, s), "ch": "rz", "amp": 5 * m, "k": 2, "at": .3 * i} for i in (0, 1) for s, m in (("l", 1), ("r", -1))] + [{"bone": "fang_" + s, "ch": "rx", "amp": 6, "k": 4} for s in "lr"]
    spread = {"limb0a_*": [0, 0, 24], "limb1a_*": [0, 0, 18], "fang_*": [-34, 0, 0]}
    k.clips["notice"]["keys"][2]["pose"] = mix(k.clips["notice"]["keys"][2]["pose"], spread)
    for n in ("rear", "rear2"):
        for q in k.clips[n]["keys"][1:]:
            q["pose"] = mix(q["pose"], spread)
    k.look = {"rim": .35}
    return k


@monster
def wasp_queen():
    k = Kit("wasp_queen", "A blossom wasp: as long as an arm, black lacquer and honey bands, a waist like a thread, wings that blur. Looks: worker gold, queen crimson, petal-white.", .25, .8)
    bug_mats(k, shell="#d6a02c", shell_deep="#1f1814", light="#f0cf7a", leg="#b0782a", eye="#3a1f16", eye_lit="#c98a5a", sting="#120d0a", fur="#6b4a1c")
    k.mat("fur", "hair")
    k.u, k.geo = 1.0, {}
    U = 24.0
    k.bone("body", [0, U, 0])
    k.bone("head", [0, U + .2, 2.6], "body")
    k.bone("abdomen", [0, U - .3, -2.6], "body")
    k.bone("sting", [0, U - 4.4, -10.4], "abdomen")
    k.bone("mand_l", [.6, U - 1.0, 5.2], "head", True)
    k.along("thorax", "shell", "body", [(-2.6, 0, U, .9, .9), (-1.2, 0, U + .2, 1.9, 1.8), (1.0, 0, U + .3, 2.0, 1.9), (2.4, 0, U + .2, 1.1, 1.1)], c=.6)
    k.along("ruff", "fur", "body", [(1.4, 0, U + .3, 1.9, 1.8), (2.7, 0, U + .2, 1.5, 1.4)], c=.5)
    k.along("skull", "shell", "head", [(2.6, 0, U + .2, 1.0, 1.2), (3.6, 0, U + .1, 1.9, 1.9), (4.8, 0, U - .2, 1.5, 1.7), (5.4, 0, U - .5, .9, 1.1)], c=.5)
    k.along("eye_l", "eye", "head", [(3.0, 1.55, U + .5, .5, 1.1), (4.6, 1.4, U + .4, .5, 1.05)], c=.2)
    k.tint("eye_lit", .9, ["eye_*"], y=[U + .9, 99], spots={"scale": .5, "min": .5, "seed": 2})
    k.tube("mand_l", "sting", "mand_l", [[.6, U - 1.0, 5.2, .32, .26], [.9, U - 1.9, 6.0, .24, .2], [.2, U - 2.5, 6.2, .04, .04]])
    k.mat("sting", "leather")
    k.tube("feeler_l", "sting", "head", [[.5, U + 1.4, 4.8, .16, .16], [1.2, U + 2.9, 6.6, .14, .14], [2.0, U + 2.0, 9.0, .06, .06]])
    pts = [(-2.4, U - .1, .28), (-3.6, U - .3, .3), (-4.6, U - .6, 1.4), (-6.6, U - 1.6, 2.2), (-8.6, U - 3.0, 2.0), (-10.0, U - 4.3, 1.2), (-10.8, U - 5.2, .4)]
    k.tube("abdomen", "shell", "abdomen", [[0, y, z, w, w * .95] for z, y, w in pts])
    k.tube("abdomenb", "shell", "abdomen", [[0, y, z, w * .72, w * 1.2] for z, y, w in pts[2:]])
    k.tube("stinger", "sting", "sting", [[0, U - 5.0, -10.6, .26, .26], [0, U - 6.6, -11.4, .16, .16], [0, U - 8.4, -11.6, .03, .03]])
    for i, (z, h, w) in enumerate(((.6, 8.5, 1.5), (-.6, 6.2, 1.1))):
        k.bone("wing%d_l" % i, [.9, U + 1.9, z], "body", True)
        k.tube("wing%d_l" % i, "wing", "wing%d_l" % i, [[.9, U + 1.9, z, .3, .05], [h * .55, U + 3.2, z - 1.8, w, .05], [h, U + 3.6, z - 3.6 - i, w * .9, .04], [h * 1.14, U + 3.6, z - 4.6 - i, .2, .04]], up=[0, 1, 0], two_sided=True)
    for i, z in enumerate((1.4, .2, -1.0)):
        k.tube("leg%d_l" % i, "leg", "body", [[1.2, U - 1.2, z, .26, .26], [2.6, U - 2.0, z + .6 - i * .8, .24, .24], [2.2, U - 5.0, z - .4 - i * 1.0, .18, .18], [2.6, U - 7.4, z - 1.4 - i * 1.2, .05, .05]])
    for i in range(6):
        k.tint("shell_deep", 1, ["abdomen", "abdomenb"], z=[r(-10.4 + i * 1.15), r(-9.85 + i * 1.15)])
    k.tint("shell_deep", 1, ["thorax"], n=[0, 1, 0], nmin=.1)
    k.tint("shell_deep", .9, ["skull"], y=[U + 1.0, 99])
    k.tint("vein", .7, ["wing*"], spots={"scale": 1.0, "max": .22, "min": -1, "kind": "cells", "seed": 4})
    stipple(k, ["wing*"], 99, 0, .25, .25, 1)
    k.coats = {"gold": {}, "crimson": {"colors": {"shell": "#a03022", "light": "#d97a5a", "leg": "#7a2a1c", "fur": "#e0c48a"}}, "petal": {"colors": {"shell": "#e6d0d0", "shell_deep": "#6b3a4a", "leg": "#c49aa4", "fur": "#f0e0dc"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, U, 4]}}}
    folded = {"wing0_*": [0, 62, -10], "wing1_*": [0, 54, -10]}
    plain_clips(k, H=U - 7.4, wings=("wing0", "wing1"), fold=folded, beat=(34, 9), dart=8, spin_dead=170, drop=-U + 2.2, extra=[{"bone": "abdomen", "ch": "rx", "amp": 5, "k": 1}, {"bone": "sting", "ch": "z", "amp": .3, "k": 4}])
    bite(k, 18)
    # the second attack is the other end
    k.attack(2, {"body": [-34, 0, 0, 0, 3, -3], "abdomen": [-30, 0, 0]}, None, {"body": [-46, 0, 0, 0, 0, 7], "abdomen": [-74, 0, 0], "sting": [0, 0, 0, 0, -1.6, 0]}, None, .7, .28)
    k.look = {"rim": .5}
    return k


@monster
def gloom_moth():
    k = Kit("gloom_moth", "A gloom moth: big as an owl, soft as ash, a lamp-yellow eye on every wing that opens when it is frightened. It puts out candles. Looks: ash, plum, bark.", .3, .9)
    bug_mats(k, shell="#6b6370", shell_deep="#3a343f", light="#a89cae", leg="#4a434f", eye="#e8d68a", wing="#5f5666", wing_deep="#332d39", spot="#f2c84a", spot_core="#1c1512", fur="#8a7f90", fur_deep="#544b5a", dust="#c4b8c9")
    k.mats["wing"] = {"kind": "coat", "color": "wing"}
    k.mat("fur", "hair", grain=.24, streak=3)
    k.mat("lampspot", "glow", "spot", grain=.05, top=0, under=0, edge=0)
    k.u, k.geo = 1.0, {}
    U = 24.0
    k.bone("body", [0, U, 0])
    k.bone("head", [0, U + .3, 2.4], "body")
    k.along("trunkb", "fur", "body", [(-7.4, 0, U - .8, .3, .3), (-5.6, 0, U - .6, 1.2, 1.1), (-2.4, 0, U - .2, 1.7, 1.6), (.4, 0, U + .2, 2.2, 2.0), (2.2, 0, U + .3, 1.7, 1.6)], c=.6)
    k.slices("collar", "fur", "body", [(U + 2.2, 0, 1.4, 1.3, 1.0), (U + .4, 0, 1.8, 2.6, 1.9), (U - 1.4, 0, 1.4, 1.8, 1.5)], c=.7)
    k.along("skull", "fur", "head", [(2.4, 0, U + .3, 1.2, 1.2), (3.6, 0, U + .3, 1.3, 1.2), (4.3, 0, U + .1, .8, .8)], c=.4)
    k.along("eye_l", "eye", "head", [(2.9, 1.15, U + .5, .3, .55), (4.0, 1.05, U + .45, .3, .5)], c=.15)
    for s in range(6):
        t = s / 5
        k.tube("comb%d_l" % s, "shell", "head", [[.6 + 2.6 * t, U + 1.4 + 2.2 * t, 3.4 + 1.4 * t, .1, .1], [1.4 + 3.4 * t, U + 1.6 + 1.6 * t, 4.4 + 1.2 * t, .04, .04]])
    k.tube("feeler_l", "shell", "head", [[.4, U + 1.2, 3.2, .16, .16], [2.0, U + 2.6, 4.2, .13, .13], [3.6, U + 3.8, 5.0, .05, .05]])
    for i, (z, dx, dz, w0, w1) in enumerate(((1.0, 11.5, 2.6, 2.6, 3.9), (-1.6, 8.6, -5.6, 2.4, 3.4))):
        n = "wing%d" % i
        k.bone(n + "_l", [1.0, U + 1.0, z], "body", True)
        k.tube(n + "_l", "wing", n + "_l", [[1.0, U + 1.0, z, .9, .08], [dx * .45, U + 1.4, z + dz * .4, w0 * 1.2, .08], [dx * .85, U + 1.5, z + dz * .85, w1 * 1.1, .07], [dx * 1.12, U + 1.4, z + dz * 1.1, w1 * .55, .05]], up=[0, 1, 0], two_sided=True)
        cx, cz = dx * .74, z + dz * .74
        for sx in (1, -1):
            k.tint("wing_deep", .95, [n + "_*"], ball={"at": [r(sx * cx), U + 1.5, r(cz)], "r": [2.3, 9, 2.3]})
            k.tint("spot", 1, [n + "_*"], ball={"at": [r(sx * cx), U + 1.5, r(cz)], "r": [1.7, 9, 1.7]})
            k.tint("spot_core", 1, [n + "_*"], ball={"at": [r(sx * cx), U + 1.5, r(cz)], "r": [.75, 9, .75]})
        k.block(n + "lamp_l", "lampspot", n + "_l", [cx, U + 1.62, cz], (.95, .06, .95), c=.0, rot=[0, 45, 0])
        k.block(n + "lampcore_l", "shell", n + "_l", [cx, U + 1.72, cz], (.42, .05, .42), rot=[0, 45, 0])
    k.tint("wing_deep", .6, ["wing0_*", "wing1_*"], spots={"scale": 1.6, "min": .56, "seed": 5})
    k.tint("dust", .7, ["wing0_*", "wing1_*"], spots={"scale": .9, "min": .72, "seed": 15})
    k.tint("fur_deep", .6, mats=["fur"], spots={"scale": .7, "min": .52, "seed": 5})
    for i in range(3):
        k.tube("leg%d_l" % i, "leg", "body", [[1.0, U - 1.4, 1.6 - i * 1.4, .2, .2], [2.0, U - 2.6, 2.0 - i * 1.6, .16, .16], [2.0, U - 4.4, 1.4 - i * 1.6, .04, .04]])
    k.coats = {"ash": {}, "plum": {"colors": {"wing": "#5a3a58", "wing_deep": "#301c30", "fur": "#8a6486", "fur_deep": "#573c55", "spot": "#8fe6c4"}}, "bark": {"colors": {"wing": "#6b5238", "wing_deep": "#3b2c1c", "fur": "#947650", "fur_deep": "#5f4a30", "spot": "#f0a03a"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, U, 3]}}}
    plain_clips(k, H=U - 4.4, wings=("wing0", "wing1"), fold={"wing0_*": [0, 34, -14], "wing1_*": [0, 10, -16]}, beat=(38, 3), dart=7, spin_dead=175, drop=-U + 2.0, lean=10)
    k.look = {"rim": .6, "eye_shine": 1.0}
    return k


def wisp(sid, doc, colors, coats, size, shards=False):
    k = Kit(sid, doc, .3, size)
    k.colors.update(colors)
    for m in ("core", "flame", "mote"):
        glow(k, m, grain=.15)
    k.u, k.geo = 1.0, {}
    U = 20.0
    k.bone("body", [0, U, 0])
    k.bone("head", [0, U, 0], "body")
    k.bone("tip", [0, U + 3, 0], "head")
    k.bone("orbit0", [0, U, 0], "body")
    k.bone("orbit1", [0, U, 0], "body")
    k.slices("core", "core", "head", [(U + 1.7, 0, 0, .6, .6), (U + .7, 0, 0, 1.5, 1.5), (U - .6, 0, 0, 1.4, 1.4), (U - 1.6, 0, 0, .5, .5)], c=.6)
    if shards:
        for i in range(6):
            a = math.tau * i / 6
            k.tube("ray%d" % i, "flame", "head", [[math.sin(a) * 1.2, U, math.cos(a) * 1.2, .45, .45], [math.sin(a) * 3.0, U + (1.4 if i % 2 else -1.4), math.cos(a) * 3.0, .04, .04]], up=[0, 1, 0])
    else:
        for i in range(5):
            a = math.tau * i / 5
            k.tube("tongue%d" % i, "flame", None, [[math.sin(a) * 1.1, U - 1.6, math.cos(a) * 1.1, .5, .5], [math.sin(a) * 2.1, U + .4, math.cos(a) * 2.1, .85, .7], [math.sin(a) * 1.5, U + 3.0, math.cos(a) * 1.5, .55, .5], [math.sin(a) * .4, U + 5.6 + (i % 2), math.cos(a) * .4, .05, .05]], bones=["head", "head", "tip", "tip"], up=[0, 0, 1])
    for q in range(2):
        for i in range(4):
            a = math.tau * i / 4 + q
            k.block("mote%d_%d" % (q, i), "mote", "orbit%d" % q, [math.sin(a) * (3.6 + q * 1.8), U + (1.6 if i % 2 else -1.2) * (1 + q * .4), math.cos(a) * (3.6 + q * 1.8)], (.26, .26, .26), rot=[30, 45, 0])
    for i in range(3):
        k.tube("trail%d" % i, "mote", "tip" if i == 1 else "head", [[(i - 1) * .8, U - 1.4, -.6, .3, .3], [(i - 1) * 1.2, U - 3.8, -1.4, .2, .2], [(i - 1) * .9, U - 7.0 - i, -1.8, .03, .03]], up=[0, 0, 1])
    k.tint("core", .7, ["tongue*", "ray*"], y=[0, U + 1.0], soft=1.5)
    k.coats = coats
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, U, 0]}}}
    flick = [{"bone": "tip", "ch": "rx", "amp": 14, "k": 3}, {"bone": "tip", "ch": "rz", "amp": 14, "k": 2, "at": .3}, {"bone": "tip", "ch": "y", "amp": .7, "k": 5}, {"bone": "head", "ch": "ry", "amp": 40, "at": .1}]
    plain_clips(k, H=U - 5, extra=flick, dart=9, drop=-U + 1.2, spin_dead=0, lean=26, walk=2.2)
    spin(k, "orbit0", 1)
    spin(k, "orbit1", -1)
    gone = {"head": [0, 180, 0, 0, 0, 0], "orbit0": [0, 200, 0, 0, 0, 0]}
    k.once("dead", [(0, {}), (.25, {"body": [0, 0, 0, 0, 5, 0]}), (.7, mix(gone, {"body": [0, 0, 0, 0, -U + 1.4, 0]}), None, 1), (1, mix(gone, {"body": [0, 0, 0, 0, -U - 20, 0]}), None, 1)], 1.2)
    k.sinks = True                                        # a dead light is out: the last of it goes into the ground
    k.loop("rest", {"body": [0, 0, 0, 0, -U + 5, 0]}, flick, 4.0)
    k.look = {"rim": 0}
    return k


@monster
def will_o_wisp():
    return wisp("will_o_wisp", "A will-o'-the-wisp: a green-gold flame no bigger than two hands, over water, just ahead. Looks: marsh gold, corpse blue, rose.", {"core": "#f8ffd0", "flame": "#a8d84a", "mote": "#d8f08a"},
                {"marsh": {}, "corpse": {"colors": {"core": "#eafcff", "flame": "#5fb8e0", "mote": "#a8e4f8"}}, "rose": {"colors": {"core": "#fff0ea", "flame": "#e08a7a", "mote": "#f8c4b0"}}}, 1.15)


@monster
def arcane_wisp():
    return wisp("arcane_wisp", "An arcane wisp: a violet spark with points to it, that drinks the light out of a spell. Looks: violet, blue, gold.", {"core": "#fbeaff", "flame": "#a45ae0", "mote": "#d9a8ff"},
                {"violet": {}, "blue": {"colors": {"core": "#eaf4ff", "flame": "#4a78f0", "mote": "#a0c0ff"}}, "gold": {"colors": {"core": "#fffbe6", "flame": "#e8a83a", "mote": "#ffdf90"}}}, 1.1, True)


@monster
def rat_king():
    k = Kit("rat_king", "A rat king: seven rats grown together at the tails in a knot of tail and hair and straw, pulling seven ways and going one. Looks: brown, plague-grey, with a bent tin crown.", .25, 1.1)
    k.colors.update({"skin": "#4a3d33", "deep": "#291f19", "light": "#6f5f4c", "bare": "#a8776a", "bare_deep": "#6f453c", "eye": "#e0402a", "tooth": "#c9a94e", "straw": "#a08a4a", "gold": "#b08d3e", "claw": "#2a211a"})
    for m, kd in (("skin", "coat"), ("bare", "matte"), ("tooth", "matte"), ("straw", "hair"), ("gold", "metal")):
        k.mat(m, kd)
    k.mat("eye", "glow", grain=0, top=0, under=0, edge=0)
    k.u, k.geo = 1.4, {}
    k.bone("body", [0, 2.2, 0])
    k.bone("head", [0, 3.4, 0], "body")
    k.slices("knot", "bare", "body", [(4.4, 0, 0, 1.4, 1.4), (3.2, 0, 0, 2.5, 2.5), (1.2, 0, 0, 2.9, 2.9), (.1, 0, 0, 2.4, 2.4)], c=.9)
    for i in range(9):
        a = math.tau * i / 9
        k.tube("loop%d" % i, "bare", "body", [[math.sin(a) * 1.2, 1.6, math.cos(a) * 1.2, .4, .4], [math.sin(a + .7) * 3.0, 3.6 + (i % 3) * .5, math.cos(a + .7) * 3.0, .38, .38], [math.sin(a + 1.6) * 3.0, 2.2, math.cos(a + 1.6) * 3.0, .36, .36], [math.sin(a + 2.4) * 1.4, 3.8, math.cos(a + 2.4) * 1.4, .3, .3]], up=[0, 1, 0])
        k.tube("strawbit%d" % i, "straw", "body", [[math.sin(a * 1.7) * 1.6, 2.6, math.cos(a * 1.7) * 1.6, .1, .1], [math.sin(a * 1.7) * 4.2, 3.2 + (i % 4) * .6, math.cos(a * 1.7) * 4.2, .06, .06]])
    rats = []
    for i, h in enumerate((8, 60, 112, 158, -46, -100, -148)):
        a = math.radians(h)
        s = 1.25 if i == 0 else (1.0 - .06 * (i % 3))
        n = "rat%d" % i
        dx, dz = math.sin(a), math.cos(a)
        P = lambda f, u_, y: [dx * f * s + dz * u_ * s, y * s, dz * f * s - dx * u_ * s]         # noqa: E731
        k.bone(n, P(3.4, 0, 1.6), "body")
        k.bone(n + "h", P(9.0, 0, 2.6), n)
        k.tube(n + "tail", "bare", n, [P(1.0, 0, 2.6) + [.42, .42], P(3.6, 0, 2.2) + [.55, .55]], mirror=False)
        k.tube(n + "body", "skin", n, [P(3.2, 0, 1.9) + [.7 * s, .8 * s], P(4.8, 0, 2.2) + [1.65 * s, 1.75 * s], P(7.2, 0, 2.2) + [1.5 * s, 1.65 * s], P(9.0, 0, 2.5) + [1.0 * s, 1.1 * s]], mirror=False)
        k.tube(n + "back", "skin", n, [P(4.0, 0, 2.6) + [.8 * s, 1.6 * s], P(6.0, 0, 2.8) + [1.0 * s, 1.75 * s], P(8.6, 0, 2.9) + [.6 * s, 1.1 * s]], mirror=False)
        k.tube(n + "head", "skin", n + "h", [P(8.8, 0, 2.7) + [.95 * s, .95 * s], P(10.2, 0, 2.7) + [1.05 * s, .95 * s], P(12.0, 0, 2.3) + [.55 * s, .5 * s], P(13.0, 0, 2.1) + [.22 * s, .22 * s]], mirror=False)
        for sd in (1, -1):
            q = "a" if sd > 0 else "b"
            k.tube(n + "ear" + q, "bare", n + "h", [P(9.6, .7 * sd, 3.4) + [.5 * s, .12], P(9.2, 1.2 * sd, 4.4) + [.55 * s, .1], P(9.0, 1.3 * sd, 4.9) + [.1, .06]], mirror=False)
            k.block(n + "eye" + q, "eye", n + "h", P(10.7, .82 * sd, 3.05), (.2 * s, .2 * s, .2 * s), rot=[0, h, 0], mirror=False)
            for j, f in enumerate((4.6, 8.4)):
                k.tube(n + "foot%d" % j + q, "bare", n, [P(f, 1.1 * sd, 1.2) + [.35 * s, .4 * s], P(f + .3, 1.6 * sd, .25) + [.3 * s, .2 * s], P(f + 1.6, 1.8 * sd, .15) + [.12, .1]], mirror=False)
        k.tube(n + "tooth", "tooth", n + "h", [P(12.7, 0, 1.9) + [.16, .12], P(12.9, 0, 1.1) + [.1, .06]], mirror=False)
        rats.append((n, h))
    k.slices("tincrown", "gold", "rat0h", [(4.9, r(math.sin(math.radians(8)) * 12.0), r(math.cos(math.radians(8)) * 12.0), 1.0, 1.0), (4.2, r(math.sin(math.radians(8)) * 12.0), r(math.cos(math.radians(8)) * 12.0), 1.0, 1.0)], c=.35, two_sided=True)
    for i in range(5):
        a = math.tau * i / 5
        k.tube("tinpoint%d" % i, "gold", "rat0h", [[math.sin(math.radians(8)) * 12 + math.sin(a) * .95, 4.8, math.cos(math.radians(8)) * 12 + math.cos(a) * .95, .26, .1], [math.sin(math.radians(8)) * 12 + math.sin(a) * 1.05, 5.9, math.cos(math.radians(8)) * 12 + math.cos(a) * 1.05, .04, .04]])
    k.tint("deep", .6, mats=["skin"], spots={"scale": .9, "min": .54, "seed": 5})
    k.tint("light", .4, mats=["skin"], spots={"scale": .7, "min": .68, "seed": 15})
    k.tint("bare_deep", .6, mats=["bare"], spots={"scale": .6, "min": .52, "seed": 3})
    k.looks({"brown": {"parts": []}, "crowned": {"parts": ["tincrown", "tinpoint*"], "colors": {"skin": "#33291f", "deep": "#1b140e"}}, "plague": {"parts": [], "colors": {"skin": "#6b675e", "deep": "#413e38", "light": "#918c80"}}})
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 5, 0]}}}

    def scrabble(a, kk):
        out = []
        for i, (n, h) in enumerate(rats):
            q = math.radians(h)
            out += [{"bone": n, "ch": "ry", "amp": a, "k": kk, "at": r(i * .37)}, {"bone": n + "h", "ch": "ry", "amp": a * 1.6, "k": kk, "at": r(i * .37 + .2)}, {"bone": n, "ch": "y", "amp": r(a * .03, 2), "k": kk * 2, "at": r(i * .29)},
                    {"bone": n + "h", "ch": "rx" if abs(math.cos(q)) > .7 else "rz", "amp": a, "k": kk + 1, "at": r(i * .21)}]
        return out
    lift = lambda n, h, d: {n: [r(-d * math.cos(math.radians(h)), 1), 0, r(d * math.sin(math.radians(h)), 1)]}      # noqa: E731
    allup = lambda d, dh: mix(*[lift(n, h, d) for n, h in rats], *[lift(n + "h", h, dh) for n, h in rats])           # noqa: E731
    k.loop("stand", {}, scrabble(6, 1), 2.0)
    k.loop("walk", {}, scrabble(9, 2) + [{"bone": "body", "ch": "ry", "amp": 7}], 1.0, stride=.6)
    k.loop("run", {}, scrabble(12, 3) + [{"bone": "body", "ch": "ry", "amp": 9}], .7, stride=1.1)
    k.once("notice", [(0, {}), (.4, allup(16, 20)), (.8, allup(14, 34)), (1, {})], .9)
    k.attack(1, mix(allup(22, 14), {"body": [0, -16, 0, 0, .4, -2.0]}), None, mix(allup(-2, -6), {"body": [0, 6, 0, 0, 1.0, 5.0]}), None, .6, .3)
    k.attack(2, mix({"body": [0, -60, 0, 0, .3, 0]}, allup(10, 10)), None, mix({"body": [0, 70, 0, 0, .2, 2.4]}, allup(4, 0)), None, .6, .4)
    k.once("hurt", [(0, {}), (.35, mix(allup(18, 30), {"body": [0, 14, 0, 0, .8, -1.6]})), (1, {})], .3)
    k.once("dead", [(0, {}), (.4, allup(34, 40)), (1, mix(*[{n: [r(90 * math.sin(math.radians(h)) * .0), 0, 0, 0, -.7, 0], n + "h": [0, 34 * (-1) ** i, 0]} for i, (n, h) in enumerate(rats)], {"body": [0, 20, 0, 0, -.4, 0]}))], .8)
    k.loop("rest", mix(*[{n: [0, 26, 0, 0, -.5, 0], n + "h": [0, 44, 0]} for n, _ in rats]), scrabble(1.2, 1), 5.0)
    k.loop("feed", mix(*[lift(n + "h", h, -16) for n, h in rats]), scrabble(5, 4), 2.4)
    k.unsettled = True
    k.look = {"rim": .3}
    return k


@monster
def centaur_band():
    import os
    with open(os.path.join(bk.ms.OUT, "horse.json"), encoding="utf8") as f:
        d = json.load(f)
    k = Kit("centaur_band", "A centaur of the steppe: a horse to the withers and a broad brown archer above them, braided, belted, tattooed, a recurved bow in his hand and a sabre at his side. Looks: bay man, grey woman-captain with a crest, dun youth, black chief in a wolfskin.", .5)
    gone = ("neck", "head", "chin", "ear_l", "eye_l", "lid_l", "crest", "forelock")
    dropb = ("stirrup_l", "leather_l", "rein_l", "neck2", "head", "jaw", "ear_l", "lid_l", "forelock", "neck1") + tuple("mane%d_l" % i for i in range(1, 6))
    k.bones = [b for b in d["bones"] if b["name"] not in dropb]
    k.legs, k.mats, k.finish = d["legs"], d["mats"], d["finish"]
    k.parts = [q for q in d["parts"] if q["name"] not in gone and not q["name"].startswith("lock")]
    k.paint = [q for q in d["paint"] if "white" not in str(q) and not any(p in str(q.get("parts", "")) for p in ("head", "neck", "ear", "crest"))]
    k.colors = dict(d["colors"])
    # the man: joined where the horse's neck would be
    B, Z = 21.0, 10.4
    man = Kit("m", "", .5)
    biped(man, H=27.5, hip=.47, sh=4.3, shy=.765, fore=(.4, 1.0), chest=(3.3, 2.1), waist=(2.7, 1.8), hips=(3.0, 2.2), head=(1.6, 2.0, 1.8), arm=.335, thick=1.0, splay=.6, hand=1.1)
    no_legs(man)
    man.colors.update(skin="#8a5f42", deep="#5c3c28", light="#ab7f5f")
    std_mats(man, skin="#8a5f42", deep="#5c3c28", light="#ab7f5f", inner="#8a4a38", hair="#1f1712", hair_deep="#0f0a08", eye="#6b4a24", lips="#7a4236", leather="#5a3d28", leather_deep="#33221a", bow="#6b4a2a", horn="#b39a6b", cord="#d6cbb0", iron="#8f8d88", feather="#b0a48c", feather_deep="#4a3a2c", ink="#2f4a52", wolf="#6f6a63", wolf_deep="#403c37", gold="#b08d3e", quiver="#6b2f22", wrap="#2c221a")
    for m, kd in (("hair", "hair"), ("leather", "leather"), ("bow", "matte"), ("horn", "matte"), ("cord", "matte"), ("iron", "metal"), ("feather", "coat"), ("wolf", "hair"), ("gold", "metal"), ("quiver", "leather"), ("wrap", "leather")):
        man.mat(m, kd)
    fairface(man, stern=1.2)
    g = man.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    man.slices("scalp", "hair", "head", [(hy + hh * 1.06, 0, hz - .3, hw * .66, hd * .66), (hy + hh * .62, 0, hz - .15, hw * 1.07, hd * 1.0), (hy - hh * .3, 0, hz - .7, hw * 1.05, hd * .72)], c=.5)
    man.cut("scalp", z=[hz + hd * .3, 99], y=[0, hy + hh * .6])
    man.tube("braid_l", "hair", "head", [[hw * .9, hy + .4, hz - .4, .5, .5], [hw * 1.3, hy - hh * 1.2, hz - .2, .45, .45], [hw * 1.35, hy - hh * 2.8, hz + .2, .35, .35], [hw * 1.3, hy - hh * 3.3, hz + .2, .08, .08]])
    man.tube("beard", "hair", "head", [[0, hy - hh * .74, hz + hd * .84, .8, .5], [0, hy - hh * 1.3, hz + hd * .95, .5, .4], [0, hy - hh * 1.7, hz + hd * .95, .06, .06]])
    man.slices("harness", "leather", "chest", [(g["chest_y"] + .6, 0, .3, 3.5, 2.35), (g["chest_y"] - .6, 0, .25, 3.45, 2.35)], c=.9, two_sided=True, caps=[False, False])
    man.tube("baldric", "leather", "chest", [[3.0, g["sy"] + .5, .2, .6, .1], [1.4, g["sy"] - 1.4, 2.5, .6, .1], [-1.2, g["waist_y"] + 1, 2.2, .6, .1], [-2.8, g["waist_y"] - .4, .4, .6, .1]], two_sided=True, up=[0, 0, 1])
    man.block("quiver", "quiver", "chest", [-2.2, g["sy"] - 1.0, -2.9], (1.0, 3.0, .8), rot=[-10, 0, -20], c=.3)
    for i in range(4):
        man.tube("arrow%d" % i, "feather", "chest", [[-3.4 + .5 * i, g["sy"] + 1.6, -3.2, .1, .1], [-3.9 + .55 * i, g["sy"] + 3.6, -3.5, .3, .08], [-4.2 + .6 * i, g["sy"] + 4.8, -3.7, .25, .06]])
    gx, gy, gz = g["grip"]                                 # the bow stands in the left fist
    man.tube("bow", "bow", "hand_l", [[gx, gy - 7.4, gz + 1.2, .12, .12], [gx, gy - 6.4, gz - .4, .22, .2], [gx, gy - 3.4, gz + 1.8, .3, .26], [gx, gy, gz + .5, .26, .3], [gx, gy + 3.4, gz + 1.8, .3, .26], [gx, gy + 6.4, gz - .4, .22, .2], [gx, gy + 7.4, gz + 1.2, .12, .12]], mirror=False, up=[0, 0, 1])
    man.tube("bowstring", "cord", "hand_l", [[gx, gy - 6.6, gz - .4, .05, .05], [gx, gy + 6.6, gz - .4, .05, .05]], mirror=False, up=[0, 0, 1])
    sword(man, "sabre", length=12.0, width=.42, curve=.8)
    for i in range(6):
        a = math.radians(-60 + 24 * i)
        man.tube("crest%d" % i, "feather", "head", [[math.sin(a) * hw * .7, hy + hh * .8, hz - .6, .35, .12], [math.sin(a) * hw * 1.5, hy + hh * 2.0, hz - 1.4, .5, .1], [math.sin(a) * hw * 2.0, hy + hh * (2.8 + .3 * (i in (2, 3))), hz - 1.8, .06, .05]])
    skirt(man, "wolfskin", "wolf", "chest", g["sy"] + 1.6, g["sy"] - 6.0, 2.6, 2.2, 5.2, 3.2, .3, -.2, hem=.6)
    man.cut("wolfskin", z=[1.2, 99], ax=[0, 1.6])
    man.slices("belt", "leather", "body", [(g["hip"] + 2.2, 0, .1, 3.2, 2.4), (g["hip"] + .8, 0, .1, 3.5, 2.8)], c=1.0)
    man.block("buckle", "gold", "body", [0, g["hip"] + 1.5, 2.7], (.7, .6, .2), c=.2)
    man.tint("ink", .85, ["arm_*"], y=[r(g["elbow"][1] + .4), r(g["elbow"][1] + 2.6)], spots={"scale": 1.0, "min": .5, "seed": 4, "stretch": [.3, 1, 1]})
    man.tint("ink", .8, ["torso"], ball={"at": [1.6, r(g["chest_y"] + 1.2), 2.0], "r": [1.2, 1.6, 2]}, spots={"scale": .8, "min": .48, "seed": 9})
    man.tint("deep", .45, ["torso", "arm_*", "skull"], spots={"scale": 1.2, "min": .6, "seed": 5})
    man.tint("light", .4, ["torso", "arm_*"], z=[.8, 99], soft=1)
    man.tint("hair_deep", .6, ["scalp", "braid_*", "beard"], spots={"scale": .5, "min": .5, "seed": 3})
    man.tint("wolf_deep", .7, ["wolfskin"], spots={"scale": .9, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    man.tint("feather_deep", .8, ["feather", "arrow*", "crest*"], spots={"scale": 1.0, "min": .56, "seed": 2})
    man.tint("leather_deep", .5, mats=["leather", "quiver"], spots={"scale": .8, "min": .56, "seed": 2})
    dy, dz = B - g["hip"], Z

    def moved(q):
        q = json.loads(json.dumps(q))
        q["name"] = {"torso": "breast", "body": "waist"}.get(q["name"], q["name"])
        if "tube" in q:
            for p in q["tube"]:
                p[1], p[2] = r(p[1] + dy), r(p[2] + dz)
        else:
            a = q.get("at", [0, 0, 0])
            q["at"] = [a[0], r(a[1] + dy), r(a[2] + dz)]
        ren = lambda b: {"body": "waist", "chest": "breastb"}.get(b, b)     # noqa: E731
        if "bone" in q:
            q["bone"] = ren(q["bone"])
        for rr in q.get("rings", []):
            if "bone" in rr:
                rr["bone"] = ren(rr["bone"])
        if "bones" in q:
            q["bones"] = [ren(b) for b in q["bones"]]
        return q
    k.parts += [moved(q) for q in man.parts]
    for b in man.bones:
        n = {"body": "waist", "chest": "breastb"}.get(b["name"], b["name"])
        par = {"body": "waist", "chest": "breastb", "": "chest"}.get(b.get("parent", ""), b.get("parent", ""))
        c = {"name": n, "parent": par, "at": [b["at"][0], r(b["at"][1] + dy), r(b["at"][2] + dz)]}
        if b.get("mirror"):
            c["mirror"] = True
        k.bones.append(c)
    for q in man.paint:                                    # its markings go with it
        q = json.loads(json.dumps(q))
        if "parts" in q:
            q["parts"] = ["breast" if p == "torso" else p for p in q["parts"]]
        if q.get("space") != "part" and q.get("mode") != "fringe":
            if "y" in q:
                q["y"] = [r(q["y"][0] + dy) if q["y"][0] > 0 else 0, r(q["y"][1] + dy) if q["y"][1] < 99 else 199]
            if "z" in q:
                q["z"] = [r(q["z"][0] + dz) if q["z"][0] > -90 else -99, r(q["z"][1] + dz) if q["z"][1] < 99 else 199]
            if "ball" in q:
                q["ball"]["at"] = [q["ball"]["at"][0], r(q["ball"]["at"][1] + dy), r(q["ball"]["at"][2] + dz)]
        k.paint.append(q)
    for m, v in man.mats.items():
        k.mats[{"eye": "eye"}.get(m, m)] = v
    k.finish.update({m: v for m, v in man.finish.items() if m != "all"})
    horse = {c: k.colors[c] for c in ("coat", "deep", "light", "points", "mane")}
    k.colors.update(man.colors)
    # the two halves share names for their shades: the horse's go by their own
    k.colors.update({"hdeep": horse["deep"], "hlight": horse["light"], "coat": horse["coat"], "points": horse["points"], "mane": horse["mane"]})
    for q in k.paint[:len(k.paint) - len(man.paint)]:
        q["color"] = {"deep": "hdeep", "light": "hlight"}.get(q.get("color"), q.get("color"))
    if "tail" in k.mats:
        k.mats["tail"] = {"kind": "hair", "color": "mane"}
    k.looks({"bay": {"parts": ["bow", "bowstring", "beard", "quiver", "arrow*", "baldric"]},
             "captain": {"parts": ["sabre_*", "crest*", "harness", "baldric"], "colors": {"coat": "#8f8d88", "hdeep": "#5f5d5a", "hlight": "#b8b5ac", "points": "#4a4846", "mane": "#d0cabc", "skin": "#9a6f50", "deep": "#6b4a34", "light": "#bd9270", "hair": "#6b3a1e", "hair_deep": "#40200f"}},
             "dun": {"parts": ["bow", "bowstring", "quiver", "arrow*", "harness"], "colors": {"coat": "#a88a5a", "hdeep": "#75603c", "hlight": "#c9b080", "points": "#3a2c1c", "mane": "#2c2118", "skin": "#7a5038", "deep": "#4f3222", "light": "#9c7054"}},
             "chief": {"parts": ["sabre_*", "wolfskin", "beard", "baldric"], "colors": {"coat": "#2c2523", "hdeep": "#181413", "hlight": "#463c38", "points": "#141010", "mane": "#141010", "hair": "#8a857a", "hair_deep": "#5a564e"}}})
    k.life = {"body": "body", "head": "head", "tail": ["tail0", "tail1", "tail2", "tail3"], "look": [["neck", .4, .35, 0], ["head", .45, .4, 0]],
              "points": {"head": {"bone": "head", "at": [0, r(hy + dy), r(hz + dz)]}, "weapon_r": {"bone": "hand_r", "at": [r(-gx), r(gy + dy), r(gz + dz)]}, "weapon_l": {"bone": "hand_l", "at": [r(gx), r(gy + dy), r(gz + dz)]}}}
    u = 1.4
    arms = both({"upper_arm_l": [-26, 0, 12], "lower_arm_l": [-52, 0, 0], "hand_l": [14, 0, 0], "upper_arm_r": [6, 0, -12], "lower_arm_r": [-44, 0, 0], "hand_r": [-10, 0, 0]})
    c = json.loads(json.dumps(d["clips"]))
    names = {b["name"] for b in k.bones} | {b["name"][:-2] + "_r" for b in k.bones if b.get("mirror")}

    def horse_clip(n, extra=None, cyc=None):
        q = c[n]
        q["pose"] = mix({b: v for b, v in q.get("pose", {}).items() if b in names}, arms, extra or {})
        q["osc"] = [o for o in q.get("osc", []) if "bones" in o or o["bone"] in names] + [{"bone": "waist", "ch": "rx", "amp": 1.6, "k": 2, "at": .2}, {"bone": "head", "ch": "ry", "amp": 6, "at": .3}, {"bone": "breastb", "ch": "ry", "amp": 3, "at": .1}, {"bone": "upper_arm_r", "ch": "rx", "amp": 5, "at": .1}]
        return q
    k.clips["stand"] = horse_clip("stand")
    k.clips["walk"] = horse_clip("walk")
    k.clips["run"] = horse_clip("gallop", {"waist": [14, 0, 0], "head": [-10, 0, 0]})
    rear_b, rear_f = {"body": [-30, 0, 0, 0, 3.4 * u, -3 * u]}, {"fore_l": [0, r(8 * u), r(2 * u), 40], "fore_r": [0, r(6.6 * u), r(3 * u), 40]}
    k.once("notice", [(0, arms), (.45, mix(arms, rear_b, {"waist": [16, 0, 0], "upper_arm_r": [-150, 0, 0], "head": [-8, 0, 0]}), rear_f), (.7, mix(arms, rear_b, {"waist": [16, 0, 0], "upper_arm_r": [-156, 0, 0], "head": [-8, 14, 0]}), rear_f), (1, arms)], 1.2)
    k.attack(1, {"waist": [-8, -24, 0], "breastb": [-6, -20, 0], "head": [6, 40, 0], "upper_arm_r": [-150, 0, -20], "lower_arm_r": [-70, 0, 0], "hand_r": [-20, 0, 0], "upper_arm_l": [-20, 0, 20], "lower_arm_l": [-50, 0, 0], "body": [-5, 0, 0, 0, 0, -2]}, {"fore_r": [0, 2.5, 1, 30]},
             {"waist": [18, 14, 0], "breastb": [12, 18, 0], "head": [-8, -24, 0], "upper_arm_r": [-60, 0, 10], "lower_arm_r": [-10, 0, 0], "hand_r": [30, 0, 0], "upper_arm_l": [16, 0, 16], "lower_arm_l": [-30, 0, 0], "body": [3, 0, 0, 0, -.6, 3]}, {"fore_r": [0, 0, 3.4]}, .6, .34)
    k.attack(2, {"waist": [0, -46, 0], "breastb": [-4, -20, 0], "head": [0, 62, 0], "upper_arm_l": [-88, 66, 0], "lower_arm_l": [-4, 0, 0], "hand_l": [84, 0, 0], "upper_arm_r": [-78, 58, -30], "lower_arm_r": [-128, 0, 0]}, None,
             {"waist": [0, -46, 0], "breastb": [-2, -22, 0], "head": [0, 62, 0], "upper_arm_l": [-88, 66, 0], "lower_arm_l": [-4, 0, 0], "hand_l": [84, 0, 0], "upper_arm_r": [-60, 10, -60], "lower_arm_r": [-90, 0, 0]}, None, .9, .3)
    k.once("hurt", [(0, arms), (.35, mix(arms, {"waist": [-16, 10, 8], "head": [-14, -10, 0], "body": [0, 0, 6, 0, -1.2, -1.6], "upper_arm_l": [-20, 0, 26]})), (1, arms)], .34)
    lim = mix(arms, {"body": [0, 0, 86, 3, -15.4, 0], "waist": [0, 0, 8], "head": [6, 0, 10], "upper_arm_*": [-30, 0, 0]})
    k.once("dead", [(0, arms), (.35, mix(arms, {"body": [6, 0, 30, 0, -7, 0], "waist": [-20, 0, 10]}), None, .5), (1, lim, {"fore_l": [0, 1.1, 2.2], "hind_l": [0, 1.5, -1.8]}, 1)], .9)
    down = mix({"body": [0, 0, 0, 0, -13.6, 0], "waist": [6, 0, 0], "head": [18, 8, 0], "upper_arm_*": [-30, 0, 8], "lower_arm_*": [-60, 0, 0]})
    k.loop("rest", down, [{"bone": "waist", "ch": "rx", "amp": 1.6}], 5.0, {"fore_l": [.6, 0, 5.4], "fore_r": [-.6, 0, 4.6], "hind_l": [1.4, 0, 3.0], "hind_r": [-1.4, 0, 3.6]})
    k.loop("feed", mix(arms, {"waist": [10, 0, 0], "head": [16, 0, 0], "upper_arm_r": [-50, 0, 10], "lower_arm_r": [-90, 0, 0], "hand_r": [90, 0, 0]}), [{"bone": "lower_arm_r", "ch": "rx", "amp": 9, "k": 2}, {"bone": "head", "ch": "rx", "amp": 5, "k": 2}], 3.0)
    k.unsettled = True
    k.look = {"rim": .35}
    return k


# ------------------------------------------------------------------ swarms: one body to the rules, many to the eye

def swarm(sid, doc, colors, coats, n, size, bird):
    k = Kit(sid, doc, .3, size)
    k.colors.update(colors)
    for m, kd in (("fur", "coat"), ("skin", "leather"), ("beak", "matte")):
        k.mat(m, kd)
    glow(k, "eye")
    k.u, k.geo = 1.0, {}
    U = 22.0
    rng = random.Random(len(sid) * 7 + n)
    k.bone("body", [0, U, 0])
    k.bone("head", [0, U, 0], "body")
    k.bone("orbit0", [0, U, 0], "body")
    k.bone("orbit1", [0, U, 0], "body")
    flap = []
    for i in range(n):
        a = math.tau * i / n * 2
        rr = lerp(3.0, 9.5, (i % 5) / 4)
        x, y, z = math.sin(a) * rr, U + rng.uniform(-7, 8), math.cos(a) * rr
        h = math.degrees(a) + (90 if i % 2 == 0 else -90)          # each flies the way its ring turns
        s = rng.uniform(.8, 1.2)
        c, q = math.cos(math.radians(h)), math.sin(math.radians(h))
        P = lambda f, side, up: [x + q * f * s + c * side * s, y + up * s, z + c * f * s - q * side * s]      # noqa: E731
        b = "f%d" % i
        k.bone(b, [x, y, z], "orbit%d" % (i % 2))
        k.tube(b + "body", "fur", b, [P(-1.6, 0, 0) + [.12, .12], P(-.6, 0, .05) + [.55 * s, .5 * s], P(.7, 0, .1) + [.6 * s, .55 * s], P(1.5, 0, .3) + [.42 * s, .42 * s], P(2.0, 0, .3) + [.12, .12]], mirror=False)
        if bird:
            k.tube(b + "beak", "beak", b, [P(1.8, 0, .3) + [.16, .16], P(2.7, 0, .15) + [.03, .03]], mirror=False)
            k.tube(b + "tail", "fur", b, [P(-1.2, 0, 0) + [.3, .07], P(-3.0, 0, -.05) + [.6, .06]], mirror=False)
        else:
            for m in (1, -1):
                k.tube(b + "ear%d" % (m > 0), "skin", b, [P(1.3, .28 * m, .6) + [.2, .06], P(1.3, .42 * m, 1.3) + [.03, .03]], mirror=False)
        for m in (1, -1):
            w = "%sw%d" % (b, m > 0)
            k.bone(w, P(.2, .4 * m, .2), b)
            L = 3.6 if bird else 3.9
            k.tube(w, "fur" if bird else "skin", w, [P(.1, .4 * m, .2) + [.8 * s, .07], P(.1, L * .5 * m, .5) + [1.0 * s, .05], P(-.5, L * m, .3) + [.5 * s, .04], P(-1.1, L * 1.25 * m, .1) + [.06, .03]], up=[0, 1, 0], two_sided=True, mirror=False)
            # a wing beats about the line it flies along
            for ch, share in (("rx", q), ("rz", c)):
                if abs(share) > .15:
                    flap.append({"bone": w, "ch": ch, "amp": r(44 * share * m * (1 if ch == "rz" else -1), 1), "k": 4 if bird else 6, "at": r(i * .17, 2)})
        k.block(b + "eye", "eye", b, P(1.55, 0, .5), (.44 * s, .1, .1), rot=[0, h, 0], mirror=False)
        flap.append({"bone": b, "ch": "y", "amp": r(rng.uniform(.8, 2.0), 2), "k": 1 + i % 2, "at": r(i * .23, 2)})
    k.tint("deep", .6, mats=["fur"], spots={"scale": .8, "min": .55, "seed": 5})
    k.coats = coats
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, U, 0]}}}
    plain_clips(k, H=0.01, extra=flap, dart=10, drop=0, spin_dead=0, lean=8, walk=2.4)
    for i, c in enumerate(("stand", "walk", "run", "feed", "rest")):
        k.clips[c]["cycle_s"] = {"stand": 3.0, "rest": 4.0}.get(c, 1.6)
    spin(k, "orbit0", 1)
    spin(k, "orbit1", -1)
    k.clips["rest"]["osc"] = flap
    down = {"f%d" % i: [r(rng.uniform(-60, 60)), r(rng.uniform(0, 360)), 170, 0, 0, 0] for i in range(n)}
    drop = {"f%d" % i: [0, 0, 0, 0, r(-next(b["at"][1] for b in k.bones if b["name"] == "f%d" % i) + .7), 0] for i in range(n)}
    k.once("dead", [(0, {}), (1, mix(down, drop), None, 1)], .9)
    k.sinks = True
    k.look = {"rim": .3}
    return k


@monster
def bat_swarm():
    return swarm("bat_swarm", "A bat swarm: a dozen bats that go as one, round and through each other, a black ribbon with teeth. Looks: brown, black, pale cave.", {"fur": "#33281f", "deep": "#1a1410", "skin": "#4a352b", "eye": "#ffb03a", "beak": "#1a1410"},
                 {"brown": {}, "black": {"colors": {"fur": "#1f1c1e", "deep": "#0f0d0e", "skin": "#2f2628"}}, "pale": {"colors": {"fur": "#8a7c70", "deep": "#5a4f46", "skin": "#a88a7c", "eye": "#ff5a4a"}}}, 12, 1.0, False)


@monster
def crow_murder():
    return swarm("crow_murder", "A murder of crows: ten of them wheeling low over something. Looks: black, hooded grey, ragged.", {"fur": "#16161b", "deep": "#08080b", "skin": "#16161b", "eye": "#c9c2b0", "beak": "#2a2826"},
                 {"black": {}, "hooded": {"colors": {"fur": "#4a4a4e", "deep": "#17171a"}}, "ragged": {"colors": {"fur": "#231f1f", "eye": "#d9402a"}}}, 10, 1.35, True)
