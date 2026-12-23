"""The coyote: a narrow, high-legged, sharp-faced dog of the red rock, its ears too big for it, its head carried low. It goes at a
trot that leaves one line of single prints. It sings: three yips and a long one. It stands its ground hooped up, with its
mouth wide open. Not our wolf (heavy, high in the shoulder, ruffed) nor our fox (low, all brush)."""
import math

from make_wild import Beast, about, bring, osc, topple

TAIL = ["tail%d" % i for i in range(4)]
NEAR = .16                                                            # half the width of its trail, voxels


def mouth(k, z, lip, low, wide, skin="coat"):
    """What joins the jaws of an open mouth: a cheek on either side from the lip (head) to the edge of the lower jaw, and behind
    it a dark gullet across. In the head's frame: z = (hinge, corner of the mouth), lip and low = heights, wide = half widths
    (above, below)."""
    m, h = (z[0] + z[1]) / 2, (z[1] - z[0]) / 2
    k.mats["gullet"] = {"kind": "matte", "color": "gullet"}
    k.colors.setdefault("gullet", "#35130f")
    d = .10 * (lip - low)
    k.tube("jowl_l", skin, None, [[wide[0], lip + d, m, .05 * wide[0] + .012, h], [wide[1], low - d, m, .05 * wide[1] + .012, h * .96]], bones=["head", "jaw"], on="head", up=[0, 0, 1])
    k.tube("gullet", "gullet", None, [[0, lip + d, z[0] + h * .7, wide[0] * .97, h * .22], [0, low - d, z[0] + h * .7, wide[1] * .97, h * .22]], bones=["head", "jaw"], on="head", up=[0, 0, 1])


def coyote(young=False):
    k = Beast("coyote_young", "A coyote pup: all ears and feet, a blunt face, a tail like a carrot.", .3, .56) if young else \
        Beast("coyote", "A coyote: narrow and long-legged, big-eared, a thin muzzle, a grizzled saddle, its black-tipped brush carried low.", .3)
    lg, ln, hs, f, mz = (.76, .78, 1.24, 1.10, .62) if young else (1, 1, 1, 1, 1)
    Y = lambda y: y - 8.6 * (1 - lg)                                  # noqa: E731
    Z = lambda z: z * ln                                              # noqa: E731
    k.colors.update({"coat": "#8a7a64", "deep": "#51473c", "light": "#ab9a80", "pale": "#d3c7af", "rufous": "#8d6243", "black": "#2a2420", "skin": "#1d1917", "inner": "#b69d86", "eye": "#b98f3a", "eye_lit": "#14100b", "claw": "#2c2520", "maw": "#7d3a36", "tooth": "#ddd4bf"})
    if young:
        k.colors.update({"coat": "#86705a", "deep": "#594839", "light": "#9d8870", "rufous": "#8a6148", "eye": "#7f8a88"})
    k.mats.update({"ear": {"kind": "coat", "color": "rufous"}, "paw": {"kind": "coat", "color": "light"}, "brush": {"kind": "hair", "color": "coat"}, "fur": {"kind": "hair", "color": "light"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.finish["brush"] = k.finish["fur"] = {"grain": .18, "streak": 6, "top": .07, "under": .18, "edge": .05}
    N0, N1, HD = (Y(9.15), Z(4.1)), (Y(9.15) + .85, Z(4.1) + 1.15), (Y(9.15) + 1.55, Z(4.1) + 2.25)
    if young:
        N1, HD = (Y(9.15) + .85, Z(4.1) + .75), (Y(9.15) + 1.65, Z(4.1) + 1.35)
    T = [(Y(9.0), Z(-5.35)), (Y(9.0) - .95, Z(-5.35) - .95), (Y(9.0) - 2.25, Z(-5.35) - 1.65), (Y(9.0) - 3.75, Z(-5.35) - 2.05)]
    if young:
        T = [(Y(9.0) + (y - Y(9.0)) * .62, Z(-5.35) + (z - Z(-5.35)) * .62) for y, z in T]
    k.frame4([(Y(8.95), Z(-3.6)), (Y(9.0), Z(-1.8)), (Y(8.9), 0), (Y(8.7), Z(1.6)), (Y(8.6), Z(3.1))], [N0, N1], HD, (-.42 * hs, .35 * hs), (.50 * hs, .66 * hs, -.30 * hs), T)
    k.path("torso", "coat", [(Y(9.0), Z(-5.6), .50 * f, .60 * f, "hind"), (Y(8.92), Z(-4.95), .88 * f, 1.10 * f, "hind"), (Y(8.85), Z(-3.6), 1.02 * f, 1.36 * f, "hind"), (Y(9.0), Z(-1.8), .82 * f, 1.02 * f, "loin"), (Y(8.75), Z(.1), .92 * f, 1.32 * f, "body"),
                             (Y(8.45), Z(1.9), .98 * f, 1.68 * f, "rib"), (Y(8.5), Z(3.2), .90 * f, 1.70 * f, "chest"), (Y(8.85), Z(4.2), .70 * f, 1.20 * f, "chest")], c=.42)
    k.path("neck", "coat", [(Y(8.8), Z(3.5), .80 * f, 1.35 * f, "chest"), (N0[0] + .05, N0[1] + .35, .92 * f, 1.22 * f, "neck1"), (N1[0], N1[1], .84 * f, 1.02 * f, "neck2"), (HD[0] - .1, HD[1] - .25, .80 * hs, .80 * hs, "head")], c=.34, caps=[False, False])
    h = hs
    M = lambda s: (.85 + (s - .85) * mz) * h if s > .85 else s * h     # noqa: E731  (the pup's blunt muzzle)
    k.on("head", "coat", "head", None, [(-.95 * h, -.02 * h, .55 * h, .52 * h), (-.45 * h, .08 * h, .88 * h, .80 * h), (.25 * h, .08 * h, .92 * h, .78 * h), (.85 * h, -.02 * h, .64 * h, .56 * h), (M(1.20), -.20 * h, .43 * h, .38 * h), (M(2.05), -.30 * h, .33 * h, .28 * h), (M(2.75), -.35 * h, .26 * h, .21 * h), (M(2.90), -.35 * h, .16 * h, .13 * h)],
         at=[0, *HD], c=.27 * h, dir=-12)
    k.on("chin", "coat", "jaw", "head", [(-.05 * h, -.50 * h, .50 * h, .30 * h), (.60 * h, -.60 * h, .42 * h, .21 * h), (M(1.4), -.67 * h, .28 * h, .18 * h), (M(2.60), -.64 * h, .19 * h, .125 * h)])
    k.on("mouth", "maw", "head", "head", [(.7 * h, -.46 * h, .30 * h, .06 * h), (M(2.6), -.53 * h, .19 * h, .05 * h)])
    mouth(k, (.25 * h, M(1.6)), -.38 * h, -.58 * h, (.40 * h, .38 * h))
    if not young:
        for x, z, y0, n, b in ((.19, 2.45, -.48, .26, "head"), (.14, 2.36, -.55, -.22, "jaw")):
            k.tube("fang%s_l" % b, "tooth", b, [[x, y0, z, .055, .06], [x, y0 - n, z - .02, .015, .015]], on="head")
    k.on("nose", "skin", "head", "head", [(M(2.70), -.20 * h, .17 * h, .13 * h), (M(2.98), -.25 * h, .13 * h, .09 * h)])
    # the ears: as long as its face is deep, wide at the root, and set apart
    e = [r * h for r in (.50, .66, -.30)]
    k.on("ear_l", "ear", "ear_l", "head", [(-.18 * h, 0, .46 * h, .17 * h), (.45 * h, .03, .50 * h, .15 * h), (1.20 * h, .03, .34 * h, .11 * h), (1.86 * h, 0, .06 * h, .05 * h)], at=e, dir=97, rot=[0, 0, -21])
    k.eye([.66 * h, .20 * h, .72 * h], .14 * h, .085 * h, .10 * h, glint=-9)
    k.paint.pop()
    k.on("pupil_l", "skin", "eye_l", "head", [(-.02 * h, 0, .02, .06 * h), (.08 * h, 0, .02, .06 * h)], at=[.755 * h, .20 * h, .72 * h])
    # the ruff of its cheeks: a point of longer hair behind the jaw
    k.tube("cheek_l", "fur", "head", [[.74 * h, .10 * h, -.05 * h, .12 * h, .34 * h], [.86 * h, -.40 * h, -.22 * h, .14 * h, .34 * h], [.76 * h, -.92 * h, -.42 * h, .04 * h, .08 * h]], on="head", up=[0, 0, 1])
    F = [(.70, 8.5 * lg, Z(3.45)), (.78, 5.65 * lg, Z(3.45) - .85 * lg), (.68, 2.15 * lg, Z(3.45) - .10 * lg), (.68, .52 * lg, Z(3.45) - .22 * lg), (.68, 0, Z(3.45) + .02)]
    k.limb("fore_l", "chest", F, [20, -60, 58], [(0, -.32, .46 * f, .92 * f), (0, .35, .56 * f, 1.08 * f), (0, 1.0, .42 * f, .62 * f), (1, .5, .33 * f, .42 * f), (1, 1.0, .30 * f, .36 * f), (2, .5, .27 * f, .31 * f), (3, .2, .29 * f, .30 * f)], c=.13, glide=.42)
    H = [(.74, 9.0 * lg, Z(-4.05)), (.92, 5.85 * lg, Z(-4.05) + 1.45 * lg), (.78, 3.10 * lg, Z(-4.05) - 1.05 * lg), (.78, .52 * lg, Z(-4.05) - .28 * lg), (.78, 0, Z(-4.05) - .02)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.22, .52 * f, 1.10 * f), (0, .30, .70 * f, 1.42 * f, -.2), (0, .95, .54 * f, .86 * f, -.05), (1, .5, .37 * f, .56 * f), (1, .97, .27 * f, .46 * f), (2, .5, .27 * f, .33 * f), (3, .2, .28 * f, .30 * f)], c=.14, glide=.3)
    pf = 1.18 if young else 1
    k.paw("fore_l", .44 * pf, .36 * pf, 1.36 * pf, 2, spread=.46, heel=.42, claw=.14)
    k.paw("hind_l", .40 * pf, .34 * pf, 1.28 * pf, 2, spread=.46, heel=.42, claw=.12)
    a = .74 if young else 1
    k.path("tail", "brush", [(T[0][0] + .05, T[0][1] + .45, .34 * a, .38 * a, "tail0"), (T[0][0] * .5 + T[1][0] * .5, T[0][1] * .5 + T[1][1] * .5, .46 * a, .48 * a, "tail0"), (T[1][0] * .4 + T[2][0] * .6, T[1][1] * .4 + T[2][1] * .6, .70 * a, .74 * a, "tail1"), (T[2][0] * .3 + T[3][0] * .7, T[2][1] * .3 + T[3][1] * .7, .76 * a, .80 * a, "tail2"),
                             (T[3][0] - 1.0 * a, T[3][1] - .22, .52 * a, .54 * a, "tail3"), (T[3][0] - 2.1 * a, T[3][1] - .35, .08, .08, "tail3")], c=.24)
    # coat: grizzled buff, a dark saddle of black-tipped hair, foxy legs and ears, pale beneath
    k.tint("light", .55, ["torso", "neck", "fore_*", "hind_*", "tail"], spots={"scale": .9, "min": .58, "seed": 23, "stretch": [1, 1, .55]})
    k.tint("rufous", .75, ["fore_*", "hind_*"], y=[-1, 6.4 * lg], soft=2.2)
    k.tint("rufous", .45, ["neck", "torso"], spots={"scale": 1.1, "min": .60, "seed": 31})
    k.tint("deep", .75, ["torso", "neck"], n=[0, 1, 0], nmin=.35, ax=[0, .95], soft=.5)
    k.tint("black", .62, ["torso", "neck"], n=[0, 1, 0], nmin=.1, spots={"scale": .55, "min": .54, "seed": 12, "stretch": [1, 1, .4]}, z=[Z(-4.6), Z(5.0)])
    k.tint("pale", .9, ["torso"], n=[0, -1, 0], nmin=.3, soft=.5)
    k.tint("pale", .85, ["neck"], ball={"at": [0, Y(8.3), Z(5.0)], "r": [.9, 1.1, 1.8]}, soft=.5)
    k.tint("pale", .6, ["fore_*", "hind_*"], n=[-1, 0, 0], nmin=.5, y=[2.6 * lg, 99])
    k.tint("light", .6, ["fore_*", "hind_*"], y=[-1, 1.7 * lg], soft=.8)
    k.tint("rufous", .8, ["head"], space="part", y=[-.22 * h, 9], z=[.70 * h, 9], soft=.25)
    k.tint("deep", .5, ["head"], space="part", y=[.35 * h, 9], z=[-1 * h, .6 * h], soft=.2, spots={"scale": .5, "min": .45, "seed": 5})
    k.tint("pale", .95, ["head"], space="part", y=[-9, -.36 * h], z=[.55 * h, 9], soft=.08)
    k.tint("light", .7, ["chin"])
    k.tint("pale", .95, ["chin"], n=[0, -1, 0], nmin=.4)
    k.tint("gullet", .95, ["chin"], n=[0, 1, 0], nmin=.6)
    k.tint("rufous", .5, ["jowl_*"])
    k.tint("pale", .55, ["cheek_*"], space="part", y=[-9, -.3 * h], soft=.3)
    k.tint("inner", .95, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .34 * h])
    k.tint("black", .7, ["ear_*"], space="part", n=[0, 1, 0], nmin=.3, z=[1.15 * h, 9], soft=.3)
    k.tint("black", .92, ["tail"], y=[-99, T[3][0] - .75 * a], soft=.5)
    k.tint("deep", .6, ["tail"], n=[0, .4, -1], nmin=.3, spots={"scale": .6, "min": .45, "seed": 7})
    k.coats = {"wild": {}} if young else {"wild": {}, "red": {"colors": {"coat": "#94775a", "deep": "#5d4536", "light": "#b3967a", "rufous": "#985f3c"}}}
    k.life["tail"], k.life["ears_flat"] = TAIL, [-52, 0, -20]
    k.look = {"rim": .28, "eye_shine": .9}
    motion(k, young, lg, ln, hs, F, H)
    return k


FLAT = {"ear_l": [-60, -20, -26], "ear_r": [-60, 20, 26]}


def tail(*rx, ry=None):
    return {b: [a, (ry[i] if ry else 0), 0] for i, (b, a) in enumerate(zip(TAIL, rx))}


def curl(k, name, heads):
    """The tail of a held clip laid level: each joint's length of it points along the ground at its heading (degrees, 180
    straight back from the way it faces, 90 to its left)."""
    import falls
    import pymodel as pm
    np = pm.np
    c = k.clips[name]
    held, c["osc"] = c["osc"], []
    mo = pm.Motion(k.spec())
    c["osc"] = held
    P = mo.pose(name, 0)[mo.ix["hind"]][:, :3].astype(float) / mo.size
    at = [mo.bones[mo.ix[b]][2] for b in TAIL]
    for i, b in enumerate(TAIL):
        d = at[i + 1] - at[i] if i + 1 < len(at) else np.array([0, -1.0, -.3])
        up = math.degrees(math.atan2(-d[1], -d[2]))                    # how far it hangs below level as it stands
        W = falls.rot((0, heads[i] - 180, 0)) @ falls.rot((up, 0, 0))
        c["pose"][b] = [round(float(v), 1) for v in falls.eul(P.T @ W, (0, 0, 0))]
        P = W


def motion(k, young, lg, ln, hs, F, H):
    s = k.size or 1.0
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - 1.25 * hs, k.at["head"][2] + (2.6 if not young else 2.0) * hs)
    idle = {"neck1": [4, 0, 0], "neck2": [2, 0, 0], "head": [2, 0, 0]}
    k.loop("stand", dict(idle), [osc("chest", "rx", .7), osc("neck1", "ry", 7, .1), osc("neck1", "rx", 1.6, .2), osc("head", "ry", 14, .2), osc("ear_l", "ry", 16, .3, 3), osc("ear_r", "ry", -12, .55, 2), osc("tail1", "ry", 5, 0, 2), osc("tail2", "ry", 6, .1, 2)], 4.2)
    line = {"fore_l": [NEAR - F[-1][0], 0, 0], "fore_r": [F[-1][0] - NEAR, 0, 0], "hind_l": [NEAR - H[-1][0], 0, 0], "hind_r": [H[-1][0] - NEAR, 0, 0]}
    half = {n: [v[0] * .6, 0, 0] for n, v in line.items()}
    span = F[-1][2] - H[-1][2]
    # head low, below the line of its back, and the whole beast slouching along behind its nose
    slink = {"neck1": [34, 0, 0], "neck2": [10, 0, 0], "head": [-30, 0, 0]}
    k.gait("walk", span / .70 / 16, .78 if not young else .54, .62, 1.25 * lg, {"hind_r": 0.0, "fore_r": .30, "hind_l": .5, "fore_l": .80}, dict(slink, body=[1, 0, 0, 0, -.35 * lg, 0]),
           [osc("body", "y", .10, .3, 2), osc("chest", "rz", 4, .80), osc("hind", "rz", -4, .45), osc("hind", "ry", 5, .05), osc("chest", "ry", -4, .05), osc("neck1", "ry", 4, .15), osc("neck1", "rx", 2.5, .55, 2), osc("head", "rx", -2, .6, 2), osc("tail1", "ry", 6, .2), osc("tail2", "ry", 7, .35)], tuck=44, feet=half)
    # the trot: legs crossed in pairs, all four on one line, each hind foot in the print of the fore; the back hardly stirs
    trot = span / .5 / 16
    k.gait("trot", trot, .44 if not young else .31, .40, 1.7 * lg, {"hind_r": 0.0, "fore_l": 0.0, "hind_l": .5, "fore_r": .5}, dict(slink, body=[0, 0, 0, 0, -.25 * lg, 0], tail0=[8, 0, 0], tail1=[6, 0, 0]),
           [osc("body", "y", .22 * lg, .45, 2), osc("hind", "ry", 4, .05), osc("chest", "ry", -4, .05), osc("chest", "rz", 2, .5), osc("neck1", "ry", 3, .1), osc("neck1", "rx", 1.6, .55, 2), osc("head", "rx", -1.6, .55, 2), osc("tail1", "rx", 4, .6, 2), osc("tail2", "rx", 5, .75, 2), osc("tail1", "ry", 4, .2)], tuck=62, feet=line)
    k.gait("run", 2.5 * lg, .43 if not young else .31, .17, 2.5 * lg, {"hind_l": 0.0, "hind_r": .09, "fore_l": .42, "fore_r": .53}, {"body": [0, 0, 0, 0, -.5 * lg, 0], "neck1": [18, 0, 0], "neck2": [4, 0, 0], "head": [-16, 0, 0], **tail(34, 12, 4, 0), **{b: [v * .7 for v in q] for b, q in FLAT.items()}},
           [osc("body", "y", 1.0 * lg, .80), osc("body", "rx", 5, .46), osc("loin", "rx", -12, .86), osc("hind", "rx", -15, .86), osc("rib", "rx", 9, .82), osc("chest", "rx", 9, .80), osc("neck1", "rx", -13, .82), osc("head", "rx", -4, .7), osc("tail0", "rx", 12, .1), osc("tail2", "rx", 9, .25)], tuck=74, feet=half)
    # it feeds with its weight back, ready to be gone, tearing and looking up
    reach = {"body": [15, 0, 0, 0, -2.9 * lg, -1.4 * lg], "chest": [8, 0, 0], "hind": [-8, 0, 0], "neck1": [42, 0, 0], "neck2": [6, 0, 0], "head": [-46, 0, 0], **tail(-14, 0, 0, 0)}
    low = {"fore_l": [.50, 0, .1 * ln], "fore_r": [-.50, 0, -1.1 * ln], "hind_l": [.1, 0, .2], "hind_r": [-.1, 0, .9 * ln]}
    k.loop("graze", dict(reach), [osc("head", "rx", 7, 0, 3), osc("neck1", "rx", 5, .02, 3), osc("head", "rz", 12, .1), osc("neck2", "ry", 8, .1), osc("jaw", "rx", 7, 0, 6), osc("body", "z", .15, 0, 3), osc("ear_l", "ry", 16, .2, 2), osc("ear_r", "ry", -16, .5, 2)], 2.6, feet=low)
    bring(k, "graze", "head", muzzle, .7, {"neck1": 12, "neck2": 6}, least=-3, most=5)
    k.clips["graze"]["pose"]["jaw"] = [8, 0, 0]
    k.loop("drink", dict(reach), [osc("jaw", "rx", 6, 0, 6), osc("head", "rx", 2, 0, 6), osc("ear_l", "ry", 14, 0, 2), osc("ear_r", "ry", -14, .3, 2)], 2.2, feet=low)
    bring(k, "drink", "head", muzzle, .12, {"neck1": 12, "neck2": 6}, least=-3, most=5)
    # it has seen you: drawn up tall and thin, ears like two leaves, the weight already on its hind feet
    k.loop("alert", {"body": [-3, 0, 0, 0, .1, -.3], "neck1": [-26, 0, 0], "neck2": [-12, 0, 0], "head": [38, 0, 0], "ear_l": [6, 12, 6], "ear_r": [6, -12, -6], **tail(-6, 0, 0, 0)}, [osc("chest", "rx", .5, 0, 2), osc("head", "ry", 3), osc("head", "rz", 4, .3), osc("ear_l", "ry", 7, .2, 3)], 3.2, feet={"fore_l": [0, 0, .5 * ln], "hind_r": [0, 0, -.7 * ln]})
    up = about(k, hip, -40, -4.35 * lg, .4)
    seat = {"body": up, "hind": [-10, 0, 0], "loin": [-6, 0, 0], "rib": [4, 0, 0], "chest": [6, 0, 0], "neck1": [6, 0, 0], "neck2": [4, 0, 0], "head": [30, 0, 0], **tail(66, 14, 8, 4, ry=(0, -14, -14, -10))}
    under = {"fore_l": [-.25, 0, -1.7 * ln], "fore_r": [.25, 0, -1.8 * ln], "hind_l": [.45, 0, 2.5 * lg], "hind_r": [-.45, 0, 2.5 * lg]}
    k.loop("sit", seat, [osc("chest", "rx", .8, 0, 2), osc("head", "ry", 18), osc("neck2", "ry", 8, .05), osc("ear_l", "ry", 14, .1, 3), osc("ear_r", "ry", -14, .5, 2), osc("tail3", "ry", 8, 0, 2)], 4.4, feet=under)
    # the song: it gathers, throws up its nose for three yips, and lets the long one go until there is no breath left in it
    ft = {"fore_l": [-.2, 0, -.5 * ln], "fore_r": [.2, 0, -.3 * ln], "hind_l": [0, 0, .7 * ln], "hind_r": [0, 0, .3 * ln]}

    def sing(open_, back, sink=.0):
        return {"body": [-7 - back * .12, 0, 0, 0, (-.5 - sink) * lg, -.3 * lg], "hind": [-4, 0, 0], "chest": [-6, 0, 0], "neck1": [-24 - back * .3, 0, 0], "neck2": [-16 - back * .3, 0, 0], "head": [2 - back * .4, 0, 0], "jaw": [open_, 0, 0], "ear_l": [-34, -8, -14], "ear_r": [-34, 8, 14], **tail(-16, -4, 0, 0)}
    k.once("howl", [(0, idle), (.08, {"body": [4, 0, 0, 0, -.7 * lg, 0], "neck1": [16, 0, 0], "head": [6, 0, 0]}, ft), (.16, sing(4, 6), ft), (.19, sing(20, 16), ft), (.23, sing(5, 8), ft), (.27, sing(21, 18), ft), (.31, sing(5, 8), ft), (.35, sing(22, 20), ft), (.39, sing(7, 12), ft),
                    (.46, sing(19, 30), ft), (.58, sing(16, 34, .1), ft), (.70, sing(18, 32), ft), (.82, sing(12, 26, .1), ft), (.89, sing(3, 8), ft), (1, idle)], 4.6 if not young else 3.2)
    k.loop("sleep", {"body": [0, 0, 5, 0, -5.8 * lg, 0], "fore_l0": [0, 0, 0, 0, 0, -.8 * lg], "fore_r0": [0, 0, 0, .45 * lg, 0, -1.5 * lg], "rib": [0, 32, 0], "chest": [4, 32, 0], "neck1": [20, 28, 0], "neck2": [12, 28, 0], "head": [-16, 24, 12], "loin": [0, -22, 0], "hind": [0, -30, 0], "ear_l": [-18, 0, 0], "ear_r": [-18, 0, 0]},
           [osc("rib", "rx", 1.1), osc("chest", "rx", .9, .05), osc("ear_l", "ry", 8, .2, 2)], 5.4, feet={"fore_l": [.8, 7.0 * lg, 3.6 * lg, 0], "fore_r": [1.2, 7.0 * lg, 4.2 * lg, 0], "hind_l": [1.4, 6.6 * lg, 3.6 * lg, 0], "hind_r": [2.4, 6.6 * lg, 3.8 * lg, 0]}, attach=1)
    curl(k, "sleep", (118, 66, 22, -8))
    k.lies.append("sleep")
    # stands its ground: the back hooped, the tail clamped under, the head low between stiff legs, and the whole mouth open at you
    k.loop("threat", {**FLAT, "body": [3, 0, 0, 0, .7 * lg, -.5], "loin": [-19, 0, 0], "hind": [-20, 0, 0], "rib": [18, 0, 0], "chest": [18, 0, 0], "neck1": [2, 0, 0], "neck2": [-6, 0, 0], "head": [-28, 0, 5], "jaw": [25, 0, 0], **tail(-34, -16, 14, 16)},
           [osc("body", "z", .35), osc("neck1", "rx", 4, .1), osc("neck1", "ry", 6, .3), osc("head", "rx", -4, .1), osc("jaw", "rx", 6, 0, 3), osc("body", "rz", 1.6, .2)], 1.6, feet={"fore_l": [.3, 0, -1.2 * ln], "fore_r": [-.3, 0, -.7 * ln], "hind_l": [.3, 0, 2.0 * ln], "hind_r": [-.3, 0, 1.5 * ln]})
    if young:
        bow = {"body": [17, 0, 0, 0, -2.0 * lg, -.5], "hind": [6, 0, 0], "neck1": [-16, 0, 0], "head": [-4, 0, 0], "jaw": [10, 0, 0], **tail(70, 10, 0, 0)}
        fb = {"fore_l": [.3, 0, 2.0 * ln], "fore_r": [-.3, 0, 1.6 * ln]}
        k.clips["play"] = {"cycle_s": 1.9, "keys": [{"t": 0, "pose": bow, "feet": fb}, {"t": .14, "pose": dict(bow, hind=[6, 12, 0], tail1=[10, 24, 0]), "feet": fb}, {"t": .26, "pose": dict(bow, hind=[6, -12, 0], tail1=[10, -24, 0]), "feet": fb}, {"t": .38, "pose": dict(bow, head=[2, 0, 16]), "feet": fb},
                           {"t": .54, "pose": {"body": [-8, 10, 0, .8, 2.0 * lg, 0], "neck1": [-6, 0, 0], "ear_l": [10, 0, 20], "ear_r": [10, 0, -20], **tail(60, 10, 0, 0)}, "feet": {n: [.5, 2.4 * lg, 0, 20] for n in ("fore_l", "fore_r", "hind_l", "hind_r")}},
                           {"t": .68, "pose": {"body": [6, -8, 0, .4, -1.2 * lg, 0], "neck1": [10, 0, 0], **tail(50, 10, 0, 0)}}, {"t": .84, "pose": {"body": [4, 0, 0, 0, -.4, 0], "neck1": [-10, -14, 0], "head": [4, -12, 12], **tail(60, 10, 0, 0)}}, {"t": 1, "pose": bow, "feet": fb}]}
    else:
        # mousing: it listens at the grass, goes straight up in a bow, and comes down nose and fore feet together
        hark = {"body": [2, 0, 0, 0, -.6, -.4], "neck1": [6, 0, 0], "neck2": [4, 0, 0], "head": [26, 0, 0], "ear_l": [22, 8, 0], "ear_r": [22, -8, 0], **tail(4, 0, 0, 0)}
        off = lambda a, b, c, d: {"fore_l": [-.2, *a, 40], "fore_r": [.2, a[0] - .4, a[1] - .5, 46], "hind_l": [0, *b, c], "hind_r": [0, b[0] + .2, b[1] + .4, d]}                 # noqa: E731
        k.once("pounce", [(0, idle), (.12, hark), (.22, dict(hark, head=[28, 0, 18])), (.32, dict(hark, head=[28, 0, -16])), (.40, dict(hark, body=[6, 0, 0, 0, -2.6, -1.4]), {"fore_l": [0, 0, .3], "hind_l": [0, 0, .5]}),
                          (.54, {"body": [-16, 0, 0, 0, 6.6, 3.0], "loin": [-10, 0, 0], "hind": [-12, 0, 0], "rib": [10, 0, 0], "chest": [12, 0, 0], "neck1": [34, 0, 0], "neck2": [16, 0, 0], "head": [30, 0, 0], **tail(30, 8, 0, 0)}, off((8.4, 3.6), (4.6, 1.6), 56, 62)),
                          (.66, {"body": [26, 0, 0, 0, 3.0, 5.6], "loin": [-10, 0, 0], "hind": [-8, 0, 0], "chest": [10, 0, 0], "neck1": [30, 0, 0], "neck2": [14, 0, 0], "head": [14, 0, 0], "jaw": [16, 0, 0], **tail(36, 8, 0, 0)}, {"fore_l": [-.2, .8, 6.4, 20], "fore_r": [.2, .8, 6.0, 20], "hind_l": [0, 5.0, 3.0, 40], "hind_r": [0, 4.4, 3.4, 40]}),
                          (.74, {"body": [20, 0, 0, 0, -2.0, 4.6], "chest": [12, 0, 0], "hind": [-6, 0, 0], "neck1": [40, 0, 0], "neck2": [16, 0, 0], "head": [2, 0, 0], "jaw": [4, 0, 0], **tail(20, 4, 0, 0)}, {"fore_l": [-.2, 0, 6.2], "fore_r": [.2, 0, 5.8], "hind_l": [0, 0, 5.6], "hind_r": [0, 0, 5.0]}),
                          (.86, {"body": [18, 0, 0, 0, -1.8, 4.2], "chest": [10, 0, 0], "hind": [-6, 0, 0], "neck1": [38, 0, 0], "neck2": [14, 0, 0], "head": [4, 0, 12], "jaw": [10, 0, 0], **tail(16, 4, 0, 0)}, {"fore_l": [-.2, 0, 6.2], "fore_r": [.2, 0, 5.8], "hind_l": [0, 0, 5.6], "hind_r": [0, 0, 5.0]}), (1, idle)], 2.4)
    topple(k, {"body": [0, 5, 84, 0, -6 * lg, 0], "loin": [-4, 0, 0], "rib": [3, -2, 0], "chest": [4, -3, 0], "neck1": [6, -5, 0], "neck2": [4, -4, 0], "head": [-12, 6, 2], "jaw": [9, 0, 0], **tail(26, 10, 0, 0, ry=(6, 0, 0, 0)), "ear_l": [-20, 0, 0], "ear_r": [-10, 0, 0]},
           {"fore_l": [-.1, 3.0 * lg, 1.6 * lg, 40], "fore_r": [.1, 2.4 * lg, .4 * lg, 40], "hind_l": [-.1, 2.6 * lg, 1.2 * lg, 20], "hind_r": [.1, 2.0 * lg, -.6 * lg, 26]}, 1.2, kneel={"body": [5, 0, 12, 0, -2.0 * lg, 0], "neck1": [20, 0, 0], "head": [10, 0, 0], **tail(-6, 0, 0, 0)}, sink=-2)
    k.track = {"prints": {"fore": ["...#.#...", "..##.##..", "..##.##..", "#..#.#..#", "##.....##", "##.###.##", "...###...", "..#####..", "..#.#.#.."], "hind": ["..#.#..", ".##.##.", ".##.##.", "#.....#", "##...##", "##.#.##", "..###..", "..###.."]}, "cell_m": .0075 if not young else .005, "stride_m": round(trot * s, 2), "gauge_m": round(2 * NEAR / 16 * s, 3),
               "order": "one line of single prints at even steps, the hind foot set in the print of the fore, as if drawn with a rule",
               "doc": "Longer than wide, two claws close together in front, and straight as a string over the sand; a dog wanders, this knew where it was going."}


SPECIES = {"coyote": coyote, "coyote_young": lambda: coyote(True)}
