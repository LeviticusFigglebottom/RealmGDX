"""The brown bear: a hump over the shoulders, a dished face carried low, flat feet and long pale claws. It goes both legs of
a side almost together, so that the whole of it rolls. The log it turns for grubs is a bone of its own (`catch`) which is
inside the body in every other clip."""
from make_wild import Beast, about, bring, hang, osc, prop


def bear(young=False):
    k = Beast("brown_bear_young", "A bear cub: all head and feet, round behind, a pale half collar at its throat.", .5, .46) if young else \
        Beast("brown_bear", "A brown bear: humped at the shoulder, dish-faced, pale-clawed, rolling as it walks.", .5)
    lg, ln, hs, fat, hump = (.80, .78, 1.40, 1.0, .35) if young else (1, 1, 1, 1, 1)
    Y = lambda y: y - 11.4 * (1 - lg)                                 # noqa: E731
    Z = lambda z: z * ln                                              # noqa: E731
    f = fat
    k.colors.update({"coat": "#5e432e", "deep": "#38271c", "light": "#8a6b49", "gold": "#a58457", "points": "#2f221a", "muzzle": "#8f7455", "skin": "#191412", "claw": "#a3957a", "inner": "#3f2d22", "maw": "#6a2c2a", "tooth": "#d8ceb2", "collar": "#c0ab88",
                     "wood": "#5b4a38", "bark": "#3b3026", "rot": "#a08259", "eye": "#140d08"})
    if young:
        k.colors.update({"coat": "#5c412d", "gold": "#8c6d49", "deep": "#3b2a1e"})
    k.mats.update({"paw": {"kind": "coat", "color": "points"}, "ear": {"kind": "coat", "color": "coat"}, "fur": {"kind": "hair", "color": "coat"}, "skin": {"kind": "matte", "color": "skin"}, "claw": {"kind": "matte", "color": "claw"},
                   "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "wood": {"kind": "matte", "color": "wood"}})
    k.finish["all"] = {"grain": .16, "streak": 4, "top": .07, "under": .18, "edge": .04}
    k.finish["fur"] = {"grain": .24, "streak": 5, "top": .08, "under": .22, "edge": .05}
    N0, N1, HD = (Y(12.6), Z(8.8)), (Y(13.0), Z(8.8) + 2.2 * ln), (Y(13.4), Z(8.8) + 4.4 * ln)
    T = [(Y(12.6), Z(-11.2)), (Y(11.8), Z(-11.2) - .9)]
    k.frame4([(Y(12.0), Z(-6.6)), (Y(12.0), Z(-3.4)), (Y(12.0), 0), (Y(12.2), Z(3.2)), (Y(12.4), Z(6.2))], [N0, N1], HD, (-1.0 * hs, .6 * hs), (1.55 * hs, 1.75 * hs, -.3 * hs), T)
    k.bone("catch", [0, Y(11.2), Z(-1.0)], "body")
    k.path("torso", "coat", [(Y(11.7), Z(-12.0), 1.7 * f, 2.1 * f, "hind"), (Y(11.6), Z(-10.8), 3.2 * f, 3.7 * f, "hind"), (Y(11.3), Z(-7.8), 4.15 * f, 4.5 * f, "hind"), (Y(10.9), Z(-4.0), 4.0 * f, 4.3 * f, "loin"), (Y(10.6), Z(-.2), 4.25 * f, 4.7 * f, "body"),
                             (Y(10.9 + .3 * hump), Z(3.4), 4.2 * f, (4.6 + .4 * hump) * f, "rib"), (Y(11.3 + .9 * hump), Z(6.4), 3.9 * f, (4.6 + .7 * hump) * f, "chest", {"top": .72}), (Y(11.8 + .4 * hump), Z(9.0), 3.2 * f, (3.9 + .3 * hump) * f, "chest", {"top": .8}), (Y(12.2), Z(10.2), 2.2 * f, 2.7 * f, "chest")], c=1.5)
    k.path("neck", "coat", [(Y(12.3), Z(7.4), 3.3 * f, 4.0 * f, "chest"), (Y(12.6), Z(9.8), 3.1 * f, 3.6 * f, "neck1"), (Y(12.9), Z(8.8) + 2.9 * ln, 2.8 * f, 3.1 * f, "neck2"), (HD[0] - .1, HD[1] + .1, 2.1 * hs, 2.15 * hs, "head")], c=1.1, caps=[False, False])
    h = hs
    k.on("head", "coat", "head", None, [(-1.7 * h, 0, 1.45 * h, 1.5 * h), (-.6 * h, .18 * h, 2.25 * h, 2.15 * h), (1.0 * h, .15 * h, 2.35 * h, 2.1 * h), (2.3 * h, -.25 * h, 1.75 * h, 1.6 * h), (3.0 * h, -.72 * h, 1.12 * h, 1.05 * h), (4.7 * h, -.80 * h, 1.02 * h, .92 * h), (5.35 * h, -.86 * h, .70 * h, .66 * h)], at=[0, *HD], c=.75 * h, dir=-12)
    k.on("chin", "coat", "jaw", "head", [(.6 * h, -1.75 * h, 1.15 * h, .5 * h), (3.0 * h, -1.80 * h, .82 * h, .36 * h), (4.75 * h, -1.72 * h, .60 * h, .26 * h)])
    k.on("mouth", "maw", "head", "head", [(1.4 * h, -1.42 * h, .85 * h, .14 * h), (4.6 * h, -1.60 * h, .6 * h, .12 * h)])
    if not young:
        for b, q in (("fangs", "head"), ("lfangs", "jaw")):                # drawn into the jaws; `threat` alone lets them out
            k.bone(b, [0, HD[0], HD[1] + 4.5], q)
        k.tube("fang_l", "tooth", "fangs", [[.52, -.75, 4.4, .17, .17], [.52, -1.30, 4.45, .05, .05]], on="head")
        k.tube("lfang_l", "tooth", "lfangs", [[.36, -2.0, 4.35, .14, .14], [.36, -1.58, 4.4, .04, .04]], on="head")
    k.on("nose", "skin", "head", "head", [(5.1 * h, -.42 * h, .50 * h, .34 * h), (5.65 * h, -.52 * h, .38 * h, .26 * h)])
    k.on("ear_l", "ear", "ear_l", "head", [(-.4 * h, 0, .72 * h, .3 * h), (.5 * h, 0, .78 * h, .28 * h), (1.05 * h, 0, .42 * h, .2 * h)], at=[1.6 * h, 1.75 * h, -.3 * h], dir=94, rot=[0, 0, -30], c=.25)
    k.eye([1.52 * h, .22 * h, 2.35 * h], .22 * h, .22 * h, .20 * h, glint=9)
    k.paint.pop()
    # legs: columns to the wrist, then the whole foot on the ground
    F = [(2.3 * f, 11.2 * lg, Z(7.0)), (2.75 * f, 7.0 * lg, Z(7.0) - 2.5 * lg), (2.5 * f, 1.9 * lg, Z(7.0) - .4 * lg), (2.5 * f, 0, Z(7.0) + .6)]
    k.limb("fore_l", "chest", F, [22, -60], [(0, -.38, 1.25 * f, 2.0 * f), (0, .25, 1.75 * f, 2.65 * f), (0, 1.0, 1.75 * f, 2.05 * f), (1, .45, 1.5 * f, 1.75 * f), (1, 1.0, 1.25 * f, 1.35 * f), (2, .5, 1.3 * f, 1.35 * f)], c=.6, glide=.36)
    H = [(2.2 * f, 11.2 * lg, Z(-7.6)), (2.85 * f, 6.6 * lg, Z(-7.6) + 2.4 * lg), (2.55 * f, 1.9 * lg, Z(-7.6) - 1.7 * lg), (2.55 * f, 0, Z(-7.6) - .2)]
    k.limb("hind_l", "hind", H, [-34, 62], [(0, -.25, 1.3 * f, 2.5 * f), (0, .3, 1.95 * f, 3.3 * f, -.3), (0, 1.0, 1.75 * f, 2.2 * f), (1, .5, 1.35 * f, 1.7 * f), (1, 1.0, 1.15 * f, 1.35 * f), (2, .45, 1.2 * f, 1.3 * f)], c=.6, glide=.28)
    k.paw("fore_l", 1.72 * f, .95, 4.0, 4 if young else 5, spread=.21, heel=.52, claw=1.25 if not young else .8)
    k.paw("hind_l", 1.62 * f, .92, 5.0, 4, spread=.26, heel=.60, claw=.7 if young else 0)
    k.path("tail", "coat", [(T[0][0], T[0][1] + 1.0, .8, .8, "tail0"), (T[0][0] - .2, T[0][1] - .4, .85, .8, "tail0"), (T[1][0] - .7, T[1][1] - .5, .4, .4, "tail1")], c=.2)
    # what hangs of the coat: belly, haunch, throat, and the crest of the hump
    k.path("bellyfur", "fur", [(Y(6.6), Z(-6.0), 2.2, .5, "hind"), (Y(6.2), Z(-2.0), 3.0, .75, "body"), (Y(5.9), Z(2.0), 3.0, .75, "rib"), (Y(6.7), Z(6.2), 2.2, .6, "chest")], c=.3)
    if not young:
        k.path("crest", "fur", [(Y(15.6), Z(1.0), 1.0, .5, "rib"), (Y(16.7), Z(4.4), 2.0, .85, "chest"), (Y(17.0), Z(6.9), 2.1, .85, "chest"), (Y(15.9), Z(9.4), 1.7, .7, "neck1"), (Y(15.4), Z(11.0), .8, .4, "neck1")], c=.35)
        k.path("throat", "fur", [(Y(8.6), Z(9.2), 1.7, .7, "chest"), (Y(9.0), Z(11.2), 1.8, .8, "neck1"), (Y(10.2), Z(13.0), 1.3, .6, "neck2")], c=.3)
    # the log
    L = 3.3
    k.part({"name": "catch", "mat": "wood", "bone": "catch", "at": [0, Y(11.2), Z(-1.0)], "rot": [0, 90, 0], "c": .4, "rings": [{"s": -L, "w": 1.0, "h": 1.0}, {"s": -1.0, "w": 1.12, "h": 1.08}, {"s": 1.0, "w": 1.12, "h": 1.08}, {"s": L, "w": 1.0, "h": 1.0}]})
    k.tint("bark", .7, ["catch"], spots={"scale": .9, "min": .52, "seed": 4, "stretch": [.35, 1, 1]})
    k.tint("rot", .8, ["catch"], x=[-9, -L + .1])
    k.tint("rot", .8, ["catch"], x=[L - .1, 9])
    # coat: brown over dark, gold at the tips of the hump and the face, black-brown legs
    body = ["torso", "neck", "fore_*", "hind_*", "crest", "throat", "bellyfur"]
    k.tint("light", .45, body, spots={"scale": 1.5, "min": .60, "seed": 7, "stretch": [1.2, 1.2, .6]})
    k.tint("deep", .5, body, spots={"scale": 2.1, "min": .62, "seed": 12, "stretch": [1.1, 1.1, .7]})
    k.tint("gold", .5, ["torso", "neck", "crest"], ball={"at": [0, Y(17.0), Z(6.4)], "r": [4.0, 3.2, 6.0]}, soft=2.2)
    k.tint("deep", .55, ["torso", "bellyfur", "throat"], y=[-9, Y(8.6)], soft=3.0)
    k.tint("points", .85, ["fore_*", "hind_*"], y=[-1, 6.4 * lg], soft=4.5)
    k.tint("gold", .35, ["head"], space="part", y=[.2 * h, 9], soft=1.0)
    k.tint("muzzle", .8, ["head", "chin"], space="part", z=[2.7 * h, 9], soft=.8)
    k.tint("deep", .75, ["head"], space="part", ax=[1.05 * h, 9], y=[-.35 * h, .85 * h], z=[1.4 * h, 2.9 * h], soft=.4)
    k.tint("inner", .9, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .42 * h])
    if young:
        k.tint("collar", .8, ["neck", "torso"], ball={"at": [0, Y(10.0), Z(10.4)], "r": [3.4, 2.6, 1.9]}, soft=.8)
    k.coats = {"wild": {}} if young else {"wild": {}, "dark": {"colors": {"coat": "#433023", "deep": "#281c15", "gold": "#7d6243", "light": "#6b523b", "muzzle": "#6e5843"}}, "fallow": {"colors": {"coat": "#76583c", "deep": "#4a3525", "gold": "#b8986a"}}}
    k.life["ears_flat"] = [-34, 0, -10]
    k.look = {"rim": .3, "eye_shine": .5}
    motion(k, young, lg, ln, hs, F, H, Y, Z)
    return k


def motion(k, young, lg, ln, hs, F, H, Y, Z):
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - 2.6 * hs, k.at["head"][2] + 5.0 * hs)
    k.loop("stand", {"neck1": [5, 0, 0]}, [osc("chest", "rx", .8), osc("neck1", "ry", 7, .1), osc("head", "ry", 9, .2), osc("head", "rx", 2.5, .1, 2), osc("body", "y", .12, .05), osc("ear_l", "ry", 10, .3, 4)], 4.8)
    # both legs of a side go nearly together: the shoulders roll over them and the head hangs and swings
    pace = {"hind_r": 0.0, "fore_r": .13, "hind_l": .5, "fore_l": .63}
    k.gait("walk", 1.25 * lg, 1.30 if not young else .66, .63, 1.9 * lg, pace, {"body": [1, 0, 0, 0, -.5 * lg, 0], "neck1": [13, 0, 0], "neck2": [7, 0, 0], "head": [-6, 0, 0]},
           [osc("body", "rz", 4, .82), osc("chest", "rz", 6, .90), osc("hind", "rz", 4, .78), osc("body", "x", .55, .82), osc("body", "y", .22, .35, 2), osc("hind", "ry", 6, .05), osc("chest", "ry", -5, .12), osc("neck1", "ry", 7, .2), osc("neck1", "rz", -6, .90), osc("head", "ry", 4, .3), osc("neck1", "rx", 2.5, .55, 2), osc("fore_l0", "y", .55, .9), osc("fore_r0", "y", .55, .4)], tuck=30)
    # the gallop: heavy, rocking end over end, the hump and the rump by turns the highest of it
    k.gait("run", 2.9 * lg, .62 if not young else .42, .28, 3.0 * lg, {"hind_l": 0.0, "hind_r": .12, "fore_l": .44, "fore_r": .57}, {"body": [0, 0, 0, 0, -.6 * lg, 0], "neck1": [8, 0, 0], "head": [-6, 0, 0]},
           [osc("body", "y", 1.1 * lg, .84), osc("body", "rx", 8.5, .50), osc("loin", "rx", -8, .90), osc("hind", "rx", -11, .90), osc("rib", "rx", 6, .86), osc("chest", "rx", 7, .86), osc("neck1", "rx", -11, .72), osc("head", "rx", -5, .66), osc("body", "rz", 3, .2)], tuck=58)
    # it hooks a log over with one paw, licks up what was under it, and noses it back
    far, near = Z(8.8) + 9.2 * ln + 1.0, Z(8.8) + 5.4 * ln + 1.0
    base = {"body": [7, 0, 0, 0, -1.5 * lg, 0], "chest": [5, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [-4, 0, 0]}
    st = {"fore_l": [.3, 0, 1.2 * ln], "fore_r": [-.2, 0, -.4 * ln]}

    def key(t, z, roll, pose=None, feet=None):
        p = {b: list(v) for b, v in base.items()}
        for b, v in (pose or {}).items():
            o = p.get(b, [0, 0, 0])
            p[b] = [x + (v[i] if i < len(v) else 0) for i, x in enumerate(o + [0] * (max(len(o), len(v)) - len(o)))]
        p["catch"] = prop(k, p, "catch", (0, 1.06, z), (roll, 0, 0))
        return {"t": t, "pose": p, "feet": dict(st, **(feet or {}))}
    fz = F[-1][2]
    over = lambda z: [-.2, 2.0, z - fz - .9, -10]                      # noqa: E731
    k.clips["graze"] = {"cycle_s": 4.2, "keys": [key(0, far, 0), key(.12, far, 0, {"neck2": [-6, 8, 0], "head": [-4, 6, 0], "chest": [-3, 0, 4]}, {"fore_r": [-.2, 4.2 * lg, far - fz - 1.6, -10]}),
                                                 key(.20, far, 0, {"neck2": [-4, 6, 0]}, {"fore_r": over(far)}), key(.40, near, -190 * (.72 if young else 1), {"body": [-3, 0, 0, 0, 0, -1.0], "neck2": [-8, 6, 0]}, {"fore_r": over(near)}),
                                                 key(.48, near, -190 * (.72 if young else 1), {"neck1": [4, 0, 0], "neck2": [2, -6, 0], "jaw": [10, 0, 0]}), key(.56, near, -190 * (.72 if young else 1), {"neck1": [7, 0, 0], "jaw": [2, 0, 0], "neck2": [0, 4, 0]}), key(.64, near, -190 * (.72 if young else 1), {"neck1": [4, 0, 0], "neck2": [2, 6, 0], "jaw": [10, 0, 0]}),
                                                 key(.72, near, -190 * (.72 if young else 1), {"jaw": [0, 0, 0]}), key(.88, far, 0, {"body": [2, 0, 0, 0, -.2, 1.2], "neck1": [-4, 0, 0], "head": [-8, 0, 0]}), key(1, far, 0)]}
    k.loop("drink", {"body": [6, 0, 0, 0, -1.0 * lg, 0], "chest": [5, 0, 0], "neck1": [22, 0, 0], "neck2": [10, 0, 0], "head": [-18, 0, 0], "jaw": [5, 0, 0]}, [osc("jaw", "rx", 5, 0, 5), osc("head", "rx", 1.6, 0, 5), osc("ear_l", "ry", 10, 0, 2), osc("ear_r", "ry", -10, .3, 2)], 3.0, feet={"fore_l": [.3, 0, 1.6 * ln], "fore_r": [-.3, 0, .8 * ln]})
    bring(k, "drink", "head", muzzle, .2, {"neck1": 9, "neck2": 5, "body": 2}, least=-3)
    # it has seen you: the head goes up over the hump, the muzzle works the wind
    k.loop("alert", {"body": [-6, 0, 0, 0, .1, 0], "chest": [-3, 0, 0], "neck1": [-24, 0, 0], "neck2": [-16, 0, 0], "head": [30, 0, 0], "ear_l": [8, 10, 0], "ear_r": [8, -10, 0]}, [osc("head", "rx", 2.2, 0, 4), osc("neck2", "ry", 5), osc("chest", "rx", .6, 0, 2)], 3.4, feet={"fore_l": [-.2, 0, .8 * ln], "fore_r": [.2, 0, .2 * ln]})
    k.loop("sleep", {"body": [0, 0, 7, 0, -6 * lg, 0], "rib": [2, 12, 0], "chest": [6, 16, 0], "neck1": [20, 24, 0], "neck2": [10, 20, 0], "head": [-12, 16, 6], "loin": [0, -10, 0], "hind": [-2, -16, 0]},
           [osc("rib", "rx", 1.3), osc("chest", "rx", 1.1, .05), osc("body", "y", .12, .04)], 6.4, feet={"fore_l": [.4, 8.4 * lg, 6.4 * lg, 0], "fore_r": [.6, 8.2 * lg, 7.2 * lg, 0], "hind_l": [1.3, 5.8 * lg, 5.6 * lg, 0], "hind_r": [-.5, 5.8 * lg, 5.2 * lg, 0]}, attach=1)
    k.lies.append("sleep")
    # up on its hind legs, arms hung, the mouth open over you
    up = {"body": about(k, hip, -66, -.9 * lg, 1.0), "loin": [-4, 0, 0], "hind": [6, 0, 0], "rib": [4, 0, 0], "chest": [6, 0, 0], "neck1": [22, 0, 0], "neck2": [16, 0, 0], "head": [22, 0, 0], "jaw": [24, 0, 0]}
    if not young:
        up.update(fangs=[0, 0, 0, 0, -.75, 0], lfangs=[0, 0, 0, 0, .55, 0])
    ft = {"fore_l": hang(k, up, "fore_l", -7.4 * lg, 4.4 * lg, .7, 50), "fore_r": hang(k, up, "fore_r", -6.6 * lg, 5.0 * lg, .7, 50), "hind_l": [.5, 0, .3], "hind_r": [-.5, 0, -.5]}
    k.once("threat", [(0, up, ft), (1, up, ft)], 3.0)
    ks = []
    for t, y, z, j, hd in ((0, 0, 0, 4, 0), (.2, 6, 2, 26, -10), (.45, 9, 3, 30, -14), (.6, 2, 0, 12, 0), (.8, -8, -3, 6, 4), (1, 0, 0, 4, 0)):
        p = {b: list(v) for b, v in up.items()}
        p["chest"] = [6 - hd * .3, y, z]
        p["neck1"] = [22, y * .6, 0]
        p["head"] = [22 + hd, y * .5, 0]
        p["jaw"] = [j, 0, 0]
        q = {n: list(v) for n, v in ft.items()}
        q["fore_l"][1] += z * .35
        q["fore_r"][1] -= z * .35
        ks.append({"t": t, "pose": p, "feet": q})
    k.clips["threat"] = {"cycle_s": 3.2, "keys": ks}
    if young:
        # at play: sat back on its rump it cuffs at the air, tips over, and rolls up again
        sit = {"body": about(k, hip, -52, -5.8 * lg, 0), "hind": [-14, 0, 0], "loin": [-8, 0, 0], "chest": [8, 0, 0], "neck1": [16, 0, 0], "neck2": [10, 0, 0], "head": [18, 0, 0], "jaw": [10, 0, 0]}
        legs = {"hind_l": [.8, 1.25, 5.4 * lg, -30], "hind_r": [-.8, 1.25, 5.4 * lg, -30]}
        A = lambda a, b: dict(legs, fore_l=hang(k, sit, "fore_l", a * lg, 5.6 * lg, .2, 20), fore_r=hang(k, sit, "fore_r", b * lg, 5.6 * lg, .2, 20))                  # noqa: E731
        tip = dict(sit, body=[*sit["body"][:2], 16, *sit["body"][3:]], neck1=[16, 14, 0])
        tpo = dict(sit, body=[*sit["body"][:2], -14, *sit["body"][3:]], neck1=[16, -14, 0])
        k.clips["play"] = {"cycle_s": 2.4, "keys": [{"t": 0, "pose": sit, "feet": A(-2, -5)}, {"t": .16, "pose": tpo, "feet": A(2, -4)}, {"t": .30, "pose": sit, "feet": A(-5, -1)}, {"t": .46, "pose": tip, "feet": A(-5, 2)}, {"t": .60, "pose": sit, "feet": A(0, 0)}, {"t": .74, "pose": dict(sit, head=[2, 0, 0], jaw=[26, 0, 0]), "feet": A(1.5, 1.5)}, {"t": 1, "pose": sit, "feet": A(-2, -5)}]}
        for q in k.clips["play"]["keys"]:
            q["lies"] = True
        k.lies.append("play")
    k.once("dead", [(0,), (1, {"body": [0, 0, 80, 0, -5, 0]})], 1.1)
    if not young:
        fight(k, up, hip)
    fore = ["..#..#..#..", "...........", ".#..#.#..#.", ".##.###.##.", "#.#######.#", "#.#######.#", "..########.", "..########.", "...######..", "...........", ".....##...."]
    hind = ["..#.#.#.#..", ".##.#.#.##.", ".#.......#.", "#.######..#", "..#######..", "..########.", "..########.", "...#######.", "...######..", "...######..", "....####...", "....####...", ".....##...."]
    k.track = {"prints": {"fore": fore, "hind": hind}, "cell_m": .015 if not young else .008, "stride_m": 1.25 if not young else .46, "gauge_m": .42 if not young else .2, "order": "the hind foot before or over the print of the fore of the same side, two and two",
               "doc": "Like a broad barefoot man's, with five claw-pricks a finger's length before the toes: do not put your own foot beside it to measure."}


def fight(k, up, hip):
    """What it does when it is cornered. A blow lands at .55 of its clip."""
    back = {"ear_l": [-34, 0, -10], "ear_r": [-34, 0, 10]}
    bare = {"fangs": [0, 0, 0, 0, -.75, 0], "lfangs": [0, 0, 0, 0, .55, 0]}
    hind = {"hind_l": [.6, 0, .6], "hind_r": [-.6, 0, -.6]}
    k.once("hurt", [(0,), (.35, {**back, "body": [-3, 0, 7, 0, -1.4, -2.2], "chest": [6, -8, 0], "neck1": [10, -20, 0], "neck2": [4, -10, 0], "head": [6, -12, -12], "jaw": [22, 0, 0]}), (1,)], .36)
    # up, both paws over its head; and down with the whole of its weight
    high = {**up, **back, **bare, "body": about(k, hip, -68, -.4, .6), "chest": [-6, 0, 0], "neck1": [12, 0, 0], "neck2": [12, 0, 0], "head": [26, 0, 0], "jaw": [30, 0, 0]}
    paws = {"fore_l": hang(k, high, "fore_l", 9.0, 4.6, 1.3, -60), "fore_r": hang(k, high, "fore_r", 9.4, 4.0, 1.3, -60), **hind}
    half = {**high, "body": about(k, hip, -40, -1.2, .2), "chest": [2, 0, 0], "jaw": [20, 0, 0]}
    pf = {"fore_l": hang(k, half, "fore_l", -4.5, 4.5, .6, 10), "fore_r": hang(k, half, "fore_r", -4.2, 4.8, .6, 10), **hind}
    reach = {**high, "body": about(k, hip, -34, -1.0, 3.2), "chest": [12, 0, 0], "neck1": [20, 0, 0], "head": [14, 0, 0], "jaw": [34, 0, 0]}
    rf = {"fore_l": hang(k, reach, "fore_l", 1.4, 9.6, .4, 0), "fore_r": hang(k, reach, "fore_r", 1.8, 9.4, .4, 0), **hind}
    k.once("rear", [(0,), (.38, half, pf), (.78, high, paws), (1, {**high, "body": about(k, hip, -71, -.3, .5)}, paws)], .62)
    land = {**back, **bare, "body": [9, 0, 0, 0, -2.6, 4.4], "hind": [-6, 0, 0], "chest": [8, 0, 0], "neck1": [10, 0, 0], "neck2": [4, 0, 0], "head": [-16, 0, 0], "jaw": [26, 0, 0]}
    lf = {"fore_l": [.5, 0, 8.2], "fore_r": [-.5, 0, 8.6], **hind}
    k.once("strike", [(0, {**high, "body": about(k, hip, -71, -.3, .5)}, paws), (.34, reach, rf), (.55, land, lf), (.72, {**land, "body": [10, 0, 0, 0, -3.0, 4.2]}, lf), (1,)], .38)
    # the one paw: half up, the right laid back high beside its ear and the left held before the breast; and it falls slanting across. A blow
    # that can be parried comes from above (the one language of all the foes); whom it strikes and when is as it was
    out = {**up, **back, **bare, "body": about(k, hip, -46, -.8, .6, ), "chest": [-4, -14, 0], "neck1": [20, 10, 0], "neck2": [14, 8, 0], "head": [16, 8, -8], "jaw": [24, 0, 0]}
    half2 = {**out, "body": about(k, hip, -26, -1.0, .2), "chest": [0, -6, 0], "jaw": [12, 0, 0]}
    hf = {"fore_l": hang(k, half2, "fore_l", -2.0, 4.8, .8, 10), "fore_r": hang(k, half2, "fore_r", 1.5, 5.2, .6, -10), **hind}
    far = {"fore_l": hang(k, out, "fore_l", -2.5, 5.2, .5, 20), "fore_r": hang(k, out, "fore_r", 10.0, 2.6, 2.4, -60), **hind}
    k.once("rear2", [(0,), (.4, half2, hf), (.8, out, far), (1, {**out, "body": about(k, hip, -48, -.7, .5), "chest": [-4, -18, 0]}, far)], .72)
    mid = {**out, "body": about(k, hip, -22, -1.4, 2.2), "chest": [6, 2, 0], "neck1": [18, 2, 0], "neck2": [6, 0, 0], "head": [2, 0, 0], "jaw": [32, 0, 0]}
    mf = {"fore_l": hang(k, mid, "fore_l", -4.0, 5.4, .6, 0), "fore_r": hang(k, mid, "fore_r", 3.4, 9.0, .8, -20), **hind}
    end = {**back, **bare, "body": [8, -8, -4, -.8, -2.6, 3.6], "hind": [-5, 0, 0], "rib": [0, 8, 0], "chest": [6, 16, -4], "neck1": [12, -10, 0], "neck2": [2, -8, 0], "head": [-12, -8, 6], "jaw": [30, 0, 0]}
    ef = {"fore_l": [.8, 0, 3.6], "fore_r": [4.4, 1.6, 10.5, 0], **hind}
    k.once("strike2", [(0, {**out, "body": about(k, hip, -48, -.7, .5), "chest": [-4, -18, 0]}, far), (.34, mid, mf), (.55, end, ef), (.72, {**end, "chest": [6, 20, -4]}, {**ef, "fore_r": [6.0, .4, 7.0, 0]}), (1,)], .44)
    # the false charge: stiff bounds, both fore feet down together, the head under the hump
    k.gait("charge", 2.3, .50, .30, 2.4, {"hind_l": 0.0, "hind_r": .05, "fore_l": .47, "fore_r": .50}, {**back, **bare, "body": [3, 0, 0, 0, -.9, 0], "chest": [4, 0, 0], "neck1": [20, 0, 0], "neck2": [8, 0, 0], "head": [-24, 0, 0], "jaw": [16, 0, 0]},
           [osc("body", "y", 1.5, .86), osc("body", "rx", 12, .52), osc("loin", "rx", -6, .90), osc("hind", "rx", -8, .90), osc("chest", "rx", 5, .60), osc("neck1", "rx", -10, .55), osc("head", "rx", -5, .5), osc("jaw", "rx", 5, .5)], tuck=34)
    # beaten off its guard: it reels, a fore leg gives, the head swings down and it gathers itself
    sag = {"body": [7, 4, 10, 1.4, -3.2, -2.0], "chest": [5, 8, 4], "neck1": [24, 16, 0], "neck2": [10, 10, 0], "head": [6, 8, 14], "jaw": [16, 0, 0], "ear_l": [-20, 0, -16], "ear_r": [-20, 0, 16]}
    wide = {"fore_l": [2.0, 0, 1.0], "fore_r": [-1.2, 0, -1.6], "hind_l": [1.4, 0, -.8], "hind_r": [-1.0, 0, -2.4]}
    k.once("reel", [(0,), (.12, {**sag, "body": [-9, -4, -9, -1.2, -.8, -3.4], "neck1": [-8, -20, 0], "neck2": [-4, -10, 0], "head": [-10, -14, -16], "jaw": [26, 0, 0]}, {**wide, "fore_l": [2.0, 2.0, -.6, 20]}), (.30, sag, wide), (.48, {**sag, "body": [8, -5, -7, -1.0, -3.6, -2.2], "neck1": [28, -14, 0], "neck2": [10, -10, 0], "head": [8, -8, -12]}, wide), (.68, {**sag, "body": [8, 2, 5, .5, -3.6, -1.8], "neck1": [30, 8, 0], "head": [4, 4, 8]}, wide), (.84, {**sag, "body": [3, 0, 0, 0, -1.4, -.6], "neck1": [14, 0, 0], "neck2": [4, 0, 0], "head": [-4, 0, 0], "jaw": [6, 0, 0]}, wide), (1,)], 2.0)


SPECIES = {"brown_bear": bear, "brown_bear_young": lambda: bear(True)}
