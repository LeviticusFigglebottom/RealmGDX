"""The lynx: high in the rump, long in the leg, snowshoe paws, a bob of a tail with a black end, tufts on its ears and a
ruff at its jaws. It goes low, its head carried level with its back and its shoulder blades standing up in turn."""
from make_wild import Beast, about, bring, osc


def lynx(young=False):
    k = Beast("lynx_young", "A lynx kitten: thick legs, a round head too big for it, ears it has not grown into.", .4, .52) if young else \
        Beast("lynx", "A lynx: long-legged and high in the rump, tufted ears, a ruff, a black-tipped bob of a tail.", .34)
    lg, ln, hs, fat = (.72, .78, 1.42, 1.08) if young else (1, 1, 1.17, 1)
    Y = lambda y: y - 8.6 * (1 - lg)                                  # noqa: E731
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#8e8576", "deep": "#686054", "light": "#b3aa9a", "pale": "#e2ddd2", "spot": "#40382f", "points": "#857b6b", "black": "#1f1a18", "skin": "#5b3c36", "inner": "#a5907c", "eye": "#b08a35", "eye_lit": "#120e09", "claw": "#2a231d", "maw": "#6d2f2c", "tooth": "#ddd4bd"})
    if young:
        k.colors.update({"coat": "#978d7d", "deep": "#71685b", "eye": "#7f8f96"})
    k.mats.update({"paw": {"kind": "coat", "color": "light"}, "ear": {"kind": "coat", "color": "coat"}, "fur": {"kind": "hair", "color": "pale"}, "black": {"kind": "hair", "color": "black"}, "skin": {"kind": "matte", "color": "skin"},
                   "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.finish["fur"] = {"grain": .16, "streak": 5, "top": .06, "under": .16, "edge": .04}
    f = fat
    N0, N1, HD = (Y(9.4), Z(4.9)), (Y(10.6), Z(4.9) + 1.4), (Y(11.7), Z(4.9) + 2.6)
    if young:
        N1, HD = (Y(10.4), Z(4.9) + 1.0), (Y(11.4), Z(4.9) + 1.7)
    T = [(Y(9.7), Z(-6.9)), (Y(9.1), Z(-6.9) - 1.2)]
    k.frame4([(Y(9.2), Z(-4.2)), (Y(9.1), Z(-2.2)), (Y(8.9), 0), (Y(8.9), Z(1.8)), (Y(9.0), Z(3.4))], [N0, N1], HD, (-.45 * hs, .2 * hs), (.78 * hs, .72 * hs, -.35 * hs), T)
    k.path("torso", "coat", [(Y(9.3), Z(-7.1), .7 * f, .8 * f, "hind"), (Y(9.2), Z(-6.4), 1.2 * f, 1.4 * f, "hind"), (Y(9.1), Z(-4.8), 1.42 * f, 1.85 * f, "hind"), (Y(8.95), Z(-2.6), 1.28 * f, 1.65 * f, "loin"), (Y(8.65), Z(-.2), 1.32 * f, 1.8 * f, "body"),
                             (Y(8.55), Z(2.0), 1.42 * f, 2.1 * f, "rib"), (Y(8.75), Z(3.9), 1.34 * f, 2.1 * f, "chest"), (Y(9.1), Z(5.2), 1.0 * f, 1.5 * f, "chest")], c=.5)
    k.path("neck", "coat", [(Y(9.0), Z(4.2), 1.15 * f, 1.7 * f, "chest"), (N0[0] + .3, N0[1] + .5, 1.12 * f, 1.5 * f, "neck1"), (N1[0], N1[1], 1.05 * f, 1.25 * f, "neck2"), (N1[0] * .5 + HD[0] * .5, N1[1] * .5 + HD[1] * .5, 1.08 * f, 1.2 * f, "neck2"), (HD[0] - .1, HD[1] - .1, .95 * hs, 1.0 * hs, "head")], c=.4, caps=[False, False])
    h = hs
    k.on("head", "coat", "head", None, [(-1.15 * h, -.05 * h, .72 * h, .72 * h), (-.7 * h, .08 * h, 1.08 * h, 1.05 * h), (.1 * h, .12 * h, 1.22 * h, 1.12 * h), (.8 * h, .05 * h, 1.12 * h, .95 * h), (1.05 * h, -.14 * h, .78 * h, .62 * h), (1.45 * h, -.24 * h, .66 * h, .48 * h), (1.64 * h, -.25 * h, .46 * h, .34 * h)], at=[0, *HD], c=.4 * h, dir=-8)
    k.on("chin", "fur", "jaw", "head", [(.2 * h, -.82 * h, .56 * h, .22 * h), (1.0 * h, -.80 * h, .50 * h, .19 * h), (1.46 * h, -.76 * h, .36 * h, .13 * h)])
    k.on("mouth", "maw", "head", "head", [(.6 * h, -.60 * h, .44 * h, .08 * h), (1.42 * h, -.62 * h, .36 * h, .06 * h)])
    for x, z, y0, n, b in ((.30, 1.42, -.58, .26, "head"), (.26, 1.3, -.70, -.24, "jaw")):
        k.tube("fang%s_l" % b, "tooth", b, [[x * h, y0 * h, z * h, .07 * h, .07 * h], [x * h, (y0 - n) * h, z * h, .02, .02]], on="head")
    k.on("nose", "skin", "head", "head", [(1.5 * h, .03 * h, .24 * h, .14 * h), (1.72 * h, -.03 * h, .18 * h, .11 * h)])
    # ears: tall, pointed, each with its tuft
    e = [r * h for r in (.78, .78, -.35)]
    k.on("ear_l", "ear", "ear_l", "head", [(-.25 * h, 0, .52 * h, .18 * h), (.5 * h, .02, .42 * h, .15 * h), (1.25 * h, 0, .12 * h, .08 * h)], at=e, dir=98, rot=[0, 0, -20])
    if not young:
        k.on("tuft_l", "black", "ear_l", "head", [(1.05, 0, .12, .08), (1.6, .05, .10, .06), (2.05, .14, .03, .03)], at=e, dir=98, rot=[0, 0, -20])
        # the ruff: hanging from the cheeks to a point
        k.tube("ruff_l", "fur", "head", [[1.0, .2, -.2, .30, .75], [1.36, -.6, -.25, .30, .72], [1.25, -1.35, -.15, .20, .46], [1.0, -1.95, -.05, .05, .1]], on="head", up=[0, 0, 1])
    k.eye([.84 * h, .28 * h, .84 * h], .13 * h, .14 * h, .13 * h, glint=-9)
    k.paint.pop()
    # legs
    F = [(1.0, 8.5 * lg, Z(3.9)), (1.12, 5.5 * lg, Z(3.9) - 1.15 * lg), (1.08, 2.0 * lg, Z(3.9) - .25 * lg), (1.08, .62 * lg, Z(3.9) - .1), (1.08, 0, Z(3.9) + .35)]
    k.limb("fore_l", "chest", F, [20, -62, 66], [(0, -.32, .62 * f, 1.0 * f), (0, .35, .80 * f, 1.25 * f), (0, 1.0, .72 * f, .92 * f), (1, .5, .58 * f, .68 * f), (1, 1.0, .52 * f, .60 * f), (2, .6, .54 * f, .56 * f), (3, .2, .52 * f, .5 * f)], c=.22, glide=.42)
    H = [(1.05, 8.9 * lg, Z(-5.0)), (1.28, 5.6 * lg, Z(-5.0) + 1.75 * lg), (1.16, 2.75 * lg, Z(-5.0) - 1.75 * lg), (1.16, .62 * lg, Z(-5.0) - .75 * lg), (1.16, 0, Z(-5.0) - .3)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.22, .72 * f, 1.35 * f), (0, .30, .96 * f, 1.75 * f, -.3), (0, .95, .86 * f, 1.15 * f, -.1), (1, .5, .62 * f, .80 * f), (1, .97, .50 * f, .66 * f), (2, .5, .48 * f, .54 * f), (3, .2, .50 * f, .5 * f)], c=.24, glide=.3)
    k.paw("fore_l", .92 * f, .52, 2.3, 4, spread=.26, heel=.45)
    k.paw("hind_l", .86 * f, .50, 2.3, 4, spread=.26, heel=.45)
    k.path("tail", "coat", [(T[0][0] - .1, T[0][1] + .7, .5, .5, "tail0"), (T[0][0] - .15, T[0][1] - .5, .52, .52, "tail0"), (T[1][0] - .2, T[1][1] - .2, .54, .54, "tail1"), (T[1][0] - (1.4 if not young else .9), T[1][1] - (.9 if not young else .6), .34, .34, "tail1")], c=.2)
    # coat: ochre over grey, spotted, pale beneath
    k.tint("deep", .5, ["torso", "neck"], n=[0, 1, 0], nmin=.6, ax=[0, .8], soft=.6)
    k.tint("light", .5, ["torso", "neck", "head", "fore_*", "hind_*"], spots={"scale": 1.1, "min": .60, "seed": 13, "stretch": [1, 1, .6]})
    k.tint("pale", 1, ["torso"], n=[0, -1, 0], nmin=.25, soft=.6)
    k.tint("pale", .7, ["torso"], y=[-9, Y(7.6)], soft=.7)
    k.tint("pale", .7, ["neck"], ball={"at": [0, Y(9.0), Z(6.2)], "r": [1.6, 2.2, 1.8]}, soft=.9)
    k.tint("light", .55, ["fore_*", "hind_*"], y=[-1, 3.6 * lg], soft=2.4)
    k.tint("spot", .72 if not young else .5, ["torso", "fore_*", "hind_*"], spots={"kind": "cells", "scale": .72, "min": .72, "seed": 6, "stretch": [1, 1, 1]})
    k.tint("deep", .4, ["neck", "head"], spots={"scale": .7, "min": .66, "seed": 17})
    k.tint("pale", .9, ["head"], space="part", y=[-9, -.22 * h], z=[-.3 * h, 9], soft=.25)
    k.tint("pale", .8, ["head"], space="part", y=[.12 * h, .62 * h], z=[.72 * h, 1.16 * h], ax=[.3 * h, .8 * h])
    k.tint("spot", .7, ["head"], space="part", y=[.5 * h, 9], ax=[.34 * h, .52 * h], z=[-.4 * h, 1.1 * h])
    k.tint("inner", .9, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .3 * h])
    k.tint("black", .85, ["ear_*"], space="part", n=[0, 1, 0], nmin=.3, z=[.45 * h, 9])
    if not young:
        k.tint("spot", .7, ["ruff_*"], space="part", y=[-9, -1.2], soft=.4)
        k.tint("coat", .6, ["ruff_*"], space="part", y=[-.4, 9], soft=.5)
    k.tint("black", 1, ["tail"], z=[-99, T[1][1] - .15])
    k.coats = {"wild": {}} if young else {"wild": {}, "tawny": {"colors": {"coat": "#8f7a60", "deep": "#665544", "light": "#b3a084", "points": "#857058"}}}
    k.look = {"rim": .3, "eye_shine": .9}
    motion(k, young, lg, ln, hs, F, H)
    return k


FLAT = {"ear_l": [-66, -24, -30], "ear_r": [-66, 24, 30]}


def motion(k, young, lg, ln, hs, F, H):
    hip, sho = (H[0][1], H[0][2]), (F[0][1], F[0][2])
    muzzle = (0, k.at["head"][1] - .85 * hs, k.at["head"][2] + 1.6 * hs)
    k.loop("stand", {"neck1": [4, 0, 0], "head": [-2, 0, 0]}, [osc("chest", "rx", .7), osc("neck1", "rx", 1.4, .15), osc("neck2", "ry", 8, .1), osc("head", "ry", 12, .2), osc("ear_l", "ry", 14, .3, 3), osc("tail0", "ry", 10, 0, 4)], 4.4)
    lat = {"hind_r": 0.0, "fore_r": .24, "hind_l": .5, "fore_l": .74}
    # the stalk: belly down, head out level, the shoulder blades up in turn
    k.gait("walk", 1.0 * lg, 1.15 if not young else .62, .66, 1.25 * lg, lat, {"body": [2, 0, 0, 0, -1.5 * lg, 0], "loin": [-3, 0, 0], "chest": [2, 0, 0], "neck1": [30, 0, 0], "neck2": [16, 0, 0], "head": [-40, 0, 0], "tail0": [-14, 0, 0]},
           [osc("body", "y", .16, .3, 2), osc("chest", "rz", 5, .74), osc("hind", "rz", -4, .45), osc("hind", "ry", 5, .05), osc("chest", "ry", -4, .05), osc("neck1", "ry", 3, .1), osc("neck1", "rz", -5, .74), osc("fore_l0", "y", .5, .98), osc("fore_r0", "y", .5, .48), osc("neck1", "rx", 1.5, .55, 2), osc("head", "rx", -1.5, .55, 2), osc("tail0", "ry", 7, .2)], tuck=34)
    # the rush: two great bounds, the back a bow and then a string
    k.gait("run", 2.7 * lg, .50 if not young else .36, .17, 2.6 * lg, {"hind_l": 0.0, "hind_r": .07, "fore_l": .40, "fore_r": .50}, {"body": [0, 0, 0, 0, -.3, 0], "neck1": [18, 0, 0], "neck2": [6, 0, 0], "head": [-22, 0, 0], "tail0": [24, 0, 0], **{b: [v[0] * .5, v[1] * .5, v[2] * .5] for b, v in FLAT.items()}},
           [osc("body", "y", 1.25 * lg, .80), osc("body", "rx", 6, .46), osc("loin", "rx", -11, .86), osc("hind", "rx", -15, .86), osc("rib", "rx", 8, .82), osc("chest", "rx", 9, .80), osc("neck1", "rx", -14, .82), osc("head", "rx", -4, .7), osc("tail0", "rx", 18, .1)], tuck=74)
    low = {"fore_l": [.2, 0, .9 * ln], "fore_r": [-.2, 0, .4 * ln], "hind_l": [.35, 0, .9 * lg], "hind_r": [-.35, 0, 1.2 * lg]}
    crouch = {"body": [5, 0, 0, 0, -4.4 * lg, 0], "loin": [-6, 0, 0], "hind": [-6, 0, 0], "chest": [4, 0, 0], "neck1": [30, 0, 0], "neck2": [14, 0, 0], "head": [2, 0, 0], "tail0": [-16, 0, 0]}
    # it feeds crouched, holding with one paw and tearing upward and aside
    k.loop("graze", crouch, [osc("head", "rx", 8, 0, 3), osc("neck1", "rx", 4, .02, 3), osc("head", "rz", 12, .1), osc("neck2", "ry", 8, .1), osc("jaw", "rx", 6, 0, 6), osc("chest", "ry", 2.5, .05, 2)], 2.8, feet=dict(low, fore_l=[-.1, 0, 2.2 * ln]))
    bring(k, "graze", "head", muzzle, .85, {"neck1": 12, "neck2": 6}, least=-3)
    k.clips["graze"]["pose"]["jaw"] = [6, 0, 0]
    k.loop("drink", crouch, [osc("jaw", "rx", 5, 0, 7), osc("head", "rx", 1.6, 0, 7), osc("ear_l", "ry", 12, 0, 2), osc("ear_r", "ry", -12, .3, 2)], 2.4, feet=low)
    k.clips["drink"]["pose"]["head"] = [-14, 0, 0]
    k.clips["drink"]["pose"]["jaw"] = [5, 0, 0]
    bring(k, "drink", "head", muzzle, .12, {"neck1": 12, "neck2": 6}, least=-3)
    # it has seen you: up on its long legs, one paw stopped in the air
    k.loop("alert", {"body": [-4, 0, 0, 0, .25, 0], "neck1": [-14, 0, 0], "neck2": [-8, 0, 0], "head": [22, 0, 0], "ear_l": [6, 12, 6], "ear_r": [6, -12, -6], "tail0": [16, 0, 0]}, [osc("head", "ry", 3), osc("chest", "rx", .5, 0, 2), osc("tail0", "ry", 12, 0, 3)], 3.2, feet={"fore_l": [0, 2.4 * lg, .5 * lg]})
    k.loop("sit", {"body": about(k, hip, -37, -3.9 * lg, .5), "hind": [-10, 0, 0], "loin": [-6, 0, 0], "rib": [4, 0, 0], "chest": [6, 0, 0], "neck1": [4, 0, 0], "neck2": [6, 0, 0], "head": [22, 0, 0], "tail0": [34, 20, 0]}, [osc("chest", "rx", .8, 0, 2), osc("head", "ry", 18), osc("neck2", "ry", 8, .05), osc("ear_l", "ry", 14, .1, 3), osc("ear_r", "ry", -14, .5, 2)], 4.4,
           feet={"fore_l": [-.15, 0, -1.5 * ln], "fore_r": [.15, 0, -1.7 * ln], "hind_l": [.35, 0, 2.2 * lg], "hind_r": [-.35, 0, 2.2 * lg]})
    k.loop("sleep", {"fore_l0": [0, 0, 0, 0, 1.7 * lg, -.8], "fore_r0": [0, 0, 0, 0, 1.7 * lg, -.8], "body": [0, 0, 5, 0, -5.6 * lg, 0], "rib": [0, 20, 0], "chest": [4, 24, 0], "neck1": [30, 34, 0], "neck2": [16, 28, 0], "head": [-24, 26, 14], "loin": [0, -18, 0], "hind": [0, -26, 0], "tail0": [-8, -50, 0], "ear_l": [-14, 0, 0], "ear_r": [-14, 0, 0]},
           [osc("rib", "rx", 1.1), osc("chest", "rx", 1.0, .05), osc("ear_l", "ry", 8, .2, 2)], 5.2, feet={"fore_l": [-.5, 6.0 * lg, 5.4 * lg, 0], "fore_r": [.4, 6.0 * lg, 6.2 * lg, 0], "hind_l": [-.2, 6.5 * lg, 4.4 * lg, 0], "hind_r": [.4, 6.5 * lg, 4.4 * lg, 0]}, attach=1)
    k.lies.append("sleep")
    # at bay: humped up on stiff legs, the ears laid flat, the mouth open at you
    k.loop("threat", dict(FLAT, **{"body": [4, 0, 0, 0, 1.7 * lg, -.6], "loin": [-22, 0, 0], "hind": [-22, 0, 0], "rib": [21, 0, 0], "chest": [21, 0, 0], "neck1": [-6, 0, 0], "neck2": [0, 0, 0], "head": [-22, 0, 0], "jaw": [34, 0, 0], "tail0": [40, 0, 0], "tail1": [10, 0, 0]}),
           [osc("body", "z", .35), osc("neck1", "rx", 5, .1), osc("head", "rx", -4, .1), osc("jaw", "rx", 7, 0, 2), osc("body", "rz", 2, .2), osc("tail0", "ry", 12, 0, 4)], 1.5, feet={"fore_l": [.35, 0, -1.4 * ln], "fore_r": [-.35, 0, -1.0 * ln], "hind_l": [.35, 0, 2.4 * ln], "hind_r": [-.35, 0, 1.8 * ln]})
    if young:
        # at play: rump up, a pat at nothing, a hop aside
        bow = {"body": [16, 0, 0, 0, -1.4 * lg, -.4], "hind": [6, 0, 0], "neck1": [-14, 0, 0], "head": [-4, 0, 0], "tail0": [40, 0, 0]}
        ft = {"fore_l": [.3, 0, 1.6 * ln], "fore_r": [-.3, 0, 1.2 * ln]}
        k.clips["play"] = {"cycle_s": 2.0, "keys": [{"t": 0, "pose": bow, "feet": ft}, {"t": .18, "pose": dict(bow, hind=[6, 12, 0], tail0=[40, 24, 0]), "feet": ft}, {"t": .30, "pose": dict(bow, hind=[6, -12, 0], tail0=[40, -24, 0]), "feet": ft},
                           {"t": .42, "pose": {"body": about(k, hip, -22, 0, 0), "neck1": [6, 0, 0], "head": [18, 0, 0], "tail0": [20, 0, 0]}, "feet": {"fore_l": [-.3, 5.0 * lg, 2.4 * lg, 20], "fore_r": [.2, 3.6 * lg, 1.2 * lg, 30]}},
                           {"t": .54, "pose": {"body": [8, 0, 0, 0, -1.2 * lg, .6], "neck1": [20, 0, 0], "head": [-6, 0, 0], "tail0": [30, 0, 0]}, "feet": {"fore_l": [-.3, 0, 2.4 * ln], "fore_r": [.3, 0, 1.8 * ln]}},
                           {"t": .70, "pose": {"body": [0, 14, 0, 1.0, 2.2, 0], "loin": [-12, 0, 0], "hind": [-12, 0, 0], "chest": [12, 0, 0], "tail0": [40, 0, 0]}, "feet": {n: [.6, 2.6 * lg, 0, 20] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}},
                           {"t": .82, "pose": {"body": [0, 8, 0, .5, -1.0, 0]}}, {"t": 1, "pose": bow, "feet": ft}]}
    k.once("dead", [(0,), (1, {"body": [0, 0, 80, 0, -4, 0]})], .9)
    pad = {"fore": ["..#..#...", ".##.##.#.", ".##.##.##", "#......##", "##.###...", "##.#####.", "..######.", "..##.##..", "........."], "hind": ["..#..#..", ".##.##.#", ".##.##.#", "#.......", "#..###..", "..#####.", "..#####.", "........"]}
    k.track = {"prints": pad, "cell_m": .011 if not young else .006, "stride_m": 1.0 if not young else .4, "gauge_m": .16 if not young else .1, "order": "a single line of prints, the hind foot set down in the print of the fore",
               "doc": "Round as a saucer and as wide as a hand, no claws showing, one straight line of them as if it had walked a rope."}


SPECIES = {"lynx": lynx, "lynx_young": lambda: lynx(True)}
