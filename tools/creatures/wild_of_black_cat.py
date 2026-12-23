"""The black cat: lean and leggy, a small wedge of a head on a thin neck, ears too large for it, a whip of a tail with a mind of
its own. It walks with its hind feet in the prints of its fore, sits with its tail round its feet, washes, and stares."""
import math

from make_wild import Beast, about, bring, osc, topple, where
from wild_of_coyote import mouth

TAIL = ["tail%d" % i for i in range(6)]
NEAR = .20                                                            # half the width of its track, voxels: it walks a rope


def black_cat(young=False):
    k = Beast("black_cat_young", "A black kitten: a round head on a stalk of a neck, a pot belly, a spike of a tail.", .2, .62) if young else \
        Beast("black_cat", "A black cat: lean, long-legged, large-eared, with a long whip of a tail it carries like a question.", .2)
    lg, ln, hs, f, tl = (.74, .76, 1.34, 1.12, .60) if young else (1, 1, 1, 1, 1)
    Y = lambda y: y - 3.95 * (1 - lg)                                 # noqa: E731
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#26221f", "deep": "#171413", "light": "#38322d", "rust": "#3d2c21", "stripe": "#1b1816", "sock": "#211d1b", "bib": "#2b2623", "skin": "#2c2220", "inner": "#6b4c45", "eye": "#a7a83c", "eye_lit": "#d9d58a", "pupil": "#0b0a08", "maw": "#7b3a38", "tooth": "#ded6c2", "whisk": "#8f877b", "claw": "#cfc5b0"})
    if young:
        k.colors.update({"coat": "#2b2623", "light": "#3d3631", "rust": "#4a3628", "eye": "#7d93a0", "eye_lit": "#c3d0d6"})
    k.mats.update({"ear": {"kind": "coat", "color": "coat"}, "paw": {"kind": "coat", "color": "sock"}, "skin": {"kind": "matte", "color": "skin"}, "pupil": {"kind": "matte", "color": "pupil"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "whisk": {"kind": "matte", "color": "whisk"}})
    N0, N1, HD = (Y(4.62), Z(1.95)), (Y(4.62) + .62 * (.8 if young else 1), Z(1.95) + .48), (Y(4.62) + 1.08 * (.86 if young else 1), Z(1.95) + .90)
    T = [(Y(4.38) - .02 * i, Z(-2.72) - .94 * tl * i) for i in range(6)]
    k.frame4([(Y(4.36), Z(-1.6)), (Y(4.26), Z(-.85)), (Y(4.18), 0), (Y(4.16), Z(.7)), (Y(4.22), Z(1.3))], [N0, N1], HD, (-.26 * hs, .12 * hs), (.44 * hs, .48 * hs, -.16 * hs), T)
    belly = .14 if young else 0
    k.path("torso", "coat", [(Y(4.30), Z(-2.86), .34 * f, .40 * f, "hind"), (Y(4.28), Z(-2.50), .56 * f, .68 * f, "hind"), (Y(4.22), Z(-1.75), .66 * f, .80 * f, "hind"), (Y(4.24) - belly * .5, Z(-.85), .50 * f + belly * .8, .56 * f + belly * .8, "loin"),
                             (Y(4.12) - belly, Z(.05), .55 * f + belly, .68 * f + belly, "body"), (Y(4.00), Z(.90), .64 * f, .86 * f, "rib"), (Y(4.10), Z(1.60), .56 * f, .86 * f, "chest"), (Y(4.28), Z(2.12), .42 * f, .62 * f, "chest")], c=.24)
    k.path("neck", "coat", [(Y(4.30), Z(1.55), .46 * f, .66 * f, "chest"), (N0[0] + .06, N0[1] + .06, .43 * f, .56 * f, "neck1"), (N1[0], N1[1], .39 * f, .46 * f, "neck2"), (HD[0] - .12, HD[1] - .06, .42 * hs, .44 * hs, "head")], c=.2, caps=[False, False])
    h = hs
    k.on("head", "coat", "head", None, [(-.62 * h, 0, .36 * h, .36 * h), (-.36 * h, .04 * h, .58 * h, .54 * h), (.10 * h, .06 * h, .66 * h, .58 * h), (.44 * h, .02 * h, .60 * h, .48 * h), (.62 * h, -.10 * h, .42 * h, .32 * h), (.88 * h, -.15 * h, .33 * h, .24 * h), (.99 * h, -.16 * h, .20 * h, .16 * h)], at=[0, *HD], c=.2 * h, dir=-10)
    k.on("chin", "coat", "jaw", "head", [(.10 * h, -.42 * h, .32 * h, .12 * h), (.58 * h, -.42 * h, .26 * h, .10 * h), (.86 * h, -.40 * h, .17 * h, .07 * h)])
    k.on("mouth", "maw", "head", "head", [(.30 * h, -.32 * h, .24 * h, .05 * h), (.84 * h, -.34 * h, .18 * h, .04 * h)])
    mouth(k, (.10 * h, .50 * h), -.24 * h, -.40 * h, (.34 * h, .30 * h))
    if not young:
        k.tube("fang_l", "tooth", "head", [[.13 * h, -.26 * h, .84 * h, .035 * h, .035 * h], [.13 * h, -.43 * h, .82 * h, .01, .01]], on="head")
    k.on("nose", "skin", "head", "head", [(.93 * h, -.04 * h, .11 * h, .07 * h), (1.04 * h, -.08 * h, .08 * h, .05 * h)])
    e, el = [r * h for r in (.42, .40, -.12)], .86 if young else 1
    k.on("ear_l", "ear", "ear_l", "head", [(-.12 * h, 0, .33 * h, .11 * h), (.34 * h * el, .02, .26 * h, .09 * h), (.88 * h * el, 0, .05 * h, .04 * h)], at=e, dir=96, rot=[0, 0, -20])
    # the eyes look forward: large, slit, set a little aslant
    k.eye([.36 * h, .12 * h, .535 * h], .10 * h, .095 * h, .165 * h, glint=0)
    k.shut = {"eye_l": [0, 0, 0, -.20 * h, 0, -.40 * h], "eye_r": [0, 0, 0, .20 * h, 0, -.40 * h]}
    k.on("pupil_l", "pupil", "eye_l", "head", [(-.10 * h, 0, .03 * h, .085 * h), (.112 * h, 0, .03 * h, .085 * h)], at=[.375 * h, .12 * h, .535 * h])
    k.bones.append({"name": "feel_l", "parent": "head", "on": "head", "at": [r * h for r in (.28, -.16, .82)], "mirror": True})
    for i, (dy, dz) in enumerate(((.05, -.24), (-.12, -.16))):
        k.tube("whisk%d_l" % i, "whisk", "feel_l", [[.28 * h, -.16 * h, .82 * h, .014, .014], [.92 * h, (-.16 + dy) * h, (.82 + dz) * h, .008, .008]], on="head")
    # legs: thin as pencils below, a long thigh
    F = [(.40, 3.95 * lg, Z(1.45)), (.44, 2.60 * lg, Z(1.45) - .52 * lg), (.42, 1.00 * lg, Z(1.45) - .06 * lg), (.42, .26 * lg, Z(1.45) + .02), (.42, 0, Z(1.45) + .16)]
    k.limb("fore_l", "chest", F, [20, -60, 58], [(0, -.32, .30 * f, .48 * f), (0, .35, .33 * f, .50 * f), (0, 1.0, .24 * f, .32 * f), (1, .5, .19 * f, .23 * f), (1, 1.0, .165 * f, .20 * f), (2, .6, .17 * f, .18 * f), (3, .2, .18 * f, .18 * f)], c=.09, glide=.42)
    H = [(.42, 4.18 * lg, Z(-1.85)), (.54, 2.72 * lg, Z(-1.85) + .78 * lg), (.46, 1.34 * lg, Z(-1.85) - .72 * lg), (.46, .26 * lg, Z(-1.85) - .32 * lg), (.46, 0, Z(-1.85) - .16)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.22, .32 * f, .60 * f), (0, .30, .43 * f, .82 * f, -.12), (0, .95, .36 * f, .50 * f, -.04), (1, .5, .21 * f, .29 * f), (1, .97, .16 * f, .25 * f), (2, .5, .155 * f, .18 * f), (3, .2, .17 * f, .18 * f)], c=.1, glide=.3)
    for n, J in (("fore", F), ("hind", H)):
        x, z, w = J[-1][0], J[-1][2], (.25 if n == "fore" else .235) * f
        k.along(n + "paw_l", "paw", n + "_l3", [(z - .30, x, .18, w * .72, .17), (z + .06, x, .20, w, .20), (z + .30, x, .13, w * .98, .13)])
        k.along(n + "toe_l", "paw", n + "_l3", [(z + .18, x, .115, w * .46, .115), (z + .43, x, .08, w * .40, .08)], caps=[False, True])
    tw = [.17, .185, .18, .17, .155, .14] if not young else [.24, .24, .21, .17, .13, .09]
    k.path("tail", "coat", [(T[0][0] - .02, T[0][1] + .30, tw[0] * 1.25, tw[0] * 1.35, "tail0")] + [(y, z, w, w, "tail%d" % i) for i, ((y, z), w) in enumerate(zip(T, tw)) if i] + [(T[5][0], T[5][1] - .55 * tl, tw[5], tw[5], "tail5"), (T[5][0], T[5][1] - .84 * tl, .05, .05, "tail5")], c=.05)
    # coat: black that has rusted in the sun; the ghost of a tabby's bars in it
    k.tint("light", .55, ["torso", "neck", "head", "fore_*", "hind_*"], spots={"scale": .55, "min": .60, "seed": 21, "stretch": [1, 1, .6]})
    k.tint("rust", .55, ["torso", "neck", "hind_*", "tail"], spots={"scale": .8, "min": .62, "seed": 8, "stretch": [1.2, 1.2, .8]})
    k.tint("deep", .6, ["torso", "neck", "head", "tail"], n=[0, 1, 0], nmin=.6, ax=[0, .42], soft=.25)
    k.tint("stripe", .85, ["torso", "hind_*", "fore_*"], spots={"scale": .62, "min": .56, "seed": 4, "stretch": [2.2, 2.6, .42]}, y=[1.6 * lg, 99], soft=.4)
    k.tint("stripe", .85, ["tail"], spots={"scale": .5, "min": .52, "seed": 3, "stretch": [3, 3, .6]})
    k.tint("stripe", .8, ["head"], space="part", y=[.40 * h, 9], ax=[.16 * h, .30 * h], z=[-.5 * h, .5 * h])
    k.tint("bib", .95, ["neck", "torso"], ball={"at": [0, Y(4.15), Z(2.25)], "r": [.52, .62, .62]}, soft=.3)
    k.tint("bib", .95, ["chin"])
    k.tint("gullet", .95, ["chin"], n=[0, 1, 0], nmin=.6)
    k.tint("bib", .9, ["head"], space="part", y=[-9, -.13 * h], z=[.62 * h, 9], soft=.06)
    k.tint("sock", 1, ["fore_*"], y=[-1, .75 * lg], soft=.12)
    k.tint("sock", 1, ["hind_*"], y=[-1, 1.05 * lg], soft=.12)
    k.tint("inner", .8, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .2 * h])
    tabby = {"coat": "#6d675e", "deep": "#494540", "light": "#878076", "rust": "#766a5a", "stripe": "#2c2927", "sock": "#7b746a", "bib": "#a59c8d", "skin": "#7c4f48", "inner": "#a27c70", "eye": "#8f9a4a"}
    white = {"sock": "#d3cabb", "bib": "#d6cdbf", "skin": "#8d5f58", "inner": "#8d6a62", "coat": "#2b2725", "light": "#3b3633", "eye": "#b58f35"}
    if young:
        tabby["eye"] = white["eye"] = "#7d93a0"
    k.coats = {"black": {}, "tabby": {"colors": tabby}, "whitefoot": {"colors": white}}
    k.look = {"rim": .34, "eye_shine": 1.0}
    k.life["tail"] = TAIL
    motion(k, young, lg, ln, hs, F, H)
    return k


BACK = {"feel_l": [0, 62, 0], "feel_r": [0, -62, 0]}                       # the whiskers laid along the cheeks: one that lies does not lie on them
FLAT = {"ear_l": [-58, -26, -26], "ear_r": [-58, 26, 26]}


def tail(*rx, ry=None):
    return {b: [a, (ry[i] if ry else 0), 0] for i, (b, a) in enumerate(zip(TAIL, rx))}


def sided(k, name, yaw):
    """Turns a clip's standing body by `yaw` against the way it faces, feet and all: they are hung from the body (attach) at the
    very points of the ground they would stand on, soles level."""
    import pymodel as pm
    np = pm.np
    c = k.clips[name]
    want = c.pop("feet", {})
    held, c["osc"] = c["osc"], []
    c["pose"]["body"] = [c["pose"]["body"][0], yaw, *c["pose"]["body"][2:]]
    c["attach"] = 1
    mo = pm.Motion(k.spec())
    X = mo.pose(name, 0) / mo.size
    a = math.radians(yaw)
    turn = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    feet = {}
    for q in mo.legs:
        W = turn @ (q["rest"] + np.array(want.get(q["name"], [0, 0, 0])[:3], float))
        R, o = X[q["p"]][:, :3].astype(float), X[q["p"]][:, 3] * 16
        v = R.T @ (W - o) - (q["hip"] + sum(q["segs"]) + q["sole"])
        up = R.T @ np.array([0, 1.0, 0])
        feet[q["name"]] = [round(float(x), 2) for x in v] + [round(math.degrees(math.atan2(up[2], up[1])), 1)]
    c["osc"] = held
    c["keys"] = [{"t": 0, "feet": feet}, {"t": 1, "feet": dict(feet)}]


def motion(k, young, lg, ln, hs, F, H):
    s = k.size or 1.0
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - .42 * hs, k.at["head"][2] + .95 * hs)
    quiet = tail(-34, -16, 8, 26, 34, 30) if not young else tail(40, 14, 6, 0, -8, -10)
    k.loop("stand", {"neck1": [4, 0, 0], "head": [-2, 0, 0], **quiet}, [osc("chest", "rx", .6), osc("neck2", "ry", 9, .1), osc("head", "ry", 13, .2), osc("ear_l", "ry", 16, .3, 3), osc("tail3", "ry", 9, .1), osc("tail4", "ry", 13, .2), osc("tail5", "ry", 18, .3)], 4.8)
    # the walk: every foot on one line, the hind foot into the print the fore foot has just left
    lag, duty = .27, .60
    S = (F[-1][2] - H[-1][2]) / (1 - lag)
    line = {"fore_l": [NEAR - F[-1][0], 0, 0], "fore_r": [F[-1][0] - NEAR, 0, 0], "hind_l": [NEAR - H[-1][0], 0, 0], "hind_r": [H[-1][0] - NEAR, 0, 0]}
    go = tail(-30, -20, 4, 24, 34, 32) if not young else tail(52, 16, 4, -6, -14, -16)
    k.gait("walk", S / 16, .58 if not young else .44, duty, .62 * lg, {"hind_r": 0.0, "fore_r": lag, "hind_l": .5, "fore_l": .5 + lag},
           {"body": [0, 0, 0, 0, -.16 * lg, 0], "neck1": [16, 0, 0], "neck2": [8, 0, 0], "head": [-22, 0, 0], **go},
           [osc("body", "y", .05, .3, 2), osc("body", "x", .10, .80), osc("chest", "rz", 5, .77), osc("hind", "rz", -5, .45), osc("hind", "ry", 7, .05), osc("chest", "ry", -6, .05), osc("neck1", "ry", 4, .1), osc("neck1", "rz", -5, .77), osc("neck1", "rx", 1.6, .55, 2), osc("head", "rx", -1.6, .55, 2),
            osc("fore_l0", "y", .22, .98), osc("fore_r0", "y", .22, .48), osc("tail1", "ry", 5, .2), osc("tail2", "ry", 7, .3), osc("tail3", "ry", 9, .4), osc("tail4", "ry", 10, .5)], tuck=46, feet=line)
    k.gait("run", 1.18 * lg, .36 if not young else .29, .20, 1.2 * lg, {"hind_l": 0.0, "hind_r": .08, "fore_l": .42, "fore_r": .52}, {"body": [0, 0, 0, 0, -.3 * lg, 0], "neck1": [22, 0, 0], "neck2": [8, 0, 0], "head": [-28, 0, 0], **tail(16, 6, 2, 0, 0, 0), **{b: [v * .5 for v in q] for b, q in FLAT.items()}},
           [osc("body", "y", .5 * lg, .80), osc("body", "rx", 7, .46), osc("loin", "rx", -14, .86), osc("hind", "rx", -18, .86), osc("rib", "rx", 11, .82), osc("chest", "rx", 12, .80), osc("neck1", "rx", -16, .82), osc("head", "rx", -5, .7), osc("tail0", "rx", 16, .1), osc("tail1", "rx", 8, .2), osc("tail3", "rx", 10, .35)], tuck=70)
    # it feeds crouched, the tail laid out behind it
    crouch = {"body": [9, 0, 0, 0, -2.0 * lg, 0], "loin": [-6, 0, 0], "hind": [-8, 0, 0], "chest": [5, 0, 0], "neck1": [30, 0, 0], "neck2": [10, 0, 0], "head": [-6, 0, 0], **tail(-20, 6, 8, 4, 2, 0, ry=(0, -12, -18, -20, -20, -16))}
    low = {"fore_l": [-.05, 0, .42 * ln], "fore_r": [.05, 0, .20 * ln], "hind_l": [.2, 0, .5 * lg], "hind_r": [-.2, 0, .62 * lg]}
    k.loop("graze", dict(crouch), [osc("head", "rx", 5, 0, 4), osc("head", "rz", 12, .1), osc("neck2", "ry", 6, .1), osc("jaw", "rx", 7, 0, 8), osc("ear_l", "ry", 14, .2, 2), osc("tail5", "ry", 14, .2)], 3.0, feet=low)
    bring(k, "graze", "head", muzzle, .30, {"neck1": 12, "neck2": 6, "chest": 5, "head": -5}, least=-3, most=6)
    k.clips["graze"]["pose"]["jaw"] = [8, 0, 0]
    k.loop("drink", dict(crouch), [osc("jaw", "rx", 5, 0, 8), osc("head", "rx", 1.6, 0, 8), osc("ear_l", "ry", 14, 0, 2), osc("ear_r", "ry", -14, .3, 2), osc("tail5", "ry", 12)], 2.4, feet=low)
    bring(k, "drink", "head", muzzle, .06, {"neck1": 12, "neck2": 6, "chest": 5, "head": -5}, least=-3, most=6)
    # it has seen you: stopped in the middle of a step
    k.loop("alert", {"body": [-3, 0, 0, 0, .05, 0], "neck1": [-10, 0, 0], "neck2": [-6, 0, 0], "head": [16, 0, 0], "ear_l": [8, 10, 6], "ear_r": [8, -10, -6], **(tail(-24, -8, 10, 24, 28, 20) if not young else tail(62, 10, 4, 0, 0, 0))}, [osc("chest", "rx", .4, 0, 2), osc("head", "ry", 2.5), osc("tail4", "ry", 12, 0, 2), osc("tail5", "ry", 26, .1, 2)], 3.0, feet={"fore_l": [-.1, 1.15 * lg, .35 * lg]}, keys=[{"t": t, "feet": {"fore_l": [0, 0, 0, 46]}} for t in (0, 1)])
    # sitting, the tail laid round to its toes
    up = about(k, hip, -54, (-3.02 if not young else -2.86) * lg, .30 * ln)
    wrap = dict(zip(TAIL, ([58, -8, 0], [2, -86, 0], [2, -50, 0], [2, -28, 0], [2, -24, 0], [2, -46, 0])))
    seat = {"body": up, "hind": [-8, 0, 0], "loin": [-4, 0, 0], "rib": [6, 0, 0], "chest": [10, 0, 0], "neck1": [6, 0, 0], "neck2": [8, 0, 0], "head": [32, 0, 0], **wrap}
    under = {"fore_l": [NEAR - F[-1][0], 0, -.95 * ln], "fore_r": [F[-1][0] - NEAR, 0, -1.0 * ln], "hind_l": [.16, 0, 1.30 * lg], "hind_r": [-.16, 0, 1.30 * lg]}
    k.loop("sit", seat, [osc("chest", "rx", .7, 0, 2), osc("head", "ry", 20), osc("neck2", "ry", 9, .05), osc("ear_l", "ry", 15, .1, 3), osc("ear_r", "ry", -15, .5, 2), osc("tail5", "ry", 9, 0, 3)], 5.0, feet=under)
    # the stare: the head sunk between the shoulders and level, and nothing moves but the end of the tail
    k.loop("stare", dict(seat, neck1=[22, 0, 0], neck2=[14, 0, 0], head=[8, 0, 0], ear_l=[10, 14, 4], ear_r=[10, -14, -4]), [osc("chest", "rx", .35, 0, 2), osc("tail5", "ry", 15, 0, 2)], 4.0, feet=under)
    # the wash: a fore paw licked, then drawn over the ear, twice
    lick = dict(seat, neck1=[30, 6, 0], neck2=[22, 6, 0], head=[34, 6, 6], jaw=[9, 0, 0])
    rub = dict(seat, neck1=[40, 12, 6], neck2=[28, 12, 8], head=[30, 14, 24], ear_l=[-34, -10, 0])
    down = dict(rub, neck1=[34, 12, 4], head=[44, 10, 16])

    def paw(pose, x, y, z, pitch):                                    # the paw brought to a point of the head as it is held then
        w = where(k, pose, "head", [k.at["head"][i] + v * hs for i, v in enumerate((x, y, z))])
        return dict(under, fore_l=[round(w[i] - F[-1][i if i else 0], 2) if i != 1 else round(w[1], 2) for i in range(3)] + [pitch])
    ks = [(0, lick, (.10, -.62, 1.02, 70)), (.10, dict(lick, head=[27, 6, 6]), (.10, -.42, 1.08, 78)), (.20, lick, (.10, -.62, 1.02, 70)), (.30, dict(lick, head=[27, 6, 6]), (.10, -.42, 1.08, 78)), (.42, rub, (.62, .42, .22, 100)), (.54, down, (.50, -.10, .95, 90)),
          (.68, rub, (.62, .42, .22, 100)), (.82, down, (.50, -.10, .95, 90)), (1, lick, (.10, -.62, 1.02, 70))]
    k.clips["wash"] = {"cycle_s": 4.2, "keys": [{"t": t, "pose": p, "feet": paw(p, *w)} for t, p, w in ks]}
    k.loop("sleep", {**BACK, "fore_l0": [0, 0, 0, 0, .8 * lg, -.4], "fore_r0": [0, 0, 0, 0, .8 * lg, -.4], "body": [0, 0, 5, 0, -2.6 * lg, 0], "rib": [0, 26, 0], "chest": [4, 32, 0], "neck1": [32, 34, 0], "neck2": [18, 28, 0], "head": [-22, 24, 14], "loin": [0, -20, 0], "hind": [0, -34, 0], **tail(-10, 2, 2, 2, 2, 2, ry=(-34, -36, -32, -28, -26, -24)), "ear_l": [-12, 0, 0], "ear_r": [-12, 0, 0]},
           [osc("rib", "rx", 1.2), osc("chest", "rx", 1.0, .05), osc("ear_l", "ry", 9, .2, 2), osc("tail5", "ry", 5, .3)], 5.0, feet={"fore_l": [-.2, 3.0 * lg, .7 * lg, 0], "fore_r": [.15, 3.0 * lg, 1.0 * lg, 0], "hind_l": [.9, 3.0 * lg, 1.5 * lg, 0], "hind_r": [1.4, 3.0 * lg, 1.7 * lg, 0]}, attach=1)
    k.lies.append("sleep")
    # at bay: side on to you and up on its toes, the back a hoop, the tail straight up and stiff, the face turned round at you
    k.loop("threat", {**FLAT, "body": [2, 0, 0, 0, .55 * lg, 0], "loin": [-28, 0, 0], "hind": [-26, 0, 0], "rib": [28, 0, 0], "chest": [26, 0, 0], "neck1": [-52, 0, 0], "neck2": [-2, -38, 0], "head": [6, -34, 0], "jaw": [32, 0, 0], **tail(82, 34, 0, -12, -10, 8)},
           [osc("neck1", "rx", 4, .1), osc("jaw", "rx", 8, 0, 2), osc("tail1", "ry", 5, 0, 2), osc("tail3", "ry", 7, .2, 2), osc("tail5", "ry", 12, .3, 2)], 1.5, feet={"fore_l": [-.1, 0, -.95 * ln], "fore_r": [.1, 0, -.65 * ln], "hind_l": [-.1, 0, 1.15 * ln], "hind_r": [.1, 0, .85 * ln]})
    sided(k, "threat", 72)
    if young:
        # at play: rump up, a pounce at nothing, and a hop off sideways with its back up
        bow = {"body": [15, 0, 0, 0, -.8 * lg, -.2], "hind": [6, 0, 0], "neck1": [-14, 0, 0], "head": [-4, 0, 0], **tail(56, 10, 4, 0, 0, 0)}
        ft = {"fore_l": [.1, 0, .75 * ln], "fore_r": [-.1, 0, .55 * ln]}
        k.clips["play"] = {"cycle_s": 1.9, "keys": [{"t": 0, "pose": bow, "feet": ft}, {"t": .16, "pose": dict(bow, hind=[6, 12, 0]), "feet": ft}, {"t": .28, "pose": dict(bow, hind=[6, -12, 0]), "feet": ft},
                           {"t": .42, "pose": {"body": about(k, hip, -24, 0, 0), "neck1": [8, 0, 0], "head": [20, 0, 0], **tail(40, 10, 0, 0, 0, 0)}, "feet": {"fore_l": [-.1, 2.3 * lg, 1.1 * lg, 20], "fore_r": [.1, 1.8 * lg, .6 * lg, 30]}},
                           {"t": .54, "pose": {"body": [9, 0, 0, 0, -.6 * lg, .3], "neck1": [20, 0, 0], "head": [-4, 0, 0], **tail(50, 10, 0, 0, 0, 0)}, "feet": {"fore_l": [-.1, 0, 1.1 * ln], "fore_r": [.1, 0, .9 * ln]}},
                           {"t": .70, "pose": {"body": [0, 14, 0, .5, 1.0, 0], "loin": [-14, 0, 0], "hind": [-14, 0, 0], "chest": [14, 0, 0], **tail(66, 14, 0, 0, 0, 0)}, "feet": {n: [.3, 1.2 * lg, 0, 20] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}},
                           {"t": .82, "pose": {"body": [0, 8, 0, .25, -.45, 0], **tail(60, 10, 0, 0, 0, 0)}}, {"t": 1, "pose": bow, "feet": ft}]}
    dead = {**BACK, "body": [0, 6, 82, 0, -2.6, 0], "rib": [4, -3, 0], "chest": [6, -4, 0], "neck1": [6, -6, 0], "neck2": [4, -4, 0], "head": [-14, 10, 2], "jaw": [10, 0, 0], "loin": [-4, 0, 0], **tail(-10, -6, 8, 22, 30, 26, ry=(12, 4, -4, -6, -4, 0))}
    topple(k, dead, {"fore_l": [-.1, 1.5 * lg, .9 * lg, 50], "fore_r": [.1, 1.2 * lg, .2 * lg, 60], "hind_l": [-.1, 1.3 * lg, .7 * lg, 20], "hind_r": [.1, 1.0 * lg, -.3 * lg, 30]}, 1.1,
           kneel={"body": [5, 0, 12, 0, -1.0 * lg, 0], "neck1": [18, 0, 0], "head": [10, 0, 0], **tail(-24, -10, 6, 10, 10, 6)}, sink=-.9)
    pad = {"fore": ["..#.#..", ".#...#.", ".#...#.", "..###..", ".#####.", ".##.##.", "......."], "hind": ["..#.#..", ".#...#.", ".#...#.", "..###..", "..###..", ".#####.", "......."]}
    k.track = {"prints": pad, "cell_m": .0055 if not young else .0035, "stride_m": round(S / 16 * s, 2), "gauge_m": round(2 * NEAR / 16 * s, 3), "order": "one line of single prints: the hind foot is set exactly in the print of the fore",
               "doc": "Round, no bigger than a coin purse, no claws to them, and half as many as a cat has feet; they go straight to a door, and sit down there."}


SPECIES = {"black_cat": black_cat, "black_cat_young": lambda: black_cat(True)}
