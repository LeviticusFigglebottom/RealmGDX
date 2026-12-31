"""The swan: a white boat of a body on short dark legs, a neck as long as the rest of it, a black knob over an orange bill.

Its neck is written by where each piece of it points (degrees above the horizon, 0 ahead, 90 up, 180 back; _neck). The
spread wings lie flat inside the body while the closed ones (`shell`) are over it, and the other way about when it
opens them. `swim`: y = 0 is the water line. `fly` and `takeoff` keep the body at standing height; the game lifts it."""
import math

from make_wild import Beast, bring, mix, osc

REST = [(5.7, 3.7), (7.1, 5.3), (9.3, 6.2), (11.7, 6.0), (14.0, 5.5)]
CYG = [(4.6, 3.0), (5.4, 4.0), (6.5, 4.5), (7.7, 4.5), (8.9, 4.3)]
N4 = ["neck1", "neck2", "neck3", "neck4", "head"]


def _dirs(P):
    return [math.degrees(math.atan2(b[0] - a[0], b[1] - a[1])) for a, b in zip(P, P[1:])] + [-10]


def _neck(P, *want, **turn):
    """The pose in which the four pieces of the neck and the head point so."""
    out, was = {}, 0.0
    for n, d0, d in zip(N4, _dirs(P), want):
        out[n] = [round(d0 - d - was, 1), 0, 0]
        was = d0 - d
    for n, y in turn.items():
        out[n][1] = y
    return out


def swan(young=False):
    k = Beast("swan_young", "A cygnet: a grey ball of down on big dark feet, with a stub of a neck.", .4, .5) if young else \
        Beast("swan", "A mute swan: a white boat of a body, a long bent neck, a black knob over an orange bill; on land it waddles.", .4)
    P = CYG if young else REST
    k.colors.update({"coat": "#d9d5c8", "deep": "#b3ada0", "light": "#ebe7db", "rust": "#c3a57c", "bill": "#b5602c", "black": "#1d1b1c", "leg": "#2b2a2c", "maw": "#7d3a33", "line": "#a49e93"})
    if young:
        k.colors.update({"coat": "#8f897f", "deep": "#6d675f", "light": "#bdb6a8", "rust": "#a39a8a", "bill": "#4a4748", "line": "#7a746b"})
    k.mats.update({"bill": {"kind": "matte", "color": "bill"}, "black": {"kind": "matte", "color": "black"}, "leg": {"kind": "matte", "color": "leg"}, "wing": {"kind": "coat", "color": "coat"}})
    k.finish["all"] = {"grain": .07 if not young else .16, "streak": 3 if not young else 2, "top": .05, "under": .24, "edge": .03}
    k.finish["bill"] = {"grain": .05, "streak": 3, "top": .05, "under": .16, "edge": .03}
    k.bone("body", [0, 5.2 if not young else 4.1, 0])
    k.bone("tail0", [0, 5.9 if not young else 4.3, -4.6 if not young else -2.6], "body")
    for i, n in enumerate(N4):
        k.bone(n, [0, P[i][0], P[i][1]], N4[i - 1] if i else "body")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.25, .5]})
    if young:
        k.path("torso", "coat", [(4.7, -3.6, .5, .4, "tail0"), (4.4, -2.8, 1.4, 1.2, "tail0"), (4.1, -1.4, 2.1, 1.9, "body"), (4.0, .3, 2.25, 2.1, "body"), (4.1, 1.9, 1.9, 1.85, "body"), (4.5, 3.0, 1.2, 1.25, "body"), (4.8, 3.5, .8, .85, "body")], c=.9)
        k.path("neck", "coat", [(4.2, 2.6, 1.25, 1.25, "body"), (4.75, 3.35, 1.05, 1.05, "neck1"), (5.6, 4.1, .85, .9, "neck2"), (6.6, 4.5, .76, .8, "neck3"), (7.7, 4.5, .74, .78, "neck4"), (8.9, 4.35, .7, .74, "head")], c=.36)
        k.path("shell_l", "wing", [(4.5, 1.7, .3, .5, "body"), (4.5, .8, .4, .95, "body"), (4.5, -.8, .38, .85, "body"), (4.6, -2.1, .16, .3, "body")], c=.2, x=1.95)
    else:
        k.path("torso", "coat", [(6.55, -7.4, .5, .12, "tail0"), (6.3, -6.2, 1.15, .42, "tail0"), (5.8, -4.9, 1.75, 1.15, "tail0"), (5.35, -3.2, 2.2, 1.9, "body"), (5.1, -1.0, 2.5, 2.25, "body"), (5.05, 1.2, 2.45, 2.25, "body"), (5.2, 2.9, 2.0, 2.0, "body"), (5.55, 4.1, 1.4, 1.5, "body"), (5.9, 4.7, .9, 1.0, "body")], c=1.0)
        k.path("neck", "coat", [(5.0, 2.9, 1.5, 1.6, "body"), (5.95, 4.05, 1.3, 1.35, "neck1"), (7.2, 5.4, .98, 1.02, "neck2"), (8.4, 6.0, .84, .86, "neck2"), (9.4, 6.2, .77, .78, "neck3"), (11.7, 6.0, .7, .72, "neck4"), (13.2, 5.7, .66, .68, "neck4"), (14.0, 5.55, .66, .68, "head"), (14.45, 5.75, .58, .6, "head")], c=.36)
        wings(k)
    s = 1.15 if young else 1.0
    hy, hz = P[4]
    k.on("head", "coat", "head", None, [(-.8 * s, .02, .46 * s, .46 * s), (-.35 * s, .08, .70 * s, .70 * s), (.45 * s, .12 * s, .74 * s, .68 * s), (1.15 * s, 0, .56 * s, .5 * s), (1.45 * s, -.04 * s, .44 * s, .4 * s)], at=[0, hy + .25, hz + .15], c=.24, dir=-10)
    bl = .72 if young else 1.0
    k.on("bill", "bill", "head", "head", [(1.2 * s, -.02 * s, .42 * s, .36 * s), (1.9 * s, -.12 * s, .36 * s, .24 * s), ((1.9 + 1.0 * bl) * s, -.3 * s, .40 * s, .13 * s), ((1.9 + 1.3 * bl) * s, -.36 * s, .24 * s, .10 * s)], c=.1)
    k.on("mandible", "bill", "jaw", "head", [(1.1 * s, -.42 * s, .36 * s, .10 * s), ((1.9 + 1.1 * bl) * s, -.48 * s, .28 * s, .07 * s)])
    if not young:
        k.on("knob", "black", "head", "head", [(1.0, .42, .20, .10), (1.35, .50, .27, .24), (1.75, .30, .16, .12)], c=.08)
    k.eye([.70 * s, .12 * s, .78 * s], .12 * s, .12 * s, .06)
    # legs: thighs in the feathers, a dark shank, a broad web
    hip = 4.2 if not young else 3.2
    q = hip / 4.2
    L = [(1.15, hip, .1), (1.3, 2.9 * q, 1.0 * q), (1.3, 1.65 * q, -.75 * q), (1.3, .25, .25), (1.3, 0, .45)]
    k.limb("leg_l", "body", L, [-34, 66, -54], [(0, 0, .55, .9), (0, .9, .85 * q, .95 * q), (1, .55, .52 * q, .55 * q), (1, .95, .27, .32), (2, .15, .26, .32), (2, .5, .2, .23), (2, .97, .26, .26)], c=.12, glide=.1)
    k.paint.append({"color": "leg", "a": 1, "parts": ["leg_*"], "y": [-1, 1.95 * q]})
    web = 1.0 if not young else 1.05
    k.along("web_l", "leg", "leg_l3", [(-.35, 1.3, .16, .18, .16), (.4, 1.3, .16, .34 * web, .14), (1.7 * web, 1.3, .07, .98 * web, .05)])
    for i, a in enumerate((-.66, 0, .66)):
        k.tube("toe%d_l" % i, "leg", "leg_l3", [[1.3, .2, .1, .14, .13], [1.3 + a * .75, .13, 1.1, .12, .11], [1.3 + a * 1.35 * web, .07, 1.95 * web, .06, .06]])
    # coat
    k.tint("deep", .55, ["torso"], n=[0, -1, 0], nmin=.35, soft=.6)
    k.tint("rust", .5, ["torso"], y=[0, 3.5 if not young else 2.6], soft=1.2, spots={"scale": 1.4, "min": .42, "seed": 4})
    k.tint("rust", .55 if not young else .2, ["head", "neck"], y=[P[3][0], 99], soft=3.0)
    k.tint("deep", .35, ["torso", "neck", "shell*", "arm*"], spots={"scale": .9, "min": .62, "seed": 9, "stretch": [1, 1, .55]})
    k.tint("light", .6, ["torso", "shell*", "neck"], spots={"scale": 1.3, "min": .62, "seed": 3, "stretch": [1, 1, .5]})
    k.tint("black", 1, ["head"], space="part", y=[-.5 * s, .22 * s], z=[1.0 * s, 9])
    k.tint("black", 1, ["bill"], space="part", z=[-1, 1.5 * s])
    k.tint("black", .9, ["bill"], space="part", z=[(1.9 + 1.12 * bl) * s, 9])
    k.life = {"body": "body", "head": "head", "look": [["neck3", .3, .2, 0], ["neck4", .3, .3, 0], ["head", .4, .5, 0]], "tail": ["tail0"], "tail_stream": 0}
    k.look = {"rim": .25}
    motion(k, P, young, L)
    return k


def wings(k):
    # closed: a high-backed shell a side, its long quills crossed over the tail
    k.bone("shell_l", [1.9, 6.2, 2.6], "body", True)
    k.path("shell_l", "wing", [(5.7, 3.55, .22, .55, "shell_l"), (5.85, 2.9, .5, 1.25, "shell_l"), (6.15, 1.2, .72, 1.8, "shell_l", {"top": .7}), (6.45, -1.0, .78, 1.75, "shell_l", {"top": .6}), (6.75, -3.0, .72, 1.3, "shell_l", {"top": .6}), (6.95, -4.8, .5, .75, "shell_l"), (7.05, -6.3, .2, .22, "shell_l")], c=.4, x=1.95)
    for i, (y, z0, z1, x) in enumerate(((6.1, -2.2, -7.2, 1.75), (5.6, -1.4, -6.0, 2.05))):
        k.path("quill%d_l" % i, "wing", [(y, z0, .3, .75, "shell_l"), (y + .3, (z0 + z1) / 2, .26, .62, "shell_l"), (y + .75, z1, .07, .12, "shell_l")], x=x, c=.0)
    # open, spread flat to its own left: arm, hand, and two fans of quills
    S, W = [1.7, 6.3, 1.7], [8.2, 6.3, 2.2]
    k.bone("wing0_l", S, "body", True)
    k.bone("wing1_l", W, "wing0_l", True)
    k.tube("arm_l", "wing", "wing0_l", [[1.2, 6.3, .8, 1.35, .42], [4.4, 6.38, 1.0, 1.35, .36], [8.3, 6.3, 1.15, 1.2, .28]], up=[0, 1, 0])
    k.tube("hand_l", "wing", "wing1_l", [[8.0, 6.3, 1.15, 1.2, .27], [10.2, 6.3, 1.2, .95, .2], [12.4, 6.3, 1.0, .5, .12]], up=[0, 1, 0])

    def feather(n, bone, x, z, deg, ln, w, y):
        a = math.radians(deg)
        dx, dz = math.cos(a), -math.sin(a)
        k.tube(n, "wing", bone, [[x, y, z, w * .8, .07], [x + dx * ln * .6, y - .03, z + dz * ln * .6, w, .06], [x + dx * ln, y - .08, z + dz * ln, w * .38, .04]], up=[0, 1, 0])
    for i in range(5):
        feather("sec%d_l" % i, "wing0_l", 2.3 + i * 1.4, .3, 92 - i * 2, 3.5 - .06 * i, .82, 6.22 - .035 * i)
    for i, (x, deg, ln) in enumerate(((9.0, 82, 3.9), (9.9, 72, 4.4), (10.7, 60, 5.0), (11.4, 46, 5.5), (12.0, 31, 5.7), (12.3, 16, 5.4))):
        feather("prim%d_l" % i, "wing1_l", x, .7 + .05 * i, deg, ln, .7 - .03 * i, 6.18 - .035 * i)
    k.tint("line", .5, ["shell_*"], z=[-9, .4], spots={"scale": .62, "min": .60, "seed": 21, "stretch": [.3, .9, .22]})
    k.tint("line", .7, ["shell_*"], n=[0, -1, 0], nmin=.3)
    k.tint("line", .45, ["quill*", "sec*", "prim*"], spots={"scale": .5, "min": .58, "seed": 8, "stretch": [.5, .5, .5]})


SHUT = {"wing0_*": [0, 88, 0], "wing1_*": [180, -172, 0]}
AWAY = {"shell_*": [0, 0, 0, -1.5, -1.35, .4]}


def motion(k, P, young, L):
    N = lambda *a, **t: _neck(P, *a, **t)                              # noqa: E731
    shut = {} if young else SHUT
    away = {} if young else AWAY
    q = L[0][1] / 4.2

    def spread(up, back=0, bend=0, tip=0, twist=0):
        return {} if young else dict(AWAY, **{"wing0_*": [twist, back, up], "wing1_*": [0, -bend, tip]})
    st = N(46, 78, 99, 100, -8) if not young else N(48, 72, 88, 92, -8)
    k.loop("stand", mix(st, shut), [osc("body", "rx", .7), osc("neck2", "rx", 1.6, .1), osc("neck4", "ry", 9, .05), osc("head", "ry", 12, .15), osc("head", "rx", 3, .1, 2), osc("tail0", "ry", 5, 0, 4)], 4.2)
    foot = {"leg_l": 0, "leg_r": .5}
    k.gait("walk", (.62 if not young else .42) * 1.0, .95 if not young else .5, .62, 1.0 * q, foot, mix(st, shut, {"body": [3, 0, 0, 0, -.35, 0]}),
           [osc("body", "rz", -8, .30), osc("body", "x", -.42, .30), osc("body", "ry", 6, .05), osc("body", "y", .14, .05, 2), osc("neck1", "rz", 4, .30), osc("neck3", "rz", 3, .34), osc("neck1", "rx", 4, .1, 2), osc("neck3", "rx", -4, .1, 2), osc("head", "rx", 1.5, .1, 2), osc("tail0", "ry", 9, .1)], tuck=38)
    if young:
        run = mix(N(30, 40, 50, 48, -4), {"body": [6, 0, 0, 0, -.3, 0]})
        fl = [osc("body", "rz", -10, .3), osc("body", "y", .3, .1, 2), osc("neck1", "rx", 5, 0, 2)]
    else:
        run = mix(N(34, 28, 24, 22, -4), spread(24, 30, 42, -6), {"body": [-4, 0, 0, 0, -.2, 0]})
        fl = [osc("body", "rz", -6, .3), osc("body", "y", .3, .1, 2), osc("neck1", "rx", 4, 0, 2), osc("wing0_l", "rz", 24, 0, 2), osc("wing0_r", "rz", -24, 0, 2), osc("wing1_l", "rz", 14, .1, 2), osc("wing1_r", "rz", -14, .1, 2)]
    k.gait("run", 1.15 if not young else .75, .62 if not young else .36, .40, 1.3 * q, foot, run, fl, tuck=46)
    # it feeds with the neck let down before it and swept from side to side
    dn = N(12, -38, -66, -62, -58) if not young else N(8, -30, -52, -56, -52)
    k.loop("graze", mix(dn, shut, {"body": [9, 0, 0, 0, -.25, 0]}), [osc("neck1", "ry", 8), osc("neck3", "ry", 9, .1), osc("head", "rx", 4, 0, 4), osc("jaw", "rx", 6, .1, 5), osc("tail0", "ry", 7, 0, 3)], 3.2, feet={"leg_l": [0, 0, .6 * q], "leg_r": [0, 0, -.5 * q]})
    tip = (0, P[4][0] - .45, P[4][1] + (3.1 if not young else 3.0))
    bring(k, "graze", "head", tip, .3, {"neck1": 9, "neck2": 6}, least=-6, most=3)
    d1 = {n: list(v) for n, v in k.clips["graze"]["pose"].items()}
    up = mix(N(60, 72, 66, 54, 28), shut)
    k.clips["drink"] = {"cycle_s": 4.0, "keys": [{"t": 0, "pose": d1}, {"t": .35, "pose": mix(d1, {"jaw": [8, 0, 0]})}, {"t": .58, "pose": up}, {"t": .78, "pose": mix(up, {"head": [-6, 0, 0], "jaw": [4, 0, 0]})}, {"t": 1, "pose": d1}]}
    bring(k, "drink", "head", tip, .1, {"neck1": 5}, key=0, least=-2, most=2)
    for i, more in ((1, {"jaw": [8, 0, 0]}), (4, {})):
        k.clips["drink"]["keys"][i]["pose"] = mix(k.clips["drink"]["keys"][0]["pose"], more)
    # seen: the neck straight up like a mast
    k.loop("alert", mix(N(74, 90, 91, 91, -4) if not young else N(74, 88, 90, 90, 0), shut, {"body": [-7, 0, 0, 0, .1, 0]}), [osc("head", "ry", 20), osc("neck4", "ry", 8, .05), osc("body", "rx", .6, 0, 2), osc("tail0", "ry", 6, 0, 5)], 3.0)
    # asleep on the ground, the neck laid back along it and the bill in the feathers
    down = -(1.9 if young else 2.75)
    if young:
        sl = N(62, 118, 178, 205, 196, neck3=10, neck4=8, head=14)
    else:
        sl = N(66, 116, 176, 200, 204, neck2=8, neck3=10, neck4=6, head=8)
    k.loop("sleep", mix(sl, shut, {"body": [0, 0, 0, 0, down, 0]}), [osc("body", "rx", .9), osc("neck1", "rx", -.9), osc("tail0", "rx", 1.2, .1)], 5.4, feet={"leg_l": [0, 1.5 * q, -.2, 0], "leg_r": [0, 1.5 * q, -.2, 0]}, attach=1)
    k.lies.append("sleep")
    # afloat: a third of it under
    hang = {"leg_l": [0, .9 * q, -1.0, 0], "leg_r": [0, .9 * q, -1.0, 0]}
    sink = -(4.35 if not young else 3.2)
    k.gait("swim", .62 if not young else .5, 1.0 if not young else .55, .45, .8 * q, foot, mix(N(52, 88, 112, 98, -14) if not young else N(50, 76, 94, 92, -8), shut, {"body": [-3, 0, 0, 0, sink, 0], "tail0": [6, 0, 0]}),
           [osc("body", "ry", 2.2, .1), osc("body", "y", .10, .1, 2), osc("body", "rx", .8, .1, 2), osc("neck1", "rx", 1.8, .2, 2), osc("neck3", "rx", -1.8, .2, 2), osc("tail0", "ry", 9, .2)], tuck=55, feet=hang)
    k.clips["swim"]["attach"] = 1
    k.under["swim"] = True
    if not young:
        beat = 34
        fly = mix(N(12, 6, 2, 0, -3), spread(10, 2, 4, 2), {"body": [0, 0, 0, 0, 0, 0], "tail0": [4, 0, 0]})
        tuckf = {"leg_l": [0, 2.0, -5.2, 70], "leg_r": [0, 2.0, -5.2, 70]}
        wb = [osc("wing0_l", "rz", beat), osc("wing0_r", "rz", -beat), osc("wing1_l", "rz", 20, .16), osc("wing1_r", "rz", -20, .16), osc("wing0_l", "rx", 9, .25), osc("wing0_r", "rx", 9, .25), osc("wing1_l", "ry", -13, .28), osc("wing1_r", "ry", 13, .28), osc("body", "y", -.55, .02), osc("neck1", "rx", 2, .1), osc("neck3", "rx", -2, .1)]
        k.under["fly"] = True
        k.loop("fly", fly, wb, .58, feet=tuckf, attach=1)
        # going up: it runs at it, neck out, and the wings row
        lift = lambda a, b, by, rx, neck, tw=0: mix(neck, spread(a, 4, 6, b, tw), {"body": [rx, 0, 0, 0, by, 0]})          # noqa: E731
        n1 = N(30, 34, 36, 34, -2)
        n2 = N(20, 16, 14, 12, -2)
        k.once("takeoff", [(0, mix(st, shut), {}, 0), (.12, mix(N(20, 30, 50, 60, 0), {"shell_*": [0, 0, 0, -.5, -.5, .1], "wing0_*": [0, 80, 0], "wing1_*": [180, -172, 0]}, {"body": [6, 0, 0, 0, -1.2, 0]}), {}, 0),
                           (.24, lift(58, 12, -.9, -6, n1), {"leg_l": [0, 0, .8], "leg_r": [0, 0, -.8]}, 0), (.38, lift(-26, -22, .6, -8, n1, 8), {"leg_l": [0, 0, -2.0, 30], "leg_r": [0, 1.2, 1.2, 10]}, 0), (.50, lift(54, 20, .2, -8, n1), {"leg_l": [0, 1.4, 1.0, 10], "leg_r": [0, 0, -2.0, 30]}, 0),
                           (.63, lift(-28, -22, 1.0, -8, n2, 8), {"leg_l": [0, .8, -1.6, 40], "leg_r": [0, .8, -2.6, 50]}, .6), (.76, lift(52, 20, .4, -6, n2), {"leg_l": [0, 1.4, -3.4, 60], "leg_r": [0, 1.4, -3.4, 60]}, 1), (.88, lift(-26, -20, .8, -3, n2, 8), {"leg_l": [0, 1.8, -4.6, 66], "leg_r": [0, 1.8, -4.6, 66]}, 1),
                           (1, mix(fly, {"wing0_*": [0, 0, beat], "wing1_*": [0, 0, 8], "body": [0, 0, 0, 0, -.55, 0]}), tuckf, 1)], 1.9)
        # it stands its ground: wings up and out, the neck drawn back, the bill open at you
        th = mix(N(82, 124, 118, 58, -14), spread(40, 16, 34, 10, -30), {"body": [-20, 0, 0, 0, .5, .2], "jaw": [20, 0, 0], "tail0": [10, 0, 0]})
        k.loop("threat", th, [osc("neck1", "rx", 7), osc("neck3", "rx", 9, .06), osc("neck4", "rx", -8, .06), osc("head", "rx", -5, .06), osc("jaw", "rx", 5, 0, 3), osc("wing0_l", "rz", 7, .1), osc("wing0_r", "rz", -7, .1), osc("wing1_l", "rz", 6, .2, 2), osc("wing1_r", "rz", -6, .2, 2), osc("body", "ry", 4)], 1.5,
               feet={"leg_l": [.4, 0, .5], "leg_r": [-.4, 0, -.3]})
    k.own_death = True
    death(k, P, young, st, shut, q)
    web = {"hind": ["#...#...#", "#...#...#", "##..#..##", ".#######.", ".#######.", "..#####..", "..#####..", "...###...", "....#....", "....#...."]}
    k.track = {"prints": web, "cell_m": .017 if not young else .008, "stride_m": .6 if not young else .3, "gauge_m": .16 if not young else .09, "order": "left and right in turn, each turned in toward the middle",
               "doc": "Broad webs, a hand across and pigeon-toed, going down to the water and never far from it."}


def death(k, P, young, st, shut, q):
    """Its legs go, it comes down on its breast, rolls a little to one side, and the neck falls out along the ground."""
    import falls
    import monster_kit as mk
    k.once("dead", [(0, mix(st, shut)), (1, {})], 1.3)
    f = falls.Fall(k.spec())
    chain = N4
    flat = _neck(P, -48, -19, -5, -2, -4) if not young else _neck(P, -44, -34, -12, -2, -4)
    keys = []
    M = 21
    for i in range(M):
        t = i / (M - 1)
        a = falls.at([(.08, 0), (.38, 1, "in")], t)
        roll = falls.at([(.36, 0), (.66, 1, "soft")], t)
        nk = falls.at([(.02, 0), (.16, -.12, "out"), (.66, 1, "in")], t)
        p = {}
        for n, v in mix(st, shut).items():
            p[n] = falls.Fall._six(v)
        for n in chain:
            p[n][0] += (flat[n][0] - st[n][0]) * nk
            p[n][1] += (14 if n in ("neck2", "neck3") else 8) * roll
        p["head"][2] += 34 * roll
        p["body"] = [falls.at([(.1, 0), (.3, 7), (.5, 0)], t), 0, 26 * roll, 0, -8 * a, 0]
        p["jaw"] = [10 * falls.at([(.05, 0), (.2, 1), (1, .7)], t), 0, 0, 0, 0, 0]
        if not young:                                                 # one wing slips open on the side it lies to
            o = falls.at([(.14, 0), (.5, 1), (1, 1)], t)
            for n, v in {"shell_r": [0, 0, 0, 1.5 * o, -1.35 * o, .4 * o], "wing0_r": [0, -88 + 46 * o, -12 * o, 0, 0, 0], "wing1_r": [180 - 180 * min(1, 3 * o), 172 - 100 * o, 0, 0, 0, 0]}.items():
                p[n] = [float(x) for x in v]
        feet = {"leg_l": [0, 1.2 * q * roll, -1.2 * a, 30 * a], "leg_r": [0, .2 * roll, -1.8 * a, 40 * a]}
        key = {"t": t, "pose": p, "feet": feet, "attach": roll}
        f.drop(key, f.ids("body", "tail0"), -.004, only_up=t < .34)
        if not young:
            for _ in range(24):                                       # the wing lies on the ground, not in it
                if f.low(key, f.ids("wing0_r", "wing1_r")) > -.03:
                    break
                p["wing0_r"][2] -= 1.5
        for _ in range(30):                                           # nor the neck
            if f.low(key, f.ids(*chain, "jaw")) > -.01:
                break
            p["neck1"][0] -= 1.0
            p["neck2"][0] -= .6
        keys.append(key)
    f.keys = keys
    f.wrist = 95
    for w in f.keys[1:]:
        f.lift_legs(w)
    k.clips["dead"] = f._write(1.2 if not young else .8)
    k.extra["falls"] = [[.38, .7, 0.0], [.66, .3, .5 if not young else .2]]


SPECIES = {"swan": swan, "swan_young": lambda: swan(True)}
