"""The shore crab. It goes sideways and no other way: in `walk` and `run` it stands turned a quarter to its left, so that its right
side leads and the way it goes is still the way every beast goes (+z). When it stops it faces you. Eight legs, each foot turned about
with the body and stepping along the way; the claws are arms of three joints with a thumb."""
import math

from make_wild import Beast, osc, r

LEGS = [("la", 2.55, 1.25, 34, 5.2), ("lb", 2.85, .35, 8, 5.7), ("lc", 2.65, -.6, -16, 5.6), ("ld", 2.2, -1.45, -44, 4.7)]      # name, hip x, hip z, the way it points, how far
REST = {}
Q = ["la", "lb", "lc", "ld"]


def crab():
    k = Beast("crab", "A shore crab: a broad toothed shell, eyes on short stalks, two honest claws; it goes sideways and gives way backwards.", .25, .22)
    k.colors.update({"shell": "#4d5138", "deep": "#2b2e22", "light": "#7b7a55", "sand": "#a1946c", "belly": "#b5a67c", "leg": "#5d5b3e", "claw": "#62603f", "tip": "#251f1a", "red": "#8a4a2c", "eye": "#0f0c0b"})
    k.mats.update({"shell": {"kind": "chitin", "color": "shell"}, "leg": {"kind": "chitin", "color": "leg"}, "claw": {"kind": "chitin", "color": "claw"}, "tip": {"kind": "chitin", "color": "tip"}, "belly": {"kind": "chitin", "color": "belly"}})
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .16, "streak": 1, "top": .12, "under": .22, "edge": .09}
    k.bone("body", [0, 2.2, 0])
    k.bone("head", [0, 2.25, 1.9], "body")
    k.bone("eye_l", [.95, 2.45, 2.35], "head", True)
    k.bone("arm_l", [2.1, 1.75, 1.9], "body", True)
    k.bone("wrist_l", [4.1, 1.85, 3.4], "arm_l", True)
    k.bone("hand_l", [3.75, 1.8, 4.5], "wrist_l", True)
    k.bone("thumb_l", [2.7, 2.15, 5.75], "hand_l", True)
    k.bone("jaw", [0, 1.6, 2.3], "head")
    k.life = {"body": "body", "head": "head", "look": []}
    # the shell: broadest before the middle, drawn in behind; its rim a row of teeth
    k.along("shell", "shell", "body", [(-2.75, 0, 2.05, 1.35, .42), (-1.9, 0, 2.2, 2.25, .74), (-.5, 0, 2.35, 3.25, .94), (.75, 0, 2.38, 3.85, .98), (1.55, 0, 2.32, 3.6, .84), (2.15, 0, 2.2, 2.75, .62), (2.6, 0, 2.15, 1.7, .36)], c=.55, top=.70, bot=.86)
    k.along("under", "belly", "body", [(-2.3, 0, 1.45, 1.0, .30), (-.8, 0, 1.32, 2.2, .38), (.8, 0, 1.32, 2.7, .40), (2.0, 0, 1.45, 1.9, .34)], c=.2)
    k.along("apron", "belly", "body", [(-2.35, 0, 1.22, .55, .18), (-1.0, 0, 1.0, .62, .14), (.3, 0, .98, .22, .10)])
    for i, (x, z, a, s) in enumerate(((3.70, .85, 62, .62), (3.72, 1.45, 48, .62), (3.38, 1.98, 36, .58), (2.72, 2.35, 24, .52))):
        d = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        k.tube("tooth%d_l" % i, "shell", "body", [[x - d[0] * .45, 2.22, z - d[1] * .45, .30, .20], [x + d[0] * s, 2.30, z + d[1] * s, .05, .05]])
    k.tube("brow", "shell", "body", [[-.62, 2.32, 2.72, .22, .16], [0, 2.30, 2.92, .24, .18], [.62, 2.32, 2.72, .22, .16]], up=[0, 1, 0])
    k.along("mouth_l", "claw", "jaw", [(2.05, .42, 1.62, .38, .46), (2.72, .40, 1.62, .33, .40)])
    k.tube("stalk_l", "leg", "eye_l", [[.85, 2.35, 2.3, .15, .15], [1.05, 2.72, 2.72, .15, .15]])
    k.along("eye_l", "eye", "eye_l", [(2.62, 1.07, 2.80, .20, .19), (3.0, 1.10, 2.84, .17, .16)], c=.06)
    for i, (x1, z1) in enumerate(((.55, 4.2), (.28, 3.7))):
        k.tube("feel%d_l" % i, "leg", "head", [[.42 - .2 * i, 2.1, 2.6, .05, .05], [x1, 2.35, z1, .02, .02]])
    # the claws
    k.tube("arm_l", "claw", "arm_l", [[2.0, 1.75, 1.7, .46, .44], [3.1, 1.85, 2.45, .54, .52], [4.15, 1.88, 3.35, .46, .44]])
    k.tube("wrist_l", "claw", "wrist_l", [[4.15, 1.88, 3.15, .42, .42], [4.25, 1.92, 3.9, .62, .58], [3.85, 1.85, 4.55, .46, .44]])
    k.tube("wristspike_l", "claw", "wrist_l", [[3.75, 2.0, 3.85, .16, .16], [3.25, 2.05, 4.05, .03, .03]])
    k.tube("hand_l", "claw", "hand_l", [[3.95, 1.8, 4.2, .46, .52], [3.55, 1.82, 4.9, .66, .92], [2.95, 1.78, 5.7, .60, .92], [2.55, 1.58, 6.2, .46, .56]], up=[0, 1, 0])
    k.tube("finger_l", "claw", "hand_l", [[2.68, 1.42, 6.0, .34, .42], [2.05, 1.32, 6.85, .26, .30], [1.45, 1.48, 7.45, .06, .08]], up=[0, 1, 0])
    k.tube("thumb_l", "claw", "thumb_l", [[2.86, 2.28, 5.6, .32, .36], [2.10, 2.42, 6.65, .26, .28], [1.42, 1.86, 7.50, .06, .08]], up=[0, 1, 0])
    for n, hx, hz, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        P = lambda t, y: [round(hx + c * reach * t, 2), y, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[hx, 1.7, hz], P(.44, 3.05), P(.76, 1.35), P(1, 0)]
        k.leg(n + "_l", "body", J, [18, -44, 20], 0, axis=[round(-s, 3), 0, round(c, 3)])
        up = [0, 1, 0]
        k.tube(n + "a_l", "leg", n + "_l0", [P(-.08, 1.55) + [.30, .34], P(.22, 2.42) + [.30, .46], P(.46, 3.08) + [.24, .32]], up=up)
        k.tube(n + "b_l", "leg", n + "_l1", [P(.43, 3.12) + [.23, .30], P(.62, 2.20) + [.24, .34], P(.77, 1.32) + [.17, .22]], up=up)
        k.tube(n + "c_l", "leg", n + "_l2", [P(.755, 1.45) + [.17, .20], P(.88, .70) + [.13, .16], P(1.0, .02) + [.03, .03]], up=up)
        REST[n] = (J[3][0], J[3][2])
    shell = ["shell", "tooth*", "brow"]
    k.tint("light", .7, ["shell"], spots={"scale": .55, "min": .60, "seed": 4})
    k.tint("deep", .75, ["shell"], spots={"scale": .8, "min": .58, "seed": 11})
    k.tint("sand", .75, ["shell"], ball={"at": [0, 3.3, -1.7], "r": [1.5, .9, 1.0]}, soft=.5)
    k.tint("deep", .8, ["shell"], ax=[.9, 1.25], y=[2.5, 9], z=[-1.2, .8], soft=.2)                                      # the grooves that make a face of its back
    k.tint("sand", .55, shell, spots={"scale": .28, "min": .70, "seed": 9})
    k.tint("deep", .6, ["l?a_*", "l?b_*"], spots={"scale": .5, "min": .56, "seed": 2})
    k.tint("sand", .6, ["l?b_*", "l?c_*", "wrist_*"], spots={"scale": .5, "min": .62, "seed": 6})
    k.tint("belly", .75, ["hand_*", "arm_*", "finger_*"], n=[0, -1, 0], nmin=.2)
    k.tint("light", .5, ["hand_*", "wrist_*", "thumb_*"], spots={"scale": .4, "min": .62, "seed": 8})
    k.tint("tip", .85, ["thumb_*", "finger_*"], z=[6.7, 9], soft=.4)
    k.tint("red", .5, ["hand_*", "l?c_*", "wrist_*"], spots={"scale": .7, "min": .60, "seed": 14})
    k.coats = {"green": {}, "red": {"colors": {"shell": "#573a2b", "deep": "#33221b", "light": "#7d5a41", "leg": "#654534", "claw": "#6f4634", "belly": "#b98a57"}}, "sand": {"colors": {"shell": "#87795a", "deep": "#574d39", "light": "#a99a75", "leg": "#8b7d5b", "claw": "#8f7f5c", "belly": "#c4b793", "red": "#8d6f4c"}}}
    k.look = {"rim": .4}
    motion(k)
    return k


def sides(b, *v):
    v = list(v)
    return {b + "_l": v, b + "_r": [v[0], -v[1], -v[2], *([-v[3], *v[4:]] if len(v) > 3 else [])]}


def quarter(deg, near=1.0):
    """Every foot turned about the middle of the animal, as far as its body is, and drawn in to `near` of its reach (so there is some left to step with)."""
    a = math.radians(deg)
    out = {}
    for n, (x, z) in REST.items():
        for s, m in (("_l", 1), ("_r", -1)):
            px, pz = m * x, z
            out[n + s] = [r((px * math.cos(a) + pz * math.sin(a)) * near - px, 2), 0, r((pz * math.cos(a) - px * math.sin(a)) * near - pz, 2)]
    return out


def motion(k):
    look = [osc("eye_l", "rz", 5, 0, 1), osc("eye_r", "rz", 5, .3, 1), osc("eye_l", "rx", 6, .2, 2), osc("eye_r", "rx", 6, .6, 2)]
    chew = [osc("jaw", "x", .07, 0, 5)]
    four = {}
    for i, n in enumerate(Q):
        four[n + "_l"] = [0, .5, .08, .58][i]
        four[n + "_r"] = [.5, 0, .58, .08][i]
    k.loop("stand", {}, [osc("body", "y", .07), osc("wrist_l", "ry", 2, .2), osc("wrist_r", "ry", -2, .5)] + look + chew, 3.4)
    tucked = {**sides("arm", 0, -12, 0), **sides("wrist", 0, -8, 0)}
    # sideways: the legs before reach and pull, those behind push
    k.gait("walk", .24, .36, .62, 1.0, four, {"body": [0, 90, 0, 0, .3, 0], **tucked}, [osc("body", "y", .08, .1, 2), osc("body", "rz", 1.5, .1, 2), osc("body", "ry", 3)] + look, tuck=0, feet=quarter(90, .80))
    k.gait("run", .32, .18, .52, 1.3, four, {"body": [0, 90, 0, 0, .45, 0], **tucked, **sides("eye", -20, 0, 0)}, [osc("body", "y", .12, .1, 2), osc("body", "rz", 2.5, .1, 2), osc("body", "ry", 5)], tuck=0, feet=quarter(90, .80))
    # it picks the stones over, a claw for each bite, and hands it in
    pick = lambda t, a, b: {"t": t, "pose": {"body": [5, 0, 0, 0, -.1, 0], "arm_l": [12 - 16 * a, 10 - 24 * a, 0], "wrist_l": [8 * (1 - a), 4 - 44 * a, 0], "hand_l": [14 - 26 * a, -34 * a, 0], "thumb_l": [-16 * (1 - a) * (t * 10 % 2 > .7), 0, 0],      # noqa: E731
                                             "arm_r": [12 - 16 * b, -10 + 24 * b, 0], "wrist_r": [8 * (1 - b), -4 + 44 * b, 0], "hand_r": [14 - 26 * b, 34 * b, 0], "thumb_r": [-16 * (1 - b) * (t * 10 % 2 < .7), 0, 0], "eye_l": [14, 0, 0], "eye_r": [14, 0, 0]}}
    k.clips["graze"] = {"cycle_s": 3.0, "keys": [pick(0, 0, 0), pick(.12, .1, .7), pick(.22, 0, 1), pick(.34, 0, 1), pick(.48, 0, .1), pick(.60, .7, 0), pick(.70, 1, 0), pick(.84, 1, .1), pick(1, 0, 0)], "osc": chew}
    # seen: up on stiff legs, the claws open before it
    k.loop("alert", {"body": [-8, 0, 0, 0, .75, 0], **sides("arm", -6, 14, 0), **sides("wrist", -6, 12, 0), **sides("thumb", -20, 0, 0), **sides("eye", -10, 0, -6)}, [osc("body", "ry", 2.5), osc("body", "y", .05, .1, 3)] + look, 2.2)
    # and if one comes on: both claws up and wide, and backwards, a step at a time
    REAR = {"la": -.5, "lb": 0, "lc": .1, "ld": .2}

    def back(t, z, lift, clap, sway):
        feet = {}
        for i, n in enumerate(Q):
            for s, m in (("_l", 1), ("_r", -1)):
                mine = lift if (i + (m > 0)) % 2 else -lift
                feet[n + s] = [0, r(max(0, mine), 2), r(z + REAR[n], 2)]
        return {"t": t, "pose": {"body": [-27, sway, 0, 0, .95, r(z - .2, 2)], **sides("arm", -34, 30, 14), **sides("wrist", -18, 40, 0), **sides("hand", -8, 26, 0), **sides("thumb", -30 + clap, 0, 0), **sides("eye", 18, 0, -10), "jaw": [0, 0, 0]}, "feet": feet}
    k.clips["threat"] = {"cycle_s": 1.9, "keys": [back(0, .7, 0, 0, 0), back(.12, .3, .8, 0, 5), back(.24, -.1, 0, 0, 6), back(.36, -.5, -.8, 0, -4), back(.48, -.9, 0, 0, -6), back(.56, -.8, 0, 28, 0), back(.62, -.8, 0, 0, 0), back(.70, -.8, 0, 28, 0), back(.78, -.7, 0, 0, 0), back(.90, 0, .5, 0, 3), back(1, .7, 0, 0, 0)]}
    fold = {}
    for n, (x, z) in REST.items():
        for s, m in (("_l", 1), ("_r", -1)):
            fold[n + s] = [r(m * x * .06, 2), 0, r(z * .1, 2)]
    k.loop("sleep", {"body": [4, 0, 0, 0, -.9, 0], **sides("arm", 0, -10, 0), **sides("wrist", 0, -24, 0), **sides("hand", 0, -14, 0), **sides("eye", 62, 0, 0)}, [osc("jaw", "x", .05, 0, 4), osc("body", "y", .03)], 6.0, feet=fold)
    k.lies.append("sleep")
    # over on its back; the legs run on a little, and fold in over it
    k.own_death = True

    def drawn(t, y, wag=0.0):
        o = {}
        for i, (n, (x, z)) in enumerate(REST.items()):
            for s, m in (("_l", 1), ("_r", -1)):
                w = wag * (1 if (i + (m > 0)) % 2 else -1)
                o[n + s] = [r(-m * x * t, 2), r(y + w * .4, 2), r(-z * t + w, 2)]
        return o
    over = lambda a, c: {"body": [0, 0, a, 0, 1.0, 0], **sides("arm", -14 * c, 16 - 26 * c, 0), **sides("wrist", 0, 10 - 40 * c, 0), **sides("hand", 0, -20 * c, 0), **sides("thumb", -22 * (1 - c), 0, 0)}      # noqa: E731
    k.once("dead", [(0,), (.14, {"body": [-10, 0, 46, 0, 1.6, 0]}, drawn(.1, 1.0)), (.30, over(178, 0), drawn(.15, .2, .7)), (.40, over(171, 0), drawn(.18, .2, -.8)), (.50, over(182, .1), drawn(.24, .3, .7)), (.62, over(178, .3), drawn(.34, .3, -.4)), (.80, over(178, .8), drawn(.52, .3, .1)), (.92, over(178, 1), drawn(.62, .3)), (1, over(178, 1), drawn(.62, .3))], 1.7)
    ks = k.clips["dead"]["keys"]
    ks[1]["attach"] = .6
    for q in ks[2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#..", ".#.", ".#."], "hind": [".#", ".#", "#."]}, "cell_m": .004, "stride_m": .24, "gauge_m": .10, "order": "two rows of pricks, four and four, beside each other across the way it went",
               "doc": "Stitches in the wet sand, two seams side by side, and no telling from them which way the thing was looking."}


SPECIES = {"crab": crab}
