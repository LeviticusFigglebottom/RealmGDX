"""The wild boar: a wedge. All of it is shoulder and head; the hindquarters are small and go after. Its crest is on bones of its
own (`crest0` .. `crest3`), lying in the coat until it is angry (`threat` and the fighting clips stand it up); the tail hangs,
and goes straight up when it runs. The young are long-legged and striped."""
from make_wild import Beast, bring, osc

UP = {"crest0": [0, 0, 0, 0, 1.0, 0], "crest1": [0, 0, 0, 0, 1.35, 0], "crest2": [0, 0, 0, 0, 1.25, .2], "crest3": [0, 0, 0, 0, .7, 0]}
EARS = {"ear_l": [-46, 0, -16], "ear_r": [-46, 0, 16]}


def boar(young=False):
    k = Beast("wild_boar_young", "A boar piglet: striped like bark in the sun, all legs and snout, its tail never still.", .34, .40) if young else \
        Beast("wild_boar", "A wild boar: a wedge of shoulder and head on thin legs, a crest of bristle, curved tusks.", .42)
    hs, bk, lg = (1.08, .84, 1.06) if young else (1, 1, 1)            # head, the wedge of the shoulder, leg
    k.colors.update({"coat": "#4a4038", "deep": "#2a2420", "light": "#7d7060", "tip": "#94866f", "points": "#211c1a", "snout": "#5d4c44", "skin": "#33282a", "hoof": "#1b1716", "tusk": "#cbbd98", "inner": "#4d3f38", "eye": "#0f0a08", "maw": "#5e2c2a", "stripe": "#b39a72", "band": "#5a4230"})
    if young:
        k.colors.update({"coat": "#7d5f42", "deep": "#50392a", "light": "#98795a", "points": "#5b4536", "snout": "#79604f"})
    k.mats.update({"coat": {"kind": "hair", "color": "coat"}, "bristle": {"kind": "hair", "color": "deep"}, "ear": {"kind": "coat", "color": "coat"}, "leg": {"kind": "coat", "color": "points"}, "skin": {"kind": "matte", "color": "skin"}, "hoof": {"kind": "matte", "color": "hoof"},
                   "tusk": {"kind": "matte", "color": "tusk"}, "maw": {"kind": "matte", "color": "maw"}})
    k.finish["coat"] = {"grain": .24, "streak": 6, "top": .08, "under": .22, "edge": .05}
    k.finish["bristle"] = {"grain": .3, "streak": 7, "top": .1, "under": .1, "edge": .08}
    y0 = 11 * (lg - 1)
    Y = lambda y: y + y0                                              # noqa: E731
    S = lambda y: Y(9 + (y - 9) * bk)                                 # noqa: E731  the shoulder's heights
    HD = (Y(9.6), 11.8)
    T = [(Y(10.4), -9.3), (Y(9.0), -10.3), (Y(7.2), -10.6)]
    k.frame4([(Y(9.2), -5.9), (Y(9.4), -2.9), (Y(9.6), 0), (Y(10.0), 3.0), (Y(10.2), 5.8)], [(Y(10.2), 8.6), (Y(9.9), 10.3)], HD, (-1.0 * hs, .9 * hs), (1.15 * hs, 1.75 * hs, -.1), T)
    k.path("torso", "coat", [(Y(9.1), -9.5, 1.3, 1.6, "hind"), (Y(9.0), -8.2, 2.1, 2.6, "hind"), (Y(8.9), -5.6, 2.45, 3.1, "hind"), (Y(8.8), -2.6, 2.5, 3.35, "loin"), (Y(9.1), .5, 2.8 * bk ** .4, 3.95 * bk ** .6, "body"),
                             (S(9.7), 3.5, 2.9 * bk ** .5, 4.6 * bk, "rib", {"top": .7}), (S(10.2), 6.0, 2.7 * bk ** .5, 4.75 * bk, "chest", {"top": .6}), (S(10.1), 8.0, 2.3 * bk ** .5, 4.0 * bk, "chest", {"top": .62}), (S(9.9), 9.1, 1.6, 2.9 * bk, "chest", {"top": .7})], c=1.0)
    k.path("neck", "coat", [(S(10.1), 6.6, 2.4 * bk ** .5, 4.3 * bk, "chest", {"top": .62}), (S(10.0), 9.0, 2.25, 3.55 * bk, "neck1", {"top": .66}), (Y(9.75), 10.6, 2.0 * hs, 2.8 * hs, "neck2", {"top": .7}), (HD[0], HD[1] + .3, 1.75 * hs, 2.15 * hs, "head", {"top": .75})], c=.8, caps=[False, False])
    h = hs
    A = (lambda s: s if s < 2.2 or not young else 2.2 + (s - 2.2) * .66)          # noqa: E731  a short snout
    k.on("head", "coat", "head", None, [(-1.0 * h, .2 * h, 1.6 * h, 2.0 * h), (.5 * h, .25 * h, 1.85 * h, 1.95 * h), (2.2 * h, 0, 1.55 * h, 1.6 * h), (A(4.0) * h, -.32 * h, 1.08 * h, 1.12 * h), (A(5.8) * h, -.52 * h, .84 * h, .88 * h), (A(7.0) * h, -.56 * h, .84 * h, .86 * h)], at=[0, *HD], c=.6 * h, dir=-24)
    k.on("disc", "skin", "head", "head", [(A(6.85) * h, -.50 * h, .98 * h, .96 * h), (A(7.35) * h, -.46 * h, .92 * h, .86 * h)], c=.3 * h)
    k.on("chin", "coat", "jaw", "head", [(.8 * h, -1.72 * h, 1.05 * h, .5 * h), (A(3.6) * h, -1.52 * h, .78 * h, .36 * h), (A(6.2) * h, -1.42 * h, .52 * h, .24 * h)])
    k.on("mouth", "maw", "head", "head", [(2.0 * h, -1.30 * h, .8 * h, .14), (A(6.0) * h, -1.24 * h, .5 * h, .1)])
    if not young:
        k.tube("tusk_l", "tusk", "jaw", [[.62, -1.30, 4.7, .24, .26], [1.24, -.98, 5.15, .23, .24], [1.52, -.10, 5.15, .17, .18], [1.42, .75, 4.75, .04, .04]], on="head")
        k.tube("grinder_l", "tusk", "head", [[.8, -1.0, 4.35, .2, .2], [1.22, -.72, 4.45, .16, .16], [1.35, -.25, 4.35, .05, .05]], on="head")
    k.on("ear_l", "ear", "ear_l", "head", [(-.4 * h, 0, .62 * h, .26 * h), (.8 * h, 0, .72 * h, .24 * h), (2.0 * h, 0, .16 * h, .12 * h)], at=[1.15 * h, 1.7 * h, -.1], dir=100, rot=[0, 0, -26])
    k.eye([1.62 * h, .55 * h, 1.75 * h], .19 * h, .19 * h, .14 * h, glint=9)
    k.paint.pop()
    # thin legs, the dew claws behind, cloven hooves
    F = [(1.55, Y(8.6), 5.6), (1.75, 6.0 * lg, 4.3), (1.6, 3.2 * lg, 5.1), (1.6, .95, 4.95), (1.6, 0, 5.35)]
    k.limb("fore_l", "chest", F, [22, -58, 40], [(0, -.35, .9, 1.8), (0, .35, 1.15, 2.0), (0, 1.0, .82, 1.1), (1, .55, .62, .72), (1, 1.0, .56, .62), (2, .5, .44, .48), (3, .1, .50, .5)], mat="coat", c=.25, glide=.35)
    H = [(1.5, Y(8.6), -5.8), (1.75, 5.9 * lg, -4.4), (1.55, 3.5 * lg, -7.1), (1.55, .95, -6.3), (1.55, 0, -5.9)]
    k.limb("hind_l", "hind", H, [-34, 66, -44], [(0, -.25, .95, 1.9), (0, .35, 1.3, 2.25, -.2), (0, 1.0, .88, 1.15), (1, .55, .62, .78), (1, 1.0, .52, .62), (2, .5, .43, .48), (3, .1, .48, .5)], mat="coat", c=.25, glide=.28)
    for n, J in (("fore", F), ("hind", H)):
        x, z = J[-1][0], J[-1][2]
        for i, dx in enumerate((-.29, .29)):
            k.along("%shoof%d_l" % (n, i), "hoof", n + "_l3", [(z - .75, x + dx, .42, .25, .42), (z + .15, x + dx, .36, .26, .36), (z + .75, x + dx * .8, .14, .17, .14)])
        k.tube(n + "dew_l", "hoof", n + "_l2", [[x + .25, 1.35, z - .75, .12, .14], [x + .3, .85, z - 1.05, .06, .06]])
    k.path("tail", "bristle", [(T[0][0] + .1, T[0][1] + .4, .34, .34, "tail0"), (T[1][0], T[1][1], .24, .24, "tail1"), (T[2][0], T[2][1], .2, .2, "tail2"), (T[2][0] - .9, T[2][1] - .05, .34, .34, "tail2"), (T[2][0] - 2.0, T[2][1], .08, .08, "tail2")])
    if not young:
        for i, (b, p) in enumerate((("rib", (14.0, 3.0)), ("chest", (14.4, 6.0)), ("neck1", (13.2, 8.8)), ("neck2", (12.2, 10.6)))):
            k.bone("crest%d" % i, [0, *p], b)
        k.path("crest", "bristle", [(12.35, -2.4, .22, .5, "rib"), (13.0, 1.4, .5, 1.5, "crest0", {"top": .3}), (13.55, 4.4, .62, 1.9, "crest1", {"top": .25}), (13.4, 7.2, .60, 1.9, "crest1", {"top": .25}), (12.35, 9.4, .52, 1.75, "crest2", {"top": .28}), (11.4, 11.0, .42, 1.3, "crest3", {"top": .3}), (10.9, 12.2, .15, .5, "crest3")])
        k.path("beard", "coat", [(Y(7.4), 8.4, 1.2, .9, "neck1"), (Y(7.0), 10.2, 1.1, .9, "neck2"), (Y(6.7), 11.6, .5, .5, "head")], c=.2)
    all_ = ["torso", "neck", "head", "fore_*", "hind_*", "beard"]
    k.tint("light", .55, all_, spots={"scale": .9, "min": .60, "seed": 7, "stretch": [1, 1.4, .8]})
    k.tint("deep", .6, all_, spots={"scale": 1.5, "min": .58, "seed": 12, "stretch": [1, 1.3, .9]})
    k.tint("points", .9, ["fore_*", "hind_*"], y=[-1, 4.6 * lg], soft=2.6)
    k.tint("snout", .7, ["head"], space="part", z=[A(4.4) * h, 9 * h], soft=1.4)
    k.tint("deep", .6, ["head"], space="part", ax=[1.0 * h, 9], y=[0, 1.2 * h], z=[1.0 * h, 2.6 * h], soft=.5)
    k.tint("skin", .95, ["disc"])
    k.tint("points", .95, ["disc"], space="part", ax=[.26 * h, .60 * h], y=[-.72 * h, -.2 * h], z=[A(7.1) * h, 9 * h])
    k.tint("inner", .9, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .4])
    if young:
        for lo, hi in ((11.4, 12.1), (9.8, 10.5), (8.2, 8.9)):
            k.tint("band", .7, ["torso", "neck"], y=[Y(lo) - .5, Y(hi) + .5], z=[-9.3, 9.6])
            k.tint("stripe", .95, ["torso", "neck"], y=[Y(lo), Y(hi)], z=[-8.6, 9.2])
        k.tint("deep", .8, ["torso", "neck"], ax=[0, .55], y=[Y(11), 99])
        k.tint("stripe", .5, ["torso"], n=[0, -1, 0], nmin=.4, soft=.5)
    else:
        k.tint("tip", .55, ["torso", "neck"], ball={"at": [0, 11.6, 5.0], "r": [4, 2.6, 5.5]}, spots={"scale": .6, "min": .52, "seed": 21, "stretch": [.6, 1.8, .6]}, soft=1.2)
        k.tint("tip", .8, ["crest"], space="part", spots={"scale": .5, "min": .56, "seed": 3, "stretch": [.6, 2, .6]})
        k.tint("tip", .5, ["head"], space="part", ax=[1.2, 9], y=[-1.4, -.2], z=[.6, 3.2], soft=.5)
    k.coats = {"wild": {}} if young else {"wild": {}, "rust": {"colors": {"coat": "#5d4333", "deep": "#35261f", "light": "#84664b", "tip": "#a08058"}}}
    k.life["ears_flat"] = EARS["ear_l"]
    k.life["tail_stream"] = 0
    k.look = {"rim": .3, "eye_shine": .4}
    motion(k, young, lg, h, F, H, HD)
    return k


def motion(k, young, lg, h, F, H, HD):
    import math
    a = math.radians(24)                                              # the tip of the snout, as it stands
    ls = 5.4 if young else 7.1
    snout = (0, HD[0] - ls * h * math.sin(a) - 1.3 * h * math.cos(a), HD[1] + ls * h * math.cos(a) - 1.3 * h * math.sin(a))
    q = .62 if young else 1.0
    wag = [osc("tail1", "ry", 14, 0, 3), osc("tail2", "ry", 22, .1, 3)]
    k.loop("stand", {}, [osc("chest", "rx", .6), osc("neck1", "ry", 5, .1), osc("head", "ry", 5, .2), osc("head", "rx", 2, .1, 3), osc("ear_l", "ry", 14, .2, 3), osc("ear_r", "ry", 14, .55, 2)] + wag, 4.0 if not young else 2.6)
    # quick short steps under a body that hardly moves; the head nods over them
    k.gait("walk", 1.0, .95 if not young else .52, .60, 1.4, {"hind_l": 0.0, "fore_l": .26, "hind_r": .5, "fore_r": .76}, {"neck1": [4, 0, 0]},
           [osc("body", "y", .16, .3, 2), osc("body", "rz", 1.6, .8), osc("hind", "ry", 5, .04), osc("hind", "rz", 3, .8), osc("chest", "ry", -2.5, .05), osc("neck1", "rx", 2.6, .55, 2), osc("head", "rx", -1.5, .6, 2)] + wag, tuck=26)
    # the run: hard as a plank, rocking on the shoulder, the tail straight up
    k.gait("run", 2.5 if not young else 2.2, .42 if not young else .30, .26, 2.0, {"hind_l": 0.0, "hind_r": .10, "fore_l": .46, "fore_r": .56}, {**({} if young else {b: [x * .5 for x in v] for b, v in UP.items()}), "body": [0, 0, 0, 0, -.2, 0], "neck1": [-3, 0, 0], "head": [-6, 0, 0], "tail0": [66, 0, 0], "tail1": [44, 0, 0], "tail2": [22, 0, 0]},
           [osc("body", "y", .85, .84), osc("body", "rx", 7.5, .50), osc("loin", "rx", -4, .90), osc("hind", "rx", -7, .90), osc("chest", "rx", 2, .84), osc("neck1", "rx", -6, .68), osc("head", "rx", -3, .62), osc("tail2", "rx", 8, .2)], tuck=46)
    # it ploughs: the snout goes in, is driven forward, and heaves the turf up
    k.loop("graze", {"body": [6, 0, 0, 0, -.8, 0], "chest": [4, 0, 0], "neck1": [12, 0, 0], "neck2": [4, 0, 0], "head": [4, 0, 0], "jaw": [4, 0, 0]}, [], 2.4, feet={"fore_l": [.3, 0, .7], "fore_r": [-.3, 0, -1.2]})
    bring(k, "graze", "head", snout, .15, {"neck1": 8, "neck2": 5, "body": 1, "chest": 2}, least=-4, most=4)
    p = k.clips["graze"].pop("pose")
    feet = k.clips["graze"].pop("feet")
    k.clips["graze"].pop("osc", None)

    def g(t, z=0.0, up=0.0, ry=0.0, jaw=3):
        o = {b: list(v) for b, v in p.items()}
        o["body"][5] = z
        o["neck1"][0] -= up * .5
        o["head"][0] -= up
        o["neck1"][1] = ry
        o["head"][1] = ry * .7
        o["jaw"] = [jaw, 0, 0]
        o["tail1"] = [0, 16 if int(t * 10) % 2 else -16, 0]
        return {"t": t, "pose": o, "feet": feet}
    k.clips["graze"]["keys"] = [g(0), g(.16, 1.0, -.4, 3), g(.24, 1.2, 11, 5), g(.32, .5, 2, 0), g(.42, -.2, 0, -5), g(.56, .9, -.4, -7), g(.64, 1.1, 12, -9), g(.74, .3, 6, -4, 12), g(.82, 0, 7, 0, 2), g(.90, 0, 5, 0, 11), g(1)]
    k.loop("alert", {"body": [-3, 0, 0, 0, .1, 0], "neck1": [-12, 0, 0], "neck2": [-8, 0, 0], "head": [10, 0, 0], "ear_l": [10, 12, 8], "ear_r": [10, -12, -8], "tail0": [14, 0, 0], **({} if young else {b: [x * .6 for x in v] for b, v in UP.items()})}, [osc("head", "rx", 2.4, 0, 4), osc("neck2", "ry", 4), osc("chest", "rx", .5, 0, 2)], 3.0, feet={"fore_l": [0, 0, .8], "fore_r": [0, 0, -.3]})
    # on its belly in its own ditch
    k.loop("sleep", {"body": [0, 0, 9, 0, -5.4, 0], "rib": [0, 5, 0], "chest": [3, 7, 0], "neck1": [-8, 10, 0], "neck2": [-4, 8, 0], "head": [-6, 8, 6], "hind": [0, -8, 0], "ear_l": [-20, 0, -14], "ear_r": [-20, 0, 14], "fore_l0": [0, 0, 0, 0, 1.0, -.4], "fore_r0": [0, 0, 0, 0, 1.0, -.4]},
           [osc("rib", "rz", 1.0), osc("rib", "rx", 1.0), osc("chest", "rx", .9, .05), osc("ear_l", "ry", 9, .2, 3)], 4.8 if not young else 3.0, feet={"fore_l": [-.1, 5.0, 3.0], "fore_r": [.2, 5.0, 3.6], "hind_l": [.5, 5.0, 3.6], "hind_r": [-.3, 5.0, 3.2]}, attach=1)
    k.lies.append("sleep")
    if young:
        # at play: a dash on the spot, a spin of the head, a hop with all four
        hop = {n: [0, 1.5, 0, 20] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
        k.clips["play"] = {"cycle_s": 1.5, "keys": [{"t": 0}, {"t": .14, "pose": {"body": [8, 0, 0, 0, -1.4, 0], "neck1": [10, 0, 0], "tail0": [60, 0, 0]}}, {"t": .30, "pose": {"body": [-8, 0, 6, 0, 1.6, 0], "neck1": [-14, 22, 0], "head": [-6, 14, 14], "tail0": [70, 0, 0], "tail1": [30, 0, 0]}, "feet": hop}, {"t": .44, "pose": {"body": [4, 0, 0, 0, -1.0, 0], "neck1": [8, 8, 0], "tail0": [60, 0, 0]}}, {"t": .62, "pose": {"body": [-6, 0, -6, 0, 1.4, 0], "neck1": [-12, -24, 0], "head": [-6, -14, -14], "tail0": [70, 0, 0], "tail1": [30, 0, 0]}, "feet": hop}, {"t": .76, "pose": {"body": [6, 0, 0, 0, -1.0, 0], "neck1": [8, 0, 0], "tail0": [50, 0, 0]}}, {"t": 1}]}
    else:
        fight(k)
    k.once("dead", [(0,), (1, {"body": [0, 0, 80, 0, -4, 0]})], .9 if not young else .6)
    k.track = {"prints": {"fore": [".##.##.", ".##.##.", "###.###", "###.###", "###.###", ".##.##.", ".......", "#.....#", "#.....#"], "hind": [".##.##.", ".##.##.", "###.###", "##...##", ".##.##.", ".......", "#.....#"]}, "cell_m": .011 if not young else .005, "stride_m": .9 if not young else .38, "gauge_m": .20 if not young else .09,
               "order": "the hind foot half over the print of the fore, short even steps", "doc": "Cloven, broad, with the two dew claws wide behind: where the ground beside it is turned as if by a plough, look for the nearest tree you can climb." if not young else "Small cloven pricks by the dozen, running every way: the big ones beside them are what you should be reading."}


def fight(k):
    """What it does when it stands its ground. A blow lands at .55 of its clip."""
    mad = {**UP, **EARS, "tail0": [40, 0, 0], "tail1": [20, 0, 0]}
    # the warning: it rakes the ground with one fore foot, crest up, the head going from side to side
    low = {**mad, "body": [5, 0, 0, 0, -.7, -.3], "chest": [3, 0, 0], "neck1": [6, 0, 0], "neck2": [2, 0, 0], "head": [-4, 0, 0], "jaw": [6, 0, 0]}
    st = {"fore_l": [.4, 0, .3], "hind_l": [.4, 0, -.6], "hind_r": [-.4, 0, .4]}

    def paw(t, z, y, p, ry, jaw=6):
        return {"t": t, "pose": {**low, "neck1": [6, ry, 0], "neck2": [2, ry * .5, 0], "head": [-4, ry * .8, -ry * .5], "jaw": [jaw, 0, 0]}, "feet": {**st, "fore_r": [-.3, y, z, p]}}
    k.clips["threat"] = {"cycle_s": 2.2, "keys": [paw(0, 2.4, 0, 0, 0), paw(.16, -1.8, .15, 14, 10), paw(.24, -.6, 2.4, 40, 14, 12), paw(.34, 2.4, 1.2, 0, 8, 2), paw(.40, 2.4, 0, 0, 0, 12), paw(.56, -1.8, .15, 14, -12, 2), paw(.64, -.6, 2.4, 40, -14, 12), paw(.76, 2.4, 1.2, 0, -8), paw(.84, 2.4, 0, 0, -4, 2), paw(1, 2.4, 0, 0, 0)]}
    k.once("hurt", [(0,), (.35, {**mad, "body": [-4, 0, 6, 0, -.6, -1.8], "chest": [3, -6, 0], "neck1": [-8, -18, 0], "head": [-8, -12, -14], "jaw": [24, 0, 0]}), (1,)], .32)
    wide = {"fore_l": [.7, 0, .8], "fore_r": [-.7, 0, .2], "hind_l": [.5, 0, .8], "hind_r": [-.5, 0, -.4]}
    # the hook: the snout to the ground between its feet; then in and up
    down = {**mad, "body": [10, 0, 0, 0, -2.2, -2.4], "hind": [-4, 0, 0], "chest": [5, 0, 0], "neck1": [12, 0, 0], "neck2": [8, 0, 0], "head": [16, 0, 0]}
    more = {**down, "body": [11, 0, 0, 0, -2.5, -2.9]}
    k.once("rear", [(0,), (.35, {**mad, "body": [2, 0, 0, 0, -.6, -.8], "neck1": [-6, 0, 0], "head": [-4, 0, 0]}, wide), (.8, down, wide), (1, more, wide)], .55)
    run_in = {"fore_l": [.6, 0, 4.6], "fore_r": [-.6, 0, 3.6], "hind_l": [.4, 0, 1.8], "hind_r": [-.4, 0, .4]}
    k.once("strike", [(0, more, wide), (.32, {**down, "body": [8, 0, 0, 0, -2.0, 3.0], "neck1": [8, 0, 0], "neck2": [4, 0, 0], "head": [2, 0, 0], "jaw": [6, 0, 0]}, run_in), (.55, {**mad, "body": [-9, 0, -4, 0, -.4, 4.8], "chest": [-7, 0, 0], "neck1": [-20, 6, 0], "neck2": [-14, 6, 0], "head": [-24, 10, -20], "jaw": [14, 0, 0]}, run_in),
                      (.72, {**mad, "body": [-10, 0, -4, 0, -.3, 4.6], "chest": [-8, 0, 0], "neck1": [-22, 8, 0], "neck2": [-14, 8, 0], "head": [-26, 12, -24], "jaw": [16, 0, 0]}, run_in), (1,)], .34)
    # the slash: the head laid right back along its side; then across
    aside = lambda s, z, kk=1.0, **o: {**mad, "body": [3, -6 * s * kk, 5 * s * kk, .8 * s, -1.3, z], "rib": [0, -5 * s * kk, 0], "chest": [2, -14 * s * kk, 0], "neck1": [6, -22 * s * kk, 0], "neck2": [2, -18 * s * kk, 0], "head": [-4, -20 * s * kk, 12 * s * kk], **o}      # noqa: E731
    k.once("rear2", [(0,), (.45, aside(1, -.8, .55), wide), (.82, aside(1, -1.6), wide), (1, aside(1, -1.9, 1.08), wide)], .62)
    k.once("strike2", [(0, aside(1, -1.9, 1.08), wide), (.36, aside(1, 2.4, .15, jaw=[10, 0, 0]), run_in), (.55, aside(-1, 4.0, .8, jaw=[14, 0, 0]), run_in), (.72, aside(-1, 3.8, 1.0, jaw=[12, 0, 0]), run_in), (1,)], .38)
    # the charge: head down like a ram, crest up, the back level, faster and flatter than its run
    k.gait("charge", 2.7, .36, .24, 1.7, {"hind_l": 0.0, "hind_r": .07, "fore_l": .47, "fore_r": .54}, {**mad, "body": [5, 0, 0, 0, -1.3, 0], "chest": [3, 0, 0], "neck1": [10, 0, 0], "neck2": [4, 0, 0], "head": [-3, 0, 0], "tail0": [66, 0, 0], "tail1": [44, 0, 0]},
           [osc("body", "y", .6, .84), osc("body", "rx", 5, .50), osc("hind", "rx", -8, .90), osc("loin", "rx", -4, .90), osc("neck1", "rx", -5, .55), osc("head", "rx", -3, .55), osc("head", "rz", 4, .2)], tuck=44)
    # it ran into something harder than itself
    sway = lambda s, d, **o: {"crest1": [0, 0, 0, 0, .4, 0], "ear_l": [-16, 0, -20], "ear_r": [-16, 0, 20], "body": [6 - d, 4 * s, 9 * s, 1.1 * s, -2.0, -1.4], "chest": [3, 7 * s, 3 * s], "neck1": [12, 14 * s, 0], "neck2": [6, 10 * s, 0], "head": [2, 8 * s, 14 * s], "jaw": [14, 0, 0], **o}      # noqa: E731
    far = {"fore_l": [1.5, 0, .9], "fore_r": [-1.1, 0, -1.2], "hind_l": [1.0, 0, -.6], "hind_r": [-.8, 0, -1.6]}
    k.once("reel", [(0,), (.12, sway(-1, 12, neck1=[-14, -16, 0], head=[-14, -10, -14], jaw=[26, 0, 0]), {**far, "fore_l": [1.5, 1.8, -.4, 20]}), (.30, sway(1, 0), far), (.48, sway(-1, -2, body=[8, -5, -10, -1.0, -3.0, -1.6]), far), (.67, sway(.6, -1), far), (.85, sway(0, 3, body=[2, 0, 0, 0, -.8, -.4], neck1=[6, 0, 0], neck2=[2, 0, 0], jaw=[4, 0, 0]), far), (1,)], 1.9)


SPECIES = {"wild_boar": boar, "wild_boar_young": lambda: boar(True)}
