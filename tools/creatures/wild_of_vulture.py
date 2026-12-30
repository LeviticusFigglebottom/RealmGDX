"""STATE: unfinished, stopped by order 12-23. Flight reads well; still wrong: hidden wing's fingers show under the closed one, feet 59 mm in the ground mid-`dead`, sleep's neck stands up.

The vulture: a hunched cloak with a bare neck let into a pale ruff; in the air two broad boards with six fingers each, held in a shallow V,
and hardly a head. Its closed wing (`shell`) and its open one (`wing0`, `wing1`) are two things: whichever is not worn is inside the body.
`walk` is its sidelong hop. `mantle`: wings half open over what it has. `sun`: spread, its back to the light.

The parts all large birds share are here too: wings that open and shut (open_wing, wear), used by wild_of_gull.py."""
import math

from make_wild import Beast, bring, mix, osc


def quill(k, n, mat, bone, x, y, z, deg, ln, w, up=0.0):
    """One flight feather, a flat blade that points deg back from straight out."""
    a = math.radians(deg)
    dx, dz = math.cos(a), -math.sin(a)
    k.tube(n, mat, bone, [[x, y, z, w, .09], [x + dx * ln, y + up, z + dz * ln, w * .62, .04]], up=[0, 1, 0])


def euler_of(R):
    """The angles (YXZ, degrees) of a turn."""
    x = math.asin(max(-1, min(1, -R[1][2])))
    return [round(math.degrees(v), 2) for v in (x, math.atan2(R[0][2], R[2][2]), math.atan2(R[1][0], R[1][1]))]


def fold(x, y, z, arm, bend=0, roll=-50):
    """Pose of the hidden wing: it lies back along the inside of the body on edge, the leading edge up; the wrist is drawn in to the
    shoulder by `arm`, so that the wing grows out of the shoulder as it opens."""
    c, s = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    X, Zc = (0, 0, -1), (c, -s, 0)                                   # where +x (outward) and +z (the leading edge) of the left wing go
    Yc = (Zc[1] * X[2] - Zc[2] * X[1], Zc[2] * X[0] - Zc[0] * X[2], Zc[0] * X[1] - Zc[1] * X[0])
    e = euler_of([[X[i], Yc[i], Zc[i]] for i in range(3)])
    return {"wing0_l": e + [-x, y, z], "wing0_r": [e[0], -e[1], -e[2], x, y, z], "wing1_l": [0, -bend, 0, -arm, 0, 0], "wing1_r": [0, bend, 0, arm, 0, 0]}


def wide(up=0, back=0, bend=0, tip=0, twist=0, left=None):
    """Both wings open: lift of the arm, how far swept back, the wrist's bend back, lift of the hand, twist."""
    o = {"wing0_l": [twist, back, up], "wing0_r": [twist, -back, -up], "wing1_l": [0, bend, tip], "wing1_r": [0, -bend, -tip]}
    return o


def beat(a, b, at=0.0, k=1, tw=8, reach=8):
    """The beat: the hand after the arm, the edge turned as it comes down, the wrist drawn in as it goes up."""
    o = []
    for s, n in ((1, "_l"), (-1, "_r")):
        o += [osc("wing0" + n, "rz", a * s, at, k), osc("wing1" + n, "rz", b * s, at + .16, k), osc("wing0" + n, "rx", tw, at + .25, k), osc("wing1" + n, "ry", reach * s, at - .22, k)]
    return o


def flat_dead(k, first, fall, lie, feet, seconds, lies_from=3):
    k.once("dead", [(0, first), *fall, (.66, lie, feet), (.76, mix(lie, {"body": [-3, 0, 0, 0, 0, 0], "wing1_l": [0, 0, 4], "wing1_r": [0, 0, -4]}), feet), (.88, lie, feet), (1, lie, feet)], seconds)
    for q in k.clips["dead"]["keys"][-4:]:
        q["lies"] = True
    k.lies.append("dead")
    k.own_death = True


AWAY = {"shell_l": [0, 0, 0, -1.35, -.5, 0], "shell_r": [0, 0, 0, 1.35, -.5, 0]}


def vulture():
    k = Beast("vulture", "A vulture: a hunched brown cloak, a bare neck in a pale ruff; aloft broad fingered boards in a shallow V.", .32)
    k.colors.update({"coat": "#5b4635", "deep": "#33281f", "light": "#7f664c", "quill": "#231d1a", "ruff": "#b3a184", "bare": "#8d7b6f", "down": "#a89c8b", "bill": "#3a3634", "cere": "#6b6764", "leg": "#77706a", "claw": "#24201f", "maw": "#6a2f2c", "under": "#6e5a45"})
    k.mats.update({"wing": {"kind": "coat", "color": "coat"}, "quill": {"kind": "coat", "color": "quill"}, "ruff": {"kind": "hair", "color": "ruff"}, "bare": {"kind": "matte", "color": "bare"}, "bill": {"kind": "matte", "color": "bill"}, "leg": {"kind": "matte", "color": "leg"}, "claw": {"kind": "matte", "color": "claw"}, "maw": {"kind": "matte", "color": "maw"}})
    k.finish["all"] = {"grain": .16, "streak": 3, "top": .07, "under": .18, "edge": .04}
    k.bone("body", [0, 7.0, -.8])
    k.bone("tail0", [0, 7.3, -5.6], "body")
    k.bone("neck1", [0, 7.7, 4.0], "body")
    k.bone("neck2", [0, 8.0, 5.9], "neck1")
    k.bone("head", [0, 8.3, 7.9], "neck2")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.25, .5]})
    k.path("torso", "coat", [(7.2, -6.6, 1.0, .6, "body"), (7.1, -4.6, 2.1, 1.75, "body"), (6.9, -1.8, 2.75, 2.65, "body"), (6.9, 1.2, 2.75, 2.7, "body"), (7.3, 3.4, 2.0, 2.1, "body"), (7.6, 4.6, 1.1, 1.2, "body")], c=1.1)
    k.path("tail", "quill", [(7.3, -5.4, 1.2, .3, "tail0"), (7.25, -8.4, 1.9, .16, "tail0"), (7.2, -10.6, 1.5, .08, "tail0")])
    k.path("ruff", "ruff", [(7.5, 3.3, 1.5, 1.6, "body"), (7.8, 4.7, 1.75, 1.75, "neck1"), (7.95, 5.4, 1.0, 1.05, "neck1")], c=.6)
    k.path("neck", "bare", [(7.7, 4.4, .85, .9, "neck1"), (8.0, 5.9, .66, .72, "neck2"), (8.2, 7.2, .58, .66, "neck2"), (8.3, 7.9, .60, .66, "head")], c=.25, caps=[False, False])
    k.on("head", "bare", "head", None, [(-.6, .1, .52, .55), (.1, .2, .74, .76), (1.0, .08, .62, .62), (1.7, -.05, .42, .46)], at=[0, 8.35, 7.9], c=.26, dir=-12)
    k.on("bill", "bill", "head", "head", [(1.5, .0, .36, .42), (2.6, -.05, .28, .38), (3.25, -.38, .16, .40), (3.3, -.98, .05, .10)])
    k.on("mandible", "bill", "jaw", "head", [(.7, -.48, .40, .16), (2.7, -.48, .20, .12)])
    k.on("gape", "maw", "jaw", "head", [(.8, -.30, .34, .06), (2.4, -.34, .16, .05)])
    k.eye([.66, .26, .75], .13, .13, .08)
    # closed: a cloak a side, the long hand quills crossing over the tail
    k.bone("shell_l", [2.0, 8.2, 3.0], "body", True)
    k.path("shell_l", "wing", [(7.7, 4.0, .25, .8, "shell_l"), (7.4, 2.4, .85, 2.0, "shell_l", {"top": .6}), (7.4, -1.6, 1.0, 2.5, "shell_l", {"top": .55}), (7.6, -5.2, .8, 1.7, "shell_l", {"top": .5}), (7.6, -8.4, .3, .5, "shell_l")], c=.0, x=1.95)
    k.path("primary_l", "quill", [(6.6, -3.0, .35, .9, "shell_l"), (7.2, -6.4, .3, .8, "shell_l"), (7.5, -9.6, .08, .15, "shell_l")], x=1.6)
    # open: one board over two joints, thick before, and the fingers
    S, W = [2.2, 8.4, 2.2], [11.0, 8.4, 2.6]
    k.bone("wing0_l", S, "body", True)
    k.bone("wing1_l", W, "wing0_l", True)
    k.tube("wing_l", "wing", "wing0_l", [[1.0, 8.2, -.2, 3.3, .46], [6.4, 8.45, -.5, 3.25, .34], [11.0, 8.4, -.3, 3.1, .24], [15.0, 8.5, .1, 2.2, .14]], bones=["wing0_l", "wing0_l", "wing1_l", "wing1_l"], up=[0, 1, 0])
    for i, (x, z, deg, ln) in enumerate(((11.9, -2.0, 78, 3.6), (13.2, -1.5, 62, 4.7), (14.2, -.8, 46, 5.6), (14.7, .1, 31, 6.0), (14.8, .9, 17, 6.0), (14.7, 1.8, 4, 5.2))):
        quill(k, "finger%d_l" % i, "quill", "wing1_l", x, 8.5, z, deg, ln, .52, up=.25 + .22 * i)
    L = [(1.4, 6.2, -.8), (1.6, 4.5, 1.0), (1.5, 2.3, -1.1), (1.5, .35, .0), (1.5, 0, .3)]
    k.limb("leg_l", "body", L, [-34, 66, -52], [(0, 0, .8, 1.3), (0, .9, 1.05, 1.15), (1, .7, .55, .65), (2, .1, .32, .38), (2, .97, .28, .30)], c=.2, glide=.1)
    k.paint.append({"color": "leg", "a": 1, "parts": ["leg_*"], "y": [-1, 2.7]})
    for i, a in enumerate((-.6, 0, .6)):
        k.tube("toe%d_l" % i, "leg", "leg_l3", [[1.5, .26, -.1, .22, .24], [1.5 + a * 1.5, .14, 1.5, .15, .14], [1.5 + a * 1.9, .05, 2.1, .04, .05]])
    k.tube("toe3_l", "leg", "leg_l3", [[1.5, .22, .1, .18, .2], [1.45, .08, -1.1, .05, .07]])
    k.tint("deep", .55, ["torso", "shell_*", "wing_*"], spots={"scale": 1.3, "min": .56, "seed": 5, "stretch": [1, 1, .5]})
    k.tint("light", .55, ["torso", "shell_*", "wing_*"], spots={"scale": .9, "min": .60, "seed": 12, "stretch": [1, 1, .5]})
    k.tint("quill", .9, ["shell_*"], z=[-99, -3.4], soft=3.0)
    k.tint("quill", .92, ["wing_*"], z=[-9, -1.7], soft=1.0)
    k.tint("under", .75, ["wing_*"], n=[0, -1, 0], nmin=.3, z=[-1.5, 9], soft=.8)
    k.tint("down", .6, ["neck", "head"], spots={"scale": .7, "min": .54, "seed": 8})
    k.tint("down", .6, ["head"], space="part", y=[.4, 9], soft=.4)
    k.tint("cere", .8, ["bill"], space="part", z=[0, 1.95])
    k.coats = {"wild": {}, "dark": {"colors": {"coat": "#3c3029", "deep": "#231c19", "light": "#59483a", "ruff": "#8a7a65", "under": "#4c3f33"}}}
    k.life = {"body": "body", "head": "head", "look": [["neck1", .2, .2, 0], ["neck2", .4, .4, 0], ["head", .4, .4, 0]], "tail": ["tail0"], "tail_stream": 0}
    k.look = {"rim": .3}
    motion(k)
    return k


HOLD = 38                                                             # how upright it stands


def motion(k):
    IN = fold(.6, .2, -.6, 7.5)
    st = mix(IN, {"body": [-HOLD, 0, 0, 0, .2, .3], "neck1": [14, 0, 0], "neck2": [52, 0, 0], "head": [10, 0, 0], "tail0": [-16, 0, 0]})
    out = lambda b, *a, **t: mix(AWAY, wide(*a, **t), b)              # noqa: E731
    idle = [osc("body", "rx", .8), osc("neck2", "ry", 9, .1), osc("head", "ry", 16, .16), osc("head", "rx", 3, .1, 2), osc("neck1", "rx", 2, .3)]
    k.loop("stand", st, idle, 5.2)
    # sidelong, both feet nearly at once, and a heavy landing; the head stays with what it is looking at
    go = mix(st, {"body": [14, 30, 0, 0, -.7, 0], "neck1": [4, -10, 0], "neck2": [-14, -12, 0], "head": [-2, -8, 0]})
    k.gait("walk", .72, .62, .50, 2.0, {"leg_r": 0, "leg_l": .20}, go, [osc("body", "y", .85, .82), osc("body", "rx", 5, .1), osc("body", "rz", 9, .25), osc("neck1", "rx", -6, .14), osc("neck2", "rx", 7, .2), osc("head", "rx", -5, .2), osc("tail0", "rx", 9, .3), osc("shell_l", "rz", 7, .95), osc("shell_r", "rz", -7, .95)], tuck=36, feet={"leg_l": [0, 0, -.75], "leg_r": [.3, 0, .7]})
    # the neck goes in, holds, and the whole bird pulls backward against its feet
    dn = mix(IN, {"body": [4, 0, 0, 0, -.6, -.2], "neck1": [40, 0, 0], "neck2": [22, 0, 0], "head": [22, 0, 0], "tail0": [8, 0, 0]})
    ft = {"leg_l": [.3, 0, 1.0], "leg_r": [-.3, 0, -.4]}
    k.clips["feed"] = {"cycle_s": 3.4, "keys": [{"t": 0, "pose": dn, "feet": ft}]}
    bring(k, "feed", "head", (0, 7.0, 10.9), .3, {"neck1": 8, "neck2": 4, "body": 2}, key=0, least=-2, most=4)
    low = {b: list(v) for b, v in k.clips["feed"]["keys"][0]["pose"].items()}
    f = lambda t, up=0, ry=0, z=0.0, jaw=0, rz=0: {"t": t, "pose": mix(low, {"body": [-up * .5, 0, 0, 0, up * .012, z], "neck1": [-up, ry, 0], "neck2": [-up * .3, ry, 0], "head": [up * .2, 0, rz], "jaw": [jaw, 0, 0], "shell_l": [0, 0, up * .5], "shell_r": [0, 0, -up * .5]}), "feet": ft}      # noqa: E731
    k.clips["feed"]["keys"] = [f(0), f(.08, 3, 6, jaw=16), f(.14, 0, 8, .2, 2), f(.26, 9, 4, -1.0, 3, 14), f(.34, 7, -4, -1.3, 3, -16), f(.42, 14, -8, -1.5, 3, 12), f(.50, 34, -4, -.6, 14), f(.58, 38, 6, 0, 2), f(.66, 34, 14, 0, 9), f(.76, 6, -10, 0, 16), f(.82, 1, -10, .1, 2), f(.90, 10, -6, -.8, 3, -12), f(1)]
    k.loop("alert", mix(st, {"body": [-6, 0, 0, 0, .3, 0], "neck1": [-10, 0, 0], "neck2": [-32, 0, 0], "head": [32, 0, 0]}), [osc("head", "ry", 20), osc("neck2", "ry", 8, .06), osc("body", "rx", .6, 0, 2)], 3.0)
    # it goes through the feathers of one shoulder, then the other
    p = lambda t, s, a, jaw=0, lift=8: {"t": t, "pose": mix(st, {"neck1": [4, 26 * s, 0], "neck2": [4 + a, 58 * s, 0], "head": [28 + a, 44 * s, 10 * s], "jaw": [jaw, 0, 0], ("shell_l" if s > 0 else "shell_r"): [0, 0, lift * s], "body": [2, 0, -4 * s]})}      # noqa: E731
    k.clips["preen"] = {"cycle_s": 6.0, "keys": [{"t": 0, "pose": st}, p(.12, 1, 0), p(.18, 1, 8, 12), p(.24, 1, 0, 2), p(.30, 1, 9, 12), p(.38, 1, 2, 2), {"t": .50, "pose": mix(st, {"neck2": [-20, 0, 0], "head": [10, 0, 14]})}, p(.62, -1, 0), p(.68, -1, 8, 12), p(.75, -1, 0, 2), p(.82, -1, 9, 12), p(.88, -1, 2, 2), {"t": 1, "pose": st}]}
    # aloft
    tuck = {"leg_l": [-.3, 4.9, -5.6, 74], "leg_r": [.3, 4.9, -5.6, 74]}
    air = {"body": [0, 0, 0, 0, 0, 0], "neck1": [6, 0, 0, 0, 0, -.2], "neck2": [10, 0, 0, 0, 0, -1.9], "head": [-6, 0, 0], "tail0": [0, 0, 0]}
    k.loop("glide", out(air, 9, -3, 3, 5), [osc("body", "rz", 3, .1), osc("body", "y", .25, .3), osc("tail0", "rz", -5, .2), osc("tail0", "ry", 3, .3), osc("head", "ry", 7, .4), osc("wing1_l", "rz", 1.8, .1, 2), osc("wing1_r", "rz", -1.8, .3, 2)], 5.0, feet=tuck, attach=1)
    k.loop("flap", out(air, 8, 0, 4, 2), beat(32, 17, tw=10, reach=9) + [osc("body", "y", -.75, .02), osc("body", "rx", 2.5, .2), osc("neck1", "rx", -2, .2), osc("tail0", "rx", 4, .3)], .78, feet=tuck, attach=1)
    top = lambda b: out(b, 48, 4, 6, 14, -8)                          # noqa: E731
    btm = lambda b: out(b, -20, -12, 0, -10, 10)                      # noqa: E731
    B = lambda rx, y, z=0, n=20: {"body": [rx, 0, 0, 0, y, z], "neck1": [0, 0, 0], "neck2": [n, 0, 0], "head": [-4, 0, 0], "tail0": [-14, 0, 0]}      # noqa: E731
    # going up: a crouch, two bounds, and at the third stroke it no longer comes down. The last key is `flap` at its beginning
    beg = out(mix(air, {"body": [2.5 * .3, 0, 0, 0, -.75, 0]}), 40, 0, 6, 11)
    k.once("takeoff", [(0, st, {}, 0), (.14, mix(IN, B(-14, -1.8, 0, 34)), {}, 0), (.26, top(B(-26, .3)), {"leg_l": [0, 0, 0], "leg_r": [0, 0, 0]}, 0), (.38, btm(B(-22, 1.0)), {"leg_l": [0, 1.0, -.8, 20], "leg_r": [0, 1.4, -.2, 20]}, 0), (.50, top(B(-22, -.6)), {"leg_l": [0, 0, .9], "leg_r": [0, 0, .5]}, 0),
                       (.62, btm(B(-18, 1.3)), {"leg_l": [0, 1.4, -1.6, 34], "leg_r": [0, 1.2, -2.2, 40]}, .7), (.76, top(B(-12, .2)), {"leg_l": [0, 2.4, -2.8, 50], "leg_r": [0, 2.4, -2.8, 50]}, 1), (.88, btm(B(-6, .8)), {"leg_l": [-.1, 3.4, -4.2, 60], "leg_r": [.1, 3.4, -4.2, 60]}, 1), (1, beg, tuck, 1)], 2.1)
    fwd = {"leg_l": [.1, 1.6, 2.6, -24], "leg_r": [-.1, 1.6, 2.2, -24]}
    k.once("land", [(0, out(air, 9, -3, 3, 5), tuck, 1), (.20, out(B(-22, .4), 26, -4, 4, 8, -10), {"leg_l": [0, 2.0, -.6, 10], "leg_r": [0, 2.0, -.6, 10]}, 1), (.34, out(B(-44, .6), 44, -10, 4, 12, -24), fwd, 1), (.46, out(B(-40, .4), -6, -14, 4, -4, -16), fwd, .6), (.56, out(B(-34, .2), 40, 0, 10, 10, -14), {}, 0),
                    (.68, out(B(-14, -1.7, .4, 30), 30, 10, 26, 6), {}, 0), (.80, mix(IN, B(-24, -.6, 0, 40)), {}, 0), (.90, mix(st, {"shell_l": [0, 0, 9], "shell_r": [0, 0, -9]}), {}, 0), (1, st, {}, 0)], 2.0)
    # asleep on its feet, let down on to them, the head back in the feathers of the shoulder
    k.loop("sleep", mix(IN, {"body": [-24, 0, 0, 0, -2.3, 0], "neck1": [-26, 24, 0, 0, 0, -.6], "neck2": [-22, 62, 0], "head": [20, 66, 0], "tail0": [-6, 0, 0], "shell_l": [0, 0, 3], "shell_r": [0, 0, -3]}), [osc("body", "rx", 1.0), osc("neck1", "rx", -1.0), osc("shell_l", "rz", 1.2, .05), osc("shell_r", "rz", -1.2, .05)], 6.0)
    # over the carcass: the cloak opened to both sides, tips down, the head low and swinging
    k.loop("mantle", out({"body": [-8, 0, 0, 0, -.3, 0], "neck1": [20, 0, 0], "neck2": [6, 0, 0], "head": [8, 0, 0], "jaw": [14, 0, 0], "tail0": [-14, 0, 0]}, 16, 10, 34, -44, -16), [osc("neck1", "ry", 14), osc("neck2", "ry", 14, .08), osc("head", "ry", -8, .1), osc("neck1", "rx", 6, .2, 2), osc("jaw", "rx", 9, 0, 3), osc("body", "ry", 5, .1), osc("wing0_l", "rz", 3, .1, 2), osc("wing0_r", "rz", -3, .1, 2), osc("wing1_l", "rz", 4, .2, 2), osc("wing1_r", "rz", -4, .2, 2)], 2.6, feet={"leg_l": [.5, 0, .6], "leg_r": [-.5, 0, -.3]})
    k.loop("sun", out({"body": [-HOLD - 14, 0, 0, 0, .4, .3], "neck1": [22, 0, 0], "neck2": [42, 26, 0], "head": [6, 24, 0], "tail0": [-20, 0, 0]}, 4, -4, 4, 4, 0), [osc("body", "rx", 1), osc("wing0_l", "rz", 1.5, .1), osc("wing0_r", "rz", -1.5, .1), osc("wing1_l", "rz", 2.2, .25), osc("wing1_r", "rz", -2.2, .25), osc("head", "ry", 9, .2)], 7.0)
    # down on its breast, the boards slack on the ground to both sides
    lie = out({"body": [3, 0, 3, 0, -4.2, .4], "neck1": [30, 10, 0], "neck2": [-6, 22, 0], "head": [-10, 18, 40], "jaw": [10, 0, 0], "tail0": [2, 0, 0]}, -20, 14, 20, 17, 0)
    flat_dead(k, st, [(.14, mix(IN, B(-20, -.8, 0, 50))), (.26, out(B(-10, -1.4, 0, 30), 26, 10, 40, -20)), (.46, out(B(8, -2.8, .3, 0), 24, 16, 34, 6), {"leg_l": [.3, 0, .2], "leg_r": [-.3, 0, -.2]})], lie, {"leg_l": [.7, 1.25, -3.6, 158], "leg_r": [-.7, 1.25, -2.8, 158]}, 1.5)
    for n in ("glide", "flap", "takeoff", "land"):
        k.under[n] = True
    k.track = {"prints": {"hind": ["#..#..#", "#..#..#", ".#.#.#.", "..###..", "...#...", "...#..."]}, "cell_m": .022, "stride_m": .72, "gauge_m": .18, "order": "two and two, side by side and slantwise, with long gaps between", "doc": "Three toes and a heel, in pairs, set aslant to the way it went. They go round something, closer each time."}


SPECIES = {}                                                          # when finished: {"vulture": vulture}; empty, so that make_wild.py neither writes nor checks it
