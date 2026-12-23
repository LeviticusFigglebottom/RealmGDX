"""The otter: a long low rope of a beast, thick in the neck and the tail, that goes over land in arched bounds and through
water like water. `swim` and `dive` are drawn with y = 0 the water line. Fish: a bone of its own (`catch`) that is inside
the body until it feeds."""
from make_wild import Beast, bring, osc, prop, where, about


def otter(young=False):
    if young:
        k = Beast("otter_young", "An otter cub: a blunt round head too big for it, short legs, a stub of a rudder, fluffy and grey-brown.", .3, .58)
        ln, hs, lg, fat, tl = .80, 1.36, .84, 1.08, .66
    else:
        k = Beast("otter", "An otter: long, low and thick-necked, a rudder of a tail, webbed feet; it goes in arched bounds.", .25)
        ln, hs, lg, fat, tl = 1, 1, 1, 1, 1
    k.colors.update({"coat": "#59402c", "deep": "#3a291d", "light": "#a99177", "pale": "#c3b096", "points": "#33251c", "skin": "#1d1714", "glint": "#7d6347", "fish": "#c3c9c8", "fishd": "#5d6b70", "fishb": "#e4e6e0"})
    if young:
        k.colors.update({"coat": "#6c5644", "deep": "#4d3c2f", "light": "#a8957f", "glint": "#8c7660"})
    k.mats.update({"skin": {"kind": "matte", "color": "skin"}, "paw": {"kind": "coat", "color": "points"}, "whisk": {"kind": "matte", "color": "light"}, "fish": {"kind": "matte", "color": "fish"}})
    k.finish["all"] = {"grain": .15, "streak": 5, "top": .08, "under": .16, "edge": .04}
    Z = lambda z: z * ln                                              # noqa: E731
    Y = lambda y: y - 2.6 * (1 - lg)                                  # noqa: E731
    k.bone("body", [0, Y(3.2), 0])
    k.bone("rib", [0, Y(3.25), Z(.9)], "body")
    k.bone("chest", [0, Y(3.1), Z(1.8)], "rib")
    k.bone("loin", [0, Y(3.35), Z(-.9)], "body")
    k.bone("hind", [0, Y(3.3), Z(-1.9)], "loin")
    k.bone("neck1", [0, Y(3.2), Z(2.7)], "chest")
    k.bone("neck2", [0, Y(3.45), Z(3.5)], "neck1")
    hy, hz = Y(3.75), Z(4.3)
    k.bone("head", [0, hy, hz], "neck2")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.45 * hs, .5 * hs]})
    k.bones.append({"name": "ear_l", "parent": "head", "on": "head", "at": [.86 * hs, .45 * hs, .1 * hs], "mirror": True})
    T = [(3.25, -3.0, 1.02, .98), (2.85, -4.3, .82, .72), (2.2, -6.0, .66, .50), (1.55, -7.7, .47, .35), (1.05, -9.4, .27, .22), (.85, -10.4, .1, .1)]
    T = [(Y(y) if i < 2 else (y - .85) * (.8 if young else 1) + .85, Z(-3.0) + (z + 3.0) * tl, w * fat, h * fat) for i, (y, z, w, h) in enumerate(T)]
    for i in range(4):
        k.bone("tail%d" % i, [0, T[i][0], T[i][1]], "tail%d" % (i - 1) if i else "hind")
    k.bone("catch", [0, Y(3.2), Z(.2)], "body")
    f = fat
    k.path("torso", "coat", [(Y(3.3), Z(-3.7), .72 * f, .72 * f, "hind"), (Y(3.3), Z(-3.0), 1.16 * f, 1.08 * f, "hind"), (Y(3.35), Z(-1.8), 1.3 * f, 1.2 * f, "hind"), (Y(3.4), Z(-.6), 1.2 * f, 1.15 * f, "loin"),
                             (Y(3.3), Z(.6), 1.16 * f, 1.1 * f, "rib"), (Y(3.15), Z(1.8), 1.22 * f, 1.14 * f, "chest"), (Y(3.2), Z(2.6), 1.08 * f, 1.04 * f, "chest"), (Y(3.42), Z(3.4), .97 * f, .95 * f, "neck1"), (Y(3.68), Z(4.2), .95 * f, .88 * f, "neck2"),
                             (Y(3.75), Z(4.3) + .3, .84 * f, .72 * f, "head")], c=.5, caps=[True, False])
    k.path("tail", "coat", [(y, z, w, h, "tail%d" % max(0, min(3, i - 1 if i else 0))) for i, (y, z, w, h) in enumerate(T)], c=.26)
    h, n = hs, 1.05 if young else 1.0
    k.on("head", "coat", "head", None, [(-1.0 * h, -.1 * h, .60 * h, .46 * h), (-.6 * h, -.03 * h, .90 * h, .70 * h), (0, .02, 1.0 * h, .80 * h), (.75 * h, .02 * h, 1.02 * h, .74 * h), (1.18 * h, -.06 * h, .88 * h, .60 * h), (1.45 * h, -.14 * h, .84 * h, .50 * h), (1.92 * h, -.17 * h, .74 * h, .44 * h), (2.12 * h, -.18 * h, .48 * h, .32 * h)],
         at=[0, hy, hz], c=.36 * h, dir=-6)
    k.on("chin", "coat", "jaw", "head", [(.3 * h, -.6 * h, .66 * h, .3 * h), (1.2 * h, -.64 * h, .64 * h, .27 * h), (1.88 * h, -.62 * h, .46 * h, .18 * h)])
    k.on("nose", "skin", "head", "head", [(2.0 * h, .04 * h, .28 * n, .19 * n), (2.24 * h, .0, .22 * n, .14 * n)])
    k.on("ear_l", "coat", "ear_l", "head", [(-.12 * h, 0, .12 * h, .24 * h), (.14 * h, 0, .1 * h, .18 * h)], at=[.84 * h, .5 * h, .05 * h], dir=90, rot=[0, 0, -40])
    k.eye([.80 * h, .27 * h, 1.08 * h], .14 * h, .14 * h, .1 * h)
    for i, (dy, dz) in enumerate(((.02, -.5), (-.16, -.36))):
        k.tube("whisk%d_l" % i, "whisk", "head", [[.6 * h, -.2 * h, 1.7 * h, .03, .03], [1.42 * h, (-.3 + dy) * h, (1.75 + dz) * h, .02, .02]], on="head")
    # legs
    F = [(.9 * f, 2.6 * lg, Z(2.0)), (1.02 * f, 1.62 * lg, Z(2.0) - .95 * lg), (.98 * f, .52 * lg, Z(2.0) - .1 * lg), (.98 * f, 0, Z(2.0) + .3)]
    k.limb("fore_l", "chest", F, [26, -66], [(0, -.35, .42, .62), (0, .35, .56, .86), (0, 1.0, .46, .56), (1, .55, .38, .42), (1, 1.0, .36, .38)], c=.16, glide=.35)
    H = [(.92 * f, 2.75 * lg, Z(-2.3)), (1.12 * f, 1.55 * lg, Z(-2.3) + 1.05 * lg), (1.04 * f, .55 * lg, Z(-2.3) - .75 * lg), (1.04 * f, 0, Z(-2.3) - .1)]
    k.limb("hind_l", "hind", H, [-36, 68], [(0, -.3, .46, .8), (0, .35, .66, 1.0, -.1), (0, 1.0, .54, .66), (1, .5, .42, .5), (1, 1.0, .36, .42)], c=.18, glide=.3)
    for n, J, lo in (("fore", F, 1.0), ("hind", H, 1.35)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "paw", n + "_l2", [(z - .62 * lo, x, .28, .30, .28), (z + .1, x, .26, .46, .24), (z + .42 * lo, x, .13, .60, .10)])
        for i, dx in enumerate((-.42, 0, .42)):
            k.along("%stoe%d_l" % (n, i), "paw", n + "_l2", [(z + .2 * lo, x + dx * .9, .16, .15, .15), (z + (.72 if i == 1 else .62) * lo, x + dx * 1.15, .09, .12, .09)], caps=[False, True])
    fs = .62 if young else 1.0
    # the fish: whole, side on, hidden in the body until it is wanted
    k.along("catch", "fish", "catch", [(Z(.2) - s, 0, Y(3.2), w * fs, u * fs) for s, w, u in ((1.75 * fs, .05, .52), (1.15 * fs, .08, .14), (.2 * fs, .28, .50), (-.7 * fs, .25, .42), (-1.4 * fs, .06, .08))])
    # coat
    k.tint("deep", .6, ["torso", "tail", "head"], n=[0, 1, 0], nmin=.6, ax=[0, .75], soft=.5)
    k.tint("glint", .5, ["torso", "tail", "fore_*", "hind_*"], spots={"scale": .55, "min": .62, "seed": 11, "stretch": [1.6, 1.6, .45]})
    k.tint("deep", .45, ["torso", "tail", "fore_*", "hind_*"], spots={"scale": .8, "min": .62, "seed": 5, "stretch": [1.3, 1.3, .5]})
    k.tint("light", .75, ["torso"], n=[0, -1, 0], nmin=.25, z=[Z(-3.2), 99], soft=.6)
    k.tint("pale", .9, ["torso"], ball={"at": [0, Y(2.55), Z(3.5)], "r": [1.5, .95, 1.9]}, soft=.5)
    k.tint("pale", .92, ["head"], space="part", y=[-9, -.12 * h], z=[-.6 * h, 2.2 * h], soft=.22)
    k.tint("pale", 1, ["chin"])
    k.tint("points", .75, ["fore_*", "hind_*"], y=[-1, .95], soft=.5)
    k.tint("fishb", .9, ["catch"], n=[0, -1, 0], nmin=.3)
    k.tint("fishd", .8, ["catch"], n=[0, 1, 0], nmin=.3)
    k.coats = {"wild": {}} if young else {"wild": {}, "dark": {"colors": {"coat": "#4a3526", "deep": "#2e211a"}}}
    k.life = {"body": "body", "head": "head", "look": [["neck1", .3, .3, 0], ["neck2", .3, .3, 0], ["head", .4, .4, 0]], "ears": ["ear_l", "ear_r"], "ears_flat": [-30, 0, -20], "tail": ["tail0", "tail1", "tail2", "tail3"], "tail_stream": .3}
    k.look = {"rim": .22, "eye_shine": .35}
    motion(k, young, ln, lg, hs, H, F)
    return k


def motion(k, young, ln, lg, hs, H, F):
    tails = ["tail0", "tail1", "tail2", "tail3"]
    hipP, sho = (H[0][1], H[0][2]), (F[0][1], F[0][2])
    k.loop("stand", {"loin": [-4, 0, 0], "hind": [-5, 0, 0], "rib": [4, 0, 0], "chest": [2, 0, 0], "neck1": [-6, 0, 0], "head": [4, 0, 0], "tail0": [-3, 0, 0], "tail1": [-2, 0, 0]},
           [osc("chest", "rx", .8), osc("neck1", "ry", 7, .1), osc("head", "ry", 9, .2), osc("head", "rx", 2.5, .1, 3), osc(("tail1", "tail2", "tail3"), "ry", 5, .4)], 3.4)
    # the walk: head low, the whole of it winding from side to side, the tail trailed
    lat = {"hind_r": 0.0, "fore_r": .22, "hind_l": .5, "fore_l": .72}
    k.gait("walk", .40 * lg * k_size(k), .56, .62, .75 * lg, lat, {"body": [0, 0, 0, 0, -.35, 0], "loin": [-6, 0, 0], "hind": [-7, 0, 0], "rib": [6, 0, 0], "chest": [4, 0, 0], "neck1": [6, 0, 0], "neck2": [-4, 0, 0], "head": [-4, 0, 0], "tail1": [-3, 0, 0]},
           [osc("body", "y", .12, .3, 2), osc("hind", "ry", 9, .05), osc("loin", "ry", 6, .1), osc("rib", "ry", -5, .1), osc("chest", "ry", -7, .05), osc("neck1", "ry", 6, .15), osc("head", "ry", 5, .3), osc("body", "rz", 3, .3),
            osc("tail0", "ry", -8, .2), osc("tail1", "ry", -9, .35), osc("tail2", "ry", -10, .5), osc("tail3", "ry", -10, .65)], tuck=30)
    # the bound: fore feet down together, back thrown up in a hoop, hind feet down almost where the fore feet were, then out long
    k.gait("run", .92 * lg * k_size(k), .36, .30, 1.0 * lg, {"hind_l": 0.0, "hind_r": .05, "fore_l": .46, "fore_r": .53},
           {"body": [0, 0, 0, 0, .15, 0], "loin": [-9, 0, 0], "hind": [-10, 0, 0], "rib": [9, 0, 0], "chest": [8, 0, 0], "neck1": [-8, 0, 0], "head": [-6, 0, 0], "tail0": [10, 0, 0], "tail1": [-4, 0, 0]},
           [osc("body", "y", .75 * lg, .88), osc("body", "rx", 9, .62), osc("loin", "rx", -13, .90), osc("hind", "rx", -18, .92), osc("rib", "rx", 12, .86), osc("chest", "rx", 13, .84), osc("neck1", "rx", -13, .84), osc("head", "rx", -8, .9),
            osc("tail0", "rx", 24, .93), osc("tail1", "rx", 13, .02), osc("tail2", "rx", 12, .16), osc("tail3", "rx", 12, .30)], tuck=62)
    # it eats lying on its breast, the fish across its paws, tearing upward
    k.loop("graze", {"body": [-3, 0, 0, 0, -1.0 * lg, 0], "neck1": [-4, 0, 0], "neck2": [4, 0, 0], "head": [20, 0, 0], "jaw": [9, 0, 0], "tail0": [-6, -14, 0], "tail1": [0, -16, 0], "tail2": [0, -14, 0]},
           [osc("head", "rx", 3, 0, 2), osc("jaw", "rx", 5, 0, 6), osc("head", "rz", 4), osc("catch", "rx", 5, .1, 2), osc("tail3", "ry", 14, .2)], 2.6,
           feet={"fore_l": [-.25, .0, 2.3 * ln], "fore_r": [.25, .0, 2.3 * ln], "hind_l": [.45, 0, .5], "hind_r": [-.45, 0, .3]})
    bring(k, "graze", "head", (0, k.at["head"][1] - .75 * hs, k.at["head"][2] + 2.0 * hs), 1.45 if not young else 1.0, {"neck1": 20, "chest": 4, "head": 4})
    g = k.clips["graze"]                                              # crosswise in the teeth, a paw under each end
    m = where(k, g["pose"], "head", (0, k.at["head"][1] - .52 * hs, k.at["head"][2] + 1.95 * hs))
    g["pose"]["catch"] = prop(k, g["pose"], "catch", m, (0, 90, 8))
    ro = k.legs[0]["joints"][-1]
    g["feet"].update({n: [round(s * ((.62 if young else .85) - ro[0]), 2), round(max(.1, m[1] - (.62 if not young else .5)), 2), round(m[2] - .35 - ro[2], 2)] for n, s in (("fore_l", 1), ("fore_r", -1))})
    k.loop("drink", {"body": [6, 0, 0, 0, -.6 * lg, .3], "chest": [6, 0, 0], "neck1": [12, 0, 0], "neck2": [4, 0, 0], "head": [-10, 0, 0], "jaw": [4, 0, 0], "loin": [-4, 0, 0], "tail0": [-6, 0, 0]},
           [osc("jaw", "rx", 4, 0, 5), osc("head", "rx", 2.5, 0, 5), osc(("tail2", "tail3"), "ry", 8)], 2.2, feet={"fore_l": [.1, 0, .5], "fore_r": [-.1, 0, .3]})
    bring(k, "drink", "head", (0, k.at["head"][1] - .8 * hs, k.at["head"][2] + 2.2 * hs), .12, {"neck1": 20, "chest": 6, "head": -6})
    # seen: up on end like a post, paws hung, the tail its third leg
    up = about(k, hipP, -64, -.55 * lg, .55)
    k.loop("alert", {"body": up, "loin": [4, 0, 0], "hind": [8, 0, 0], "rib": [-4, 0, 0], "chest": [-6, 0, 0], "neck1": [16, 0, 0], "neck2": [16, 0, 0], "head": [30, 0, 0], "tail0": [40, 0, 0], "tail1": [16, 0, 0], "tail2": [4, 0, 0]},
           [osc("head", "ry", 16), osc("neck1", "ry", 8, .05), osc("chest", "rx", 1, 0, 3)], 3.2, feet={"fore_l": [-.1, 3.7 * lg, -1.6 * ln, 60], "fore_r": [.1, 3.55 * lg, -1.6 * ln, 60], "hind_l": [.25, 0, .3], "hind_r": [-.25, 0, .3]})
    # asleep: rolled round on itself, nose on the root of the tail
    k.loop("sleep", {"body": [0, 0, 6, 0, -1.6, 0], "rib": [0, 24, 0], "chest": [2, 30, 0], "neck1": [6, 34, 0], "neck2": [4, 28, 0], "head": [-2, 22, 8], "loin": [0, -24, 0], "hind": [2, -30, 0], "tail0": [-4, -34, 0], "tail1": [-4, -34, 0], "tail2": [0, -30, 0], "tail3": [0, -26, 0]},
           [osc("rib", "rx", 1.5), osc("chest", "rx", 1.2, .05), osc("body", "y", .06, .05), osc("tail3", "ry", 3, .3)], 4.6, feet={"fore_l": [-.3, 2.3 * lg, .5, 40], "fore_r": [.3, 2.3 * lg, .5, 40], "hind_l": [-.2, 2.3 * lg, .9, 0], "hind_r": [.2, 2.3 * lg, .9, 0]}, attach=1)
    k.lies.append("sleep")
    # in the water: y = 0 is the water line; a flat head, a wet back, the end of the rudder
    hang = {n: [0, .9 * lg, (-.7 if n[0] == "h" else -.3), 0] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
    sink = -(k.at["body"][1] + .62)
    k.gait("swim", .62 * k_size(k), .55, .42, 1.0, {"fore_l": 0, "hind_r": .1, "fore_r": .5, "hind_l": .6}, {"body": [-4, 0, 0, 0, sink, 0], "neck1": [-12, 0, 0], "neck2": [-6, 0, 0], "head": [20, 0, 0], "tail0": [14, 0, 0], "tail1": [8, 0, 0], "tail2": [4, 0, 0]},
           [osc("body", "y", .14, .1, 2), osc("chest", "ry", 4), osc("hind", "ry", -8), osc("neck1", "ry", -4), osc("head", "ry", 3, .1), osc("loin", "rx", 3, .1, 2), osc("tail0", "ry", 12, .15), osc("tail1", "ry", 14, .3), osc("tail2", "ry", 16, .45), osc("tail3", "ry", 16, .6)], tuck=50, feet=hang)
    k.clips["swim"]["attach"] = 1
    k.under["swim"] = True
    away = {n: [0, 1.0 * lg, (-1.8 if n[0] == "h" else -1.6), 40] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
    k.once("dive", [(0, {"body": [-4, 0, 0, 0, sink, 0], "neck1": [-12, 0, 0], "neck2": [-6, 0, 0], "head": [20, 0, 0], "tail0": [14, 0, 0], "tail1": [8, 0, 0], "tail2": [4, 0, 0]}, hang, 1),
                    (.22, {"body": [-8, 0, 0, 0, sink + .8, .8], "rib": [16, 0, 0], "chest": [16, 0, 0], "neck1": [16, 0, 0], "neck2": [14, 0, 0], "head": [14, 0, 0], "loin": [-6, 0, 0], "hind": [-4, 0, 0], "tail0": [8, 0, 0]}, away, 1),
                    (.48, {"body": [40, 0, 0, 0, sink - .6, 3.4], "rib": [16, 0, 0], "chest": [12, 0, 0], "neck1": [8, 0, 0], "neck2": [4, 0, 0], "head": [0, 0, 0], "loin": [-16, 0, 0], "hind": [-18, 0, 0], "tail0": [-14, 0, 0], "tail1": [-10, 0, 0]}, away, 1),
                    (.74, {"body": [62, 0, 0, 0, sink - 6.5, 6.0], "chest": [2, 0, 0], "hind": [-6, 0, 0], "tail0": [-12, 0, 0], "tail1": [-12, 0, 0], "tail2": [-8, 0, 0]}, away, 1),
                    (1, {"body": [48, 0, 0, 0, sink - 15, 11.0], "neck1": [-6, 0, 0], "head": [-4, 0, 0], "tail0": [4, 0, 0], "tail1": [6, 0, 0]}, away, 1)], 1.2)
    k.under["dive"] = True
    # at play: flat out, over on its back with all four paws busy, on round, and up
    paws = lambda a, b: {"fore_l": [-.3, 1.0 + a, .5 + b, 30], "fore_r": [.3, 1.0 - a, .5 - b, 30], "hind_l": [0, 1.0 - a, .4 + b, 0], "hind_r": [0, 1.0 + a, .4 - b, 0]}     # noqa: E731
    bow = {"fore_l": [.2, 0, 1.2 * ln], "fore_r": [-.2, 0, 1.0 * ln]}
    tuck = {n: [0, 2.0 * lg, .8 if n[0] == 'h' else -.2, 0] for n in ('fore_l', 'fore_r', 'hind_l', 'hind_r')}
    keys = [(0, {"body": [8, 0, 0, 0, -.7, 0], "chest": [8, 0, 0], "neck1": [-14, 0, 0], "head": [-6, 0, 0], "hind": [4, 0, 0], "tail0": [16, 0, 0], "tail1": [8, 0, 0]}, bow, 0),
            (.14, {"body": [2, 0, 60, .3, -1.6, 0], "chest": [0, 12, 0], "neck1": [0, 16, 0], "hind": [0, -14, 0]}, tuck, 1),
            (.28, {"body": [0, 0, 165, .3, -1.6, 0], "rib": [0, 8, 0], "neck1": [16, 14, 0], "neck2": [8, 0, 0], "head": [14, 0, 0], "hind": [-10, -10, 0], "tail0": [34, 0, 0], "tail1": [6, 0, 0], "jaw": [14, 0, 0]}, paws(.6, .3), 1),
            (.40, {"body": [0, 0, 192, 0, -1.6, 0], "rib": [0, -10, 0], "neck1": [20, -14, 0], "neck2": [8, 0, 0], "head": [14, 0, 0], "hind": [-10, 12, 0], "tail0": [34, 14, 0], "tail1": [6, 0, 0], "jaw": [22, 0, 0]}, paws(-.6, -.3), 1),
            (.52, {"body": [0, 0, 170, 0, -1.6, 0], "rib": [0, 10, 0], "neck1": [18, 14, 0], "neck2": [8, 0, 0], "head": [14, 0, 0], "hind": [-10, -12, 0], "tail0": [34, -14, 0], "tail1": [6, 0, 0], "jaw": [10, 0, 0]}, paws(.6, .3), 1),
            (.64, {"body": [0, 0, 200, 0, -1.6, 0], "neck1": [16, -10, 0], "head": [14, 0, 0], "hind": [-8, 8, 0], "tail0": [32, 0, 0], "tail1": [6, 0, 0], "jaw": [18, 0, 0]}, paws(-.5, .2), 1),
            (.78, {"body": [2, 0, 300, -.3, -1.6, 0], "chest": [0, -12, 0], "neck1": [0, -16, 0], "hind": [0, 14, 0]}, tuck, 1),
            (.90, {"body": [0, 0, 360, 0, -.4, 0], "loin": [-8, 0, 0], "hind": [-10, 0, 0], "rib": [8, 0, 0], "chest": [6, 0, 0], "tail0": [10, 0, 0]}, None, 0),
            (1, {"body": [8, 0, 360, 0, -.7, 0], "chest": [8, 0, 0], "neck1": [-14, 0, 0], "head": [-6, 0, 0], "hind": [4, 0, 0], "tail0": [16, 0, 0], "tail1": [8, 0, 0]}, bow, 0)]
    k.once("play", keys, 3.0)
    del k.clips["play"]["once"]
    for q in k.clips["play"]["keys"][1:7]:
        q["lies"] = True
    k.lies.append("play")
    k.once("dead", [(0,), (1, {"body": [0, 0, 80, 0, -2, 0]})], .8)
    web = {"fore": [".#.#.#.", ".#.#.#.", "#######", "#.###.#", "..###..", "..###.."], "hind": [".#.#.#.", ".#.#.#.", "#######", "#.###.#", ".#####.", "..###..", "..###..", "..##..."]}
    k.track = {"prints": web, "cell_m": .01 if not young else .007, "stride_m": .4 if not young else .22, "gauge_m": .13 if not young else .08, "order": "bounds: four prints in a slanting clump, the hind over the fore, then a long gap; walking, pairs with the drag of the tail between",
               "doc": "Webbed toes round a broad pad, four together and a leap between, and on a bank a slide worn smooth where it goes down on its belly."}


def k_size(k):
    return 1.0


SPECIES = {"otter": otter, "otter_young": lambda: otter(True)}
