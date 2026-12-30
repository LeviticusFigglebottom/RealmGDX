"""The brown frog. It never walks: `walk` and `run` are leaps with a sit between them. While it sits, the body goes
back in its own frame as fast as the feet do (so it is still in the world), then the hind legs unfold, trail out behind, and are
gathered again before it lands on its hands (`leap`)."""
import math

from make_wild import Beast, osc, r

HIP, HAND = [1.25, 2.3, -2.9], [2.45, 0, 2.7]


def frog():
    k = Beast("frog", "A brown frog: a dark mask, barred thighs, a going throat; it sits, and it leaps, and there is nothing between.", .25, .165)
    k.colors.update({"skin": "#6b5c3a", "deep": "#352c1d", "light": "#8d7c50", "mask": "#231b13", "belly": "#9c9170", "moss": "#5b5f38", "iris": "#86692f", "eye": "#0c0a08", "tongue": "#a5625a"})
    k.mats.update({"skin": {"kind": "chitin", "color": "skin"}, "belly": {"kind": "chitin", "color": "belly"}, "iris": {"kind": "chitin", "color": "iris"}, "tongue": {"kind": "chitin", "color": "tongue"}})
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .12, "streak": 1, "top": .12, "under": .18, "edge": .05}
    k.bone("body", [0, 2.7, -1.2])
    k.bone("chest", [0, 3.3, 1.2], "body")
    k.bone("head", [0, 3.75, 2.7], "chest")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.45, -.1]})
    k.bones.append({"name": "tongue", "parent": "head", "on": "head", "at": [0, -.40, .6]})
    k.bone("hind", [0, 2.3, -2.5], "body")
    k.bone("throat", [0, 2.7, 3.2], "head")
    k.path("torso", "skin", [(1.35, -4.35, .55, .42, "hind"), (1.7, -3.7, 1.25, .85, "hind"), (2.25, -2.5, 1.85, 1.35, "hind"), (2.75, -1.0, 2.35, 1.70, "body"), (3.1, .4, 2.45, 1.72, "body"), (3.4, 1.7, 2.15, 1.50, "chest"), (3.65, 2.75, 1.9, 1.20, "head")], c=.62, caps=[True, True])
    k.on("head", "skin", "head", None, [(-.6, .0, 1.85, .95), (.2, .05, 2.05, .92), (1.1, -.02, 1.85, .78), (2.0, -.14, 1.30, .58), (2.65, -.22, .74, .40), (2.95, -.26, .36, .22)], at=[0, 3.75, 2.7], c=.4, dir=6)
    k.on("chin", "belly", "jaw", "head", [(-.9, -.72, 1.72, .42), (.2, -.70, 1.84, .36), (1.05, -.66, 1.66, .28), (1.95, -.62, 1.16, .22), (2.7, -.55, .48, .14)], c=.08)
    k.on("throat", "belly", "throat", "head", [(-1.2, -1.15, 1.45, .50), (-.2, -1.12, 1.62, .50), (.8, -1.0, 1.42, .40), (1.7, -.85, .90, .22)], c=.16)
    k.on("tongue", "tongue", "tongue", "head", [(-1.5, -.40, .20, .07), (1.0, -.40, .26, .07), (1.6, -.40, .36, .10)])
    # the eyes lie in the side of the skull, a third of each above its line; from each socket a low ridge runs back into the shoulder
    ex, ey, ez = 1.62, .70, .80
    k.bones.append({"name": "eye_l", "parent": "head", "on": "head", "at": [ex, ey, ez], "mirror": True})
    k.on("ridge_l", "skin", "head", "head", [(1.55, .38, .16, .14, {"x": -.42}), (1.05, .66, .34, .30, {"x": -.14}), (.45, .80, .42, .34), (-.25, .76, .40, .32, {"x": .02}), (-1.1, .58, .32, .26, {"x": .12}), (-2.0, .34, .16, .14, {"x": .18})], at=[1.40, 0, .25], c=.14)
    k.on("iris_l", "iris", "eye_l", "head", [(-.40, .0, .20, .13), (-.24, .02, .28, .22), (.24, .02, .28, .22), (.40, .0, .20, .13)], at=[ex - .07, ey - .06, ez], c=.09)
    k.on("eye_l", "eye", "eye_l", "head", [(-.27, .0, .24, .07), (-.15, .0, .28, .12), (.15, .0, .28, .12), (.27, .0, .24, .07)], at=[ex - .045, ey - .05, ez + .01], c=.06)
    k.shut = {"eye_l": [0, 0, 0, -.50, -.10, 0], "eye_r": [0, 0, 0, .50, -.10, 0]}
    # hands turned in, elbows out
    J = [[1.65, 3.0, 1.75], [2.75, 2.0, 1.25], [2.35, .45, 2.2], [HAND[0], 0, HAND[2]]]
    k.leg("fore_l", "chest", J, [30, -62], 0, axis=[.75, 0, .66])
    a = .48
    k.tube("forea_l", "skin", None, [[1.35, 3.0, 1.75, a, a * 1.1], [J[1][0], J[1][1], J[1][2], a * .85, a * .85], [J[2][0], J[2][1], J[2][2], a * .60, a * .60]], bones=["fore_l0", "fore_l0", "fore_l1"])
    x, z = J[2][0], J[2][2]
    k.tube("forep_l", "skin", "fore_l2", [[x + .02, .52, z - .15, .30, .26], [x, .14, z + .45, .40, .13]])
    for i, (dx, dz) in enumerate(((-.95, .35), (-.5, 1.05), (.2, 1.25), (.85, .75))):
        k.tube("foret%d_l" % i, "skin", "fore_l2", [[x + dx * .2, .15, z + .3 + dz * .2, .15, .11], [x + dx, .07, z + .35 + dz, .10, .07]], caps=[False, True])
    # the hind leg folded in three: thigh out and forward, shin back along it, the long foot forward again
    hx, hy, hz = HIP[0], HIP[1], HIP[2]
    H = [[hx, hy, hz], [hx + 2.35, 2.45, hz + 3.5], [hx + 1.35, .62, hz - .55], [hx + 2.0, 0, hz + 3.3]]
    k.leg("hind_l", "hind", H, [-250, 445, 0], 0, axis=[.92, 0, -.38])
    t = .80
    mid = lambda p, q, u: [p[i] + (q[i] - p[i]) * u for i in range(3)]      # noqa: E731
    k.tube("hinda_l", "skin", "hind_l0", [H[0] + [t * .8, t], mid(H[0], H[1], .35) + [t * .92, t * 1.15], mid(H[0], H[1], .75) + [t * .72, t * .82], H[1] + [t * .54, t * .56]], up=[0, 1, 0])
    k.tube("hindb_l", "skin", "hind_l1", [mid(H[1], H[2], -.05) + [t * .44, t * .48], mid(H[1], H[2], .3) + [t * .62, t * .66], mid(H[1], H[2], .7) + [t * .44, t * .46], mid(H[1], H[2], 1.02) + [t * .34, t * .34]], up=[0, 1, 0])
    A, S = H[2], H[3]
    F = lambda u, s, y: [A[0] + (S[0] - A[0]) * u + s, y, A[2] + (S[2] - A[2]) * u]      # noqa: E731
    k.tube("hindc_l", "skin", "hind_l2", [F(-.06, 0, .56) + [.30, .30], F(.30, 0, .32) + [.32, .26], F(.52, 0, .16) + [.46, .15]], up=[0, 1, 0])
    k.tube("web_l", "belly", "hind_l2", [F(.48, 0, .12) + [.42, .05], F(.78, .05, .07) + [.88, .035]], up=[0, 1, 0])
    for i, (s, u) in enumerate(((-.85, .82), (-.35, 1.02), (.25, 1.16), (.95, .92))):
        k.tube("hindt%d_l" % i, "skin", "hind_l2", [F(.48, s * .35, .15) + [.15, .12], F(u, s, .07) + [.09, .06]], caps=[False, True], up=[0, 1, 0])
    body = ["torso", "head", "ridge_*"]
    limbs = ["hinda_*", "hindb_*", "forea_*"]
    k.tint("belly", .95, ["torso"], n=[0, -1, 0], nmin=.12, soft=.4)
    k.tint("belly", .7, ["head"], space="part", y=[-9, -.42], soft=.2)
    k.tint("light", .6, body + limbs, spots={"scale": .7, "min": .56, "seed": 6})
    k.tint("moss", .6, body, spots={"scale": 1.3, "min": .52, "seed": 13})
    k.tint("deep", .8, ["torso"], y=[2.2, 9], spots={"scale": .75, "min": .60, "seed": 3})
    k.tint("deep", .85, ["hinda_*", "hindb_*", "hindc_*", "forea_*"], spots={"scale": .62, "min": .54, "seed": 9, "stretch": [2.4, 2.4, .55]})          # bars
    k.tint("light", .9, ["torso"], ax=[1.15, 1.55], n=[0, 1, 0], nmin=.35, z=[-3.4, 3])                                  # the two folds down the back
    k.tint("mask", .95, ["head"], space="part", ax=[1.35, 9], y=[-.30, .62], z=[-.9, .9], soft=.15)
    k.tint("mask", .8, ["head"], space="part", ax=[.6, 9], y=[-.25, .10], z=[.9, 2.7], soft=.1)
    k.tint("light", .9, ["head"], space="part", y=[-.52, -.30], soft=.1)
    k.coats = {"brown": {}, "olive": {"colors": {"skin": "#4e4f30", "light": "#706f48", "deep": "#2c2e1a", "moss": "#474f2c"}}, "russet": {"colors": {"skin": "#604331", "light": "#7d6049", "deep": "#35241b", "moss": "#6a4f33"}}}
    k.tint("belly", .5, ["foret*", "hindt*"], spots={"scale": .5, "min": .6, "seed": 5})
    k.life = {"body": "body", "head": "head", "look": [["head", .5, .5, 0]]}
    k.look = {"rim": .5, "eye_shine": .5}
    motion(k)
    return k


THROAT = [osc("throat", "y", .16, 0, 7), osc("chest", "rx", .5, 0, 1)]


def both(**legs):
    out = {}
    for n, v in legs.items():
        v = list(v)
        out[n + "_l"] = v
        out[n + "_r"] = [-v[0], *v[1:]]
    return out


def leap(k, name, stride, cycle, D, push, high, trail):
    """stride in metres of the model; D: how much of the cycle it sits; push: how far the body goes before the toes leave the ground;
    high: the top of the arc; trail: how far behind the feet are drawn out."""
    S, P, early = stride * 16, .10, .05                                # the push; the hands land and leave so much before the feet
    ease = lambda u: (lambda q: q * q * (3 - 2 * q))(min(1, max(0, u)))          # noqa: E731
    ts = sorted({0, .04, .09, .15, D - P, D - P * .66, D - early, D - P * .25, D, 1 - early} | {D + (1 - D) * i / 9 for i in range(1, 10)})
    ts = [ts[0]] + [t for i, t in enumerate(ts) if i and t - ts[i - 1] > .004]
    if ts[-1] < 1:
        ts[-1] = 1

    def frame(t, contact):                                            # where the gait puts a foot by itself, in the air as well
        s, Ln = (t - contact) % 1, S * D
        if s < D:
            return (.5 - s / D) * Ln
        u, m = (s - D) / (1 - D), -.55 * (1 - D) / D
        return Ln * ((2 * u ** 3 - 3 * u * u + 1) * -.5 + (u ** 3 - 2 * u * u + u) * m + (-2 * u ** 3 + 3 * u * u) * .5 + (u ** 3 - u * u) * m)
    keys = []
    for t in ts:
        land = max(0, 1 - t / .15) if t < .15 else 0                    # it gives as it lands
        u = (t - D) / (1 - D)
        if t <= D - P:
            Z, Y, rx = 0, -.75 * math.sin(math.pi * min(1, t / .15)), 5 * land
        elif t < D:
            q = (t - D + P) / P
            Z, Y, rx = push * q ** 1.7, 2.6 * q ** 1.4 - .5 * math.sin(math.pi * q), -9 * math.sin(math.pi * q * .5)
        else:
            Z, Y, rx = push + (S - push) * u, 2.6 * (1 - u) + high * 4 * u * (1 - u), -9 + 32 * ease(u / .7) - 18 * ease((u - .7) / .3)
        z = .5 * S * D + Z - S * t
        feet = {}
        # hind: planted, then drawn out behind, then gathered under
        if t >= D:
            g = ease((u - .38) / .44)
            back = -(push + (trail - push) * ease(u / .28)) * (1 - g)
            lift = (-2.6 * (1 - ease(u / .3)) - .2 * ease(u / .3)) * (1 - g)
            if u >= .999:
                back = lift = 0
            y = max(0, Y + lift) if u < .999 else 0
            pitch = (84 + 64 * ease(u / .25)) * (1 - ease((u - .34) / .40))
            feet["hind"] = [r(-.9 * ease(u / .3) * (1 - ease((u - .3) / .2)) + 2.0 * math.sin(math.pi * min(1, max(0, (u - .36) / .6))), 2), r(y, 2), r(z + back - (frame(t, 0) if t < .999 else .5 * S * D), 2), r(pitch, 1)]
        else:
            q = max(0, (t - D + P) / P)
            feet["hind"] = [0, 0, 0, r(84 * q ** 1.1, 1)]
        # fore: laid back along the flanks, then out before it
        on = (t - (1 - early)) % 1
        if t > D - early + 1e-6 and t < 1 - early - 1e-6:
            v = (t - D + early) / (1 - D)
            q = ease((v - .45) / .5)
            zb = -2.8 * (1 - q) + 1.4 * q
            feet["fore"] = [-.5 * (1 - q), r(max(0, Y - .4 + 1.0 * (1 - q)), 2), r(z + zb - (frame(t, 1 - early) + S * early), 2), r(70 * (1 - q), 1)]
        else:
            feet["fore"] = [0, 0, 0, 0]
        del on
        keys.append({"t": r(t, 4), "pose": {"body": [r(rx, 2), 0, 0, 0, r(Y, 2), r(z, 2)], "head": [r(-.5 * rx, 2), 0, 0]}, "feet": both(**feet)})
    k.clips[name] = {"stride": r(stride, 3), "cycle_s": cycle, "even": True, "feet": both(fore=[0, 0, r(S * early, 3)]), "legs": {"duty": D, "lift": 0, "tuck": 0, "contact": {"hind_l": 0, "hind_r": 0, "fore_l": 1 - early, "fore_r": 1 - early}}, "osc": [osc("throat", "y", .16, 0, max(3, round(cycle * 4)))], "keys": keys}
    within(k, name, lambda leg, t: t > D + 1e-6 if leg.startswith("hind") else D - early + 1e-6 < t < 1 - early - 1e-6)


def within(k, name, free):
    """What a foot in the air is asked for and the leg cannot give is taken off the key again. free(leg, t): may this foot be moved?"""
    import pymodel as pm
    np = pm.np
    c = k.clips[name]
    for _ in range(6):
        mo = pm.Motion(k.spec())
        for q in c["keys"]:
            t = min(q["t"], .9999)
            if q["t"] >= 1:
                continue
            foot = mo._gather(name, t)[2]
            X = mo.pose(name, t) / mo.size
            for j, g in enumerate(mo.legs):
                if not free(g["name"], t):
                    continue
                x = X[g["ids"][-1]]
                if c.get("attach"):
                    b = X[g["p"]]
                    rh = g["rest"] - g["sole"] - sum(g["segs"])
                    want = b[:, 3] * 16 + b[:, :3] @ (g["hip"] + g["rest"] - rh + foot[j])
                    off = b[:, :3].T @ (x[:, 3] * 16 + x[:, :3] @ g["sole"] - want)
                else:
                    off = x[:, 3] * 16 + x[:, :3] @ g["sole"] - (g["rest"] + foot[j])
                if np.linalg.norm(off) > .05:
                    v = (list(q["feet"][g["name"]]) + [0])[:4]
                    q["feet"][g["name"]] = [r(v[i] + float(off[i]), 2) for i in range(3)] + [v[3]]
    if c["keys"][-1]["t"] == 1 and c.get("attach"):
        c["keys"][-1]["feet"] = {n: list(v) for n, v in c["keys"][0]["feet"].items()}


def motion(k):
    k.loop("stand", {}, THROAT + [osc("body", "y", .05, 0, 1)], 2.4)
    leap(k, "walk", 1.10, 1.25, .66, 6.5, 3.2, 12.5)
    leap(k, "run", 2.30, .78, .48, 8.0, 7.0, 14.5)
    # a fly: it turns, leans, the tongue is out and back, and the eyes press it down
    aim = {"body": [6, 8, 0, 0, -.1, .4], "head": [-6, 10, 0]}
    gulp = {"eye_l": [0, 0, 0, -.36, -.12, 0], "eye_r": [0, 0, 0, .36, -.12, 0]}
    k.clips["graze"] = {"cycle_s": 3.4, "osc": [osc("throat", "y", .12, 0, 9)], "keys": [{"t": 0}, {"t": .26}, {"t": .34, "pose": aim}, {"t": .50, "pose": aim}, {"t": .525, "pose": {**aim, "body": [9, 8, 0, 0, 0, 1.3], "head": [-12, 10, 0], "jaw": [30, 0, 0], "tongue": [2, 0, 0, 0, 0, 3.6]}}, {"t": .555, "pose": {**aim, "head": [-6, 10, 0], "jaw": [16, 0, 0]}},
                                                                  {"t": .58, "pose": aim}, {"t": .64, "pose": {**aim, **gulp}}, {"t": .69, "pose": aim}, {"t": .74, "pose": {**aim, **gulp}}, {"t": .80, "pose": aim}, {"t": .92}, {"t": 1}]}
    k.loop("alert", {"body": [17, 0, 0, 0, -1.05, 0], "chest": [5, 0, 0], "head": [-9, 0, 0], "eye_l": [0, 0, 0, -.02, -.04, 0], "eye_r": [0, 0, 0, .02, -.04, 0]}, [osc("throat", "y", .05, 0, 9)], 1.6, feet=both(fore=[.7, 0, .5]))          # it is a leaf
    k.loop("sleep", {"body": [15, 0, 0, 0, -1.0, 0], "chest": [4, 0, 0], "head": [4, 0, 0]}, [osc("throat", "y", .08, 0, 2), osc("chest", "rx", .7)], 5.0, feet=both(fore=[-.3, 0, -.5]))
    k.lies.append("sleep")
    # the stroke: heels to the rump, kicked out, a long glide
    sink = -4.98
    lie = {"body": [-3, 0, 0, 0, sink, 0], "chest": [-12, 0, 0], "head": [2, 0, 0]}

    def stroke(t, z, y, x, p, fz, fx, surge):
        return {"t": t, "pose": {"body": [0, 0, 0, 0, 0, surge]}, "feet": both(hind=[x, y, z, p], fore=[fx, 1.0, fz, 40])}
    k.clips["swim"] = {"stride": 1.5, "cycle_s": 1.15, "attach": 1, "pose": lie, "osc": [osc("throat", "y", .10, 0, 4)], "legs": {"duty": 0, "lift": 0, "tuck": 0, "contact": {}},
                       "keys": [stroke(0, -11, -1.6, -1.4, 150, -2.4, -.6, .8), stroke(.26, -10.6, -1.5, -1.4, 150, -2.2, -.6, .5), stroke(.38, -5.5, -2.8, 1.8, 95, -1.3, 0, -.3), stroke(.52, -1.2, -1.6, 1.4, 40, -.4, .3, -.9), stroke(.60, -1.4, -1.6, 1.9, 34, .3, .5, -1.0), stroke(.72, -7.5, -3.0, 2.4, 95, -1.2, .3, -.1), stroke(.84, -11.4, -1.7, -.6, 146, -2.4, -.4, .8), stroke(1, -11, -1.6, -1.4, 150, -2.4, -.6, .8)]}
    k.under["swim"] = True
    within(k, "swim", lambda leg, t: True)
    # on its back, white, the thighs fallen open
    k.own_death = True
    limp = lambda u: both(fore=[.4 * u, .6 * u, -.4 * u, 30 * u], hind=[.6 * u, .6 * u, -5.2 * u, 70 * u])      # noqa: E731
    down = {"body": [-8, 0, 176, 0, .2, 0], "chest": [-5, 0, 0], "head": [-8, 5, 0], "jaw": [7, 0, 0]}
    k.once("dead", [(0,), (.18, {"body": [-14, 0, 24, 0, 1.0, 0], "jaw": [14, 0, 0]}, limp(.2)), (.32, {**down, "body": [-8, 0, 96, 0, 1.6, 0]}, limp(.6)), (.46, down, limp(.7)), (.56, down, limp(1.1)), (.64, down, limp(.85)), (.72, down, limp(1.08)), (.84, down, limp(1)), (1, down, limp(1))], 1.2)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#.#.#", ".###."], "hind": ["#..#.#", ".####.", "..##..", "..#..."]}, "cell_m": .004, "stride_m": 1.10, "gauge_m": .42, "order": "all four together, two small hands between two long feet, and then bare mud for the length of an arm", "doc": "Four prints and a wet place where a belly sat. The next four are over there."}


SPECIES = {"frog": frog}
