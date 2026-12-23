"""The hedgehog: a low dome of quills on quick short legs, a pointed wet snout, a pale skirt of coarse hair. It trundles,
rolling from side to side, and when it is met it shuts: the back's joints lie high under the quills, so that the back goes round
a ball that is inside the body in every other clip (`pith`), and head and feet are drawn into it."""
import math

from make_wild import Beast, osc

BODY = [(-4.3, 2.3, .75, .85, "hind"), (-3.6, 2.7, 1.65, 1.75, "hind"), (-2.3, 2.95, 2.2, 2.05, "loin"), (-.6, 3.1, 2.4, 2.15, "body"), (1.0, 3.05, 2.25, 2.05, "rib"), (2.4, 2.95, 1.85, 1.75, "chest"), (3.3, 3.0, 1.35, 1.25, "neck1")]


def hedgehog():
    k = Beast("hedgehog", "A hedgehog: a trundling dome of quills, a wet pointed snout, a ball when it is met.", .25, .40)
    k.colors.update({"coat": "#8b7760", "quill": "#4b3d31", "tip": "#a7967a", "deep": "#2e251f", "light": "#b3a288", "mask": "#4a382c", "skin": "#1f1816", "points": "#5a473a", "inner": "#6b5548"})
    k.mats.update({"spines": {"kind": "hair", "color": "quill"}, "tip": {"kind": "matte", "color": "tip"}, "hair": {"kind": "hair", "color": "coat"}, "paw": {"kind": "coat", "color": "points"}, "skin": {"kind": "matte", "color": "skin"}})
    k.finish["spines"] = {"grain": .34, "streak": 6, "top": .08, "under": .2, "edge": .05}
    k.finish["hair"] = {"grain": .22, "streak": 5, "top": .05, "under": .2, "edge": .05}
    k.frame4([(4.1, -2.9), (4.4, -1.5), (4.5, 0), (4.4, 1.2), (4.1, 2.3)], [(3.6, 3.1), (2.9, 3.4)], (2.55, 3.8), (-.35, .3), (.72, .75, -.05), [(2.0, -4.0)])
    k.bone("pith", [0, 3.0, -.4], "body")
    for b, z in (("skirt", -.4), ("skirtb", -2.0), ("skirtf", 1.2)):
        k.bone(b, [0, 1.3, z], "body")
    k.path("torso", "spines", [(y, z, w, h, b, {"top": .8}) for z, y, w, h, b in BODY], c=.75)
    k.path("belly", "hair", [(1.5, -3.6, 1.2, .55, "hind"), (1.35, -2.0, 1.95, .62, "skirtb"), (1.3, -.4, 2.15, .62, "skirt"), (1.35, 1.2, 2.0, .62, "skirtf"), (1.6, 2.8, 1.5, .7, "chest")], c=.25)
    # brow: the quills come down to the eyes
    k.on("head", "hair", "head", None, [(-1.1, .15, 1.15, 1.05), (-.2, .1, 1.1, 1.0), (.7, -.05, .78, .70), (1.5, -.12, .42, .38), (2.15, -.06, .24, .22)], at=[0, 2.55, 3.8], c=.35, dir=-10)
    k.on("chin", "hair", "jaw", "head", [(.2, -.72, .5, .2), (1.55, -.48, .22, .11)])
    k.on("nose", "skin", "head", "head", [(2.0, .0, .20, .19), (2.4, .06, .15, .14)])
    k.on("ear_l", "paw", "ear_l", "head", [(-.15, 0, .30, .14), (.25, 0, .36, .13), (.5, 0, .2, .08)], at=[.72, .75, -.05], dir=95, rot=[0, 0, -30])
    k.eye([.74, .22, .78], .15, .15, .08)
    F = [(1.35, 2.1, 1.9), (1.55, 1.25, 1.25), (1.35, .32, 1.85), (1.35, 0, 2.05)]
    k.limb("fore_l", "chest", F, [22, -62], [(0, -.2, .4, .5), (0, 1.0, .40, .42), (1, 1.0, .28, .30)], c=0, glide=.3)
    H = [(1.35, 2.1, -2.2), (1.65, 1.3, -1.45), (1.4, .32, -2.45), (1.4, 0, -2.05)]
    k.limb("hind_l", "hind", H, [-34, 66], [(0, -.2, .45, .65), (0, 1.0, .46, .52), (1, 1.0, .29, .32)], c=0, glide=.3)
    for n, J, b in (("fore", F, .75), ("hind", H, .95)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "paw", n + "_l2", [(z - .4, x, .20, .28, .19), (z + b * .5, x, .16, .36, .15), (z + b, x, .07, .30, .06)])
    k.path("tail", "hair", [(2.0, -4.0, .22, .2, "tail0"), (1.7, -4.75, .08, .08, "tail0")])
    # the quills that stand out of the mass
    n = 0
    for i, (z, y, w, h, b) in enumerate(BODY[1:], 1):
        for a in ((0, 26, 52, 78) if i % 2 else (13, 39, 65, 91)):
            if i in (1, 6) and a in (26, 78, 13, 91):
                continue
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            p = (w * s * .9, y + h * c * .9, z)
            lean = -.75 + .1 * i
            d = (s * .62, c * .62 + .08, lean)
            m = math.sqrt(sum(v * v for v in d))
            L = (.95 if i < 6 else .8) * (1 + .22 * math.sin(n * 2.4))
            q = [p[j] + d[j] / m * L for j in range(3)]
            k.tube("q%d%s" % (n, "_l" if a else ""), "tip", b, [[*p, .15, .15], [*q, .03, .03]], caps=[False, False])
            n += 1
    k.part({"name": "pith", "mat": "spines", "bone": "pith", "at": [0, 3.0, -.4], "c": .6, "rings": [{"s": s, "w": w, "h": w} for s, w in ((-2.05, .8), (-1.4, 1.6), (0, 2.08), (1.4, 1.6), (2.05, .8))]})
    k.tint("tip", .75, ["torso", "pith"], spots={"scale": .42, "min": .60, "seed": 3, "stretch": [.6, .6, 1.8]})
    k.tint("deep", .7, ["torso", "pith"], spots={"scale": .55, "min": .60, "seed": 9, "stretch": [.6, .6, 1.8]})
    k.tint("light", .5, ["belly", "head"], spots={"scale": .6, "min": .58, "seed": 5})
    k.tint("mask", .85, ["head"], space="part", z=[.25, 9], y=[-.25, .5], soft=.3)
    k.tint("mask", .5, ["belly"], y=[-1, 1.1], soft=.4)
    k.coats = {"wild": {}, "pale": {"colors": {"coat": "#a08c72", "quill": "#5e4d3d", "tip": "#bdad90"}}}
    k.look = {"rim": .25}
    motion(k)
    return k


TURN = {"hind": -118, "loin": -56, "body": 0, "rib": 46, "chest": 92, "neck1": 132}
MID = (2.85, -.6)                                                     # the middle of the ball, on the body as it stands


def ball(k, R):
    """The pose of the shut animal: every ring of the back is set with its top on a circle of radius R about MID, square to it."""
    at = {b: (k.at[b][1], k.at[b][2]) for b in k.at}
    ring = {b: (y + h, z) for z, y, w, h, b in BODY}
    ring["hind"] = (BODY[1][1] + BODY[1][3], BODY[1][0])
    spun = lambda a, y, z: (y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a))      # noqa: E731
    up = {"rib": "body", "chest": "rib", "neck1": "chest", "loin": "body", "hind": "loin", "neck2": "neck1", "head": "neck2", "pith": "body", "skirt": "body", "skirtb": "body", "skirtf": "body"}
    turn = dict(TURN, neck2=140, head=165, pith=0, skirt=0, skirtb=0, skirtf=0)
    to = {"body": at["body"]}                                          # where each joint comes to be
    pose = {}
    for b in ("rib", "chest", "neck1", "loin", "hind", "neck2", "head", "pith", "skirt", "skirtb", "skirtf"):
        a = math.radians(turn[b])
        if b in ring:
            v = spun(a, ring[b][0] - at[b][0], ring[b][1] - at[b][1])
            to[b] = (MID[0] + R * math.cos(a) - v[0], MID[1] + R * math.sin(a) - v[1])
        elif b == "head":                                             # its middle to the middle
            v = spun(a, 0, .7)
            to[b] = (MID[0] - v[0], MID[1] - v[1])
        else:
            to[b] = {"neck2": MID, "pith": MID, "skirt": (MID[0] - .3, MID[1]), "skirtb": (MID[0], MID[1] - .7), "skirtf": (MID[0], MID[1] + .7)}[b]
        q = up[b]
        w = math.radians(turn[q])
        v = spun(-w, to[b][0] - to[q][0], to[b][1] - to[q][1])
        pose[b] = [turn[b] - turn[q], 0, 0, 0, round(v[0] - (at[b][0] - at[q][0]), 2), round(v[1] - (at[b][1] - at[q][1]), 2)]
    pose["ear_l"], pose["ear_r"] = [-60, 0, 0, -.2, -.3, 0], [-60, 0, 0, .2, -.3, 0]
    pose["tail0"] = [0, 0, 0, 0, .6, 1.2]
    return pose


def tucked(k):
    out = {}
    for n, x, z, y1, z1, p in (("fore", 1.35, 2.05, 2.5, 1.5, 0), ("hind", 1.4, -2.05, 3.0, -2.5, 45)):       # found by trial: what lies nearest the middle
        for s, m in (("_l", 1), ("_r", -1)):
            out[n + s] = [round(m * (.8 - x), 2), y1, round(z1 - z, 2), p]
    return out


def motion(k):
    nose = [osc("head", "ry", 7, 0, 2), osc("head", "rx", 3, .1, 4)]
    k.loop("stand", {}, [osc("rib", "rx", 1.2, 0, 2), osc("neck1", "ry", 6, .2)] + nose, 2.6)
    k.gait("walk", .22, .36, .60, .5, {"hind_l": 0, "fore_l": .22, "hind_r": .5, "fore_r": .72}, {"neck1": [10, 0, 0], "head": [-4, 0, 0]},
           [osc("body", "rz", 5, .85), osc("body", "x", .18, .85), osc("hind", "ry", 6, .02), osc("chest", "ry", -4, .1), osc("body", "y", .08, .3, 2), osc("head", "ry", 5, .3), osc("head", "rx", 3, .2, 2)], tuck=20)
    k.gait("run", .34, .24, .48, .7, {"hind_l": 0, "fore_r": .06, "hind_r": .5, "fore_l": .56}, {"body": [0, 0, 0, 0, .45, 0], "neck1": [-4, 0, 0]},
           [osc("body", "rz", 6, .85), osc("body", "x", .2, .85), osc("hind", "ry", 8, .02), osc("chest", "ry", -6, .1), osc("body", "y", .16, .3, 2)], tuck=30)
    k.loop("graze", {"body": [5, 0, 0, 0, -.1, 0], "neck1": [20, 0, 0], "neck2": [8, 0, 0], "head": [6, 0, 0]}, [osc("neck1", "ry", 12), osc("head", "rx", 6, 0, 5), osc("jaw", "rx", 7, 0, 5), osc("body", "rz", 1.5, .2)], 2.2)
    k.loop("drink", {"body": [5, 0, 0, 0, -.1, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [-8, 0, 0], "jaw": [4, 0, 0]}, [osc("jaw", "rx", 5, 0, 5), osc("head", "rx", 2, 0, 5)], 2.0)
    # up on its toes, the snout working
    k.loop("alert", {"body": [-13, 0, 0, 0, .35, 0], "neck1": [-20, 0, 0], "neck2": [-12, 0, 0], "head": [8, 0, 0]}, [osc("head", "rx", 4, 0, 6), osc("neck1", "ry", 8)], 2.4)
    shut = ball(k, 2.4)
    part = lambda t, **kw: {b: [round(x * t, 2) for x in v] for b, v in dict(shut, **kw).items()}      # noqa: E731
    feet = lambda t: {n: [round(x * t, 2) for x in v] for n, v in tucked(k).items()}      # noqa: E731
    k.shut_feet = feet(1)
    k.once("curl", [(0,), (.22, dict(part(.22), body=[0, 0, 0, 0, -.3, 0], neck1=[10, 0, 0, 0, 0, -.5], neck2=[6, 0, 0, 0, .2, -.7], head=[16, 0, 0, 0, .3, -.7])), (.55, dict(part(.62), neck1=part(.8)["neck1"], neck2=part(1)["neck2"], head=part(1)["head"]), feet(.8)), (.8, part(1.03), feet(1)), (1, part(1), feet(1))], .75)
    for q in k.clips["curl"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("curl")
    k.loop("sleep", dict(part(.97)), [osc("rib", "rx", 1.4), osc("loin", "rx", -1.4)], 4.2, feet=feet(1), attach=1)
    k.lies.append("sleep")
    k.own_death = True
    limp = {"fore_l": [-.1, .3, -.3, 30], "fore_r": [.1, .3, 0, 30], "hind_l": [-.1, .3, -.6, 40], "hind_r": [.1, .2, -.3, 40]}
    down = {"body": [0, 0, 76, 0, -1.4, 0], "neck1": [8, 0, 4], "head": [6, 0, 4], "jaw": [9, 0, 0], "rib": [5, 0, 0], "loin": [-5, 0, 0]}
    k.once("dead", [(0,), (.3, {"body": [3, 0, 10, 0, -.9, 0], "neck1": [14, 0, 0]}), (.62, down, limp), (.74, dict(down, body=[0, 0, 70, 0, -1.3, 0]), limp), (.87, down, limp), (1, down, limp)], .6)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#..#..#", ".#.#.#.", ".......", "..###..", ".#####.", ".#####.", "..#.#.."], "hind": [".#.#.#.", ".#.#.#.", ".......", "..###..", "..###..", "..###..", "...#..."]}, "cell_m": .005, "stride_m": .09, "gauge_m": .06, "order": "left and right close together, the hind just behind the fore, the belly hair brushing between",
               "doc": "Little hands set wide apart, wandering, with a brushed line between them: it goes from slug to slug."}


SPECIES = {"hedgehog": hedgehog}
