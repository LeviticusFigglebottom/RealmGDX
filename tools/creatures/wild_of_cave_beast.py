"""The cave beast: pale, long in the arm, high at the shoulder, and where the eyes should be the skin goes on. It walks as a
blind man walks: each long hand is put out ahead, taps the ground, and only then is trusted. It never looks. When it has heard you
it stops with everything but one ear (bone `ear_l`, then `ear_r`), and that turns. `graze`: it licks the wet stone (`tongue`)."""
import numpy as np

from make_wild import Beast, about, bring, osc, topple


def cave_beast():
    k = Beast("cave_beast", "A cave beast: a pale long-armed thing with no eyes, that taps the dark ahead of it and turns an ear.", .32)
    k.colors.update({"coat": "#a39b8f", "deep": "#756e68", "light": "#beb6a8", "pale": "#cdc6b8", "vein": "#7f7a84", "blush": "#97766d", "points": "#8a7a70", "film": "#a88478", "rib": "#c9c0b0", "maw": "#4e2a2c", "tongue": "#8c5a58", "nail": "#4d463e", "pit": "#8d857b"})
    k.mats.update({"coat": {"kind": "matte", "color": "coat"}, "paw": {"kind": "matte", "color": "points"}, "film": {"kind": "membrane", "color": "film"}, "rib": {"kind": "matte", "color": "rib"}, "maw": {"kind": "matte", "color": "maw"}, "tongue": {"kind": "matte", "color": "tongue"}, "nail": {"kind": "matte", "color": "nail"},
                   "feel": {"kind": "matte", "color": "pale"}})
    k.finish["all"] = {"grain": .08, "streak": 2, "top": .06, "under": .2, "edge": .05}
    N1, N2, HD = (12.0, 6.4), (11.2, 8.3), (10.2, 9.9)
    k.frame4([(9.4, -5.4), (10.4, -2.7), (11.3, 0), (12.0, 2.5), (12.1, 4.6)], [N1, N2], HD, (-.95, .3), (1.2, .9, -.5), [(9.0, -7.0)])
    k.path("torso", "coat", [(8.9, -7.3, .7, .8, "hind"), (9.2, -6.3, 1.45, 1.6, "hind", {"top": .6}), (9.6, -4.8, 1.6, 1.9, "hind", {"top": .5}), (10.5, -2.4, 1.3, 1.5, "loin", {"top": .45}), (11.0, .1, 1.6, 2.1, "body", {"top": .45}), (11.4, 2.4, 1.9, 2.7, "rib", {"top": .45}), (11.7, 4.5, 1.85, 2.6, "chest", {"top": .5}), (11.9, 6.1, 1.2, 1.7, "chest", {"top": .6})], c=.6)
    k.path("neck", "coat", [(12.0, 4.9, 1.2, 1.7, "chest", {"top": .55}), (11.9, 6.7, .95, 1.2, "neck1", {"top": .6}), (11.1, 8.5, .85, 1.0, "neck2", {"top": .7}), (10.4, 9.7, .85, .9, "head")], c=.35, caps=[False, False])
    # the head: a smooth wedge with nothing on it
    k.on("head", "coat", "head", None, [(-1.1, .05, .8, .8), (-.3, .25, 1.3, 1.2), (.9, .25, 1.35, 1.15), (2.3, -.05, 1.0, .82), (3.7, -.28, .66, .54), (4.5, -.34, .42, .36)], at=[0, *HD], c=.42, dir=-26)
    k.on("chin", "coat", "jaw", "head", [(.4, -1.05, .75, .28), (2.4, -.98, .56, .22), (3.9, -.86, .32, .16)])
    k.on("mouth", "maw", "head", "head", [(.9, -.80, .62, .08), (3.8, -.74, .32, .07)])
    k.bones.append({"name": "tongue", "parent": "jaw", "on": "head", "at": [0, -.62, 1.4]})
    k.on("tongue", "tongue", "tongue", "head", [(.4, -.62, .22, .08), (2.6, -.62, .20, .07), (3.6, -.62, .08, .04)])
    k.on("nostril_l", "maw", "head", "head", [(4.3, .02, .08, .07), (4.62, -.10, .07, .06)], at=[.24, 0, 0])
    # ears: two hands' breadth of thin skin on ribs
    k.on("earroot_l", "coat", "ear_l", "head", [(-.5, 0, .5, .5), (.7, 0, .38, .36)], at=[1.15, .9, -.5], dir=60, rot=[0, 0, -40], c=.12)
    base = [1.25, 11.2, 9.1]
    sail = [(0, 0, 0), (1.5, 1.7, -.5), (2.7, 3.4, -1.3), (3.3, 4.9, -2.2), (3.4, 5.9, -3.0)]
    P = lambda q, dy=0.0, dz=0.0: [base[0] + q[0], base[1] + q[1] + dy, base[2] + q[2] + dz]                   # noqa: E731
    wide, up = (.35, 1.25, 1.65, 1.05, .15), np.array([.55, -.35, .9])
    k.tube("ear_l", "film", "ear_l", [P(q) + [w, .08] for q, w in zip(sail, wide)], up=[float(v) for v in up])
    for i, off in enumerate((-.95, 0, .95)):
        row = []                                                       # along the skin, one at each edge and one up the middle
        for j, w in enumerate(wide[:4 if off else 5]):
            d = np.subtract(sail[min(j + 1, 4)], sail[max(j - 1, 0)])
            u = np.cross(up, d)
            row.append(P(np.array(sail[j]) + u / np.linalg.norm(u) * off * w) + [.13 - .02 * j, .14 - .02 * j])
        k.tube("earrib%d_l" % i, "rib", "ear_l", [[float(v) for v in q] for q in row])
    # feelers: they hang from the lip and go before it
    k.bones.append({"name": "feel0_l", "parent": "head", "on": "head", "at": [.45, -.45, 3.6], "mirror": True})
    k.bones.append({"name": "feel1_l", "parent": "feel0_l", "on": "head", "at": [1.5, .55, 5.7], "mirror": True})
    k.on("whisk0_l", "feel", "feel0_l", "head", [(0, 0, .12, .11), (2.4, 0, .09, .08)], at=[.45, -.45, 3.6], dir=22, rot=[0, 26, 0])
    k.on("whisk1_l", "feel", "feel1_l", "head", [(-.1, 0, .09, .08), (3.0, 0, .05, .05)], at=[1.5, .55, 5.7], dir=-22, rot=[0, 16, 0])
    # arms: thin, too long, the elbow standing out behind
    F = [(1.5, 12.3, 4.4), (2.4, 8.0, 1.7), (2.1, 2.6, 4.3), (2.1, .6, 4.9), (2.1, 0, 5.4)]
    k.limb("fore_l", "chest", F, [26, -66, 60], [(0, -.2, .75, 1.35), (0, .3, .78, 1.1), (0, .95, .5, .6), (1, .06, .56, .62), (1, .5, .42, .48), (1, 1.0, .40, .44), (2, .6, .42, .42), (3, .2, .46, .42)], c=.18, glide=.45)
    H = [(1.3, 9.2, -5.0), (1.9, 5.8, -3.2), (1.6, 2.9, -6.2), (1.6, .6, -5.3), (1.6, 0, -4.9)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.2, .8, 1.5), (0, .3, 1.0, 1.6), (0, .95, .62, .85), (1, .5, .48, .6), (1, .97, .42, .52), (2, .5, .42, .46), (3, .2, .46, .44)], c=.2, glide=.3)
    x, z = F[-1][0], F[-1][2]                                          # three long fingers and a palm
    k.along("palm_l", "paw", "fore_l3", [(z - .7, x, .3, .42, .28), (z + .5, x, .32, .56, .28)])
    for i, a in enumerate((-.75, 0, .75)):
        k.tube("finger%d_l" % i, "paw", "fore_l3", [[x + a * .45, .32, z + .3, .22, .22], [x + a * 1.0, .42, z + 1.6, .17, .18], [x + a * 1.35, .14, z + 2.9, .13, .12]])
        k.tube("nail%d_l" % i, "nail", "fore_l3", [[x + a * 1.35, .14, z + 2.8, .09, .09], [x + a * 1.5, .05, z + 3.4, .03, .03]])
    k.paw("hind_l", .7, .5, 2.2, 3, mat="paw", spread=.3, heel=.42, claw=.3, claw_mat="nail")
    k.path("tail", "coat", [(9.0, -7.0, .4, .4, "tail0"), (8.5, -8.0, .12, .12, "tail0")])
    for i, (y, zz, b) in enumerate(((11.45, -4.9, "hind"), (12.0, -2.9, "loin"), (12.7, -1.0, "loin"), (13.35, .8, "body"), (14.0, 2.5, "rib"), (14.25, 4.3, "chest"))):
        k.block("knob%d" % i, "coat", b, [0, y - .1, zz], (.3, .32, .42), c=.1, taper=.6)
    all_ = ["torso", "neck", "head", "fore_*", "hind_*", "knob*"]
    k.tint("light", .6, all_, spots={"scale": 1.8, "min": .56, "seed": 3})
    k.tint("vein", .5, all_, spots={"kind": "cells", "scale": 2.0, "min": .28, "max": .40, "seed": 11})
    k.tint("deep", .45, ["torso", "neck"], n=[0, -1, 0], nmin=.4, soft=.5)
    for zz in (-.2, 1.2, 2.6, 4.0):
        k.tint("deep", .6, ["torso"], y=[9.4, 12.8], z=[zz, zz + .5], soft=.15)
    k.tint("blush", .55, ["fore_*", "hind_*"], y=[-1, 3.4], soft=1.8)
    k.tint("blush", .5, ["head", "chin"], space="part", z=[3.2, 9], soft=1.0)
    k.tint("pit", .8, ["head"], space="part", ax=[.75, 9], y=[.25, .85], z=[1.0, 2.1], soft=.25)          # a dent, and skin over it
    k.tint("vein", .6, ["ear_l"], spots={"kind": "cells", "scale": 1.4, "min": .24, "max": .38, "seed": 5})
    k.coats = {"wild": {}, "clay": {"colors": {"coat": "#937f6d", "deep": "#65564b", "light": "#ab9784", "pale": "#c0b09c", "points": "#745f52"}}}
    k.life["ears_flat"] = [0, -60, 0]
    k.life["look"] = []                                                # it never looks at anything
    k.look = {"rim": .35}
    motion(k, F, H)
    return k


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    away = [0, 0, -1.6]
    hid = {"tongue": [0, 0, 0, 0, .1, -1.0]}
    comb = [osc("feel0_l", "ry", 12, 0, 2), osc("feel0_r", "ry", 12, .3, 2), osc("feel1_l", "rx", 14, .1, 3), osc("feel1_r", "rx", 14, .5, 3)]
    ears = [osc("ear_l", "ry", 26, 0), osc("ear_r", "ry", 26, .28), osc("ear_l", "rz", 5, .2, 2), osc("ear_r", "rz", 5, .6, 2)]
    k.loop("stand", {**hid, "neck1": [6, 0, 0], "head": [-4, 0, 0]}, [osc("rib", "rx", .9), osc("chest", "rx", .7, .05), osc("neck1", "ry", 5, .3), osc("head", "rz", 5, .35)] + comb + ears, 5.6)
    # the hand goes out, touches, lifts, and is set down
    k.gait("walk", .86, 1.9, .66, .9, {"hind_l": 0.0, "fore_l": .25, "hind_r": .5, "fore_r": .75}, {**hid, "body": [2, 0, 0, 0, -.5, 0], "neck1": [12, 0, 0], "head": [-8, 0, 0]},
           [osc("body", "y", .25, .3, 2), osc("body", "z", .35, .1, 2), osc("body", "rz", 2.6, .8), osc("hind", "ry", 6, .04), osc("chest", "ry", -6, .05), osc("chest", "rz", 4, .75), osc("neck1", "ry", 7, .3), osc("head", "rz", 4, .3)] + comb + [osc("ear_l", "ry", 14, .1, 2), osc("ear_r", "ry", 14, .5, 2)], tuck=16)

    def tap(leg, at):                                                 # through its swing: out and down (a touch), up, and home
        s0, sw = at + .66, .34
        rows = [(0.0, 0, 0), (.30, 1.6, 2.2), (.52, .05, 3.4), (.60, .0, 3.4), (.78, 1.1, 1.6), (1.0, 0, 0)]
        return [((s0 + sw * u) % 1, leg, y, z) for u, y, z in rows]
    marks = tap("fore_l", .25) + tap("fore_r", .75)
    ts = sorted({0.0, 1.0} | {round(t, 4) for t, *_ in marks})

    def off(leg, t):
        q = sorted((round(m[0], 4), m[2], m[3]) for m in marks if m[1] == leg)
        q = [(q[-1][0] - 1, *q[-1][1:])] + q + [(q[0][0] + 1, *q[0][1:])]
        for a, b in zip(q, q[1:]):
            if a[0] <= t <= b[0]:
                u = (t - a[0]) / max(1e-6, b[0] - a[0])
                return [0, round(a[1] + (b[1] - a[1]) * u, 3), round(a[2] + (b[2] - a[2]) * u, 3)]
        return [0, 0, 0]
    k.clips["walk"]["keys"] = [{"t": t, "feet": {n: off(n, t) for n in ("fore_l", "fore_r")}} for t in ts]
    k.clips["walk"]["even"] = True
    # when it must, it goes like something poured: low, long, without a sound
    k.gait("run", 2.7, .58, .25, 1.5, {"hind_l": 0.0, "hind_r": .07, "fore_l": .47, "fore_r": .56}, {**hid, "body": [3, 0, 0, 0, -2.6, 0], "chest": [4, 0, 0], "neck1": [-10, 0, 0], "neck2": [-6, 0, 0], "head": [10, 0, 0], "ear_l": [0, -62, 0], "ear_r": [0, 62, 0], "feel0_l": away, "feel0_r": away},
           [osc("body", "y", .5, .82), osc("body", "rx", 6, .48), osc("loin", "rx", -13, .88), osc("hind", "rx", -14, .88), osc("rib", "rx", 9, .84), osc("chest", "rx", 8, .82), osc("neck1", "rx", -10, .8), osc("head", "rx", -5, .7)], tuck=46)
    low = {"body": [10, 0, 0, 0, -3.4, 0], "loin": [-4, 0, 0], "chest": [8, 0, 0], "neck1": [30, 0, 0], "neck2": [14, 0, 0], "head": [-14, 0, 0], "feel0_l": [-62, 0, 0], "feel0_r": [-62, 0, 0], "feel1_l": [24, 0, 0], "feel1_r": [24, 0, 0]}
    st = {"fore_l": [.9, 0, 1.8], "fore_r": [-.9, 0, .6], "hind_l": [.3, 0, .8], "hind_r": [-.3, 0, 1.2]}
    lip = (0, k.at["head"][1] - 2.7, k.at["head"][2] + 3.9)
    # it licks the stone: long, slow, one side and then the other
    k.loop("graze", {**low, "jaw": [15, 0, 0], "tongue": [4, 0, 0, 0, 0, .5]}, [osc("tongue", "z", .8), osc("tongue", "rx", 8, .1), osc("head", "rx", -7, .05), osc("neck1", "ry", 7, .25), osc("head", "rz", 8, .25), osc("ear_l", "ry", 24, .1), osc("ear_r", "ry", 24, .45)] + comb[:2], 2.6, feet=st)
    k.loop("drink", {**low, "jaw": [6, 0, 0], "tongue": [6, 0, 0, 0, 0, .2]}, [osc("tongue", "z", .7, 0, 5), osc("jaw", "rx", 3, 0, 5), osc("ear_l", "ry", 24, .1), osc("ear_r", "ry", 24, .45)] + comb[:2], 3.0, feet=st)
    bring(k, "drink", "head", lip, .3, {"neck1": 10, "chest": 4, "body": 3}, least=-4, most=5)
    for b in ("neck1", "chest", "body"):
        k.clips["graze"]["pose"][b] = list(k.clips["drink"]["pose"][b])
    # heard: a hand still in the air, the head turned nowhere; one ear comes round, and then the other
    held = {**hid, "body": [-1, 0, 0, 0, 0, -.5], "neck1": [2, 0, 0], "head": [2, 0, 9]}
    fa = {"fore_l": [.1, 2.6, 1.8, 20], "fore_r": [.4, 0, -.3], "hind_l": [0, 0, .3], "hind_r": [0, 0, -.5]}
    e = lambda t, a, b: {"t": t, "pose": {**held, "ear_l": [0, a, 0], "ear_r": [0, b, 0]}, "feet": fa}          # noqa: E731
    k.clips["alert"] = {"cycle_s": 5.0, "keys": [e(0, 40, -40), e(.16, 40, -40), e(.22, -48, -40), e(.48, -48, -40), e(.54, -48, 52), e(.80, -48, 52), e(.90, 40, -40), e(1, 40, -40)], "osc": [osc("rib", "rx", .5, 0, 3)]}
    # too near: it stands up on end, both ears spread at you like hands, and it clicks
    up = {**hid, "body": about(k, hip, -40, -.6, .4), "hind": [6, 0, 0], "chest": [-4, 0, 0], "neck1": [20, 0, 0], "neck2": [14, 0, 0], "head": [22, 0, 0], "jaw": [10, 0, 0], "ear_l": [0, -30, -26], "ear_r": [0, 30, 26]}
    from make_wild import hang as at_side
    k.loop("threat", up, [osc("jaw", "rx", 9, 0, 6), osc("head", "rz", 7), osc("neck1", "ry", 5, .2), osc("ear_l", "rz", 5, 0, 6), osc("ear_r", "rz", -5, 0, 6), osc("chest", "rx", 1, 0, 2)] + comb, 2.4,
           feet={"fore_l": at_side(k, up, "fore_l", -7.0, 3.6, .8, 40)[:3], "fore_r": at_side(k, up, "fore_r", -7.8, 3.0, .8, 40)[:3], "hind_l": [.3, 0, .4], "hind_r": [-.3, 0, -.2]})
    # asleep: folded down on itself, and the ears shut over the face like two doors
    k.loop("sleep", {**hid, "body": [4, 0, 0, 0, -8, 0], "chest": [2, 0, 0], "neck1": [-28, 0, 0], "neck2": [4, 0, 0], "head": [22, 0, 0], "ear_l": [120, 0, 34], "ear_r": [120, 0, -34], "feel0_l": [-34, 0, 0], "feel0_r": [-34, 0, 0], "feel1_l": [30, 0, 0], "feel1_r": [30, 0, 0], "fore_l0": [0, 0, 0, 0, 1.0, -.6], "fore_r0": [0, 0, 0, 0, 1.0, -.6]},
           [osc("rib", "rx", 1.4), osc("rib", "rz", 1.0), osc("chest", "rx", .9, .05), osc("ear_l", "ry", 5, .1), osc("ear_r", "ry", -5, .1)], 7.0, feet={"fore_l": [-.1, 8.2, 5.2], "fore_r": [.1, 8.2, 4.6], "hind_l": [.3, 5.6, 3.2], "hind_r": [-.3, 5.6, 3.2]}, attach=1)
    k.lies.append("sleep")
    topple(k, {**hid, "body": [0, 0, 82, 0, -6, 0], "rib": [3, -3, 0], "chest": [4, -3, 0], "neck1": [8, -6, 0], "neck2": [6, -4, 0], "head": [0, -4, 0], "jaw": [8, 0, 0], "ear_l": [-64, 0, 44], "ear_r": [-30, 0, -34], "feel0_l": [-30, 0, 0], "feel0_r": [-40, 50, 0], "feel1_r": [0, 30, 0]},
           {"fore_l": [.3, 3.6, 1.8, 34], "fore_r": [.1, 7.0, -1.0, 40], "hind_l": [.3, 1.6, 1.0, 26], "hind_r": [.2, 2.4, -1.0, 26]}, 1.3, sink=-3.0)
    k.track = {"prints": {"fore": ["#....#....#", "#....#....#", ".#...#...#.", ".#..##..#..", "..#.##.#...", "...####....", "...####....", "....##....."], "hind": ["#..#..#", "##.#.##", ".#####.", ".#####.", "..###.."]}, "cell_m": .018, "stride_m": .86, "gauge_m": .26,
               "order": "every fore print twice: a light one a hand's length ahead, and behind it the one that bore weight", "doc": "Three long fingers in the wet clay, and before each print the same fingers again, only just: it asked the ground first."}


SPECIES = {"cave_beast": cave_beast}
