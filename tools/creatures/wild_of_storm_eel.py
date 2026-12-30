"""The storm eel of the shallows, as long as a man is tall. y = 0 is the WATER LINE in every clip: what is under it is under water, and of
the eel at rest that is all but a hand's breadth of dark back. It has no swim of its own name: `walk` and `run` are its swimming.
Along each flank runs a pale line. The light in it is a second line (bones `lamp0`.. from the neck to the tail), drawn in under the skin
until the beast is roused; it is only a colour. `alert`: it coils, a hoop of it stands out of the water, and the light runs along it
towards the head. `strike` is a lash with the whole of it. In `dead` it turns up its belly and the light goes out from tail to head."""
import math

from make_wild import Beast, osc

Y = -.62                                                              # the middle of it when it hangs at rest
FORE = [("fore0", 2.0), ("fore1", 4.0), ("neck1", 5.8), ("head", 7.5)]
TAIL = [("tail%d" % i, -2.0 - 1.95 * i) for i in range(7)]
#       z, half width, half height, bone
BODY = [(8.1, .66, .60, "head"), (7.0, .82, .80, "neck1"), (5.8, .94, .96, "neck1"), (4.0, 1.0, 1.06, "fore1"), (2.0, 1.02, 1.10, "fore0"), (0, 1.0, 1.08, "body"), (-2.0, .95, 1.04, "tail0"), (-3.95, .87, .97, "tail1"),
        (-5.9, .77, .88, "tail2"), (-7.85, .65, .78, "tail3"), (-9.8, .51, .66, "tail4"), (-11.75, .36, .52, "tail5"), (-13.7, .20, .36, "tail6"), (-15.2, .06, .14, "tail6")]
LAMPS = [("neck1", 7.0, 5.8), ("fore1", 5.8, 4.0), ("fore0", 4.0, 2.0), ("body", 2.0, 0), ("body", 0, -2.0)] + [("tail%d" % i, -2.0 - 1.95 * i, -3.95 - 1.95 * i) for i in range(6)]          # bone, from, to; head to tail


def flank(z):
    """Half width and half height of the trunk at z."""
    for (a, w0, h0, _), (c, w1, h1, _) in zip(BODY, BODY[1:]):
        if a >= z >= c:
            u = (a - z) / (a - c)
            return w0 + (w1 - w0) * u, h0 + (h1 - h0) * u


def storm_eel():
    k = Beast("storm_eel", "A storm eel: a slate-dark back breaking the shallows, and a pale line down its flank that lights when it is roused.", .25)
    k.own_death = True
    k.hovers = True
    k.afloat = True
    k.colors.update({"back": "#353b3f", "deep": "#20262a", "light": "#535b59", "mud": "#4c4a3c", "belly": "#a09d8a", "pale": "#b6b3a0", "fin": "#2a3136", "finlit": "#5a6666", "line": "#87928c", "spark": "#a9cdd0", "lip": "#6d6e66", "mouth": "#4a3337", "tooth": "#b9b4a0"})
    k.mats.update({"back": {"kind": "scale", "color": "back"}, "fin": {"kind": "membrane", "color": "fin"}, "spark": {"kind": "glow", "color": "spark"}, "mouth": {"kind": "matte", "color": "mouth"}, "lip": {"kind": "matte", "color": "lip"}})
    k.finish["all"] = {"grain": .10, "streak": 2, "top": .07, "under": .10, "edge": .04}
    k.finish["spark"] = {"grain": .10, "top": 0, "under": 0, "edge": 0}
    k.bone("body", [0, Y, 0])
    last = "body"
    for n, z in FORE:
        k.bone(n, [0, Y, z], last)
        last = n
    last = "body"
    for n, z in TAIL:
        k.bone(n, [0, Y, z], last)
        last = n
    k.bone("jaw", [0, Y - .18, 8.0], "head")
    k.bone("fin_l", [.85, Y - .15, 5.4], "neck1", True)
    k.path("torso", "back", [(Y, z, w, h, b) for z, w, h, b in reversed(BODY)], c=.42, caps=[True, False])
    # a blunt flat head, the under lip the longer
    k.path("skull", "back", [(Y + .04, 7.7, .72, .62, "head"), (Y + .16, 8.6, .82, .50, "head"), (Y + .12, 9.6, .66, .36, "head"), (Y + .06, 10.4, .42, .22, "head"), (Y + .04, 10.7, .26, .13, "head")], c=.24)
    k.path("chin", "back", [(Y - .40, 7.8, .62, .34, "jaw"), (Y - .42, 8.7, .74, .26, "jaw"), (Y - .32, 9.8, .58, .20, "jaw"), (Y - .22, 10.75, .34, .13, "jaw"), (Y - .16, 11.0, .18, .08, "jaw")], c=.16)
    k.path("maw", "mouth", [(Y - .14, 8.0, .50, .10, "jaw"), (Y - .15, 9.4, .50, .07, "jaw"), (Y - .10, 10.5, .28, .05, "jaw")])
    for i, z in enumerate((9.5, 10.15)):
        k.tube("fang%d_l" % i, "lip", "head", [[.44 - .10 * i, Y - .12, z, .05, .06], [.42 - .10 * i, Y - .42, z + .04, .02, .02]], caps=[False, False])
    k.on("eye_l", "eye", "head", None, [(-.15, 0, .07, .13), (.15, 0, .07, .13)], at=[.70, Y + .30, 9.35])
    k.tube("nose_l", "lip", "head", [[.24, Y + .20, 10.35, .06, .06], [.30, Y + .34, 10.75, .04, .04]], caps=[False, True])
    k.tube("fin_l", "fin", "fin_l", [[.80, Y - .15, 5.5, .42, .10], [1.45, Y - .32, 4.9, .52, .06], [2.05, Y - .50, 4.15, .20, .03]], up=[0, 1, 0])
    # one long fin down the back, round the end of the tail, and forward under it
    k.path("crest", "fin", [(Y + 1.0, 1.4, .05, .10, "fore0"), (Y + 1.32, 0, .07, .42, "body")] + [(Y + h + .34, z, .06, .46, b) for z, w, h, b in BODY[6:12]] + [(Y + .42, -13.7, .05, .42, "tail6"), (Y + .10, -16.0, .03, .30, "tail6")])
    k.path("keel", "fin", [(Y - .98, -3.2, .05, .10, "tail0")] + [(Y - h - .28, z, .06, .38, b) for z, w, h, b in BODY[7:12]] + [(Y - .36, -13.7, .05, .36, "tail6"), (Y - .06, -16.0, .03, .24, "tail6")])
    # the light: a strip along each bone, let into the flank. It lies from joint to joint, as the skin does, so that no bend lifts it off
    for i, (b, a, c) in enumerate(LAMPS):
        k.bone("lamp%d_l" % i, [round(flank((a + c) / 2)[0], 3), Y + .2, (a + c) / 2], b, True)
        k.tube("lamp%d_l" % i, "spark", "lamp%d_l" % i, [[flank(z)[0] + .01, Y + min(.22, .36 * flank(z)[1]) + dy, z, t, .07] for z, dy, t in ((a - .16, 0, .05), (a + (c - a) * .36, -.03, .11), (a + (c - a) * .68, .04, .09), (c + .16, 0, .05))], up=[1, 0, 0])
    k.tint("light", .5, ["torso", "skull"], spots={"scale": 1.3, "min": .58, "seed": 7, "stretch": [1, 1, 2]})
    k.tint("deep", .6, ["torso", "skull"], n=[0, 1, 0], nmin=.55, soft=.3)
    k.tint("mud", .55, ["torso", "skull", "chin"], spots={"scale": 1.7, "min": .60, "seed": 19})
    k.tint("belly", .95, ["torso"], n=[0, -1, 0], nmin=.35, soft=.25)
    k.tint("belly", .9, ["chin"], n=[0, -1, 0], nmin=.1, soft=.3)
    k.tint("pale", .5, ["torso", "chin"], n=[0, -1, 0], nmin=.35, spots={"scale": 1.2, "min": .5, "seed": 3})
    k.tint("line", .85, ["torso"], y=[Y + .10, Y + .36], n=[1, 0, 0], nmin=.6)          # the line itself, always there
    k.tint("line", .85, ["torso"], y=[Y + .10, Y + .36], n=[-1, 0, 0], nmin=.6)
    k.tint("finlit", .5, ["crest", "keel", "fin_*"], spots={"scale": .7, "min": .52, "seed": 12, "stretch": [1, 2, .6]})
    k.coats = {"wild": {}, "peat": {"colors": {"back": "#40372c", "deep": "#282119", "light": "#5f5443", "mud": "#524733", "fin": "#332a21", "finlit": "#665a48", "belly": "#a08f6e", "pale": "#b5a585", "line": "#938b72", "spark": "#c6c9a0"}}}
    k.life = {"body": "body", "head": "head", "look": [["neck1", .3, .2, 0], ["head", .4, .3, 0]], "tail": [n for n, _ in TAIL[3:]], "tail_stream": .4}
    k.look = {"rim": .4, "eye_shine": .5}
    motion(k)
    for n in k.clips:
        k.under[n] = True
    return k


def lamps(f):
    """How far each lamp is out: f(place, 0 at the neck to 1 at the tail) from 0 dark to 1 lit."""
    o = {}
    for i in range(len(LAMPS)):
        x = round(-.55 * flank(LAMPS[i][2])[0] * (1 - max(0, min(1, f(i / (len(LAMPS) - 1))))), 3)
        o["lamp%d_l" % i], o["lamp%d_r" % i] = [0, 0, 0, x, 0, 0], [0, 0, 0, -x, 0, 0]
    return o


DARK = lamps(lambda u: 0)


def wave(a, k=1, back=.115, lift=0.0):
    """A bend that runs from head to tail, small before and great behind."""
    o = []
    line = [n for n, _ in reversed(FORE)] + ["body"] + [n for n, _ in TAIL]
    for i, n in enumerate(line):
        s = -1 if i < 4 else 1                                        # the fore half hangs on the body by its other end
        q = .30 + .75 * i / (len(line) - 1)
        if n == "body":
            o += [osc("body", "x", round(a * .022, 3), round(i * back + .25, 3), k), osc("body", "ry", round(a * .5, 2), round(i * back, 3), k)]
            continue
        o.append(osc(n, "ry", round(s * a * q, 2), round(i * back, 3), k))
        if lift:
            o.append(osc(n, "rx", round(s * lift * q, 2), round(i * back * .8 + .1, 3), k))
    return o


def motion(k):
    # it hangs in the current, head to it, hardly working
    k.loop("stand", {**DARK, "tail3": [-3, 0, 0], "tail5": [-3, 0, 0]}, wave(7, 1) + [osc("body", "y", .12, .1), osc("jaw", "rx", 3, 0, 2), osc("fin_l", "rz", 10, 0, 2), osc("fin_r", "rz", -10, 0, 2)], 3.6)
    def swim(name, stride, cycle, a, lift, y, fold):
        k.clips[name] = {"stride": stride, "cycle_s": cycle, "pose": {**DARK, "body": [0, 0, 0, 0, y, 0], "fin_l": [0, fold, 0], "fin_r": [0, -fold, 0]}, "osc": wave(a, 1, .115, lift) + [osc("body", "y", .14, .3)]}
    swim("walk", 1.0, 1.35, 19, 3.5, .08, 20)
    swim("run", 1.7, .72, 24, 5, .24, 45)
    # mouth down among the stones, the end of the tail out in the air
    k.loop("graze", {**DARK, "body": [16, 0, 0, 0, -.9, 0], "fore0": [9, 0, 0], "fore1": [9, 0, 0], "neck1": [8, 0, 0], "head": [-6, 0, 0], "jaw": [10, 0, 0], "tail2": [-4, 0, 0], "tail4": [-8, 0, 0], "tail5": [-8, 0, 0]}, wave(9) + [osc("head", "ry", 14, .1, 2), osc("jaw", "rx", 8, 0, 4)], 3.0)
    # asleep: one loose ring of dark back, turning a little
    k.loop("sleep", {**DARK, "body": [0, 0, 0, 0, -.05, 0], **{n: [0, 24, 0] for n in ("fore0", "fore1", "neck1", "head")}, **{n: [0, -26, 0] for n, _ in TAIL}}, [osc("body", "y", .10), osc("body", "ry", 5, .2), osc("tail3", "ry", 3), osc("tail5", "ry", 4, .1), osc("fore1", "ry", 2, .3)], 7.0)
    # roused: head up and drawn back on a bent neck, a hoop of the back standing out behind, the rest thrown round in a coil
    coil = {"body": [-10, 0, 0, 0, .3, 0], "fore0": [-20, 16, 0], "fore1": [-24, -30, 0], "neck1": [14, -34, 0], "head": [34, 44, 0], "jaw": [9, 0, 0], "tail0": [30, 22, 0], "tail1": [30, 18, 0], "tail2": [-12, 16, 0], "tail3": [-48, 14, 0], "tail4": [-44, 16, 0], "tail5": [0, 26, 0], "tail6": [28, 30, 0], "fin_l": [0, -10, 12], "fin_r": [0, 10, -12]}
    n = 10
    ks = []
    for i in range(n + 1):                                            # dark gaps run up the line from the tail to the head
        t = i / n
        w = math.sin(math.tau * t)
        q = {b: list(v) for b, v in coil.items()}
        q["head"][1] += 5 * w
        q["neck1"][0] += 2 * w
        q["body"][4] += round(.10 * math.cos(math.tau * t), 3)
        for j in range(7):
            q["tail%d" % j][1] += round(4 * math.sin(math.tau * (t - .12 * j)), 2)
        q.update(lamps(lambda u, t=t: 1.0 if (u * 1.5 + 2 * t) % 1 > .26 else .1))
        ks.append({"t": t, "pose": q})
    k.clips["alert"] = {"cycle_s": 2.0, "even": True, "keys": ks}
    # the lash: drawn up tight, thrown out straight, the tail coming over after it
    lit = lamps(lambda u: 1)
    tight = {"body": [-14, -10, 0, 0, .5, -2.2], "fore0": [-24, 30, 0], "fore1": [-22, -46, 0], "neck1": [18, -46, 0], "head": [38, 56, 0], "jaw": [18, 0, 0], "tail0": [32, 30, 0], "tail1": [34, 26, 0], "tail2": [-14, 22, 0], "tail3": [-52, 20, 0], "tail4": [-46, 22, 0], "tail5": [0, 30, 0], "tail6": [28, 32, 0]}
    out = {"body": [-9, 6, 0, 0, .7, 4.2], "fore0": [-7, 0, 0], "fore1": [-3, 0, 0], "neck1": [6, 0, 0], "head": [4, 0, 0], "jaw": [34, 0, 0], "tail0": [4, -8, 0], "tail1": [2, -10, 0], "tail2": [2, -14, 0], "tail3": [6, -18, 0], "tail4": [8, -20, 0], "tail5": [8, -22, 0], "tail6": [6, -20, 0]}
    lash = {"body": [2, 34, 0, 0, .3, 3.2], "fore0": [2, -16, 0], "fore1": [6, -14, 0], "neck1": [6, -10, 0], "head": [-4, -6, 0], "jaw": [8, 0, 0], "tail0": [8, 14, 0], "tail1": [10, 18, 0], "tail2": [10, 22, 0], "tail3": [6, 26, 0], "tail4": [-4, 28, 0], "tail5": [-8, 30, 0], "tail6": [-8, 28, 0]}
    first = {b: v for b, v in ks[0]["pose"].items()}
    k.once("strike", [(0, first), (.30, {**tight, **lit}), (.40, {**tight, **lit}), (.52, {**out, **lit}), (.68, {**lash, **lit}), (.78, {**lash, **lamps(lambda u: .1 if .3 < u < .7 else 1)}), (1, first)], 1.3)
    # it rolls, the belly comes up pale, it lies slack in the water; and the line goes dark from the end of the tail to the neck
    slack = {"body": [0, 0, 180, 0, .18, 0], "fore0": [-3, 12, 0], "fore1": [-3, 14, 0], "neck1": [-4, 10, 0], "head": [-8, 6, 0], "jaw": [20, 0, 0], "tail0": [-2, 14, 0], "tail1": [-2, 16, 0], "tail2": [0, 8, 0], "tail3": [2, -10, 0], "tail4": [4, -18, 0], "tail5": [6, -20, 0], "tail6": [6, -18, 0], "fin_l": [0, 0, -14], "fin_r": [0, 0, 14]}
    jerk = {"body": [-8, 0, 40, 0, .5, 0], "fore0": [-8, 24, 0], "fore1": [-6, 24, 0], "neck1": [-4, 20, 0], "head": [-6, 10, 0], "jaw": [30, 0, 0], "tail0": [2, 24, 0], "tail1": [-2, 26, 0], "tail2": [-3, 24, 0], "tail3": [-2, 22, 0], "tail4": [0, 20, 0], "tail5": [0, 18, 0]}
    seq = [(0, dict(DARK)), (.08, {**jerk, **lit}), (.18, {**{b: [v[0], round(-v[1] * .5, 1), v[2] * 1.6, *v[3:]] for b, v in jerk.items()}, **lit}), (.34, {**slack, **lit})]
    for i in range(1, 11):                                            # one joint of it at a time
        t = .34 + .055 * i
        seq.append((round(t, 3), {**slack, "body": [0, 0, 180, 0, round(.18 - .012 * i, 3), 0], **lamps(lambda u, i=i: 1.0 if u < 1 - (i - .5) / 9.4 else 0)}))
    seq.append((1, {**slack, "body": [0, 0, 180, 0, .06, 0], **DARK}))
    k.once("dead", seq, 3.2)
    k.track = None                                                    # it leaves none: it does not come out of the water


SPECIES = {"storm_eel": storm_eel}
