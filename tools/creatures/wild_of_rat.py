"""The rat: sleek, low and quick. Its back is one long low line from nose to rump, never a hoop; it goes in a flat scuttle with the
tail carried clear of the ground, stops dead with a fore foot in the air (`alert`), sits up and washes its face (`wash`), tries the air
(`sniff`). The clips `wash` and `sniff` are asked for by name in game/actors/critters/rat_pack.gd, and data/themes/fantasy/lands/
fauna_creatures/wild_lizard.json is this beast in the colours coat, deep, light, points, skin, inner and bare: keep those names."""
from make_wild import Beast, about, bring, osc, topple, where


def rat(young=False):
    if young:
        k = Beast("rat_young", "A young rat: a big blunt head, round ears, a short tail, all in a hurry.", .125, .27)
        ln, hd, tl, er, lg = .80, 1.16, .66, 1.12, .92
    else:
        k = Beast("rat", "A rat: sleek, low and long, a naked tail as long as itself, quick hands.", .125, .42)
        ln, hd, tl, er, lg = 1, 1, 1, 1, 1
    k.colors.update({"coat": "#55463a", "deep": "#352b24", "light": "#7a6856", "pale": "#93877a", "points": "#8d6f64", "skin": "#8f675e", "inner": "#94706a", "bare": "#7f6259"})
    if young:
        k.colors.update({"coat": "#5c5148", "deep": "#40372f", "light": "#7f7264", "pale": "#a09589"})
    k.mats.update({"skin": {"kind": "matte", "color": "skin"}, "paw": {"kind": "matte", "color": "points"}, "bare": {"kind": "matte", "color": "bare"}, "ear": {"kind": "matte", "color": "inner"}, "whisk": {"kind": "matte", "color": "light"}})
    k.finish["coat"] = {"grain": .16, "streak": 5, "top": .10, "under": .20, "edge": .06}
    Z = lambda z: round(z * ln, 3)                                    # noqa: E731
    Y = lambda y: round(y - 1.5 * (1 - lg), 3)                        # noqa: E731
    T = [(1.55, -3.3), (1.15, -4.9), (.85, -6.6), (.65, -8.3), (.5, -10.0)]
    T = [(Y(y) if i == 0 else y, Z(-3.3) + (z + 3.3) * tl) for i, (y, z) in enumerate(T)]
    hy, hz = Y(2.05), Z(3.35)
    k.frame4([(Y(2.0), Z(-2.1)), (Y(2.15), Z(-1.1)), (Y(2.15), 0), (Y(2.05), Z(.9)), (Y(1.95), Z(1.7))], [(Y(2.0), Z(2.4)), (Y(2.05), Z(2.9))], (hy, hz), (-.38 * hd, .3 * hd), (.55 * hd, .52 * hd, -.15 * hd), T)
    k.path("torso", "coat", [(Y(1.5), Z(-3.5), .42, .42, "hind"), (Y(1.7), Z(-2.9), .98, .92, "hind"), (Y(1.9), Z(-1.7), 1.22, 1.20, "hind"), (Y(1.95), Z(-.2), 1.15, 1.16, "body"), (Y(1.9), Z(1.2), .98, 1.02, "rib"), (Y(1.95), Z(2.3), .80, .84, "chest"), (Y(2.04), Z(3.05), .68, .70, "neck2")], c=.42, caps=[True, False])
    h = hd
    k.on("head", "coat", "head", None, [(-.55 * h, .02, .60 * h, .58 * h), (.05 * h, .06, .74 * h, .72 * h), (.85 * h, -.02, .62 * h, .60 * h), (1.7 * h, -.16 * h, .40 * h, .38 * h), (2.45 * h, -.27 * h, .20 * h, .20 * h)], at=[0, hy, hz], c=.26 * h, dir=-9)
    k.on("chin", "coat", "jaw", "head", [(.35 * h, -.52 * h, .42 * h, .17 * h), (1.95 * h, -.50 * h, .15 * h, .09 * h)])
    k.on("nose", "skin", "head", "head", [(2.38 * h, -.22 * h, .15 * h, .12 * h), (2.62 * h, -.27 * h, .10 * h, .07 * h)])
    k.on("ear_l", "ear", "ear_l", "head", [(-.1, 0, .22 * er, .08), (.34 * er, 0, .40 * er, .07), (.72 * er, 0, .20 * er, .05)], at=[.52 * h, .5 * h, -.1 * h], dir=112, rot=[0, 0, -34])
    k.eye([.62 * h, .22 * h, .95 * h], .15 * h, .15 * h, .08 * h, glint=0)
    for i, (dy, dz) in enumerate(((.18, .15), (-.18, -.25))):
        k.tube("whisk%d_l" % i, "whisk", "head", [[.22 * h, -.2 * h, 2.1 * h, .025, .025], [1.15 * h, (-.2 + dy) * h, (2.15 + dz) * h, .012, .012]], on="head", caps=[False, False])
    F = [(.68, 1.7 * lg, Z(1.75)), (.86, 1.0 * lg, Z(1.75) - .62 * lg), (.80, .32 * lg, Z(1.75) - .1 * lg), (.80, 0, Z(1.75) + .14)]
    k.limb("fore_l", "chest", F, [26, -70], [(0, -.2, .28, .42), (0, 1.0, .24, .27), (1, 1.0, .15, .16)], c=0, glide=.3)
    H = [(.80, 1.95 * lg, Z(-1.8)), (1.12, 1.2 * lg, Z(-1.8) + .95 * lg), (.98, .36 * lg, Z(-1.8) - .62 * lg), (.98, 0, Z(-1.8) + .05)]
    k.limb("hind_l", "hind", H, [-38, 74], [(0, -.2, .42, .72), (0, .45, .52, .82, -.05), (0, 1.0, .34, .44), (1, 1.0, .17, .20)], c=0, glide=.25)
    for n, J, a, b in (("fore", F, .18, .50), ("hind", H, .68, .62)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "paw", n + "_l2", [(z - a, x, .15, .15, .15), (z + b * .35, x, .11, .24, .11), (z + b, x, .06, .29, .06)])
    k.path("tail", "bare", [(T[0][0] - .02, T[0][1] + .1, .30, .28, "tail0"), (T[1][0], T[1][1], .22, .22, "tail1"), (T[2][0], T[2][1], .18, .18, "tail2"), (T[3][0], T[3][1], .15, .15, "tail3"), (T[4][0], T[4][1], .11, .11, "tail4"), (.42, T[4][1] - 1.6 * tl, .04, .04, "tail4")])
    k.tint("deep", .6, ["torso", "head"], n=[0, 1, 0], nmin=.5, ax=[0, .7], soft=.45)
    k.tint("light", .4, ["torso", "head", "hind_*", "fore_*"], spots={"scale": .8, "min": .60, "seed": 6, "stretch": [1, 1, .5]})
    k.tint("deep", .35, ["torso", "hind_*"], spots={"scale": .6, "min": .62, "seed": 15, "stretch": [1, 1, .5]})
    k.tint("pale", .8, ["torso"], n=[0, -1, 0], nmin=.2, soft=.4)
    k.tint("pale", .6, ["chin"])
    k.tint("skin", .6, ["head"], space="part", z=[2.2 * h, 9], soft=.2)
    k.tint("deep", .45, ["tail"], n=[0, 1, 0], nmin=.3)
    if not young:
        k.coats = {"wild": {}, "grey": {"colors": {"coat": "#56565a", "deep": "#37373c", "light": "#77777a", "pale": "#96949a"}}, "black": {"colors": {"coat": "#2b2829", "deep": "#1b191b", "light": "#433e3e", "pale": "#4f494a", "points": "#6b5550", "bare": "#584844", "inner": "#6d5551"}}}
    else:
        k.coats = {"wild": {}, "grey": {"colors": {"coat": "#5f6064", "deep": "#424247", "light": "#808084", "pale": "#a0a0a4"}}, "black": {"colors": {"coat": "#322f30", "deep": "#211f21", "light": "#4a4545", "pale": "#575152"}}}
    k.look = {"rim": .25, "eye_shine": .3}
    k.life["tail_stream"] = .4
    motion(k, young, ln, lg, hd, tl, F, H, hy, hz)
    return k


def motion(k, young, ln, lg, hd, tl, F, H, hy, hz):
    hip = (H[0][1], H[0][2])
    tails = ["tail0", "tail1", "tail2", "tail3", "tail4"]
    nose = [osc("head", "rx", 2.2, 0, 6)]
    k.loop("stand", {}, [osc("chest", "rx", .8, 0, 4), osc("head", "ry", 7, .1), osc("neck1", "ry", 5, .15), osc("tail2", "ry", 6), osc("tail4", "ry", 8, .2)] + nose, 2.4)
    # flat and level: the feet are quick and the back does not know of it
    lat = {"hind_l": 0, "fore_l": .24, "hind_r": .5, "fore_r": .74}
    k.gait("walk", .30 * lg, .24, .52, .42, lat, {"body": [0, 0, 0, 0, -.12, 0], "neck1": [4, 0, 0], "head": [-3, 0, 0], "tail0": [7, 0, 0], "tail1": [3, 0, 0]},
           [osc("hind", "ry", 5, .05), osc("chest", "ry", -4, .05), osc("head", "ry", 3, .1), osc("body", "y", .05, .1, 2), osc("tail0", "ry", -6, .15), osc("tail2", "ry", -8, .35), osc("tail4", "ry", -9, .55)], tuck=34)
    # bolting: hind feet nearly together past the fore ones, back drawn and let out like a spring laid flat
    k.gait("run", .74 * lg, .19, .30, .42, {"hind_l": 0, "hind_r": .07, "fore_l": .46, "fore_r": .56}, {"body": [0, 0, 0, 0, .10, 0], "neck1": [2, 0, 0], "head": [-3, 0, 0], "tail0": [20, 0, 0], "tail1": [-1, 0, 0], "tail2": [-5, 0, 0], "tail3": [-3, 0, 0]},
           [osc("body", "y", .28, .82), osc("body", "rx", 5, .5), osc("hind", "rx", -13, .90), osc("loin", "rx", -9, .90), osc("rib", "rx", 7, .86), osc("chest", "rx", 8, .86), osc("neck1", "rx", -8, .84), osc("tail0", "rx", 21, .90), osc("tail2", "rx", 5, .15), osc("tail4", "rx", 7, .3)], tuck=42)
    # stopped dead: flat to the ground, one hand not yet put down
    k.loop("alert", {"body": [0, 0, 0, 0, -.35, 0], "neck1": [-5, 0, 0], "neck2": [-4, 0, 0], "head": [7, 0, 0], "ear_l": [0, 16, 0], "ear_r": [0, -16, 0], "tail0": [4, 0, 0]}, [osc("chest", "rx", .7, 0, 8), osc("head", "rx", .8, 0, 8), osc("tail4", "ry", 5)], 2.2,
           feet={"fore_r": [.05, .75, .35, 50]})
    k.loop("sniff", {"body": [-5, 0, 0, 0, .05, 0], "neck1": [-14, 0, 0], "neck2": [-8, 0, 0], "head": [2, 0, 0], "tail0": [6, 0, 0]}, [osc("head", "rx", 4, 0, 4), osc("head", "ry", 13), osc("neck1", "ry", 8, .05), osc("chest", "rx", 1, 0, 4)], 1.4)
    k.loop("graze", {"body": [4, 0, 0, 0, -.25, 0], "neck1": [12, 0, 0], "head": [10, 0, 0]}, [osc("jaw", "rx", 6, 0, 6), osc("head", "rx", 1.6, 0, 6), osc("head", "ry", 5), osc("tail3", "ry", 8)], 1.6)
    bring(k, "graze", "head", (0, hy - .72 * hd, hz + 2.3 * hd), .16, {"neck1": 14, "neck2": 8}, least=-2)
    k.loop("drink", {"body": [4, 0, 0, 0, -.25, .1], "neck1": [12, 0, 0], "head": [2, 0, 0]}, [osc("jaw", "rx", 4, 0, 6), osc("head", "rx", 1, 0, 6), osc("tail4", "ry", 6)], 1.4)
    bring(k, "drink", "head", (0, hy - .72 * hd, hz + 2.3 * hd), .12, {"neck1": 14, "neck2": 8}, least=-2)

    # up on its haunches: both hands over the ears, down along the nose, and again; then one side by itself
    sit = {"body": about(k, hip, -56, -.40 * lg, .1), "hind": [-8, 0, 0], "loin": [4, 0, 0], "rib": [10, 0, 0], "chest": [14, 0, 0], "neck1": [22, 0, 0], "neck2": [16, 0, 0], "head": [32, 0, 0], "tail0": [51, 0, 0], "tail1": [7, 0, 0], "tail2": [4, 0, 0]}

    def hands(pose, l, r):
        """Where the hands go to be at height, along (the head's own measure) on each side of the face."""
        o = {}
        for n, s, (u, v) in (("fore_l", 1, l), ("fore_r", -1, r)):
            m = where(k, pose, "head", (s * .50 * hd, hy + u * hd, hz + v * hd))
            o[n] = [round(m[0] - s * F[-1][0], 2), round(m[1] - .12, 2), round(m[2] - F[-1][2] + .05, 2), 40]
        return o
    ks = []
    for t, dip, yaw, l, r in ((0, 0, 0, (-.5, 2.2), (-.5, 2.2)), (.10, 16, 0, (.45, .5), (.45, .5)), (.24, 2, 0, (-.45, 2.2), (-.45, 2.2)), (.34, 16, 0, (.45, .4), (.45, .4)), (.48, 0, 0, (-.5, 2.2), (-.5, 2.2)),
                              (.58, 13, 16, (.5, .2), (-.5, 1.9)), (.70, 2, 6, (-.4, 2.1), (-.5, 2.1)), (.80, 13, -16, (-.5, 1.9), (.5, .2)), (.92, 2, -4, (-.5, 2.1), (-.4, 2.1)), (1, 0, 0, (-.5, 2.2), (-.5, 2.2))):
        q = {b: list(v) for b, v in sit.items()}
        q["head"] = [q["head"][0] + dip, yaw, yaw * .5]
        ks.append({"t": t, "pose": q, "feet": dict(hands(q, l, r), hind_l=[.12, 0, .3], hind_r=[-.12, 0, .3])})
    k.clips["wash"] = {"cycle_s": 2.4, "keys": ks}
    T = 1 if not young else .9
    k.loop("sleep", {"body": [0, 0, 8, 0, -1.0, 0], "rib": [4, 16, 0], "chest": [12, 20, 0], "neck1": [18, 24, 0], "neck2": [8, 18, 0], "head": [10, 20, 0], "loin": [-4, -14, 0], "hind": [-6, -18, 0], "tail0": [-4, -46 * T, 0], "tail1": [2, -48 * T, 0], "tail2": [3, -44 * T, 0], "tail3": [0, -36 * T, 0], "tail4": [0, -30 * T, 0]},
           [osc("rib", "rx", 1.8, 0, 2), osc("chest", "rx", 1.4, .05, 2)], 4.0, feet={"fore_l": [-.1, .7, .5, 20], "fore_r": [.1, .7, .5, 20], "hind_l": [0, .8, .4, 0], "hind_r": [0, .8, .4, 0]}, attach=1)
    k.lies.append("sleep")
    # on its side, and the tail in a loose curve
    lay = {"body": [0, 0, 82, 0, -1.1, 0], "chest": [2, 0, 0], "neck1": [-4, 0, 4], "neck2": [-2, 0, 2], "head": [2, 0, 5], "jaw": [9, 0, 0], "tail0": [16, 8, 0], "tail1": [20, 1, 0], "tail2": [22, 0, 0], "tail3": [-14, 0, 0], "tail4": [-24, 0, 0]}
    topple(k, lay, {"fore_l": [-.1, .25, -.25, 40], "fore_r": [.5, .25, .1, 40], "hind_l": [-.1, .25, -.55, 40], "hind_r": [.5, .15, -.25, 40]}, .7, sink=-.9)
    k.track = {"prints": {"fore": ["#.#", ".#."], "hind": ["#.#.#", ".###.", "..#.."]}, "cell_m": .005 if not young else .0035, "stride_m": .12 if not young else .07, "gauge_m": .045 if not young else .03, "order": "small hands before long feet, close along the foot of a wall, a thin line of the tail only where it stopped",
               "doc": "Little hands, all along the wall and never across the floor; where the line of the tail shows, there it sat and listened."}


SPECIES = {"rat": rat, "rat_young": lambda: rat(True)}
