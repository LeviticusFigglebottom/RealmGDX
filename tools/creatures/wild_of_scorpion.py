"""The scorpion of the red canyon, a hand long: a low jointed plate of a body on eight legs, the claws out before it, the tail carried
over its back. The legs go in a ripple, from the hindmost to the foremost, the two sides half a turn apart, so that five are down when three are up. `threat`:
it faces you, claws open, the tail high and trembling. `back` is the same beast giving ground: a gait like `walk`, to be played with the
way gone counted backwards. `strike`: the claws shut and the sting comes over the head."""
import math

from make_wild import Beast, osc

LEGS = [("la", .95, 2.15, 56, 2.5), ("lb", 1.05, 1.60, 20, 2.9), ("lc", 1.05, 1.00, -16, 3.2), ("ld", .95, .45, -50, 3.8)]          # name, hip x, hip z, the way it points, how far
TAIL = [(1.00, -3.05), (1.00, -3.95), (1.00, -4.90), (1.00, -5.95), (1.00, -7.10)]
REST = {}


def scorpion():
    k = Beast("scorpion", "A scorpion a hand long: low jointed plates, eight legs, claws out before it and the tail over its back.", .2, .22)
    k.colors.update({"shell": "#4e362b", "deep": "#2c1f1a", "light": "#6f503e", "leg": "#79624a", "legdark": "#524032", "claw": "#472c23", "seam": "#8f7350", "sting": "#1f1614", "soft": "#80684e", "coat": "#4e362b", "eye": "#0c0908"})
    for m, kind in (("shell", "chitin"), ("claw", "chitin"), ("leg", "chitin"), ("sting", "chitin"), ("soft", "matte")):
        k.mats[m] = {"kind": kind, "color": m}
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .12, "streak": 2, "top": .10, "under": .22, "edge": .10}
    k.bone("body", [0, 1.05, .9])
    k.bone("belly", [0, 1.05, .1], "body")
    k.bone("belly2", [0, 1.03, -1.5], "belly")
    for i, q in enumerate(TAIL):
        k.bone("tail%d" % i, [0, *q], "tail%d" % (i - 1) if i else "belly2")
    k.bone("arm_l", [.60, 1.0, 2.75], "body", True)
    k.bone("fore_l", [1.95, 1.15, 3.35], "arm_l", True)
    k.bone("claw_l", [1.70, 1.10, 4.75], "fore_l", True)
    k.bone("nip_l", [2.05, 1.12, 5.95], "claw_l", True)
    k.life = {"body": "body", "look": []}
    # the shield over the head; seven plates behind it, each a little over the next
    k.path("shield", "shell", [(1.02, .15, 1.20, .46, "body"), (1.10, .9, 1.22, .50, "body", {"top": .75}), (1.08, 2.0, 1.02, .44, "body", {"top": .75}), (1.00, 2.80, .74, .30, "body")], c=.22)
    k.path("under", "soft", [(.72, 2.4, .60, .20, "body"), (.66, .8, .90, .26, "body"), (.70, -1.0, .95, .26, "belly"), (.80, -2.7, .55, .24, "belly2")], c=.12)
    P = [(.25, 1.18), (-.35, 1.28), (-.95, 1.32), (-1.55, 1.26), (-2.10, 1.08), (-2.60, .84)]
    for i, (z, w) in enumerate(P):
        b = "belly" if i < 3 else "belly2"
        k.path("plate%d" % i, "shell", [(1.02, z + .06, w * .93, .40 - .012 * i, b), (1.06, z - .62, w, .47 - .02 * i, b)], c=.18)
    for i in range(5):
        (y, z), z1 = TAIL[i], (TAIL[i + 1][1] if i < 4 else -8.10)
        w = (.40, .37, .35, .33, .31)[i]
        if i < 4:
            k.tube("ring%d" % i, "shell", "tail%d" % i, [[0, y, z + .14, w * .72, w * .72], [0, y, (z + z1) / 2 - .1, w, w * 1.05], [0, y, z1 + .02, w * .86, w * .92]])
        else:                                                         # the bulb and the sting, hooked upwards: over the back it points forward and down
            k.tube("bulb", "shell", "tail4", [[0, y, z + .12, .20, .20], [0, y - .02, z - .42, .40, .42], [0, y + .06, z - .92, .22, .24]])
            k.tube("sting", "sting", "tail4", [[0, y + .05, z - .85, .17, .17], [0, y + .32, z - 1.38, .10, .10], [0, y + .78, z - 1.62, .02, .02]])
    k.tube("arma_l", "shell", "arm_l", [[.55, 1.0, 2.55, .22, .22], [1.30, 1.10, 2.85, .27, .27], [2.0, 1.15, 3.35, .24, .24]])
    k.tube("armb_l", "claw", "fore_l", [[1.98, 1.15, 3.25, .22, .24], [2.02, 1.18, 4.0, .33, .32], [1.72, 1.10, 4.72, .19, .19]])
    k.tube("palm_l", "claw", "claw_l", [[1.70, 1.10, 4.65, .22, .20], [1.82, 1.13, 5.25, .50, .38], [1.90, 1.12, 5.95, .46, .34]])
    k.tube("fing_l", "claw", "claw_l", [[1.62, 1.12, 5.85, .19, .20], [1.52, 1.12, 6.7, .13, .14], [1.72, 1.12, 7.35, .03, .04]])
    k.tube("nip_l", "claw", "nip_l", [[2.14, 1.12, 5.85, .18, .20], [2.20, 1.12, 6.7, .12, .13], [1.84, 1.12, 7.35, .03, .04]])
    k.bone("chel_l", [.24, .95, 2.7], "body", True)                       # the mouth parts, short, working
    k.tube("chel_l", "claw", "chel_l", [[.24, .96, 2.65, .19, .17], [.23, .92, 3.15, .14, .13], [.16, .88, 3.42, .03, .04]])
    k.on("eye_l", "eye", "body", None, [(-.10, 0, .07, .08), (.10, 0, .07, .08)], at=[.15, 1.44, 1.72])
    for n, hx, hz, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        Q = lambda t, y: [round(hx + c * reach * t, 2), y, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[hx, .85, hz], Q(.38, 1.65), Q(.74, .60), Q(1, 0)]
        k.leg(n + "_l", "body", J, [18, -48, 24], 0, axis=[round(-s, 3), 0, round(c, 3)])
        k.tube(n + "a_l", "leg", n + "_l0", [J[0] + [.17, .20], Q(.20, 1.32) + [.19, .24], Q(.41, 1.62) + [.13, .15]], caps=[False, True])
        k.tube(n + "b_l", "leg", n + "_l1", [Q(.33, 1.70) + [.12, .14], Q(.755, .56) + [.085, .09]], caps=[True, False])
        k.tube(n + "c_l", "leg", n + "_l2", [Q(.715, .66) + [.078, .083], Q(1.03, .02) + [.03, .03]], caps=[False, False])
        REST[n] = (c * reach, s * reach)
    k.tint("seam", .85, ["plate*"], z=[-9, 9], n=[0, 0, -1], nmin=.4)
    k.tint("deep", .7, ["plate*", "shield"], ax=[0, .16], y=[1.2, 9])
    k.tint("light", .55, ["plate*", "shield", "ring*"], spots={"scale": .55, "min": .56, "seed": 14})
    k.tint("deep", .6, ["plate*", "shield", "palm_*"], spots={"scale": .5, "min": .62, "seed": 31})
    k.tint("light", .55, ["palm_*", "armb_*", "arma_*"], n=[0, 1, 0], nmin=.5, spots={"scale": .5, "min": .46, "seed": 7})
    k.tint("sting", .6, ["fing_*", "nip_*"], z=[6.4, 9], soft=.4)
    k.tint("legdark", .8, ["l?b_*", "l?c_*"], y=[-9, .75], soft=.2)
    k.tint("legdark", .7, ["l?a_*"], spots={"scale": .4, "min": .58, "seed": 5})
    k.tint("deep", .6, ["ring3", "bulb"])
    k.coats = {"wild": {}, "black": {"colors": {"shell": "#292424", "deep": "#171414", "light": "#423a37", "claw": "#251f1f", "leg": "#3b302a", "legdark": "#251f1c", "seam": "#5a4d41", "soft": "#4c4239"}}, "straw": {"colors": {"shell": "#8c7046", "deep": "#5a4730", "light": "#a88d5f", "claw": "#7b6040", "leg": "#a18a5c", "legdark": "#7b6643", "seam": "#b39c70", "soft": "#a48f68"}}}
    k.look = {"rim": .4}
    motion(k)
    return k


def motion(k):
    def both(b, *v):
        o = list(v) + [0] * (6 - len(v))
        return {b + "_l": o, b + "_r": [o[0], -o[1], -o[2], -o[3], o[4], o[5]]}

    def curl(*a):
        return {"tail%d" % i: [v, 0, 0] for i, v in enumerate(a)}
    arms = lambda sh, el, wr, nip, lift=0: {**both("arm", lift, sh, 0), **both("fore", 0, el, 0), **both("claw", 0, wr, 0), **both("nip", 0, nip, 0)}          # noqa: E731
    over = curl(42, 40, 44, 46, 34)
    chew = [osc("chel_l", "rx", 7, 0, 4), osc("chel_r", "rx", 7, .5, 4)]
    k.loop("stand", {"body": [0, 0, 0, 0, -.2, 0], **arms(4, 0, 2, 3), **over}, [osc("tail0", "rx", 2, 0), osc("tail2", "rx", 2.5, .15), osc("tail1", "ry", 2, .3), osc("body", "y", .03, .1), osc("nip_l", "ry", 3, 0, 2), osc("nip_r", "ry", -3, .3, 2)] + chew, 4.6)
    ripple = {n + s: round((j * .25 + (.5 if s == "_r" else 0)) % 1, 3) for j, n in enumerate(("ld", "lc", "lb", "la")) for s in ("_l", "_r")}
    sway = lambda q: [osc("body", "ry", 1.8 * q, .1), osc("body", "rz", 1.4 * q, .3), osc("body", "y", .05 * q, .05, 2), osc("belly", "ry", -2 * q, .2), osc("belly2", "ry", -2.5 * q, .3), osc("tail0", "ry", 3 * q, .35), osc("tail0", "rx", 1.5 * q, .1, 2), osc("tail2", "rx", 2 * q, .25, 2), osc("arm_l", "ry", 2 * q, .4), osc("arm_r", "ry", 2 * q, .4)]          # noqa: E731
    k.gait("walk", .28, .55, .66, .6, ripple, {"body": [-1, 0, 0, 0, -.1, 0], **arms(2, 0, 4, 2, -3), **over}, sway(1), tuck=10)
    k.gait("run", .36, .28, .60, .7, ripple, {"body": [-2, 0, 0, 0, .14, 0], **arms(-4, -4, -4, 0, -4), **curl(28, 26, 30, 34, 30)}, sway(1.3), tuck=12)
    high = {"body": [-9, 0, 0, 0, .28, 0], "belly": [3, 0, 0], "belly2": [4, 0, 0], **arms(20, -16, -10, 20, -14), **curl(60, 26, 22, 40, 44)}
    k.gait("back", .22, .50, .66, .6, ripple, high, sway(.8) + [osc("tail3", "rx", 3, 0, 6)], tuck=10)
    # it hears you through its feet: everything stops, the claws a little open, the tail comes up
    k.loop("alert", {"body": [-3, 0, 0, 0, .14, 0], **arms(12, -6, -4, 13, -6), **curl(50, 34, 36, 42, 38)}, [osc("tail4", "rx", 2, 0, 2)], 3.0)
    k.loop("threat", high, [osc("tail3", "rx", 4, 0, 14), osc("tail0", "rx", 3, .1, 2), osc("body", "ry", 3, 0), osc("body", "rx", 1.2, .2, 2), osc("arm_l", "ry", 5, 0), osc("arm_r", "ry", -5, .4), osc("nip_l", "ry", 7, 0, 3), osc("nip_r", "ry", -7, .3, 3)], 1.8)
    wound = {**high, "body": [-10, 0, 0, 0, .22, -.5], **curl(46, 18, 22, 40, 40), **arms(24, -18, -10, 26, -14)}
    stab = {**high, "body": [4, 0, 0, 0, .42, 1.0], "belly": [6, 0, 0], "belly2": [12, 0, 0], **curl(70, 40, 24, 8, 4), **arms(0, 2, 6, -4, -4)}
    k.once("strike", [(0, high), (.26, wound), (.38, stab), (.50, stab), (.76, wound), (1, high)], .9)
    # claws in to the mouth by turns, tearing
    eat = {**arms(8, -52, -34, 2, 2), **curl(36, 34, 40, 44, 34)}
    k.loop("graze", eat, [osc("fore_l", "ry", 10, 0, 2), osc("fore_r", "ry", 10, 0, 2), osc("arm_l", "rx", 4, .2, 2), osc("arm_r", "rx", 4, .7, 2), osc("chel_l", "rx", 12, 0, 6), osc("chel_r", "rx", 12, .5, 6), osc("body", "rx", 1, 0, 2)], 2.6)

    def drawn(t, y=0.0):
        o = {}
        for n, (x, z) in REST.items():
            for s, m in (("_l", 1), ("_r", -1)):
                o[n + s] = [round(-m * x * t, 2), y, round(-z * t, 2)]
        return o
    # flat under a stone, the claws before its face, the tail laid down beside it
    k.loop("sleep", {"body": [0, 0, 0, 0, -.50, 0], **arms(16, -58, -36, 0), "tail0": [2, 28, 0], "tail1": [0, 46, 0], "tail2": [0, 50, 0], "tail3": [0, 50, 0], "tail4": [0, 40, 0]}, [osc("belly", "rx", .5)], 6.0, feet=drawn(.12))
    k.lies.append("sleep")
    k.own_death = True

    def fall(y, rz, t, a, nip=6):
        """t: how far the tail has come down, 0 over the back to 1 out on the ground behind it, to one side."""
        side = (18, 26, 26, 22, 16)
        return {"body": [0, 0, rz, 0, y, 0], "belly": [0, 4 * t, 0], "belly2": [0, 6 * t, 0], **arms(a, -12 * max(0, t), -14 * max(0, t), nip, 3 * t), **{"tail%d" % i: [round(v * (1 - t) + (4 if i == 0 else 0) * t, 1), side[i] * t, 0] for i, v in enumerate((42, 40, 44, 46, 34))}}
    def furled(t, lean=(40, 32, 26, 22), y=.25):
        """The legs laid back along its flanks, one over the other as an umbrella's ribs, almost straight."""
        o = {}
        for q in [q for q in k.legs if q["name"].endswith("_l")]:
            (hx, _, hz), (x, _, z) = q["joints"][0], q["joints"][-1]
            reach = .88 * sum(math.dist(a, b) for a, b in zip(q["joints"], q["joints"][1:]))
            a = math.radians(lean["abcd".index(q["name"][1])])
            dx, dz = hx + reach * math.sin(a) - x, hz - reach * math.cos(a) - z
            for s, m in (("_l", 1), ("_r", -1)):
                o[q["name"][:2] + s] = [round(m * dx * t, 2), round(y * t, 2), round(dz * t, 2)]
        return o
    f = furled(1)
    k.once("dead", [(0, {"body": [0, 0, 0, 0, -.2, 0], **arms(4, 0, 2, 3), **over}), (.10, {**high}), (.24, fall(-.1, -5, -.2, 16, 22)), (.44, fall(-.45, 6, .5, 4), furled(.55, y=2.2)), (.56, fall(-.5, 2, 1, -4), f), (.66, fall(-.5, 0, .86, -2), f), (.78, fall(-.5, 1, 1, -4), f), (1, fall(-.5, 1, 1, -4, 3), f)], 1.8)
    for q in k.clips["dead"]["keys"][4:]:
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#..#", ".#.."], "hind": ["#.", ".#", "#."]}, "cell_m": .0035, "stride_m": .08, "gauge_m": .11, "order": "rows of pricks in slanting fours down either side, no line between them",
               "doc": "Two bands of pinpricks and between them nothing: its tail does not touch the ground. Shake out your boots."}


SPECIES = {"scorpion": scorpion}
