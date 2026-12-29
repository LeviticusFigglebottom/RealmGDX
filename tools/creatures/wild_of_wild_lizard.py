"""The lizard of the hot rocks, a span and a half long and more than half of that tail. Flat, wide in the belly, a wedge of a head, elbows
and knees out to the sides, long thin toes. It crawls with a bend in it, and in a run the bend goes through all of it to the end of the
tail. `bask`: flat on the stone, the hands turned up. `threat`: push-ups at a rival, three and a rest, with the throat let down (bone
`fan`, folded up along the jaw in every other clip). In `dead` it is on its back, the tail off to the side."""
from make_wild import Beast, osc

TAIL = [(1.0, -2.5), (.92, -3.9), (.80, -5.3), (.68, -6.7), (.56, -8.1), (.45, -9.5), (.36, -10.9)]
FOLD = .74                                                             # how far up in the neck the throat lies when it is put away


def wild_lizard():
    k = Beast("wild_lizard", "A lizard of the hot rocks: flat and wide, elbows out, a wedge of a head, a tail longer than the rest of it.", .167, .3)
    k.colors.update({"skin": "#5d5f40", "deep": "#36382a", "light": "#7b7756", "belly": "#a39c7c", "bar": "#44452f", "horn": "#6e6a50", "claw": "#2b2822", "fan": "#81492f", "fanlow": "#5a3226", "mouth": "#84605a", "eye": "#14100b"})
    k.colors["coat"] = k.colors["skin"]
    k.mats.update({"skin": {"kind": "scale", "color": "skin"}, "horn": {"kind": "matte", "color": "horn"}, "claw": {"kind": "matte", "color": "claw"}, "fan": {"kind": "matte", "color": "fan"}, "mouth": {"kind": "matte", "color": "mouth"}})
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .14, "streak": 1, "top": .09, "under": .18, "edge": .05}
    k.frame4([(1.05, -1.8), (1.05, -.9), (1.05, 0), (1.05, .9), (1.08, 1.8)], [(1.15, 2.5), (1.2, 2.9)], (1.25, 3.2), (-.16, .25), (.8, .3, -.2), TAIL)
    k.bones = [b for b in k.bones if b["name"] != "ear_l"]
    for q in ("ears", "ears_flat"):
        k.life.pop(q, None)
    k.life["tail_stream"] = 0
    k.path("torso", "skin", [(1.0, -2.7, .62, .56, "hind"), (1.05, -1.9, .92, .66, "hind"), (1.05, -.9, 1.18, .72, "loin"), (1.05, .1, 1.26, .74, "body"), (1.06, 1.1, 1.12, .70, "rib"), (1.10, 1.9, .92, .64, "chest"), (1.16, 2.5, .66, .52, "neck1"), (1.22, 3.0, .64, .50, "head")], c=.34, caps=[True, False])
    k.on("head", "skin", "head", None, [(-.3, .02, .72, .46), (.25, .08, .98, .50), (.95, .08, .80, .46), (1.65, .0, .48, .32), (2.1, -.05, .26, .20)], at=[0, 1.25, 3.2], c=.24, dir=-4)
    k.on("chin", "skin", "jaw", "head", [(.0, -.40, .80, .17), (.9, -.38, .66, .15), (1.6, -.33, .40, .12), (2.0, -.28, .20, .08)], c=.06)
    k.on("maw", "mouth", "jaw", "head", [(.1, -.24, .55, .05), (1.0, -.25, .48, .04), (1.75, -.22, .24, .03)])
    k.eye([.78, .28, .80], .16, .13, .12, glint=0)
    k.on("brow_l", "skin", "head", "head", [(-.38, 0, .09, .07), (0, .06, .13, .09), (.40, -.02, .08, .06)], at=[.70, .50, .78])
    for i, (x, z) in enumerate(((.30, -.34), (.74, -.22))):           # short horns behind the head
        k.tube("spike%d_l" % i, "horn", "head", [[x, 1.42 - .1 * i, 3.2 + z + .2, .14, .12], [x * 1.25, 1.56 - .12 * i, 3.2 + z - .38, .03, .03]], caps=[False, True])
    # a saw of scales down the back
    for i, (y, z, b, h) in enumerate(((1.66, 2.1, "chest", .26), (1.76, 1.2, "rib", .28), (1.78, .3, "body", .28), (1.76, -.6, "loin", .26), (1.70, -1.5, "hind", .24), (1.52, -2.5, "tail0", .20), (1.36, -3.5, "tail0", .16))):
        k.tube("saw%d" % i, "horn", b, [[0, y - .08, z + .30, .07, .10], [0, y + h * .55, z - .12, .06, .10], [0, y + h * .5, z - .34, .02, .03]], caps=[False, False])
    k.bone("fan", [0, .92, 2.8], "neck2")
    k.path("fan", "fan", [(.86, 2.15, .10, .06, "fan"), (.56, 2.5, .08, .36, "fan"), (.44, 3.0, .06, .46, "fan"), (.66, 3.5, .05, .24, "fan"), (.88, 3.8, .04, .05, "fan")])
    F = [(.75, 1.05, 1.7), (1.85, 1.35, 1.35), (2.25, .22, 2.05), (2.35, 0, 2.2)]
    H = [(.72, 1.0, -1.9), (2.0, 1.45, -1.35), (2.30, .24, -2.35), (2.5, 0, -2.2)]
    for n, par, J, bend, ax, out, ln in (("fore", "chest", F, [26, -70], [-.35, 0, .94], (.45, .89), .62), ("hind", "hind", H, [28, -72], [.2, 0, .98], (.62, .78), .95)):
        k.leg(n + "_l", par, J, bend, .15, axis=ax)
        fat = 1.25 if n == "hind" else 1.0
        k.tube(n + "a_l", "skin", None, [[*J[0], .30 * fat, .34 * fat], [*J[1], .24 * fat, .26 * fat], [*J[2], .13, .13]], bones=[n + "_l0", n + "_l0", n + "_l1"])
        x, z = J[2][0], J[2][2]
        k.tube(n + "p_l", "skin", n + "_l2", [[x - .04, .22, z, .15, .13], [x + out[0] * .42, .09, z + out[1] * .42, .20, .08]])
        for i, a in enumerate((-.75, -.25, .25, .75)):
            dx, dz = out[0] + out[1] * a * .75, out[1] - out[0] * a * .75
            m = (dx * dx + dz * dz) ** .5
            t = ln * (1.0, 1.12, 1.0, .75)[i]
            s = [x + out[0] * .3, z + out[1] * .3]
            k.tube("%st%d_l" % (n, i), "claw", n + "_l2", [[s[0], .08, s[1], .065, .06], [s[0] + dx / m * t, .035, s[1] + dz / m * t, .03, .03]], caps=[False, True])
    k.path("tail", "skin", [(1.0, -2.4, .60, .54, "tail0"), (.94, -3.7, .47, .46, "tail0"), (.82, -5.3, .36, .37, "tail2"), (.68, -6.7, .28, .29, "tail3"), (.56, -8.1, .21, .22, "tail4"), (.45, -9.5, .15, .16, "tail5"), (.36, -10.9, .10, .10, "tail6"), (.30, -12.3, .035, .035, "tail6")], c=.12)
    body = ["torso", "tail", "head"]
    k.tint("light", .55, body + ["fore*", "hind*"], n=[0, 1, 0], nmin=.2, spots={"scale": .55, "min": .54, "seed": 21})
    k.tint("belly", .9, ["torso", "tail", "chin"], n=[0, -1, 0], nmin=.35, soft=.2)
    k.tint("light", .7, ["torso"], ax=[.62, .84], y=[1.2, 9], soft=.08)                    # a pale stripe along each side of the back
    for i, z in enumerate((1.7, .75, -.2, -1.15, -2.1)):              # and dark saddles between them
        k.tint("deep", .85, ["torso"], ball={"at": [0, 1.75, z], "r": [.62, .7, .30]})
        k.tint("bar", .8, ["torso"], ball={"at": [1.15, 1.2, z - .3], "r": [.42, .34, .26]})
        k.tint("bar", .8, ["torso"], ball={"at": [-1.15, 1.2, z - .3], "r": [.42, .34, .26]})
    for i in range(7):
        k.tint("bar", .75, ["tail"], z=[-3.6 - 1.25 * i, -3.15 - 1.25 * i], n=[0, 1, 0], nmin=-.4)
    for q in (("forea_*", 1.35), ("hinda_*", 1.35), ("hinda_*", 2.05)):
        k.tint("bar", .7, [q[0]], ax=[q[1], q[1] + .22])
    k.tint("deep", .7, ["head"], space="part", ax=[.5, 9], y=[.05, .32], z=[-.3, .7])        # a dark line through the eye
    k.tint("fanlow", .8, ["fan"], y=[-9, .45], soft=.2)
    k.tint("fanlow", .7, ["fan"], spots={"scale": .4, "min": .56, "seed": 4})
    k.coats = {"olive": {}, "sand": {"colors": {"skin": "#8d7653", "deep": "#584733", "light": "#b09a72", "belly": "#b9a988", "bar": "#6e5a40", "horn": "#8b7a5a", "fan": "#8a4a35", "fanlow": "#5f3529"}}}
    k.look = {"rim": .4, "eye_shine": .3}
    motion(k)
    for c in k.clips.values():                                        # the throat is up but where it is shown
        for q in (c["keys"] if "keys" in c else [c]):
            q.setdefault("pose", {}).setdefault("fan", [0, 0, 0, 0, FOLD, 0])
    return k


def tail(*a):
    return {"tail%d" % i: [0, v, 0] for i, v in enumerate(a)}


def motion(k):
    gulp = [osc("jaw", "rx", 1.4, 0, 6)]
    up = {"body": [-9, 0, 0, 0, .06, 0], "loin": [5, 4, 0], "hind": [4, 5, 0], "rib": [-3, 4, 0], "chest": [-4, 3, 0], "neck1": [-3, 0, 0], "head": [14, -5, 0], **tail(9, 10, 8, -8, -14, -14, -12)}
    k.loop("stand", up, [osc("rib", "rx", .8, 0, 3), osc("head", "ry", 5, .1), osc("tail6", "ry", 5, .3)] + gulp, 4.4)
    pairs = {"hind_l": 0, "fore_r": .05, "hind_r": .5, "fore_l": .55}

    def bend(a, t):
        out = [osc("rib", "ry", a * .8, .03), osc("chest", "ry", a, .06), osc("neck1", "ry", -a * .8, .10), osc("head", "ry", -a * .95, .10), osc("loin", "ry", a * .8, .0), osc("hind", "ry", a, .98)]
        return out + [osc("tail%d" % i, "ry", round(a * t * v, 2), round((.98 - i * .11) % 1, 3)) for i, v in enumerate((1.0, 1.1, 1.2, 1.25, 1.3, 1.3, 1.2))] + [osc("body", "x", a * .018, .25), osc("body", "rz", a * .12, .8)]
    k.gait("walk", .34, .80, .64, .6, pairs, {"body": [-3, 0, 0, 0, .06, 0], "head": [4, 0, 0]}, bend(13, 1.0) + gulp, tuck=8)
    k.gait("run", .74, .27, .42, .8, pairs, {"body": [-4, 0, 0, 0, .20, 0], "loin": [2, 0, 0], "hind": [2, 0, 0], "head": [5, 0, 0], "tail0": [5, 0, 0]}, bend(17, 1.15), tuck=14)
    # caught in the open: head up, and nothing of it moves
    k.loop("alert", {"body": [-15, 0, 0, 0, .12, 0], "loin": [7, 0, 0], "hind": [8, 0, 0], "rib": [-4, 0, 0], "chest": [-6, 0, 0], "neck1": [-8, 0, 0], "head": [22, 0, 0], **tail(6, 7, 6, 5, 3, 2, 0)}, [osc("rib", "rx", .4, 0, 5)], 3.0)
    # push-ups: three and a rest, the throat down, side on would be better still but it faces who it means
    def push(t, h, fan=1.0):
        a = -4 - 13 * h
        return {"t": t, "pose": {"body": [a, 0, 0, 0, round(-.10 + .42 * h, 2), 0], "loin": [round(-a * .45, 1), 0, 0], "hind": [round(-a * .45, 1), 0, 0], "rib": [-3, 0, 0], "chest": [-4, 0, 0], "neck1": [-4, 0, 0], "head": [round(7 - a * .55, 1), 0, 0], "jaw": [3, 0, 0], "fan": [0, 0, 0, 0, round(FOLD * (1 - fan), 2), 0], **{**tail(8, 9, 8, 7, 5, 4, 3), "tail0": [round(3 + 5 * h, 1), 8, 0]}}}
    k.clips["threat"] = {"cycle_s": 3.0, "keys": [push(0, 0, .5), push(.10, 1), push(.19, 0), push(.28, 1), push(.37, 0), push(.46, 1), push(.56, .1), push(.66, .9), push(.86, .9), push(1, 0, .5)]}
    # a beetle: it looks, darts, snaps, and works it down with its head up
    sit = {b: v for b, v in up.items()}
    look = {**sit, "chest": [-1, 8, 0], "neck1": [8, 12, 0], "head": [8, 10, 0]}
    dart = {**sit, "body": [1, 4, 0, 0, -.02, .9], "chest": [2, 8, 0], "neck1": [10, 10, 0], "head": [-4, 4, 0], "jaw": [26, 0, 0]}
    got = {**dart, "head": [6, 4, 0], "jaw": [0, 0, 0]}
    high = {**sit, "neck1": [-12, 0, 0], "head": [2, 0, 0], "jaw": [12, 0, 0]}
    k.clips["graze"] = {"cycle_s": 3.6, "keys": [{"t": t, "pose": dict(p)} for t, p in ((0, sit), (.14, look), (.34, look), (.40, dart), (.44, got), (.52, got), (.62, high), (.68, {**high, "jaw": [0, 0, 0]}), (.74, high), (.80, {**high, "jaw": [0, 0, 0]}), (1, sit))]}
    k.loop("drink", {"body": [4, 0, 0, 0, -.05, 0], "neck1": [12, 0, 0], "head": [6, 0, 0], **tail(9, 10, 8, -8, -14, -14, -12)}, [osc("jaw", "rx", 4, 0, 5), osc("head", "rx", 2, .2, 5)], 2.8)
    # flat on the hot stone, spread to the sun, one leg let out behind
    flat = {"body": [0, 0, 0, 0, -.32, 0], "rib": [0, 6, 0], "chest": [0, 6, 0], "neck1": [2, 0, 0], "head": [-3, -8, 0], "loin": [0, 6, 0], "hind": [0, 6, 0], **tail(16, 14, 10, -4, -16, -20, -20)}
    k.loop("bask", flat, [osc("rib", "rx", .8, 0, 2), osc("head", "ry", 2, .2)], 6.0, feet={"fore_l": [.35, 0, .1], "fore_r": [-.3, 0, -.5], "hind_l": [.1, 0, -.75], "hind_r": [-.35, 0, .35]})
    k.lies.append("bask")
    k.loop("sleep", {"body": [0, 0, 0, 0, -.32, 0], "rib": [0, 14, 0], "chest": [0, 14, 0], "neck1": [3, 12, 0], "head": [-3, 10, 0], "loin": [0, -14, 0], "hind": [0, -14, 0], **tail(-24, -26, -28, -28, -28, -26, -24)}, [osc("rib", "rx", .7), osc("body", "y", .02)], 6.0, feet={"fore_l": [-.1, 0, -.8], "fore_r": [.1, 0, .2], "hind_l": [-.1, 0, .6], "hind_r": [.2, 0, -.1]})
    k.lies.append("sleep")
    k.own_death = True
    limp = {"fore_l": [-.15, .2, -.7], "fore_r": [.1, .3, -.5], "hind_l": [-.2, .2, -.9], "hind_r": [.1, .3, -.7]}

    def over(rz, y, t=1.0):
        return {"body": [0, 0, rz, 0, y, 0], "rib": [0, 7 * t, 0], "chest": [0, 8 * t, 0], "neck1": [0, 6 * t, 0], "head": [-4 * t, 10 * t, 0], "jaw": [13 * t, 0, 0], "loin": [0, -6 * t, 0], "hind": [0, -8 * t, 0], **tail(*[v * t for v in (-20, -22, -20, -14, 4, 12, 14)])}
    k.once("dead", [(0,), (.16, over(26, .5, .4)), (.26, over(66, .7, .5), limp), (.34, over(98, .7, .6), limp), (.42, over(134, .4, .8), limp), (.52, over(172, .1), limp), (.62, over(162, .1), limp), (.74, over(172, .1), limp), (1, over(172, .1), limp)], 1.1)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#.#.#", ".###.", "..#.."], "hind": ["#..#.", ".#.##", "..##.", "..#.."]}, "cell_m": .005, "stride_m": .10, "gauge_m": .085, "order": "hand and foot of crossing sides together, set wide, with the thin winding line of the tail between; then nothing for an arm's length, where it ran",
               "doc": "Scratches either side of a line as thin as a straw. Lay your hand on the stone beside it: if it is warm, so was the lizard."}


SPECIES = {"wild_lizard": wild_lizard}
