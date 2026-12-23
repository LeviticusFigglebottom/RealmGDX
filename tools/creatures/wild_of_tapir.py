"""The tapir: a barrel on short legs, higher behind than before, a stiff low mane, and a snout that hangs and feels about by
itself (bones `trunk0`, `trunk1`). It goes with its nose to the ground as if it had dropped something. `swim`: y = 0 is the
water line; it walks the river's floor with only its snout and ears out. The young are dashed and dotted with cream."""
from make_wild import Beast, osc, topple


def tapir(young=False):
    k = Beast("tapir_young", "A tapir calf: dashed and dotted like light through leaves, a stub of a trunk.", .42, .46) if young else \
        Beast("tapir", "A tapir: a dark barrel higher behind than before, a stiff mane, a drooping, feeling snout.", .46)
    hs, lg, ln, fat = (1.24, .97, .84, .94) if young else (1, 1, 1, 1)
    f = fat
    y0 = 11 * (lg - 1)
    Y = lambda y: y + y0                                              # noqa: E731
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#40352e", "deep": "#241e1b", "light": "#665648", "ash": "#8d7f70", "points": "#2a2320", "skin": "#4c3d38", "hoof": "#1a1614", "rim": "#cfc6b2", "inner": "#5c4a42", "eye": "#0f0a08", "stripe": "#cbb68f", "maw": "#5e302c", "tongue": "#85544e"})
    if young:
        k.colors.update({"coat": "#5e4632", "deep": "#3a2b20", "light": "#7c6046", "points": "#44342a"})
    k.mats.update({"leg": {"kind": "coat", "color": "points"}, "mane": {"kind": "hair", "color": "deep"}, "ear": {"kind": "coat", "color": "coat"}, "skin": {"kind": "matte", "color": "skin"}, "hoof": {"kind": "matte", "color": "hoof"}, "maw": {"kind": "matte", "color": "maw"}, "tongue": {"kind": "matte", "color": "tongue"}})
    HD = (Y(12.0), Z(8.4) + 4.4)
    T = [(Y(11.6), Z(-11.0)), (Y(10.6), Z(-11.0) - 1.0)]
    k.frame4([(Y(10.3), Z(-7.2)), (Y(10.1), Z(-3.6)), (Y(10.0), 0), (Y(10.2), Z(3.6)), (Y(10.5), Z(6.6))], [(Y(11.0), Z(8.4) + .6), (Y(11.6), Z(8.4) + 2.4)], HD, (-1.1 * hs, .8 * hs), (1.15 * hs, 1.75 * hs, -.2 * hs), T)
    h = hs
    A = (lambda s: s if s < 3 else 3 + (s - 3) * .74) if young else (lambda s: s)
    k.bones.append({"name": "trunk0", "parent": "head", "on": "head", "at": [0, round(-.35 * h, 3), round(A(4.5) * h, 3)]})
    k.bones.append({"name": "trunk1", "parent": "trunk0", "on": "head", "at": [0, round(-.75 * h, 3), round(A(5.75) * h, 3)]})
    k.path("torso", "coat", [(Y(10.9), Z(-11.6), 1.7 * f, 2.1 * f, "hind"), (Y(10.6), Z(-10.2), 3.0 * f, 3.7 * f, "hind"), (Y(10.2), Z(-7.0), 3.7 * f, 4.75 * f, "hind", {"top": .84}), (Y(9.8), Z(-3.0), 3.85 * f, 4.75 * f, "loin", {"top": .84}), (Y(9.5), Z(.5), 4.05 * f, 4.8 * f, "body", {"top": .84}),
                             (Y(9.8), Z(4.0), 3.8 * f, 4.6 * f, "rib", {"top": .8}), (Y(10.3), Z(6.8), 3.2 * f, 4.15 * f, "chest", {"top": .76}), (Y(10.8), Z(8.6), 2.4 * f, 3.4 * f, "chest", {"top": .76})], c=1.35)
    k.path("neck", "coat", [(Y(10.6), Z(7.0), 2.9 * f, 4.0 * f, "chest", {"top": .72}), (Y(11.2), Z(8.4) + 1.0, 2.5 * f, 3.4 * f, "neck1", {"top": .66}), (Y(11.7), Z(8.4) + 2.8, 2.1 * h, 2.8 * h, "neck2", {"top": .66}), (HD[0], HD[1] + .2, 1.65 * h, 2.05 * h, "head", {"top": .72})], c=.8, caps=[False, False])
    k.on("head", "coat", "head", None, [(-1.2 * h, .2 * h, 1.35 * h, 1.75 * h), (.2 * h, .4 * h, 1.7 * h, 2.0 * h), (1.8 * h, .15 * h, 1.55 * h, 1.7 * h), (A(3.4) * h, -.35 * h, 1.1 * h, 1.25 * h), (A(4.7) * h, -.75 * h, .82 * h, .86 * h), (A(5.2) * h, -.85 * h, .55 * h, .6 * h)], at=[0, *HD], c=.55 * h, dir=-18)
    k.on("chin", "coat", "jaw", "head", [(.5 * h, -1.5 * h, 1.1 * h, .62 * h), (1.9 * h, -1.68 * h, .95 * h, .60 * h), (2.8 * h, -1.72 * h, .74 * h, .52 * h), (3.25 * h, -1.66 * h, .5 * h, .36 * h)])
    k.on("mouth", "maw", "head", "head", [(1.6 * h, -1.22 * h, .8 * h, .12), (3.2 * h, -1.32 * h, .5 * h, .1)])
    k.on("tongue", "tongue", "jaw", "head", [(.8 * h, -1.12 * h, .5 * h, .14 * h), (2.4 * h, -1.16 * h, .46 * h, .13 * h), (2.95 * h, -1.22 * h, .3 * h, .1 * h)])
    k.tube("trunk", "coat", None, [[0, .05 * h, A(3.6) * h, .92 * h, .95 * h], [0, -.25 * h, A(4.8) * h, .78 * h, .76 * h], [0, -.66 * h, A(5.7) * h, .66 * h, .62 * h], [0, -1.12 * h, A(6.2) * h, .60 * h, .52 * h], [0, -1.62 * h, A(6.42) * h, .54 * h, .42 * h]], bones=["head", "trunk0", "trunk0", "trunk1", "trunk1"], on="head")
    k.on("ear_l", "ear", "ear_l", "head", [(-.3 * h, 0, .55 * h, .24 * h), (.7 * h, 0, .72 * h, .22 * h), (1.45 * h, 0, .40 * h, .14 * h)], at=[1.15 * h, 1.7 * h, -.2 * h], dir=98, rot=[0, 0, -24], c=.18 * h)
    k.eye([1.52 * h, .45 * h, 1.6 * h], .20 * h, .20 * h, .14 * h, glint=9)
    k.paint.pop()
    F = [(2.2 * f, Y(9.4), Z(6.0)), (2.6 * f, 6.4 * lg, Z(6.0) - 1.3), (2.4 * f, 3.1 * lg, Z(6.0) - .4), (2.4 * f, .95, Z(6.0) - .5), (2.4 * f, 0, Z(6.0) - .05)]
    k.limb("fore_l", "chest", F, [22, -58, 44], [(0, -.32, 1.3 * f, 2.2 * f), (0, .35, 1.65 * f, 2.5 * f), (0, 1.0, 1.3 * f, 1.6 * f), (1, .55, 1.05 * f, 1.2 * f), (1, 1.0, .95 * f, 1.02 * f), (2, .5, .80 * f, .86 * f), (3, .1, .86 * f, .85 * f)], c=.4, glide=.35)
    H = [(2.2 * f, Y(9.6), Z(-7.4)), (2.7 * f, 6.2 * lg, Z(-7.4) + 1.8), (2.4 * f, 3.6 * lg, Z(-7.4) - 1.4), (2.4 * f, .95, Z(-7.4) - .5), (2.4 * f, 0, Z(-7.4))]
    k.limb("hind_l", "hind", H, [-34, 64, -46], [(0, -.25, 1.5 * f, 2.7 * f), (0, .32, 1.95 * f, 3.1 * f, -.2), (0, 1.0, 1.4 * f, 1.75 * f), (1, .55, 1.0 * f, 1.25 * f), (1, 1.0, .86 * f, 1.0 * f), (2, .5, .74 * f, .82 * f), (3, .1, .80 * f, .8 * f)], c=.4, glide=.28)
    k.paw("fore_l", 1.15 * f, .75, 2.4, 4, mat="leg", spread=.30, heel=.42, claw=.45, claw_mat="hoof")
    k.paw("hind_l", 1.05 * f, .75, 2.4, 3, mat="leg", spread=.30, heel=.42, claw=.45, claw_mat="hoof")
    k.path("tail", "coat", [(T[0][0] + .2, T[0][1] + .5, .5, .5, "tail0"), (T[0][0] - .5, T[0][1] - .5, .4, .4, "tail0"), (T[1][0] - .9, T[1][1] - .3, .16, .16, "tail1")])
    if not young:                                                     # the crest of the nape runs down between the ears
        k.path("mane", "mane", [(Y(14.2), Z(5.4), .2, .4, "chest"), (Y(14.3), Z(7.4), .4, .9, "chest", {"top": .4}), (Y(14.4), Z(8.4) + 1.2, .42, 1.1, "neck1", {"top": .4}), (Y(14.3), Z(8.4) + 3.0, .40, 1.0, "neck2", {"top": .4}), (Y(13.9), HD[1] + .6, .2, .5, "head")])
    all_ = ["torso", "neck", "head", "fore_*", "hind_*", "trunk"]
    k.tint("light", .5, all_, spots={"scale": 1.5, "min": .60, "seed": 5})
    k.tint("deep", .55, all_, spots={"scale": 2.2, "min": .58, "seed": 18})
    k.tint("light", .35, ["torso", "neck"], n=[0, 1, 0], nmin=.5, soft=.6)
    k.tint("points", .85, ["fore_*", "hind_*"], y=[-1, 6 * lg], soft=3.5)
    k.tint("ash", .6, ["head", "chin", "neck"], ball={"at": [0, HD[0] - 2.4 * h, HD[1] + .8 * h], "r": [3, 1.9 * h, 3.4 * h]}, soft=1.1)
    k.tint("skin", .6, ["trunk"], space="part", y=[-9, -1.2 * h], soft=.4)
    k.tint("inner", .8, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .45 * h])
    k.tint("rim", .95, ["ear_*"], space="part", z=[1.0 * h, 9])
    if young:
        for i, (lo, hi) in enumerate(((13.0, 13.7), (11.3, 12.0), (9.6, 10.3), (7.9, 8.6))):
            k.tint("stripe", .95, ["torso", "neck"], y=[Y(lo), Y(hi)], z=[Z(-11), Z(9.5)], spots={"scale": 1.3, "min": .42, "seed": 40 + i, "stretch": [.5, .5, 1.6]})
        k.tint("stripe", .9, ["fore_*", "hind_*"], y=[3.4, Y(12)], spots={"kind": "cells", "scale": 1.5, "min": .66, "seed": 8})
        k.tint("stripe", .5, ["torso"], n=[0, -1, 0], nmin=.5, soft=.4)
        k.tint("stripe", .6, ["chin"], soft=.3)
    k.coats = {"wild": {}}
    if not young:
        k.coats["grey"] = {"colors": {"coat": "#544d47", "deep": "#322d2a", "light": "#766d63", "ash": "#a0968a"}}
    k.life["ears_flat"] = [-30, 0, -20]
    k.look = {"rim": .3, "eye_shine": .5}
    motion(k, young, lg)
    return k


def motion(k, young, lg):
    feel = [osc("trunk0", "rx", 7, 0, 3), osc("trunk1", "rx", 13, .12, 3), osc("trunk0", "ry", 9, .1, 2), osc("trunk1", "ry", 12, .22, 2)]
    ears = [osc("ear_l", "ry", 18, 0, 2), osc("ear_r", "ry", 18, .3, 3)]
    k.loop("stand", {}, [osc("chest", "rx", .6), osc("neck1", "ry", 5, .1), osc("head", "ry", 6, .2)] + feel + ears, 4.6 if not young else 3.2)
    # nose down along the path, the high rump rolling behind
    k.gait("walk", 1.05, 1.15 if not young else .70, .64, 1.5, {"hind_l": 0.0, "fore_l": .22, "hind_r": .5, "fore_r": .72}, {"body": [2, 0, 0, 0, -.3, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [-4, 0, 0]},
           [osc("body", "y", .2, .3, 2), osc("hind", "rz", 5, .8), osc("hind", "ry", 6, .04), osc("body", "rz", 2, .8), osc("body", "x", .3, .8), osc("chest", "ry", -3, .05), osc("neck1", "rx", 3, .55, 2), osc("neck1", "ry", 7, .25)] + feel, tuck=26)
    # it goes through a thicket, not round it: head down, back round, a rocking bolt
    k.gait("run", 2.3, .48 if not young else .34, .29, 2.0, {"hind_l": 0.0, "hind_r": .13, "fore_l": .45, "fore_r": .58}, {"body": [3, 0, 0, 0, -.8, 0], "chest": [4, 0, 0], "neck1": [12, 0, 0], "head": [2, 0, 0], "ear_l": [-30, 0, -20], "ear_r": [-30, 0, 20], "trunk0": [-14, 0, 0], "trunk1": [-10, 0, 0]},
           [osc("body", "y", .85, .84), osc("body", "rx", 9, .50), osc("loin", "rx", -5, .90), osc("hind", "rx", -8, .90), osc("chest", "rx", 4, .84), osc("neck1", "rx", -7, .7), osc("head", "rx", -4, .62), osc("trunk1", "rx", 14, .3), osc("tail0", "rx", 18, .1)], tuck=44)
    # browsing: it reaches up, the snout goes out like a finger, hooks down a leaf and folds it in
    reach = {"body": [-5, 0, 0, 0, .1, 0], "chest": [-3, 0, 0], "neck1": [-12, 0, 0], "neck2": [-8, 0, 0], "head": [-6, 0, 0]}
    st = {"fore_l": [0, 0, 1.0], "fore_r": [0, 0, -.4]}
    b = lambda t, a, c, j=0.0, ry=0.0, up=0.0: {"t": t, "pose": {**reach, "neck1": [-12 - up, ry, 0], "head": [-6 - up, ry * .7, 0], "trunk0": [a, ry * .5, 0], "trunk1": [c, 0, 0], "jaw": [j, 0, 0]}, "feet": st}      # noqa: E731
    k.clips["graze"] = {"cycle_s": 4.2, "keys": [b(0, 0, 0), b(.10, -40, -44, 4, 10, 5), b(.17, -46, -20, 12, 12, 8), b(.24, 10, 46, 14, 8, 2), b(.31, 14, 40, 2, 2, -3), b(.40, 6, 14, 10), b(.49, 4, 10, 1), b(.58, 8, 14, 10, -4), b(.67, 2, 4, 1, -8), b(.76, -30, -36, 6, -10, 4), b(.84, 12, 46, 12, -4), b(.92, 6, 20, 2), b(1, 0, 0)]}
    k.loop("drink", {"body": [6, 0, 0, 0, -1.4 * lg, 0], "chest": [6, 0, 0], "neck1": [28, 0, 0], "neck2": [12, 0, 0], "head": [2, 0, 0], "trunk0": [-26, 0, 0], "trunk1": [-34, 0, 0]}, [osc("jaw", "rx", 4, 0, 4), osc("head", "rx", 1.4, 0, 4)] + ears, 3.2, feet={"fore_l": [.5, 0, 1.8], "fore_r": [-.5, 0, .9]})
    from make_wild import bring
    h = 1.24 if young else 1
    bring(k, "drink", "head", (0, k.at["head"][1] - 3.1 * h, k.at["head"][2] + 3.9 * h), .2, {"neck1": 9, "neck2": 6, "body": 1}, least=-4, most=4)
    # it has winded you: stock still, the snout turned up over its teeth
    k.loop("alert", {"body": [-3, 0, 0, 0, .1, 0], "neck1": [-16, 0, 0], "neck2": [-10, 0, 0], "head": [-2, 0, 0], "jaw": [5, 0, 0], "trunk0": [-52, 0, 0], "trunk1": [-58, 0, 0], "ear_l": [10, 14, 6], "ear_r": [10, -14, -6]}, [osc("trunk1", "rx", 9, 0, 6), osc("head", "rx", 1.5, 0, 3), osc("neck2", "ry", 4)], 3.2, feet={"fore_l": [0, 0, .9], "fore_r": [0, 0, -.2]})
    k.loop("sleep", {"body": [0, 0, 10, 0, -5.4, 0], "rib": [0, 6, 0], "chest": [4, 8, 0], "neck1": [2, 14, 0], "neck2": [2, 10, 0], "head": [2, 8, 4], "loin": [0, -4, 0], "hind": [0, -8, 0], "trunk0": [-10, 0, 0], "trunk1": [-20, 0, 0], "ear_l": [-18, 0, -10], "ear_r": [-18, 0, 10], "fore_l0": [0, 0, 0, 0, .9, -.4], "fore_r0": [0, 0, 0, 0, .9, -.4]},
           [osc("rib", "rz", 1.0), osc("rib", "rx", 1.0), osc("chest", "rx", .8, .05), osc("ear_l", "ry", 12, .2, 2), osc("trunk1", "rx", 5, .1, 2)], 5.4 if not young else 3.6, feet={"fore_l": [-.1, 5.2, 3.0], "fore_r": [.2, 5.2, 3.6], "hind_l": [.5, 5.2, 4.0], "hind_r": [-.4, 5.2, 3.6]}, attach=1)
    k.lies.append("sleep")
    # along the river's floor: the snout a reed, the ears two leaves
    k.gait("swim", 1.0, 1.5 if not young else .9, .56, 1.6, {"hind_l": 0, "fore_r": .08, "hind_r": .5, "fore_l": .58}, {"body": [-6, 0, 0, 0, -15.2 if not young else -14.4, 0], "neck1": [-14, 0, 0], "neck2": [-10, 0, 0], "head": [6, 0, 0], "trunk0": [-60, 0, 0], "trunk1": [-46, 0, 0]},
           [osc("body", "y", .25, 0, 2), osc("body", "rz", 2.5, .2), osc("hind", "ry", 5, .1), osc("chest", "ry", -4, .1), osc("trunk1", "rx", 6, 0, 2), osc("ear_l", "ry", 20, 0, 2), osc("ear_r", "ry", 20, .4, 2)], tuck=36)
    k.clips["swim"]["attach"] = 1
    k.under["swim"] = True
    if young:
        hop = {n: [0, 1.6, 0, 20] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
        k.clips["play"] = {"cycle_s": 1.7, "keys": [{"t": 0}, {"t": .15, "pose": {"body": [6, 0, 0, 0, -1.4, 0], "neck1": [10, 0, 0], "trunk0": [-20, 0, 0]}}, {"t": .30, "pose": {"body": [-9, 8, 5, 0, 1.6, 0], "neck1": [-10, 16, 0], "head": [-8, 10, 10], "trunk0": [-40, 0, 0], "trunk1": [-30, 0, 0]}, "feet": hop}, {"t": .45, "pose": {"body": [5, 4, 0, 0, -1.2, 0], "neck1": [8, 0, 0]}}, {"t": .64, "pose": {"body": [9, -8, -5, 0, 1.3, 0], "hind": [8, 0, 0], "neck1": [4, -16, 0], "head": [0, -10, -10], "trunk0": [20, 0, 0]}, "feet": hop}, {"t": .80, "pose": {"body": [4, 0, 0, 0, -1.0, 0], "neck1": [8, 0, 0]}}, {"t": 1}]}
    topple(k, {"body": [0, 0, 82, 0, -5, 0], "rib": [2, -2, 0], "chest": [3, -3, 0], "neck1": [6, -11, 0], "neck2": [4, -10, 0], "head": [6, -6, 4], "jaw": [7, 0, 0], "trunk0": [10, -8, 0], "trunk1": [14, -10, 0], "loin": [-3, 0, 0]},
           {"fore_l": [-.1, .6, 1.4, 30], "fore_r": [.1, 1.9, .2, 30], "hind_l": [-.1, .6, -.4, 30], "hind_r": [.1, 1.9, -1.6, 30]}, 1.1 if not young else .75, sink=-2.6)
    k.track = {"prints": {"fore": ["...##...", "...##...", ".#.##.#.", "##.##.##", "##.##.##", ".######.", "..####..", "..####.."], "hind": ["...##...", "...##...", "##.##.##", "##.##.##", "##.##.##", ".######.", "..####.."]}, "cell_m": .018 if not young else .009, "stride_m": 1.0 if not young else .45, "gauge_m": .30 if not young else .13,
               "order": "the hind foot over the print of the fore, so that four toes show under three", "doc": "Three blunt toes and a fourth that only the mud remembers; the path under it is as old as the forest and leads to water."}


SPECIES = {"tapir": tapir, "tapir_young": lambda: tapir(True)}
