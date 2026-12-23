"""The crocodile of the mangrove and the delta: four metres of mud-coloured patience. In the water (`float`, `swim`; y = 0
is the water line) it is a log: two eyes, two nostrils and a line of keels. On land it lies on its belly with its elbows out,
and when it means to go anywhere it gets up on its legs and walks high. It warns before it fights: up on its arms, the whole
yellow-pink inside of its mouth turned to you, and it holds that."""
import math

from make_wild import Beast, mouth, osc, topple

TAIL = ["tail%d" % i for i in range(7)]
SLIDE = 34.0                                                          # voxels it has gone forward when it has slid in


def saw(k, name, mat, rows, high, low, w):
    """A row of keels: (y, z, bone) at each root, a blade that rises behind every one of them and falls to the next."""
    out = []
    for i, (y, z, b) in enumerate(rows):
        h = high * (1 - .45 * abs(2 * i / (len(rows) - 1) - 1) ** 2)
        out.append((y, z, w * .6, low, b))
        if i + 1 < len(rows):
            y1, z1, b1 = rows[i + 1]
            out.append((y * .3 + y1 * .7, z * .3 + z1 * .7, w, h, b if i % 2 else b1))
    return out


def crocodile():
    k = Beast("crocodile", "A crocodile of the slow channels: four metres of patience, keeled down the back, its teeth outside its lips; a log until it is not.", .42)
    k.colors.update({"hide": "#57543f", "deep": "#323126", "light": "#7b7457", "mud": "#6b5c45", "belly": "#a39873", "keel": "#3b392c", "algae": "#4c5a34", "skin": "#24231c", "eye": "#b3902f", "eye_lit": "#d9c67a", "pupil": "#0c0b07",
                     "maw": "#a3705c", "maw_deep": "#7c4a3f", "gullet": "#331512", "tooth": "#cfc4a0", "claw": "#2a251d"})
    k.mats.pop("coat")
    k.mats.update({"hide": {"kind": "chitin", "color": "hide"}, "keel": {"kind": "chitin", "color": "keel"}, "paw": {"kind": "chitin", "color": "hide"}, "skin": {"kind": "matte", "color": "skin"}, "pupil": {"kind": "matte", "color": "pupil"},
                   "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "claw": {"kind": "matte", "color": "claw"}})
    k.finish["all"] = {"grain": .17, "streak": 1, "top": .10, "under": .18, "edge": .05}
    N0, N1, HD = (7.3, 11.2), (7.7, 12.9), (8.1, 14.6)
    T = [(6.7, -11.4), (6.3, -14.6), (5.6, -17.8), (4.8, -21.0), (4.0, -24.2), (3.3, -27.4), (2.7, -30.6)]
    k.frame4([(6.9, -8.0), (6.8, -4.0), (6.7, 0), (6.7, 4.0), (6.9, 8.0)], [N0, N1], HD, (-.9, .1), (2.6, .6, .2), T)
    k.bones = [b for b in k.bones if b["name"] != "ear_l"]
    for q in ("ears", "ears_flat"):
        k.life.pop(q, None)
    k.life["tail_stream"] = .1
    # the trunk: wide and flat, slung between its legs, the throat full
    k.path("torso", "hide", [(6.8, -12.2, 2.1, 2.2, "hind"), (6.8, -10.4, 3.0, 2.7, "hind"), (6.8, -7.8, 3.7, 3.0, "hind"), (6.65, -4.2, 4.5, 3.3, "loin"), (6.55, 0, 4.9, 3.4, "body"), (6.6, 4.2, 4.6, 3.3, "rib"), (6.8, 8.0, 3.8, 3.0, "chest"), (7.1, 10.8, 3.1, 2.6, "chest")], c=1.25)
    k.path("neck", "hide", [(7.0, 9.8, 3.2, 2.7, "chest"), (7.3, 11.8, 2.9, 2.45, "neck1"), (7.6, 13.6, 3.0, 2.25, "neck2"), (7.9, 15.0, 3.05, 1.9, "head")], c=1.0, caps=[False, False])
    k.path("tail", "hide", [(6.75, -10.6, 2.5, 2.45, "tail0"), (6.45, -13.6, 2.05, 2.25, "tail0"), (5.7, -17.2, 1.65, 2.05, "tail1"), (4.95, -20.4, 1.3, 1.85, "tail2"), (4.15, -23.6, .98, 1.65, "tail3"), (3.4, -26.8, .72, 1.45, "tail4"), (2.8, -30.0, .50, 1.2, "tail5"), (2.3, -33.2, .32, .9, "tail6"), (2.0, -35.4, .12, .3, "tail6")], c=.55)
    # the head: a flat wedge that runs out into a long uneven snout, eyes and nostrils on its roof
    k.on("head", "hide", "head", None, [(-1.0, .05, 2.75, 1.65), (.9, .15, 3.15, 1.62), (2.7, .05, 2.85, 1.35), (4.3, -.22, 2.05, .95), (6.3, -.42, 1.58, .70), (8.1, -.50, 1.30, .60), (9.5, -.40, 1.62, .72), (10.7, -.40, 1.38, .66), (11.4, -.55, .85, .42)], at=[0, *HD], c=.5, dir=-3)
    k.on("chin", "hide", "jaw", "head", [(-.9, -1.55, 2.75, .95), (1.4, -1.85, 2.70, .85), (4.0, -1.72, 1.95, .60), (6.6, -1.62, 1.45, .48), (8.8, -1.55, 1.20, .44), (10.3, -1.50, 1.18, .42), (11.0, -1.45, .72, .28)], c=.3)
    k.on("roof", "maw", "head", "head", [(1.2, -1.12, 2.3, .16), (4.4, -1.02, 1.62, .14), (8.2, -1.02, 1.0, .12), (10.8, -1.0, .9, .10)])
    k.on("tongue", "maw", "jaw", "head", [(.2, -1.0, 2.1, .16), (3.8, -1.12, 1.55, .14), (8.2, -1.13, .95, .10), (10.4, -1.10, .8, .08)])
    mouth(k, (-.9, 2.9), -.95, -1.25, (2.62, 2.45), skin="hide")
    k.on("bump_l", "hide", "head", "head", [(.35, 1.55, .62, .42), (1.35, 1.85, .80, .72), (2.35, 1.72, .66, .55), (3.1, 1.25, .42, .25)], at=[1.45, 0, 0], c=.15)
    k.eye([2.18, 1.98, 1.75], .42, .30, .16, glint=.2)
    k.on("pupil_l", "pupil", "eye_l", "head", [(-.09, 0, .03, .27), (.09, 0, .03, .27)], at=[2.34, 1.98, 1.75])
    k.on("nares", "hide", "head", "head", [(9.2, .22, .85, .20), (10.2, .36, .98, .32), (11.1, .08, .70, .18)], c=.1)
    k.on("nostril_l", "skin", "head", "head", [(9.95, .54, .14, .12), (10.5, .52, .12, .10)], at=[.50, .10, 0])
    # teeth: those above stand outside the lip, no two the same length; the fourth below has its own notch
    for i, (z, x, n) in enumerate(((3.6, 2.22, .55), (4.8, 1.88, .85), (5.9, 1.66, .55), (7.2, 1.44, .60), (9.2, 1.56, 1.0), (10.3, 1.42, .62))):
        k.tube("utooth%d_l" % i, "tooth", "head", [[x, -.72, z, .19, .19], [x + .06, -1.05 - n, z - .06, .03, .03]], on="head", caps=[False, False])
    for i, (z, x, n) in enumerate(((4.3, 1.86, .5), (6.6, 1.44, .5), (8.25, 1.30, 1.15), (9.8, 1.16, .5), (10.7, .82, .6))):
        k.tube("ltooth%d_l" % i, "tooth", "jaw", [[x, -1.35, z, .18, .18], [x + .02, -1.05 + n, z + .05, .03, .03]], on="head", caps=[False, False])
    # keels: two rows down the back that close into one crest along the tail, and four great scales on the nape
    back = [(9.15, 9.4, "chest"), (9.55, 7.0, "chest"), (9.75, 4.4, "rib"), (9.85, 1.8, "body"), (9.85, -.8, "body"), (9.8, -3.4, "loin"), (9.65, -6.0, "loin"), (9.4, -8.6, "hind"), (8.95, -11.2, "hind")]
    k.path("keel_l", "keel", saw(k, "keel", "keel", back, .62, .10, .42), x=1.35)
    k.path("crest", "keel", saw(k, "crest", "keel", [(8.75, -12.4, "tail0"), (8.1, -15.6, "tail1"), (7.35, -18.6, "tail2"), (6.45, -21.6, "tail3"), (5.55, -24.6, "tail4"), (4.75, -27.4, "tail5"), (4.0, -30.0, "tail5"), (3.35, -32.4, "tail6"), (2.7, -34.6, "tail6")], 1.05, .12, .20))
    for i, (x, z, b) in enumerate(((.75, 12.3, "neck1"), (2.0, 11.9, "neck1"))):
        k.tube("nape%d_l" % i, "keel", b, [[x, 9.35 - .28 * i, z + .3, .50, .60], [x * 1.05, 10.25 - .35 * i, z - .45, .12, .16]], up=[0, 0, 1])
    # legs: elbows and knees out to the side, forearms upright
    F = [(3.1, 6.5, 8.6), (5.3, 4.2, 7.5), (4.9, 1.05, 8.9), (4.9, 0, 9.4)]
    H = [(2.9, 6.8, -8.6), (5.4, 4.7, -6.9), (4.8, 1.15, -9.4), (4.8, 0, -8.8)]
    for n, par, J, bend, ax, g in (("fore", "chest", F, [26, -66], [.65, 0, .76], 1.0), ("hind", "hind", H, [30, -66], [-.79, 0, .62], 1.18)):
        k.leg(n + "_l", par, J, bend, .30, axis=ax)
        b = [n + "_l%d" % i for i in range(3)]
        up = [lerp3(J[0], J[1], -.12), lerp3(J[0], J[1], .55), J[1], lerp3(J[1], J[2], .5), J[2]]
        k.tube(n + "_l", "hide", None, [[*q, w * g, h * g] for q, w, h in zip(up, (1.15, 1.15, .95, .78, .66), (1.45, 1.35, 1.05, .85, .72))], bones=[b[0], b[0], b[1], b[1], b[2]], c=.2)
        x, z = J[2][0], J[2][2]
        k.along(n + "palm_l", "paw", b[2], [(z - .75, x, .55, .62, .52), (z + .5, x + .1, .50, .92, .46), (z + 1.5 * g, x + .2, .26, 1.25, .22)])
        for i, a in enumerate((-22, 6, 34) if n == "fore" else (-14, 8, 30)):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            L = (1.9 if i == 1 else 1.6) * g
            p = (x + .15 + (i - 1) * .55, z + 1.0 * g)
            k.tube("%stoe%d_l" % (n, i), "paw", b[2], [[p[0], .30, p[1], .30, .27], [p[0] + s * L, .20, p[1] + c * L, .22, .18]], caps=[False, True])
            k.tube("%sclaw%d_l" % (n, i), "claw", b[2], [[p[0] + s * L * .92, .24, p[1] + c * L * .92, .15, .15], [p[0] + s * (L + .75), .05, p[1] + c * (L + .75), .02, .02]], caps=[False, False])
    # hide: mud and olive, broken bars across the flanks and the tail, a pale belly, weed on what is longest wet
    skin = ["torso", "neck", "tail", "head", "bump_*", "fore_*", "hind_*", "*palm_*", "*toe*", "nares", "jowl_*"]
    k.tint("light", .55, skin, spots={"kind": "cells", "scale": 1.1, "min": .60, "seed": 5})
    k.tint("deep", .75, ["torso", "tail", "neck"], spots={"scale": 2.0, "min": .55, "seed": 14, "stretch": [2.6, 1.6, .55]}, soft=.08)
    k.tint("deep", .55, ["head", "bump_*", "fore_*", "hind_*"], spots={"scale": 1.3, "min": .60, "seed": 9})
    k.tint("deep", .6, ["torso", "neck", "tail"], n=[0, 1, 0], nmin=.7, soft=.3)
    k.tint("mud", .6, ["torso", "neck", "head", "fore_*", "hind_*"], spots={"scale": 2.6, "min": .56, "seed": 27}, y=[-1, 8.2], soft=1.5)
    k.tint("belly", .9, ["torso", "neck", "tail"], n=[0, -1, 0], nmin=.35, soft=.25)
    k.tint("belly", .75, ["torso"], y=[-1, 4.6], soft=1.0)
    k.tint("belly", .9, ["chin"], space="part", y=[-9, -1.65], soft=.35)
    k.tint("light", .6, ["head"], space="part", y=[-9, -.55], z=[3, 99], soft=.3)
    k.tint("algae", .55, ["keel_*", "crest", "nape*", "torso", "tail"], n=[0, 1, 0], nmin=.2, spots={"scale": 1.6, "min": .60, "seed": 33})
    k.tint("maw_deep", .7, ["roof", "tongue"], spots={"scale": .9, "min": .55, "seed": 3})
    k.tint("gullet", .9, ["roof", "tongue"], space="part", z=[-9, 2.2], soft=1.2)
    k.coats = {"river": {}, "mangrove": {"colors": {"hide": "#474636", "deep": "#282820", "light": "#686447", "mud": "#54493a", "keel": "#302f25", "algae": "#48592f"}}, "old": {"colors": {"hide": "#5e5a4c", "deep": "#3a382f", "light": "#8a8470", "mud": "#6d6455", "keel": "#48463c", "algae": "#5a6144"}}}
    k.look = {"rim": .26, "eye_shine": 1.0}
    motion(k, F, H)
    return k


def lerp3(a, b, t):
    return [x + (y - x) * t for x, y in zip(a, b)]


def tail(rx=None, ry=None):
    return {b: [rx[i] if rx else 0, ry[i] if ry else 0, 0] for i, b in enumerate(TAIL)}


def wave(a, at=0.0, k=1, grow=1.16):
    """The bend that runs back along it, from the breast to the end of the tail."""
    return [osc("chest", "ry", a * .55, at + .10, k), osc("rib", "ry", a * .45, at + .04, k), osc("loin", "ry", a * .5, at, k), osc("hind", "ry", a * .7, at - .03, k)] + [osc(b, "ry", a * grow ** i, at - .10 - .11 * i, k) for i, b in enumerate(TAIL)]


def motion(k, F, H):
    low = -3.02                                                       # how far the belly comes down to the ground
    splay = {"fore_l": [.9, 0, -.4], "fore_r": [-.9, 0, .9], "hind_l": [1.0, 0, 1.2], "hind_r": [-1.0, 0, -.6]}
    lazy = (0, 0, 1, 2, 2, 1, 0)
    lie = {"body": [0, 0, 0, 0, low, 0], "neck1": [6, 0, 0], "neck2": [2, 0, 0], "head": [-5, 0, 0], **tail(lazy, (3, 5, 7, 8, 8, 6, 5))}
    k.loop("stand", lie, [osc("rib", "rx", .5), osc("body", "y", .05, .1), osc("jaw", "rx", .8, .2), osc("tail6", "ry", 5, .3)], 5.2, feet=splay)
    # the high walk: up off its belly, hand and foot of opposite corners, its length swinging between them, the tail drawn after
    pairs = {"hind_l": 0.0, "fore_r": .06, "hind_r": .5, "fore_l": .56}
    k.gait("walk", .82, 1.25, .66, 1.5, pairs, {"body": [-1, 0, 0, 0, .35, 0], "neck1": [-3, 0, 0], "head": [4, 0, 0], **tail((-1, 0, 1, 1, 1, 0, 0))},
           wave(6) + [osc("neck1", "ry", -4, .12), osc("head", "ry", -4, .14), osc("body", "rz", 2.4, .80), osc("body", "y", .14, .3, 2), osc("body", "x", .35, .80)], tuck=16, feet={"fore_l": [-1.0, 0, 0], "fore_r": [1.0, 0, 0], "hind_l": [-1.0, 0, 0], "hind_r": [1.0, 0, 0]})
    # the rush: belly just clear, the whole of it whipping
    k.gait("run", 1.20, .54, .50, 1.7, pairs, {"body": [-3, 0, 0, 0, -1.0, 0], "neck1": [-4, 0, 0], "head": [2, 0, 0], "jaw": [9, 0, 0], **tail((3, 2, 1, 1, 0, 0, 0))},
           wave(11, 0, 1, 1.12) + [osc("neck1", "ry", -8, .12), osc("head", "ry", -7, .14), osc("body", "rz", 4, .80), osc("body", "y", .22, .3, 2)], tuck=26)
    # it does not chew: it throws up its snout and lets the piece fall back into its throat
    toss = lambda n, j: {**lie, "body": [-3 - n * .10, 0, 0, 0, low + .9, 0], "chest": [-n * .22, 0, 0], "neck1": [-n * .3, 0, 0], "neck2": [-n * .3, 0, 0], "head": [-n * .45, 0, 0], "jaw": [j, 0, 0]}         # noqa: E731
    down = {**lie, "body": [2, 0, 0, 0, low + .8, .3], "neck1": [9, 0, 0], "neck2": [4, 0, 0], "head": [-8, 0, 0], "jaw": [10, 0, 0]}
    k.clips["feed"] = {"cycle_s": 4.0, "keys": [{"t": t, "pose": p, "feet": splay} for t, p in ((0, down), (.10, {**down, "jaw": [3, 0, 0]}), (.20, {**down, "neck1": [9, 16, 0], "head": [-8, 12, 10], "jaw": [3, 0, 0]}), (.30, {**down, "neck1": [9, -16, 0], "head": [-8, -12, -10], "jaw": [3, 0, 0]}),
                                                                                                (.44, toss(34, 4)), (.52, toss(40, 24)), (.58, toss(34, 3)), (.66, toss(42, 20)), (.72, toss(34, 2)), (.86, {**down, "jaw": [2, 0, 0]}), (1, down))]}
    k.loop("notice", {**lie, "body": [-7, 0, 0, 0, low + 1.5, 0], "neck1": [-8, 0, 0], "neck2": [-4, 0, 0], "head": [12, 0, 0], **tail((4, 1, 1, 1, 0, 0, 0), (3, 5, 7, 8, 8, 6, 5))}, [osc("rib", "rx", .4, 0, 2), osc("head", "ry", 2.5), osc("tail6", "ry", 10, .1, 2)], 3.4, feet=splay)
    # asleep in the sun with its mouth ajar, one hand turned back along its side
    k.loop("rest", {**k.shut, **lie, "rib": [0, 3, 0], "chest": [0, 5, 0], "neck1": [8, 6, 0], "head": [-10, 5, 0], "jaw": [13, 0, 0], "loin": [0, -4, 0], "hind": [0, -5, 0], **tail(lazy, (-8, -12, -14, -16, -16, -14, -12))}, [osc("rib", "rx", .7), osc("body", "y", .06, .1), osc("jaw", "rx", 1.2, .2)], 6.0,
           feet={"fore_l": [.9, 0, -3.2], "fore_r": [-.9, 0, 1.6], "hind_l": [1.4, 0, -1.6], "hind_r": [-1.0, 0, 1.6]})
    # the warning: up on straight arms, the snout thrown high and the whole inside of the mouth turned to you; it holds, hisses, and
    # once in every round it claps the jaws half to
    gape = lambda a, j, y=0: {"body": [-13, 0, 0, 0, -.9, -.6], "rib": [-3, 0, 0], "chest": [-4, 0, 0], "neck1": [-10, y, 0], "neck2": [-8, y * .6, 0], "head": [a, y * .6, 0], "jaw": [j, 0, 0], "loin": [5, 0, 0], "hind": [7, 0, 0], **tail((2, 2, 2, 1, 1, 0, 0), (8, 11, 14, 16, 16, 14, 12))}         # noqa: E731
    arms = {"fore_l": [1.0, 0, .8], "fore_r": [-1.0, 0, .4], "hind_l": [1.0, 0, .6], "hind_r": [-1.0, 0, -.4]}
    k.clips["signature"] = {"cycle_s": 3.4, "keys": [{"t": t, "pose": p, "feet": arms} for t, p in ((0, gape(-2, 43)), (.18, gape(-3, 46, 3)), (.36, gape(-2, 43, -3)), (.54, gape(-3, 46)), (.62, gape(6, 24)), (.69, gape(-4, 47)), (1, gape(-2, 43)))]}
    # ---- the water: only the eyes, the nostrils and the keels are out of it
    trail = {n: [(-2.4 if n[0] == "f" else -1.6) * (1 if n[-1] == "l" else -1), 1.3, -3.4 if n[0] == "f" else -2.8, 0] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
    sink = -11.0
    wet = {"body": [-4, 0, 0, 0, sink, 0], "chest": [-2, 0, 0], "neck1": [-7, 0, 0], "neck2": [-4, 0, 0], "head": [8, 0, 0], **tail((-3, 1, 2, 2, 2, 1, 1))}
    k.loop("float", wet, [osc("body", "y", .16), osc("body", "rz", 1.0, .2), osc("tail3", "ry", 5, 0), osc("tail4", "ry", 6, .12), osc("tail5", "ry", 7, .24), osc("tail6", "ry", 8, .36)], 7.0, feet=trail, attach=1)
    k.clips["swim"] = {"stride": 1.9, "cycle_s": 1.6, "pose": wet, "feet": trail, "attach": 1, "osc": [osc("body", "y", .12, .1, 2), osc("neck1", "ry", -3, .1), osc("head", "ry", -2, .12)] + wave(5, 0, 1, 1.24)}
    for n in ("float", "swim"):
        k.under[n] = True
    # ---- the fight: it draws itself back like a bolt, jaws wide, and goes off along the ground; they are shut when it lands
    wind = {"body": [-10, 0, 0, 0, -.5, -4.2], "rib": [-3, 6, 0], "chest": [-4, 8, 0], "neck1": [-14, -8, 0], "neck2": [-10, -6, 0], "head": [-8, -4, 0], "jaw": [44, 0, 0], "loin": [5, -8, 0], "hind": [8, -8, 0], **tail((2, 2, 2, 1, 0, 0, 0), (-12, -14, -14, -12, -8, -4, 0))}
    wf = {"fore_l": [1.0, 0, -2.0], "fore_r": [-1.0, 0, -2.6], "hind_l": splay["hind_l"], "hind_r": splay["hind_r"]}
    deep = {**wind, "body": [-11, 0, 0, 0, -.6, -5.2], "jaw": [47, 0, 0]}
    k.once("rear", [(0, lie, splay), (.20, {**wind, "body": [-3, 0, 0, 0, -1.8, -.8], "jaw": [9, 0, 0]}, {**wf, "fore_l": [.95, 1.3, -1.2], "fore_r": [-.9, 0, .9]}), (.38, {**wind, "body": [-6, 0, 0, 0, -1.6, -1.9], "jaw": [22, 0, 0]}, {**wf, "fore_r": [-.95, 1.3, -.9]}), (.78, wind, wf), (1, deep, wf)], .62)
    fly = {"body": [-2, 0, 0, 0, -.4, 4.5], "chest": [-1, 0, 0], "neck1": [-8, 0, 0], "neck2": [-6, 0, 0], "head": [-10, 0, 0], "jaw": [37, 0, 0], **tail((8, 3, 1, 0, 0, 0, 0), (6, 8, 8, 6, 2, 0, 0))}
    # the hind feet push where they stand, leave the ground with the body and come down where it lands; so they do going back
    ff = {"fore_l": [.6, 2.2, 6.5, 20], "fore_r": [-.6, 2.0, 5.5, 20], "hind_l": [1.0, 2.2, 3.8, 24], "hind_r": [-1.0, 2.0, 2.8, 24]}
    hit = {**fly, "body": [4, 0, 0, 0, -1.2, 10.0], "chest": [2, 0, 0], "neck1": [3, 0, 0], "neck2": [0, 0, 0], "head": [-6, 0, 0], "jaw": [1, 0, 0]}
    hf = {"fore_l": [1.0, 0, 10.6], "fore_r": [-1.0, 0, 9.6], "hind_l": [1.0, 0, 9.6], "hind_r": [-1.0, 0, 9.2]}
    k.once("strike", [(0, deep, wf), (.16, {**fly, "body": [-7, 0, 0, 0, -.6, -2.0], "neck1": [-12, 0, 0], "neck2": [-8, 0, 0], "jaw": [46, 0, 0]}, {**wf, "fore_l": [.8, 1.6, -.6], "fore_r": [-.8, 1.4, -1.4]}), (.36, fly, ff), (.55, hit, hf), (.72, {**hit, "body": [4, 0, 8, 0, -1.4, 9.6], "neck1": [4, 12, 0], "head": [-6, 8, 14]}, hf),
                      (.80, {**lie, "body": [2, 0, 3, 0, low + .9, 7.4], "neck1": [4, 5, 0]}, {**hf, "fore_l": [.95, 1.8, 9.0], "hind_r": [-1.0, 1.8, 6.8]}), (.90, {**lie, "body": [0, 0, 0, 0, low + .9, 3.2]}, {"fore_l": [.9, 1.8, 1.6], "fore_r": [-.95, 1.8, 5.4], "hind_l": [1.0, 1.8, 5.6], "hind_r": [-1.0, 1.8, 1.0]}), (1, lie, splay)], .50)
    # the other blow: it looks away from you, puts its nose down and its rump up, and the tail stands over its back like a hook;
    # then the whole length of it comes round, along the ground, and off the far side of you
    def turned(a, b=None, up=0, ub=0):
        """The feet, each where it would stand if the beast had turned `a` degrees to its left: the left hand and the right foot;
        b for the other two; up and ub how high they are."""
        o = {}
        for n, q in splay.items():
            J, one = F[3] if n[0] == "f" else H[3], n in ("fore_l", "hind_r")
            w = math.radians(a if one or b is None else b)
            c, d = math.cos(w), math.sin(w)
            px, pz = (J[0] if n[-1] == "l" else -J[0]) + q[0], J[2] + q[2]
            o[n] = [round(px * c + pz * d - (px - q[0]), 2), up if one else ub, round(-px * d + pz * c - (pz - q[2]), 2)]
        return o
    hook = {"body": [6, -22, 0, 0, -1.3, .6], "rib": [2, -6, 0], "chest": [4, -7, 0], "neck1": [8, 14, 0], "neck2": [2, 12, 0], "head": [-10, 12, 8], "jaw": [5, 0, 0], "loin": [3, -8, 0], "hind": [6, -9, 0], **tail((22, 20, 16, 12, 6, 0, -6), (-9, -11, -12, -12, -12, -10, -8))}
    hook2 = {**hook, "body": [5, -25, 0, 0, -1.9, .4], "hind": [7, -11, 0], "tail0": [24, -11, 0], "tail1": [21, -13, 0]}
    k.once("rear2", [(0, lie, splay), (.16, {**lie, "body": [2, -4, 0, 0, low + 1.2, .2], "neck1": [6, 3, 0]}, turned(-12, 0, 1.4, 0)), (.32, {**lie, "body": [3, -10, 0, 0, low + 1.7, .3], "neck1": [6, 8, 0], **tail((8, 6, 4, 3, 1, 0, 0), (-4, -5, -6, -6, -6, -5, -4))}, turned(-24, 0)),
                     (.48, {**hook, "body": [5, -16, 0, 0, -1.2, .5], **tail((15, 13, 10, 8, 4, 0, -3), (-6, -8, -10, -10, -10, -9, -7))}, turned(-24, -12, 0, 1.4)), (.64, {**hook, "body": [6, -19, 0, 0, -1.2, .6]}, turned(-24)), (.80, hook, turned(-24)), (1, hook2, turned(-24))], .78)
    half = {"body": [3, 22, -4, 0, -.7, .4], "rib": [0, 2, 0], "chest": [0, 4, 0], "neck1": [0, -6, 0], "neck2": [0, -4, 0], "head": [-4, -8, 0], "jaw": [16, 0, 0], "loin": [0, 6, 0], "hind": [2, 10, 0], **tail((7, 1, 0, 0, 0, 0, 0), (2, -5, -10, -14, -16, -16, -14))}
    lash = {"body": [0, 74, -5, 1.0, -1.3, 1.0], "rib": [0, 6, 0], "chest": [0, 7, 0], "neck1": [-4, -14, 0], "neck2": [-2, -14, 0], "head": [-4, -14, 0], "jaw": [26, 0, 0], "loin": [0, 9, 0], "hind": [0, 13, 0], **tail((3, 0, -1, 0, 0, 0, 0), (9, 9, 8, 7, 5, 3, 0))}
    past = {**lash, "body": [0, 80, -4, 1.0, -1.7, 1.0], "hind": [0, 14, 0], "jaw": [18, 0, 0], **tail((3, 0, 0, 0, 0, 0, 0), (12, 14, 15, 16, 16, 15, 12))}
    k.once("strike2", [(0, hook2, turned(-24)), (.12, {**hook2, "body": [5, -12, 0, 0, -1.4, .4]}, turned(-10, -24, 1.4)), (.24, {**half, "body": [4, 8, -2, 0, -1.0, .4], **tail((14, 9, 6, 4, 2, 0, 0), (-3, -8, -12, -14, -15, -14, -12))}, turned(24, -14, 1.4, 1.0)), (.35, half, turned(50, 5, 0, 1.4)), (.45, {**half, "body": [1, 50, -5, .6, -1.0, .8], "hind": [1, 12, 0], **tail((4, 0, 0, 0, 0, 0, 0), (7, 4, 0, -4, -7, -9, -9))}, turned(50, 46, 0, 1.3)),
                       (.55, lash, turned(50, 68)), (.72, past, turned(50, 68)), (.79, {**lie, "body": [0, 62, 0, .6, low + 1.4, .6], **tail((4, 1, 0, 0, 0, 0, 0), (9, 11, 12, 13, 13, 12, 10))}, turned(38, 68, 1.5)), (.86, {**lie, "body": [0, 40, 0, .4, low + 1.4, .4], **tail((4, 1, 0, 0, 0, 0, 0), (7, 9, 11, 12, 12, 11, 9))}, turned(14, 50, 1.4, 1.3)),
                       (.93, {**lie, "body": [0, 17, 0, .2, low + 1.0, .2], **tail((3, 1, 0, 0, 0, 0, 0), (5, 7, 9, 10, 10, 9, 8))}, turned(0, 16, 0, 1.4)), (1, lie, splay)], .72)
    k.once("hurt", [(0, lie, splay), (.35, {**lie, "body": [-4, 6, 6, 0, low + 1.4, -2.2], "chest": [0, -10, 0], "neck1": [-6, -18, 0], "neck2": [-2, -8, 0], "head": [-4, -8, -12], "jaw": [22, 0, 0], **tail((6, 2, 1, 1, 0, 0, 0), (10, 14, 14, 10, 4, 0, 0))}, splay), (1, lie, splay)], .38)
    # beaten off its guard: thrown half over, it shows its belly, claws the air with one hand, and rolls back on to its feet
    wide = {"fore_l": [1.6, 0, .6], "fore_r": splay["fore_r"], "hind_l": [1.4, 0, -.4], "hind_r": splay["hind_r"]}
    over = {**lie, "body": [-6, 6, 30, -1.4, low + 3.6, -2.6], "chest": [0, 8, 8], "neck1": [-8, -14, 0], "neck2": [-4, -8, 0], "head": [-8, -10, 16], "jaw": [26, 0, 0], **tail((6, 2, 1, 1, 0, 0, 0), (16, 20, 20, 14, 6, 0, 0))}
    k.once("reel", [(0, lie, splay), (.14, over, {**wide, "fore_l": [1.2, 3.8, 1.6, 30], "hind_l": [1.4, 1.2, 0, 10]}), (.30, {**over, "body": [-2, 0, 14, -.8, low + 2.5, -2.2], "neck1": [2, 10, 0], "head": [-4, 8, -10], "jaw": [14, 0, 0]}, wide), (.48, {**lie, "body": [2, -3, -7, .4, low + .7, -1.8], "neck1": [10, -12, 0], "head": [-6, -8, -8], "jaw": [18, 0, 0]}, wide),
                    (.68, {**lie, "body": [2, 2, 4, .2, low + .4, -1.2], "neck1": [10, 9, 0], "head": [-6, 6, 7], "jaw": [15, 0, 0]}, wide), (.77, {**lie, "body": [1, 1, 2, .1, low + .4, -.8], "neck1": [8, 3, 0], "jaw": [10, 0, 0]}, {**splay, "fore_l": [1.25, 1.2, .1], "hind_l": [1.2, 1.2, .4]}), (.86, {**lie, "body": [0, 0, 0, 0, low + .3, -.4], "neck1": [6, -3, 0], "jaw": [6, 0, 0]}, splay), (1, lie, splay)], 2.0)
    topple(k, {"body": [0, 5, 168, 0, -3.0, 0], "rib": [0, 5, 0], "chest": [0, 8, 0], "neck1": [-2, 8, 0], "neck2": [0, 6, 0], "head": [0, 6, 0], "jaw": [16, 0, 0], "loin": [0, -6, 0], "hind": [0, -7, 0], **tail((24, 7, 2, 0, -2, -3, -4), (-9, -11, -12, -10, -8, -6, -4))},
           {"fore_l": [3.0, 5.6, -2.6, 20], "fore_r": [-3.0, 4.2, -1.0, 20], "hind_l": [3.4, 6.2, -3.0, 30], "hind_r": [-2.4, 3.0, -1.0, 10]}, 2.4,
           kneel={**lie, "body": [-6, 4, 16, 0, low + 2.2, -1.0], "neck1": [-10, 10, 0], "head": [-10, 6, 8], "jaw": [30, 0, 0], **tail((8, 2, 1, 1, 0, 0, 0), (-4, -6, -8, -8, -6, -4, 0))})
    # half way over, on its side, the hands drawn in: so nothing is swept through the ground
    k.clips["dead"]["keys"].insert(2, {"t": .46, "attach": 1, "lies": True, "pose": {**lie, "body": [-2, 5, 92, 0, 0, 0], "neck1": [-6, 9, 0], "head": [-6, 6, 4], "jaw": [24, 0, 0], **tail((6, 3, 2, 1, 0, 0, 0), (-6, -8, -10, -9, -7, -5, -2))},
                                       "feet": {"fore_l": [.4, 2.0, -1.8, 0], "fore_r": [4.4, .6, -.8, 0], "hind_l": [.4, 1.8, -1.2, 0], "hind_r": [4.4, .8, .4, 0]}})
    k.clips["dead"]["keys"].insert(3, {"t": .54, "attach": 1, "lies": True, "pose": {**lie, "body": [-1, 5, 132, 0, 0, 0], "neck1": [-4, 9, 0], "head": [-3, 6, 2], "jaw": [20, 0, 0], **tail((16, 5, 2, 0, -1, -2, -2), (-8, -10, -11, -10, -8, -6, -3))},
                                       "feet": {"fore_l": [2.0, 3.4, -2.6, 20], "fore_r": [4.0, .6, -.8, 0], "hind_l": [2.0, 3.4, -2.0, 20], "hind_r": [4.0, .8, .4, 0]}})
    order = ("stand", "walk", "run", "notice", "rest", "feed", "signature", "rear", "strike", "rear2", "strike2", "hurt", "reel", "dead", "float", "swim")
    k.clips = {n: k.clips[n] for n in order}
    k.extra.update(impact="flesh", voice={"kin": "reptile", "pitch": .75}, falls=[[.46, .7, .3], [.62, 1.0, .1], [.82, .45, 1.3]])         # on its side, on its back, the skull
    k.track = {"prints": {"fore": ["#..#..#", "#..#..#", ".#.#.#.", ".#####.", "#.###.#", "..###.."], "hind": [".#..#..#", ".#..#..#", ".#.#..#.", "..####..", ".#####..", ".####...", "..###...", "..##...."]}, "cell_m": .035, "stride_m": .82, "gauge_m": .62,
               "order": "hand and foot of crossing corners, and between them the groove of the tail, winding", "doc": "A trough as wide as a man's shoulders down to the water, with hands on both sides of it; it is only ever half a day old, and there is never one coming up beside it that you did not miss."}


def bank(k, lie, splay, low, wet, trail, sink):
    """Not called: a body holds 16 clips and the fight needed rear2 and strike2 more. `slide` begins as it lies on the bank and ends as `float`."""
    # it goes under as it lay, level, without a ring on the water
    k.once("dive", [(0, wet, trail, 1), (.35, {**wet, "body": [-1, 0, 0, 0, sink - 2.4, .4]}, trail, 1), (1, {**wet, "body": [4, 0, 0, 0, sink - 13, 5.0], "head": [2, 0, 0], **tail((-3, 1, 2, 2, 2, 1, 1), (6, 8, 8, 6, 2, -4, -8))}, trail, 1)], 2.6)
    # off the bank: it rises on its hands, throws itself on its breast, and is a log again
    k.once("slide", [(0, lie, splay, 0), (.14, {**lie, "body": [-4, 0, 0, 0, low + 1.3, -.8], "neck1": [-2, 0, 0], "head": [6, 0, 0]}, splay, 0),
                     (.30, {**lie, "body": [5, 5, 0, 0, low - .2, 7.0], "neck1": [-6, 0, 0], "head": [0, 0, 0], **tail((2, 1, 1, 1, 0, 0, 0), (-10, -12, -10, -6, 2, 8, 10))}, {**trail, "hind_l": [1.4, 0, -4.0, 20], "hind_r": [-1.4, 0, -4.4, 20]}, 1),
                     (.52, {**wet, "body": [11, -4, 3, 0, low - 4.6, 20.0], "neck1": [-10, 0, 0], "neck2": [-6, 0, 0], "head": [-2, 0, 0], **tail((10, 4, 0, 0, 0, 0, 0), (8, 12, 14, 12, 6, -2, -8))}, trail, 1),
                     (.74, {**wet, "body": [-1, 2, -2, 0, sink - 2.2, 29.5], **tail((4, 2, 1, 1, 1, 0, 0), (-6, -9, -11, -10, -6, 0, 6))}, trail, 1), (1, {**wet, "body": [-4, 0, 0, 0, sink, SLIDE]}, trail, 1)], 2.2)
    k.under["dive"] = k.under["slide"] = True


SPECIES = {"crocodile": crocodile}
