"""The fire salamander: black, wet, with broken yellow along its back; blunt head, legs out to the side, a round tail. It crawls
with the whole of it bending: when the left hand goes forward the breast turns after it and the hips turn the other way."""
from make_wild import Beast, osc

TAIL = ["tail%d" % i for i in range(5)]


def fire_salamander():
    k = Beast("fire_salamander", "A fire salamander: black and wet, broken dull-yellow patches, a crawl that bends like an S.", .25, .33)
    k.colors.update({"skin": "#1d1b1c", "deep": "#121112", "blue": "#33363c", "yellow": "#a08334", "ochre": "#75592a", "belly": "#2b2829", "eye": "#080707"})
    k.mats.update({"skin": {"kind": "chitin", "color": "skin"}})
    k.mats.pop("coat")
    k.finish["all"] = {"grain": .10, "streak": 1, "top": .14, "under": .16, "edge": .05}
    T = [(1.0, -2.9), (.95, -4.2), (.85, -5.5), (.72, -6.7), (.6, -7.8)]
    k.frame4([(1.05, -1.9), (1.05, -.9), (1.05, .1), (1.05, 1.1), (1.05, 2.0)], [(1.1, 2.8), (1.15, 3.2)], (1.15, 3.5), (-.18, .2), (.8, .3, -.2), T)
    k.bones = [b for b in k.bones if b["name"] != "ear_l"]
    k.life.pop("ears", None)
    k.life.pop("ears_flat", None)
    k.life["tail_stream"] = 0
    k.path("torso", "skin", [(1.0, -3.0, .74, .72, "hind"), (1.05, -2.2, .98, .84, "hind"), (1.05, -1.1, 1.05, .86, "loin"), (1.05, .1, 1.16, .90, "body"), (1.05, 1.1, 1.10, .86, "rib"), (1.05, 2.0, 1.0, .80, "chest"), (1.08, 2.8, .82, .68, "neck1"), (1.12, 3.3, .86, .66, "head")], c=.36, caps=[True, False])
    k.on("head", "skin", "head", None, [(-.35, .02, .84, .62), (.35, .06, 1.14, .66), (1.15, .0, 1.06, .56), (1.85, -.06, .72, .42), (2.15, -.08, .40, .26)], at=[0, 1.15, 3.5], c=.3, dir=-4)
    k.on("chin", "skin", "jaw", "head", [(.1, -.50, .82, .2), (1.2, -.46, .78, .17), (1.95, -.38, .40, .12)], c=.06)
    k.eye([.92, .48, .85], .24, .22, .16, glint=0)
    for x, t in ((.62, 1),):                                          # the poison glands behind the eyes
        k.on("gland_l", "skin", "head", "head", [(-.55, .42, .22, .16), (.0, .52, .34, .22), (.45, .5, .22, .16)], at=[x, 0, 0])
    F = [(.85, 1.0, 1.9), (1.95, 1.18, 1.65), (2.35, .22, 2.15), (2.45, 0, 2.3)]
    H = [(.85, 1.0, -2.1), (2.0, 1.22, -1.75), (2.35, .22, -2.35), (2.5, 0, -2.25)]
    for n, par, J, bend, ax, out in (("fore", "chest", F, [26, -70], [-.35, 0, .94], (.35, .94)), ("hind", "hind", H, [28, -72], [.2, 0, .98], (.75, .66))):
        k.leg(n + "_l", par, J, bend, .15, axis=ax)
        k.tube(n + "a_l", "skin", None, [[*J[0], .40, .40], [*J[1], .33, .34], [*J[2], .22, .22]], bones=[n + "_l0", n + "_l0", n + "_l1"])
        x, z = J[2][0], J[2][2]
        k.tube(n + "p_l", "skin", n + "_l2", [[x - .05, .24, z, .24, .2], [x + out[0] * .5, .1, z + out[1] * .5, .30, .1]])
        for i, a in enumerate((-.9, -.3, .3, .9)):
            dx, dz = out[0] - out[1] * a * .8, out[1] + out[0] * a * .8
            m = (dx * dx + dz * dz) ** .5
            s = [x + out[0] * .35, z + out[1] * .35]
            k.tube("%st%d_l" % (n, i), "skin", n + "_l2", [[s[0], .1, s[1], .1, .09], [s[0] + dx / m * .85, .05, s[1] + dz / m * .85, .06, .05]], caps=[False, True])
    k.path("tail", "skin", [(1.0, -2.7, .66, .64, "tail0"), (.97, -4.0, .56, .58, "tail0"), (.88, -5.3, .47, .50, "tail1"), (.76, -6.6, .37, .40, "tail2"), (.62, -7.8, .26, .29, "tail3"), (.46, -9.0, .10, .12, "tail4")], c=.16)
    everything = ["torso", "tail", "head"]
    k.tint("blue", .45, everything + ["fore*", "hind*"], n=[0, 1, 0], nmin=.5, spots={"scale": .5, "min": .52, "seed": 21})
    k.tint("belly", .8, everything, n=[0, -1, 0], nmin=.3)
    # two broken rows of yellow down the back, a bar here and there across, none two alike
    k.tint("yellow", 1, ["torso", "tail"], ax=[.2, 9], y=[1.05, 9], spots={"scale": .95, "min": .545, "seed": 4, "stretch": [.8, .8, 1.25]})
    k.tint("yellow", 1, ["torso"], y=[.5, 1.5], ax=[.8, 9], spots={"scale": .8, "min": .62, "seed": 17})
    k.tint("yellow", 1, ["gland_*"])
    k.tint("yellow", .95, ["head"], space="part", ax=[.4, 9], y=[.1, 9], z=[.9, 1.6])
    k.tint("yellow", 1, ["forea_*", "hinda_*"], ax=[1.2, 1.8], y=[1.05, 9])
    k.tint("ochre", .55, everything + ["gland_*"], spots={"scale": .32, "min": .66, "seed": 9})
    k.coats = {"wild": {}, "banded": {"paint": [{"color": "yellow", "a": 1, "parts": ["torso", "tail"], "ax": [.4, .75], "y": [1.3, 9]}]}}
    k.look = {"rim": .5, "eye_shine": .3}
    motion(k)
    return k


def motion(k):
    gulp = [osc("jaw", "rx", 2.0, 0, 6)]
    bow = {"rib": [0, 5, 0], "chest": [0, 4, 0], "head": [0, -6, 0], "loin": [0, 5, 0], "hind": [0, 5, 0], "tail0": [0, 12, 0], "tail1": [0, -10, 0], "tail2": [0, -16, 0], "tail3": [0, -14, 0]}
    k.loop("stand", bow, [osc("neck1", "ry", 4, .1), osc("rib", "rx", .8, 0, 2), osc("tail3", "ry", 6, .3)] + gulp, 4.0)
    # a hand and the foot across from it together; the back a standing bend between hips and shoulders, running out along the tail
    pairs = {"hind_l": 0, "fore_r": .06, "hind_r": .5, "fore_l": .56}

    def bend(a):
        out = [osc("rib", "ry", a * .8, .03), osc("chest", "ry", a, .06), osc("neck1", "ry", -a * .7, .10), osc("head", "ry", -a * .9, .10), osc("loin", "ry", a * .8, .0), osc("hind", "ry", a, .98)]
        return out + [osc("tail%d" % i, "ry", a * v, .98 - i * .13) for i, v in enumerate((1.0, 1.2, 1.35, 1.4, 1.3))] + [osc("body", "x", a * .018, .25), osc("body", "rz", a * .14, .8)]
    k.gait("walk", .34, 1.10, .66, .55, pairs, {"body": [0, 0, 0, 0, .05, 0]}, bend(14) + gulp, tuck=5)
    k.gait("run", .42, .55, .56, .7, pairs, {"body": [0, 0, 0, 0, .12, 0]}, bend(15), tuck=8)
    # it takes a worm: the head comes round, the tongue-less snap, two gulps
    lo = {"neck1": [10, 0, 0], "head": [4, 0, 0]}
    k.clips["graze"] = {"cycle_s": 3.2, "keys": [{"t": 0, "pose": {**bow, **lo}}, {"t": .3, "pose": {**bow, "chest": [2, 10, 0], "neck1": [10, 14, 0], "head": [4, 6, 0]}}, {"t": .36, "pose": {**bow, "body": [2, 0, 0, 0, -.05, .4], "chest": [3, 10, 0], "neck1": [12, 14, 0], "head": [-8, 6, 0], "jaw": [20, 0, 0]}},
                                                 {"t": .42, "pose": {**bow, "body": [2, 0, 0, 0, -.05, .5], "chest": [3, 10, 0], "neck1": [12, 14, 0], "head": [5, 6, 0]}}, {"t": .55, "pose": {**bow, "neck1": [-8, 8, 0], "head": [-8, 0, 0], "jaw": [8, 0, 0]}}, {"t": .62, "pose": {**bow, "neck1": [-10, 6, 0], "head": [-4, 0, 0]}}, {"t": .7, "pose": {**bow, "neck1": [-10, 4, 0], "head": [-10, 0, 0], "jaw": [6, 0, 0]}}, {"t": .8, "pose": {**bow, "neck1": [-4, 2, 0]}}, {"t": 1, "pose": {**bow, **lo}}]}
    # it lies in the wet and lets it in: belly down, chin down
    k.loop("drink", {**bow, "body": [0, 0, 0, 0, -.12, 0], "neck1": [8, 0, 0], "head": [-3, 0, 0]}, [osc("jaw", "rx", 4, 0, 5), osc("rib", "rx", .8, 0, 2)], 3.0)
    # sat up on its hands on a wet stone
    k.loop("sit", {"body": [-13, 0, 0, 0, .12, 0], "loin": [7, 7, 0], "hind": [6, 9, 0], "rib": [-3, 5, 0], "chest": [-2, 4, 0], "neck1": [-4, 0, 0], "head": [14, -6, 0], "tail0": [2, 16, 0], "tail1": [0, 20, 0], "tail2": [0, 24, 0], "tail3": [0, 24, 0], "tail4": [0, 20, 0]}, [osc("head", "ry", 5, .1), osc("rib", "rx", 1.0, 0, 3), osc("tail4", "ry", 6)] + gulp, 5.0, feet={"fore_l": [.1, 0, .2], "fore_r": [-.1, 0, -.1]})
    # high on stiff legs, back up, head down so that the glands are what you meet
    k.loop("alert", {"body": [2, 0, 0, 0, .55, 0], "rib": [8, 0, 0], "chest": [8, 0, 0], "loin": [-8, 0, 0], "hind": [-6, 0, 0], "neck1": [4, 0, 0], "head": [-2, 0, 0], "tail0": [16, 0, 0], "tail1": [10, 0, 0], "tail2": [6, 0, 0]}, [osc("body", "x", .10), osc("tail2", "ry", 12), osc("tail3", "ry", 14, .15), osc("tail4", "ry", 14, .3)], 2.6)
    k.loop("sleep", {"body": [0, 0, 0, 0, -.2, 0], "rib": [0, 16, 0], "chest": [0, 16, 0], "neck1": [3, 14, 0], "head": [-2, 12, 0], "loin": [0, -16, 0], "hind": [0, -16, 0], "tail0": [0, -26, 0], "tail1": [0, -32, 0], "tail2": [0, -34, 0], "tail3": [0, -32, 0], "tail4": [0, -28, 0]}, [osc("rib", "rx", .8), osc("body", "y", .03)], 6.0, feet={"fore_l": [-.3, 0, -.9], "fore_r": [.2, 0, .3], "hind_l": [-.2, 0, .7], "hind_r": [.3, 0, -.2]})
    k.lies.append("sleep")
    k.own_death = True
    limp = {"fore_l": [-.2, .3, -.9], "fore_r": [.1, .3, -.9], "hind_l": [-.2, .3, -.9], "hind_r": [.1, .3, -.9]}
    down = {"body": [0, 0, 158, 0, .2, 0], "rib": [0, 8, 0], "chest": [0, 10, 0], "head": [0, 8, 0], "jaw": [9, 0, 0], "loin": [0, -6, 0], "hind": [0, -8, 0], "tail0": [0, -10, 0], "tail1": [0, -10, 0], "tail2": [0, -8, 0]}
    k.once("dead", [(0,), (.2, {"body": [0, 0, 24, 0, .7, 0], "chest": [0, 10, 0], "hind": [0, -10, 0]}), (.30, {"body": [0, 0, 62, 0, .8, 0], "rib": [0, 9, 0], "loin": [0, -9, 0]}, limp), (.36, {"body": [0, 0, 82, 0, .8, 0], "rib": [0, 9, 0], "loin": [0, -9, 0], "tail0": [0, -6, 0]}, limp), (.42, {"body": [0, 0, 100, 0, .6, 0], "rib": [0, 9, 0], "loin": [0, -9, 0], "tail0": [0, -8, 0]}, limp), (.51, dict(down, body=[0, 0, 130, 0, .3, 0]), limp), (.6, down, limp), (.7, dict(down, body=[0, 0, 150, 0, .2, 0]), limp), (.85, down, limp), (1, down, limp)], 1.2)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.lies.append("dead")
    k.track = {"prints": {"fore": ["#.#.#", ".###.", "..#.."], "hind": ["#.#.#", "####.", ".##.."]}, "cell_m": .005, "stride_m": .10, "gauge_m": .09, "order": "hand and foot of crossing sides together, with the drag of the tail winding between them",
               "doc": "Four-fingered hands on either side of a wet line that never runs straight: look under the next log, and do not lick your fingers."}


SPECIES = {"fire_salamander": fire_salamander}
