"""The elephant of the savanna: an old cow, three metres at the shoulder, grey under the red dust of the place, one tusk long and one
broken off short. She never has all her feet off the ground, not even in haste, and her hind foot comes down in the print of the fore.
Her trunk (bones `trunk0`..`trunk5`) is sent where it is wanted by send(). The young one keeps under her: big head, short trunk, a fuzz."""
import math

from make_wild import Beast, osc, topple
from monster_kit import r

N = 6                                                                  # joints of the trunk
CHAIN = ["body", "rib", "chest", "neck1", "neck2", "head"] + ["trunk%d" % i for i in range(N)]


def fine(rows):
    """One ring more between every two, on the curve through its neighbours: the back sags and the ear is round, not cornered."""
    out = []
    n = len(rows)
    for i, q in enumerate(rows):
        out.append(q)
        if i + 1 < n:
            a, c, d = rows[max(0, i - 1)], rows[i + 1], rows[min(n - 1, i + 2)]
            mid = lambda f: (-f(a) + 9 * f(q) + 9 * f(c) - f(d)) / 16  # noqa: E731,B023
            top = lambda z: (z[5] if len(z) > 5 else {}).get("top", 1)  # noqa: E731
            out.append((*(mid(lambda z, j=j: z[j]) for j in range(4)), q[4], {"top": r(mid(top))}))
    return out


def elephant(young=False):
    k = Beast("elephant_young", "An elephant calf: a big head on a small body, a short trunk it has not quite mastered, a fuzz of red hair.", 2.0, .38) if young else \
        Beast("elephant", "An old elephant cow: grey hide under red dust, ears like sails, one tusk long and one broken short.", .95)
    hs, tl, ln, f = (1.16, .74, .86, .93) if young else (1, 1, 1, 1)
    Z = lambda z: z * ln                                               # noqa: E731
    k.colors.update({"coat": "#6f675f", "deep": "#46403b", "light": "#8d8377", "dust": "#96735a", "mud": "#54453a", "inner": "#86695f", "nail": "#a3967f", "ivory": "#b9a985", "ivory_deep": "#8c7650", "hair": "#2b2522", "maw": "#5e302c", "tongue": "#94625a", "eye": "#1a0f0a", "tear": "#37302c"})
    if young:
        k.colors.update({"coat": "#766b62", "dust": "#a07a5e", "hair": "#6b4632"})
    k.mats.update({"coat": {"kind": "leather", "color": "coat"}, "nail": {"kind": "matte", "color": "nail"}, "ivory": {"kind": "matte", "color": "ivory"}, "hair": {"kind": "hair", "color": "hair"}, "maw": {"kind": "matte", "color": "maw"}, "tongue": {"kind": "matte", "color": "tongue"}})
    HD = (42.0, Z(20) + 9.0)
    T = [(41.0, Z(-26.2)), (34.0, Z(-26.2) - 2.6), (26.5, Z(-26.2) - 3.2)]
    k.frame4([(38.0, Z(-17)), (36.5, Z(-9)), (36.0, 0), (36.5, Z(8)), (38.0, Z(15))], [(39.5, Z(20)), (41.0, Z(20) + 4)], HD, (-5.4 * hs, 1.0 * hs), (5.6 * hs, 2.0 * hs, -1.2 * hs), T)
    k.bones.append({"name": "sail_l", "parent": "ear_l", "on": "head", "at": [r((5.6 + 3.4) * hs), r(1.0 * hs), r(-8.2 * hs)], "mirror": True})
    root = (HD[0] - 3.6 * hs, HD[1] + 7.2 * hs)
    J = [(0, 0), (-6.2, 2.0), (-12.4, 2.7), (-18.4, 2.6), (-24.4, 2.2), (-30.2, 2.3)]
    J = [(root[0] + a * tl * hs, root[1] + b * tl * hs) for a, b in J]
    for i, q in enumerate(J):
        k.bone("trunk%d" % i, [0, *q], "trunk%d" % (i - 1) if i else "head")
    k.tip = (root[0] - 36.2 * tl * hs, root[1] + 4.0 * tl * hs)
    k.mouth = (HD[0] - 7.4 * hs, HD[1] + 5.4 * hs)
    k.path("torso", "coat", [(38.0, Z(-27.0), 2.8 * f, 4.0 * f, "hind")] + fine([(36.4, Z(-25), 6.6 * f, 8.0 * f, "hind", {"top": .8}), (35.2, Z(-19), 9.4 * f, 11.0 * f, "hind", {"top": .66}), (33.7, Z(-10), 11.0 * f, 12.6 * f, "loin", {"top": .60}), (33.0, Z(-1), 11.7 * f, 12.6 * f, "body", {"top": .56}),
                             (34.0, Z(8), 10.6 * f, 13.0 * f, "rib", {"top": .58}), (35.6, Z(14.5), 8.8 * f, 12.0 * f, "chest", {"top": .60}), (37.4, Z(20), 6.4 * f, 9.2 * f, "chest", {"top": .66})]), c=3.6)
    k.path("neck", "coat", [(37.6, Z(15), 7.0 * f, 10.2 * f, "chest", {"top": .62}), (39.4, Z(20), 6.5 * f, 9.0 * f, "neck1", {"top": .66}), (41.0, Z(20) + 4, 6.2 * hs, 8.0 * hs, "neck2", {"top": .70}), (HD[0], HD[1] - 1.0, 6.2 * hs, 7.8 * hs, "head", {"top": .74})], c=2.4, caps=[False, False])
    h = hs
    k.on("head", "coat", "head", None, [(-5.6 * h, .6 * h, 4.8 * h, 6.6 * h, {"top": .7}), (-2.4 * h, 1.5 * h, 6.6 * h, 8.3 * h, {"top": .66}), (1.6 * h, 1.1 * h, 6.9 * h, 8.6 * h, {"top": .66}), (5.0 * h, .1 * h, 5.9 * h, 7.6 * h, {"top": .66}), (7.6 * h, -1.4 * h, 4.7 * h, 5.6 * h, {"top": .7}), (9.0 * h, -2.6 * h, 3.6 * h, 3.6 * h, {"top": .7})], at=[0, *HD], c=2.4 * h)
    # the brow over the eye, the bulge at the root of the tusk
    k.on("brow_l", "coat", "head", "head", [(1.2 * h, 2.9 * h, .8 * h, .5 * h), (3.6 * h, 2.5 * h, 1.3 * h, .75 * h), (6.4 * h, 1.2 * h, .8 * h, .5 * h)], at=[4.3 * h, 0, 0], c=.3 * h)
    k.on("socket_l", "coat", "head", "head", [(1.0 * h, -2.2 * h, 1.2 * h, 1.4 * h), (4.2 * h, -3.6 * h, 1.9 * h, 1.9 * h), (6.6 * h, -5.6 * h, 1.6 * h, 1.5 * h)], at=[4.2 * h, 0, 0], c=.7 * h)
    k.on("chin", "coat", "jaw", "head", [(-1.5 * h, -6.2 * h, 4.0 * h, 2.4 * h), (2.6 * h, -7.9 * h, 3.0 * h, 1.7 * h), (5.6 * h, -8.9 * h, 1.7 * h, 1.1 * h), (7.4 * h, -9.4 * h, .7 * h, .5 * h)], c=.7 * h)
    k.on("mouth", "maw", "head", "head", [(1.4 * h, -6.6 * h, 2.6 * h, .7 * h), (6.0 * h, -6.9 * h, 1.9 * h, .6 * h)])
    k.on("tongue", "tongue", "jaw", "head", [(1.0 * h, -6.6 * h, 1.5 * h, .5 * h), (5.4 * h, -7.9 * h, 1.0 * h, .4 * h)])
    w = [(4.1, 4.0), (3.45, 3.35), (2.9, 2.8), (2.45, 2.35), (2.1, 2.0), (1.8, 1.65), (1.55, 1.35), (1.45, 1.05)]
    P = [(root[0] + 3.0 * h, root[1] - 2.2 * h)] + J[1:] + [(root[0] - 34.0 * tl * h, root[1] + 2.9 * tl * h), k.tip]
    rows = []
    for i, (q, (a, b)) in enumerate(zip(P, w)):
        bone = "head" if i == 0 else "trunk%d" % min(i, N - 1)
        rows.append((q[0], q[1], a * h, b * h, bone, {"c": r(min(a, b) * h * .5)}))
        if i < N - 1:                                                  # a ring between two joints, so that it curls and does not fold
            n, (a2, b2) = P[i + 1], w[i + 1]
            rows.append(((q[0] + n[0]) / 2, (q[1] + n[1]) / 2, (a + a2) / 2 * h, (b + b2) / 2 * h, "trunk%d" % i, {"c": r(min(a + a2, b + b2) * h * .25)}))
    k.path("trunk", "coat", rows, c=1.0)
    # the ears: hinged at the cheek, a straight upper edge folded over, widest at half height, drawn down to a point before, below the jaw
    e = [(0, 5.4, -8.6), (-1.3, 7.2, -12.6), (-2.6, 8.0, -14.6), (-4.6, 8.5, -12.4), (-7.2, 8.8, -9.9), (-10.0, 8.8, -7.5), (-12.6, 8.4, -5.0), (-15.0, 7.2, -2.2), (-16.8, 5.2, .6), (-17.6, 3.6, 2.0)]      # along, upper edge, lower edge
    torn = {} if young else {"l": [(-8.8, 3.6), (-13.9, 2.7)], "r": [(-11.4, 4.2)]}      # where, how deep: her left has two, her right one
    eh = h * (.80 if young else 1)
    for n, m in (("l", 1), ("r", -1)):
        rows = list(e)
        for at, deep in torn.get(n, []):
            a, b = next((p, q) for p, q in zip(e, e[1:]) if q[0] <= at <= p[0])
            edge = lambda x, i, a=a, b=b: a[i] + (b[i] - a[i]) * (a[0] - x) / (a[0] - b[0])      # noqa: E731
            rows += [(at + .55, edge(at + .55, 1), edge(at + .55, 2)), (at, edge(at, 1), edge(at, 2) + deep), (at - .35, edge(at - .35, 1), edge(at - .35, 2) + deep * .8), (at - .6, edge(at - .6, 1), edge(at - .6, 2) + .3)]
        rows.sort()
        bone = lambda a: ("ear_" if a > -6 else "sail_") + n           # noqa: E731,B023
        fr = {"at": [m * 5.6 * h, 2.0 * h, -1.2 * h], "rot": [0, -26 * m, 0], "lopsided": True}
        k.on("ear" + n, "coat", None, "head", [(a * eh, (t + b) / 2 * eh, (.30 + .016 * (17.6 + a)) * eh, (t - b) / 2 * eh, {"bone": bone(a)}) for a, t, b in rows], **fr)
        k.on("earfold" + n, "coat", None, "head", [(a * eh, (t - .75) * eh, .62 * eh, .85 * eh, {"bone": bone(a), "x": r(m * .55 * eh)}) for a, t, b in reversed(e[1:9])], c=.3 * eh, **fr)
    k.eye([5.15 * h, .9 * h, 4.3 * h], .60 * h, .46 * h, .5 * h, glint=9)
    k.paint.pop()
    if not young:
        tusk = lambda name, s, pts: k.path(name, "ivory", [(HD[0] + y, HD[1] + z, a, a, "head", {"x": s * x, "c": r(a * .55), **m}) for x, y, z, a, m in pts], c=.5, lopsided=True)      # noqa: E731
        tusk("tusk", 1, [(4.3, -4.6, 4.8, 1.25, {}), (4.9, -8.4, 7.8, 1.2, {}), (5.6, -12.4, 11.6, 1.08, {}), (6.0, -15.3, 16.0, .90, {}), (5.8, -17.0, 20.4, .64, {}), (5.1, -17.3, 24.4, .16, {})])
        tusk("tuskstub", -1, [(4.3, -4.6, 4.8, 1.25, {}), (4.9, -8.4, 7.8, 1.2, {}), (5.3, -10.7, 9.8, 1.12, {}), (5.75, -11.5, 10.5, .55, {"tilt": -20})])
    lg = [(6.0 * f, 33.5, Z(13.5)), (6.5 * f, 22.5, Z(13.5) - 1.6), (6.4 * f, 11.0, Z(13.5) + .3), (6.4 * f, 2.6, Z(13.5)), (6.4 * f, 0, Z(13.5))]
    k.limb("fore_l", "chest", lg, [16, -44, 30], [(0, -.12, 2.4 * f, 4.4 * f, 0, -1.6), (0, .40, 4.0 * f, 5.6 * f), (0, 1.0, 3.7 * f, 4.4 * f), (1, .5, 3.2 * f, 3.5 * f), (1, 1.0, 3.05 * f, 3.2 * f), (2, .5, 2.8 * f, 2.9 * f), (2, .95, 3.2 * f, 3.3 * f), (3, .45, 3.75 * f, 3.9 * f, .2), (3, 1.0, 3.7 * f, 3.9 * f, .2)], c=1.7, glide=.30)
    lh = [(5.6 * f, 34.0, Z(-17)), (6.2 * f, 20.5, Z(-17) + 2.2), (5.9 * f, 9.0, Z(-17) - 1.7), (5.9 * f, 2.4, Z(-17)), (5.9 * f, 0, Z(-17))]
    k.limb("hind_l", "hind", lh, [-26, 46, -28], [(0, -.10, 2.6 * f, 5.2 * f, 0, -1.8), (0, .38, 4.6 * f, 6.8 * f), (0, 1.0, 3.7 * f, 4.7 * f), (1, .5, 3.1 * f, 3.7 * f), (1, 1.0, 2.75 * f, 3.1 * f), (2, .5, 2.6 * f, 2.8 * f), (2, .95, 2.95 * f, 3.2 * f), (3, .45, 3.3 * f, 3.8 * f, .2), (3, 1.0, 3.25 * f, 3.8 * f, .2)], c=1.6, glide=.26)
    for leg, q, wd, ang in (("fore_l", lg[-1], 3.75 * f, (-52, -17, 17, 52)), ("hind_l", lh[-1], 3.3 * f, (-42, 0, 42))):
        for i, a in enumerate(ang):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            k.block("%snail%d_l" % (leg[:-2], i), "nail", leg + "3", [q[0] + s * wd * .96, .95, q[2] + .2 + c * 3.8 * f], (.85 * (.55 + .45 * c), .85, .42 + .25 * abs(s)), c=0)
    k.path("tail", "coat", [(T[0][0] - 1.0, T[0][1] + 2.4, 1.2, .9, "tail0"), (T[0][0] - 3.0, T[0][1] - 1.7, 1.0, .9, "tail0"), (*T[1], .75, .7, "tail1"), (*T[2], .5, .5, "tail2"), (T[2][0] - 2, T[2][1], .4, .4, "tail2")])
    k.path("tuft", "hair", [(T[2][0] + .5, T[2][1], .4, .6, "tail2"), (T[2][0] - 3.5, T[2][1] - .1, .45, 1.2, "tail2"), (T[2][0] - 8.0, T[2][1] + .2, .15, .4, "tail2")])
    if young:
        k.path("fuzz", "hair", [(HD[0] + 8.6 * h, HD[1] - 5.5 * h, .4, .5, "head"), (HD[0] + 10.6 * h, HD[1] - 1.8 * h, 1.4, .9, "head", {"top": .3}), (HD[0] + 9.8 * h, HD[1] + 2.6 * h, 1.2, .8, "head", {"top": .3}), (HD[0] + 7.4 * h, HD[1] + 5.2 * h, .3, .4, "head")])
    paint(k, HD, h, young)
    k.coats = {"wild": {}}
    if not young:
        k.coats["ash"] = {"colors": {"coat": "#77746f", "deep": "#4c4a47", "light": "#979389", "dust": "#8d8271"}}
        k.coats["mudded"] = {"colors": {"coat": "#5f5348", "deep": "#3a312b", "light": "#7b6b5b", "dust": "#8a5f42", "mud": "#3f3229"}}
    k.life["ears_flat"] = [0, 14, 0]
    k.look = {"rim": .25, "eye_shine": .2}
    motion(k, young)
    return k


def paint(k, HD, h, young):
    hide = ["torso", "neck", "head", "brow_*", "socket_*", "chin", "trunk", "fore_*", "hind_*", "ear*", "tail"]
    k.tint("deep", .45, hide, spots={"scale": 3.2, "min": .56, "seed": 21})
    k.tint("light", .40, hide, spots={"scale": 2.4, "min": .60, "seed": 5})
    # wrinkles: lying across the trunk and the legs, hanging in folds on the flank
    k.tint("deep", .62, ["trunk"], spots={"scale": .9, "min": .54, "seed": 31, "stretch": [6, .55, 6]})
    k.tint("deep", .50, ["fore_*", "hind_*"], y=[4, 26], soft=2, spots={"scale": 1.1, "min": .58, "seed": 32, "stretch": [4, .6, 4]})
    k.tint("deep", .45, ["torso", "neck"], spots={"scale": 1.3, "min": .60, "seed": 33, "stretch": [.7, 5, .7]})
    # the red dust she throws over herself lies on top; the mud of the water-hole is on her legs
    k.tint("dust", .66, ["torso", "neck", "head", "brow_*", "tail", "trunk"], n=[0, 1, 0], nmin=.45, soft=.6)
    k.tint("dust", .34, ["torso", "neck", "head", "brow_*", "socket_*", "fore_*", "hind_*", "trunk"], y=[30, 99], soft=14)
    k.tint("dust", .40, hide, y=[26, 99], soft=10, spots={"scale": 3.6, "min": .52, "seed": 41})
    k.tint("mud", .65, ["fore_*", "hind_*"], y=[-1, 9], soft=6)
    k.tint("inner", .45, ["ear*"], spots={"scale": 2.0, "min": .48, "seed": 51})
    k.tint("inner", .55, ["trunk"], y=[-1, k.tip[0] + 5], soft=4)
    k.tint("tear", .62, ["head", "socket_*"], ball={"at": [6.0 * h, HD[0] - 1.4 * h, HD[1] + 1.9 * h], "r": [2.4, 3.4 * h, 1.5 * h]}, soft=.8, spots={"scale": .8, "min": .47, "seed": 71, "stretch": [1, 1.8, .8]})
    k.tint("deep", .8, ["head"], ball={"at": [5.6 * h, HD[0] + .9 * h, HD[1] + 4.3 * h], "r": [1.6, 1.3 * h, 1.5 * h]}, soft=.5)
    k.tint("ivory_deep", .7, ["tusk", "tuskstub"], z=[-99, HD[1] + 8.5], soft=3)
    k.tint("ivory_deep", .5, ["tusk", "tuskstub"], spots={"scale": 1.0, "min": .60, "seed": 61, "stretch": [.6, .6, 3]})


# ---- the trunk, in the side plane
def turn(a, y, z):
    a = math.radians(a)
    return y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)


def plane(k, pose, bone, point):
    """Where (y, z), a point of the standing animal that `bone` carries, is in `pose`; only what turns and moves in the side plane counts."""
    y, z = point
    for n in reversed(CHAIN[:CHAIN.index(bone) + 1]):
        q = list(pose.get(n, [])) + [0] * 6
        y, z = turn(q[0], y - k.at[n][1], z - k.at[n][2])
        y, z = y + k.at[n][1] + q[4], z + k.at[n][2] + q[5]
    return y, z


def send(k, pose, to, like, keep=.0016):
    """The bend of the six joints that brings the tip to `to` (height, forward), as near as can be to the curl `like` and
    even from joint to joint; no joint of it under the ground."""
    names = ["trunk%d" % i for i in range(N)]
    pts = [(n, (k.at[n][1], k.at[n][2])) for n in names[2:]]

    def cost(a):
        p = dict(pose, **{n: [v, 0, 0] for n, v in zip(names, a)})
        y, z = plane(k, p, names[-1], k.tip)
        c = (y - to[0]) ** 2 + (z - to[1]) ** 2
        for n, q in pts:
            c += 3 * max(0, 1.6 - plane(k, p, n, q)[0]) ** 2
        d = [u - v for u, v in zip(a, like)]
        return c + keep * sum(v * v for v in d) + keep * 2 * sum((d[i + 1] - d[i]) ** 2 for i in range(N - 1)) + .1 * sum(max(0, abs(v) - 74) ** 2 for v in a)
    a = [float(v) for v in like]
    best, st = cost(a), 16.0
    while st > .2:
        old = best
        for i in range(N):
            for ds in ((st,), (-st,), (st, -st), (-st, st)):
                b = list(a)
                for j, v in enumerate(ds):
                    if i + j < N:
                        b[i + j] += v
                c = cost(b)
                if c < best - 1e-9:
                    a, best = b, c
        if old - best < 1e-3:
            st /= 2
    out = {n: [r(v, 1), 0, 0] for n, v in zip(names, a)}
    y, z = plane(k, dict(pose, **out), names[-1], k.tip)
    k.miss = max(getattr(k, "miss", 0.0), math.hypot(y - to[0], z - to[1]))
    return out


def curl(*a):
    return {"trunk%d" % i: [v, 0, 0] for i, v in enumerate(a)}


def motion(k, young):
    q = 1.0 if not young else .62                                      # the small one does all things quicker
    ears = lambda a, n=1, at=0.0: [osc("ear_l", "ry", -a, at, n), osc("ear_r", "ry", a, at, n), osc("sail_l", "ry", -a * .9, at + .10 / n, n), osc("sail_r", "ry", a * .9, at + .10 / n, n)]      # noqa: E731
    sway = lambda a, n=1, at=0.0: [osc("trunk%d" % i, "rz", round(a * (.5 + .16 * i), 2), round(at + .07 * i, 2), n) for i in range(N)]      # noqa: E731
    tail = [osc("tail0", "rz", 9, 0, 2), osc("tail1", "rz", 12, .1, 2), osc("tail2", "rz", 14, .2, 2)]
    k.loop("stand", {}, [osc("body", "x", .5), osc("hind", "rz", 1.0, .1), osc("rib", "rx", .5, 0, 2), osc("neck1", "ry", 3, .2), osc("head", "rx", 1.4, .3)] + ears(13, 2) + sway(4) + tail + [osc("trunk4", "rx", 9, .2, 2), osc("trunk5", "rx", 14, .3, 2)], 7.5 * q)
    # hind foot into the print of the fore: the way between them is .8 of a stride, for the fore comes down a fifth after the hind
    gap = (next(l for l in k.legs if l["name"] == "fore_l")["joints"][-1][2] - next(l for l in k.legs if l["name"] == "hind_l")["joints"][-1][2]) / 16
    step = {"hind_l": 0.0, "fore_l": .20, "hind_r": .5, "fore_r": .70}
    k.gait("walk", round(gap / .8, 3), 2.05 if not young else .86, .68, 2.6, step, {"neck1": [3, 0, 0]},
           [osc("body", "y", .35, .3, 2), osc("body", "x", .8, .8), osc("body", "rz", 1.6, .8), osc("hind", "rz", 3, .8), osc("hind", "ry", 3, .04), osc("chest", "rz", -2.4, .02), osc("neck1", "rx", 2.6, .55, 2), osc("head", "rx", 2.4, .62, 2), osc("neck1", "ry", 2.5, .25)] + ears(9, 1, .1) + sway(6.5, 1, .1) + [osc("trunk%d" % i, "rx", 3.5, round(.6 + .06 * i, 2), 2) for i in range(1, N)] + tail, tuck=16)
    # haste: the same order of feet, only quicker; at least one is always down
    k.gait("run", round(gap * 1.62, 3), .82 if not young else .46, .44, 3.4, step, {"body": [1, 0, 0, 0, -1.2, 0], "neck1": [-5, 0, 0], "head": [-3, 0, 0], "ear_l": [0, -14, 0], **curl(-10, 4, 12, 14, 12, 10), "tail0": [44, 0, 0], "tail1": [-6, 0, 0]},
           [osc("body", "y", .7, .3, 2), osc("body", "x", .7, .8), osc("body", "rx", 1.4, .5, 2), osc("body", "rz", 2.2, .8), osc("hind", "rz", 3.6, .8), osc("chest", "rz", -3, .02), osc("neck1", "rx", 3.4, .55, 2), osc("head", "rx", 3, .62, 2)] + ears(12, 2, .1) + sway(8, 1, .1) + [osc("tail1", "rz", 14, .1, 2)], tuck=26)
    feed(k, young, q)
    # she has your wind: the head up, the ears out like sails, the trunk raised in a bow and its tip turning after you
    up = {"body": [-2, 0, 0, 0, .1, 0], "neck1": [-9, 0, 0], "neck2": [-7, 0, 0], "head": [-4, 0, 0], "ear_l": [0, -50, 0], "sail_l": [0, -7, 0], **curl(-40, -52, -46, -8, 44, 52), "tail0": [22, 0, 0]}
    k.loop("alert", up, [osc("trunk5", "rx", 14, 0, 3), osc("trunk4", "ry", 16, .1), osc("trunk5", "ry", 22, .2), osc("trunk1", "ry", 7), osc("head", "ry", 5, .1), osc("rib", "rx", .5, 0, 2)] + ears(5, 2), 5.0 * q, feet={"fore_l": [0, 0, 2.2], "fore_r": [0, 0, -.8]})
    threat(k, young, q)
    if young:                                                          # flat on its side, as only the young dare
        k.loop("sleep", {"body": [0, 0, 80, 0, -20, 0], "neck1": [4, -8, 0], "neck2": [2, -6, 0], "head": [6, -4, 4], **curl(6, 10, 14, 18, 20, 20), "ear_l": [0, 24, 0], "sail_l": [0, 6, 0], "ear_r": [0, -24, 0], "tail0": [6, 0, 0]}, [osc("rib", "rz", 1.2), osc("rib", "rx", .8, .1), osc("ear_l", "ry", 9, .3, 2), osc("trunk5", "rx", 8, .1)], 3.6,
               feet={"fore_l": [-.1, 1.6, 4.0], "fore_r": [.1, 5.0, -1.0], "hind_l": [-.1, 1.6, 2.0], "hind_r": [.1, 4.6, -4.0]}, attach=1)
        k.lies.append("sleep")
    else:                                                              # the old sleep on their feet, the trunk's end laid down in a coil
        s = {"body": [1.5, 0, 0, .5, -.5, 0], "neck1": [12, 0, 0], "neck2": [8, 0, 0], "head": [6, 0, 0], "jaw": [4, 0, 0], "ear_l": [0, 7, 0]}
        k.loop("sleep", {**s, **send(k, s, (1.6, k.tip[1] - 9), (-8, -4, 6, 26, 48, 60)), "tail0": [-3, 0, 0]}, [osc("rib", "rx", .8), osc("body", "x", .5, .1), osc("ear_l", "ry", -8, .2), osc("ear_r", "ry", 8, .32), osc("tail1", "rz", 5)], 9.0, feet={"hind_l": [0, 0, 1.6], "fore_r": [0, 0, 1.4]})
    # the knees go before, then the side; a jolt that runs through the ears, and the trunk is the last to lie still
    knees = {"body": [9, 0, 7, 0, -7.0, 0], "neck1": [12, 0, 0], "neck2": [6, 0, 0], "head": [10, 0, 0]}
    topple(k, {"body": [0, 0, 82, 0, -20, 0], "rib": [1, -2, 0], "chest": [2, -2, 0], "neck1": [4, -7, 0], "neck2": [3, -6, 0], "head": [4, -4, 3], "jaw": [9, 0, 0], **curl(-10, -4, 6, 12, 16, 22), "ear_l": [0, 25, 0], "sail_l": [0, 8, 0], "ear_r": [0, -24, 0], "loin": [-2, 0, 0], "tail0": [4, 0, 0]},
           {"fore_l": [-.1, 1.8, 3.0, 12], "fore_r": [.1, 6.0, -3.0, 16], "hind_l": [-.1, 1.8, -1.0, 12], "hind_r": [.1, 5.0, -5.0, 14]}, 2.8 if not young else 1.2,
           kneel={**knees, "ear_l": [0, -22, 0], **send(k, knees, (1.6, k.tip[1] + 3), (-24, -10, 6, 24, 30, 30))}, sink=-7)
    ks = k.clips["dead"]["keys"]                                       # half way over: the feet of the lower side are drawn up out of the ground
    ks.insert(2, {"t": .45, "pose": {"body": [7, 0, 36, 0, -9.0, 0], "neck1": [8, -3, 0], "neck2": [4, -3, 0], "head": [8, 0, 0], "ear_l": [0, -34, 0], "ear_r": [0, 6, 0], **curl(-26, -8, 8, 22, 26, 26)}, "feet": {"fore_l": [0, .5, 1, 6], "fore_r": [0, 6.5, -2, 10], "hind_l": [0, .5, 0, 6], "hind_r": [0, 5.0, -2, 8]}, "attach": .5})
    k.clips["dead"]["_down"] = 3

    k.track = {"prints": {"fore": ["...####...", ".########.", ".########.", "##########", "##########", "##########", "##########", ".########.", ".########.", "...####..."], "hind": ["...##...", ".######.", ".######.", "########", "########", "########", "########", ".######.", ".######.", "...##..."]}, "cell_m": .045 if not young else .018,
               "stride_m": r(gap / .8 * (k.size or 1), 2), "gauge_m": .80 if not young else .29, "order": "the hind foot into the print of the fore, so that four legs leave the track of two",
               "doc": "Round as a shield and cracked like old mud, each with a smaller one laid in it. Rain stands in them for weeks and frogs are born there."}


def feed(k, young, q):
    names = {"neck1": [15, 0, 0], "neck2": [8, 0, 0], "head": [4, 0, 0]} if young else {"neck1": [5, 0, 0], "neck2": [3, 0, 0], "head": [2, 0, 0]}
    if young:
        names["body"] = [7, 0, 0, 0, -3.2, 0]
    st = {"fore_l": [0, 0, 2.6], "fore_r": [0, 0, -1.6]}
    ahead = k.tip[1] + (7 if young else 4)
    key = lambda t, p, **more: {"t": t, "pose": {**p, **more}, "feet": st}      # noqa: E731
    down = lambda y, z, like=(-20, -10, 0, 6, 16, 26): {**names, **send(k, names, (y, z), like)}      # noqa: E731

    def mouth(rx=0.0, jaw=12.0):
        p = {**names, "head": [names["head"][0] + rx, 0, 0]}
        to = plane(k, p, "head", k.mouth)
        return {**p, **send(k, p, to, (-14, 14, 40, 56, 60, 52), .0006), "jaw": [jaw, 0, 0]}
    side = lambda p, a: {**p, "trunk0": [p["trunk0"][0], a, 0], "trunk1": [p["trunk1"][0], a, 0]}      # noqa: E731
    rest = {**names, **curl(-6, 0, 6, 12, 16, 20)}
    reach, grip, pull, m = down(3.0, ahead), down(1.2, ahead - 1), down(3.4, ahead - 7, (-10, 0, 8, 18, 34, 40)), mouth()
    half = {**names, **{n: [r(pull[n][0] * .35 + m[n][0] * .65, 1), 0, 0] for n in curl(*[0] * N)}}
    chew = lambda j: {**rest, "jaw": [j, 0, 0]}                        # noqa: E731
    k.clips["graze"] = {"cycle_s": round(6.4 * q, 2), "keys": [key(0, rest), key(.08, side(reach, 9)), key(.14, side(reach, -7)), key(.20, grip), key(.26, side(grip, 5)), key(.31, pull), key(.40, half, jaw=[6, 0, 0]), key(.48, m), key(.55, m, jaw=[4, 0, 0]), key(.64, chew(9)), key(.70, chew(1)), key(.76, chew(9)), key(.82, chew(1)), key(.88, chew(8)), key(.94, chew(1)), key(1, rest)],
                        "osc": [osc("ear_l", "ry", -11, 0, 2), osc("ear_r", "ry", 11, 0, 2), osc("tail1", "rz", 12, 0, 3)]}
    # she draws the water up and pours it into her mouth
    sip = down(.9, ahead - 1)
    pour = mouth(-14, 18)
    lift = {**names, **{n: [r(sip[n][0] * .4 + pour[n][0] * .6, 1), 0, 0] for n in curl(*[0] * N)}}
    puls = lambda p, a: {**p, "trunk4": [p["trunk4"][0] + a, 0, 0], "trunk5": [p["trunk5"][0] - 2 * a, 0, 0]}      # noqa: E731
    k.clips["drink"] = {"cycle_s": round(7.6 * q, 2), "keys": [key(0, sip), key(.10, puls(sip, 1.5)), key(.20, sip), key(.30, puls(sip, 1.5)), key(.38, sip), key(.47, lift, jaw=[8, 0, 0]), key(.56, pour), key(.64, pour, jaw=[13, 0, 0]), key(.72, pour, jaw=[18, 0, 0]), key(.80, lift, jaw=[2, 0, 0]), key(.90, reach), key(1, sip)],
                        "osc": [osc("ear_l", "ry", -10, 0, 2), osc("ear_r", "ry", 10, 0, 2), osc("tail1", "rz", 12, 0, 3)]}


def threat(k, young, q):
    """The false charge: the ears go out, she shakes her head at you, comes on four steps with all her weight and stands; then she
    goes back, step by step, without having turned her eyes from you. Everything ends where it began: the ground she takes is lent."""
    ear = {"ear_l": [0, -62, 0], "sail_l": [0, -10, 0]}
    high = {"neck1": [-10, 0, 0], "neck2": [-7, 0, 0], "head": [-6, 0, 0]}
    out = curl(-34, -30, -10, 16, 34, 30)
    tuck = curl(8, 26, 40, 44, 36, 24)
    b = lambda rx, y, z: {"body": [rx, 0, 0, 0, y, z]}                 # noqa: E731
    F = lambda fl, fr, hl, hr, up=None: {n: [0, 3.0 if n == up else 0, z] for n, z in (("fore_l", fl), ("fore_r", fr), ("hind_l", hl), ("hind_r", hr))}      # noqa: E731
    K = [(0, {}, F(0, 0, 0, 0)), (.07, {**ear, **high, **out, **b(-2, 0, -1)}, F(0, 0, 0, 0)), (.12, {**ear, **high, **out, **b(-2, 0, -1.5), "head": [-4, 14, 12]}, F(0, 0, 0, 0)), (.165, {**ear, **high, **out, **b(-2, 0, -1.5), "head": [-4, -14, -12]}, F(0, 0, 0, 0)), (.21, {**ear, **high, **tuck, **b(-1, -.4, -1)}, F(0, 0, 0, 0)),
         (.25, {**ear, **high, **tuck, **b(1, -.4, 3)}, F(5, 0, 0, 0, "fore_l")), (.285, {**ear, **high, **tuck, **b(1, -.6, 7)}, F(10, 0, 0, 6, "hind_r")), (.32, {**ear, **high, **tuck, **b(1, -.4, 10)}, F(10, 7, 0, 12, "fore_r")), (.355, {**ear, **high, **tuck, **b(2, -.8, 13)}, F(10, 14, 6, 12, "hind_l")), (.39, {**ear, **high, **tuck, **b(3, -1.2, 15)}, F(13, 14, 12, 12, "fore_l")),
         (.42, {**ear, **b(5, -1.8, 16), "neck1": [8, 0, 0], "head": [6, 0, 0], **curl(-26, -20, -12, 6, 20, 24)}, F(17, 14, 12, 12)), (.47, {**ear, **high, **out, **b(-1, -.2, 14)}, F(17, 14, 12, 12)), (.53, {**ear, **high, **out, **b(-1, 0, 14), "head": [-4, 12, 10]}, F(17, 14, 12, 12)), (.58, {**ear, **high, **out, **b(-1, 0, 14), "head": [-4, -12, -10]}, F(17, 14, 12, 12)),
         (.66, {**ear, **high, **curl(-6, 0, 8, 16, 20, 20), **b(0, 0, 13)}, F(17, 14, 12, 12)), (.705, {**ear, **b(0, -.2, 11)}, F(17, 14, 12, 6, "hind_r")), (.75, {**ear, **b(0, 0, 9)}, F(17, 7, 12, 0, "fore_r")), (.80, {"ear_l": [0, -40, 0], **b(0, -.2, 6)}, F(17, 0, 6, 0, "hind_l")), (.85, {"ear_l": [0, -28, 0], **b(0, 0, 3)}, F(8, 0, 0, 0, "fore_l")), (.90, {"ear_l": [0, -16, 0], **b(0, 0, 1)}, F(0, 0, 0, 0)), (1, {}, F(0, 0, 0, 0))]
    from monster_kit import both
    k.clips["threat"] = {"cycle_s": round(6.6 * (q + 1) / 2, 2), "keys": [{"t": t, "pose": both(p), "feet": f} for t, p, f in K]}


SPECIES = {"elephant": elephant, "elephant_young": lambda: elephant(True)}
