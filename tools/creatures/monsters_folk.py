"""People who have gone to the bad: bandits and highwaymen, deserters, grave robbers, raiders, pirates, smugglers,
wreckers, two cults, and a tyrant with his guard. One body and one wardrobe; a band's looks are coats of one mesh, and
each has a leader who can be picked out across a clearing."""
from monster_kit import *                                           # noqa: F401,F403
from monsters_dead import crown, helm, mailcoat, ragged, shield, sleeves
from odd_kit import fairface, tresses

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


CLOTH = ("shirt", "tunic", "coat", "cloak", "hose", "scarf", "robe", "sash", "trim")


def person(sid, doc, **colors):
    """A villager's height and joints, a weathered face, a shirt, hose and boots."""
    k = Kit(sid, doc, .22)
    biped(k, H=27.5, hip=.475, sh=3.45, shy=.77, fore=(.3, .8), chest=(2.6, 1.75), waist=(2.1, 1.5), hips=(2.3, 1.6), head=(1.52, 1.95, 1.72), arm=.325, thick=.80, splay=.5, hand=1.05, round=.46, toes=0,
          trunk="shirt", sleeve="shirt", trouser="hose", foot_mat="boot", foot=(.9, 2.2, .6), arm_r=(1.0, .80, .82, .62), leg_r=(1.28, .95, .95, .74))
    std_mats(k, **dict(dict(skin="#a87c5c", deep="#75523b", light="#c99e7c", inner="#a0563f", hair="#3a2a1e", hair_deep="#1f150e", eye="#5a452c", lips="#8f5546", shirt="#8c7f68", shirt_deep="#5f5646", tunic="#5a4632", tunic_deep="#35281b", coat="#3f3a34", coat_deep="#231f1b", cloak="#4a4436",
                            cloak_deep="#2a261d", hose="#4b4438", hose_deep="#2c2720", boot="#3a2a1e", boot_deep="#1f150e", leather="#5f422b", leather_deep="#35231a", scarf="#7a2f28", scarf_deep="#4a1a17", robe="#2c2830", robe_deep="#151318", sash="#8a6c30", sash_deep="#54401a", trim="#a8843a", fur="#6b5a48", fur_deep="#3f3429",
                            iron="#83837f", rust="#6a4329", mail="#54575c", mail_deep="#222326", ring="#8b9097", gold="#b08d3e", wood="#5a4430", wrap="#2c221a", bone="#c4b894", bone_deep="#857a5f", glow="#ffc460", feather="#c9c0aa", plate="#5f6268", plate_deep="#34363a", void="#0f0c0b"), **colors))
    for m in CLOTH + ("wood", "bone", "void", "feather"):
        k.mat(m, "matte")
    for m, kd in (("boot", "leather"), ("leather", "leather"), ("fur", "hair"), ("hair", "hair"), ("iron", "metal"), ("mail", "metal"), ("gold", "metal"), ("plate", "metal"), ("wrap", "leather")):
        k.mat(m, kd)
    k.mat("glow", "glow", grain=.1, top=0, under=0, edge=0)
    k.finish["hair"] = k.finish["fur"] = {"grain": .22, "streak": 4, "top": .07, "under": .18, "edge": 0}
    fairface(k, stern=1.5)
    g = k.geo
    k.slices("neck_base", "skin", "chest", [(g["neck_y"] + .3, 0, g["fs"], 1.05, 1.0), (g["sy"] + .2, 0, g["fs"], 1.3, 1.15)], c=.4)
    hw, hy, hz, hh = g["hw"], g["hy"], g["hz"], g["hh"]
    k.tube("ear_l", "skin", "head", [[hw * .93, hy + .35, hz - .1, .16, .22], [hw * 1.08, hy + .05, hz - .22, .15, .32], [hw * .98, hy - .45, hz - .1, .13, .16]], up=[0, 0, 1])
    k.bone("sway", [0, g["hip"], 0], "body")
    kn = g["knee"]
    k.slices("bootleg_l", "boot", "leg_l1", [(kn - .6, g["hx"] * 1.11, .05, 1.12, 1.2), (kn - 1.4, g["hx"] * 1.11, 0, 1.02, 1.1), (1.0, g["hx"] * 1.12, -.1, .86, 1.0)], c=.35)
    for m in ("shirt", "tunic", "coat", "cloak", "hose", "scarf", "robe", "sash", "leather", "boot"):
        k.tint(m + "_deep", .5, mats=[m], spots={"scale": 1.3, "min": .56, "seed": 5, "stretch": [1, .4, 1]})
    k.tint("stubble", .3, ["skull"], y=[0, r(hy - hh * .38)], z=[r(hz + .2), 99], spots={"scale": .5, "min": .4, "seed": 6})
    k.colors["stubble"] = "#4a3a30"
    return k


# ---- the wardrobe: each call adds a piece and gives back the names to list in a look

def shorthair(k, name="crop"):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, "hair", "head", [(hy + hh * 1.07, 0, hz - .25, hw * .66, hd * .66), (hy + hh * .66, 0, hz - .12, hw * 1.07, hd * 1.02), (hy + hh * .1, 0, hz - .4, hw * 1.09, hd * .84), (hy - hh * .4, 0, hz - .85, hw * .95, hd * .5)], c=.5, two_sided=True)
    k.cut(name, z=[hz + hd * .30, 99], y=[0, hy + hh * .62])
    k.tint("hair_deep", .6, [name], spots={"scale": .5, "min": .5, "seed": 3, "stretch": [1, .3, 1]})
    return [name]


def beard(k, n=2.4, name="beard"):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    by = hy - hh * .30
    k.slices(name, "hair", "head", [(by, 0, hz + .15, hw * 1.03, hd * .84), (hy - hh * .8, 0, hz + .35, hw * .92, hd * .82), (hy - hh * .9 - n * .5, 0, hz + .55, hw * .66, hd * .6), (hy - hh * .9 - n, 0, hz + .6, hw * .3, hd * .3)], c=.45, two_sided=True)
    k.cut(name, z=[hz + hd * .5, 99], ax=[0, hw * .34], y=[hy - hh * .60, 99])
    k.cut(name, z=[hz + hd * .3, 99], ax=[0, hw * .62], y=[hy - hh * .42, 99])
    k.tint("hair_deep", .6, [name], spots={"scale": .5, "min": .5, "seed": 4, "stretch": [1, .3, 1]})
    return [name]


def tunic(k, name="tunic", mat="tunic", y1=None, sleeve=.55, w=1.0, split=False, hem=.12):
    g = k.geo
    y1 = y1 if y1 is not None else g["hip"] - 4.4
    k.slices(name, mat, "chest", [(g["sy"] + .75, 0, g["fs"], 2.4, 1.6, {"bone": "chest"}), (g["sy"] - .6, 0, g["fs"], 3.35 * w, 2.15 * w, {"bone": "chest"}), (g["chest_y"], 0, .2, 2.95 * w, 2.1 * w, {"bone": "chest"}), (g["waist_y"], 0, .1, 2.5 * w, 1.85 * w, {"bone": "spine"}),
                                  (g["hip"], 0, 0, 2.75 * w, 2.05 * w, {"bone": "body"}), (y1, 0, 0, 3.1 * w, 2.5 * w, {"bone": "sway"})], c=.85, two_sided=True, caps=[False, False])
    if hem:
        k.fringe(name, lerp(y1, g["hip"], hem), y1 - .01)
    if sleeve:
        sleeves(k, name + "_sleeve_l", mat, sleeve, 0)
    if split:
        k.cut(name, z=[.6, 99], ax=[0, .5], y=[0, g["waist_y"] - .5])
    k.tint(mat + "_deep", .7, [name], y=[0, y1 + .5])
    return [name] + ([name + "_sleeve_*"] if sleeve else [])


def belt(k, name="belt", mat="leather", y=None, buckle="iron"):
    g = k.geo
    y = y or g["hip"] + 1.5
    k.slices(name, mat, "body", [(y + .45, 0, .05, 2.72, 2.02), (y - .45, 0, .05, 2.8, 2.1)], c=.8)
    k.block(name + "_buckle", buckle, "body", [0, y, 2.18], (.45, .42, .12))
    k.block(name + "_pouch", mat, "body", [2.0, y - 1.0, 1.35], (.62, .8, .4), rot=[0, 34, 0], c=.15)
    return [name, name + "_*"]


def baldric(k, name="baldric", mat="leather"):
    g = k.geo
    k.tube(name, mat, "chest", [[2.5, g["sy"] + .55, .1, .45, .1], [1.2, g["sy"] - 1.4, 2.35, .45, .1], [-1.2, g["waist_y"] + .8, 2.2, .45, .1], [-2.5, g["waist_y"] - .6, .5, .45, .1]], two_sided=True, up=[0, 0, 1])
    k.tube(name + "_back", mat, "chest", [[2.5, g["sy"] + .55, .1, .45, .1], [1.0, g["sy"] - 1.4, -1.95, .45, .1], [-1.4, g["waist_y"] + .6, -1.95, .45, .1], [-2.5, g["waist_y"] - .6, .3, .45, .1]], two_sided=True, up=[0, 0, 1])
    return [name, name + "_back"]


def hood(k, name="hood", mat="cloak", cape=5.0, point=True):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, mat, "head", [(hy + hh * (1.42 if point else 1.2), 0, hz - hd * .6, hw * .4, hd * .4), (hy + hh * .92, 0, hz - hd * .12, hw * 1.02, hd * 1.0), (hy + hh * .3, 0, hz - .05, hw * 1.24, hd * 1.18), (hy - hh * .55, 0, hz - .15, hw * 1.26, hd * 1.12), (hy - hh * 1.05, 0, hz - .3, hw * 1.2, hd * 1.05)], c=.6, two_sided=True, caps=[True, False])
    k.cut(name, z=[hz + hd * .34, 99], y=[hy - hh * .80, hy + hh * .70], ax=[0, hw * 1.02])
    k.slices(name + "_cape", mat, "chest", [(g["neck_y"] + 1.0, 0, g["fs"] + .1, 1.7, 1.6), (g["sy"] + .5, 0, g["fs"], 3.6, 2.2), (g["sy"] - cape, 0, g["fs"] * .6, 4.1, 2.8)], c=.9, two_sided=True, caps=[False, False])
    k.fringe(name + "_cape", g["sy"] - cape * .75, g["sy"] - cape - .1)
    return [name, name + "_cape"]


def cloak(k, name="cloak", mat="cloak", y1=2.2, collar=None, w=1.0):
    g = k.geo
    b = name + "bone"
    k.bone(b, [0, g["sy"] + .4, g["fs"] - 1.6], "chest")
    k.tube(name, mat, b, [[0, g["sy"] + 1.0, g["fs"] - 1.5, 3.1 * w, .1], [0, g["sy"] - 4, g["fs"] - 2.6, 3.8 * w, .1], [0, g["hip"] - 2, -2.9, 4.1 * w, .1], [0, y1, -3.4, 4.4 * w, .1]], two_sided=True, up=[0, 0, 1])
    k.cut(name, y=[0, y1 + 1.6], spots={"scale": .7, "min": .5, "seed": 9, "stretch": [1, .3, 1]})
    if collar:
        k.tube(name + "_collar", collar, "chest", [[3.2, g["sy"] + .6, .9, .75, .7], [2.2, g["sy"] + 1.3, -1.1, .9, .85], [0, g["sy"] + 1.5, -1.7, .95, .9], [-2.2, g["sy"] + 1.3, -1.1, .9, .85], [-3.2, g["sy"] + .6, .9, .75, .7]])
        k.tint(collar + "_deep", .6, [name + "_collar"], spots={"scale": .8, "min": .5, "seed": 2}) if collar + "_deep" in k.colors else None
    k.block(name + "_clasp", "gold", "chest", [0, g["sy"] + .4, g["fs"] + 1.85], (.5, .4, .15), c=.15)
    return [name, name + "_*"]


def mask(k, name="mask", mat="scarf"):
    """A kerchief tied over nose and mouth."""
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, mat, "head", [(hy - hh * .02, 0, hz + .05, hw * 1.06, hd * 1.12), (hy - hh * .5, 0, hz + .12, hw * 1.02, hd * 1.12), (hy - hh * 1.35, 0, hz + .35, hw * .5, hd * .8)], c=.5, two_sided=True, caps=[False, False])
    return [name]


def hat(k, name="hat", mat="coat", brim=1.95, high=1.7, feather=None, band="scarf"):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    y = hy + hh * .52
    k.slices(name, mat, "head", [(hy + hh * high, 0, hz - .3, hw * .72, hd * .72), (hy + hh * (high - .12), 0, hz - .3, hw * .92, hd * .92), (y + .5, 0, hz - .1, hw * 1.12, hd * 1.10), (y + .3, 0, hz - .1, hw * brim, hd * brim), (y, 0, hz - .1, hw * brim * 1.03, hd * brim * 1.03)], c=.9)
    k.slices(name + "_band", band, "head", [(y + 1.0, 0, hz - .15, hw * 1.09, hd * 1.07), (y + .5, 0, hz - .1, hw * 1.15, hd * 1.13)], c=.8)
    out = [name, name + "_band"]
    if feather:
        k.tube(name + "_plume", feather, "head", [[hw * 1.05, y + .8, hz - .2, .3, .1], [hw * 1.7, y + 3.0, hz - 1.6, .7, .1], [hw * 1.5, y + 4.4, hz - 4.2, .6, .1], [hw * 1.1, y + 3.6, hz - 6.2, .08, .05]], two_sided=True)
        out.append(name + "_plume")
    return out


def headscarf(k, name="headscarf", mat="scarf", veil=False):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, mat, "head", [(hy + hh * 1.16, 0, hz - .2, hw * .7, hd * .7), (hy + hh * .78, 0, hz - .08, hw * 1.12, hd * 1.1), (hy + hh * .40, 0, hz - .02, hw * 1.16, hd * 1.14)], c=.6, two_sided=True, caps=[True, False])
    k.tube(name + "_tail", mat, "head", [[-.3, hy + hh * .45, hz - hd * 1.05, .55, .2], [-.6, hy - hh * .4, hz - hd * 1.5, .6, .12], [-.4, hy - hh * 1.4, hz - hd * 1.6, .35, .06]], two_sided=True)
    out = [name, name + "_tail"]
    if veil:                                              # wound: a turban's rolls, and the end across the face
        for i in range(3):
            y = hy + hh * (.48 + .28 * i)
            k.slices(name + "_roll%d" % i, mat, "head", [(y + .42, .2 * (i - 1), hz - .1, hw * (1.24 - .12 * i), hd * (1.22 - .12 * i)), (y - .2, .2 * (i - 1), hz - .1, hw * (1.32 - .12 * i), hd * (1.3 - .12 * i))], c=.7)
        out.append(name + "_roll*")
        out += mask(k, name + "_veil", mat)
        k.slices(name + "_drape", mat, "chest", [(g["neck_y"] + 1.1, 0, g["fs"] + .1, 1.6, 1.55), (g["sy"] - .4, 0, g["fs"], 3.0, 2.2)], c=.8, two_sided=True, caps=[False, False])
        out.append(name + "_drape")
    return out


def coif(k, name="coif"):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, "mail", "head", [(hy + hh * 1.1, 0, hz - .2, hw * .72, hd * .72), (hy + hh * .6, 0, hz - .05, hw * 1.12, hd * 1.08), (hy - hh * .5, 0, hz - .1, hw * 1.16, hd * 1.06), (hy - hh * 1.3, 0, hz - .3, hw * 1.35, hd * 1.15)], c=.6, two_sided=True, caps=[True, False])
    k.cut(name, z=[hz + hd * .35, 99], y=[hy - hh * .78, hy + hh * .52], ax=[0, hw * .9])
    k.tint("mail_deep", .85, [name], spots={"scale": 2, "max": .25, "min": -1, "kind": "weave"})
    k.tint("ring", .5, [name], spots={"scale": 2, "min": .75, "kind": "weave"})
    return [name]


def kettle(k, name="kettle", mat="iron"):
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name, mat, "head", [(hy + hh * 1.25, 0, hz - .1, hw * .55, hd * .55), (hy + hh * .9, 0, hz - .08, hw * 1.05, hd * 1.02), (hy + hh * .56, 0, hz - .05, hw * 1.15, hd * 1.10), (hy + hh * .44, 0, hz - .05, hw * 1.8, hd * 1.7), (hy + hh * .36, 0, hz - .05, hw * 1.83, hd * 1.73)], c=.8, two_sided=True)
    k.tint("rust", .5, [name], spots={"scale": .8, "min": .6, "seed": 6})
    return [name]


def cuirass(k, name="cuirass", mat="plate"):
    """Breast and back, pauldrons, vambraces, greaves."""
    g = k.geo
    k.slices(name, mat, "chest", [(g["sy"] + .7, 0, g["fs"], 2.2, 1.6, {"bone": "chest"}), (g["sy"] - 1.0, 0, g["fs"], 3.35, 2.4, {"bone": "chest"}), (g["chest_y"] - .4, 0, .3, 3.1, 2.5, {"bone": "chest"}), (g["waist_y"], 0, .15, 2.55, 2.0, {"bone": "spine"})], c=1.0)
    for i in range(3):
        k.slices(name + "_fauld%d" % i, mat, "body", [(g["hip"] + 1.6 - i * 1.2, 0, 0, 2.8 + .14 * i, 2.15 + .14 * i), (g["hip"] + .2 - i * 1.2, 0, 0, 2.95 + .14 * i, 2.3 + .14 * i)], c=.8, two_sided=True)
    ax, ay, az = g["shoulder"]
    for i in range(3):
        k.block(name + "_paul%d_l" % i, mat, "upper_arm_l", [ax + .25, ay + .75 - i * .85, az], (1.35 - .08 * i, 1.45 - .08 * i, .55), dir=-90, rot=[0, 0, -12], c=.45, taper=1.12)
    k.slices(name + "_vamb_l", mat, "lower_arm_l", [(g["elbow"][1] - .5, g["elbow"][0], g["elbow"][2] + .05, .86, .9), (g["wrist"][1] + .5, g["wrist"][0], g["wrist"][2] - .05, .74, .82)], c=.25)
    k.slices(name + "_greave_l", mat, "leg_l1", [(g["knee"] + .4, g["hx"] * 1.1, .25, 1.12, 1.2), (g["knee"] - 1.0, g["hx"] * 1.11, .12, 1.16, 1.28), (1.3, g["hx"] * 1.12, -.02, .92, 1.05)], c=.4)
    k.tint(mat + "_deep", .5, [name + "*"], spots={"scale": 1.2, "min": .58, "seed": 6})
    return [name, name + "_*"]


def lantern(k, name="lantern", hand="hand_l"):
    """Hung from the left fist."""
    g = k.geo
    x, y, z = g["grip"]
    k.tube(name + "_ring", "iron", hand, [[x, y - .1, z, .1, .1], [x, y - 1.4, z, .1, .1]], mirror=False)
    k.slices(name + "_cage", "iron", hand, [(y - 1.3, x, z, .3, .3), (y - 1.8, x, z, .85, .85), (y - 2.0, x, z, .85, .85)], c=.25, mirror=False)
    k.slices(name + "_glass", "glow", hand, [(y - 2.0, x, z, .62, .62), (y - 3.6, x, z, .62, .62)], c=.2, mirror=False)
    k.slices(name + "_foot", "iron", hand, [(y - 3.5, x, z, .85, .85), (y - 3.9, x, z, .85, .85)], c=.25, mirror=False)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        k.tube(name + "_bar%d" % i, "iron", hand, [[x + math.cos(a) * .92, y - 1.9, z + math.sin(a) * .92, .09, .09], [x + math.cos(a) * .92, y - 3.7, z + math.sin(a) * .92, .09, .09]], mirror=False)
    return [name + "_*"]


def spade(k, name="spade"):
    x, y, z = grip_r(k)
    k.tube(name + "_haft", "wood", "hand_r", [[x, y, z - 8, .2, .2], [x, y, z + 7, .2, .2]])
    k.tube(name + "_tee", "wood", "hand_r", [[x - 1.0, y, z - 8, .2, .2], [x + 1.0, y, z - 8, .2, .2]])
    k.tube(name + "_blade", "iron", "hand_r", [[x, y, z + 6.6, .9, .12], [x, y, z + 7.2, 1.25, .1], [x, y, z + 10.0, 1.15, .08], [x, y, z + 11.0, .5, .04]], up=[0, 1, 0])
    return [name + "_*"]


def billhook(k, name="billhook", length=24.0):
    x, y, z = grip_r(k)
    k.tube(name + "_haft", "wood", "hand_r", [[x, y, z - length * .42, .18, .18], [x, y, z + length * .52, .17, .17]])
    e = z + length * .5
    k.tube(name + "_blade", "iron", "hand_r", [[x, y, e - .4, .14, .45], [x, y - .2, e + 1.4, .1, .75], [x, y - .1, e + 3.4, .08, .5], [x, y, e + 5.2, .03, .05]])
    k.tube(name + "_hook", "iron", "hand_r", [[x, y - .5, e + 1.2, .1, .3], [x, y - 1.7, e + 2.0, .09, .26], [x, y - 2.1, e + .8, .03, .05]])
    return [name + "_*"]


def finish(k, looks, attacks=("chop", "thrust"), style="man", hold=None, feed="gnaw", dead="back"):
    k.tint("deep", .35, ["skull", "palm_*", "finger*", "neck", "neck_base"], spots={"scale": .8, "min": .62, "seed": 5})
    k.tint("rust", .4, mats=["iron"], spots={"scale": .8, "min": .62, "seed": 6})
    k.tint("bone_deep", .6, mats=["bone"], spots={"scale": .7, "min": .54, "seed": 6})
    k.looks(looks)
    biped_clips(k, style, hold or {"upper_arm_*": [3, 0, 8], "lower_arm_l": [-26, 0, 0], "lower_arm_r": [-40, 0, 0], "hand_r": [-26, 0, 0]}, attacks, rest="sit", feed=feed, dead=dead, roar=0, look=12)
    # these are men: they shout with the arm that holds the iron
    ks = k.clips["notice"]["keys"]
    for q in ks[2:4]:
        q["pose"] = mix({b: v for b, v in q["pose"].items() if not b.endswith("arm_r")}, {"upper_arm_r": [-128, 0, -14], "lower_arm_r": [-34, 0, 0], "chest": [-6, -12, 0]})
    k.look = {"rim": .3}
    return k


# ------------------------------------------------------------------ the bands

@monster
def bandit():
    k = person("bandit", "Outlaws of road and moor: a hooded footpad with a cudgel, a bearded cutter in a jerkin with an axe, a poacher in a felt cap with a boar spear, a highwayman in a long coat, half-mask and wide hat with a good sword, and the robber baron they all pay, in a dead lord's mail, wolf collar and iron coronet.")
    crop, brd = shorthair(k), beard(k)
    tu, jerk = tunic(k), tunic(k, "jerkin", "leather", k.geo["hip"] - 2.4, 0, 1.06, True, 0)
    lc = tunic(k, "longcoat", "coat", 5.0, .92, 1.1, True, .04)
    bl, bd = belt(k), baldric(k)
    hd, mk, wh = hood(k), mask(k), hat(k, feather="feather")
    cp = headscarf(k, "cap", "tunic")
    mailcoat(k, "hauberk", 5.0)
    cl = cloak(k, "wolfcloak", "cloak", collar="fur")
    crown(k, "coronet", "iron", 6, 1.0)
    cd, ax, sp = club(k, "cudgel", length=8.5, r1=.72), axe(k, "axe", length=9.0), spear(k, "spear", length=25, head=3.0)
    sw = sword(k, "sword", length=12.5, width=.34)
    bs = sword(k, "bastard", length=15.5, width=.5, s=1.1)
    return finish(k, {"footpad": {"parts": tu + bl + hd + mk + cd}, "cutter": {"parts": tu + jerk + bl + crop + brd + ax, "colors": {"skin": "#b5876a", "hair": "#8a4a22", "hair_deep": "#54290f", "tunic": "#6b6a4a", "tunic_deep": "#43422c"}},
                      "poacher": {"parts": tu + bl + bd + cp + sp, "colors": {"tunic": "#4b5a34", "tunic_deep": "#2c371d", "skin": "#8a6248", "deep": "#5f4230", "light": "#ab8062"}},
                      "highwayman": {"parts": lc + bl + wh + mk + crop + sw, "colors": {"coat": "#2f3540", "coat_deep": "#181c23", "scarf": "#1f1c1c", "scarf_deep": "#0f0d0d", "hair": "#1f1814"}},
                      "baron": {"parts": ["hauberk", "hauberk_sleeve_*", "coronet*"] + cl + bl + crop + brd + bs, "colors": {"cloak": "#5c1f1f", "cloak_deep": "#321010", "hair": "#6b6259", "hair_deep": "#423c35", "skin": "#b08a70", "hose": "#2c2826"}}})


@monster
def deserters():
    k = person("deserters", "Soldiers who walked away from a lost war, still in half of what they were given: a pikeman in a kettle hat, a swordsman in a mail coif with his lord's badge torn off, an axeman gone to beard and rags, and the captain who kept his breastplate and his plume.", tunic="#5a5f6b", tunic_deep="#363a44", hose="#55483a")
    crop, brd = shorthair(k), beard(k, 3.0)
    tu, gm = tunic(k), tunic(k, "gambeson", "shirt", k.geo["hip"] - 3.4, .9, 1.08, False, 0)
    bl, bd = belt(k), baldric(k)
    ke, cf = kettle(k), coif(k)
    cu = cuirass(k)
    helm(k, "burgonet", "spike", "plate")
    k.tube("burgonet_plume", "scarf", "head", [[0, k.geo["hy"] + 3.0, k.geo["hz"] - .4, .3, .5], [0, k.geo["hy"] + 5.2, k.geo["hz"] - 2.2, .45, .9], [0, k.geo["hy"] + 4.0, k.geo["hz"] - 5.6, .35, .8], [0, k.geo["hy"] + 1.4, k.geo["hz"] - 7.0, .06, .1]], up=[0, 0, 1])
    pk, ax, sw = spear(k, "pike", length=36, back=.38, head=2.6), axe(k, "axe", length=9.5), sword(k, "sword", length=12)
    shield(k, "shield", 2.9)
    cl = cloak(k, "blanket", "cloak", 6.0)
    for i in range(6):                                    # the gambeson's quilting
        k.tint("shirt_deep", .7, ["gambeson"], ax=[r(.35 + i * .62), r(.5 + i * .62)])
    k.tint("shirt", .8, ["tunic"], ball={"at": [0, r(k.geo["chest_y"] + .6), 2.4], "r": [1.3, 1.5, 1.2]}, spots={"scale": .6, "min": .4, "seed": 3})
    return finish(k, {"pikeman": {"parts": gm + tu[:1] + bl + ke + pk + crop}, "swordsman": {"parts": tu + bl + cf + sw + ["shield*"], "colors": {"skin": "#8f6448", "deep": "#613f2b", "light": "#b08467"}},
                      "axeman": {"parts": gm + bl + bd + crop + brd + cl + ax, "colors": {"shirt": "#7a6a52", "hair": "#a08a5a", "hair_deep": "#6b5a36"}},
                      "captain": {"parts": tu + cu + ["burgonet*"] + sw + bl + brd, "colors": {"scarf": "#a8322a", "scarf_deep": "#6b1c18", "tunic": "#7a2a24", "tunic_deep": "#481613", "hair": "#4a4440"}}})


@monster
def grave_robbers():
    k = person("grave_robbers", "Diggers of barrows: a mole of a man with a spade, a boy with a lantern and a knife, a woman with a crowbar and a sack, and the doctor who pays them, in a long black coat, wide hat and beaked mask.", tunic="#4a4034", tunic_deep="#2a241c", hose="#3a342c", shirt="#7a705e", cloak="#3b3a34", cloak_deep="#201f1b")
    crop, brd = shorthair(k), beard(k, 1.4)
    tresses(k, k.geo["hy"] - 5.5, name="locks", front=False)
    tu, bl = tunic(k), belt(k)
    ap = ragged(k, "apron", "leather", y0=k.geo["chest_y"] + 1.2, y1=k.geo["hip"] - 6.5, w=1.1, hem=.1) or ["apron"]
    k.cut("apron", z=[-99, .6])
    hd, cp = hood(k), headscarf(k, "cap", "cloak")
    lc, wh = tunic(k, "longcoat", "coat", 3.6, .95, 1.1, True, .03), hat(k, "widehat", "coat", 2.1, 1.5)
    g = k.geo
    hy, hz, hw, hh, hd2 = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("beakmask", "leather", "head", [(hy + hh * .55, 0, hz + .1, hw * 1.05, hd2 * 1.06), (hy - hh * .2, 0, hz + .12, hw * 1.05, hd2 * 1.08), (hy - hh * .95, 0, hz + .2, hw * .7, hd2 * .9)], c=.55)
    k.tube("beak", "leather", "head", [[0, hy - .1, hz + hd2 * .9, .75, .85], [0, hy - .7, hz + hd2 * 1.9, .5, .55], [0, hy - 2.0, hz + hd2 * 2.9, .1, .12]])
    k.block("goggle_l", "glow", "head", [hw * .42, hy + .15, hz + hd2 * 1.14], (.38, .38, .1), c=.14)
    k.block("sack", "shirt", "chest", [-.4, g["sy"] - 1.8, -3.2], (2.0, 2.6, 1.3), c=.7, rot=[0, 0, 8])
    k.tube("sackrope", "wrap", "chest", [[1.8, g["sy"] + .8, -1.4, .2, .1], [2.3, g["sy"] + .3, .8, .2, .1], [1.6, g["sy"] - 1.6, 2.3, .2, .1]], two_sided=True)
    sd, kn = spade(k), sword(k, "knife", length=6.0, width=.3, s=.9)
    lan = lantern(k)
    cb = club(k, "crowbar", length=11.0, r0=.2, r1=.24, mat="iron")
    k.colors["glow"] = "#e8d27a"
    return finish(k, {"digger": {"parts": tu + bl + ap + cp + crop + brd + sd}, "boy": {"parts": tu + bl + hd + lan + kn, "colors": {"tunic": "#5f5240", "tunic_deep": "#3b3326", "skin": "#bd9476"}},
                      "prybar": {"parts": tu + bl + ["sack", "sackrope", "locks*"] + cb, "colors": {"hair": "#5a2f1c", "hair_deep": "#331709", "tunic": "#4f4a5a", "tunic_deep": "#2e2b36"}},
                      "leader": {"parts": lc + bl + wh + ["beakmask", "beak", "goggle_*"] + lan + kn, "colors": {"coat": "#1f1d20", "coat_deep": "#0f0e10", "leather": "#2f2824", "leather_deep": "#191411"}}}, feed="work")


@monster
def raiders():
    k = person("raiders", "Desert raiders who hold the wells: veiled to the eyes, sun-dark, in sand and indigo; a scimitar, a long lance, a pair of bare tattooed arms and an axe, and a chief in a gold-edged turban with a peacock cloak.", skin="#7f5638", deep="#54361f", light="#a37a55", shirt="#c4ac82", shirt_deep="#8f7a55", tunic="#b08a55", tunic_deep="#7a5c34", scarf="#33466b", scarf_deep="#1c2942", hose="#a8936c", hose_deep="#75643f", cloak="#8a6a45", cloak_deep="#594328", sash="#8a3a2a", sash_deep="#541f17", hair="#17110d", hair_deep="#0b0806")
    crop, brd = shorthair(k), beard(k, 1.8)
    ro = tunic(k, "thobe", "tunic", 5.6, .92, 1.08, True, .06)
    ve, bl = tunic(k, "vest", "leather", k.geo["hip"] - 1.0, 0, 1.08, True, 0), belt(k, "sashbelt", "sash", buckle="gold")
    tb = headscarf(k, "turban", "scarf", veil=True)
    sc = headscarf(k, "wrapcap", "scarf")
    cl = cloak(k, "burnous", "cloak", 3.0)
    g = k.geo
    k.block("turbanjewel", "gold", "head", [0, g["hy"] + g["hh"] * .95, g["hz"] + g["hd"] * 1.2], (.4, .5, .15), rot=[0, 0, 45])
    k.tube("turbanplume", "feather", "head", [[0, g["hy"] + 2.2, g["hz"] + 1.9, .2, .12], [0, g["hy"] + 4.8, g["hz"] + 1.4, .55, .1], [0, g["hy"] + 6.6, g["hz"] - .4, .06, .05]])
    sm, la, ax = sword(k, "scimitar", length=12.5, width=.46, curve=1.3), spear(k, "lance", length=32, back=.4, head=2.6), axe(k, "axe", length=9.0)
    k.tint("ink", .9, ["arm_*"], spots={"scale": 1.1, "min": .56, "seed": 14, "stretch": [.4, 1, .4]}, y=[r(g["wrist"][1] + 1), r(g["sy"] - 1)])
    k.colors["ink"] = "#c4ac82"
    k.tint("gold", .9, ["burnous"], y=[0, 4.2])
    bare = {"color": "skin", "a": 1, "parts": ["arm_*", "torso"]}
    return finish(k, {"veiled": {"parts": ro + bl + tb + sm}, "lancer": {"parts": ro + bl + tb + cl + la, "colors": {"scarf": "#8a3a2a", "scarf_deep": "#561f16", "tunic": "#cdb88f", "tunic_deep": "#96825a"}},
                      "bareheaded": {"parts": ve + bl + sc + brd + ax, "paint": [bare, {"color": "ink2", "a": .85, "parts": ["arm_*"], "spots": {"scale": 1.0, "min": .52, "seed": 14, "stretch": [.4, 1, .4]}}], "colors": {"ink2": "#2a3a44"}},
                      "chief": {"parts": ro + bl + tb + cl + sm + ["turbanjewel", "turbanplume"], "colors": {"scarf": "#d0c49a", "scarf_deep": "#9a8c60", "cloak": "#1f5a5c", "cloak_deep": "#103335", "tunic": "#e0d3b0", "tunic_deep": "#aa9a70", "feather": "#3f8a7a"}}}, attacks=("sweep", "chop"))


@monster
def pirates():
    k = person("pirates", "Pirates: a barefoot rigger in a headscarf with a cutlass, a tarred gunner's mate with a boarding axe, a net-shirted harpooner, and the captain in a salt-stained red coat and a hat with more feather than bird.", shirt="#cbbf9f", shirt_deep="#948766", hose="#4a5a6b", hose_deep="#2c3844", sash="#a8322a", sash_deep="#6b1a17", tunic="#33424f", tunic_deep="#1c2730", coat="#7a1f20", coat_deep="#430f10")
    crop, brd = shorthair(k), beard(k, 3.2)
    tresses(k, k.geo["hy"] - 5.0, name="queue", front=False, w=.7)
    ve, bl = tunic(k, "vest", "tunic", k.geo["hip"] - .8, 0, 1.06, True, 0), belt(k, "sash", "sash", buckle="gold")
    bd, hs = baldric(k), headscarf(k)
    lc, wh = tunic(k, "greatcoat", "coat", 5.2, .92, 1.12, True, .04), hat(k, "cocked", "coat", 1.9, 1.35, "feather", "gold")
    g = k.geo
    for i in range(5):
        k.block("button%d_l" % i, "gold", "chest" if i < 3 else "spine", [1.0, g["sy"] - 1.4 - 1.35 * i, 2.5 - .06 * i], (.2, .2, .1))
    k.slices("cuffs_l", "gold", "lower_arm_l", [(g["wrist"][1] + 1.6, g["wrist"][0], g["wrist"][2] - .1, 1.2, 1.3), (g["wrist"][1] + .5, g["wrist"][0], g["wrist"][2], 1.25, 1.36)], c=.35)
    k.block("earring", "gold", "head", [g["hw"] * 1.1, g["hy"] - .9, g["hz"] - .2], (.08, .3, .3), mirror=False)
    k.block("patch", "void", "head", [g["hw"] * .42, g["hy"] + .08, g["hz"] + g["hd"] * 1.0], (.5, .42, .08), c=.12, mirror=False)
    k.slices("patchstrap", "void", "head", [(g["hy"] + .75, 0, g["hz"] - .02, g["hw"] * 1.08, g["hd"] * 1.02), (g["hy"] + .55, 0, g["hz"] - .02, g["hw"] * 1.08, g["hd"] * 1.02)], c=.6)
    ct, ax, hp = sword(k, "cutlass", length=10.5, width=.48, curve=.9), axe(k, "axe", length=8.5), spear(k, "harpoon", length=26, head=3.4)
    k.tube("harpoon_barb", "iron", "hand_r", [[grip_r(k)[0], grip_r(k)[1], grip_r(k)[2] + 16.6, .1, .1], [grip_r(k)[0], grip_r(k)[1] - .9, grip_r(k)[2] + 15.4, .03, .03]])
    stripes = [{"color": "stripe", "a": .9, "parts": ["torso", "arm_*"], "y": [r(9 + i * 1.3), r(9.6 + i * 1.3)]} for i in range(11)]
    return finish(k, {"rigger": {"parts": bl + hs + ct + ["earring"], "paint": stripes, "colors": {"stripe": "#3a5470"}}, "mate": {"parts": ve + bl + bd + crop + brd + ax + ["patch", "patchstrap"], "colors": {"skin": "#6b452e", "deep": "#452a1a", "light": "#8f6547", "hair": "#17110d", "hair_deep": "#0b0806"}},
                      "harpooner": {"parts": ve + bl + ["queue*", "harpoon_*"], "colors": {"skin": "#9a6a48", "hair": "#b08a4a", "hair_deep": "#755727", "tunic": "#5a4a34", "tunic_deep": "#352b1d"}},
                      "captain": {"parts": lc + bl + bd + wh + brd + ["button*", "cuffs_*", "earring", "queue*"] + ct, "colors": {"hair": "#1c1614", "hair_deep": "#0d0a09", "feather": "#e6dfca"}}}, attacks=("sweep", "chop"))


@monster
def smugglers():
    k = person("smugglers", "Smugglers, quiet people in a hurry: an oilskinned boatman with a boathook, a carrier with a keg on his back and a cosh, a look-out with a shuttered lantern and a knife, and the woman who keeps the book, in a good green cloak.", tunic="#4b4a40", tunic_deep="#2b2a24", cloak="#5f5a34", cloak_deep="#37341d", hose="#3f3d3a", scarf="#4a5a5f", scarf_deep="#2a3538")
    crop, brd = shorthair(k), beard(k, 1.6)
    tresses(k, k.geo["hy"] - 6.0, name="long")
    tu, bl = tunic(k), belt(k)
    hd, mk, cp = hood(k, cape=6.5), mask(k), headscarf(k, "cap", "tunic")
    cl = cloak(k, "goodcloak", "cloak")
    g = k.geo
    k.along("keg", "wood", "chest", [(-6.6, 0, g["sy"] - 2.4, 1.7, 1.7), (-4.4, 0, g["sy"] - 2.4, 2.2, 2.2), (-2.4, 0, g["sy"] - 2.4, 1.7, 1.7)], c=.8)
    for i, z in enumerate((-6.1, -4.9, -3.7, -2.8)):
        w = 2.2 - abs(z + 4.4) * .18
        k.along("keg_hoop%d" % i, "iron", "chest", [(z - .2, 0, g["sy"] - 2.4, w + .08, w + .08), (z + .2, 0, g["sy"] - 2.4, w + .08, w + .08)], c=.85)
    k.tube("keg_strap_l", "leather", "chest", [[1.3, g["sy"] - .6, -2.4, .3, .1], [1.6, g["sy"] + .9, -.4, .3, .1], [1.6, g["sy"] - .8, 2.2, .3, .1], [1.9, g["waist_y"] + 1, 1.4, .3, .1]], two_sided=True)
    k.block("ledger", "leather", "body", [-2.1, g["hip"] + .4, 1.2], (.9, 1.1, .35), rot=[0, -30, 0], c=.1)
    bh = spear(k, "boathook", length=25, head=1.4)
    x, y, z = grip_r(k)
    k.tube("boathook_barb", "iron", "hand_r", [[x, y, z + 14.2, .15, .15], [x, y - 1.2, z + 14.8, .13, .13], [x, y - 1.5, z + 13.6, .04, .04]])
    cs, kn, lan = club(k, "cosh", length=5.5, r0=.22, r1=.5, mat="leather"), sword(k, "knife", length=6.5, width=.3, s=.95), lantern(k)
    rp = sword(k, "smallsword", length=11.5, width=.26)
    return finish(k, {"boatman": {"parts": tu + bl + hd + bh + brd}, "carrier": {"parts": tu + bl + cp + mk + ["keg*"] + cs, "colors": {"skin": "#8a5f44", "tunic": "#5f4a3a", "tunic_deep": "#392b21"}},
                      "lookout": {"parts": tu + bl + hd + mk + lan + kn, "colors": {"cloak": "#33383c", "cloak_deep": "#1b1f22"}},
                      "leader": {"parts": tu + bl + cl + ["long*", "ledger"] + rp, "colors": {"cloak": "#1f4a36", "cloak_deep": "#0f2a1e", "hair": "#6b2f1a", "hair_deep": "#3d180b", "tunic": "#6b5a3a", "tunic_deep": "#40351f", "skin": "#bd9074"}}}, dead="front")


@monster
def wreckers():
    k = person("wreckers", "Wreckers: headland people who hang false lights. A ragged man with the lantern and a gaff, one with a boat-axe in a dead sailor's coat, a gaunt woman with a billhook, and the old one they call the Keeper, white-bearded, with the great light on his staff.", tunic="#4a4a4c", tunic_deep="#292a2c", cloak="#4f5552", cloak_deep="#2c3130", shirt="#8a8472", hose="#3d3b38", scarf="#5a5f55", scarf_deep="#343830", coat="#2f3b4b", coat_deep="#19212c")
    crop, brd = shorthair(k), beard(k, 5.0)
    tresses(k, k.geo["hy"] - 5.4, name="wet", w=1.1)
    rg, bl = ragged(k, "rags", "tunic", y1=k.geo["hip"] - 5.0, w=1.05, hem=.5) or ["rags"], belt(k, "ropebelt", "wrap")
    lc = tunic(k, "deadcoat", "coat", 5.4, .92, 1.1, True, .12)
    hd, cp = hood(k), headscarf(k, "cap", "scarf")
    cl = cloak(k, "sailcloak", "cloak", 3.0)
    gf, ax, bk = spear(k, "gaff", length=20, head=1.2), axe(k, "axe", length=9.5), billhook(k)
    lan = lantern(k)
    x, y, z = staff(k, "beacon", length=30, back=.5)
    k.slices("beacon_cage", "iron", "hand_r", [(y + 1.7, x, z + 1.2, 1.5, 1.5), (y + 1.4, x, z + 1.2, 1.5, 1.5)], c=.4)
    k.block("beacon_fire", "glow", "hand_r", [x, y, z + 1.6], (1.0, 1.0, 1.3), c=.4)
    for i in range(6):
        a = math.tau * i / 6
        k.tube("beacon_bar%d" % i, "iron", "hand_r", [[x + math.cos(a) * .5, y + math.sin(a) * .5, z - .4, .14, .14], [x + math.cos(a) * 1.5, y + math.sin(a) * 1.5, z + 1.2, .13, .13], [x + math.cos(a) * 1.4, y + math.sin(a) * 1.4, z + 3.4, .1, .1]])
    finish(k, {"gaffer": {"parts": ["rags"] + bl + hd + lan + gf}, "coatman": {"parts": lc + bl + crop + cp + ax, "colors": {"skin": "#8f6448"}}, "billwoman": {"parts": ["rags"] + bl + ["wet*"] + bk, "colors": {"hair": "#4a4a44", "hair_deep": "#2a2a26", "tunic": "#5f5348", "tunic_deep": "#392f27", "skin": "#b0917a"}},
                      "keeper": {"parts": ["rags"] + bl + cl + crop + brd + ["beacon_*"], "colors": {"hair": "#c9c4b6", "hair_deep": "#928d80", "cloak": "#6b6a5c", "cloak_deep": "#3f3e35", "glow": "#ffdc8a"}}})
    # the long gaff, the axe, the hook or the staff laid back over the right shoulder, and it falls slanting: a blow that can be parried
    # comes from above (the one language of all the foes)
    w = {"chest": [-8, -26, -6], "body": [-2, -10, 0, 0, -1.0, -1.0], "head": [4, 32, 0], "jaw": [10, 0, 0], "upper_arm_r": [-112, 24, -52], "lower_arm_r": [-58, 0, 0], "hand_r": [-34, 0, 0], "upper_arm_l": [-56, 0, 6], "lower_arm_l": [-34, 0, 0]}
    h = {"chest": [18, 14, 0], "spine": [5, 4, 0], "body": [6, 6, 0, 0, -1.5, 2.2], "head": [-14, -18, 0], "jaw": [18, 0, 0], "upper_arm_r": [-66, 0, -12], "lower_arm_r": [-12, 0, 0], "hand_r": [58, 0, 0], "upper_arm_l": [14, 0, 14], "lower_arm_l": [-30, 0, 0]}
    k.attack(2, w, {"leg_r": [0, 0, -1.8], "leg_l": [0, 0, 1.2]}, h, {"leg_r": [0, 0, 2.0], "leg_l": [0, 0, -.6]}, .5, .3)
    return k


def cultist(sid, doc, extra, looks, attacks=("cast", "chop"), **colors):
    k = person(sid, doc, **colors)
    g = k.geo
    ro = tunic(k, "robes", "robe", 1.0, .95, 1.1, False, .08)
    bl = belt(k, "cord", "sash", buckle="gold")
    hd = hood(k, "cowl", "robe", 4.0)
    parts = extra(k, g)
    k.tint("trim", .9, ["robes"], y=[1.6, 2.3])
    k.tint("trim", .85, ["cowl_cape"], y=[r(g["sy"] - 3.4), r(g["sy"] - 2.9)])
    return finish(k, looks(ro + bl, hd, parts), attacks=attacks, feed="still")


@monster
def serpent_cult():
    def extra(k, g):
        hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
        k.mat("scale", "metal")
        k.colors.update({"scale": "#5f7a42", "scale_deep": "#33451f"})
        k.slices("snakemask", "scale", "head", [(hy + hh * .95, 0, hz + .1, hw * .8, hd * .8), (hy + hh * .3, 0, hz + .15, hw * 1.12, hd * 1.1), (hy - hh * .3, 0, hz + .2, hw * 1.02, hd * 1.14), (hy - hh * .8, 0, hz + .5, hw * .62, hd * 1.05)], c=.55)
        k.along("snakemask_snout", "scale", "head", [(hz + hd * .9, 0, hy - hh * .28, hw * .72, hh * .3), (hz + hd * 1.7, 0, hy - hh * .4, hw * .5, hh * .2)], c=.2)
        k.block("snakemask_eye_l", "glow", "head", [hw * .46, hy + .12, hz + hd * 1.18], (.36, .17, .1), rot=[0, 0, 18])
        k.tube("snakemask_fang_l", "bone", "head", [[hw * .32, hy - hh * .5, hz + hd * 1.55, .14, .14], [hw * .32, hy - hh * .95, hz + hd * 1.5, .03, .03]])
        k.tint("scale_deep", .7, ["snakemask*"], spots={"scale": .6, "max": .28, "min": -1, "kind": "cells", "seed": 4})
        for i in range(7):                                # the hooded crown
            a = math.radians(-75 + 25 * i)
            k.tube("cobracrown%d" % i, "gold", "head", [[math.sin(a) * hw * .9, hy + hh * .5, hz - .7, .6, .14], [math.sin(a) * hw * 2.1, hy + hh * (1.0 + 1.1 * math.cos(a)), hz - 1.0, .8, .12], [math.sin(a) * hw * 2.3, hy + hh * (1.3 + 1.7 * math.cos(a)), hz - .8, .1, .06]], up=[0, 0, 1])
        k.tube("asp", "scale", "chest", [[3.0, g["sy"] + .9, -.6, .5, .45], [1.2, g["sy"] + 1.6, -1.7, .55, .5], [-1.4, g["sy"] + 1.6, -1.6, .55, .5], [-3.0, g["sy"] + .9, .2, .5, .45], [-2.4, g["sy"] - .8, 2.1, .45, .4], [-1.0, g["sy"] - 1.6, 3.0, .5, .32], [-.4, g["sy"] - 1.5, 3.8, .1, .08]])
        kr = sword(k, "kris", length=9.0, width=.4)
        sm = spear(k, "trident", length=25, head=2.4)
        x, y, z = grip_r(k)
        for s in (-1, 1):
            k.tube("trident_tine%d" % (s > 0), "iron", "hand_r", [[x, y, z + 14.0, .14, .14], [x + s * 1.2, y, z + 14.8, .13, .13], [x + s * 1.2, y, z + 17.4, .03, .03]])
        x, y, z = staff(k, "coilstaff", length=28, back=.5, mat="gold")
        k.tube("coilstaff_snake", "scale", "hand_r", [[x + .4, y, z - 6, .15, .15], [x - .4, y + .3, z - 4.4, .3, .3], [x + .4, y - .3, z - 2.6, .32, .32], [x - .4, y + .3, z - .8, .34, .34], [x, y + .8, z + 1.0, .36, .36], [x, y + .2, z + 2.6, .42, .34], [x, y - .9, z + 3.0, .1, .1]])
        return dict(mask=["snakemask*"], crown=["cobracrown*"], asp=["asp"], kris=kr, trident=sm, staff=["coilstaff_*"])
    return cultist("serpent_cult", "The serpent's own: green-robed, faces shut behind scaled masks. A knife-hand with a kris, a temple guard with a trident, one barefaced and wearing a living asp, and the speaker, crowned with a gilded hood and leaning on a staff that watches you.", extra,
                   lambda robe, hd, p: {"knife": {"parts": robe + hd + p["mask"] + p["kris"]}, "guard": {"parts": robe + p["mask"] + p["trident"], "colors": {"robe": "#6b5a2c", "robe_deep": "#403518"}},
                                        "asp": {"parts": robe + hd + p["asp"] + p["kris"], "colors": {"skin": "#7a5238", "deep": "#4f3220", "light": "#9c7250"}}, "leader": {"parts": robe + p["mask"] + p["crown"] + p["asp"] + p["staff"], "colors": {"robe": "#5a1f2c", "robe_deep": "#331019", "scale": "#a88a3a", "scale_deep": "#6b551f"}}},
                   robe="#2f4a34", robe_deep="#182a1c", sash="#8a7a34", glow="#f0e05a", trim="#a8923a")


@monster
def bone_cult():
    def extra(k, g):
        hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
        k.slices("skullmask", "bone", "head", [(hy + hh * .9, 0, hz + .2, hw * .8, hd * .78), (hy + hh * .4, 0, hz + .22, hw * 1.05, hd * 1.02), (hy - hh * .2, 0, hz + .22, hw * .96, hd * 1.02), (hy - hh * .62, 0, hz + .3, hw * .62, hd * .95)], c=.5)
        k.block("skullmask_eye_l", "void", "head", [hw * .43, hy + .1, hz + hd * 1.12], (.42, .36, .1), c=.12)
        k.block("skullmask_glint_l", "glow", "head", [hw * .43, hy + .1, hz + hd * 1.18], (.13, .13, .08))
        k.block("skullmask_nose", "void", "head", [0, hy - hh * .24, hz + hd * 1.13], (.2, .24, .08), rot=[0, 0, 45])
        for i in range(5):
            k.block("skullmask_tooth%d" % i, "bone", "head", [(i - 2) * .36, hy - hh * .68, hz + hd * 1.06], (.14, .24, .1))
        for i in range(9):
            t = i / 8
            k.tube("ribcollar%d" % i, "bone", "chest", [[-2.6 + 5.2 * t, g["sy"] + .1 - 1.2 * math.sin(math.pi * t), 1.3 + 1.0 * math.sin(math.pi * t), .2, .16], [-2.9 + 5.8 * t, g["sy"] - 1.3 - 1.8 * math.sin(math.pi * t), 1.7 + 1.0 * math.sin(math.pi * t), .05, .05]])
        k.tube("ribcollar_cord", "wrap", "chest", [[2.8, g["sy"] + .3, 1.2, .14, .14], [0, g["sy"] - 1.0, 2.45, .14, .14], [-2.8, g["sy"] + .3, 1.2, .14, .14]])
        for n, pts in (("stagcrown0_l", [[1.0, 1.5, -.3], [3.0, 4.0, -1.4], [4.4, 7.6, -.4]]), ("stagcrown1_l", [[2.6, 3.5, -1.2], [4.8, 4.4, .2], [5.6, 6.0, 1.2]]), ("stagcrown2_l", [[3.2, 4.6, -1.3], [3.0, 6.6, -2.4], [2.6, 8.4, -2.6]])):
            k.tube(n, "bone", "head", [[p[0], hy + p[1], hz + p[2], w, w] for p, w in zip(pts, (.34, .26, .05))])
        x, y, z = grip_r(k)
        k.tube("sickle_grip", "bone", "hand_r", [[x, y, z - 1.2, .26, .26], [x, y, z + 1.4, .22, .22]])
        k.tube("sickle_blade", "iron", "hand_r", [[x, y, z + 1.4, .1, .3], [x, y - .8, z + 3.4, .09, .48], [x, y - 3.0, z + 5.0, .08, .48], [x, y - 5.4, z + 4.4, .06, .34], [x, y - 6.6, z + 2.8, .02, .03]])
        sd = spade(k, "gravespade")
        x, y, z = staff(k, "skullstaff", length=30, back=.52)
        k.slices("skullstaff_skull", "bone", "hand_r", [(y + 1.0, x, z + 1.0, .6, .7), (y + .3, x, z + 1.2, 1.0, 1.1), (y - .6, x, z + 1.2, .9, 1.0), (y - 1.2, x, z + 1.4, .55, .6)], c=.3)
        k.block("skullstaff_eyes", "glow", "hand_r", [x, y + .1, z + 2.26], (.62, .22, .1))
        for i in range(3):
            k.tube("skullstaff_charm%d" % i, "bone", "hand_r", [[x + (i - 1) * .6, y - 1.0, z - .2, .08, .08], [x + (i - 1) * .7, y - 3.2 - .5 * i, z - .2, .2, .14]])
        return dict(mask=["skullmask*"], ribs=["ribcollar*"], stag=["stagcrown*"], sickle=["sickle_*"], spade=sd, staff=["skullstaff_*"])
    return cultist("bone_cult", "Servants of the lich, who empty graves by spade: a masked reaper with a sickle, a digger, a barefaced novice with paint for a mask, and the bone-speaker in a crown of antlers with a skull that listens on his staff.", extra,
                   lambda robe, hd, p: {"reaper": {"parts": robe + hd + p["mask"] + p["sickle"]}, "digger": {"parts": robe + hd + p["mask"] + p["ribs"] + p["spade"], "colors": {"robe": "#3f3a34", "robe_deep": "#221f1b"}},
                                        "novice": {"parts": robe + hd + p["sickle"], "paint": [{"color": "bone", "a": .9, "parts": ["skull", "nose", "lid_*"]}, {"color": "void", "a": .8, "parts": ["skull"], "y": [15, 30], "z": [2.0, 99], "ax": [.3, .95], "spots": {"scale": .9, "min": .52, "seed": 3}}], "colors": {"robe": "#4a4640", "robe_deep": "#292621"}},
                                        "leader": {"parts": robe + p["mask"] + p["stag"] + p["ribs"] + p["staff"], "colors": {"robe": "#1f1a26", "robe_deep": "#0f0c14", "trim": "#7a5aa0"}}},
                   robe="#26232a", robe_deep="#121015", sash="#8f8468", sash_deep="#5a523f", trim="#8f8468", glow="#a8f0c4")


@monster
def tyrant_guard():
    k = person("tyrant_guard", "A tyrant's household: black-armoured men with no faces, in his red. A halberdier, a swordsman behind a tall shield, a cloaked serjeant with a mace, and himself, a head taller for the iron crown welded to his helm, in a mantle that drags, with a sword it takes two hands to lift.", plate="#2f3136", plate_deep="#17181b", cloak="#6b1516", cloak_deep="#380a0b", tunic="#5c1314", tunic_deep="#320a0a", trim="#a07a2c", hose="#1f1d1e", hose_deep="#100f10", boot="#1c1818", scarf="#6b1516", scarf_deep="#380a0b", iron="#6f7278", mail="#3a3c41", mail_deep="#17181a", ring="#6b6f76")
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    mailcoat(k, "hauberk", 4.4)
    k.paint = [q for q in k.paint if q.get("color") != "rust"]
    tu = tunic(k, "surcoat", "tunic", 6.4, 0, 1.12, True, .02)
    cu, bl = cuirass(k), belt(k, buckle="gold")
    k.slices("greathelm", "plate", "head", [(hy + hh * 1.25, 0, hz, hw * .95, hd * .95), (hy + hh * 1.12, 0, hz, hw * 1.16, hd * 1.14), (hy + hh * .1, 0, hz + .05, hw * 1.2, hd * 1.2), (hy - hh * 1.1, 0, hz + .1, hw * 1.12, hd * 1.16)], c=.55)
    k.block("greathelm_slit", "void", "head", [0, hy + hh * .14, hz + hd * 1.24], (hw * .95, .16, .06))
    k.block("greathelm_ridge", "trim", "head", [0, hy + hh * .1, hz + hd * 1.27], (.2, hh * 1.0, .08))
    k.block("greathelm_ridge2", "trim", "head", [0, hy + hh * .42, hz + hd * 1.26], (hw * .9, .18, .07))
    k.block("greathelm_ember_l", "glow", "head", [hw * .42, hy + hh * .14, hz + hd * 1.26], (.22, .09, .05))
    crown(k, "ironcrown", "gold", 8, 2.6)
    for q in k.parts:                                     # it sits over the helm
        if q["name"].startswith("ironcrown"):
            for p in q.get("tube", []):
                p[0], p[1], p[2] = r(p[0] * 1.12), r(p[1] + hh * .55), r(hz + (p[2] - hz) * 1.12)
            for p in q.get("rings", []):
                p["s"], p["w"], p["h"] = r(p["s"] - hh * .55), r(p["w"] * 1.08), r(p["h"] * 1.08)
    cl = cloak(k, "mantle", "cloak", .8, collar="fur", w=1.12)
    hc = cloak(k, "halfcloak", "cloak", 9.0)
    k.block("tower_board", "plate", "lower_arm_l", [g["wrist"][0] + 1.2, g["wrist"][1] + 1.0, .6], (2.6, 5.2, .2), rot=[0, 90, 0], c=1.0, mirror=False)
    k.block("tower_rim", "trim", "lower_arm_l", [g["wrist"][0] + 1.14, g["wrist"][1] + 1.0, .6], (2.75, 5.35, .12), rot=[0, 90, 0], c=1.05, mirror=False)
    k.block("tower_fist", "gold", "lower_arm_l", [g["wrist"][0] + 1.5, g["wrist"][1] + 1.6, .6], (.9, 1.2, .14), rot=[0, 90, 0], c=.3, mirror=False)
    x, y, z = grip_r(k)
    hb = billhook(k, "halberd", 34.0)
    k.tube("halberd_axe", "iron", "hand_r", [[x, y + .3, z + 16.0, .14, .8], [x, y + 1.6, z + 16.0, .09, 1.5], [x, y + 2.6, z + 15.8, .03, 2.0]], up=[0, 0, 1])
    sw = sword(k, "sword", length=12.5, width=.42)
    k.tube("mace_haft", "iron", "hand_r", [[x, y, z - 1.4, .22, .22], [x, y, z + 8.0, .2, .2]])
    for i in range(6):
        a = math.tau * i / 6
        k.tube("mace_flange%d" % i, "iron", "hand_r", [[x, y, z + 6.4, .1, .1], [x + math.cos(a) * 1.2, y + math.sin(a) * 1.2, z + 7.6, .16, .16], [x, y, z + 9.4, .06, .06]])
    gs = sword(k, "greatsword", length=20.0, width=.66, s=1.15)
    k.tint("trim", .9, ["surcoat"], ball={"at": [0, r(g["chest_y"] + .8), 2.6], "r": [1.0, 1.3, 1.2]})
    k.tint("trim", .9, ["surcoat", "mantle"], y=[0, 7.2])
    k.colors["glow"] = "#ff5a2a"
    base = ["hauberk", "hauberk_sleeve_*"] + tu + cu + bl
    helmet = ["greathelm", "greathelm_*"]
    k.extra["leader"] = "tyrant"
    k = finish(k, {"halberdier": {"parts": base + helmet + hb + ["halberd_axe"]}, "shieldman": {"parts": base + helmet + ["tower_*"] + sw}, "serjeant": {"parts": base + helmet + hc + ["mace_*"], "colors": {"plate": "#3f4248", "plate_deep": "#212328"}},
                   "tyrant": {"parts": base + helmet + cl + ["ironcrown*"] + gs, "colors": {"plate": "#1f2024", "plate_deep": "#0d0e10", "fur": "#2c2826", "fur_deep": "#141211"}}}, attacks=("chop", "sweep"), style="stiff")
    return k
