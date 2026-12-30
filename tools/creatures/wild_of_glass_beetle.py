"""The glass beetle of the obsidian fields: a soft pale thing that has no shell, and wears one. It gathers the black splinters of the
flow and carries them on its back like a heap of broken panes (bones `pane0` and on). It rows: the first and the last pair reach out together, take hold, and haul the heap after them, whose hindmost pane
drags. Seen, it draws everything in under the glass, and there is a heap of splinters, that rings a little. In `dead` the heap falls open."""
import math

import numpy as np

import falls
from make_wild import Beast, osc

LEGS = [("la", .95, 2.0, 58, 3.5), ("lb", 1.05, .7, 6, 3.1), ("lc", .95, -.7, -42, 3.1)]          # name, hip x, hip z, the way it points, how far
REST = {}
#        bone    root                 tip                 half width, the way its flat lies
PANES = [("sh_a", (.35, 2.3, 1.3), (1.25, 4.7, 2.5), .85, (.2, 0, 1)), ("sh_a", (-.5, 2.3, 1.0), (-1.2, 5.6, 1.7), 1.0, (.5, 0, 1)),
         ("sh_b", (.4, 2.4, -.1), (.9, 7.2, -.5), 1.25, (1, 0, .5)), ("sh_b", (-.6, 2.4, -.7), (-1.7, 6.1, -1.5), 1.05, (.9, 0, -.6)), ("sh_b", (.8, 2.2, -1.3), (2.2, 5.2, -1.9), .95, (.3, 0, 1)),
         ("sh_c", (-.1, 2.3, -2.1), (-.5, 5.4, -4.4), 1.15, (0, .4, -1)), ("sh_c", (.7, 1.9, -2.6), (1.6, 3.7, -5.3), .9, (.2, 1, -.3)), ("sh_c", (-.8, 1.8, -2.7), (-1.7, 2.7, -5.6), .95, (-.3, 1, 0)), ("sh_c", (.05, 1.4, -3.0), (.25, .72, -6.6), 1.0, (0, 1, 0)),
         ("sh_e", (1.0, 2.0, .3), (2.9, 3.9, .7), .95, (-.6, 1, 0)), ("sh_e", (1.1, 1.6, -1.5), (3.1, 2.1, -2.6), .95, (-.2, 1, 0)),
         ("sh_e", (1.0, 1.8, 1.1), (2.7, 2.7, 2.3), .8, (-.4, 1, 0)), ("sh_w", (-1.0, 1.8, 1.2), (-2.6, 2.3, 2.0), .75, (.3, 1, 0)), ("sh_a", (0, 2.2, 1.6), (-.2, 3.5, 4.1), .95, (0, 1, 0)),
         ("sh_w", (-1.0, 2.0, .1), (-3.1, 3.3, .2), 1.05, (.5, 1, 0)), ("sh_w", (-1.0, 1.7, -1.7), (-2.7, 2.6, -3.1), .85, (.3, 1, .1))]


def glass_beetle():
    k = Beast("glass_beetle", "A glass beetle: a soft pale thing hauling a heap of black broken panes it wears for a shell.", .25, .44)
    k.colors.update({"glass": "#1f1a2b", "deep": "#100d17", "sheen": "#4b4763", "edge": "#8d8ba3", "soft": "#978c80", "fold": "#6f655f", "pale": "#b0a596", "horn": "#3b3130", "gum": "#2c2422"})
    k.mats.update({"glass": {"kind": "crystal", "color": "glass"}, "soft": {"kind": "matte", "color": "soft"}, "horn": {"kind": "chitin", "color": "horn"}, "gum": {"kind": "matte", "color": "gum"}})
    k.finish["glass"] = {"grain": .05, "streak": 1, "top": .10, "under": .12, "edge": .22}
    k.finish["all"] = {"grain": .10, "streak": 2, "top": .06, "under": .24, "edge": .05}
    k.bone("body", [0, 1.7, 0])
    k.bone("thorax", [0, 1.6, 1.5], "body")
    k.bone("head", [0, 1.5, 2.7], "thorax")
    k.bone("jaw_l", [.42, 1.3, 3.6], "head", True)
    k.bone("feel_l", [.55, 1.75, 3.4], "head", True)
    k.bone("sac", [0, 1.6, -1.6], "body")
    for i, (_, p, *_r) in enumerate(PANES):                           # each pane turns on its own root
        k.bone("pane%d" % i, p, "body")
    k.life = {"body": "body", "head": "head", "look": [["head", .4, .3, 0]]}
    # the soft one
    k.path("sac", "soft", [(1.5, 1.5, 1.15, .95, "body"), (1.75, .5, 1.45, 1.2, "body"), (1.8, -.7, 1.55, 1.25, "body"), (1.7, -1.9, 1.45, 1.1, "sac"), (1.5, -3.0, 1.05, .85, "sac"), (1.25, -3.8, .45, .4, "sac")], c=.5)
    k.path("gum", "gum", [(2.15, 1.45, 1.0, .6, "body"), (2.3, .3, 1.5, .85, "body"), (2.3, -1.1, 1.58, .85, "body"), (1.95, -2.7, 1.2, .7, "body")], c=.5)          # what holds the panes on
    k.path("thorax", "horn", [(1.55, 1.3, 1.05, .8, "thorax"), (1.65, 2.0, 1.12, .82, "thorax", {"top": .7}), (1.55, 2.65, .85, .65, "thorax", {"top": .7})], c=.3)
    k.path("head", "horn", [(1.5, 2.5, .62, .55, "head"), (1.5, 3.1, .78, .60, "head", {"top": .7}), (1.38, 3.7, .52, .42, "head")], c=.22)
    k.tube("jaw_l", "horn", "jaw_l", [[.36, 1.22, 3.5, .20, .16], [.62, 1.12, 4.15, .16, .12], [.18, 1.02, 4.7, .04, .04]])
    k.on("eye_l", "eye", "head", None, [(-.15, 0, .10, .13), (.15, 0, .10, .13)], at=[.76, 1.66, 3.15])
    k.tube("feel_l", "soft", "feel_l", [[.5, 1.8, 3.4, .08, .08], [1.1, 2.7, 4.6, .06, .06], [1.7, 2.5, 5.9, .03, .03]])
    for n, hx, hz, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        P = lambda t, y: [round(hx + c * reach * t, 2), y, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[hx, 1.25, hz], P(.42, 2.6), P(.80, .60), P(1, 0)]
        k.leg(n + "_l", "body", J, [18, -48, 24], 0, axis=[round(-s, 3), 0, round(c, 3)])
        k.tube(n + "a_l", "soft", n + "_l0", [J[0] + [.34, .38], P(.2, 1.86) + [.30, .34], J[1] + [.20, .22]])
        k.tube(n + "b_l", "horn", n + "_l1", [P(.41, 2.42) + [.19, .20], P(.62, 1.42) + [.21, .23], J[2] + [.12, .12]])
        k.tube(n + "c_l", "horn", n + "_l2", [P(.79, .64) + [.12, .12], P(.97, .14) + [.09, .09], P(1.12, .02) + [.02, .02]])
        if n == "la":                                                 # the hooks it hauls by
            k.tube("hook_l", "horn", "la_l2", [P(.95, .2) + [.10, .10], P(1.12, .42) + [.08, .08], P(1.24, .04) + [.02, .02]])
        REST[n] = (c * reach, s * reach, hx, hz)
    # the panes: each broken its own way, none the fellow of another
    for i, (b, p, q, w, up) in enumerate(PANES):
        d = np.subtract(q, p)
        u = np.cross(up, d)
        u = u / np.linalg.norm(u) * w * (-1) ** i                      # one edge runs nearly straight, the other breaks off
        sh = (.42, .66, .54, .78, .48)[i % 5]
        cut = lambda t, off, ww, th: [round(float(v), 3) for v in np.array(p) + d * t + u * off] + [round(w * ww, 3), th]          # noqa: E731
        k.tube("pane%d" % i, "glass", "pane%d" % i, [cut(0, 0, .55, .12), cut(sh, .10, 1.0, .11), cut(sh + .10, .34, .62, .10), cut(1, (.95, .62, .78)[i % 3], .05, .04)], up=list(up), lopsided=True)
    k.tint("sheen", .75, ["pane*"], spots={"scale": 1.5, "min": .60, "seed": 5, "stretch": [.6, 1.6, .6]})
    k.tint("deep", .7, ["pane*"], spots={"scale": 1.1, "min": .62, "seed": 14, "stretch": [.5, 1.5, .5]})
    k.tint("edge", .55, ["pane*"], spots={"kind": "cells", "scale": 1.7, "min": .20, "max": .27, "seed": 9})
    k.tint("fold", .7, ["sac"], spots={"scale": .7, "min": .52, "seed": 3, "stretch": [3, 3, .5]})
    k.tint("pale", .7, ["sac"], n=[0, -1, 0], nmin=.2, soft=.5)
    k.tint("fold", .6, ["l?a_*"], spots={"scale": .5, "min": .55, "seed": 8})
    k.coats = {"wild": {}}
    k.look = {"rim": .45}
    motion(k)
    return k


def motion(k):
    both = lambda b, *v: {b + "_l": list(v), b + "_r": [v[0], -v[1], -v[2]]}          # noqa: E731
    feel = [osc("feel_l", "ry", 14, 0, 3), osc("feel_r", "ry", 14, .35, 3), osc("feel_l", "rx", 9, .2, 2), osc("feel_r", "rx", 9, .55, 2)]
    clink = lambda a, n, at=0.0: [osc("pane%d" % i, "rz" if q[0] in ("sh_e", "sh_w", "sh_b") else "rx", a * (1 if i % 2 else -.8), at + .07 * i, n) for i, q in enumerate(PANES) if i != 8]          # noqa: E731

    def lean(f):
        """Every pane tipped, the way it leans already, to the height f(its height now, its root, its length, its place in the heap) in degrees."""
        o = {}
        for i, (g, p, q, *_r) in enumerate(PANES):
            d = np.subtract(q, p)
            ln, flat = float(np.linalg.norm(d)), math.hypot(d[0], d[2])
            now = math.degrees(math.atan2(d[1], flat))
            ax = np.array([-d[2], 0, d[0]]) / flat                     # turning about this lifts the tip
            th = math.radians(f(now, p[1], ln, g) - now)
            K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
            o["pane%d" % i] = [round(float(v), 2) for v in falls.eul(np.eye(3) + math.sin(th) * K + (1 - math.cos(th)) * K @ K, (0, 0, 0))]
        return o
    lie = lambda sunk: lambda now, y, ln, g: -math.degrees(math.asin(min(.8, max(0, y - sunk - .12) / ln)))          # noqa: E731  the tip on the ground
    cover = lambda sunk, up, q=0.0: lean(lambda now, y, ln, g: (now * up + q if g == "sh_b" else lie(sunk)(now, y, ln, g) + (abs(q) if ln < 9 else 0)))          # noqa: E731
    k.loop("stand", {}, [osc("sac", "rx", 3), osc("body", "y", .05, .1), osc("head", "ry", 5, .2)] + clink(.8, 1) + feel, 4.0)
    # it rows: reach, take hold, haul; the heap lags, comes on, and settles
    row = {"la_l": 0, "la_r": .03, "lc_l": .10, "lc_r": .13, "lb_l": .52, "lb_r": .55}
    haul = lambda q: [osc("body", "z", .38 * q, .42), osc("body", "rx", 4.5 * q, .30), osc("body", "y", .16 * q, .15), osc("thorax", "rx", -4 * q, .30), osc("head", "rx", 5 * q, .1), osc("sac", "rx", 5 * q, .5), osc("body", "rz", 1.2, .2)]          # noqa: E731
    k.gait("walk", .36, 1.15, .62, .8, row, {"body": [-2, 0, 0, 0, .05, 0]}, haul(1) + clink(3.4, 1, .55) + feel, tuck=12)
    k.gait("run", .50, .52, .56, .9, row, {"body": [-4, 0, 0, 0, .25, 0]}, haul(1.25) + clink(5.5, 1, .55) + feel[:2], tuck=14)
    # it scrapes the soot and the salt off the flow, jaw over jaw
    k.loop("graze", {"body": [8, 0, 0, 0, -.2, .2], "head": [16, 0, 0], **both("feel", 10, 0, 0)}, [osc("head", "rx", 5, 0, 3), osc("head", "ry", 14, .1), osc("jaw_l", "ry", 14, 0, 6), osc("jaw_r", "ry", -14, 0, 6), osc("sac", "rx", 3)] + clink(1.2, 3), 3.0)

    def drawn(t, y=0.0):
        o = {}
        for n, (x, z, hx, hz) in REST.items():
            for s, m in (("_l", 1), ("_r", -1)):
                o[n + s] = [round(-m * x * t, 2), y, round(-z * t, 2)]
        return o
    hid = {"thorax": [0, 0, 0, 0, 0, -.5], "head": [16, 0, 0, 0, -.1, -.9], **both("feel", 30, 60, 0)}
    # seen: gone in under, the panes drawn up on edge, and a ring in the glass that dies away and comes again
    e = lambda t, q: {"t": t, "pose": {**hid, "body": [0, 0, 0, 0, -.62, 0], **cover(.7, 1, q)}, "feet": drawn(1.3, .5), "attach": 1}          # noqa: E731
    k.clips["alert"] = {"cycle_s": 3.2, "keys": [e(0, 0), e(.05, 3), e(.10, -2.6), e(.15, 2), e(.20, -1.5), e(.25, 1), e(.30, -.6), e(.36, 0), e(1, 0)]}
    # not left alone: the whole heap opens, edges out, and shakes
    wide = {"body": [-7, 0, 0, 0, .1, 0], "head": [-6, 0, 0], **both("jaw", 0, 18, 0), **lean(lambda now, y, ln, g: 22 + now * .55)}
    k.loop("threat", wide, clink(4.5, 8) + [osc("body", "z", .3), osc("body", "rz", 3, .2), osc("jaw_l", "ry", 9, 0, 3), osc("jaw_r", "ry", -9, 0, 3)], 1.8)
    k.loop("sleep", {**hid, **cover(.7, .55), "body": [0, 0, 0, 0, -.7, 0]}, [osc("body", "y", .04), *clink(.7, 1)], 7.0, feet=drawn(1.3, .5), attach=1)
    k.lies += ["alert", "sleep"]
    # the heap comes down off it, pane by pane; what is left is small
    k.own_death = True
    def open_(q, tip, y):
        """The panes fallen open: each to the ground where its own root now is, whatever way the body lies."""
        o, B = {}, falls.rot([2, 0, tip])
        for i, (_, p, e, *_r) in enumerate(PANES):
            d = np.subtract(e, p)
            ln, flat = float(np.linalg.norm(d)), math.hypot(d[0], d[2])
            now = math.degrees(math.atan2(d[1], flat))
            root = float((B @ np.subtract(p, (0, 1.7, 0)))[1]) + 1.7 + y
            to = -math.degrees(math.asin(max(-.3, min(.8, (root - .14) / ln))))
            ax = np.array([-d[2], 0, d[0]]) / flat
            th = math.radians((to - now) * q)
            K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
            W = np.eye(3) + math.sin(th) * K + (1 - math.cos(th)) * K @ K
            o["pane%d" % i] = [round(float(v), 2) for v in falls.eul(B.T @ W if q > .5 else W, (0, 0, 0))]
        return o
    op = lambda q, y, rz=0: {"body": [2, 0, rz, 0, y, 0], "thorax": [4, 0, 0], "head": [10, 8, 0], **both("jaw", 0, 16, 0), "feel_l": [24, 20, 0], "feel_r": [-14, -30, 0], **open_(q, rz, y)}          # noqa: E731
    k.once("dead", [(0,), (.16, op(-.12, .3, -5)), (.18, op(-.12, .3, -5), {}, 1), (.40, op(.35, -.6, 14), drawn(.25, -.2), 1), (.54, op(.85, -.4, 34), drawn(.82, -.9), 1), (.66, op(.92, -.4, 28), drawn(.82, -.9), 1), (.80, op(1, -.4, 30), drawn(.82, -.9), 1), (1, op(1, -.4, 30), drawn(.82, -.9), 1)], 1.9)
    for q in k.clips["dead"]["keys"][3:]:
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#.", ".#", ".#"], "hind": [".#", "#."]}, "cell_m": .005, "stride_m": .16, "gauge_m": .22, "order": "in rows across: two pairs side by side, then one, and through the middle the scratch of the pane that drags",
               "doc": "A white scratch across the black glass, as if someone had drawn a nail along it, with small pricks set on either side like stitches; at the end of it lies a heap of splinters, and that is it."}


SPECIES = {"glass_beetle": glass_beetle}
