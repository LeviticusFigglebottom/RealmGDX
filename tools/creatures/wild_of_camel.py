"""The camel of the dunes, one-humped: from far off a hump and a hook of a neck on four long legs. It goes with both legs of a side
together, so that all of it rocks like a boat (`walk`, `run`). It lies down in three folds, `kneel`: the front on to its knees, the
hindquarters down, and level; then `rest`, chewing; and `rise`, the same backwards, rump first. `threat`: the ears go back, the neck draws up,
and it spits (bone `spit`, in its throat in every other clip). One unit here is a tenth of a metre."""
import math

from make_wild import Beast, bring, osc


def camel(young=False):
    k = Beast("camel_young", "A camel calf: legs to its chin, wool, a soft peak where the hump will be.", .3, .95) if young else \
        Beast("camel", "A camel: one hump, a hook of a neck, long legs that go two by two, and contempt.", .3, 1.6)
    ln, fat, nk, hs, hump = (.76, .82, .74, 1.12, .42) if young else (1, 1, 1, 1, 1)
    f = fat
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#94795a", "deep": "#6b543e", "light": "#b39b78", "wool": "#775c42", "pale": "#c0ad8d", "points": "#5f4b3a", "pad": "#4b3d33", "skin": "#5a463a", "maw": "#6a3e39", "tooth": "#b5a67e", "spit": "#8f925f", "inner": "#7a6250", "eye": "#120d0a"})
    if young:
        k.colors.update({"coat": "#a68d6d", "deep": "#80684f", "light": "#c2ae8e", "wool": "#8f765a", "points": "#7b6551"})
    k.mats.update({"wool": {"kind": "hair", "color": "wool"}, "ear": {"kind": "coat", "color": "coat"}, "pad": {"kind": "matte", "color": "pad"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "spit": {"kind": "matte", "color": "spit"}})
    k.finish["all"] = {"grain": .14, "streak": 3, "top": .08, "under": .20, "edge": .04}
    k.finish["wool"] = {"grain": .24, "streak": 4, "top": .06, "under": .20, "edge": .06}
    z0 = Z(6.4)
    N = lambda y, z: (14.0 + (y - 14.0) * nk, z0 + (z - 6.4) * nk)    # noqa: E731  along the neck
    HD = N(20.3, 13.0)
    T = [(15.6, Z(-7.9)), (13.8, Z(-7.9) - .5), (11.6, Z(-7.9) - .6)]
    k.frame4([(14.4, Z(-5.2)), (14.6, Z(-2.6)), (14.4, 0), (14.2, Z(2.6)), (14.0, Z(4.8))], [N(14.0, 6.4), N(13.5, 9.2)], HD, (-.55 * hs, .1 * hs), (.72 * hs, .85 * hs, -.45 * hs), T)
    n3 = N(15.8, 11.9)
    i = next(i for i, b in enumerate(k.bones) if b["name"] == "head")
    k.bones[i]["parent"] = "neck3"
    k.bones.insert(i, {"name": "neck3", "parent": "neck2", "at": [0, round(n3[0], 3), round(n3[1], 3)]})
    k.bone("hump", [0, 16.6, Z(-.2)], "body")
    k.path("torso", "coat", [(14.4, Z(-8.1), .8 * f, 1.2 * f, "hind"), (14.4, Z(-7.2), 1.55 * f, 2.3 * f, "hind"), (14.5, Z(-5.2), 1.95 * f, 2.85 * f, "hind", {"top": .75}), (14.8, Z(-2.6), 1.95 * f, 2.5 * f, "loin", {"top": .7}), (14.4, 0, 2.35 * f, 3.15 * f, "body", {"top": .7}),
                             (14.0, Z(2.6), 2.45 * f, 3.65 * f, "rib", {"top": .7}), (13.9, Z(4.8), 2.1 * f, 3.6 * f, "chest", {"top": .66}), (14.1, Z(6.4), 1.45 * f, 2.7 * f, "chest", {"top": .7})], c=.8)
    b = 14.4 + 2.6 * f
    H = lambda h: b + (h - 17.0) * hump                               # noqa: E731
    top = lambda y: b + (y - 17.0) * hump - 16.4                      # noqa: E731  one round hill, a little steeper behind
    k.path("hump", "coat", [(16.4, Z(-4.3), .5, .5, "loin")] + [(16.4, Z(z), w * f, top(y), "hump", {"top": t}) for z, w, y, t in ((-3.1, 1.2, 18.3, .62), (-1.9, 1.5, 20.1, .48), (-.6, 1.6, 21.15, .40), (.6, 1.6, 21.1, .40), (1.8, 1.45, 19.9, .48), (2.9, 1.15, 18.2, .62))] + [(16.2, Z(4.2), .5, .5, "rib")], c=.5)
    k.path("neck", "coat", [(14.0, Z(5.4), 1.65 * f, 2.75 * f, "chest"), (*N(13.6, 7.4), 1.25 * f, 2.05 * f, "neck1"), (*N(13.35, 9.2), 1.0 * f, 1.6 * f, "neck2"), (*N(14.2, 11.0), .85 * f, 1.3 * f, "neck2"), (*N(16.0, 12.1), .76 * f, 1.15 * f, "neck3"), (*N(18.2, 12.6), .72 * f, 1.02 * f, "neck3"), (HD[0] - .05, HD[1] - .05, .74 * hs, .98 * hs, "head")], c=.4, caps=[False, False])
    # wool: the throat's beard down to the breast, the shoulder's shawl
    k.path("beard", "wool", [(*N(17.4, 13.75), .3, .3, "neck3"), (*N(15.45, 13.0), .56 * f, .62, "neck3"), (*N(13.15, 11.8), .72 * f, .72, "neck2"), (*N(11.8, 9.6), .84 * f, .74, "neck2"), (*N(11.35, 7.6), .95 * f, .74, "neck1"), (11.0, Z(5.9), .5 * f, .4, "chest")], c=.2)
    h = hs
    k.on("head", "coat", "head", None, [(-.95 * h, .0, .62 * h, .78 * h), (-.1 * h, .22 * h, .95 * h, 1.02 * h), (1.1 * h, .14 * h, .90 * h, .90 * h), (2.3 * h, -.14 * h, .62 * h, .64 * h), (3.3 * h, -.28 * h, .60 * h, .60 * h), (4.0 * h, -.40 * h, .56 * h, .52 * h), (4.45 * h, -.58 * h, .36 * h, .34 * h)], at=[0, *HD], c=.26 * h, dir=-14)
    k.on("chin", "coat", "jaw", "head", [(-.6 * h, -.50 * h, .60 * h, .42 * h), (.1 * h, -.80 * h, .66 * h, .42 * h), (1.6 * h, -.94 * h, .5 * h, .30 * h), (3.1 * h, -.99 * h, .44 * h, .30 * h), (3.95 * h, -1.02 * h, .34 * h, .24 * h)], c=.1 * h)
    k.on("mouth", "maw", "jaw", "head", [(.5 * h, -.76 * h, .46 * h, .08 * h), (3.0 * h, -.74 * h, .36 * h, .07 * h), (3.8 * h, -.80 * h, .26 * h, .05 * h)])
    if not young:
        k.on("teeth", "tooth", "jaw", "head", [(3.25, -.68, .27, .10), (3.85, -.72, .24, .10)])
    k.on("ear_l", "ear", "ear_l", "head", [(-.15 * h, 0, .26 * h, .14 * h), (.45 * h, 0, .32 * h, .13 * h), (1.0 * h, 0, .10 * h, .07 * h)], at=[.72 * h, .85 * h, -.45 * h], dir=74, rot=[0, 0, -30])
    k.eye([.86 * h, .34 * h, 1.05 * h], .20 * h, .15 * h, .10 * h, glint=0)
    k.on("brow_l", "coat", "head", "head", [(-.35 * h, 0, .10 * h, .08 * h), (0, .04 * h, .16 * h, .12 * h), (.42 * h, -.04 * h, .10 * h, .08 * h)], at=[.80 * h, .60 * h, 1.05 * h])
    if not young:
        k.bone("spit", [0, HD[0] - .3, HD[1] + 1.2], "head")
        for i, (x, y, z, w) in enumerate(((0, -.35, 1.3, .30), (.16, -.2, .75, .20), (-.14, -.5, .5, .17))):
            k.on("spit%d" % i, "spit", "spit", "head", [(z - w, y, w * .5, w * .5), (z, y, w, w * .8), (z + w * 1.3, y, w * .35, w * .3)], at=[x, 0, 0], lopsided=True)
    # long bare legs: a joint like a ball, then the wide split pad
    F = [(1.45 * f, 13.2, Z(4.9)), (1.95 * f, 10.2, Z(4.9) - 1.2), (1.65 * f, 5.9, Z(4.9) - .35), (1.65 * f, 1.25, Z(4.9) - .5), (1.65 * f, 0, Z(4.9))]
    k.limb("fore_l", "chest", F, [34, -62, 60], [(0, -.35, .8 * f, 1.5 * f), (0, .25, 1.05 * f, 1.6 * f), (0, .65, .98 * f, 1.32 * f), (0, 1.0, .84 * f, 1.02 * f), (1, .5, .60 * f, .72 * f), (1, .92, .62 * f, .68 * f), (2, .10, .62 * f, .66 * f), (2, .30, .42 * f, .46 * f), (2, .85, .42 * f, .46 * f), (3, .3, .52 * f, .56 * f)], c=.18, glide=.35)
    B = [(1.45 * f, 14.0, Z(-5.4)), (1.95 * f, 10.0, Z(-5.4) + 1.7), (1.6 * f, 6.1, Z(-5.4) - 1.3), (1.6 * f, 1.25, Z(-5.4) - .7), (1.6 * f, 0, Z(-5.4) - .2)]
    k.limb("hind_l", "hind", B, [-34, 60, -68], [(0, -.2, .9 * f, 1.7 * f), (0, .35, 1.2 * f, 1.95 * f, -.2), (0, 1.0, .85 * f, 1.1 * f), (1, .5, .56 * f, .76 * f), (1, .95, .50 * f, .66 * f), (2, .12, .48 * f, .60 * f), (2, .4, .38 * f, .44 * f), (2, .85, .40 * f, .44 * f), (3, .3, .50 * f, .54 * f)], c=.18, glide=.28)
    for n, q in (("fore", 1.0), ("hind", .9)):
        k.paw(n + "_l", .92 * f * q, .52, 1.95 * f * q, 2, mat="coat", spread=.46, heel=.44, claw=.16, claw_mat="pad")
    k.path("tail", "coat", [(T[0][0] + .1, T[0][1] + .5, .30, .30, "tail0"), (T[1][0], T[1][1], .22, .22, "tail1"), (T[2][0], T[2][1], .17, .17, "tail2"), (T[2][0] - 1.0, T[2][1], .15, .15, "tail2")])
    k.path("switch", "wool", [(T[2][0] - .5, T[2][1], .16, .16, "tail2"), (T[2][0] - 1.6, T[2][1] - .05, .34, .32, "tail2"), (T[2][0] - 2.8, T[2][1], .08, .08, "tail2")])
    k.path("breast", "pad", [(10.6 + 3.6 * (1 - f), Z(3.0), .6 * f, .3, "rib"), (10.15 + 3.6 * (1 - f), Z(4.2), .85 * f, .42, "chest"), (10.5 + 3.6 * (1 - f), Z(5.4), .55 * f, .3, "chest")], c=.15)          # what it leans on when it lies
    all_ = ["torso", "hump", "neck", "head", "fore_*", "hind_*"]
    k.tint("light", .5, all_, spots={"scale": 1.3, "min": .58, "seed": 6})
    k.tint("deep", .5, all_, spots={"scale": 1.7, "min": .58, "seed": 23})
    k.tint("pale", .6, ["torso", "neck", "chin"], n=[0, -1, 0], nmin=.5, soft=.4)
    k.tint("wool", .6, ["hump"], y=[H(18.6), 99], spots={"scale": .7, "min": .36, "seed": 9}, soft=.9)
    k.tint("wool", .5, ["torso"], y=[14.6, 99], z=[Z(2.8), Z(6)], spots={"scale": .7, "min": .46, "seed": 19}, soft=.8)
    k.tint("light", .5, ["beard", "switch"], spots={"scale": .5, "min": .58, "seed": 4, "stretch": [1, .5, 1]})
    k.tint("wool", .5, ["neck", "torso"], n=[0, 1, 0], nmin=.72, z=[Z(3.6), 99], spots={"scale": .6, "min": .35, "seed": 31}, soft=.3)
    k.tint("points", .55, ["fore_*", "hind_*"], y=[-1, 1.6], soft=1.2)
    for z in (Z(4.9) - .35 + .55,):                                   # callus on the knee, the stifle, the heel of the hand
        k.tint("pad", .85, ["fore_*"], ball={"at": [1.65 * f, 5.7, z], "r": [.75, .9, .55]})
        k.tint("pad", .85, ["fore_*"], ball={"at": [-1.65 * f, 5.7, z], "r": [.75, .9, .55]})
    k.tint("points", .55, ["head"], space="part", y=[-.4 * h, 2 * h], ax=[.5 * h, 9], z=[.6 * h, 1.6 * h], soft=.4)
    k.tint("pale", .6, ["head"], space="part", z=[3.0 * h, 9], soft=.9)
    k.tint("skin", .85, ["head"], space="part", ax=[.18 * h, .42 * h], y=[-.35 * h, .1 * h], z=[3.75 * h, 9])
    k.tint("inner", .8, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .2 * h])
    k.coats = {"wild": {}} if young else {"wild": {}, "dark": {"colors": {"coat": "#5f4735", "deep": "#3e2f25", "light": "#7e634a", "wool": "#3f2e24", "pale": "#8d745a", "points": "#3a2c23"}}, "pale": {"colors": {"coat": "#a89778", "deep": "#85745d", "light": "#bfb094", "wool": "#9a8769", "pale": "#c9bca2", "points": "#83715c"}}}
    k.life["ears_flat"] = [-46, 0, -14]
    k.life["look"] = [["neck2", .15, .2, 0], ["neck3", .35, .3, 0], ["head", .5, .5, 0]]
    k.life["tail_stream"] = .15
    k.look = {"rim": .3, "eye_shine": .3}
    motion(k, young, h, HD)
    return k


def motion(k, young, h, HD):
    q = .62 if young else 1.0
    a = math.radians(14)
    lip = (0, HD[0] - 4.2 * h * math.sin(a) - 1.0 * h * math.cos(a), HD[1] + 4.2 * h * math.cos(a) - 1.0 * h * math.sin(a))
    cud = [osc("jaw", "ry", 6, 0, 3), osc("jaw", "rx", 1.0, .25, 3)]
    ears = [osc("ear_l", "ry", 16, 0, 2), osc("ear_r", "ry", 16, .35, 3)]
    flick = [osc("tail1", "ry", 9, 0, 2), osc("tail2", "ry", 13, .12, 2)]
    k.loop("stand", {"jaw": [.4, 0, 0]}, [osc("rib", "rx", .5), osc("neck1", "ry", 2, .1), osc("neck3", "ry", 4, .15), osc("head", "ry", 5, .2), osc("neck2", "rx", 1.2, .3)] + cud + ears + flick, 5.0 * q ** .5)
    # both legs of a side: it leans from one pair on to the other, and the neck rows fore and aft against it
    pace = {"hind_l": 0.0, "fore_l": .09, "hind_r": .5, "fore_r": .59}

    def rock(s):
        return [osc("body", "rz", 3.4 * s, .02), osc("body", "x", .42 * s, .52), osc("body", "y", .20 * s, .30, 2), osc("body", "ry", 1.6 * s, .1), osc("hind", "rz", 2.4 * s, .95), osc("hind", "ry", 3 * s, .0), osc("chest", "rz", -1.5 * s, .05), osc("hump", "rz", 2.6 * s, .16), osc("hump", "rx", 1.4 * s, .45, 2),
                osc("neck1", "rx", 3.2 * s, .52, 2), osc("neck2", "rx", 2.0 * s, .58, 2), osc("neck3", "rx", -3.0 * s, .62, 2), osc("head", "rx", -2.6 * s, .60, 2), osc("neck1", "rz", -2.2 * s, .05), osc("neck3", "ry", 2.0 * s, .3), osc("tail1", "ry", 9, .2), osc("tail2", "ry", 12, .3)]
    k.gait("walk", 1.32, 1.45 * q, .62, 1.05, pace, {"neck1": [5, 0, 0], "neck3": [-3, 0, 0], "head": [-2, 0, 0]}, rock(1) + ears, tuck=30)
    k.gait("run", 2.3, .72 * q ** .8, .36, 1.7, {"hind_l": 0.0, "fore_l": .07, "hind_r": .5, "fore_r": .57}, {"body": [1, 0, 0, 0, -.2, 0], "neck1": [12, 0, 0], "neck2": [4, 0, 0], "neck3": [-8, 0, 0], "head": [-8, 0, 0], "tail0": [30, 0, 0], "tail1": [16, 0, 0], "ear_l": [-30, 0, -10], "ear_r": [-30, 0, 10]}, rock(1.35) + [osc("body", "y", .35, .30, 2)], tuck=46)
    # at the thorn and the thin grass
    k.loop("graze", {"body": [3, 0, 0, 0, -.3, 0] if not young else [11, 0, 0, 0, -2.0, 0], "neck1": [44, 0, 0], "neck2": [48, 0, 0], "neck3": [28, 0, 0], "head": [-76, 0, 0], "jaw": [2, 0, 0]}, [osc("jaw", "rx", 3, 0, 4), osc("jaw", "ry", 5, .2, 4), osc("neck1", "ry", 5, .1), osc("head", "ry", 7, .2), osc("head", "rx", 2.5, .1, 4)] + ears + flick, 3.6 * q ** .5, feet={"fore_l": [.1, 0, 1.0], "fore_r": [-.1, 0, -.7]})
    k.loop("drink", {"body": [5, 0, 0, 0, -.7, 0] if not young else [11, 0, 0, 0, -2.0, 0], "chest": [3, 0, 0], "neck1": [44, 0, 0], "neck2": [48, 0, 0], "neck3": [28, 0, 0], "head": [-70, 0, 0]}, [osc("jaw", "rx", 4, 0, 5), osc("head", "rx", 1.2, 0, 5), osc("neck2", "rx", .8, .1, 5)] + ears, 3.4 * q ** .5, feet={"fore_l": [.7, 0, .5], "fore_r": [-.7, 0, .3]})
    for n in ("graze", "drink"):
        bring(k, n, "head", lip, .22, {"neck1": 6, "neck2": 2, "body": 1.5, "chest": 1.5}, least=-3 if not young else -1.5, most=5 if not young else 1.8)
    k.loop("alert", {"neck1": [-10, 0, 0], "neck2": [-10, 0, 0], "neck3": [2, 0, 0], "head": [12, 0, 0], "ear_l": [12, 16, 6], "ear_r": [12, -16, -6]}, [osc("neck3", "ry", 3), osc("rib", "rx", .5, 0, 2), osc("tail1", "ry", 4)], 3.4)
    lying(k, young, q, cud, ears)
    if young:
        hop = {n: [0, 1.7, .3, 26] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
        k.clips["play"] = {"cycle_s": 1.9, "keys": [{"t": 0}, {"t": .14, "pose": {"body": [4, 0, 0, 0, -1.3, 0], "neck1": [10, 0, 0]}}, {"t": .30, "pose": {"body": [-8, 8, 5, 0, 1.6, 0], "neck1": [-8, 12, 0], "neck3": [-8, 14, 0], "head": [-6, 10, 12], "tail0": [60, 0, 0]}, "feet": hop}, {"t": .46, "pose": {"body": [4, 3, 0, 0, -1.2, 0], "neck1": [10, 0, 0], "tail0": [40, 0, 0]}}, {"t": .64, "pose": {"body": [8, -8, -5, 0, 1.4, 0], "hind": [9, 0, 0], "neck1": [6, -12, 0], "neck3": [0, -12, 0], "head": [2, -10, -12], "tail0": [66, 0, 0]}, "feet": {**hop, "hind_l": [0, 3.4, -2.4, 50], "hind_r": [0, 3.0, -2.0, 50]}}, {"t": .82, "pose": {"body": [3, 0, 0, 0, -1.0, 0], "neck1": [8, 0, 0]}}, {"t": 1}]}
    else:
        # the ears go back, it draws its neck up and works its mouth; you have been warned; and out it comes
        flat = {"ear_l": [-48, 0, -14], "ear_r": [-48, 0, 14]}
        st = {"fore_l": [.3, 0, .8], "fore_r": [-.3, 0, -.3]}
        d = lambda t, n1, n2, n3, hd, jaw, jy=0, z=0.0, spit=None: {"t": t, "pose": {**flat, "body": [-1 + z * 2, 0, 0, 0, -.1, z], "neck1": [n1, 0, 0], "neck2": [n2, 0, 0], "neck3": [n3, 0, 0], "head": [hd, 0, 0], "jaw": [jaw, jy, 0], "spit": spit or [0, 0, 0, 0, 0, 0], "tail0": [16, 0, 0]}, "feet": st}      # noqa: E731
        k.clips["threat"] = {"cycle_s": 3.2, "keys": [d(0, -10, -8, 4, -2, 2), d(.10, -13, -10, 4, -8, 9, 9), d(.18, -14, -11, 5, -10, 3, -9), d(.26, -15, -12, 5, -12, 10, 9), d(.34, -16, -13, 5, -14, 3, -8), d(.44, -18, -16, 6, -20, 2),
                                                      d(.50, 14, 10, 6, -10, 10, 0, .5), d(.56, 17, 12, 7, -8, 10, 0, .6, [0, 0, 0, 0, .3, 7.5]), d(.62, 16, 11, 6, -7, 9, 0, .6, [0, 0, 0, 0, -3.2, 13.5]), d(.68, 13, 9, 5, -6, 7, 0, .5, [0, 0, 0, 0, -11.0, 17.0]), d(.685, 13, 9, 5, -6, 11, 0, .5, [0, 0, 0, 0, 0, 0]), d(.80, 2, 0, 4, -2, 6, 6, .1), d(1, -10, -8, 4, -2, 2)]}
    k.track = {"prints": {"fore": ["..#.#..", ".##.##.", "###.###", "#######", "#######", "#######", ".#####."], "hind": ["..#.#..", ".##.##.", "###.###", "######.", ".#####.", "..###.."]}, "cell_m": .032 if not young else .018, "stride_m": 2.1 if not young else 1.2, "gauge_m": .30 if not young else .17,
               "order": "the hind pad before the print of the fore of its own side; left pair, right pair, in one narrow line", "doc": "Round as a plate and split before, hardly pressed in where a horse would sink to the fetlock. They go from well to well, and they do not turn aside for you."}


def lying(k, young, q, cud, ears):
    """Down and up again. The feet stay on the ground they stood on (no `attach`): what folds is the leg above them."""
    low = -9.75 if not young else -10.4
    k_ = .8 if young else 1
    fy, fz, fp, hz = (1.7, -6.33, 196, 4.4) if not young else (1.5, -6.75, 151, 5.0)
    g = {"fore_l0": [0, 0, 0, 0, 0, 2], "fore_r0": [0, 0, 0, 0, 0, 2], "hind_l0": [0, 0, 0, 0, 0, -1.2], "hind_r0": [0, 0, 0, 0, 0, -1.2]}
    in_ = {"fore_l": [.1, fy, fz, fp], "fore_r": [-.1, fy, fz, fp], "hind_l": [.9 * k_, 0, hz, 0], "hind_r": [-.9 * k_, 0, hz, 0]}
    down = {**g, "body": [0, 0, 0, 0, low, 0], "neck1": [-4, 0, 0], "neck2": [-4, 0, 0], "neck3": [2, 0, 0], "tail0": [14, 12, 0]}

    def lie(name, pose, o, seconds):
        k.loop(name, pose, o, seconds)
        k.clips[name]["keys"] = [{"t": 0, "feet": dict(in_)}, {"t": 1, "feet": dict(in_)}]
        k.lies.append(name)
        c = k.clips[name]
        for q in c["keys"]:
            q["lies"] = True
    lie("rest", {**down, "jaw": [.4, 0, 0]}, [osc("rib", "rz", .5), osc("rib", "rx", .5, .1), osc("neck3", "ry", 4, .15), osc("head", "ry", 5, .2), osc("hump", "rx", .8)] + cud + ears, 5.2 * q ** .5)
    fore = {n: list(v) for n, v in in_.items() if n.startswith("fore")}
    half = {n: [v[0], 1.6, fz * .6, 85] for n, v in fore.items()}
    knees = {**g, "body": [23, 0, 0, 0, -5.2, .3], "neck1": [-22, 0, 0], "neck2": [-12, 0, 0], "neck3": [4, 0, 0], "head": [6, 0, 0]}
    # the hind feet are brought up under it one after the other, a step each, before the rump goes down
    mix = lambda u, rz: {b: [round((1 - u) * x + u * y, 2) for x, y in zip((list(knees.get(b, [])) + [0] * 6)[:6], (list(settled.get(b, [])) + [0] * 6)[:6])] for b in {**knees, **settled}} | {"hind": [0, 0, rz]}      # noqa: E731
    settled = {**down, "body": [5, 0, 0, 0, low * .84, 0], "neck1": [2, 0, 0], "neck2": [0, 0, 0]}
    L, R, O = in_["hind_l"], in_["hind_r"], [0, 0, 0, 0]
    lift = lambda v: [v[0] / 2, 1.1, v[2] / 2, 14]                    # noqa: E731
    steps = [(.59, mix(.2, -3), {**fore, "hind_l": lift(L), "hind_r": O}), (.64, mix(.4, 0), {**fore, "hind_l": L, "hind_r": O}), (.69, mix(.6, 3), {**fore, "hind_l": L, "hind_r": lift(R)}), (.75, settled, {**fore, "hind_l": L, "hind_r": R})]
    keys = [(0,), (.12, {"body": [4, 0, 0, 0, -.8, 0], "neck1": [14, 0, 0], "neck3": [4, 0, 0], "head": [-6, 0, 0]}), (.28, {"body": [12, 0, 0, 0, -2.6, .2], "neck1": [-2, 0, 0], "neck2": [-6, 0, 0]}, half), (.42, knees, fore), (.54, knees, fore),
            *steps, (.88, down, in_), (1, down, in_)]
    k.once("kneel", keys, 3.0 * q ** .5)
    k.once("rise", [(round(1 - x[0], 2), *x[1:]) for x in reversed(keys)], 2.4 * q ** .5)
    for n, at in (("kneel", (-2, -1)), ("rise", (0, 1))):
        k.lies.append(n)
        for i in at:
            k.clips[n]["keys"][i]["lies"] = True
    # the whole neck laid out along the sand
    lie("sleep", {**down, "neck1": [31, 4, 0], "neck2": [12, 6, 0], "neck3": [32, 5, 0], "head": [-86, 5, 0], "ear_l": [-20, 0, -8], "ear_r": [-20, 0, 8]}, [osc("rib", "rz", .5), osc("rib", "rx", .4, .1), osc("ear_l", "ry", 10, .2, 2)], 6.0 * q ** .5)
    # it dies as it lies down every evening; then the neck falls over to one side, and the head turns up its throat
    over = {**down, "body": [0, 0, 5, .3, low, 0], "neck1": [32, 24, 0], "neck2": [17, 34, 8], "neck3": [44, 34, 20], "head": [-66, 16, 52], "jaw": [8, 4, 0], "ear_l": [-24, 0, 14], "ear_r": [-10, 0, -8], "tail0": [8, -10, 0]}
    jolt = {**over, "neck1": [27, 24, 0], "neck3": [36, 34, 14], "head": [-56, 16, 40]}
    k.once("dead", [(0,), (.16, {"body": [9, 0, 4, 0, -2.2, .2], "neck1": [12, 0, 0], "neck3": [8, 0, 0], "head": [6, 0, 0]}, half), (.27, {**knees, "neck1": [4, 0, 0], "neck3": [14, 0, 0], "head": [14, 0, 0]}, fore),
                    (.46, {**down, "neck1": [-14, 6, 0], "neck2": [-8, 8, 0], "head": [8, 0, 0]}, in_), (.68, over, in_), (.76, jolt, in_), (.86, over, in_), (1, over, in_)], 2.6 * q ** .5)
    for z in k.clips["dead"]["keys"][3:]:
        z["lies"] = True
    k.lies.append("dead")
    k.own_death = True


SPECIES = {"camel": camel, "camel_young": lambda: camel(True)}
