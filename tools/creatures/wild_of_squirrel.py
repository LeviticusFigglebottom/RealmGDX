"""The red squirrel: an arched back, great haunches, tufted ears, and a brush as big as the rest of it carried up behind.
It hops, all four feet in turn by pairs, and checks between hops; it eats sitting up with the nut in both hands.
`climb` and `cling`: the trunk's bark is the plane z = 0, the squirrel is on its +z side, belly to -z, head up (+y).
The nut is a bone of its own (`catch`), inside the head until it eats."""
from make_wild import Beast, about, bring, osc, where

TAILS = ["tail%d" % i for i in range(5)]


def squirrel():
    k = Beast("squirrel", "A red squirrel: tufted ears, a cream belly, a brush carried in an S over its back.", .28, .36)
    k.colors.update({"coat": "#774330", "deep": "#4b2b20", "light": "#94694a", "pale": "#d6c9b0", "points": "#653b2a", "skin": "#2a1a16", "nut": "#a37c45", "cap": "#54402a", "inner": "#a87a58"})
    k.mats.update({"brush": {"kind": "hair", "color": "coat"}, "paw": {"kind": "coat", "color": "points"}, "skin": {"kind": "matte", "color": "skin"}, "nut": {"kind": "matte", "color": "nut"}})
    k.finish["brush"] = {"grain": .26, "streak": 4, "top": .08, "under": .2, "edge": .05}
    T = [(2.9, -3.0), (3.2, -4.5), (4.9, -5.7), (7.0, -6.0), (8.9, -5.4), (10.0, -4.2)]
    k.frame4([(3.2, -1.9), (3.4, -.9), (3.4, 0), (3.3, .9), (3.2, 1.7)], [(3.5, 2.5), (3.9, 3.1)], (4.4, 3.7), (-.45, .3), (.62, .62, -.15), T[:5])
    k.bone("catch", [0, 4.4, 4.1], "head")
    k.path("torso", "coat", [(2.6, -3.5, .75, .8, "hind"), (2.8, -2.8, 1.35, 1.45, "hind"), (3.15, -1.5, 1.5, 1.7, "hind"), (3.35, -.2, 1.32, 1.5, "body"), (3.3, 1.0, 1.15, 1.32, "rib"), (3.4, 2.1, 1.0, 1.15, "chest"), (3.8, 2.95, .86, .95, "neck1"), (4.2, 3.6, .78, .8, "head")], c=.5, caps=[True, False])
    k.on("head", "coat", "head", None, [(-.8, .02, .66, .66), (-.25, .08, .96, .95), (.55, .05, .92, .86), (1.15, -.12, .62, .58), (1.65, -.24, .40, .38), (1.85, -.26, .24, .24)], at=[0, 4.4, 3.7], c=.32, dir=-14)
    k.on("chin", "coat", "jaw", "head", [(.4, -.70, .46, .2), (1.45, -.62, .28, .13)])
    k.on("nose", "skin", "head", "head", [(1.72, -.14, .16, .12), (1.95, -.2, .12, .08)])
    k.on("ear_l", "coat", "ear_l", "head", [(-.15, 0, .34, .14), (.45, 0, .30, .12), (.8, 0, .17, .08), (1.4, .06, .03, .03)], at=[.60, .72, -.15], dir=102, rot=[0, 0, -16])
    k.eye([.88, .24, .60], .17, .17, .08)
    F = [(.75, 2.6, 1.9), (.90, 1.55, 1.05), (.82, .42, 1.75), (.82, 0, 2.05)]
    k.limb("fore_l", "chest", F, [26, -70], [(0, -.3, .34, .5), (0, .4, .46, .66), (0, 1.0, .34, .42), (1, .6, .26, .30), (1, 1.0, .24, .26)], c=0, glide=.3)
    H = [(.95, 2.9, -1.7), (1.42, 1.75, -.35), (1.12, .48, -2.35), (1.12, 0, -1.55)]
    k.limb("hind_l", "hind", H, [-38, 74], [(0, -.35, .5, 1.0), (0, .25, .72, 1.45, -.1), (0, 1.0, .60, .95), (1, .55, .36, .48), (1, 1.0, .27, .34)], c=.2, glide=.25)
    for n, J, a, b in (("fore", F, .35, .85), ("hind", H, .95, 1.1)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "paw", n + "_l2", [(z - a, x, .22, .24, .22), (z + b * .4, x, .18, .34, .17), (z + b * .75, x, .12, .34, .11)])
        for i, dx in enumerate((-.24, 0, .24)):
            k.tube("%stoe%d_l" % (n, i), "paw", n + "_l2", [[x + dx, .13, z + b * .6, .09, .1], [x + dx * 1.5, .06, z + b * 1.1, .04, .04]], caps=[False, True])
    k.path("tail", "brush", [(2.9, -2.9, .5, .45, "tail0"), (3.05, -3.9, .80, .72, "tail0"), (3.9, -5.1, 1.05, 1.0, "tail1"), (5.9, -5.9, 1.15, 1.18, "tail2"), (7.9, -5.8, 1.12, 1.22, "tail3"), (9.4, -4.9, .92, 1.05, "tail4"), (10.6, -3.5, .35, .4, "tail4"), (10.9, -2.9, .06, .06, "tail4")], c=.38)
    k.part({"name": "catch", "mat": "nut", "bone": "catch", "at": [0, 4.4, 4.1], "c": .12, "rings": [{"s": -.46, "w": .28, "h": .28}, {"s": .02, "w": .46, "h": .46}, {"s": .48, "w": .18, "h": .18}]})
    k.tint("cap", .9, ["catch"], z=[3.0, 3.98])
    k.tint("deep", .55, ["torso", "head"], n=[0, 1, 0], nmin=.6, ax=[0, .7], soft=.4)
    k.tint("light", .5, ["torso", "fore_*", "hind_*", "head", "tail"], spots={"scale": .7, "min": .60, "seed": 5, "stretch": [1, 1, .6]})
    k.tint("deep", .5, ["tail", "hind_*"], spots={"scale": .8, "min": .60, "seed": 14, "stretch": [1.6, .5, .5]})
    k.tint("light", .6, ["tail"], ax=[.75, 9], soft=.3)
    k.tint("pale", .95, ["torso"], n=[0, -1, 0], nmin=.1, z=[-2.9, 9], soft=.4)
    k.tint("pale", .9, ["torso"], ball={"at": [0, 2.6, 2.6], "r": [.95, 1.1, 1.3]}, soft=.3)
    k.tint("pale", .95, ["chin"])
    k.tint("pale", .85, ["head"], space="part", y=[-9, -.34], z=[-.2, 1.7], soft=.15)
    k.tint("deep", .7, ["ear_*"], space="part", z=[.6, 9])
    k.coats = {"wild": {}, "dark": {"colors": {"coat": "#4d2c20", "deep": "#33201a", "light": "#6d4530", "points": "#3a241c"}}}
    k.life["tail_stream"] = .5
    k.look = {"rim": .25}
    motion(k, F, H)
    return k


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    flick = [osc("tail1", "rx", 6, 0, 3), osc("tail2", "rx", 7, .1, 3), osc("tail3", "rx", 9, .2, 3), osc("tail4", "rx", 10, .3, 3)]
    k.loop("stand", {}, [osc("chest", "rx", 1.2, 0, 5), osc("head", "ry", 14, .1), osc("neck1", "ry", 7), osc("head", "rx", 3, .2, 3)] + [dict(o, amp=o["amp"] * .5) for o in flick], 2.8)
    hop = {"hind_l": 0.0, "hind_r": .03, "fore_l": .50, "fore_r": .55}
    # hop and check: the body runs ahead of its feet and waits for them, so that at one speed it still goes by starts
    k.gait("walk", .62, .34, .46, 1.0, hop, {"body": [0, 0, 0, 0, -.2, 0], "tail0": [-14, 0, 0], "tail1": [-10, 0, 0]},
           [osc("body", "z", .85, .62), osc("body", "y", .62, .84), osc("body", "rx", 8, .52), osc("hind", "rx", -14, .90), osc("loin", "rx", -8, .90), osc("rib", "rx", 7, .86), osc("chest", "rx", 8, .86), osc("neck1", "rx", -10, .8), osc("tail0", "rx", 12, .95), osc("tail1", "rx", 8, .05), osc("tail2", "rx", 9, .15), osc("tail3", "rx", 10, .25), osc("tail4", "rx", 10, .35)], tuck=50)
    k.gait("run", 1.7, .28, .22, 1.4, hop, {"body": [0, 0, 0, 0, .45, 0], "neck1": [8, 0, 0], "head": [-10, 0, 0], "tail0": [-26, 0, 0], "tail1": [-34, 0, 0], "tail2": [-22, 0, 0], "tail3": [-8, 0, 0], "tail4": [8, 0, 0]},
           [osc("body", "z", 1.0, .62), osc("body", "y", 1.5, .84), osc("body", "rx", 10, .54), osc("hind", "rx", -20, .90), osc("loin", "rx", -12, .90), osc("rib", "rx", 10, .86), osc("chest", "rx", 12, .86), osc("neck1", "rx", -16, .8), osc("tail0", "rx", 14, .98), osc("tail1", "rx", 10, .08), osc("tail2", "rx", 11, .18), osc("tail3", "rx", 12, .28), osc("tail4", "rx", 12, .4)], tuck=70)
    # sitting up to a nut
    sit = {"body": about(k, hip, -46, -.75, .15), "hind": [-12, 0, 0], "loin": [-6, 0, 0], "rib": [8, 0, 0], "chest": [12, 0, 0], "neck1": [16, 0, 0], "neck2": [8, 0, 0], "head": [26, 0, 0], "tail0": [36, 0, 0], "tail1": [4, 0, 0], "tail2": [-2, 0, 0], "tail3": [-2, 0, 0], "tail4": [18, 0, 0]}
    hold = [0, 0, 0, 0, -.80, 1.50]
    sit["catch"] = hold
    m = where(k, sit, "catch", tuple(k.at["catch"]))
    paws = {n: [s * (.52 - F[-1][0]), m[1] - .34, m[2] - .10 - F[-1][2], -20] for n, s in (("fore_l", 1), ("fore_r", -1))}
    paws = {n: [round(x, 2) for x in v] for n, v in paws.items()}
    feet = dict(paws, hind_l=[.15, 0, .5], hind_r=[-.15, 0, .5])
    k.once("graze", [(0, sit, feet), (1, sit, feet)], 1.6)
    ks = []
    for i in range(9):                                                # quick gnawing, the nut turned now and then
        q = {b: list(v) for b, v in sit.items()}
        q["head"][0] += 3.5 if i % 2 else -1.5
        q["jaw"] = [9 if i % 2 else 1, 0, 0]
        q["catch"] = [0, 0, 60 if 3 <= i <= 6 else 0, *hold[3:]]
        ks.append({"t": i / 8, "pose": q, "feet": feet})
    k.clips["graze"] = {"cycle_s": 1.3, "keys": ks}
    k.loop("drink", {"body": [10, 0, 0, 0, -.7, .2], "chest": [6, 0, 0], "neck1": [10, 0, 0], "head": [-4, 0, 0]}, [osc("jaw", "rx", 5, 0, 6), osc("head", "rx", 1.5, 0, 6)] + flick, 2.0, feet={"fore_l": [.1, 0, .4], "fore_r": [-.1, 0, .3]})
    bring(k, "drink", "head", (0, 4.4 - .95, 3.7 + 1.55), .12, {"neck1": 12, "neck2": 6, "body": 4}, least=-2)
    # seen: bolt upright, hands to its breast, the brush jerking
    up = {"body": about(k, hip, -62, .05, .1), "hind": [6, 0, 0], "chest": [2, 0, 0], "neck1": [14, 0, 0], "neck2": [14, 0, 0], "head": [32, 0, 0], "tail0": [52, 0, 0], "tail1": [6, 0, 0], "tail2": [-10, 0, 0], "tail3": [-10, 0, 0], "ear_l": [-6, 0, 0], "ear_r": [-6, 0, 0]}
    c = where(k, up, "chest", (0, 2.1, 2.2))
    hands = {n: [round(s * (.45 - F[-1][0]), 2), round(c[1] - .5, 2), round(c[2] + .55 - F[-1][2], 2), 60] for n, s in (("fore_l", 1), ("fore_r", -1))}
    k.loop("alert", up, [osc("tail1", "rx", 9, 0, 4), osc("tail2", "rx", 10, .1, 4), osc("tail3", "rx", 13, .2, 4), osc("tail4", "rx", 14, .3, 4), osc("head", "ry", 9), osc("chest", "rx", 1, 0, 6)], 2.4, feet=hands)
    k.loop("sleep", {"body": [0, 0, 8, 0, -1.4, 0], "rib": [4, 20, 0], "chest": [14, 24, 0], "neck1": [28, 26, 0], "neck2": [16, 20, 0], "head": [20, 20, 0], "loin": [-4, -14, 0], "hind": [-10, -20, 0], "tail0": [-8, -20, -88], "tail1": [16, 0, 0], "tail2": [18, 0, 0], "tail3": [16, 0, 0], "tail4": [14, 0, 0]},
           [osc("rib", "rx", 1.8), osc("chest", "rx", 1.4, .05), osc("tail2", "rx", 1.2, .1)], 3.4, feet={"fore_l": [-.2, 1.5, .8, 40], "fore_r": [.2, 1.5, .8, 40], "hind_l": [-.1, 1.3, .6, 0], "hind_r": [.1, 1.3, .6, 0]}, attach=1)
    k.lies.append("sleep")
    # on a trunk: z = 0 the bark
    by, bz = k.at["body"][1], k.at["body"][2]
    wall = [-90, 180, 0, 0, round(-by + 2.6, 2), round(by - bz - .35, 2)]
    splay = {"fore_l": [.55, .35, .5], "fore_r": [-.55, .35, .5], "hind_l": [.6, .35, -.2], "hind_r": [-.6, .35, -.2]}
    k.gait("climb", .72, .26, .48, .8, hop, {"body": wall, "neck1": [-14, 0, 0], "head": [-6, 0, 0], "tail0": [-20, 0, 0], "tail1": [-24, 0, 0], "tail2": [-20, 0, 0], "tail3": [-8, 0, 0]},
           [osc("body", "y", .7, .62), osc("hind", "rx", -10, .90), osc("loin", "rx", -6, .90), osc("chest", "rx", 8, .86), osc("neck1", "rx", -7, .8), osc("tail0", "rx", 6, 0), osc("tail2", "rx", 9, .15), osc("tail3", "rx", 9, .3)], tuck=40, feet=splay)
    k.clips["climb"]["attach"] = 1
    k.under["climb"] = True
    k.loop("cling", {"body": wall, "neck1": [-30, 0, 0], "neck2": [-14, 0, 0], "head": [-6, 0, 0], "tail0": [-14, 0, 0], "tail1": [-10, 0, 0], "tail2": [6, 0, 0], "tail3": [10, 0, 0]}, [osc("head", "ry", 22), osc("chest", "rx", 1.2, 0, 5)] + flick, 2.2, feet=splay, attach=1)
    k.under["cling"] = True
    # it drops where it is, goes over on its side, and the brush falls last
    k.own_death = True
    limp = {"fore_l": [-.1, .2, -.6, 40], "fore_r": [.1, .3, -.2, 40], "hind_l": [-.1, .3, -1.2, 50], "hind_r": [.1, .2, -.8, 50]}
    down = {"body": [0, 0, 84, 0, -1.8, 0], "chest": [2, 0, 0], "neck1": [4, 0, 4], "neck2": [2, 0, 2], "head": [6, 0, 4], "jaw": [10, 0, 0]}
    k.once("dead", [(0,), (.3, {"body": [4, 0, 14, 0, -1.3, 0], "neck1": [20, 0, 0], "head": [10, 0, 0], "tail1": [-14, 0, 0]}), (.62, dict(down, tail1=[14, 0, 0], tail2=[16, 0, 0]), limp), (.72, dict(down, body=[0, 0, 80, 0, -1.6, 0]), limp), (.85, down, limp), (1, down, limp)], .7)
    k.lies.append("dead")
    k.clips["dead"]["keys"][1]["attach"] = .6
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.track = {"prints": {"fore": [".#.#.#.", ".#.#.#.", "..###..", "..###..", "...#..."], "hind": ["#.#.#.#.#", ".#.#.#.#.", ".#######.", "..#####..", "..#####..", "...###...", "...###..."]}, "cell_m": .006, "stride_m": .45, "gauge_m": .08, "order": "hops: the two long hind feet side by side before the two small fore feet, then a gap",
               "doc": "Four in a square, the big ones in front, from the foot of one tree to the foot of the next and nowhere else."}


SPECIES = {"squirrel": squirrel}
