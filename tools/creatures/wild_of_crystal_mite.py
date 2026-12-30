"""The crystal mite of the barrens. Standing it is a crystal: a clump of spires on a crust of grey rock with small ones round the foot,
and nothing whatever moves (`stand`, `sleep`). The small ones are its thighs. When it goes, the clump rises straight up on eight thin
shins and slides away level, without a nod, while the legs run round under it in a wave. Seen (`alert`) it is let down where
it is, and is a crystal. `graze`: it sits on the bare stone and grinds itself round, slowly, one way and back."""
import math

import numpy as np

from make_wild import Beast, osc

LEGS = [("la", 68, 3.5), ("lb", 26, 3.7), ("lc", -18, 3.7), ("ld", -62, 3.6)]          # name, the way it points, how far
UP = 2.05                                                             # how high the crust is carried when it walks
PT = 70                                                              # how the claws are tucked in the drop
IN = 1.4                                                              # a shin folded in under its thigh lies inside the crust
REST = {}


def crystal_mite():
    k = Beast("crystal_mite", "A crystal mite: a clump of dull spires on a crust of rock, until it gets up on eight thin legs.", .25, .5)
    k.colors.update({"gem": "#5c728f", "deep": "#33435b", "light": "#8ea4ba", "core": "#b9c7d3", "rock": "#66666c", "dark": "#47474d", "dust": "#86858a", "shin": "#3c3d45", "maw": "#2a2226"})
    k.mats.update({"gem": {"kind": "crystal", "color": "gem"}, "rock": {"kind": "stone", "color": "rock"}, "shin": {"kind": "chitin", "color": "shin"}, "maw": {"kind": "matte", "color": "maw"}})
    k.finish["gem"] = {"grain": .05, "streak": 1, "top": .06, "under": .16, "edge": .16}
    k.finish["rock"] = {"grain": .16, "streak": 1, "top": .08, "under": .22, "edge": .06}
    k.bone("body", [0, UP + .7, 0])
    k.bone("head", [0, UP + .5, .9], "body")
    k.life = {"body": "body", "head": "head", "look": []}
    y = UP
    k.path("crust", "rock", [(y + .55, -1.75, .7, .40, "body"), (y + .6, -1.2, 1.35, .60, "body", {"top": .8}), (y + .65, 0, 1.75, .68, "body", {"top": .8}), (y + .6, 1.1, 1.40, .60, "body", {"top": .8}), (y + .5, 1.7, .75, .38, "body")], c=.45)
    k.path("mouth", "maw", [(y + .12, .7, .28, .16, "head"), (y + .10, 1.2, .34, .16, "head"), (y + .16, 1.6, .16, .10, "head")])
    # the spires: one tall, the rest leaning away from it
    #         root               tip                half width
    for i, (p, q, w) in enumerate((((.05, .8, -.1), (.35, 7.4, -.5), .86), ((-.55, .8, .45), (-1.75, 5.2, 1.3), .62), ((.75, .7, .55), (2.0, 4.1, 1.6), .54), ((.6, .7, -.8), (1.7, 5.0, -2.2), .60), ((-.75, .7, -.7), (-2.2, 3.7, -1.8), .50), ((0, .7, 1.0), (.1, 2.9, 2.3), .42))):
        at = lambda t: [round(p[j] + (q[j] - p[j]) * t + (y if j == 1 else 0), 3) for j in range(3)]          # noqa: E731
        k.tube("spire%d" % i, "gem", "body", [at(0) + [w * .86, w * .86], at(.55) + [w, w], at(.80) + [w * .94, w * .94], at(1) + [.05, .05]], c=round(w * .42, 3), up=[.4, 0, 1], lopsided=True)
    for n, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        hx, hz = 1.0 * c + .12, 1.0 * s
        P = lambda t, h: [round(hx + c * reach * t, 2), h, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[round(hx, 2), y + .5, round(hz, 2)], P(.36, y + 1.75), P(.86, .75), P(1, 0)]
        k.leg(n + "_l", "body", J, [22, -56, 26], 0, axis=[round(-s, 3), 0, round(c, 3)])
        k.tube(n + "a_l", "gem", n + "_l0", [J[0] + [.26, .26], P(.22, y + 1.26) + [.36, .36], P(.40, y + 1.9) + [.32, .32], P(.62, y + 2.7) + [.04, .04]], c=.13)          # a thigh that goes on past the knee to a point
        k.tube(n + "b_l", "shin", n + "_l1", [P(.33, y + 1.75) + [.15, .15], P(.60, y + .55) + [.12, .12], J[2] + [.09, .09]])
        k.tube(n + "c_l", "shin", n + "_l2", [P(.855, .78) + [.09, .09], P(1, .02) + [.03, .03]])
        REST[n] = (c * reach, s * reach)
    k.tint("light", .6, ["spire*", "l?a_*"], spots={"scale": 1.1, "min": .58, "seed": 4, "stretch": [.6, 1.8, .6]})
    k.tint("deep", .75, ["spire*"], y=[y, y + 2.4], soft=1.4)
    k.tint("core", .55, ["spire*"], y=[y + 4.2, 99], soft=1.6)
    k.tint("deep", .5, ["spire*"], spots={"scale": .9, "min": .62, "seed": 12, "stretch": [.5, 1.8, .5]})
    k.tint("dark", .7, ["crust"], spots={"scale": .9, "min": .54, "seed": 7})
    k.tint("dust", .7, ["crust"], n=[0, 1, 0], nmin=.4, spots={"scale": .7, "min": .45, "seed": 2})
    k.coats = {"wild": {}, "rose": {"colors": {"gem": "#8d727f", "deep": "#55434d", "light": "#b19da7", "core": "#d0c4ca"}}, "quartz": {"colors": {"gem": "#a9b0b8", "deep": "#6d747d", "light": "#c9cfd6", "core": "#e2e6ea"}}}
    k.look = {"rim": .35}
    motion(k)
    return k


def motion(k):
    def drawn(t, y=0.0, only=None):
        o = {}
        for n, (x, z) in REST.items():
            for s, m in (("_l", 1), ("_r", -1)):
                if only is None or n + s in only:
                    o[n + s] = [round(-m * x * t, 2), y, round(-z * t, 2)]
        return o
    down = {"body": [0, 0, 0, 0, -UP, 0]}
    for n, (x, z) in REST.items():                                    # the thighs stand up round the foot of it, the shins go in among the spires
        q = .4 / math.hypot(x, z)
        down[n + "_l0"] = [0, 0, 0, round(-x * q, 2), .5, round(-z * q, 2)]
        down[n + "_r0"] = [0, 0, 0, round(x * q, 2), .5, round(-z * q, 2)]
    k.loop("stand", dict(down), [], 6.0, feet=drawn(IN, 2.5), attach=1)
    k.loop("sleep", dict(down), [], 6.0, feet=drawn(IN, 2.5), attach=1)
    # eight legs, one after the other: behind to before along each side, the sides half a turn apart
    wave = {"ld_l": 0, "lc_l": .22, "lb_l": .44, "la_l": .66, "ld_r": .5, "lc_r": .72, "lb_r": .94, "la_r": .16}
    k.gait("walk", .22, .62, .72, .9, wave, {}, [osc("body", "ry", 1.2)], tuck=8)
    k.gait("run", .30, .26, .62, 1.0, wave, {"body": [0, 0, 0, 0, .25, 0]}, [osc("body", "ry", 2.0), osc("body", "rz", 1.0, .2)], tuck=10)
    k.loop("graze", {"body": [0, 0, 0, 0, -UP + .1, 0]}, [osc("body", "ry", 24), osc("body", "rx", 1.6, .1, 4), osc("body", "rz", 1.6, .35, 4)], 7.0, feet=drawn(.30))
    # seen on its way: it stands stock still; then lets go, and drops. In the drop the shins swing in under it and up among the spires,
    # knee over heel, so that the thighs stand the whole while; what comes down is a crystal
    def fold(deg, up, f, pitch, side=None):
        """The heels `deg` round from straight out, so near the hips that the thighs stand at `up`; `f` of the way to the seat they have when it sits."""
        o = {}
        d = float(np.interp(up - deg, [57, 66, 75, 85, 97, 109, 125, 143, 164, 186, 187], [4.22, 3.9, 3.57, 3.22, 2.86, 2.51, 2.19, 1.94, 1.77, 1.745, 1.70]))
        for n, (x, z) in REST.items():
            R = math.hypot(x, z)
            t = math.radians(pitch)                                    # the claw turns about its tip: the heel must not go with it
            sr, sy = .14 * R * math.cos(t) + .75 * math.sin(t), .14 * R * math.sin(t) - .75 * math.cos(t)
            r = (d * math.cos(math.radians(deg)) - .4 * f - .86 * R + sr - .14 * R) / R
            for s, m in (("_l", 1), ("_r", -1)):
                if side in (None, s):
                    o[n + s] = [round(m * x * r, 2), round(d * math.sin(math.radians(deg)) + .5 * f + 1.8 + sy + .75, 2), round(z * r, 2), pitch]
        return o
    seat = lambda f, y: {b: [round(v * f, 2) for v in q] for b, q in down.items() if b != "body"} | {"body": [0, 0, 0, 0, y, 0]}          # noqa: E731
    k.once("alert", [(0,), (.50,), (.52, {}, {}, 1), (.55, seat(.1, .35), fold(-62, 50, .1, PT), 1), (.575, seat(.3, .45), fold(-100, 55, .3, PT), 1), (.60, seat(.55, .1), fold(-128, 58, .55, PT), 1),
                      (.602, seat(.57, .05), fold(-130, 106, .57, PT), 1), (.64, seat(.85, -.9), fold(-165, 71, .85, PT * .4), 1), (.68, dict(down), drawn(IN, 2.5), 1), (1, dict(down), drawn(IN, 2.5), 1)], 1.8)
    k.clips["alert"]["even"] = True
    k.lies += ["stand", "sleep"]
    for q in k.clips["alert"]["keys"][8:]:
        q["lies"] = True
    k.lies.append("alert")
    # pushed over: the legs let go one side first, the spires go down with their whole length, and it is a broken crystal
    k.own_death = True
    curl = lambda a, b, up: {**fold(a, 52, 0, 0, "_l"), **fold(b, up, 1.5, 70, "_r")}          # noqa: E731  the side it lies on has its thighs shut against the spires
    side = lambda a, y: {"body": [0, 14, a, 0, y, 0], **{b: [round(v * 1.5, 2) for v in q] for b, q in down.items() if b.endswith("_r0")}}                 # noqa: E731
    k.once("dead", [(0,), (.22, {"body": [0, 0, -7, 0, .1, 0]}, {}), (.24, {"body": [0, 0, -7, 0, .1, 0]}, {}), (.38, side(40, -.2), curl(-50, -80, 88), 1), (.55, side(80, -1.4), curl(-60, -82, 88), 1), (.66, side(79, -1.4), curl(-72, -82, 88), 1), (.80, side(80, -1.4), curl(-84, -82, 88), 1), (1, side(80, -1.4), curl(-92, -82, 88), 1)], 1.5)
    k.clips["dead"]["keys"][2]["attach"] = 1
    for q in k.clips["dead"]["keys"][4:]:
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#"], "hind": ["#"]}, "cell_m": .008, "stride_m": .11, "gauge_m": .24, "order": "two dotted lines, so close set that they are nearly drawn",
               "doc": "Two rows of dots in the grey dust, straight as if ruled, that stop at a crystal; and a ring rubbed bright in the rock wherever it has sat."}


SPECIES = {"crystal_mite": crystal_mite}
