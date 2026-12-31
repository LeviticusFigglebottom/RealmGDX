"""The blight rat: a big hunched rat with its coat coming out, and out of the nape of it a sheaf of pale stalks (bones `stalk_a`,
`stalk_b`, `stalk_c`). The rat is all but still; the stalks are not, and they do not move with it. It drags its right fore foot. It does
not flee: seen (`alert`) it sits up, the head fallen over on one side, and the stalks lean to you. In `dead` they stand up last."""
from make_wild import Beast, about, bring, hang, osc, topple

STALKS = [("stalk_a", (.25, 3.7, 1.0), [(.5, 5.2, .9), (.35, 6.9, .2), (.9, 7.9, -.3)], .125, .25), ("stalk_a", (.55, 3.5, 1.3), [(1.3, 4.6, 1.5), (1.7, 5.7, 1.2)], .10, .19),
          ("stalk_b", (-.3, 3.75, .7), [(-.7, 5.0, .2), (-1.2, 6.2, -.9)], .11, .22), ("stalk_b", (-.6, 3.55, 1.1), [(-1.5, 4.3, 1.1), (-1.9, 5.1, .7)], .085, .16),
          ("stalk_c", (0, 3.85, .1), [(.1, 5.0, -.7), (-.1, 5.9, -1.9)], .105, .20), ("stalk_c", (.35, 3.8, -.4), [(.8, 4.7, -1.2), (.9, 5.3, -1.9)], .08, .14)]


def blight_rat():
    k = Beast("blight_rat", "A blight rat: hunched, its coat coming out, and a sheaf of pale stalks grown out of its nape.", .25, .42)
    k.colors.update({"coat": "#4b434a", "deep": "#302a31", "light": "#6a5f64", "bald": "#8a7276", "sore": "#6d4550", "pale": "#83777a", "skin": "#86696c", "tail": "#74595e", "dark": "#2a2226", "stalk": "#b3a6a0", "cap": "#5f4a57", "root": "#5a4053", "tooth": "#a8925e"})
    k.mats.update({"skin": {"kind": "matte", "color": "skin"}, "tail": {"kind": "matte", "color": "tail"}, "dark": {"kind": "matte", "color": "dark"}, "stalk": {"kind": "leaf", "color": "stalk"}, "cap": {"kind": "leaf", "color": "cap"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.finish["coat"] = {"grain": .28, "streak": 4, "top": .08, "under": .22, "edge": .05}
    T = [(2.0, -3.4), (1.1, -4.7), (.5, -6.0), (.32, -7.4), (.28, -8.8), (.26, -10.1)]
    k.frame4([(2.6, -2.4), (3.3, -1.5), (3.5, -.4), (3.2, .7), (2.7, 1.6)], [(2.5, 2.4), (2.3, 3.0)], (2.15, 3.6), (-.42, .2), (.62, .52, -.2), T)
    for b in ("stalk_a", "stalk_b", "stalk_c"):
        k.bone(b, {"stalk_a": [.35, 3.4, 1.1], "stalk_b": [-.4, 3.4, .8], "stalk_c": [.15, 3.5, -.1]}[b], "rib")
    k.path("torso", "coat", [(1.9, -3.5, .55, .6, "hind"), (2.3, -2.9, 1.2, 1.25, "hind"), (2.75, -1.8, 1.42, 1.62, "hind"), (3.0, -.5, 1.30, 1.55, "body", {"top": .75}), (2.8, .7, 1.12, 1.38, "rib", {"top": .75}), (2.45, 1.7, .95, 1.12, "chest"), (2.25, 2.5, .76, .84, "neck1"), (2.15, 3.2, .66, .70, "neck2")], c=.45, caps=[True, False])
    k.on("head", "coat", "head", None, [(-.6, .02, .58, .58), (0, .06, .80, .74), (.8, -.02, .70, .62), (1.6, -.20, .46, .42), (2.3, -.34, .28, .26), (2.5, -.36, .18, .17)], at=[0, 2.15, 3.6], c=.28, dir=-12)
    k.on("chin", "skin", "jaw", "head", [(.3, -.56, .44, .18), (1.3, -.62, .28, .13), (1.95, -.58, .14, .08)])
    k.on("nose", "skin", "head", "head", [(2.4, -.28, .14, .11), (2.62, -.34, .10, .07)])
    k.on("tooth_l", "tooth", "head", "head", [(-.04, 0, .06, .05), (.38, 0, .05, .04)], at=[.075, -.52, 2.2], dir=-80)
    k.on("ear_l", "skin", "ear_l", "head", [(-.1, 0, .26, .10), (.40, 0, .40, .09), (.80, 0, .26, .07), (.95, 0, .10, .05)], at=[.60, .48, -.1], dir=115, rot=[0, 0, -30])
    k.eye([.68, .20, .85], .13, .12, .07)
    F = [(.72, 2.05, 1.5), (.95, 1.25, .75), (.85, .36, 1.35), (.85, 0, 1.6)]
    k.limb("fore_l", "chest", F, [26, -70], [(0, -.3, .34, .48), (0, .4, .40, .52), (0, 1.0, .27, .30), (1, .6, .20, .22), (1, 1.0, .19, .20)], c=0, glide=.3)
    H = [(.9, 2.4, -1.8), (1.35, 1.45, -.8), (1.05, .42, -2.45), (1.05, 0, -1.8)]
    k.limb("hind_l", "hind", H, [-38, 74], [(0, -.35, .5, .9), (0, .25, .62, 1.12, -.1), (0, 1.0, .46, .66), (1, .55, .28, .34), (1, 1.0, .22, .26)], c=.15, glide=.25)
    for n, J, a, b in (("fore", F, .28, .62), ("hind", H, .75, .85)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "skin", n + "_l2", [(z - a, x, .20, .20, .20), (z + b * .4, x, .15, .28, .15), (z + b * .7, x, .10, .28, .10)])
        for i, dx in enumerate((-.21, 0, .21)):
            k.tube("%stoe%d_l" % (n, i), "skin", n + "_l2", [[x + dx, .11, z + b * .55, .07, .08], [x + dx * 1.6, .05, z + b * 1.2, .03, .03]], caps=[False, True])
    k.path("tail", "tail", [(2.0, -3.2, .34, .32, "tail0"), (1.55, -4.0, .27, .26, "tail0"), (1.0, -4.85, .23, .23, "tail1"), (.45, -6.1, .20, .20, "tail2"), (.24, -7.4, .17, .17, "tail3"), (.2, -8.8, .14, .14, "tail4"), (.17, -10.1, .11, .11, "tail5"), (.12, -11.4, .04, .04, "tail5")])
    # what grows on it: thin, bowed, each with a small shut cap
    for i, (b, p, way, w, cap) in enumerate(STALKS):
        P = [p] + way
        n = len(P) - 1
        k.tube("stem%d" % i, "stalk", b, [list(v) + [round(w * (1.5 if j == 0 else 1 - .3 * j / n), 3)] * 2 for j, v in enumerate(P)], lopsided=True)
        d = [P[-1][j] - P[-2][j] for j in range(3)]
        ln = sum(v * v for v in d) ** .5
        at = lambda t: [round(P[-1][j] + d[j] / ln * t * cap, 3) for j in range(3)]          # noqa: E731
        k.tube("cap%d" % i, "cap", b, [at(-1.6) + [cap * .5] * 2, at(-.4) + [cap] * 2, at(1.4) + [cap * .85] * 2, at(3.2) + [cap * .12] * 2], lopsided=True)
    k.tint("deep", .6, ["torso", "head"], n=[0, 1, 0], nmin=.55, soft=.4)
    k.tint("light", .5, ["torso", "fore_*", "hind_*", "head"], spots={"scale": .7, "min": .60, "seed": 5, "stretch": [1, 1, .6]})
    k.tint("pale", .7, ["torso"], n=[0, -1, 0], nmin=.15, soft=.4)
    k.tint("bald", .9, ["torso", "hind_*"], spots={"scale": 1.5, "min": .62, "seed": 23})          # where the coat has come out
    k.tint("sore", .7, ["torso", "hind_*"], spots={"scale": 1.5, "min": .72, "seed": 23})
    k.tint("root", .85, ["torso"], ball={"at": [0, 3.9, .6], "r": [1.3, 1.0, 1.7]}, soft=.5)
    k.tint("root", .7, ["stem*"], y=[0, 4.1], soft=.6)
    k.tint("sore", .5, ["tail"], spots={"scale": .6, "min": .58, "seed": 8})
    k.tint("dark", .8, ["head"], ball={"at": [.7, 2.35, 4.45], "r": [.5, .36, .45]}, soft=.3)
    k.tint("dark", .8, ["head"], ball={"at": [-.7, 2.35, 4.45], "r": [.5, .36, .45]}, soft=.3)
    k.coats = {"wild": {}}
    k.look = {"rim": .25}
    motion(k, F, H)
    return k


def sway(a, n=1):
    """The stalks go their own way, slowly, whatever the rat does."""
    return [osc("stalk_a", "rx", a, 0, n), osc("stalk_a", "rz", a * .8, .3, n), osc("stalk_b", "rx", a, .37, n), osc("stalk_b", "rz", a * .8, .6, n), osc("stalk_c", "rx", a * 1.2, .7, n), osc("stalk_c", "rz", a * .7, .1, n)]


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    low = {"neck1": [10, 0, 0], "head": [6, 0, 5], "jaw": [5, 0, 0]}
    k.loop("stand", dict(low), [osc("rib", "rx", 1.8, 0, 4), osc("chest", "rx", 1.2, .1, 4), osc("head", "rx", 2.5, .2, 2), osc("body", "z", .10, .1)] + sway(7), 5.0)
    # on three feet: the right fore one is brought after, scraping, and the body goes down over it
    four = {"hind_l": 0, "fore_l": .22, "hind_r": .5, "fore_r": .70}
    limp = {"fore_r": .22, "hind_l": .8, "hind_r": .8}
    lurch = lambda q: [osc("body", "y", .24 * q, .30), osc("body", "rz", 5 * q, .22), osc("chest", "rx", 5 * q, .82), osc("chest", "rz", 4 * q, .28), osc("neck1", "rx", 5 * q, .92), osc("head", "rx", 5 * q, 0), osc("head", "rz", 5, .3), osc("hind", "ry", 6, .1), osc("hind", "rz", 3, .4),          # noqa: E731
                       osc("tail0", "ry", 7, .3), osc("tail1", "ry", 7, .45), osc("tail3", "ry", 9, .6)]
    k.gait("walk", .36, 1.05, .74, .7, four, {**low, "neck1": [3, 0, 0], "head": [2, 0, 5], "body": [0, 0, 0, 0, -.1, 0]}, lurch(1) + sway(6), tuck=28, lift_of=limp)
    k.gait("run", .66, .66, .60, .9, four, {**low, "body": [0, 0, 0, 0, .32, 0], "neck1": [-9, 0, 0], "head": [2, 0, 5], "tail0": [14, 0, 0], "tail1": [6, 0, 0], "tail2": [-8, 0, 0], "tail3": [-8, 0, 0]}, lurch(1.35) + sway(8), tuck=34, lift_of=limp)
    k.loop("graze", {"body": [6, 0, 0, 0, -.4, 0], "chest": [6, 0, 0], "neck1": [14, 0, 0], "head": [8, 0, 0]}, [osc("jaw", "rx", 7, 0, 5), osc("head", "ry", 6), osc("head", "rx", 1.5, 0, 5)] + sway(6), 3.4)
    bring(k, "graze", "head", (0, 2.15 - .85, 3.6 + 2.2), .42, {"neck1": 12, "neck2": 8, "body": 2}, least=-2)
    k.loop("drink", {"body": [6, 0, 0, 0, -.4, 0], "chest": [6, 0, 0], "neck1": [14, 0, 0], "head": [2, 0, 0]}, [osc("jaw", "rx", 4, 0, 5), osc("neck1", "rx", 1, 0, 2)] + sway(5), 3.0)
    bring(k, "drink", "head", (0, 2.15 - .85, 3.6 + 2.2), .38, {"neck1": 12, "neck2": 8, "body": 2}, least=-2)
    # it ought to run. It sits up instead, with its head fallen over, and what is on its back leans to you
    up = {"body": about(k, hip, -40, -.35, 0), "hind": [-4, 0, 0], "rib": [8, 0, 0], "chest": [10, 0, 0], "neck1": [-4, 0, 8], "neck2": [4, 0, 16], "head": [22, 0, 26], "jaw": [16, 0, 0], "tail0": [44, 0, 0], "tail1": [4, 0, 0], "stalk_a": [66, 0, 0], "stalk_b": [70, 0, 0], "stalk_c": [80, 0, 0]}
    paws = {"fore_l": hang(k, up, "fore_l", -1.45, .75, 0, 55), "fore_r": hang(k, up, "fore_r", -1.75, .35, .1, 75)}
    k.loop("alert", up, [osc("rib", "rx", 2, 0, 3), osc("head", "rz", 4), osc("neck1", "ry", 4, .2), osc("body", "rz", 1.5, .1), osc("tail3", "ry", 8)] + sway(3), 4.0, feet=paws)
    # a fit of retching: it stands stiff, and the whole of it is drawn up from behind
    r = lambda t, q, j=0: {"t": t, "pose": {"body": [0, 0, 0, 0, -.1 + .2 * q, 0], "hind": [12 * q, 0, 0], "tail0": [-20 * q, 0, 0], "tail1": [-4 * q, 0, 0], "loin": [10 * q, 0, 0], "rib": [10 * q, 0, 0], "chest": [10 * q, 0, 0], "neck1": [10 - 12 * q, 0, 0], "head": [6 - 16 * q + j, 0, 5], "jaw": [5 + 26 * q, 0, 0], "stalk_a": [-14 * q, 0, -8 * q], "stalk_b": [-14 * q, 0, 8 * q], "stalk_c": [-18 * q, 0, 0]}}          # noqa: E731
    k.clips["retch"] = {"cycle_s": 2.6, "keys": [r(0, 0), r(.16, 1), r(.24, .35), r(.36, 1.1), r(.44, .4), r(.56, 1.25), r(.66, 1.1, 5), r(.80, .1, 8), r(1, 0)]}
    k.loop("sleep", {"body": [0, 0, 6, 0, -1.6, 0], "chest": [12, 10, 0], "neck1": [18, 14, 0], "neck2": [8, 10, 0], "head": [10, 14, 8], "hind": [-6, -8, 0], "tail0": [2, -30, 0], "tail1": [6, -34, 0], "tail2": [4, -36, 0], "tail3": [0, -34, 0], "tail4": [0, -30, 0], "tail5": [0, -24, 0]},
           [osc("rib", "rx", 2.0, 0, 2), osc("chest", "rx", 1.4, .05, 2)] + sway(9), 6.0, feet={"fore_l": [-.1, .9, .6, 20], "fore_r": [.1, .9, .5, 20], "hind_l": [0, 1.2, .5, 0], "hind_r": [0, 1.2, .5, 0]}, attach=1)
    k.lies.append("sleep")
    lay = {"body": [0, 0, 80, 0, -1.6, 0], "chest": [2, 0, 0], "neck1": [-2, 0, 4], "neck2": [2, 0, 4], "head": [2, 0, 6], "jaw": [18, 0, 0], "tail0": [0, 10, 0], "tail1": [0, -4, 0], "tail2": [14, -4, 0], "tail4": [14, 0, 0], "stalk_a": [0, 0, 14], "stalk_b": [0, 0, 10], "stalk_c": [-10, 0, 10]}
    topple(k, lay, {"fore_l": [-.1, .3, -.3, 40], "fore_r": [.1, .3, .1, 40], "hind_l": [-.1, .3, -.6, 40], "hind_r": [.1, .2, -.3, 40]}, 2.2)
    ks = k.clips["dead"]["keys"]                                      # the stalks come up off the ground again, by themselves
    ks[-1]["pose"] = dict(ks[-1]["pose"], stalk_a=[0, 0, -64], stalk_b=[10, 0, -70], stalk_c=[-16, 0, -60])
    k.track = {"prints": {"fore": ["#.#.#", ".###.", ".##.."], "hind": ["#.#.#", ".###.", ".###.", ".##.."]}, "cell_m": .006, "stride_m": .17, "gauge_m": .07, "order": "three clean feet and one that scrapes, close together, the tail between them in a wavering line",
               "doc": "Three feet and a scrape, wandering; it goes round nothing and turns back for nothing, and it does not hurry when it has seen you."}


SPECIES = {"blight_rat": blight_rat}
