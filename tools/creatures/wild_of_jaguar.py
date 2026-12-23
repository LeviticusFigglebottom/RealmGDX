"""The jaguar: the heaviest head of any cat on short thick legs, a barrel of a body slung low, rings of black round a dusky
middle. It goes with its belly swaying and its head hung below its shoulders, and does not hurry; it swims as gladly as it
walks (`swim`: y = 0 is the water line)."""
from make_wild import Beast, about, bring, osc

FLAT = {"ear_l": [-52, -30, -40], "ear_r": [-52, 30, 40]}


def jaguar():
    k = Beast("jaguar", "A jaguar: a broad heavy head, short thick legs, a low swaying belly, black rings on dull gold.", .32)
    k.colors.update({"coat": "#93703f", "deep": "#644a2c", "light": "#ab8b5a", "pale": "#cfc2a4", "ring": "#231a14", "core": "#775630", "points": "#8a6b41", "black": "#1a1412", "skin": "#4b2f2a", "inner": "#6d5a45", "eye": "#9a6420", "eye_lit": "#120e09",
                     "maw": "#6b2a28", "tooth": "#d6cbae", "claw": "#cbbfa3"})
    k.mats.update({"black": {"kind": "matte", "color": "black"}, "iris": {"kind": "eye", "color": "eye"}, "paw": {"kind": "coat", "color": "light"}, "ear": {"kind": "coat", "color": "coat"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.finish["all"] = {"grain": .12, "streak": 3, "top": .07, "under": .18, "edge": .04}
    N1, N2, HD = (11.0, 9.0), (11.3, 10.6), (11.5, 12.2)
    T = [(10.9, -10.3), (9.4, -12.4), (7.2, -14.2), (5.4, -16.2), (4.6, -18.4)]
    k.frame4([(10.5, -6.8), (10.3, -3.4), (10.0, 0), (10.2, 3.4), (10.5, 6.4)], [N1, N2], HD, (-1.35, .9), (1.75, 1.75, -.7), T)
    k.path("torso", "coat", [(10.7, -10.6, 1.5, 1.8, "hind"), (10.6, -9.4, 2.55, 2.8, "hind"), (10.4, -6.8, 3.0, 3.45, "hind"), (9.75, -3.2, 2.85, 3.5, "loin"), (9.35, .4, 3.1, 3.8, "body"), (9.6, 3.8, 3.05, 3.85, "rib"), (10.2, 6.6, 2.85, 3.6, "chest"), (10.7, 8.6, 2.3, 2.9, "chest")], c=1.05)
    k.path("neck", "coat", [(10.7, 7.0, 2.45, 3.1, "chest"), (11.0, 9.2, 2.4, 2.75, "neck1"), (11.3, 10.8, 2.25, 2.45, "neck2"), (11.45, 12.0, 1.9, 1.95, "head")], c=.8, caps=[False, False])
    k.on("head", "coat", "head", None, [(-1.6, .1, 1.5, 1.4), (-.7, .3, 2.15, 1.9), (.6, .2, 2.6, 2.0), (1.6, .05, 2.4, 1.7), (2.3, -.25, 1.65, 1.32), (2.75, -.42, 1.5, 1.1), (3.95, -.48, 1.46, 1.02), (4.3, -.5, 1.15, .8)], at=[0, *HD], c=.7, dir=-6)
    k.on("chin", "coat", "jaw", "head", [(.5, -1.55, 1.4, .46), (2.3, -1.6, 1.15, .40), (3.35, -1.5, .78, .28)])
    k.on("mouth", "maw", "head", "head", [(1.2, -1.24, 1.0, .14), (3.5, -1.36, .8, .12)])
    for b, q in (("fangs", "head"), ("lfangs", "jaw")):              # inside the jaws until it opens them at you
        k.bone(b, [0, HD[0], HD[1] + 3.3], q)
    k.tube("fang_l", "tooth", "fangs", [[.62, -.55, 3.4, .17, .17], [.60, -1.15, 3.45, .04, .04]], on="head")
    k.tube("lfang_l", "tooth", "lfangs", [[.44, -1.55, 3.05, .13, .13], [.44, -1.20, 3.1, .04, .04]], on="head")
    k.on("nose", "skin", "head", "head", [(3.95, .16, .56, .30), (4.48, .02, .42, .25)])
    k.on("ear_l", "ear", "ear_l", "head", [(-.4, 0, .78, .3), (.35, 0, .90, .28), (.85, 0, .74, .22), (1.1, 0, .42, .16)], at=[1.6, 1.65, -.6], dir=96, rot=[0, 0, -32], c=.3)
    eye = dict(at=[1.36, .46, 2.12], rot=[0, 30, 0])                  # rim, iris, pupil: each its own piece, one in the other
    k.bones.append({"name": "eye_l", "parent": "head", "on": "head", "at": eye["at"], "mirror": True})
    k.shut = {"eye_l": [0, 0, 0, -.2, 0, -.42], "eye_r": [0, 0, 0, .2, 0, -.42]}          # drawn in behind the dark rim: it sleeps
    k.on("rim_l", "black", "head", "head", [(-.4, 0, .46, .38), (.26, 0, .44, .34)], **eye)
    k.on("eye_l", "iris", "eye_l", "head", [(.0, 0, .33, .25), (.34, 0, .31, .23)], **eye)
    k.on("pupil_l", "black", "eye_l", "head", [(.1, 0, .11, .19), (.39, 0, .10, .17)], **eye)
    k.tube("tear_l", "black", "head", [[1.02, .34, 2.36, .12, .16], [1.10, -.05, 2.62, .10, .14], [1.20, -.42, 2.98, .06, .10]], on="head")
    F = [(1.9, 10.4, 6.2), (2.25, 6.7, 4.7), (2.1, 2.4, 5.9), (2.1, .8, 6.1), (2.1, 0, 6.7)]
    k.limb("fore_l", "chest", F, [22, -64, 64], [(0, -.32, 1.1, 1.8), (0, .35, 1.5, 2.2), (0, 1.0, 1.38, 1.6), (1, .5, 1.2, 1.3), (1, 1.0, 1.02, 1.08), (2, .6, 1.05, 1.05), (3, .2, 1.0, .95)], c=.45, glide=.4)
    H = [(1.9, 10.4, -7.0), (2.4, 6.3, -4.9), (2.15, 3.2, -9.0), (2.15, .8, -7.9), (2.15, 0, -7.4)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.22, 1.3, 2.3), (0, .30, 1.75, 2.9, -.3), (0, .95, 1.5, 1.9, -.1), (1, .5, 1.1, 1.35), (1, .97, .88, 1.1), (2, .5, .88, .95), (3, .2, .92, .9)], c=.45, glide=.3)
    k.paw("fore_l", 1.55, .85, 3.5, 4, spread=.24, heel=.45)
    k.paw("hind_l", 1.40, .8, 3.4, 4, spread=.24, heel=.45)
    k.path("tail", "coat", [(10.8, -9.4, .95, .95, "tail0"), (10.6, -11.0, .85, .85, "tail0"), (9.2, -12.8, .72, .72, "tail1"), (7.1, -14.5, .66, .66, "tail2"), (5.4, -16.4, .62, .62, "tail3"), (4.6, -18.6, .56, .56, "tail4"), (4.5, -20.2, .3, .3, "tail4")], c=.24)
    body = ["torso", "neck", "fore_*", "hind_*", "tail", "head"]
    k.tint("deep", .45, ["torso", "neck"], n=[0, 1, 0], nmin=.6, ax=[0, 1.6], soft=1.0)
    k.tint("light", .45, body, spots={"scale": 1.8, "min": .60, "seed": 13})
    k.tint("pale", .95, ["torso"], n=[0, -1, 0], nmin=.3, soft=1.0)
    k.tint("pale", .75, ["neck"], ball={"at": [0, 8.7, 10.4], "r": [2.4, 1.7, 3.2]}, soft=1.0)
    k.tint("pale", .35, ["fore_*", "hind_*"], ax=[-1, 1.7], y=[-1, 7], soft=.6)
    # the rings: a dusky middle, a broken black edge
    k.tint("core", .75, ["torso", "neck"], y=[7.4, 99], spots={"kind": "cells", "scale": 2.5, "min": .62, "seed": 6})
    k.tint("ring", .92, ["torso", "neck"], y=[7.0, 99], spots={"kind": "cells", "scale": 2.5, "min": .40, "max": .62, "seed": 6})
    k.tint("coat", .9, ["torso", "neck"], y=[7.0, 99], spots={"scale": .8, "min": .62, "seed": 31})
    k.tint("ring", .9, ["fore_*", "hind_*", "tail", "torso"], y=[-1, 7.4], spots={"kind": "cells", "scale": 1.35, "min": .66, "seed": 9})
    k.tint("ring", .9, ["fore_*", "hind_*"], y=[7.4, 99], spots={"kind": "cells", "scale": 1.7, "min": .58, "seed": 19})
    k.tint("ring", .85, ["head"], space="part", y=[.7, 9], z=[-9, 1.6], spots={"kind": "cells", "scale": .85, "min": .62, "seed": 3})
    k.tint("ring", .9, ["tail"], z=[-99, -17.2])
    k.tint("pale", .7, ["head"], space="part", y=[-9, -.75], z=[2.5, 9], soft=.3)
    k.tint("pale", .75, ["chin"], space="part", z=[2.3, 9], soft=.4)
    for y in (-.32, -.66, -1.0):                                      # the whiskers grow from three dark rows
        k.tint("black", .8, ["head"], space="part", ax=[1.2, 9], y=[y - .07, y + .07], z=[2.95, 4.0], soft=.05)
    k.tint("pale", .55, ["head"], space="part", y=[1.0, 1.4], z=[1.5, 2.2], ax=[.7, 1.3])
    k.tint("inner", .9, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .5])
    k.tint("black", .85, ["ear_*"], space="part", n=[0, 1, 0], nmin=.3)
    k.coats = {"wild": {}, "shade": {"colors": {"coat": "#2e2621", "deep": "#1c1715", "light": "#3b312a", "pale": "#453a32", "core": "#241d1a", "ring": "#0f0c0b", "points": "#2a2320"}}}
    k.look = {"rim": .3, "eye_shine": .9}
    motion(k, F, H)
    return k


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - 1.7, k.at["head"][2] + 3.9)
    lash = [osc("tail1", "ry", 10, .1), osc("tail2", "ry", 13, .2), osc("tail3", "ry", 16, .3), osc("tail4", "ry", 18, .4)]
    k.loop("stand", {"neck1": [9, 0, 0], "head": [-5, 0, 0]}, [osc("chest", "rx", .7), osc("body", "y", .08, .1), osc("neck1", "ry", 7, .1), osc("head", "ry", 9, .2), osc("ear_l", "ry", 14, .3, 3), osc("jaw", "rx", 1.5, 0, 2)] + [dict(o, amp=o["amp"] * .6) for o in lash], 5.0)
    lat = {"hind_r": 0.0, "fore_r": .22, "hind_l": .5, "fore_l": .72}
    k.gait("walk", 1.15, 1.35, .67, 1.5, lat, {"body": [1, 0, 0, 0, -1.3, 0], "chest": [2, 0, 0], "neck1": [20, 0, 0], "neck2": [6, 0, 0], "head": [-20, 0, 0], "tail0": [-6, 0, 0]},
           [osc("body", "y", .22, .3, 2), osc("body", "rz", 2.6, .80), osc("body", "x", .35, .80), osc("chest", "rz", 6, .74), osc("hind", "rz", -5, .45), osc("hind", "ry", 7, .05), osc("chest", "ry", -5, .05), osc("neck1", "rz", -6, .74), osc("neck1", "rx", 3, .55, 2), osc("neck1", "ry", 6, .2), osc("head", "rx", -2, .6, 2), osc("fore_l0", "y", .85, .97), osc("fore_r0", "y", .85, .47)] + lash, tuck=30)
    k.gait("run", 3.1, .56, .20, 2.4, {"hind_l": 0.0, "hind_r": .10, "fore_l": .44, "fore_r": .56}, {"body": [0, 0, 0, 0, -1.5, 0], "neck1": [14, 0, 0], "head": [-14, 0, 0], "tail0": [16, 0, 0], "tail1": [12, 0, 0], "tail2": [10, 0, 0], **{b: [x * .5 for x in v] for b, v in FLAT.items()}},
           [osc("body", "y", .9, .82), osc("body", "rx", 6, .48), osc("loin", "rx", -10, .88), osc("hind", "rx", -13, .88), osc("rib", "rx", 7, .84), osc("chest", "rx", 8, .82), osc("neck1", "rx", -11, .8), osc("head", "rx", -4, .7), osc("tail0", "rx", 12, .1), osc("tail2", "rx", 12, .3)], tuck=56)
    # it feeds lying down, the forearms round its meat, and shears with the side of its jaw
    lie = {"body": [2, 0, 0, 0, -5.0, 0], "hind": [-3, 0, 0], "neck1": [22, 0, 0], "neck2": [8, 0, 0], "head": [6, 0, 0], "tail0": [-14, 14, 0], "tail1": [0, 18, 0], "tail2": [0, 18, 0]}
    lf = {"fore_l": [-.1, 0, 3.6], "fore_r": [.1, 0, 3.2], "hind_l": [.9, 0, 3.6], "hind_r": [-.9, 0, 3.4]}
    k.loop("graze", lie, [osc("head", "rz", 16, 0), osc("head", "ry", 8, .1), osc("neck1", "rx", 4, .1, 3), osc("jaw", "rx", 7, 0, 5), osc("chest", "rx", .8, .1, 2), osc("tail4", "ry", 14, .2)], 3.2, feet=lf)
    bring(k, "graze", "head", muzzle, 1.6, {"neck1": 12, "neck2": 6}, least=-3)
    k.clips["graze"]["pose"]["jaw"] = [8, 0, 0]
    crouch = {"body": [7, 0, 0, 0, -3.6, 0], "loin": [-5, 0, 0], "hind": [-5, 0, 0], "chest": [4, 0, 0], "neck1": [22, 0, 0], "neck2": [8, 0, 0], "head": [-12, 0, 0], "jaw": [5, 0, 0], "tail0": [-10, 0, 0]}
    k.loop("drink", crouch, [osc("jaw", "rx", 5, 0, 6), osc("head", "rx", 1.6, 0, 6), osc("ear_l", "ry", 12, 0, 2), osc("ear_r", "ry", -12, .3, 2), osc("tail4", "ry", 12)], 2.6, feet={"fore_l": [.3, 0, 1.6], "fore_r": [-.3, 0, .8], "hind_l": [.4, 0, .9], "hind_r": [-.4, 0, 1.3]})
    bring(k, "drink", "head", muzzle, .2, {"neck1": 12, "neck2": 6}, least=-3)
    # it has seen you: it does not rise, it stops and lowers itself, and the eyes stay level
    k.loop("alert", {"body": [3, 0, 0, 0, -2.6, .6], "chest": [3, 0, 0], "neck1": [12, 0, 0], "neck2": [2, 0, 0], "head": [-16, 0, 0], "ear_l": [6, 10, 0], "ear_r": [6, -10, 0], "tail0": [-12, 0, 0], "tail1": [8, 0, 0]}, [osc("chest", "rx", .5, 0, 2), osc("body", "z", .12), osc("tail3", "ry", 8, 0, 3), osc("tail4", "ry", 26, .1, 3)], 3.0, feet={"fore_l": [0, 0, 1.6], "fore_r": [0, 0, -1.2], "hind_l": [.2, 0, -.6], "hind_r": [-.2, 0, 1.0]})
    # stretched on its side in the heat
    k.loop("sleep", {"body": [0, 0, 74, 0, -6, 0], "rib": [0, 4, 0], "chest": [4, 6, 0], "neck1": [8, 6, 6], "neck2": [6, 4, 6], "head": [4, 0, 8], "loin": [-4, -4, 0], "hind": [-6, -6, 0], "tail0": [-16, 0, 0], "tail1": [-14, 0, 0], "tail2": [10, 0, 0], "ear_l": [-14, 0, 0], "ear_r": [-14, 0, 0]},
           [osc("rib", "rz", 1.4), osc("rib", "rx", 1.0), osc("ear_l", "ry", 10, .2, 2), osc("tail4", "rx", 14, .3)], 5.6, feet={"fore_l": [.1, 1.2, 2.2], "fore_r": [0, 1.0, .4], "hind_l": [.1, 1.4, 1.4], "hind_r": [0, 1.0, -.8]}, attach=1)
    k.lies.append("sleep")
    # flat to the ground, ears gone, all teeth, the tail beating
    k.loop("threat", {**FLAT, "body": [6, 0, 0, 0, -4.2, -.8], "loin": [-7, 0, 0], "hind": [-6, 0, 0], "chest": [5, 0, 0], "neck1": [6, 0, 0], "neck2": [-2, 0, 0], "head": [-18, 0, 7], "jaw": [36, 0, 0], "fangs": [0, 0, 0, 0, -1.0, .35], "lfangs": [0, 0, 0, 0, .62, 0], "tail0": [14, 0, 0], "tail1": [16, 0, 0]},
           [osc("body", "z", .4), osc("neck1", "rx", 4, .1), osc("head", "rz", 5, .2), osc("jaw", "rx", 8, 0, 2), *[dict(o, amp=o["amp"] * 2, k=2) for o in lash]], 1.8, feet={"fore_l": [.6, 0, 2.2], "fore_r": [-.6, 0, .8], "hind_l": [.6, 0, 1.8], "hind_r": [-.6, 0, 2.4]})
    # in the water: the back awash, the head laid along it
    k.gait("swim", 1.1, 1.1, .5, 1.6, {"hind_l": 0, "fore_r": .1, "hind_r": .5, "fore_l": .6}, {"body": [-7, 0, 0, 0, -12.6, 0], "neck1": [-10, 0, 0], "head": [14, 0, 0], "tail0": [36, 0, 0], "tail1": [10, 0, 0], "tail2": [14, 0, 0]},
           [osc("body", "y", .2, 0, 2), osc("body", "rz", 3, .2), osc("chest", "ry", 5, .1), osc("hind", "ry", -6, .1), osc("neck1", "ry", -3, .1), osc("tail2", "ry", 14, .3), osc("tail3", "ry", 16, .45), osc("tail4", "ry", 18, .6)], tuck=50)
    k.clips["swim"]["attach"] = 1
    k.under["swim"] = True
    k.once("dead", [(0,), (1, {"body": [0, 0, 80, 0, -4, 0]})], 1.0)
    k.track = {"prints": {"fore": ["...##.##...", "...##.##...", ".#.......#.", "##.#####.##", "..#######..", ".#########.", ".#########.", "..#######..", "..##...##.."], "hind": ["...##.##...", "...##.##...", ".#.......#.", ".#.#####.#.", "...#####...", "..#######..", "..#######..", "...##.##..."]}, "cell_m": .011, "stride_m": 1.1, "gauge_m": .26,
               "order": "the hind foot set down in the print of the fore, unhurried and nearly in a line", "doc": "Round as a cup and no claws to it: wider than long is a big one, and if the water is still running into it, sing out and walk backward."}


SPECIES = {"jaguar": jaguar}
