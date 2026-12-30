"""The common toad: broader than its body is long, belly on the ground, no waist and hardly a neck; heavy brows, two long glands
behind the eyes, warts along the outline of its back. It never leaps: it gets up on four short bent legs and walks. Met, it blows itself up."""
import math

from make_wild import Beast, osc

# the trunk from behind: (middle, z, half its breadth, half its height, bone)
TRUNK = [(.95, -3.75, 1.3, .62, "hind"), (1.45, -3.1, 2.55, 1.20, "hind"), (1.85, -2.0, 3.35, 1.72, "hind"), (2.05, -.7, 3.70, 1.98, "body"), (2.10, .6, 3.55, 1.96, "body"), (2.12, 1.6, 3.05, 1.80, "chest"), (2.15, 2.3, 2.60, 1.56, "chest")]


def top_at(x, z):
    """How high its back is there, and how broad it is."""
    for a, b in zip(TRUNK, TRUNK[1:]):
        if a[1] <= z <= b[1]:
            t = (z - a[1]) / (b[1] - a[1])
            y, w, h = (a[i] + (b[i] - a[i]) * t for i in (0, 2, 3))
            u = abs(x) / w
            return y + h * (1 if u < .52 else 1 - .78 * ((u - .52) / .48) ** 1.6), w
    raise ValueError(z)


def toad():
    k = Beast("toad", "A common toad: broad, dry, warted, copper-eyed under heavy brows; it walks, and blows itself up when it is met.", .25, .23)
    k.colors.update({"skin": "#5f5140", "deep": "#3a3026", "light": "#7d6c53", "belly": "#a3957a", "moss": "#5a5540", "wart": "#75634a", "rust": "#7b4d2e", "iris": "#6f4a2a", "eye": "#0c0a08", "tongue": "#a5625a"})
    k.mats.update({"skin": {"kind": "matte", "color": "skin"}, "wart": {"kind": "matte", "color": "wart"}, "belly": {"kind": "matte", "color": "belly"}, "iris": {"kind": "chitin", "color": "iris"}, "tongue": {"kind": "chitin", "color": "tongue"}})
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .20, "streak": 1, "top": .12, "under": .18, "edge": .05}
    N = [0, 2.35, 2.2]                                                 # where the head sits on
    k.bone("body", [0, 2.0, -.8])
    k.bone("chest", [0, 2.2, 1.0], "body")
    k.bone("head", N, "chest")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.75, -.2]})
    k.bones.append({"name": "tongue", "parent": "head", "on": "head", "at": [0, -.70, .3]})
    k.bone("hind", [0, 1.7, -2.2], "body")
    k.bone("throat", [0, 1.2, 2.6], "head")
    k.path("torso", "skin", TRUNK, c=1.05, caps=[True, True])
    k.on("head", "skin", "head", None, [(-.7, -.05, 2.55, 1.28), (.2, .0, 2.50, 1.24), (.95, -.08, 2.20, 1.06), (1.55, -.20, 1.72, .84), (1.95, -.30, 1.15, .58)], at=N, c=.55, dir=0)
    k.on("chin", "belly", "jaw", "head", [(-.8, -1.18, 2.42, .40), (.2, -1.14, 2.32, .36), (.95, -1.06, 2.00, .30), (1.52, -.98, 1.50, .24), (1.86, -.90, .98, .16)], c=.14)
    k.on("throat", "belly", "throat", "head", [(-1.0, -1.62, 1.9, .44), (.0, -1.58, 1.95, .44), (.8, -1.40, 1.45, .30)], c=.2)
    k.on("tongue", "tongue", "tongue", "head", [(-1.5, -.70, .24, .08), (.5, -.70, .30, .08), (1.1, -.70, .40, .11)])
    # the eye lies in the side of the head, and the brow over it like the eaves of a roof
    at = [2.10, .50, .60]
    k.bones.append({"name": "eye_l", "parent": "head", "on": "head", "at": at, "mirror": True})
    k.on("iris_l", "iris", "eye_l", "head", [(-.48, .0, .24, .16), (-.28, .02, .30, .29), (.28, .02, .30, .29), (.48, .0, .24, .16)], at=at, c=.12)
    k.on("eye_l", "eye", "eye_l", "head", [(-.34, .0, .26, .10), (-.18, .0, .32, .17), (.18, .0, .32, .17), (.34, .0, .26, .10)], at=[at[0] + .06, at[1], at[2] + .02], c=.08)
    k.on("brow_l", "skin", "head", "head", [(-1.15, .86, .40, .22, {"x": .06}), (-.55, 1.02, .56, .32, {"x": .04}), (.1, 1.06, .62, .33), (.65, .90, .56, .30, {"x": -.10}), (1.05, .60, .36, .22, {"x": -.34}), (1.35, .34, .14, .10, {"x": -.52})], at=[1.86, 0, .55], c=.18)
    k.shut = {"eye_l": [0, 0, 0, -.62, -.10, 0], "eye_r": [0, 0, 0, .62, -.10, 0]}
    # the two glands, from the eye back over the shoulder
    k.along("gland_l", "wart", "chest", [(1.95, 2.30, 3.42, .34, .30), (1.2, 2.62, 3.44, .52, .48), (.2, 2.86, 3.30, .54, .50), (-.7, 2.92, 3.06, .34, .34), (-1.05, 2.90, 2.94, .16, .16)], c=.18)
    # legs: short, bent, held wide
    J = [[2.65, 1.85, 1.45], [4.35, 1.62, .95], [4.05, .42, 2.15], [4.0, 0, 2.75]]
    k.leg("fore_l", "chest", J, [110, -270], 0, axis=[.75, 0, .66])
    k.tube("forea_l", "skin", None, [[2.3, 1.9, 1.5, .74, .78], [*J[1], .60, .60], [*J[2], .44, .42]], bones=["fore_l0", "fore_l0", "fore_l1"])
    x, z = J[2][0], J[2][2]
    k.tube("forep_l", "skin", "fore_l2", [[x + .02, .50, z - .15, .40, .32], [x, .16, z + .42, .52, .16]])
    for i, (dx, dz) in enumerate(((-.90, .25), (-.45, .82), (.2, .95), (.85, .5))):
        k.tube("foret%d_l" % i, "skin", "fore_l2", [[x + dx * .2, .16, z + .3 + dz * .2, .19, .13], [x + dx, .08, z + .32 + dz, .13, .08]], caps=[False, True])
    H = [[2.35, 1.45, -2.0], [4.55, 1.55, .0], [4.15, .50, -2.75], [4.75, 0, -.75]]
    k.leg("hind_l", "hind", H, [-250, 445, 0], 0, axis=[.84, 0, -.54])
    t = .86
    mid = lambda p, q, u: [p[i] + (q[i] - p[i]) * u for i in range(3)]      # noqa: E731
    k.tube("hinda_l", "skin", "hind_l0", [H[0] + [t, t], mid(H[0], H[1], .45) + [t * 1.05, t * 1.05], H[1] + [t * .66, t * .62]], up=[0, 1, 0])
    k.tube("hindb_l", "skin", "hind_l1", [mid(H[1], H[2], -.05) + [t * .56, t * .54], mid(H[1], H[2], .4) + [t * .70, t * .66], mid(H[1], H[2], 1.02) + [t * .42, t * .42]], up=[0, 1, 0])
    A, E = H[2], H[3]
    F = lambda u, s, y: [A[0] + (E[0] - A[0]) * u + s, y, A[2] + (E[2] - A[2]) * u]      # noqa: E731
    k.tube("hindc_l", "skin", "hind_l2", [F(-.08, 0, .48) + [.38, .34], F(.55, 0, .18) + [.52, .17]], up=[0, 1, 0])
    for i, (s, u) in enumerate(((-.8, .95), (-.3, 1.25), (.3, 1.38), (.9, 1.05))):
        k.tube("hindt%d_l" % i, "skin", "hind_l2", [F(.5, s * .4, .16) + [.19, .13], F(u, s, .08) + [.12, .07]], caps=[False, True], up=[0, 1, 0])
    # warts: along the highest line of the back, where one sees them against the light, and down the flanks
    for n, (wx, wz, s) in enumerate(((.75, 1.70, .24), (1.25, 1.05, .40), (.35, .62, .22), (.85, -.15, .42), (1.75, .15, .24), (.40, -1.05, .26), (1.35, -1.25, .42), (.80, -2.05, .28), (1.75, -2.30, .34), (.45, -2.85, .24), (2.35, -.55, .36), (2.45, .75, .22), (2.95, -1.35, .24), (3.15, .05, .30), (2.75, -2.05, .20))):
        y, w = top_at(wx, wz)
        o = max(0, wx / w - .5) * 1.5                                  # those on the flank stand out sideways
        k.tube("wart%d_l" % n, "wart", "body" if -1.8 < wz < .9 else "chest" if wz >= .9 else "hind", [[wx - o * .2, y - .25, wz, s * 1.2, s * 1.2], [wx + o * s * .4, y + s * .40, wz, s, s], [wx + o * s * .7, y + s * .95, wz, s * .45, s * .45]], caps=[False, True])
    body, limbs = ["torso", "head"], ["hinda_*", "hindb_*", "forea_*"]
    k.tint("belly", .9, ["torso"], y=[-1, .95], soft=.5)
    k.tint("light", .6, body + limbs + ["brow_*"], spots={"scale": .7, "min": .56, "seed": 6})
    k.tint("moss", .6, body, spots={"scale": 1.3, "min": .52, "seed": 13})
    k.tint("deep", .8, ["torso"], y=[1.6, 9], spots={"scale": .8, "min": .62, "seed": 3})
    k.tint("light", .55, ["torso"], ax=[0, .22], n=[0, 1, 0], nmin=.6, spots={"scale": .8, "min": .44, "seed": 40})              # a pale line down the middle, broken
    k.tint("deep", .7, limbs + ["hindc_*"], spots={"scale": .7, "min": .56, "seed": 9})
    k.tint("rust", .5, body + limbs, spots={"scale": .5, "min": .68, "seed": 31})
    k.tint("rust", .5, ["wart*", "gland_*"], spots={"scale": .5, "min": .60, "seed": 33})
    k.tint("deep", .55, ["brow_*"], spots={"scale": .5, "min": .56, "seed": 35})
    k.tint("belly", .4, ["foret*", "hindt*"], spots={"scale": .5, "min": .6, "seed": 5})
    k.coats = {"brown": {}, "olive": {"colors": {"skin": "#565436", "light": "#757250", "deep": "#322f20", "wart": "#7b744e"}}, "brick": {"colors": {"skin": "#5f4639", "light": "#7a604e", "deep": "#392a22", "wart": "#735646"}}}
    k.life = {"body": "body", "head": "head", "look": [["head", .5, .5, 0]]}
    k.look = {"rim": .3, "eye_shine": .5}
    motion(k)
    return k


def both(**legs):
    return {n + s: [m * v[0], *v[1:]] for n, v in legs.items() for s, m in (("_l", 1), ("_r", -1))}


def motion(k):
    throat = osc("throat", "y", .16, 0, 7)
    k.loop("stand", {}, [throat, osc("chest", "rx", .5)], 2.4)
    k.lies.append("stand")
    pairs = {"hind_l": 0, "fore_r": .08, "hind_r": .5, "fore_l": .58}
    sway = lambda a: [osc("chest", "ry", a, .06), osc("head", "ry", -a, .1), osc("hind", "ry", a, .98), osc("body", "rz", a * .5, .8), osc("body", "y", .10, .1, 2), osc("throat", "y", .12, 0, 3)]      # noqa: E731
    k.gait("walk", .24, 1.00, .68, .9, pairs, {"body": [1, 0, 0, 0, .85, 0]}, sway(7), tuck=18)
    k.gait("run", .30, .48, .58, 1.1, pairs, {"body": [2, 0, 0, 0, 1.0, 0], "head": [-3, 0, 0]}, sway(9), tuck=22)
    # a beetle: it gets up a little, turns, leans, the tongue is out and back, and the eyes press it down
    aim = {"body": [7, 8, 0, 0, .75, .3], "head": [3, 12, 0]}
    hit = {"body": [10, 8, 0, 0, .85, 1.0], "head": [-6, 12, 0]}
    gulp = {"eye_l": [0, 0, 0, -.45, -.12, 0], "eye_r": [0, 0, 0, .45, -.12, 0]}
    k.clips["graze"] = {"cycle_s": 3.4, "osc": [osc("throat", "y", .12, 0, 9)], "keys": [{"t": 0}, {"t": .22}, {"t": .34, "pose": aim}, {"t": .50, "pose": aim}, {"t": .525, "pose": {**hit, "jaw": [28, 0, 0], "tongue": [8, 0, 0, 0, 0, 3.2]}}, {"t": .555, "pose": {**hit, "jaw": [14, 0, 0]}},
                                                                  {"t": .58, "pose": aim}, {"t": .64, "pose": {**aim, **gulp}}, {"t": .69, "pose": aim}, {"t": .74, "pose": {**aim, **gulp}}, {"t": .80, "pose": aim}, {"t": .92}, {"t": 1}]}
    # it blows itself up, gets up on stiff legs and leans at you
    k.loop("alert", {"body": [9, 0, 0, 0, 1.7, .1], "chest": [4, 0, 0], "head": [12, 0, 0], "throat": [0, 0, 0, 0, -.30, 0]}, [osc("body", "x", .30), osc("body", "rz", 4), osc("chest", "rx", 1.5, 0, 2), osc("throat", "y", .10, 0, 4)], 2.6, feet=both(fore=[-.35, 0, 0], hind=[-.3, 0, 0]))
    k.loop("sleep", {"head": [7, 0, 0], "chest": [2, 0, 0]}, [osc("throat", "y", .08, 0, 2), osc("chest", "rx", .7)], 5.0, feet=both(fore=[-.3, 0, -.5]))
    k.lies.append("sleep")
    k.own_death = True
    limp = lambda u: both(fore=[.3 * u, .5 * u, -.3 * u, 24 * u], hind=[.5 * u, .5 * u, -2.6 * u, 50 * u])      # noqa: E731
    down = {"body": [-4, 0, 176, 0, .2, 0], "head": [-8, 5, 0], "jaw": [7, 0, 0]}
    k.once("dead", [(0,), (.18, {"body": [-10, 0, 24, 0, 1.0, 0], "jaw": [14, 0, 0]}, limp(.2)), (.32, {**down, "body": [-6, 0, 96, 0, 1.6, 0]}, limp(.6)), (.46, down, limp(.7)), (.56, down, limp(1.1)), (.64, down, limp(.85)), (.72, down, limp(1.08)), (.84, down, limp(1)), (1, down, limp(1))], 1.2)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#.#.#", ".###."], "hind": ["#.#.#", ".###.", "..#.."]}, "cell_m": .004, "stride_m": .24, "gauge_m": .50, "order": "hand and crosswise foot, the toes of the hands turned in, close as stitching", "doc": "Something short and stubborn went straight through the puddle and never hurried."}


SPECIES = {"toad": toad}
