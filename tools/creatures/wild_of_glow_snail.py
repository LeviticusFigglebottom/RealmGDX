"""The glow snail of the fungal forest: a hand long, brown and slow, with a small wood growing on its house. The caps are dark; what
is pale is the gills under them (bones `gill0`..), and they can be drawn up into the caps, so that its lights go out one by one. It has
no legs: a wave runs along the sole from the tail to the head and that is all its going. When it is afraid there is only a dark stone."""
import math
import random                                                          # seeded: the same little wood every time

from make_wild import Beast, osc
from monster_kit import r

FOOT = [-8.6, -6.2, -3.8, -1.4, 1.0, 3.4, 5.8]                         # the joints of the sole, tail to neck
AX = (6.3, -2.2)                                                       # the middle of the coil (height, forward)
TURNS = 2.45
# the little wood: how far round the house from its top (degrees, plus is behind), how far to the side, half width of the cap, length of the stalk
CAPS = ((6, .7, 1.05, 2.5), (-15, -.8, .80, 1.9), (24, -1.0, .70, 2.1), (40, .9, .85, 1.6), (-34, .8, .58, 1.2), (58, -.4, .62, 1.3), (15, 1.9, .52, 1.1), (-3, -1.9, .60, 1.2), (76, .9, .48, .9))


def coil(u):
    """The house's one tube at u of its length: its middle in the side plane, its half width, its place across."""
    a = math.radians(-62) - math.tau * TURNS * (1 - u)                  # it ends low and before, where the neck comes out
    g = math.exp(-.81 * (1 - u) * TURNS)
    return a, 3.55 * g, 2.55 * g, 1.9 * (1 - g) ** 1.4


def grown(c):
    """Where a stalk leaves the house, and the way it stands: out of it, and somewhat up."""
    a = math.radians(90 + c[0])
    u = 1 - ((math.radians(-62) - a) % math.tau) / math.tau / TURNS
    _, R, w, x = coil(u)
    q = R + math.sqrt(max(.1, 1 - (c[1] / w) ** 2)) * w * .93
    up = [c[1] / w * .75, math.sin(a) + .45, math.cos(a)]
    n = math.sqrt(sum(v * v for v in up))
    return [x + c[1], AX[0] + math.sin(a) * q, AX[1] + math.cos(a) * q], [v / n for v in up]


def glow_snail():
    k = Beast("glow_snail", "A glow snail: a brown snail with fungi growing on its shell; the caps are dark and the gills beneath them shine.", .25, .26)
    k.own_death = True
    k.colors.update({"flesh": "#6b5a4b", "flesh_deep": "#43372f", "flesh_lite": "#8f7d68", "sole": "#a08f77", "shell": "#4f3d2e", "shell_deep": "#2c211a", "shell_lite": "#7d6448", "band": "#241a16", "moss": "#4c5438", "cap": "#4d4338", "cap_deep": "#29231e", "wart": "#82745f", "stalk": "#8e8370", "gill": "#a8d8bd", "gill_lite": "#d6ecd2", "eye": "#0d0b0a", "hole": "#17110e"})
    k.mats = {"flesh": {"kind": "leather", "color": "flesh"}, "shell": {"kind": "chitin", "color": "shell"}, "cap": {"kind": "leather", "color": "cap"}, "stalk": {"kind": "matte", "color": "stalk"}, "gill": {"kind": "glow", "color": "gill"}, "eye": {"kind": "eye", "color": "eye"}, "hole": {"kind": "matte", "color": "hole"}}
    k.finish.update({"gill": {"grain": .08, "top": 0, "under": 0, "edge": 0}, "shell": {"grain": .12, "streak": 2, "top": .06, "under": .16, "edge": .08}, "eye": {"grain": 0, "top": 0, "under": 0, "edge": 0}})
    k.bone("body", [0, 2.0, -1.4])
    k.bone("house", [0, 2.6, -2.0], "body")
    for i, z in enumerate(FOOT):
        k.bone("foot%d" % i, [0, .6, z], "body")
    k.bone("neck1", [0, 1.9, 5.0], "body")
    k.bone("head", [0, 2.6, 7.4], "neck1")
    k.bone("feel0_l", [.75, 3.7, 8.2], "head", True)
    k.bone("feel1_l", [1.25, 5.6, 9.2], "feel0_l", True)
    k.bone("lip_l", [.6, 1.7, 8.9], "head", True)
    # the sole, thin at the edge and wrinkled above
    rows = [(-10.6, .30, .22, "foot0"), (-8.6, 1.05, .50, "foot0"), (-6.2, 1.75, .85, "foot1"), (-3.8, 2.0, 1.15, "foot2"), (-1.4, 2.08, 1.30, "foot3"), (1.0, 2.08, 1.32, "foot4"), (3.4, 2.0, 1.30, "foot5"), (5.8, 1.85, 1.10, "foot6"), (7.4, 1.35, .70, "foot6"), (8.3, .7, .30, "foot6")]
    k.along("sole", "flesh", None, [(z, 0, h + .02, w, h, {"bone": b, "c": r(min(w, h) * .5)}) for z, w, h, b in rows])
    k.along("neck", "flesh", None, [(-1.6, 0, 2.7, 1.6, 1.4, {"bone": "foot3", "c": .8}), (.6, 0, 2.75, 1.8, 1.75, {"bone": "foot4", "c": .9}), (2.8, 0, 2.2, 1.8, 1.75, {"bone": "foot5", "c": .7}), (5.0, 0, 2.1, 1.5, 1.45, {"bone": "neck1", "c": .7}), (7.0, 0, 2.5, 1.35, 1.35, {"bone": "head", "c": .6}), (8.4, 0, 2.4, 1.15, 1.10, {"bone": "head", "c": .5}), (9.3, 0, 2.1, .7, .65, {"bone": "head", "c": .3})])
    k.tube("feeler_l", "flesh", None, [[.7, 3.3, 7.9, .36, .36], [1.0, 4.7, 8.7, .22, .22], [1.3, 5.9, 9.4, .15, .15], [1.55, 7.0, 10.0, .19, .19], [1.6, 7.25, 10.12, .12, .12]], bones=["head", "feel0_l", "feel1_l", "feel1_l", "feel1_l"])
    k.block("eyeball_l", "eye", "feel1_l", [1.6, 7.12, 10.16], (.15, .15, .15), c=.05)
    k.tube("lip_l", "flesh", "lip_l", [[.55, 1.75, 8.7, .22, .22], [.95, 1.35, 10.0, .16, .16], [1.05, 1.1, 10.5, .06, .06]])
    # its house: one tube wound two turns and a half, each turn lying in the arm of the next
    n = 21
    turn = [(coil(i / n), i / n) for i in range(n + 1)]
    at_ = lambda a, R, x: (r(AX[0] + math.sin(a) * R), r(AX[1] + math.cos(a) * R), r(x))      # noqa: E731
    pts = [(*at_(a, R, x), w) for (a, R, w, x), _ in turn]
    k.path("shell", "shell", [(y, z, r(w * 1.02), r(w * .98), "house", {"x": x, "c": r(w * .5)}) for y, z, x, w in pts], c=1.0, lopsided=True)
    k.block("hub", "shell", "house", [r(coil(0)[3]), AX[0], AX[1]], (.42, .40, .40), c=.14, lopsided=True)
    (y0, z0, _, _), (y1, z1, _, _) = pts[-2:]
    q = math.hypot(y1 - y0, z1 - z0)
    dy, dz = (y1 - y0) / q, (z1 - z0) / q
    k.path("rim", "shell", [(y1 - dy * .3, z1 - dz * .3, 2.58, 2.50, "house", {"c": 1.25}), (y1 + dy * .35, z1 + dz * .35, 2.72, 2.64, "house", {"c": 1.32})], c=1.3)
    k.path("mouth", "hole", [(y1, z1, 2.2, 2.12, "house", {"c": 1.05}), (y1 + dy * .42, z1 + dz * .42, 2.28, 2.2, "house", {"c": 1.1})], c=1.1)
    # the wood on it
    rnd = random.Random(6)
    for i, c in enumerate(CAPS):
        (x, y, z), up = grown(c)
        w, l = c[2:]
        at = lambda s, dx=0.0: [r(x + up[0] * s + dx), r(y + up[1] * s), r(z + up[2] * s)]      # noqa: E731,B023
        k.bone("cap%d" % i, at(-.2), "house")
        k.bone("gill%d" % i, at(l), "cap%d" % i)
        s = .10 + w * .10
        o8 = {"up": [0, 0, 1], "lopsided": True}
        k.tube("stalk%d" % i, "stalk", "cap%d" % i, [at(-.7) + [r(s * 1.5)] * 2, at(l * .5, rnd.uniform(-.12, .12)) + [r(s)] * 2, at(l + w * .5) + [r(s * .9)] * 2], **o8)
        # tall thin caps like thimbles; the gills hang out under the edge like a lantern's glass
        fr = {"at": [r(v) for v in (x, y, z)], "rot": [r(-math.degrees(math.asin(up[1])), 2), r(math.degrees(math.atan2(up[0], up[2])), 2), 0], "lopsided": True}
        o = lambda rows: [{"s": r(l + w * a), "w": r(w * b), "h": r(w * b), "c": r(w * b * .586)} for a, b in rows]      # noqa: E731,B023
        k.part(dict({"name": "gill%d" % i, "mat": "gill", "bone": "gill%d" % i, "c": .1}, **fr, rings=o([(-.62, .46), (-.26, .77), (.04, .80)])))
        k.part(dict({"name": "cap%d" % i, "mat": "cap", "bone": "cap%d" % i, "c": .1}, **fr, rings=o([(-.06, 1.04), (.42, .95), (.95, .70), (1.45, .18)])))
    body = ["sole", "neck", "feeler_*", "lip_*"]
    k.tint("flesh_deep", .6, body, spots={"kind": "cells", "scale": 1.0, "max": .24, "min": -1, "seed": 3})
    k.tint("flesh_lite", .45, body, spots={"scale": .8, "min": .58, "seed": 4})
    k.tint("sole", .8, ["sole"], y=[-1, .45], soft=.25)
    k.tint("shell_deep", .7, ["shell", "rim"], spots={"scale": 1.3, "min": .54, "seed": 9})
    k.tint("shell_lite", .6, ["shell"], spots={"scale": .8, "min": .60, "seed": 10, "stretch": [2.2, .6, .6]})
    k.tint("band", .7, ["shell"], ax=[.0, .55], soft=.3)
    k.tint("moss", .75, ["shell"], y=[8.4, 99], n=[0, 1, 0], nmin=.2, soft=1.6, spots={"scale": 1.0, "min": .44, "seed": 11})
    k.tint("cap_deep", .6, ["cap*"], spots={"scale": .7, "min": .55, "seed": 12})
    k.tint("wart", .45, ["cap*"], spots={"scale": .45, "min": .60, "seed": 13, "stretch": [1, 5, 1]})
    k.tint("gill_lite", .7, ["gill*"], spots={"scale": .5, "min": .55, "seed": 14, "stretch": [1, 3, 1]})
    k.coats = {"wild": {}, "amber": {"colors": {"gill": "#d9b26a", "gill_lite": "#efdba2", "cap": "#3d3a2c", "cap_deep": "#25241b", "shell": "#5a4a3c", "flesh": "#5d5648"}},
               "violet": {"colors": {"gill": "#9aa6dc", "gill_lite": "#ccd3ef", "cap": "#33303f", "cap_deep": "#1f1d29", "shell": "#443a3a", "shell_lite": "#6f5f59"}}}
    k.life = {"body": "body", "head": "head", "look": [["neck1", .3, .3, 0], ["head", .5, .4, 0]], "ears": [], "tail": []}
    k.look = {"rim": .3}
    motion(k)
    k.track = {"prints": {}, "doc": "A finger's breadth of dried silver that wanders from cap to cap and never crosses itself. In the dark it shines a little for as long as the snail is near."}
    return k


def dim(f):
    """How far each cap has gone out: f(i) from 0 (it shines) to 1 (the gills are up in the cap)."""
    p = {}
    for i, c in enumerate(CAPS):
        s = c[2] * .62 * max(0, min(1, f(i)))
        p["gill%d" % i] = [0, 0, 0] + [r(v * s) for v in grown(c)[1]]
    return p


# where each joint of the flesh must go (height, forward) so that nothing of it looks out of the last turn: measured, not guessed
IN = {"foot0": (2.5, 6.75), "foot1": (2.0, 4.25), "foot2": (1.75, 2.0), "foot3": (2.0, -2.25), "foot4": (2.0, -4.75), "foot5": (2.0, -7.0), "foot6": (2.25, -9.5), "neck1": (1.75, -9.0), "head": (1.0, -10.75), "feel0": (-2.0, -10.6), "feel1": (.3, -14.5), "lip": (1.6, -12.1)}


def drawn(u):
    """u of the way into its house: the feelers first, then the head and the neck, the tail last."""
    p = {}
    at = lambda n, v, of=None, vo=0.0: [r(IN[n][i] * v - (IN[of][i] * vo if of else 0)) for i in (0, 1)]      # noqa: E731
    clip = lambda v: max(0, min(1, v))                                 # noqa: E731
    for i in range(len(FOOT)):
        p["foot%d" % i] = [0, 0, 0, 0] + at("foot%d" % i, clip(u * 1.5 - (.5 if i < 2 else .25 if i < 4 else 0)))
    v, f = clip(u * 1.6), clip(u * 2.2)
    p["neck1"] = [0, 0, 0, 0] + at("neck1", v)
    p["head"] = [0, 0, 0, 0] + at("head", v, "neck1", v)
    for s, n in ((1, "l"), (-1, "r")):
        p["feel0_" + n] = [0, 0, 0, r(-.9 * s * f)] + at("feel0", f, "head", f)
        p["feel1_" + n] = [0, 0, 0, r(-.4 * s * f)] + at("feel1", f, "feel0", f)
        p["lip_" + n] = [0, 0, 0, r(-.7 * s * f)] + at("lip", f, "head", f)
    return p


def creep(a, k=2):
    """The wave of the sole: lifted and set down from the tail to the head."""
    o = [osc("foot%d" % i, "y", a, round(.15 * i, 3), k) for i in range(len(FOOT))]
    o += [osc("foot%d" % i, "z", round(a * 1.6, 3), round(.15 * i + .25, 3), k) for i in range(len(FOOT))]
    return o + [osc("house", "rz", 2.2, .1), osc("house", "rx", 1.4, .35, k), osc("house", "y", round(a * .6, 3), .4, k), osc("neck1", "ry", 7, .2), osc("neck1", "z", .35, .1, k)]


def search(q=1.0):
    """The feelers go about each for itself."""
    return [osc("feel0_l", "rx", 15 * q, 0, 2), osc("feel0_r", "rx", 13 * q, .31, 3), osc("feel0_l", "ry", 22 * q, .17), osc("feel0_r", "ry", 24 * q, .6, 2), osc("feel1_l", "rx", 14 * q, .12, 3), osc("feel1_r", "rx", 16 * q, .44, 2),
            osc("lip_l", "rx", 12 * q, 0, 4), osc("lip_r", "rx", 12 * q, .15, 5), osc("head", "ry", 9 * q, .25), osc("head", "rx", 4 * q, .1, 2)]


def motion(k):
    sway = [osc("cap%d" % i, "rz", 1.6, round(.13 * i, 2)) for i in range(len(CAPS))]
    lift = {"foot%d" % i: [0, 0, 0, 0, .13, 0] for i in range(len(FOOT))}
    k.loop("stand", {}, search() + sway + [osc("house", "rz", 1.2, .2)], 7.0)
    k.loop("walk", lift, creep(.13) + search(.8) + sway, 6.0, stride=.30)
    k.loop("run", {**lift, "neck1": [4, 0, 0, 0, 0, .6]}, creep(.15, 3) + search(.5) + sway, 5.0, stride=.40)
    k.loop("graze", {"neck1": [16, 0, 0, 0, -.35, 0], "head": [14, 0, 0], "feel0_l": [-20, 0, 0], "feel0_r": [-20, 0, 0]}, [osc("neck1", "ry", 14), osc("head", "rx", 4, 0, 6)] + search(.4) + sway, 6.0)
    dark = {**drawn(1), **dim(lambda i: 1), "body": [0, 0, 0, 0, -.5, 0]}
    k.loop("alert", dark, [osc("house", "rz", .5, 0, 2)], 4.0)
    k.loop("sleep", {**drawn(1), **dim(lambda i: .55), "body": [0, 0, 0, 0, -.5, 0]}, [osc("house", "rz", .6)] + [osc("gill%d" % i, "y", .06, round(.1 * i, 2)) for i in range(len(CAPS))], 9.0)
    # it lets go of what it stood on; the house goes over on its side, and the lights go out one after another. What lies there is empty
    on = lambda a, x, y, z=0.0: [0, r(14 * a / 90), a, x, y, z]           # noqa: E731
    slack = {"neck1": [10, 24, 0, 0, -.5, 0], "head": [14, 16, 0], "feel0_l": [40, 10, 0], "feel0_r": [46, -10, 0], "feel1_l": [24, 0, 0], "feel1_r": [28, 0, 0]}
    seq = [(0, {**dim(lambda i: 0)}), (.14, {**slack, "body": on(-10, 0, -.1), **dim(lambda i: 0)}), (.30, {**slack, "body": on(-26, .3, -.3), **dim(lambda i: .8 if i > 6 else 0)}),
           (.46, {**drawn(.6), "body": on(-68, 2.2, .3), **dim(lambda i: 1 if i > 4 else .2)}), (.54, {**drawn(1), "body": on(-93, 3.0, .6), **dim(lambda i: 1 if i > 3 else .3)}),
           (.61, {**drawn(1), "body": on(-84, 3.0, .6), **dim(lambda i: 1 if i > 2 else .3)}), (.70, {**drawn(1), "body": on(-88, 3.0, .6), **dim(lambda i: 1 if i > 0 else .4)}), (.86, {**drawn(1), "body": on(-88, 3.0, .6), **dim(lambda i: 1 if i > 0 else .5)}), (1, {**drawn(1), "body": on(-88, 3.0, .6), **dim(lambda i: 1)})]
    k.once("dead", seq, 4.5)
    for q in k.clips["dead"]["keys"][3:]:
        q["lies"] = True
    k.lies.append("dead")


SPECIES = {"glow_snail": glow_snail}
