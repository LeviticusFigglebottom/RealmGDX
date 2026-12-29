"""The sky ray: a great flat thing that lives where there is no ground. Above it is the colour of the rock, below the colour of the
sky, so that from under it you see no beast, only what is on its belly: two slits and a mouth, a pale face that looks down and
is not one. y = 0 is a height it chooses, its wings beat about 1.1 m above that. `glide` (also `stand`) is its rest, `fly` (also
`walk`) its going; `graze` turns it over, belly up, to sieve what drifts; asleep it hangs with the wings down round it like a cloak."""
from make_wild import Beast, osc

H = 17.0                                                              # how high above its zero it is carried


def sky_ray():
    k = Beast("sky_ray", "A sky ray: a wide dark kite with a whip of a tail, sky-coloured below, and on the belly a face that is not one.", .42)
    k.hovers = True
    k.own_death = True
    k.colors.update({"back": "#3f4349", "deep": "#25282d", "light": "#5f666d", "belly": "#97a3ab", "mist": "#b4bdc1", "bone": "#aeb5b6", "slit": "#1d1c20", "gill": "#6a6f78", "spine": "#8d8a80", "eye": "#0d0c0e", "lichen": "#6d6f5c"})
    k.mats.update({"back": {"kind": "matte", "color": "back"}, "belly": {"kind": "matte", "color": "belly"}, "lobe": {"kind": "matte", "color": "deep"}, "slit": {"kind": "matte", "color": "slit"}, "face": {"kind": "matte", "color": "bone"}, "spine": {"kind": "matte", "color": "spine"}})
    k.finish["all"] = {"grain": .08, "streak": 2, "top": .05, "under": .06, "edge": .04}
    k.bone("body", [0, H, 0])
    k.bone("head", [0, H, 5.0], "body")
    k.bone("hind", [0, H, -4.0], "body")
    k.bone("wing0_l", [2.2, H, 0], "body", True)
    k.bone("wing1_l", [8.2, H, -.4], "wing0_l", True)
    k.bone("wing2_l", [14.0, H, -2.2], "wing1_l", True)
    k.bone("lobe_l", [1.7, H - .1, 6.6], "head", True)
    for i in range(7):
        k.bone("tail%d" % i, [0, H + .1, -7.2 - 3.4 * i], "tail%d" % (i - 1) if i else "hind")
    k.path("torso", "back", [(H + .2, -8.0, .7, .5, "hind"), (H + .25, -5.8, 1.9, .95, "hind"), (H + .3, -2.6, 3.0, 1.45, "body"), (H + .3, .8, 3.5, 1.65, "body"), (H + .15, 3.8, 3.3, 1.4, "head"), (H + .0, 6.0, 2.6, 1.0, "head"), (H - .1, 7.2, 1.9, .6, "head")], c=.62)
    # the wings: one skin over three joints, thick where they row, nothing at the edge
    span = [(1.6, .10, -.2, 7.3, 1.15, "body"), (4.6, .12, .1, 6.5, .90, "wing0_l"), (8.2, .06, -.3, 5.0, .62, "wing0_l"), (11.4, 0, -1.4, 3.6, .42, "wing1_l"), (14.4, -.04, -3.0, 2.35, .28, "wing1_l"), (17.4, -.06, -5.0, 1.25, .18, "wing2_l"), (20.0, -.06, -7.2, .3, .08, "wing2_l")]
    k.tube("wing_l", "back", "wing0_l", [[x, H + y, z, w, h] for x, y, z, w, h, b in span], bones=[b for *_, b in span], up=[0, 1, 0])
    # fore lobes: two rolled fins, that open into a scoop
    k.along("lobe_l", "lobe", "lobe_l", [(6.0, 1.75, H - .1, .42, .85), (7.6, 2.0, H - .35, .30, .95), (9.2, 1.85, H - .6, .20, .72), (10.0, 1.6, H - .7, .08, .3)])
    k.block("eye_l", "slit", "head", [3.15, H + .25, 4.7], (.30, .36, .50), c=.12)
    # what is on the belly
    k.along("mask", "face", "head", [(.6, 0, H - 1.26, .5, .12), (2.4, 0, H - 1.27, 1.45, .14), (5.0, 0, H - 1.02, 1.85, .16), (6.8, 0, H - .70, 1.35, .12)], c=.05)
    k.along("mouth", "slit", "head", [(1.95, 0, H - 1.40, .5, .06), (2.22, 0, H - 1.40, 1.05, .06), (2.38, 0, H - 1.39, .7, .06)])
    k.along("nostril_l", "slit", "head", [(3.75, 1.28, H - 1.23, .10, .06), (4.5, 1.05, H - 1.16, .30, .06), (5.3, .72, H - 1.08, .24, .06), (5.6, .55, H - 1.05, .08, .06)])
    for i in range(4):
        k.along("gill%d_l" % i, "slit", "body", [(-1.2 - i * 1.05, 1.0, H - 1.30 + i * .07, .1, .07), (-.95 - i * 1.05, 1.55, H - 1.26 + i * .07, .55, .07), (-.75 - i * 1.05, 2.1, H - 1.18 + i * .07, .1, .07)])
    k.path("tail", "back", [(H + .2, -7.0, .62, .48, "tail0")] + [(H + .1, -9.0 - 3.4 * i, .42 - .055 * i, .38 - .05 * i, "tail%d" % i) for i in range(7)] + [(H + .1, -31.4, .05, .05, "tail6")], c=.1)
    k.path("fin", "back", [(H + .5, -7.2, .10, .25, "hind"), (H + 1.35, -8.6, .12, .8, "tail0"), (H + 1.7, -9.8, .06, .25, "tail0")])
    for i, z in enumerate((-5.6, -3.4, -1.2, 1.0, 3.0)):
        k.path("spine%d" % i, "spine", [(H + 1.0 + .12 * i, z + .5, .20, .3, "hind" if z < -3 else "body"), (H + 1.75 + .1 * i, z - .7, .04, .06, "hind" if z < -3 else "body")])
    skin = ["torso", "wing_*", "tail", "fin"]
    k.tint("light", .55, skin, spots={"scale": 2.4, "min": .56, "seed": 7})
    k.tint("deep", .6, skin, spots={"scale": 3.2, "min": .57, "seed": 21})
    k.tint("lichen", .5, ["torso", "wing_*"], n=[0, 1, 0], nmin=.3, spots={"kind": "cells", "scale": 2.6, "min": .70, "seed": 4})
    k.tint("deep", .7, ["wing_*"], ax=[15.5, 99], soft=3.0)
    k.tint("belly", 1.0, ["torso", "wing_*"], n=[0, -1, 0], nmin=.15, soft=.15)
    k.tint("mist", .7, ["torso", "wing_*"], n=[0, -1, 0], nmin=.15, spots={"scale": 3.0, "min": .5, "seed": 9})
    k.tint("gill", .5, ["wing_*"], n=[0, -1, 0], nmin=.15, ax=[14.5, 99], soft=3.0)
    k.tint("belly", .8, ["mask"], z=[1.0, 2.0], soft=.6)
    k.coats = {"wild": {}, "dusk": {"colors": {"back": "#4a4048", "deep": "#2c252c", "light": "#6b5d66", "belly": "#a89ca3", "mist": "#c2b8bb", "lichen": "#74665c"}}}
    k.life = {"body": "body", "head": "head", "look": [], "ears": [], "tail": ["tail%d" % i for i in range(7)], "tail_stream": .5}
    k.look = {"rim": .35}
    motion(k)
    return k


def wing(a, b, c, tw=0.0, sweep=0.0):
    """Both wings: the three joints' lift in degrees, the twist of the edge, the sweep."""
    out = {}
    for s, n in ((1, "l"), (-1, "r")):
        out["wing0_" + n] = [tw * .4, sweep * s, a * s]
        out["wing1_" + n] = [tw * .7, sweep * .5 * s, b * s]
        out["wing2_" + n] = [tw, 0, c * s]
    return out


def beat(a, b, c, k=1, tw=0.0):
    """The beat runs out along the wing as a wave: each joint later than the last."""
    out = []
    for s, n in ((1, "l"), (-1, "r")):
        for i, (amp, at) in enumerate(((a, 0), (b, .13), (c, .26))):
            out.append(osc("wing%d_%s" % (i, n), "rz", amp * s, at, k))
        if tw:
            out.append(osc("wing1_" + n, "rx", tw, .25, k))
            out.append(osc("wing2_" + n, "rx", tw, .38, k))
    return out


def motion(k):
    whip = lambda a, n=1, ch="ry": [osc("tail%d" % i, ch, a * (.5 + .16 * i), .12 * i + .1, n) for i in range(7)]          # noqa: E731
    sag = {"tail%d" % i: [-3 + i * .8, 0, 0] for i in range(7)}
    # on the wind: hardly a movement, only the tips, that feel for it
    glide = {**wing(5, 4, 8), **sag}
    drift = beat(2.5, 4, 9, 1, 4) + [osc("body", "y", .6, .2), osc("body", "rz", 3, .1), osc("body", "rx", 1.5, .3), osc("lobe_l", "ry", 5, .1), osc("lobe_r", "ry", -5, .1)] + whip(3)
    for n in ("stand", "glide"):
        k.loop(n, dict(glide), list(drift), 6.0)
    fly = {**wing(4, 2, 2), **sag, "body": [1, 0, 0]}
    row = beat(25, 17, 19, 1, 12) + [osc("body", "y", -1.5, .02), osc("body", "rx", 4, .2), osc("head", "rx", -3, .25), osc("hind", "rx", 5, .3)] + whip(3.4, 1, "rx") + whip(2)
    for n in ("walk", "fly"):
        k.loop(n, dict(fly), list(row), 2.4, stride=6.2)
    k.loop("run", {**wing(2, 0, -4, 0, -12), "body": [6, 0, 0], **{"tail%d" % i: [-1, 0, 0] for i in range(7)}}, beat(36, 24, 24, 1, 17) + [osc("body", "y", -1.8, .02), osc("body", "rx", 6, .2), osc("head", "rx", -4, .25), osc("hind", "rx", 7, .3)] + whip(4.5, 1, "rx"), 1.05, stride=8.4)
    # over on its back, slowly, scooping; and the face looks up
    open_ = {"lobe_l": [-8, 26, 0], "lobe_r": [-8, -26, 0]}
    f = lambda t, rx, rz, y, a: {"t": t, "pose": {**wing(a, a * .7, a * .5), **sag, **open_, "body": [rx, 0, rz, 0, y, 0]}}          # noqa: E731
    k.clips["graze"] = {"cycle_s": 9.0, "keys": [f(0, 0, 0, 0, 6), f(.12, -10, 30, 1.0, 14), f(.32, -4, 180, 3.0, -8), f(.50, 3, 184, 3.4, -12), f(.68, 5, 180, 2.6, -6), f(.86, 8, 325, .6, 12), f(1, 0, 360, 0, 6)], "osc": beat(3, 5, 8, 3, 4) + whip(5, 2)}
    # aware of you: it banks until the belly is toward you, and holds there
    k.loop("alert", {**wing(12, 8, 10), **sag, "body": [-34, 0, 0, 0, 1.0, 0], "hind": [10, 0, 0], "tail0": [14, 0, 0], "tail1": [9, 0, 0], "tail2": [6, 0, 0], "lobe_l": [16, 8, 0], "lobe_r": [16, -8, 0]}, beat(5, 8, 13, 2, 6) + [osc("body", "y", .4, 0, 2), osc("body", "rz", 5)] + whip(3.5), 4.4)
    # the tail comes up over it
    up = {"tail%d" % i: [q, 0, 0] for i, q in enumerate((34, 24, 22, 20, 16, 10, 4))}
    k.loop("threat", {**wing(26, 16, 14), **up, "body": [-16, 0, 0], "hind": [8, 0, 0], "lobe_l": [0, 24, 0], "lobe_r": [0, -24, 0]}, beat(9, 9, 12, 2, 8) + [osc("body", "y", .7, .1, 2)] + [osc("tail%d" % i, "ry", 5 + 1.5 * i, .08 * i, 2) for i in range(7)], 2.0)
    # asleep: upright in the air, the wings let down and wrapped about it, turning a little as a hung cloak turns
    rest = {**wing(-52, -48, -44, 0, 8), "body": [58, 0, 0, 0, 2.0, 0], "head": [18, 0, 0], "hind": [-8, 0, 0], "lobe_l": [10, -14, 0], "lobe_r": [10, 14, 0], "tail0": [-26, 0, 0], "tail1": [-20, 0, 0], "tail2": [-14, 0, 0], "tail3": [-8, 0, 0], "tail4": [-6, 0, 0], "tail5": [0, 0, 0], "tail6": [6, 0, 0]}
    k.loop("sleep", rest, beat(3.5, 3, 4) + [osc("body", "y", .5, .1), osc("body", "ry", 14), osc("body", "rx", 2, .2)] + whip(2), 11.0)
    for n in ("stand", "walk", "run", "graze", "alert", "threat", "sleep", "glide", "fly"):
        k.under[n] = True
    # shot out of the air: one wing gives, it turns over once and comes down flat, and the edges settle after it
    dn = -(H - 1.35)
    k.once("dead", [(0, {**glide}), (.16, {**wing(30, 22, 18), **sag, "body": [-14, 0, 16, 0, .6, 0]}), (.42, {**wing(32, 30, 28), **sag, "body": [22, 30, 80, 0, dn * .34, 0]}), (.68, {**wing(24, 24, 24), "body": [6, 46, 14, 0, dn * .86, 0]}),
                    (.80, {**wing(0, 2, 6), "body": [0, 48, 0, 0, dn, 0]}), (.90, {**wing(-5, -2, 2), "body": [0, 48, 0, 0, dn, 0]}), (1, {**wing(-5, -2, 2), "body": [0, 48, 0, 0, dn, 0]})], 2.6)
    k.track = {"prints": {}, "doc": "It leaves no track, for it never comes down. A hunter knows it by the shadow that crosses the rock against the wind, and does not look up at the face."}


SPECIES = {"sky_ray": sky_ray}
