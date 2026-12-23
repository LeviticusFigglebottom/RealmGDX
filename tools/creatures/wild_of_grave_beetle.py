"""The grave beetle of the barrow plain: long, low and dull, wing cases too short for it, spades for fore feet. It drags a dead man's
finger home by the sinew (bones `tail0`..`tail2`, the three joints of it). It goes in pulls, a leg at a time from hind to fore,
and at every pull the finger draws out straight, and between them it bends, so that from a little way off it is the finger that
crawls. `alert`: it stops and knocks on the ground with its brow, three times, and listens. In `dead` the finger is the last to lie still."""
import math

from make_wild import Beast, osc

LEGS = [("la", 1.0, 2.1, 52, 2.7), ("lb", 1.15, .5, 2, 2.9), ("lc", 1.05, -1.0, -50, 3.3)]          # name, hip x, hip z, the way it points, how far
REST = {}


def grave_beetle():
    k = Beast("grave_beetle", "A grave beetle: long, low and dull, with a dead man's finger dragging behind it by the sinew.", .25, .33)
    k.colors.update({"case": "#2b2623", "deep": "#191615", "worn": "#46403a", "band": "#5e4331", "rust": "#735038", "soft": "#5b5148", "fold": "#3d3630", "fuzz": "#7d6c4c", "bone": "#a2977b", "old": "#7a6e56", "pale": "#bdb397", "sinew": "#5a3f33", "nail": "#6b6250", "earth": "#5e5140"})
    k.mats.update({"case": {"kind": "chitin", "color": "case"}, "soft": {"kind": "matte", "color": "soft"}, "fuzz": {"kind": "hair", "color": "fuzz"}, "bone": {"kind": "matte", "color": "bone"}, "sinew": {"kind": "leather", "color": "sinew"}})
    k.finish["all"] = {"grain": .14, "streak": 2, "top": .08, "under": .24, "edge": .08}
    k.finish["bone"] = {"grain": .16, "streak": 3, "top": .06, "under": .24, "edge": .07}
    k.bone("body", [0, 1.35, 0])
    k.bone("thorax", [0, 1.4, 1.3], "body")
    k.bone("head", [0, 1.25, 2.9], "thorax")
    k.bone("jaw_l", [.35, 1.0, 3.7], "head", True)
    k.bone("feel_l", [.5, 1.45, 3.5], "head", True)
    k.bone("sac", [0, 1.4, -1.9], "body")
    k.bone("tail0", [0, .75, -4.2], "sac")
    k.bone("tail1", [0, .42, -7.75], "tail0")
    k.bone("tail2", [0, .36, -9.75], "tail1")
    k.life = {"body": "body", "head": "head", "look": [["head", .4, .3, 0]], "tail": ["tail0", "tail1", "tail2"], "tail_stream": .1}
    # cases cut off square, and the ringed end of it bare behind them
    k.path("case_l", "case", [(1.72, 1.25, .62, .50, "body"), (1.88, .6, .74, .62, "body"), (1.92, -.8, .82, .66, "body"), (1.80, -2.0, .80, .58, "body"), (1.72, -2.35, .74, .46, "body")], c=.2)
    for q in k.parts[-1]["rings"]:
        q["x"] = round(q["w"] + .02, 3)
    k.path("under", "soft", [(1.05, 1.4, 1.0, .36, "body"), (1.0, 0, 1.3, .42, "body"), (1.05, -1.9, 1.3, .42, "sac")], c=.2)
    k.path("sac", "soft", [(1.5, -1.8, 1.35, .62, "sac"), (1.45, -2.45, 1.40, .66, "sac"), (1.42, -2.55, 1.22, .56, "sac"), (1.35, -3.15, 1.26, .60, "sac"), (1.32, -3.25, 1.02, .48, "sac"), (1.2, -3.85, 1.0, .50, "sac"), (1.15, -3.95, .72, .38, "sac"), (1.0, -4.6, .40, .24, "sac")], c=.25)
    k.path("thorax", "case", [(1.5, 1.15, 1.18, .50, "thorax"), (1.62, 1.6, 1.62, .66, "thorax", {"top": .7}), (1.6, 2.4, 1.70, .66, "thorax", {"top": .7}), (1.45, 3.0, 1.15, .46, "thorax", {"top": .7})], c=.36)
    k.path("ruff", "fuzz", [(1.22, 1.3, 1.25, .5, "thorax"), (1.15, 2.2, 1.45, .5, "thorax"), (1.15, 2.95, 1.0, .4, "thorax")], c=.2)
    k.path("head", "case", [(1.35, 2.7, .72, .46, "head"), (1.38, 3.2, .88, .52, "head", {"top": .75}), (1.25, 3.75, .74, .40, "head", {"top": .8}), (1.1, 4.05, .5, .22, "head")], c=.2)
    k.tube("jaw_l", "case", "jaw_l", [[.36, 1.0, 3.7, .18, .13], [.46, .92, 4.25, .13, .10], [.10, .86, 4.55, .03, .03]])
    k.on("eye_l", "eye", "head", None, [(-.16, 0, .10, .13), (.16, 0, .10, .13)], at=[.80, 1.42, 3.3])
    k.tube("feel_l", "case", "feel_l", [[.5, 1.45, 3.5, .08, .08], [1.35, 1.95, 4.0, .06, .06]])
    k.tube("club_l", "fuzz", "feel_l", [[1.3, 1.93, 3.97, .10, .10], [1.6, 2.0, 4.35, .19, .16], [1.7, 1.95, 4.75, .10, .08]])
    for n, hx, hz, a, reach in LEGS:
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        P = lambda t, y: [round(hx + c * reach * t, 2), y, round(hz + s * reach * t, 2)]          # noqa: E731
        J = [[hx, 1.1, hz], P(.42, 1.95), P(.80, .5), P(1, 0)]
        k.leg(n + "_l", "body", J, [18, -48, 24], 0, axis=[round(-s, 3), 0, round(c, 3)])
        fat = 1.35 if n == "la" else 1.0
        k.tube(n + "a_l", "case", n + "_l0", [J[0] + [.26, .30], P(.2, 1.55) + [.32 * fat, .34 * fat], J[1] + [.20, .22]])
        k.tube(n + "b_l", "case", n + "_l1", [P(.41, 2.0) + [.18, .18], P(.66, 1.05) + [.24 * fat, .26 * fat], J[2] + [.16 * fat, .15 * fat]])
        if n == "la":                                                 # the spade
            k.tube(n + "c_l", "case", n + "_l2", [P(.78, .55) + [.16, .14], P(.98, .16) + [.36, .12], P(1.22, .05) + [.24, .05]])
        else:
            k.tube(n + "c_l", "case", n + "_l2", [P(.79, .54) + [.12, .12], P(1.0, .08) + [.09, .08], P(1.12, .02) + [.02, .02]])
        REST[n] = (c * reach, s * reach)
    # the finger: sinew, then three joints with their knuckles, and what is left of a nail
    k.tube("sinew", "sinew", "tail0", [[0, .95, -4.1, .12, .10], [.05, .62, -4.8, .08, .07], [0, .50, -5.4, .20, .15]], lopsided=True)
    k.tube("fin0", "bone", "tail0", [[0, .46, -5.05, .34, .30], [0, .46, -5.4, .44, .38], [0, .46, -5.9, .27, .25], [0, .46, -6.9, .25, .23], [0, .42, -7.45, .38, .33], [0, .42, -7.75, .26, .25]])
    k.tube("fin1", "bone", "tail1", [[0, .40, -7.72, .24, .24], [0, .38, -8.0, .36, .31], [0, .36, -8.4, .22, .21], [0, .36, -9.2, .21, .20], [0, .34, -9.55, .30, .27], [0, .34, -9.76, .20, .2]])
    k.tube("fin2", "bone", "tail2", [[0, .33, -9.75, .19, .19], [0, .32, -9.98, .29, .25], [0, .28, -10.4, .17, .16], [0, .24, -10.95, .24, .15], [0, .20, -11.2, .10, .08]])
    k.tube("nail", "sinew", "tail2", [[0, .42, -10.6, .17, .05], [0, .41, -11.05, .19, .05], [0, .34, -11.5, .08, .03]])
    k.tint("nail", 1.0, ["nail"])
    k.tint("band", .9, ["case_*"], z=[-.3, .75], spots={"scale": .8, "min": .36, "seed": 4}, soft=.1)
    k.tint("band", .85, ["case_*"], z=[-1.95, -1.25], spots={"scale": .7, "min": .42, "seed": 9}, soft=.1)
    k.tint("rust", .6, ["case_*"], z=[-.2, .6], spots={"scale": .5, "min": .58, "seed": 6})
    k.tint("worn", .6, ["thorax", "head", "case_*", "l?a_*", "l?b_*"], spots={"scale": .7, "min": .60, "seed": 12})
    k.tint("deep", .6, ["thorax", "case_*"], spots={"scale": .6, "min": .62, "seed": 21})
    k.tint("fold", .8, ["sac"], n=[0, 1, 0], nmin=.3, soft=.3)
    k.tint("earth", .7, ["la?_*", "head", "ruff"], y=[-9, .8], spots={"scale": .5, "min": .45, "seed": 3})
    k.tint("old", .75, ["fin*"], spots={"scale": .6, "min": .52, "seed": 5, "stretch": [1, 1, 1.8]})
    k.tint("pale", .6, ["fin*"], n=[0, 1, 0], nmin=.5, spots={"scale": .8, "min": .45, "seed": 17})
    k.coats = {"wild": {}}
    k.look = {"rim": .35}
    motion(k)
    return k


def dragged(k):
    """The finger is hung anew in every clip but the two it lies down in: whatever the beetle does before it, its end is on the ground."""
    import pymodel as pm
    np = pm.np
    m = pm.Mesh(k.spec()).arrays()
    b = m["bk"][:, 0].astype(int)

    def low(ph):
        """Heights of the finger's lowest point (its last two joints)."""
        mo = pm.Motion(k.spec())
        out = []
        for p in ph:
            X = mo.pose(name, p)
            out.append(min(float((m["v"][b == mo.ix[j]] @ X[mo.ix[j]][1, :3]).min() + X[mo.ix[j]][1, 3]) for j in ("tail1", "tail2")))
        return np.array(out)
    for name in ("stand", "graze", "walk", "run", "alert"):
        c = k.clips[name]
        if "keys" in c:
            for q in c["keys"]:
                v = q["pose"]["tail0"] = list(q["pose"]["tail0"])
                for _ in range(6):
                    v[0] = round(v[0] - math.degrees(low([q["t"]])[0] / .135), 2)
            continue
        v = c["pose"]["tail0"] = list(c["pose"]["tail0"])
        ph = [i / 16 for i in range(16)]
        own = [osc("tail0", "rx", .01, 0, 2), osc("tail0", "rx", .01, .25, 2), osc("tail0", "rx", .01, 0), osc("tail0", "rx", .01, .25), osc("tail0", "rx", .01, 0, 4), osc("tail0", "rx", .01, .25, 4)]
        c["osc"] = [o for o in c["osc"] if not (o.get("bone") == "tail0" and o["ch"] == "rx")] + own
        for _ in range(8):                                            # what is left of its height, wave by wave, is taken out at the root
            y = np.degrees(low(ph) / .135)
            v[0] = round(v[0] - float(y.mean()), 2)
            for o in own:
                w = np.cos(math.tau * (o.get("k", 1) * np.array(ph) - o.get("at", 0)))
                o["amp"] = round(o["amp"] - float(2 * (y * w).mean()), 2)


def motion(k):
    both = lambda b, *v: {b + "_l": list(v), b + "_r": [v[0], -v[1], -v[2]]}          # noqa: E731

    def finger(b, side=0.0):
        """Bent by b: the knuckles up, the tip on the ground."""
        return {"tail0": [round(18 * b, 1), side, 0], "tail1": [round(-33 * b, 1), 0, 0], "tail2": [round(-10 * b, 1), 0, 0]}
    feel = [osc("feel_l", "ry", 12, 0, 2), osc("feel_r", "ry", 12, .35, 2), osc("feel_l", "rx", 7, .2, 3), osc("feel_r", "rx", 7, .55, 3)]
    k.loop("stand", finger(.35), [osc("head", "ry", 6), osc("sac", "rx", 2, 0, 2), osc("body", "y", .04, .1)] + feel, 4.0)
    wave = {"lc_l": 0, "lb_l": .20, "la_l": .40, "lc_r": .5, "lb_r": .70, "la_r": .90}

    def pull(q):
        b = .75
        return [osc("body", "z", .30 * q, 0, 2), osc("body", "rx", 1.5 * q, .2, 2), osc("body", "ry", 4.5, .1), osc("body", "rz", 3.5, .3), osc("thorax", "ry", -5, .1), osc("sac", "ry", 5, .3), osc("tail0", "ry", 7, .45),
                osc("tail0", "rx", 18 * b, .42, 2), osc("tail1", "rx", -33 * b, .42, 2), osc("tail2", "rx", -10 * b, .42, 2)]
    k.gait("walk", .30, 1.3, .74, .6, wave, {"body": [2, 0, 0, 0, .14, 0], **finger(.80)}, pull(1) + feel, tuck=10)
    k.gait("run", .40, .66, .68, .7, wave, {"body": [1.5, 0, 0, 0, .24, 0], **finger(.80)}, pull(1.2) + feel[:2], tuck=12)
    # nose down in the grave earth, sifting it with the jaws; the spades scrape by turns
    k.loop("graze", {"body": [9, 0, 0, 0, -.1, 0], "head": [18, 0, 0], **finger(.2), **both("feel", 6, 14, 0)}, [osc("head", "ry", 13), osc("head", "rx", 4, .1, 4), osc("jaw_l", "ry", 16, 0, 5), osc("jaw_r", "ry", -16, 0, 5), osc("body", "ry", 3, .1)], 2.8)
    # it stops; knocks three times; and listens
    e = lambda t, q: {"t": t, "pose": {"body": [q * 7, 0, 0, 0, -.12 - .10 * q, 0], "thorax": [q * 4, 0, 0], "head": [-10 + 34 * q, 0, 0], **finger(.35), "feel_l": [-14 + 10 * q, 22, 0], "feel_r": [-14 + 10 * q, -22, 0]}}          # noqa: E731
    k.clips["alert"] = {"cycle_s": 3.6, "keys": [e(0, 0), e(.10, 0), e(.13, 1), e(.17, .25), e(.21, 1), e(.25, .25), e(.29, 1), e(.36, 0), e(1, 0)]}

    dragged(k)

    def drawn(t, y=0.0):
        o = {}
        for n, (x, z) in REST.items():
            for s, m in (("_l", 1), ("_r", -1)):
                o[n + s] = [round(-m * x * t, 2), y, round(-z * t, 2)]
        return o
    # asleep: everything in under the cases, and the finger bent round against its side
    k.loop("sleep", {"body": [0, 0, 0, 0, -.6, 0], "thorax": [4, 0, 0], "head": [22, 0, 0, 0, 0, -.5], **both("feel", 30, 60, 0), "tail0": [3, -84, 0], "tail1": [0, -58, 0], "tail2": [0, -44, 0]}, [osc("sac", "rx", 1.5), osc("body", "y", .02)], 6.5, feet=drawn(.82, -.5), attach=1)
    k.lies.append("sleep")
    # the legs go in, it sinks over to one side; then the finger draws up once, and opens, and that is the end of it
    k.own_death = True
    d = lambda y, rz, b, side=0: {"body": [3, 0, rz, 0, y, 0], "thorax": [4, 0, 0], "head": [14, 10, 0], **both("jaw", 0, 16, 0), "feel_l": [16, 20, 0], "feel_r": [-6, -24, 0], **finger(b * 1.5, side), "tail0": [round(27 * b - 3, 1), side, 0]}          # noqa: E731
    f = drawn(.66, -.75)
    k.once("dead", [(0, finger(.35)), (.12, d(.1, -4, .3)), (.14, d(.1, -4, .3), {}, 1), (.34, d(-.5, 26, .1), f, 1), (.42, d(-.5, 19, .1), f, 1), (.50, d(-.5, 22, .08), f, 1), (.64, d(-.5, 22, .08), f, 1), (.76, d(-.5, 22, 1.0), f, 1), (.86, d(-.5, 22, .9), f, 1), (1, d(-.5, 22, 0), f, 1)], 2.8)
    for q in k.clips["dead"]["keys"][3:]:
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["##.", ".##"], "hind": ["#.", ".#"]}, "cell_m": .005, "stride_m": .14, "gauge_m": .13, "order": "pricks in slanting threes, and down the middle a groove, broken where it rested between two pulls",
               "doc": "A groove as wide as a finger between two rows of pricks, always towards the barrows; do not follow it to see what the finger is wide."}


SPECIES = {"grave_beetle": grave_beetle}
