# PARKED 12-23, not judged: body, coats and all nine clips run without a WRONG line, adult and young; still to do: the mouth stands open, the coat is too speckled (plates wanted), the young was never looked at. Not registered: put WHEN_DONE into SPECIES.
"""The thorn-neck of the savanna (`giraffe_like`): a long neck on stilts, dark as burnt clay, its plates drawn out on the flank like
flames and its legs barred; two horns swept back, a boss of bone on the brow, a stiff mane from the poll to the withers. It strips the
thorn trees with a tongue as long as a hand and arm. It goes with both legs of a side together. To drink it must spread its fore legs and
let its head all the way down, and it is never more afraid than then. `threat`: the neck is swung like a hammer."""
from make_wild import Beast, about, bring, osc, topple

NECK = ("neck1", "neck2", "neck3", "neck4", "neck5")


def giraffe(young=False):
    k = Beast("giraffe_like_young", "A thorn-neck calf: all legs, a short neck, horns like two tufts laid flat.", 1.1, .46) if young else \
        Beast("giraffe_like", "A thorn-neck: a long barred beast that strips the thorn trees, dark plates like flames, horns swept back.", .75)
    nk, ln, f, hs = (.74, .84, .86, 1.22) if young else (1, 1, 1, 1)
    h = hs
    Z = lambda z: z * ln                                               # noqa: E731
    k.colors.update({"coat": "#5d3b28", "deep": "#3a251b", "light": "#7b5338", "net": "#b79a6e", "pale": "#c4ad86", "mane": "#2c1d17", "horn": "#4d3a2f", "tip": "#1c1512", "hoof": "#2b2320", "skin": "#4a3a34", "maw": "#5b2f2e", "tongue": "#3c3042", "inner": "#8a6d58", "eye": "#0e0907"})
    if young:
        k.colors.update({"coat": "#7a5236", "deep": "#553827", "light": "#96694a", "net": "#c7ac80", "mane": "#4a3020"})
    k.mats.update({"mane": {"kind": "hair", "color": "mane"}, "ear": {"kind": "coat", "color": "coat"}, "horn": {"kind": "coat", "color": "horn"}, "hoof": {"kind": "matte", "color": "hoof"}, "maw": {"kind": "matte", "color": "maw"}, "tongue": {"kind": "matte", "color": "tongue"}})
    k.finish["mane"] = {"grain": .24, "streak": 4, "top": .10, "under": .16, "edge": .04}
    N = lambda y, z: (41 + (y - 41) * nk, Z(11) + (z - 11) * nk)       # noqa: E731
    joints = [N(43.5, 11.5), N(49.5, 14.2), N(55.5, 16.4), N(61.5, 18.4), N(66.8, 19.8)]
    HD = N(70.6, 21.0)
    T = [(39.5, Z(-14.6)), (32.5, Z(-14.6) - 1.8), (25.5, Z(-14.6) - 2.2)]
    k.frame4([(37.5, Z(-10)), (37, Z(-5)), (37, 0), (38, Z(5)), (39.5, Z(9))], joints[:2], HD, (-1.2 * h, .2 * h), (2.2 * h, 1.7 * h, -1.4 * h), T)
    i = next(i for i, b in enumerate(k.bones) if b["name"] == "head")
    k.bones[i]["parent"] = "neck5"
    for j, q in enumerate(joints[2:]):
        k.bones.insert(i + j, {"name": NECK[j + 2], "parent": NECK[j + 1], "at": [0, round(q[0], 3), round(q[1], 3)]})
        k.at[NECK[j + 2]] = [0, q[0], q[1]]
    k.path("torso", "coat", [(35.5, Z(-16.0), 2.4 * f, 3.6 * f, "hind"), (35.0, Z(-14.0), 4.9 * f, 6.6 * f, "hind", {"top": .8}), (34.8, Z(-10), 6.3 * f, 8.2 * f, "hind", {"top": .66}), (34.7, Z(-5), 6.7 * f, 8.8 * f, "loin", {"top": .60}), (35.2, 0, 7.0 * f, 9.6 * f, "body", {"top": .56}),
                             (36.4, Z(5), 6.8 * f, 10.6 * f, "rib", {"top": .52}), (38.2, Z(9), 5.7 * f, 10.2 * f, "chest", {"top": .50}), (39.4, Z(12.4), 4.1 * f, 7.6 * f, "chest", {"top": .60})], c=2.2)
    k.path("neck", "coat", [(37.5, Z(8.5), 4.6 * f, 9.0 * f, "chest", {"top": .6}), (*N(42.5, 11.6), 3.9 * f, 7.0 * f, "neck1", {"top": .62}), (*N(46.5, 13.2), 3.3 * f, 5.4 * f, "neck1", {"top": .66}), (*N(50.5, 14.7), 2.8 * f, 4.4 * f, "neck2", {"top": .7}), (*N(56, 16.7), 2.4 * f, 3.6 * f, "neck3", {"top": .74}), (*N(61.5, 18.5), 2.1 * f, 3.0 * f, "neck4", {"top": .78}),
                            (*N(66.5, 19.9), 2.0 * h, 2.6 * h, "neck5", {"top": .8}), (HD[0] + .2, HD[1] + .2, 1.9 * h, 2.4 * h, "head", {"top": .8})], c=1.1, caps=[False, False])
    k.on("head", "coat", "head", None, [(-2.6 * h, .1 * h, 1.5 * h, 2.0 * h), (-.2 * h, .7 * h, 2.5 * h, 2.6 * h, {"top": .8}), (2.6 * h, .5 * h, 2.45 * h, 2.35 * h, {"top": .74}), (5.6 * h, -.35 * h, 1.65 * h, 1.7 * h, {"top": .72}), (8.4 * h, -.95 * h, 1.3 * h, 1.3 * h, {"top": .8}), (10.6 * h, -1.25 * h, 1.4 * h, 1.15 * h, {"top": .8}), (11.8 * h, -1.65 * h, .9 * h, .7 * h)], at=[0, *HD], c=.7 * h, dir=-22)
    k.on("chin", "coat", "jaw", "head", [(-1.4 * h, -1.0 * h, 1.6 * h, 1.1 * h), (1.0 * h, -1.7 * h, 1.75 * h, 1.05 * h), (4.6 * h, -2.25 * h, 1.2 * h, .75 * h), (8.4 * h, -2.5 * h, 1.0 * h, .62 * h), (10.8 * h, -2.55 * h, .75 * h, .45 * h)], c=.35 * h)
    k.on("mouth", "maw", "jaw", "head", [(2.0 * h, -1.55 * h, 1.1 * h, .16 * h), (10.2 * h, -2.13 * h, .75 * h, .12 * h)])
    k.bones.append({"name": "tongue", "parent": "jaw", "on": "head", "at": [0, round(-2.2 * h, 3), round(7.0 * h, 3)]})
    k.on("tongue", "tongue", "tongue", "head", [(2.4 * h, -2.14 * h, .5 * h, .18 * h), (7.4 * h, -2.2 * h, .52 * h, .18 * h), (9.6 * h, -2.24 * h, .24 * h, .12 * h)])
    k.on("boss", "coat", "head", "head", [(1.2 * h, 2.4 * h, .7 * h, .5 * h), (2.9 * h, 2.9 * h, 1.15 * h, .95 * h), (4.8 * h, 1.7 * h, .7 * h, .55 * h)], c=.3 * h)
    if young:
        k.tube("horn_l", "horn", "head", [[1.1 * h, 2.6 * h, -.4 * h, .6 * h, .55 * h], [1.5 * h, 3.3 * h, -2.0 * h, .5 * h, .45 * h], [1.7 * h, 3.4 * h, -3.4 * h, .2 * h, .2 * h]], on="head")
    else:
        k.on("horn_l", "horn", "head", "head", [(-7.6, 6.9, .28, .30, {"x": 1.0}), (-6.4, 6.6, .62, .62, {"x": .95}), (-4.2, 5.7, .66, .68, {"x": .7}), (-2.0, 4.2, .80, .85, {"x": .3}), (-.2, 2.3, .95, 1.0, {"x": 0})], at=[1.3, 0, 0], c=.3)
    k.on("ear_l", "ear", "ear_l", "head", [(-.3 * h, 0, .5 * h, .28 * h), (1.5 * h, 0, .95 * h, .24 * h), (3.2 * h, 0, .55 * h, .16 * h), (4.0 * h, 0, .12 * h, .08 * h)], at=[2.2 * h, 1.7 * h, -1.4 * h], dir=100, rot=[0, 0, -62], c=.16 * h)
    k.eye([2.25 * h, .75 * h, 2.9 * h], .55 * h, .42 * h, .28 * h, glint=9)
    k.paint.pop()
    k.on("lid_l", "coat", "head", "head", [(1.7 * h, 1.25 * h, .3 * h, .22 * h), (2.9 * h, 1.45 * h, .5 * h, .32 * h), (4.1 * h, 1.15 * h, .25 * h, .2 * h)], at=[2.1 * h, 0, 0])
    # the mane: a brush, highest on the withers
    M = lambda y, z, up: (N(y, z)[0] + up * .32 * f, N(y, z)[1] - up * .95 * f)      # noqa: E731  behind the neck's middle line
    k.path("mane", "mane", [(47.2 if not young else 46.0, Z(3.5), .25, .5, "chest"), (*M(45.5, 10.0, 6.6), .55 * f, 1.9 * f, "chest", {"top": .3}), (*M(50.0, 14.4, 5.4), .55 * f, 1.8 * f, "neck2", {"top": .3}), (*M(55.7, 16.6, 4.3), .5 * f, 1.6 * f, "neck3", {"top": .3}), (*M(61.5, 18.5, 3.6), .5 * f, 1.5 * f, "neck4", {"top": .3}), (*M(66.5, 19.9, 3.1), .45 * h, 1.3 * h, "neck5", {"top": .3}), (HD[0] + 2.3 * h, HD[1] - 1.8 * h, .3 * h, .6 * h, "head")])
    x, z = 4.2 * f, Z(9)
    F = [(3.7 * f, 37.0, z), (4.9 * f, 29.0, z - 2.4), (x, 15.6, z - .5), (x, 3.3, z - 1.1), (x, 0, z)]
    k.limb("fore_l", "chest", F, [34, -62, 60], [(0, -.2, 1.6 * f, 3.8 * f, 0, -.8), (0, .3, 2.5 * f, 4.3 * f), (0, .75, 2.4 * f, 3.2 * f), (1, .12, 1.9 * f, 2.5 * f), (1, .5, 1.45 * f, 1.75 * f), (1, .9, 1.45 * f, 1.55 * f), (2, .06, 1.5 * f, 1.6 * f), (2, .25, 1.05 * f, 1.1 * f), (2, .82, 1.0 * f, 1.1 * f), (3, .1, 1.35 * f, 1.4 * f), (3, .5, 1.15 * f, 1.25 * f)], c=.55, glide=.32)
    z = Z(-10)
    H = [(3.6 * f, 36.5, z), (5.0 * f, 26.5, z + 3.6), (x, 15.2, z - 3.0), (x, 3.2, z - 1.6), (x, 0, z - .5)]
    k.limb("hind_l", "hind", H, [-34, 60, -68], [(0, -.15, 1.8 * f, 4.4 * f, 0, -.9), (0, .35, 2.9 * f, 5.0 * f, -.4), (0, 1.0, 2.2 * f, 3.0 * f), (1, .5, 1.45 * f, 2.0 * f), (1, .95, 1.25 * f, 1.75 * f), (2, .1, 1.25 * f, 1.6 * f), (2, .35, .98 * f, 1.15 * f), (2, .85, .98 * f, 1.1 * f), (3, .1, 1.3 * f, 1.35 * f), (3, .5, 1.1 * f, 1.2 * f)], c=.55, glide=.28)
    for n, q in (("fore", F[-1]), ("hind", H[-1])):                    # the split hoof
        for i, s in enumerate((-1, 1)):
            k.along("%shoof%d_l" % (n, i), "hoof", "%s_l3" % n, [(q[2] - 1.5 * f, q[0] + s * .72 * f, .85 * f, .62 * f, .85 * f), (q[2] + .6 * f, q[0] + s * .76 * f, .95 * f, .72 * f, .95 * f), (q[2] + 2.2 * f, q[0] + s * .62 * f, .42 * f, .42 * f, .42 * f)], c=.2)
    k.path("tail", "coat", [(T[0][0] - .8, T[0][1] + 1.6, .9, .8, "tail0"), (T[0][0] - 2.2, T[0][1] - .9, .75, .7, "tail0"), (*T[1], .5, .5, "tail1"), (*T[2], .36, .36, "tail2")])
    k.path("tuft", "mane", [(T[2][0] + 1.0, T[2][1], .3, .4, "tail2"), (T[2][0] - 3.2, T[2][1] - .1, .75, .85, "tail2"), (T[2][0] - 8.0, T[2][1] + .3, .5, .6, "tail2"), (T[2][0] - 11.0, T[2][1] + .5, .12, .15, "tail2")])
    paint(k, HD, h, young, Z)
    k.coats = {"wild": {}}
    if not young:
        k.coats["clay"] = {"colors": {"coat": "#7a4a2f", "deep": "#4f2f20", "light": "#965f3d", "net": "#cdb184"}}
        k.coats["soot"] = {"colors": {"coat": "#3f302a", "deep": "#28201d", "light": "#574439", "net": "#9a8766", "pale": "#a8957a"}}
    k.life["look"] = [["neck3", .15, .1, 0], ["neck5", .35, .3, 0], ["head", .5, .5, 0]]
    k.life["ears_flat"] = [-30, 0, 20]
    k.look = {"rim": .3, "eye_shine": .4}
    motion(k, young, HD, h)
    return k


def paint(k, HD, h, young, Z):
    all_ = ["torso", "neck", "fore_*", "hind_*", "head", "chin"]
    k.tint("light", .5, all_, spots={"scale": 2.0, "min": .58, "seed": 7})
    k.tint("deep", .55, all_, spots={"scale": 2.6, "min": .56, "seed": 17})
    # pale seams between dark plates: long tongues on the trunk, smaller ones up the neck, bars across the legs
    k.tint("net", .85, ["torso"], spots={"kind": "cells", "scale": 3.4, "max": .40, "min": -1, "seed": 3, "stretch": [1, 2.7, 1]})
    k.tint("net", .85, ["neck"], spots={"kind": "cells", "scale": 2.7, "max": .39, "min": -1, "seed": 5, "stretch": [1, 1.8, 1]})
    k.tint("net", .80, ["fore_*", "hind_*"], y=[17, 99], spots={"kind": "cells", "scale": 2.4, "max": .37, "min": -1, "seed": 9, "stretch": [1.6, 1.4, 1.6]})
    for i, y in enumerate((5.4, 8.0, 10.8, 13.6, 17.2, 20.4)):
        k.tint("pale", .85, ["fore_*", "hind_*"], y=[y, y + 1.15], soft=.25, spots={"scale": 1.6, "min": .34, "seed": 60 + i})
    k.tint("pale", .45, ["torso"], n=[0, -1, 0], nmin=.3, soft=.7, spots={"scale": 1.6, "min": .42, "seed": 44})
    k.tint("deep", .7, ["torso", "neck"], n=[0, 1, 0], nmin=.75, soft=.3)
    k.tint("pale", .65, ["chin", "head"], ball={"at": [0, HD[0] - 5.0 * h, HD[1] + 7.6 * h], "r": [3.4 * h, 2.6 * h, 4.4 * h]}, soft=1.2)
    k.tint("skin", .85, ["head", "chin"], ball={"at": [0, HD[0] - 5.6 * h, HD[1] + 10.6 * h], "r": [2.2 * h, 1.7 * h, 1.8 * h]}, soft=.7)
    k.tint("deep", .8, ["head", "boss"], n=[0, 1, 0], nmin=.35, soft=.5)
    k.tint("tip", .85, ["horn_*"], space="part", z=[-99, -4.8 * h if not young else -2.6 * h], soft=1.0)
    k.tint("inner", .75, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .55 * h])
    k.tint("coat", .5, ["mane", "tuft"], spots={"scale": .8, "min": .60, "seed": 12, "stretch": [.6, 3, .6]})


def motion(k, young, HD, h):
    q = .62 if young else 1.0
    ears = [osc("ear_l", "ry", 16, 0, 3), osc("ear_r", "ry", 16, .35, 2)]
    tail = [osc("tail0", "rz", 7, 0, 2), osc("tail1", "rz", 11, .12, 2), osc("tail2", "rz", 14, .24, 2)]
    cud = [osc("jaw", "ry", 6, 0, 5), osc("jaw", "rx", 1.4, .25, 5)]
    bend = lambda *a: {n: [v, 0, 0] for n, v in zip(NECK, a)}          # noqa: E731
    k.loop("stand", {"jaw": [1, 0, 0]}, [osc("rib", "rx", .5, 0, 2), osc("body", "x", .4)] + [osc(n, "rx", .8, round(.1 + .05 * i, 2)) for i, n in enumerate(NECK)] + [osc("neck3", "ry", 5, .2), osc("neck5", "ry", 7, .28), osc("head", "ry", 5, .35), osc("head", "rx", 2, .1, 2)] + cud + ears + tail, 6.4 * q ** .5)
    # a striding pace: the legs of one side together, it leans over to the other, and the neck rows fore and aft

    def row(s, k2=2):
        return [osc("body", "rz", 2.4 * s, .04), osc("body", "x", 1.0 * s, .54), osc("body", "y", .45 * s, .30, 2), osc("hind", "rz", 2.2 * s, .97), osc("hind", "ry", 3 * s), osc("chest", "rz", -1.6 * s, .07),
                *[osc(n, "rx", round(a * s, 2), round(.52 + .035 * i, 3), k2) for i, (n, a) in enumerate(zip(NECK, (2.6, 1.6, 1.2, 1.0, .8)))], osc("head", "rx", -4.6 * s, .60, k2), *[osc(n, "rz", -.7 * s, round(.05 + .03 * i, 2)) for i, n in enumerate(NECK)]]
    k.gait("walk", 3.1, 2.05 * q, .62, 2.9, {"hind_l": 0.0, "fore_l": .11, "hind_r": .5, "fore_r": .61}, {**bend(4, 2, 1, 0, 0), "head": [-5, 0, 0]}, row(1) + ears + tail, tuck=26)
    k.gait("run", 4.6, .84 * q ** .9, .36, 4.4, {"hind_l": 0.0, "fore_l": .05, "hind_r": .5, "fore_r": .55}, {"body": [1, 0, 0, 0, -.6, 0], **bend(13, 5, 2, 0, -2), "head": [-14, 0, 0], "tail0": [46, 0, 0], "tail1": [20, 0, 0], "ear_l": [-24, 0, 12], "ear_r": [-24, 0, -12]}, row(1.5) + [osc("body", "y", .8, .30, 2), osc("tail1", "rz", 10, .1, 2)], tuck=42)
    # at the thorn tree: the head goes in among the thorns, the tongue is thrown round a twig, and the leaves are drawn off backwards
    st = {"fore_l": [0, 0, 1.6], "fore_r": [0, 0, -1.2]}
    B = lambda t, n, hd, ry=0.0, jaw=1.0, tg=0.0, tr=0.0: {"t": t, "pose": {**{b: [v, round(ry * .3, 1), 0] for b, v in zip(NECK, n)}, "head": [hd, ry, 0], "jaw": [jaw, 0, 0], "tongue": [tr, 0, 0, 0, 0, tg * h]}, "feet": st}      # noqa: E731
    up, far, back = (-2, -3, -3, -2, 0), (3, 0, -2, -3, -4), (-5, -4, -3, 0, 3)
    k.clips["graze"] = {"cycle_s": round(5.6 * q ** .6, 2), "keys": [B(0, up, -8), B(.09, far, -20, 9, 5), B(.15, far, -22, 9, 12, 5.5, -12), B(.21, far, -21, 6, 9, 6.0, 26), B(.27, back, -6, 3, 4, 3.0, 20), B(.33, back, -2, 0, 1), B(.39, up, -6, -3, 8), B(.44, up, -6, -3, 1), B(.51, far, -18, -10, 5), B(.57, far, -22, -11, 12, 5.5, -10), B(.63, far, -20, -9, 9, 6.0, 26), B(.69, back, -5, -5, 4, 3.0, 18), B(.75, back, -2, -2, 1), B(.81, up, -7, 0, 8), B(.87, up, -7, 0, 1), B(.93, up, -7, 0, 8), B(1, up, -8)],
                        "osc": ears + tail}
    # the fore legs go apart and forward, and the whole height of it is let down
    down = about(k, (36.5, k.at["hind"][2]), 17, -3.6)
    k.loop("drink", {"body": down, "chest": [4, 0, 0], "neck1": [46, 0, 0], "neck2": [24, 0, 0], "neck3": [14, 0, 0], "neck4": [8, 0, 0], "neck5": [2, 0, 0], "head": [-86, 0, 0]}, [osc("jaw", "rx", 4, 0, 5), osc("head", "rx", .8, 0, 5), osc("neck3", "rx", .5, .1, 5)] + ears + tail, 4.4 * q ** .5,
           feet={"fore_l": [13.5, 0, 7.5], "fore_r": [-13.5, 0, 6]})
    muzzle = (0, HD[0] - 7.4 * h, HD[1] + 9.6 * h)
    k.low = bring(k, "drink", "head", muzzle, .5, {"neck1": 6, "neck2": 4, "neck3": 2, "neck4": 1}, least=-8, most=6)
    k.loop("alert", {**bend(-6, -4, -3, -1, 0), "head": [12, 0, 0], "ear_l": [8, 26, 8], "ear_r": [8, -26, -8], "tail0": [10, 0, 0]}, [osc("neck5", "ry", 6), osc("head", "ry", 4, .1), osc("rib", "rx", .5, 0, 2), osc("ear_l", "ry", 7, .2, 2), osc("tail1", "rz", 5)], 4.6 * q ** .5, feet={"fore_l": [0, 0, 1.4], "fore_r": [0, 0, -.6]})
    # the hammer: it sets its legs apart, lays its neck out to one side, and swings it through with all the weight of the skull
    flat = {"ear_l": [-26, 0, 14], "ear_r": [-26, 0, -14]}
    wide = {"fore_l": [3.2, 0, 1.5], "fore_r": [-3.2, 0, .5], "hind_l": [1.6, 0, 0], "hind_r": [-1.6, 0, 0]}
    S = lambda t, lean, rx, twist, hd, by=0.0: {"t": t, "pose": {**flat, "body": [0, 0, round(-by * 2.2, 1), round(by * .9, 1), -.8, 0], "chest": [0, 0, round(lean * .08, 1)], **{b: [r_, round(twist * .2, 1), round(lean * w, 1)] for b, r_, w in zip(NECK, rx, (.22, .22, .21, .19, .16))}, "head": [hd, round(twist * .5, 1), round(lean * .25, 1)], "tail0": [20, 0, 0]}, "feet": wide}      # noqa: E731
    hi, lo = (-5, -3, -2, -1, 0), (14, 7, 4, 2, 0)
    k.clips["threat"] = {"cycle_s": round(4.6 * q ** .5, 2), "keys": [S(0, 0, hi, 0, 10), S(.10, 14, hi, -10, 8, .5), S(.22, 62, (4, 4, 3, 1, 0), -34, 4, 1), S(.30, 70, (6, 5, 3, 1, 0), -40, 2, 1), S(.36, 22, lo, -4, -6), S(.41, -40, lo, 30, -8, -1), S(.46, -66, (8, 6, 3, 1, 0), 44, 0, -1), S(.54, -48, (2, 2, 1, 0, 0), 24, 4, -.8),
                                                                      S(.64, -10, hi, 6, 10, -.2), S(.72, 5, hi, -12, 12), S(.80, -4, hi, 12, 12), S(.88, 3, hi, -8, 12), S(1, 0, hi, 0, 10)]}
    rest(k, young, q, ears)
    topple(k, {"body": [0, 0, 84, 0, -26, 0], "chest": [2, -2, 0], "neck1": [6, -3, -4], "neck2": [4, -2, -4], "neck3": [2, 0, -3], "neck4": [2, 0, -3], "neck5": [2, 0, -3], "head": [16, -6, -4], "jaw": [8, 0, 0], "tongue": [6, 0, 0, 0, 0, 2.6 * h], "tail0": [6, 0, 0], "ear_l": [-10, 0, 10]},
           {"fore_l": [-.1, 1.4, 5.0, 20], "fore_r": [.1, 5.0, -4.0, 26], "hind_l": [-.1, 1.4, 2.0, 20], "hind_r": [.1, 4.4, -6.0, 24]}, 2.3 if not young else 1.2,
           kneel={"body": [9, 0, 8, 0, -7.5, 0], "neck1": [-10, 4, 4], "neck2": [-6, 4, 4], "neck3": [4, 0, 4], "neck4": [8, 0, 3], "neck5": [8, 0, 2], "head": [18, 0, 0]}, sink=-8)
    k.clips["dead"]["keys"].insert(2, {"t": .45, "pose": {"body": [8, 0, 40, 0, -13.5, 0], "neck1": [-4, 3, 2], "neck2": [-2, 2, 2], "neck3": [3, 0, 2], "neck4": [5, 0, 1], "neck5": [5, 0, 0], "head": [18, 0, 0]}, "feet": {"fore_l": [0, .8, 2, 8], "fore_r": [0, 7.0, -3, 16], "hind_l": [0, .8, 1, 8], "hind_r": [0, 4.0, -3, 12]}, "attach": .5})
    k.clips["dead"]["_down"] = 3
    k.track = {"prints": {"fore": ["..#..#..", ".##..##.", ".##..##.", "###..###", "###..###", "###..###", "###..###", ".##..##."], "hind": ["..#..#..", ".##..##.", ".##..##.", "###..###", "###..###", ".##..##."]}, "cell_m": .035 if not young else .015, "stride_m": 3.1 if not young else 1.42, "gauge_m": .42 if not young else .18,
               "order": "both feet of the left side, then both of the right, a man's length apart", "doc": "A split oval as long as a forearm. At the water the two fore prints stand far apart, and deep: it stood there longer than it liked."}


def rest(k, young, q, ears):
    """It lies on its folded legs with the neck still up; only the head nods. It sleeps so for minutes, not for hours."""
    s = 2.76
    low = -25.6
    fy, fz, fp, hz = 4.6, -17.0, 190, 11.5
    in_ = {"fore_l": [.4, fy, fz, fp], "fore_r": [-.4, fy, fz, fp], "hind_l": [2.6, 0, hz, 0], "hind_r": [-2.6, 0, hz, 0]}
    k.loop("sleep", {"fore_l0": [0, 0, 0, 0, 0, 2 * s], "fore_r0": [0, 0, 0, 0, 0, 2 * s], "hind_l0": [0, 0, 0, 0, 0, -1.2 * s], "hind_r0": [0, 0, 0, 0, 0, -1.2 * s], "body": [0, 0, 0, 0, low, 0], "neck1": [-4, 8, 0], "neck2": [-6, 12, 0], "neck3": [2, 14, 0], "neck4": [14, 14, 0], "neck5": [22, 10, 0], "head": [18, 8, 0], "tail0": [16, 14, 0], "ear_l": [-16, 0, 14], "ear_r": [-16, 0, -14]},
           [osc("rib", "rz", .6), osc("rib", "rx", .5, .1), osc("neck4", "rx", 2.4, .2), osc("head", "rx", 3, .28), osc("ear_l", "ry", 10, .3, 2)], 7.0 * q ** .5)
    k.clips["sleep"]["keys"] = [{"t": 0, "feet": dict(in_), "lies": True}, {"t": 1, "feet": dict(in_), "lies": True}]
    k.lies.append("sleep")


WHEN_DONE = {"giraffe_like": giraffe, "giraffe_like_young": lambda: giraffe(True)}
SPECIES = {}
