"""The troop monkey: long arms, long shins, a dark bare face in a pale ruff, and a tail longer than itself, carried in a hoop
over its back. On the ground it walks on its palms, hand and crossing foot together. `climb` and `cling`: the bark is the plane
z = 0, it is on the +z side, belly to -z, head up. `swing` and `hang`: y = 0 is the UNDERSIDE OF THE BOUGH, the body hangs
below; `swing` goes forward hand over hand by its stride. The fruit is a bone of its own (`catch`), in the breast until it eats."""
from make_wild import Beast, about, bring, osc, prop, topple, where

LOOP = {"tail0": [52, 0, 0], "tail1": [38, 0, 0], "tail2": [34, 0, 0], "tail3": [30, 0, 0], "tail4": [22, 0, 0], "tail5": [-16, 0, 0]}


def monkey():
    k = Beast("monkey", "A troop monkey: long arms, a dark bare face in a pale ruff, a hoop of tail over its back.", .28, .60)
    k.colors.update({"coat": "#6b6350", "deep": "#3f3a30", "light": "#8f866d", "pale": "#c4b99f", "points": "#38322c", "face": "#2d2523", "lip": "#51403a", "eye": "#4d3216", "eye_lit": "#0d0907", "maw": "#6e2f2d", "tooth": "#d9cfb4", "fruit": "#5c3527", "flesh": "#8f6d48", "seat": "#7a5850"})
    k.mats.update({"hand": {"kind": "matte", "color": "face"}, "fur": {"kind": "hair", "color": "pale"}, "cap": {"kind": "hair", "color": "deep"}, "face": {"kind": "matte", "color": "face"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "fruit": {"kind": "matte", "color": "fruit"},
                   "seat": {"kind": "matte", "color": "seat"}})
    k.finish["fur"] = {"grain": .2, "streak": 5, "top": .06, "under": .2, "edge": .05}
    HD = (12.1, 6.2)
    T = [(9.7, -5.7), (9.4, -8.3), (9.0, -10.9), (8.5, -13.4), (8.0, -15.8), (7.6, -18.0)]
    k.frame4([(9.1, -4.0), (9.2, -1.9), (9.4, 0), (9.5, 1.8), (9.5, 3.5)], [(10.3, 4.7), (11.1, 5.5)], HD, (-.55, .4), (1.65, .35, -.1), T)
    k.bone("catch", [0, 9.4, 1.2], "rib")
    k.path("torso", "coat", [(9.2, -6.0, 1.1, 1.3, "hind"), (9.15, -5.1, 1.75, 1.9, "hind"), (9.1, -3.4, 1.85, 2.05, "hind"), (9.0, -1.2, 1.6, 1.95, "loin"), (9.0, .8, 1.8, 2.25, "body"), (9.1, 2.6, 2.0, 2.4, "rib"), (9.4, 4.2, 1.85, 2.1, "chest"), (9.8, 5.0, 1.3, 1.5, "chest")], c=.7)
    k.path("neck", "coat", [(9.7, 3.8, 1.5, 1.8, "chest"), (10.5, 4.8, 1.25, 1.45, "neck1"), (11.3, 5.5, 1.15, 1.25, "neck2"), (11.9, 6.0, 1.1, 1.1, "head")], c=.45, caps=[False, False])
    k.on("head", "coat", "head", None, [(-1.75, .15, 1.05, 1.1), (-1.0, .3, 1.6, 1.6), (.2, .35, 1.72, 1.7), (1.05, .25, 1.45, 1.45), (1.35, .15, 1.15, 1.2)], at=[0, *HD], c=.55, dir=-6)
    k.on("face", "face", "head", "head", [(.9, .12, 1.36, 1.15), (1.62, .0, 1.14, 1.0), (1.95, -.45, .80, .56), (2.75, -.52, .66, .44), (2.95, -.54, .42, .28)], c=.25)
    k.on("brow", "cap", "head", "head", [(1.2, 1.12, 1.15, .22), (1.74, .98, .95, .15)])
    k.on("chin", "face", "jaw", "head", [(.6, -1.0, .72, .3), (2.0, -1.08, .62, .24), (2.7, -1.02, .40, .16)])
    k.on("mouth", "maw", "head", "head", [(1.2, -.86, .56, .1), (2.65, -.92, .42, .08)])
    for x, y, b, d in ((.40, -.72, "head", -.42), (.34, -1.02, "jaw", .30)):
        k.bone("fang_%s" % b, [0, HD[0], HD[1] + 2.4], b)
        k.tube("tusk%s_l" % b, "tooth", "fang_%s" % b, [[x * .8, y - d * .55, 2.3, .09, .09], [x * .8, y + d * .02, 2.35, .03, .03]], on="head")
    k.tube("ruff_l", "fur", "head", [[.95, 1.3, .6, .3, .6], [1.5, .55, .35, .5, .8], [1.55, -.45, .25, .5, .8], [1.1, -1.2, .4, .4, .7], [.3, -1.5, .7, .25, .45]], on="head", up=[0, 0, 1])
    k.path("cap", "cap", [(13.9, 4.6, .5, .3, "head"), (14.25, 5.6, .85, .5, "head"), (14.15, 6.9, .8, .4, "head"), (13.6, 7.6, .4, .25, "head")], c=.12)
    k.on("ear_l", "face", "ear_l", "head", [(-.2, 0, .5, .14), (.35, 0, .52, .12), (.72, 0, .26, .08)], at=[1.65, .35, -.1], dir=90, rot=[0, 0, -30])
    k.bones.append({"name": "eye_l", "parent": "head", "on": "head", "at": [.54, .42, 1.70], "mirror": True})
    k.on("eye_l", "eye", "eye_l", "head", [(-.14, 0, .27, .22), (.12, 0, .24, .19)], at=[.54, .42, 1.70])
    k.shut = {"eye_l": [0, 0, 0, 0, 0, -.45], "eye_r": [0, 0, 0, 0, 0, -.45]}
    k.tint("eye_lit", 1, mats=["eye"], space="part", ax=[0, .10], y=[-.1, .12])
    F = [(1.5, 9.5, 3.5), (1.95, 5.5, 2.6), (1.75, 1.05, 3.8), (1.75, 0, 4.2)]
    k.limb("fore_l", "chest", F, [22, -58], [(0, -.12, .75, 1.0), (0, .25, .85, 1.05), (0, .95, .60, .72), (1, .4, .62, .68), (1, 1.0, .42, .46), (2, .75, .40, .44)], c=.2, glide=.25)
    H = [(1.35, 9.2, -4.0), (2.0, 5.6, -2.0), (1.7, 1.2, -4.7), (1.7, 0, -4.2)]
    k.limb("hind_l", "hind", H, [-36, 66], [(0, -.15, .9, 1.4), (0, .3, 1.05, 1.65), (0, .97, .68, .85), (1, .4, .60, .75), (1, 1.0, .40, .46), (2, .75, .40, .46)], c=.2, glide=.25)
    k.paw("fore_l", .62, .40, 2.3, 4, mat="hand", spread=.22, heel=.36)
    k.paw("hind_l", .60, .42, 3.0, 4, mat="hand", spread=.22, heel=.40)
    for n, J in (("fore", F), ("hind", H)):
        x, z = J[-1][0], J[-1][2]
        k.tube(n + "wrist_l", "hand", n + "_l2", [[x, 1.2, z - .3, .43, .45], [x, .3, z - .1, .46, .55]])
        k.tube(n + "thumb_l", "hand", n + "_l2", [[x - .45, .3, z - .1, .2, .18], [x - 1.05, .14, z + .55, .12, .11]])
    k.path("tail", "coat", [(9.8, -5.0, .55, .55, "tail0"), (9.65, -6.4, .42, .42, "tail0"), (9.4, -8.3, .36, .36, "tail1"), (9.0, -10.9, .34, .34, "tail2"), (8.5, -13.4, .33, .33, "tail3"), (8.0, -15.8, .36, .36, "tail4"), (7.6, -18.0, .42, .42, "tail5"), (7.4, -19.6, .2, .2, "tail5")], c=.12)
    k.on("seat_l", "seat", "hind", None, [(-.3, 0, .55, .5), (.25, 0, .45, .4)], at=[.62, 8.3, -5.9], dir=200)
    k.part({"name": "catch", "mat": "fruit", "bone": "catch", "at": [0, 9.4, 1.2], "c": .28, "rings": [{"s": -.8, "w": .42, "h": .42}, {"s": 0, "w": .82, "h": .82}, {"s": .75, "w": .46, "h": .46}]})
    k.tint("flesh", .95, ["catch"], z=[1.55, 9])
    all_ = ["torso", "neck", "head", "fore_*", "hind_*", "tail"]
    k.tint("light", .6, all_, spots={"scale": .8, "min": .58, "seed": 5, "stretch": [1, 1, .7]})
    k.tint("deep", .5, all_, spots={"scale": 1.2, "min": .60, "seed": 15})
    k.tint("deep", .45, ["torso", "neck"], n=[0, 1, 0], nmin=.5, soft=.5)
    k.tint("pale", .85, ["torso"], n=[0, -1, 0], nmin=.2, soft=.6)
    k.tint("pale", .7, ["neck"], ball={"at": [0, 9.4, 6.0], "r": [1.6, 1.6, 1.6]}, soft=.6)
    k.tint("points", .85, ["fore_*", "hind_*"], y=[-1, 4.6], soft=2.4)
    k.tint("points", .8, ["tail"], z=[-99, -15.5], soft=2.0)
    k.tint("lip", .7, ["face", "chin"], space="part", z=[1.9, 9], soft=.4)
    k.coats = {"wild": {}, "rust": {"colors": {"coat": "#744f38", "deep": "#432c21", "light": "#946c4c", "pale": "#c9b594"}}}
    k.life["ears_flat"] = [-20, 20, 0]
    k.life["tail_stream"] = .1
    k.look = {"rim": .25}
    motion(k, F, H)
    return k


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    both = lambda n, v: {n + "_l": v, n + "_r": [-v[0], *v[1:]]}        # noqa: E731
    sway = [osc("tail2", "ry", 7, 0), osc("tail3", "ry", 9, .1), osc("tail4", "ry", 12, .2), osc("tail5", "ry", 14, .3)]
    glance = [osc("head", "ry", 22, .1), osc("neck1", "ry", 10, .05), osc("head", "rx", 3, .2, 3)]
    k.loop("stand", {**LOOP}, [osc("chest", "rx", .9, 0, 2)] + glance + sway, 3.6)
    diag = {"hind_l": 0.0, "fore_r": .16, "hind_r": .5, "fore_l": .66}
    k.gait("walk", 1.05, .92, .62, 1.3, diag, {**LOOP, "body": [0, 0, 0, 0, -.35, 0], "neck1": [6, 0, 0]},
           [osc("body", "y", .22, .3, 2), osc("body", "rz", 2.5, .8), osc("hind", "ry", 8, .04), osc("hind", "rz", 5, .8), osc("chest", "ry", -6, .2), osc("chest", "rz", 4, .9), osc("fore_l0", "y", .3, .95), osc("fore_r0", "y", .3, .45), osc("neck1", "rx", 3, .55, 2), osc("head", "ry", -2, .2)] + sway, tuck=36)
    k.gait("run", 2.3, .40, .26, 2.2, {"hind_l": 0.0, "hind_r": .08, "fore_l": .48, "fore_r": .58}, {"body": [0, 0, 0, 0, -.2, 0], "neck1": [8, 0, 0], "head": [-10, 0, 0], "tail0": [24, 0, 0], "tail1": [16, 0, 0], "tail2": [6, 0, 0], "tail3": [-8, 0, 0], "tail4": [-14, 0, 0]},
           [osc("body", "y", 1.2, .84), osc("body", "rx", 11, .50), osc("loin", "rx", -14, .90), osc("hind", "rx", -18, .90), osc("rib", "rx", 9, .86), osc("chest", "rx", 10, .84), osc("neck1", "rx", -15, .78), osc("tail0", "rx", 16, .98), osc("tail2", "rx", 14, .15), osc("tail4", "rx", 14, .35)], tuck=60)
    seat = {"body": about(k, hip, -64, -6.6, .4), "hind": [-10, 0, 0], "loin": [-4, 0, 0], "rib": [10, 0, 0], "chest": [12, 0, 0], "neck1": [18, 0, 0], "neck2": [10, 0, 0], "head": [18, 0, 0], "tail0": [58, 18, 0], "tail1": [-8, 26, 0], "tail2": [2, 26, 0], "tail3": [2, 24, 0], "tail4": [0, 22, 0], "tail5": [0, 20, 0]}
    fh = both("hind", [1.4, 0, 3.8])
    c = where(k, seat, "chest", (0, 9.4, 4.0))
    hand = lambda s, x, y, z, p=0: [round(s * (x - F[-1][0]), 2), round(y, 2), round(z - F[-1][2], 2), p]          # noqa: E731
    knees = {"fore_l": hand(1, 2.0, 5.7, .4, 40), "fore_r": hand(-1, 2.0, 5.7, .4, 40)}
    k.loop("sit", seat, [osc("rib", "rx", 1.0, 0, 2), osc("head", "ry", 30, .1), osc("neck1", "ry", 10, .05), osc("head", "rx", 4, .3, 2), osc("tail5", "ry", 10, .2)], 5.0, feet={**fh, **{n: v[:3] for n, v in knees.items()}})
    # it picks a fruit up, looks at it, and bites: the left hand on its knee
    m = where(k, seat, "head", (0, 11.3, 9.4))
    ground = (-3.6, .8, c[2] + 6.6)
    up = (-.5, m[1] - .5, m[2] + .5)

    def eat(t, at, lean=0.0, head=0.0, jaw=0.0, ry=0.0, held=True):
        q = {b: list(v) for b, v in seat.items()}
        q["body"] = about(k, hip, -64 + lean, -6.6, .4)
        q["head"] = [18 + head, ry, 0]
        q["jaw"] = [jaw, 0, 0]
        q["catch"] = prop(k, q, "catch", at, (0, 0, 0)) if held else [0, 0, 0]
        return {"t": t, "pose": q, "feet": {**fh, "fore_l": knees["fore_l"], "fore_r": hand(-1, -at[0] + .1, at[1] - .75, at[2] - .7, 0)}}
    look = (-1.6, c[1] - .2, c[2] + 5.4)
    k.clips["graze"] = {"cycle_s": 4.0, "keys": [eat(0, ground, 18, 10), eat(.10, ground, 20, 12), eat(.24, look, 2, 14), eat(.34, look, 0, 16, 0, -8), eat(.44, up, 0, 0, 16), eat(.49, up, 0, 6, 2), eat(.55, up, 0, -2, 12), eat(.61, up, 0, 5, 2), eat(.70, look, 0, 4, 6, 14), eat(.77, look, 0, 2, 1, 18), eat(.84, look, 0, 4, 6, 10), eat(1, ground, 18, 10)]}
    k.loop("drink", {"body": [14, 0, 0, 0, -3.4, .6], "chest": [10, 0, 0], "neck1": [22, 0, 0], "neck2": [10, 0, 0], "head": [-10, 0, 0], "jaw": [4, 0, 0], "tail0": [40, 0, 0], "tail1": [20, 0, 0], "tail3": [-20, 0, 0], "tail4": [-24, 0, 0]}, [osc("jaw", "rx", 4, 0, 5), osc("head", "rx", 1.6, 0, 5)] + sway, 2.4, feet={**both("fore", [1.0, 0, .8]), **both("hind", [.6, 0, 1.6])})
    bring(k, "drink", "head", (0, 11.2, 9.0), .15, {"neck1": 10, "chest": 5, "body": 3}, least=-3, most=4)
    # up on its hind legs to see over the grass
    tall = {"body": about(k, hip, -58, -.5, .4), "hind": [10, 0, 0], "rib": [-2, 0, 0], "neck1": [18, 0, 0], "neck2": [14, 0, 0], "head": [26, 0, 0], "tail0": [20, 0, 0], "tail1": [-14, 0, 0], "tail2": [-10, 0, 0]}
    s = where(k, tall, "chest", (0, 9.4, 3.8))
    k.loop("alert", tall, [osc("head", "ry", 9, 0, 2), osc("chest", "rx", .8, 0, 3), osc("tail4", "ry", 16, .2), osc("tail5", "ry", 18, .3)], 2.6, feet={"fore_l": hand(1, 1.5, s[1] - 6.8, s[2] + 1.8)[:3], "fore_r": hand(-1, 1.5, s[1] - 6.6, s[2] + 2.1)[:3], **both("hind", [.4, 0, 0])})
    # it bounces at you on stiff arms, brow drawn back, all teeth
    k.bone_fangs = {"fang_head": [0, 0, 0, .06, -.44, .2], "fang_jaw": [0, 0, 0, 0, .34, .2]}
    mad = {**k.bone_fangs, "neck1": [10, 0, 0], "head": [-16, 0, 0], "jaw": [34, 0, 0], "ear_l": [-20, 20, 0], "ear_r": [-20, -20, 0], "tail0": [50, 0, 0], "tail1": [30, 0, 0], "tail2": [10, 0, 0], "tail4": [-30, 0, 0]}
    w = {**both("fore", [.9, 0, .8]), **both("hind", [.7, 0, .8])}
    k.clips["threat"] = {"cycle_s": 1.5, "keys": [{"t": t, "pose": {**mad, "body": [rx, 0, rz, 0, y, z], "jaw": [j, 0, 0], "neck1": [10 - rx, 0, 0]}, "feet": w} for t, rx, rz, y, z, j in ((0, 6, 0, -1.6, .2, 34), (.14, -8, 3, .0, 1.2, 40), (.28, 9, 3, -2.4, .8, 26), (.42, -7, -3, .0, 1.2, 40), (.56, 9, -3, -2.4, .8, 28), (.72, 4, 0, -1.4, -.6, 14), (1, 6, 0, -1.6, .2, 34))]}
    curl = {**seat, "body": about(k, hip, -52, -6.6, .4), "rib": [16, 0, 0], "chest": [22, 0, 0], "neck1": [34, 0, 0], "neck2": [22, 0, 0], "head": [20, 6, 0], "tail0": [58, 24, 0], "tail1": [-10, 40, 0], "tail2": [0, 44, 0], "tail3": [0, 42, 0], "tail4": [0, 38, 0], "tail5": [0, 34, 0]}
    d = where(k, curl, "chest", (0, 9.4, 4.0))
    k.loop("sleep", curl, [osc("rib", "rx", 1.5), osc("chest", "rx", 1.2, .05), osc("head", "rx", 1.0, .1)], 4.6, feet={"fore_l": hand(1, 1.6, 5.3, .5)[:3], "fore_r": hand(-1, 1.6, 5.3, .5)[:3], **both("hind", [1.0, 0, 4.2])})
    # on a trunk: z = 0 the bark
    by, bz = k.at["body"][1], k.at["body"][2]
    wall = {"body": [-90, 180, 0, 0, round(-by + 6.0, 2), round(by - bz - 2.6, 2)], "neck1": [30, 0, 0], "neck2": [18, 0, 0], "head": [4, 0, 0], "tail0": [-30, 0, 0], "tail1": [-18, 0, 0], "tail2": [-10, 0, 0], "tail3": [10, 0, 0], "tail4": [20, 0, 0], "tail5": [20, 0, 0]}
    grip = {**both("fore", [.5, 2.6, 2.6]), **both("hind", [.9, 2.6, 2.4])}
    k.gait("climb", 1.0, .62, .60, 1.0, {"hind_l": 0, "fore_r": .08, "hind_r": .5, "fore_l": .58}, wall, [osc("chest", "ry", 9, .1), osc("hind", "ry", -8, .1), osc("body", "y", .3, .3, 2), osc("neck1", "ry", -6, .1), osc("tail2", "ry", 10, .3), osc("tail4", "ry", 14, .5)], tuck=24, feet=grip)
    k.loop("cling", wall, [osc("head", "ry", 34, .1), osc("neck1", "ry", 14, .05), osc("chest", "rx", 1.0, 0, 3), osc("tail4", "ry", 12), osc("tail5", "ry", 14, .1)], 3.4, feet={**grip, "fore_l": [.5, 2.6, 4.2]}, attach=1)
    k.clips["climb"]["attach"] = 1
    # under a bough: y = 0 its underside
    down = {"body": [-74, 0, 0, 0, -19.2, 0], "loin": [-4, 0, 0], "hind": [-6, 0, 0], "neck1": [16, 0, 0], "neck2": [12, 0, 0], "head": [34, 0, 0], "tail0": [-26, 0, 0], "tail1": [-8, 0, 0], "tail3": [12, 0, 0], "tail4": [16, 0, 0], "tail5": [16, 0, 0]}
    legs = {**both("fore", [-.2, -1.0, 0]), **both("hind", [-.3, -20.9, 3.2])}
    k.gait("swing", .88, .70, .52, 1.6, {"fore_l": 0, "fore_r": .5, "hind_l": .1, "hind_r": .06}, down, [osc("body", "rx", 11, .30, 2), osc("body", "y", .6, .02, 2), osc("body", "ry", 24, .0), osc("body", "rz", 7, .1), osc("hind", "rx", -14, .36, 2), osc("neck1", "ry", -12, 0), osc("head", "ry", -12, 0), osc("tail1", "rx", 14, .45, 2), osc("tail3", "rx", 14, .6, 2)], tuck=10, feet=legs, lift_of={"fore_l": -1, "fore_r": -1, "hind_l": .6, "hind_r": .6})
    k.loop("hang", down, [osc("body", "rx", 5), osc("hind", "rx", -6, .1), osc("head", "ry", 26, .1), osc("body", "ry", 10, .2), osc("tail2", "rx", 8, .2), osc("tail4", "rx", 10, .35)], 3.2, feet={"fore_l": [-.8, -1.0, -3.0], "fore_r": [-.9, -14.6, -1.6], "hind_l": [0, -22.6, 4.2], "hind_r": [0, -20.6, 6.0]})
    for n in ("climb", "cling", "swing", "hang"):
        k.under[n] = True
    topple(k, {"body": [0, 0, 80, 0, -5, 0], "rib": [4, 0, 0], "chest": [6, 0, 0], "neck1": [8, -8, 4], "neck2": [4, -6, 4], "head": [8, -4, 6], "jaw": [10, 0, 0], "loin": [-4, 0, 0], "tail0": [-6, 0, 0], "tail2": [10, 0, 0], "tail4": [12, 0, 0]},
           {"fore_l": [.2, 2.0, 2.0, 40], "fore_r": [.2, 1.2, .2, 40], "hind_l": [-.2, 1.4, 2.0, 30], "hind_r": [.2, 1.2, .2, 30]}, .8, sink=-2.2)
    k.track = {"prints": {"fore": ["..#.#.#..", ".##.#.##.", ".##.#.##.", "..#####.#", "..#######", "..#####..", "...###..."], "hind": ["..#.#.#..", ".##.#.##.", ".##.#.##.", "..#####..", "..#####.#", "..#######", "..#####..", "...####..", "...###...", "...###..."]}, "cell_m": .011, "stride_m": .62, "gauge_m": .17, "order": "a hand and the crossing foot together, the long foot a little behind the hand",
               "doc": "A child's hand and a child's foot, too long in the heel, that come from the foot of a tree and go back to it; there was never only one of them."}


SPECIES = {"monkey": monkey}
