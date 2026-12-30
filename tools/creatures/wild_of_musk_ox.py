"""The musk ox: a thatched roof on four short white-stockinged legs. The coat hangs to the ground all round it; its hem is on bones of
its own (`skirt0_l` .. `skirt3_l`, `apron`, `train`), which swing late behind each step and spread out over the ground when it lies. Across the
brow lies the boss of the horns, parted in the middle. `threat`: the head goes down and it rubs its face up and down the inside of a foreleg,
unhurried, looking at you from under the horn. `graze`: it digs with a fore foot through snow that may not be there. The calf has a short coat."""
from make_wild import Beast, bring, osc, topple


def musk_ox(young=False):
    k = Beast("musk_ox_young", "A musk ox calf: a block of wool, blunt at both ends, always under somebody's skirt.", .32, .86) if young else \
        Beast("musk_ox", "A musk ox: a hanging coat that walks, a pale saddle, a boss of horn across the brow.", .36, 1.42)
    ln, fat, hs, hem, hump = (.76, .80, 1.04, 3.5, .45) if young else (1, 1, 1, 1.15, 1)
    f = fat
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#3f3128", "deep": "#261e1a", "light": "#5e4a3a", "rust": "#6d5039", "saddle": "#8e7b5e", "sock": "#a08f77", "muzzle": "#a4957f", "horn": "#a89a7f", "tip": "#3a3029", "skin": "#2c2422", "hoof": "#1c1816", "maw": "#5c302d", "tongue": "#7d5450", "eye": "#0f0b09"})
    if young:
        k.colors.update({"coat": "#4c3b30", "deep": "#32271f", "light": "#6b5543", "saddle": "#7d684f"})
    k.mats.update({"coat": {"kind": "hair", "color": "coat"}, "skirt": {"kind": "hair", "color": "deep"}, "sock": {"kind": "coat", "color": "sock"}, "horn": {"kind": "matte", "color": "horn"}, "hoof": {"kind": "matte", "color": "hoof"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tongue": {"kind": "matte", "color": "tongue"}})
    k.finish["coat"] = {"grain": .24, "streak": 6, "top": .10, "under": .18, "edge": .05}
    k.finish["skirt"] = {"grain": .30, "streak": 9, "top": .06, "under": .10, "edge": .06}
    HD = (10.3, Z(7.0) + 4.4 * ln)
    T = [(10.8, Z(-9.4)), (9.8, Z(-9.4) - .5)]
    k.frame4([(10.2, Z(-6.0)), (10.2, Z(-3.0)), (10.2, 0), (10.6, Z(3.0)), (10.9, Z(5.6))], [(10.9, Z(7.0)), (10.7, Z(7.0) + 2.2 * ln)], HD, (-.9 * hs, .6 * hs), (1.7 * hs, .75 * hs, -.5 * hs), T)
    up = 1.0 * hump
    k.path("torso", "coat", [(9.6, Z(-9.7), 1.9 * f, 2.3 * f, "hind"), (9.7, Z(-8.4), 3.2 * f, 3.6 * f, "hind", {"top": .8}), (9.7, Z(-5.8), 3.75 * f, 4.2 * f, "hind", {"top": .72}), (9.5, Z(-2.8), 3.8 * f, 4.1 * f, "loin", {"top": .7}), (9.6, Z(.2), 3.9 * f, 4.3 * f, "body", {"top": .7}),
                             (9.8 + .3 * up, Z(3.2), 3.85 * f, (4.4 + .5 * up) * f, "rib", {"top": .62}), (10.0 + .5 * up, Z(5.8), 3.5 * f, (4.4 + .35 * up) * f, "chest", {"top": .56}), (9.6, Z(7.9), 2.3 * f, 3.0 * f, "chest", {"top": .58})], c=1.2)
    k.path("neck", "coat", [(10.4 + .2 * up, Z(6.4), 2.9 * f, (3.9 + .3 * up) * f, "chest", {"top": .6}), (10.4, Z(7.0) + 1.6 * ln, 2.5 * f, 3.5 * f, "neck1", {"top": .64}), (10.2, Z(7.0) + 3.1 * ln, 2.1 * f, 2.9 * f, "neck2", {"top": .68}), (HD[0] - .1, HD[1] + .1, 1.6 * hs, 2.0 * hs, "head", {"top": .72})], c=.8, caps=[False, False])
    h = hs
    A = lambda s: (s if s < 1.4 or not young else 1.4 + (s - 1.4) * .72) * h      # noqa: E731  a calf is blunt
    k.on("head", "coat", "head", None, [(-.8 * h, .1 * h, 1.45 * h, 1.7 * h), (.4 * h, .2 * h, 1.75 * h, 1.7 * h), (A(1.8), .05 * h, 1.5 * h, 1.5 * h), (A(3.3), -.15 * h, 1.18 * h, 1.2 * h), (A(4.6), -.25 * h, 1.14 * h, 1.02 * h), (A(5.2), -.35 * h, .82 * h, .72 * h)], at=[0, *HD], c=.5 * h, dir=-42)
    k.on("chin", "coat", "jaw", "head", [(.2 * h, -1.45 * h, 1.05 * h, .55 * h), (A(2.4), -1.42 * h, .86 * h, .42 * h), (A(4.2), -1.32 * h, .74 * h, .34 * h), (A(4.85), -1.22 * h, .5 * h, .24 * h)], c=.15 * h)
    k.on("mouth", "maw", "head", "head", [(A(1.8), -1.16 * h, .75 * h, .14 * h), (A(4.7), -1.02 * h, .5 * h, .1 * h)])
    k.on("tongue", "tongue", "jaw", "head", [(1.6 * h, -1.02 * h, .46 * h, .12 * h), (A(4.3), -.98 * h, .38 * h, .1 * h)])
    k.on("ear_l", "coat", "ear_l", "head", [(-.3 * h, 0, .42 * h, .22 * h), (.5 * h, 0, .46 * h, .2 * h), (1.2 * h, 0, .16 * h, .1 * h)], at=[1.7 * h, .75 * h, -.5 * h], dir=160, rot=[0, 60, -30], c=.12 * h)
    k.eye([1.60 * h, .32 * h, 1.75 * h], .20 * h, .18 * h, .12 * h, glint=9)
    k.paint.pop()
    if not young:                                                     # the boss: two slabs that meet in a groove; then down by the cheek, out and up
        k.tube("horn_l", "horn", "head", [[.16, 1.62, .10, .95, .42], [.95, 1.78, .16, 1.02, .55], [1.75, 1.40, .30, .92, .56], [2.25, .45, .55, .70, .52], [2.42, -.85, .95, .50, .44], [2.62, -1.95, 1.65, .36, .34], [3.05, -2.25, 2.55, .24, .24], [3.45, -1.75, 3.25, .06, .06]], on="head", caps=[True, True])
    else:
        k.on("poll", "coat", "head", "head", [(-.9, 1.5, .9, .5), (.1, 1.85, 1.15, .6), (1.0, 1.55, .8, .4)], c=.3)
    k.path("beard", "skirt", [(6.9, Z(7.0) + .2, 1.6 * f, 1.5, "chest"), (6.7, Z(7.0) + 1.9 * ln, 1.35 * f, 1.7, "neck1"), (7.1, Z(7.0) + 3.4 * ln, 1.0 * f, 1.5, "neck2"), (7.9, HD[1] + .4, .5, .7, "neck2")], c=.4)
    # the coat's hem, all round
    py = 8.0
    D = py - hem
    for i, (z, q, x, l) in enumerate(((5.7, "chest", 2.85, 2.5), (2.0, "rib", 3.22, 2.7), (-2.2, "loin", 3.16, 2.7), (-6.3, "hind", 2.95, 2.8))):
        n, x = "skirt%d_l" % i, x * f + (.10 if i % 2 else 0)
        k.bone(n, [x, py, Z(z)], q, True)
        k.on(n, "skirt", n, None, [(-2.6, -.0, .16, l * .7 * ln), (-.2, 0, .56, l * ln), (D * .5, 0, .74, l * 1.04 * ln), (D * .85, 0, .50, l * .98 * ln), (D, 0, .26, l * .9 * ln)], at=[x, py, Z(z)], dir=-90, c=.18)
    k.bone("apron", [0, py, Z(8.1)], "chest")
    k.bone("train", [0, py + .6, Z(-9.5)], "hind")
    k.on("apron", "skirt", "apron", None, [(-1.6, 0, 1.6 * f, .7), (.6, .15, 2.1 * f, .75), (D * .62, .1, 1.7 * f, .55), (D, -.1, 1.2 * f, .3)], at=[0, py, Z(8.1)], dir=-90, c=.25)
    k.on("train", "skirt", "train", None, [(-1.6, 0, 1.5 * f, .6), (1.0, -.15, 2.2 * f, .7), (D * .66, -.05, 2.0 * f, .55), (D + .6, .1, 1.3 * f, .3)], at=[0, py + .6, Z(-9.5)], dir=-90, c=.25)
    k.path("tail", "skirt", [(T[0][0], T[0][1] + .3, .4, .4, "tail0"), (T[1][0], T[1][1], .35, .3, "tail1"), (T[1][0] - 1.0, T[1][1], .1, .1, "tail1")])
    F = [(1.7 * f, 9.0, Z(5.4)), (2.0 * f, 6.4, Z(5.4) - 1.2), (1.85 * f, 3.5, Z(5.4) - .4), (1.85 * f, 1.0, Z(5.4) - .5), (1.85 * f, 0, Z(5.4) - .05)]
    k.limb("fore_l", "chest", F, [26, -58, 48], [(0, -.2, 1.1 * f, 1.9 * f), (0, .4, 1.3 * f, 1.9 * f), (0, 1.0, 1.05 * f, 1.3 * f), (1, .55, .82 * f, .94 * f), (1, 1.0, .74 * f, .82 * f), (2, .5, .60 * f, .64 * f), (3, .1, .68 * f, .70 * f)], mat="coat", c=.3, glide=.35)
    H = [(1.7 * f, 9.0, Z(-6.0)), (2.05 * f, 6.2, Z(-6.0) + 1.4), (1.85 * f, 3.7, Z(-6.0) - 1.2), (1.85 * f, 1.0, Z(-6.0) - .5), (1.85 * f, 0, Z(-6.0) - .05)]
    k.limb("hind_l", "hind", H, [-34, 64, -48], [(0, -.2, 1.2 * f, 2.0 * f), (0, .4, 1.45 * f, 2.1 * f), (0, 1.0, 1.05 * f, 1.35 * f), (1, .55, .80 * f, 1.0 * f), (1, 1.0, .68 * f, .84 * f), (2, .5, .58 * f, .64 * f), (3, .1, .66 * f, .68 * f)], mat="coat", c=.3, glide=.28)
    for n, J in (("fore", F), ("hind", H)):
        x, z = J[-1][0], J[-1][2]
        for i, dx in enumerate((-.42, .42)):
            k.along("%shoof%d_l" % (n, i), "hoof", n + "_l3", [(z - .95, x + dx, .52, .38, .52), (z + .25, x + dx, .46, .40, .46), (z + 1.05, x + dx * .8, .20, .24, .20)])
    all_ = ["torso", "neck", "head", "beard", "chin", "skirt*", "apron", "train"]
    k.tint("light", .55, all_, spots={"scale": 1.0, "min": .56, "seed": 7, "stretch": [1.4, .35, 1.4]})
    k.tint("deep", .6, ["torso", "neck", "head"], spots={"scale": 1.6, "min": .56, "seed": 15, "stretch": [1, .6, 1]})
    k.tint("rust", .45, ["torso", "neck", "skirt*"], spots={"scale": 2.0, "min": .60, "seed": 33, "stretch": [1, .5, 1]})
    k.tint("coat", .9, ["skirt*", "apron", "train", "beard"], y=[6.2, 99], soft=3.0)
    k.tint("saddle", .85, ["torso"], ball={"at": [0, 14.2, Z(-1.6)], "r": [4.4, 2.6, Z(3.6)]}, spots={"scale": .8, "min": .30, "seed": 3}, soft=1.0)
    k.tint("sock", .95, ["fore_*", "hind_*"], y=[-1, 4.2], soft=.8)
    k.tint("muzzle", .85, ["head", "chin"], space="part", z=[A(3.7), 9], soft=.9)
    k.tint("skin", .9, ["head"], space="part", ax=[.28 * h, .62 * h], y=[-.35 * h, .2 * h], z=[A(4.7), 9])
    k.tint("light", .5, ["head"], space="part", ax=[1.0 * h, 9], y=[-.6, 1.0], z=[1.0 * h, 2.6 * h], soft=.4)
    if not young:
        k.tint("tip", .92, ["horn_*"], space="part", z=[1.9, 9], soft=.8)
        k.tint("rust", .5, ["horn_*"], spots={"scale": .5, "min": .5, "seed": 41, "stretch": [.4, 1, 1]})
        k.tint("tip", .9, ["horn_*"], space="part", x=[-.12, .12])
    for n, b in (("skirt*", py), ("apron", py), ("train", py + .6)):
        k.paint.append({"mode": "fringe", "parts": [n], "z": [round(b - hem - (2.3 if not young else 1.2), 2), round(b - hem - .05, 2)]})
    k.coats = {"wild": {}} if young else {"wild": {}, "old": {"colors": {"coat": "#54463a", "deep": "#372d26", "light": "#786450", "rust": "#80654c", "saddle": "#a39276"}}}
    k.life["ears_flat"] = [-20, 0, -10]
    k.life["tail_stream"] = 0
    k.look = {"rim": .3, "eye_shine": .3}
    motion(k, young, h, HD)
    return k


SK = ["skirt%d" % i for i in range(4)]


def sway(a, k=1, at=0.0, trail=0.0):
    """The hem swings out as the leg under it comes forward, each piece later than the one before it."""
    o = []
    for i, n in enumerate(SK):
        o += [osc(n + "_l", "rz", a, at + .10 * i, k), osc(n + "_r", "rz", a, at + .10 * i, k), osc(n + "_l", "rx", a * .6, at + .2 + .06 * i, 2 * k), osc(n + "_r", "rx", a * .6, at + .2 + .06 * i, 2 * k)]
    return o + [osc("apron", "rz", a, at, k), osc("apron", "rx", a * .5, at + .3, 2 * k), osc("train", "rz", a, at + .4, k), osc("train", "rx", a * .5, at + .1, 2 * k)]


def spread(left, right=None, fore=0, aft=0):
    o = {}
    for n in SK:
        o[n + "_l"], o[n + "_r"] = [0, 0, left], [0, 0, -(left if right is None else right)]
    return {**o, "apron": [-fore, 0, 0], "train": [aft, 0, 0]}


def motion(k, young, h, HD):
    q = .66 if young else 1.0
    import math
    a = math.radians(42)
    ls = 5.0 if not young else 3.95
    lip = (0, HD[0] - ls * h * math.sin(a) - 1.2 * h * math.cos(a), HD[1] + ls * h * math.cos(a) - 1.2 * h * math.sin(a))
    ears = [osc("ear_l", "ry", 14, 0, 2), osc("ear_r", "ry", 14, .4, 3)]
    wind = [osc(n + s, "rz", 1.6 * m, .08 * i + (.1 if m < 0 else 0), 1) for i, n in enumerate(SK) for s, m in (("_l", 1), ("_r", -1))]
    k.loop("stand", {}, [osc("rib", "rx", .5), osc("neck1", "ry", 3, .1), osc("head", "ry", 3, .2), osc("head", "rx", 1.5, .3), osc("jaw", "ry", 5, 0, 5)] + wind + ears, 6.0 * q ** .5)
    k.gait("walk", .95, 1.35 * q, .64, 1.1, {"hind_l": 0.0, "fore_l": .24, "hind_r": .5, "fore_r": .74}, {"neck1": [5, 0, 0]}, [osc("body", "y", .16, .3, 2), osc("body", "rz", 2.2, .8), osc("body", "x", .22, .8), osc("hind", "rz", 2.6, .8), osc("hind", "ry", 3, .04), osc("chest", "rz", -1.4, .8), osc("neck1", "rx", 2.8, .55, 2), osc("neck1", "ry", 2.5, .25), osc("head", "rx", -1.5, .6, 2)] + sway(4.5, 1, .05) + ears, tuck=30)
    # the run: the roof heaves, the thatch streams back and falls against the legs a beat late
    k.gait("run", 2.05, .54 * q ** .8, .32, 1.8, {"hind_l": 0.0, "hind_r": .14, "fore_l": .46, "fore_r": .60}, {"body": [0, 0, 0, 0, .1, 0], "neck1": [10, 0, 0], "head": [-8, 0, 0], "ear_l": [-20, 0, -10], "ear_r": [-20, 0, 10], "tail0": [24, 0, 0], **{n + s: [12, 0, m * 6, 0, .75, 0] for n in SK for s, m in (("_l", 1), ("_r", -1))}, "apron": [18, 0, 0, 0, .5, 0], "train": [34, 0, 0, 0, .8, 0]},
           [osc("body", "y", .7, .84), osc("body", "rx", 5, .50), osc("loin", "rx", -3, .90), osc("hind", "rx", -5, .90), osc("chest", "rx", 2.5, .84), osc("neck1", "rx", -6, .68), osc("head", "rx", -3, .62), osc("train", "rx", 11, .20), osc("apron", "rx", 10, .70)] + [osc(n + s, "rx", 6, .30 - .06 * i) for i, n in enumerate(SK) for s in ("_l", "_r")] + [osc(n + s, "rz", 6 * m, .34 - .06 * i) for i, n in enumerate(SK) for s, m in (("_l", 1), ("_r", -1))], tuck=46)
    # it feeds: three strokes of a fore foot to open the snow, then the nose goes in
    st = {"fore_l": [.2, 0, .5], "hind_l": [.1, 0, .3], "hind_r": [-.1, 0, -.3]}
    k.clips["graze"] = {"cycle_s": 5.6 * q ** .5, "keys": [{"t": 0, "pose": {"body": [3, 0, 0, 0, -.4, 0] if not young else [9, 0, 0, 0, -1.7, 0], "chest": [2, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [6, 0, 0]}, "feet": st}]}
    bring(k, "graze", "head", lip, .30, {"neck1": 9, "neck2": 6, "body": 1, "chest": 1.5}, key=0, least=-2, most=5)
    low = {b: list(v) for b, v in k.clips["graze"]["keys"][0]["pose"].items()}

    def g(t, foot=(0, 0, 0), up=0.0, ry=0.0, jaw=0.0):
        p = {b: list(v) for b, v in low.items()}
        p["neck1"] = [low["neck1"][0] - up, ry, 0]
        p["head"] = [low["head"][0] - up * .4, ry * .8, 0]
        p["jaw"] = [jaw, 0, 0]
        p["skirt0_r"] = [foot[2] * -3, 0, -abs(foot[1]) * 5]
        return {"t": t, "pose": p, "feet": {**st, "fore_r": [-.1, *foot[1:3], foot[3] if len(foot) > 3 else 0]}}
    k.clips["graze"]["keys"] = [g(0, up=16), g(.06, (0, 2.0, 1.4, -10), 18), g(.10, (0, 0, 2.2), 17), g(.16, (0, .1, -1.2, 14), 16), g(.22, (0, 2.0, 1.4, -10), 18), g(.26, (0, 0, 2.2), 17), g(.32, (0, .1, -1.2, 14), 15), g(.38, (0, .9, -.4, 10), 10), g(.44, (0, 0, 0), 0, 3), g(.52, up=.6, ry=5, jaw=8), g(.60, up=0, ry=0, jaw=1), g(.68, up=.8, ry=-5, jaw=8), g(.76, up=0, ry=-6, jaw=1), g(.84, up=1.0, ry=-2, jaw=8), g(.91, up=4, ry=0, jaw=1), g(1, up=16)]
    k.loop("drink", {"body": [4, 0, 0, 0, -.6, 0] if not young else [9, 0, 0, 0, -1.7, 0], "chest": [3, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [2, 0, 0]}, [osc("jaw", "rx", 4, 0, 4), osc("head", "rx", 1.2, 0, 4)] + ears, 3.4 * q ** .5, feet={"fore_l": [.3, 0, .8], "fore_r": [-.3, 0, .4]})
    bring(k, "drink", "head", lip, .2, {"neck1": 9, "neck2": 6, "body": 1, "chest": 1.5}, least=-2, most=5)
    k.loop("alert", {"neck1": [-12, 0, 0], "neck2": [-8, 0, 0], "head": [4, 0, 0], "ear_l": [10, 14, 0], "ear_r": [10, -14, 0]}, [osc("neck2", "ry", 3), osc("rib", "rx", .7, 0, 2), osc("head", "rx", 1.2, .1, 2)] + wind, 3.6, feet={"fore_l": [.2, 0, .4], "fore_r": [-.2, 0, -.2]})
    # lying, it is a hillock: the hem runs out over the ground on all sides
    out = spread(62 if not young else 34, None, 58 if not young else 26, 50 if not young else 22)
    k.loop("sleep", {**out, "body": [0, 0, 2, 0, -5.0, 0], "neck1": [12, 10, 0], "neck2": [6, 10, 0], "head": [-6, 8, 4], "ear_l": [-14, 0, -8], "ear_r": [-14, 0, 8], "fore_l0": [0, 0, 0, 0, .8, 0], "fore_r0": [0, 0, 0, 0, .8, 0]}, [osc("rib", "rz", .8), osc("rib", "rx", .7), osc("chest", "rx", .6, .05), osc("ear_l", "ry", 9, .2, 2)], 6.0 * q ** .5,
           feet={"fore_l": [-.1, 5.0, -2.6], "fore_r": [.1, 5.0, -2.2], "hind_l": [.2, 5.0, 3.4], "hind_r": [-.2, 5.0, 3.0]}, attach=1)
    k.lies.append("sleep")
    if young:
        hop = {n: [0, 1.5, .2, 22] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}
        k.clips["play"] = {"cycle_s": 1.7, "keys": [{"t": 0}, {"t": .14, "pose": {"body": [6, 0, 0, 0, -1.1, 0], "neck1": [12, 0, 0], **spread(4)}}, {"t": .30, "pose": {"body": [-7, 7, 5, 0, 1.4, 0], "neck1": [-10, 14, 0], "head": [-6, 10, 12], "tail0": [50, 0, 0], **spread(-6)}, "feet": hop}, {"t": .46, "pose": {"body": [6, 0, 0, 0, -1.1, 0], "neck1": [16, 0, 0], **spread(22)}}, {"t": .64, "pose": {"body": [8, -7, -5, 0, 1.2, 0], "neck1": [6, -14, 0], "head": [0, -10, -12], "tail0": [60, 0, 0], **spread(-6)}, "feet": hop}, {"t": .82, "pose": {"body": [4, 0, 0, 0, -.9, 0], "neck1": [10, 0, 0], **spread(18)}}, {"t": 1}]}
    else:
        # the face along the inside of the foreleg, down and up, down and up; then it lifts only its eyes
        base = {"body": [3, 0, -2, -.2, -.4, -.3], "chest": [2, 6, 0], "ear_l": [-16, 0, -8], "ear_r": [-16, 0, 8]}
        ft = {"fore_l": [.5, 0, 2.3], "fore_r": [-.4, 0, -.4], "hind_l": [.3, 0, .2], "hind_r": [-.3, 0, -.4]}
        n = lambda t, d, hx=10, ry=7, rz=12, **o: {"t": t, "pose": {**base, "neck1": [22 + d, ry, 0], "neck2": [10 + d * .4, ry, 0], "head": [hx - d * .5, ry, rz], "apron": [-6 - d * .5, 0, 0], "skirt0_l": [0, 0, 7 + d * .2], **o}, "feet": ft}      # noqa: E731
        k.clips["threat"] = {"cycle_s": 5.2, "keys": [n(0, 0), n(.09, 15), n(.18, 1), n(.27, 16), n(.36, 2), n(.45, 14), n(.54, 0), n(.62, -4, 2, 2, 2), n(.72, -5, -2, -4, -3), n(.80, -5, -3, -9, -4), n(.90, -4, 4, -2, 0), n(1, 0)]}
    side = {**spread(-14, 6, 4, 0), "body": [0, 0, 82, 0, -5, 0], "chest": [2, -3, 0], "neck1": [8, -8, 0], "neck2": [4, -8, 0], "head": [6, -8, 4], "jaw": [8, 0, 0]}
    topple(k, side, {"fore_l": [-.1, .6, 1.0, 26], "fore_r": [.1, 2.4, -.4, 30], "hind_l": [-.1, .6, -.4, 26], "hind_r": [.1, 2.0, -1.2, 26]}, 1.5 * q ** .5,
           kneel={**spread(-4, -44, 6, 0), "body": [4, 0, 12, 0, -1.4, 0], "neck1": [16, 0, 0], "head": [8, 0, 0]})
    k.track = {"prints": {"fore": ["..##.##..", ".###.###.", "####.####", "####.####", "####.####", "####.####", ".###.###."], "hind": ["..##.##..", ".###.###.", "####.####", "####.####", ".###.###."]}, "cell_m": .018 if not young else .010, "stride_m": 1.35 if not young else .75, "gauge_m": .42 if not young else .24,
               "order": "the hind foot into the print of the fore, and to both sides of the line the snow brushed by the hem", "doc": "Two half moons, round as a loaf, and between them the snow is swept. Where many end in one ring with all toes outward, something came here before you, and went away again."}


SPECIES = {"musk_ox": musk_ox, "musk_ox_young": lambda: musk_ox(True)}
