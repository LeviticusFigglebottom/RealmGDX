"""The stag beetle, one a span long: a flat dark casket on six thorned legs, with a cock's jaws like a stag's antlers. Three
feet are always down (fore and hind of one side with the middle one of the other). The stick it carries is a bone of its own
(`catch`), along the inside of the body in every clip but `carry`."""
import math

from make_wild import Beast, osc

LEGS = [("la", 1.15, 1.9, 48, 4.3), ("lb", 1.25, .2, -4, 4.5), ("lc", 1.15, -1.2, -44, 5.2)]     # name, hip x, hip z, the way it points, how far
REST = {}


def stag_beetle():
    k = Beast("stag_beetle", "A stag beetle a span long: chestnut wing cases, a square head, jaws like antlers.", .25, .335)
    k.colors.update({"shell": "#3a2119", "deep": "#1d1513", "light": "#5f3a28", "black": "#1c1817", "edge": "#3b3330", "jaw": "#4c231b", "wood": "#6a583f", "bark": "#43382b", "rot": "#a68e68", "hair": "#8a6a3c", "belly": "#2a1f1a"})
    k.mats.update({"shell": {"kind": "chitin", "color": "shell"}, "black": {"kind": "chitin", "color": "black"}, "jaw": {"kind": "chitin", "color": "jaw"}, "wood": {"kind": "matte", "color": "wood"}, "hair": {"kind": "hair", "color": "hair"}})
    k.finish["all"] = {"grain": .12, "streak": 3, "top": .10, "under": .24, "edge": .10}
    k.bone("body", [0, 1.75, 0])
    k.bone("thorax", [0, 1.75, 1.25], "body")
    k.bone("head", [0, 1.7, 2.75], "thorax")
    k.bone("jaw_l", [.55, 1.65, 4.05], "head", True)
    k.bone("feel_l", [1.0, 1.75, 3.6], "head", True)
    k.bone("catch", [0, 1.62, -1.35], "body")
    k.life = {"body": "body", "head": "head", "look": [["head", .4, .3, 0]]}
    # wing cases: two, with the seam between them; the belly under
    k.path("case_l", "shell", [(1.95, 1.1, .78, .62, "body"), (2.1, .3, .92, .80, "body"), (2.1, -1.6, .96, .84, "body"), (1.9, -3.4, .78, .66, "body"), (1.55, -4.6, .30, .26, "body")], c=.34, x=0)
    for q in k.parts[-1]["rings"]:
        q["x"] = round(q["w"] + .03, 3)
    k.path("under", "black", [(1.35, 1.3, 1.2, .38, "body"), (1.2, -.4, 1.45, .42, "body"), (1.2, -2.2, 1.35, .40, "body"), (1.35, -4.0, .65, .28, "body")], c=.2)
    k.path("scut", "black", [(1.9, .95, .30, .5, "body"), (2.35, .55, .28, .5, "body"), (2.3, -.25, .05, .4, "body")])
    k.path("thorax", "black", [(1.75, .9, 1.55, .70, "thorax"), (1.8, 1.5, 1.86, .84, "thorax"), (1.75, 2.35, 1.72, .78, "thorax"), (1.7, 2.8, 1.3, .60, "thorax")], c=.38)
    k.path("head", "black", [(1.7, 2.6, 1.15, .52, "head"), (1.75, 3.0, 1.62, .62, "head", {"top": .8}), (1.78, 3.75, 1.55, .58, "head", {"top": .78}), (1.68, 4.15, .95, .42, "head")], c=.24)
    k.tube("jaw_l", "jaw", "jaw_l", [[.62, 1.7, 3.85, .42, .34], [1.25, 1.78, 4.9, .36, .27], [1.62, 1.9, 6.0, .30, .22], [1.36, 2.0, 7.1, .24, .18], [.62, 2.05, 7.75, .05, .05]])
    k.tube("tine_l", "jaw", "jaw_l", [[1.45, 1.88, 5.7, .24, .17], [.72, 1.92, 5.85, .04, .04]])
    k.tube("fork_l", "jaw", "jaw_l", [[1.36, 2.0, 6.95, .2, .15], [1.55, 2.1, 7.95, .04, .04]])
    k.on("eye_l", "eye", "head", None, [(-.24, 0, .16, .2), (.24, 0, .16, .2)], at=[1.60, 1.78, 3.3])
    k.tube("feel_l", "black", "feel_l", [[1.0, 1.75, 3.75, .10, .10], [2.15, 1.95, 4.15, .08, .08]])
    k.tube("feelb_l", "hair", "feel_l", [[2.1, 1.95, 4.1, .08, .08], [2.55, 1.9, 4.95, .15, .1]])
    for n, hx, hz, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        P = lambda t, y: [round(hx + c * reach * t, 2), y, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[hx, 1.35, hz], P(.40, 2.35), P(.76, .55), P(1, 0)]
        k.leg(n + "_l", "body", J, [18, -48, 24], 0, axis=[round(-s, 3), 0, round(c, 3)])
        k.tube(n + "a_l", "black", n + "_l0", [J[0] + [.26, .32], P(.2, 1.92) + [.34, .38], J[1] + [.22, .24]])
        k.tube(n + "b_l", "black", n + "_l1", [P(.39, 2.40) + [.21, .21], P(.62, 1.27) + [.26, .27], J[2] + [.15, .15]])
        k.tube(n + "t_l", "black", n + "_l1", [P(.62, 1.35) + [.14, .14], P(.76, 1.55) + [.02, .02]])
        k.tube(n + "c_l", "black", n + "_l2", [P(.75, .58) + [.10, .10], P(.98, .10) + [.09, .08], P(1.08, .02) + [.02, .02]])
        REST[n] = (c * reach, s * reach, hx, hz)
    k.part({"name": "catch", "mat": "wood", "bone": "catch", "at": [0, 1.62, -1.35], "c": .1, "rings": [{"s": -2.5, "w": .24, "h": .24}, {"s": -.4, "w": .28, "h": .26}, {"s": 1.2, "w": .25, "h": .27}, {"s": 2.6, "w": .20, "h": .20}]})
    k.tint("bark", .8, ["catch"], spots={"scale": .5, "min": .5, "seed": 2, "stretch": [.5, .5, 2]})
    k.tint("rot", .9, ["catch"], z=[-9, -4.05])
    k.tint("rot", .9, ["catch"], z=[.95, 9])
    k.tint("light", .55, ["case_l", "case_r"], ball={"at": [0, 3.0, -.6], "r": [1.7, .9, 3.2]}, soft=.7)
    k.tint("deep", .6, ["case_l", "case_r"], spots={"scale": .7, "min": .60, "seed": 8, "stretch": [.6, .6, 1.8]})
    k.tint("deep", .8, ["case_l", "case_r"], ax=[0, .16])
    k.tint("edge", .6, ["thorax", "head", "under"], spots={"scale": .6, "min": .60, "seed": 6})
    k.tint("edge", .7, ["l?a_*", "l?b_*"], spots={"scale": .5, "min": .58, "seed": 11})
    k.tint("deep", .7, ["jaw_*", "fork_*"], z=[6.6, 9], soft=.8)
    k.coats = {"wild": {}, "black": {"colors": {"shell": "#231a18", "light": "#3e2d26", "jaw": "#2f1a16"}}}
    k.look = {"rim": .4}
    motion(k)
    return k


def motion(k):
    tri = {"la_l": 0, "lc_l": .04, "lb_r": .02, "la_r": .5, "lc_r": .54, "lb_l": .52}
    feel = [osc("feel_l", "ry", 16, 0, 3), osc("feel_r", "ry", 16, .35, 3), osc("feel_l", "rz", 8, .2, 2), osc("feel_r", "rz", 8, .5, 2)]
    both = lambda b, *v: {b + "_l": list(v), b + "_r": [v[0], -v[1], -v[2], *([-v[3], *v[4:]] if len(v) > 3 else [])]}          # noqa: E731
    k.loop("stand", {}, [osc("body", "y", .05), osc("head", "ry", 3, .1), *[osc(j, "ry", s * 2.5, .1, 2) for j, s in (("jaw_l", 1), ("jaw_r", -1))]] + feel, 3.2)
    stiff = [osc("body", "ry", 3, .0), osc("body", "rz", 2.2, .25), osc("body", "y", .07, .1, 2), osc("thorax", "ry", -2.5, .05), osc("head", "ry", 3, .1)]
    k.gait("walk", .30, .58, .56, .7, tri, {"body": [-2, 0, 0, 0, .1, 0]}, stiff + feel, tuck=10)
    k.gait("run", .40, .34, .52, .8, tri, {"body": [-3, 0, 0, 0, .3, 0]}, [dict(o, amp=o["amp"] * 1.3) for o in stiff] + feel, tuck=14)
    # the stick, held across in the jaws, the fore end up under the weight of it
    hold = {"body": [-7, 0, 0, 0, .35, 0], "head": [-8, 0, 0], **both("jaw", 0, -9, 0), "catch": [4, 90, 6, 0, .85, 7.35]}
    k.gait("carry", .24, .60, .60, .7, tri, hold, [osc("body", "ry", 4, 0), osc("body", "rz", 3, .25), osc("body", "y", .08, .1, 2), osc("head", "ry", 5, .15), osc("head", "rz", 3, .3)] + feel, tuck=10)
    k.loop("graze", {"body": [6, 0, 0, 0, -.2, .3], "head": [9, 0, 0], **both("jaw", 0, 12, 0), "feel_l": [14, -14, 0], "feel_r": [14, 14, 0]}, [osc("head", "rx", 3, 0, 3), osc("body", "rx", 1, .1), *feel[:2]], 2.6)
    k.loop("drink", {"body": [6, 0, 0, 0, -.25, .3], "head": [9, 0, 0], **both("jaw", 0, 8, 0)}, [osc("head", "rx", 2, 0, 4), *feel[:2]], 2.4)
    # reared on its hind legs, the jaws up and open: at you
    reared = {"body": [-27, 0, 0, 0, 1.0, -.6], "thorax": [-7, 0, 0], "head": [-9, 0, 0], **both("jaw", 0, 20, 0), "feel_l": [-20, 10, 0], "feel_r": [-20, -10, 0]}
    up = {"la_l": [.4, 3.2, .3], "la_r": [-.4, 3.2, .3]}
    k.loop("alert", reared, [osc("body", "rx", 1.4), osc("body", "ry", 3, .2), osc("jaw_l", "ry", 5, 0, 2), osc("jaw_r", "ry", -5, 0, 2)] + feel, 2.4, feet=up)
    snap = lambda t, a, j: {"t": t, "pose": {**reared, "body": [-27 + a, 0, 0, 0, 1.0 - a * .02, -.6 + a * .05], **both("jaw", 0, j, 0)}, "feet": {n: [v[0], round(v[1] - a * .05, 2), v[2]] for n, v in up.items()}}      # noqa: E731
    k.clips["threat"] = {"cycle_s": 1.5, "keys": [snap(0, 0, 24), snap(.30, -4, 30), snap(.42, 14, -6), snap(.52, 14, -8), snap(.75, 2, 18), snap(1, 0, 24)]}
    fold = {}
    for n, (x, z, hx, hz) in REST.items():
        for s, m in (("_l", 1), ("_r", -1)):
            fold[n + s] = [round(-m * x * .34, 2), 0, round(-z * .30, 2)]
    k.loop("sleep", {"body": [0, 0, 0, 0, -.7, 0], "head": [5, 0, 0], **both("feel", 10, 50, 0), **both("jaw", 0, -5, 0)}, [osc("body", "y", .05)], 5.0, feet=fold)
    k.lies.append("sleep")
    # over on its back, the legs paddle and draw in
    k.own_death = True

    def drawn(t, y, wag=0.0):
        o = {}
        for i, (n, (x, z, hx, hz)) in enumerate(REST.items()):
            for s, m in (("_l", 1), ("_r", -1)):
                w = wag * (1 if (i + (m > 0)) % 2 else -1)
                o[n + s] = [round(-m * x * t, 2), round(y + w * .4, 2), round(-z * t + w, 2)]
        return o
    back = lambda a, y: {"body": [0, 0, a, 0, y, 0], "head": [6, 0, 0], **both("jaw", 0, 14, 0)}                                  # noqa: E731
    k.once("dead", [(0,), (.16, {"body": [-8, 0, 40, 0, .9, 0]}, drawn(.2, 1.4)), (.36, back(178, .4), drawn(.2, -.6, .5)), (.5, back(172, .4), drawn(.3, -.7, -.6)), (.64, back(180, .4), drawn(.42, -.6, .5)), (.8, back(178, .4), drawn(.55, -.5, -.2)), (1, back(178, .4), drawn(.66, -.5))], 1.5)
    ks = k.clips["dead"]["keys"]
    ks[1]["attach"] = .6
    for q in ks[2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": [".#.", "#.#"], "hind": ["#.", ".#", ".#"]}, "cell_m": .004, "stride_m": .10, "gauge_m": .16, "order": "threes: two pricks on one side and one on the other, turn about",
               "doc": "A seam of pinpricks in the dust, and down the middle of it, now and then, the scrape of something dragged."}


SPECIES = {"stag_beetle": stag_beetle}
