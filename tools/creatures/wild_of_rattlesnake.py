"""The rattlesnake of the badlands: half as long again as the adder and three times its weight, a spade of a head on a thin neck,
diamonds down the back, the tail banded and blunt with the rattle on it (bone `rattle`). Gone near, it does not go: it heaps itself up,
the head well above the coil on a drawn neck, and the tail stands up behind and shakes. The frame is that of wild_of_adder.py."""
import math

from make_wild import osc
from wild_of_adder import Snake, dying, head, with_tongue


def girth(u):
    pts = [(0, .44), (.07, .50), (.20, .80), (.42, 1.04), (.66, .98), (.82, .70), (.92, .46), (1, .32)]
    for (a, p), (b, q) in zip(pts, pts[1:]):
        if u <= b:
            w = p + (q - p) * (u - a) / (b - a)
            return round(w, 3), round(w * .86, 3)
    return .32, .275


def rattlesnake():
    k = Snake("rattlesnake", "A rattlesnake: thick, dust-coloured, pale-edged diamonds down its back, a spade of a head and a rattle.", .167, .5, 1.5, 8, 10, girth)
    k.colors.update({"skin": "#857059", "dark": "#4b392c", "edge": "#a8957a", "side": "#74624e", "spot": "#5f4b3a", "belly": "#a3937a", "lip": "#a8957a", "band": "#28221f", "pale": "#a9a08d", "horn": "#8a7a5e", "eye": "#33261a", "mouth": "#9a7f74", "tongue": "#1f1919", "tooth": "#cfc6ae"})
    k.mats.update({"skin": {"kind": "scale", "color": "skin"}, "horn": {"kind": "matte", "color": "horn"}, "mouth": {"kind": "matte", "color": "mouth"}, "tongue": {"kind": "matte", "color": "tongue"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.mats.pop("coat")
    k.colors["coat"] = k.colors["skin"]
    k.finish["all"] = {"grain": .14, "streak": 1, "top": .08, "under": .14, "edge": .03}
    k.path("torso", "skin", k.rows, c=.36, caps=[True, False])
    head(k, 1.08, 2.3, .72)
    # the rattle: beads one in the other, the last the smallest
    z0, y0 = k.rows[0][1], k.rows[0][0]
    k.bone("rattle", [0, y0, z0], "tail%d" % (k.nt - 1))
    pts, z = [], z0 + .1
    for i in range(6):
        w = .36 - .028 * i
        pts += [[0, y0 + .02, round(z, 3), round(w * .72, 3), round(w * .6, 3)], [0, y0 + .02, round(z - .17, 3), round(w, 3), round(w * .82, 3)]]
        z -= .30
    k.tube("rattle", "horn", "rattle", pts + [[0, y0 + .02, round(z + .02, 3), .10, .08]])
    k.tint("side", .7, ["torso"], y=[-9, .85], soft=.25)
    k.tint("belly", .9, ["torso", "chin"], n=[0, -1, 0], nmin=.45)
    k.tint("edge", .45, ["torso", "skull"], spots={"scale": .7, "min": .60, "seed": 8})
    z = k.z_head - 1.3
    while z > z0 + 3.6:                                               # diamonds: pale, dark in it, dust in the middle
        w = next(q[2] for q in reversed(k.rows) if q[1] <= z)
        for col, a, s in (("edge", .95, 1.0), ("dark", .95, .78), ("skin", .8, .34)):
            k.tint(col, a, ["torso"], ball={"at": [0, round(w * 1.72, 3), round(z, 2)], "r": [round(w * .86 * s, 3), round(w * .9, 3), round(.95 * s, 3)]})
        for s in (-1, 1):
            k.tint("spot", .7, ["torso"], ball={"at": [round(s * w, 3), round(w * .9, 3), round(z - .9, 2)], "r": [.3, .34, .36]})
        z -= 1.8
    for i in range(4):                                                # the tail in bands
        k.tint("pale", .9, ["torso"], z=[round(z0 + .72 * i, 2), round(z0 + .72 * i + .36, 2)])
        k.tint("band", .9, ["torso"], z=[round(z0 + .72 * i + .36, 2), round(z0 + .72 * i + .72, 2)])
    k.tint("dark", .75, ["skull"], ax=[.45, 9], y=[k.at["head"][1] - .05, k.at["head"][1] + .42])          # the mask through the eye
    k.tint("edge", .5, ["rattle"], spots={"scale": .3, "min": .55, "seed": 3})
    k.coats = {"wild": {}, "red": {"colors": {"skin": "#8a5a42", "dark": "#54301f", "edge": "#ab7d5e", "side": "#744b38", "spot": "#623b2a", "belly": "#a98870", "lip": "#a87f64"}}, "ash": {"colors": {"skin": "#76726a", "dark": "#413d39", "edge": "#979286", "side": "#666259", "spot": "#514d47", "belly": "#97917f", "lip": "#97917f"}}}
    k.look = {"rim": .4, "eye_shine": .3}
    motion(k)
    k.track = {"prints": {}, "cell_m": .012, "stride_m": .28, "gauge_m": .12, "order": "one broad line in shallow curves, the dust pushed up on the outer side of each, and a fine second line where the tail ends",
               "doc": "A line as broad as three fingers. Where it goes under a ledge, listen before you reach."}
    return k


def motion(k):
    n = len(k.line)
    c = k.coil(4.9, 2.65)
    t1, t2, t3 = ["tail%d" % (k.nt - i) for i in (1, 2, 3)]
    rest = k.lay([*c[:-6], 78, 62, 36, 10, -8, -14], {"fore4": -16, "fore5": -36, "neck1": -30, "neck2": -6, "head": 9})
    k.loop_of("stand", 7.0, with_tongue(rest, (.30, .42), 1.1), [osc("head", "ry", 3, .1), osc("neck2", "rx", 1.0, 0, 2)])
    k.glide("walk", 34, 15.0, 1.5, extra=[osc("head", "rx", 1.2, 0, 2)], pose={"neck2": [-6, 0, 0], "head": [5, 0, 0], t1: [10, 0, 0]})
    k.glide("run", 34, 15.0, .72, pose={"neck2": [-8, 0, 0], "head": [7, 0, 0], t1: [14, 0, 0]})
    lift = {t1: 40, t2: 34, t3: 14}
    shake = lambda a, n: [osc("rattle", "ry", a, 0, n), osc("rattle", "rx", a * .4, .2, n), osc(t1, "ry", a * .35, .1, n)]          # n: turns in one cycle of the clip  # noqa: E731
    up = k.lay([*c[:-6], 80, 66, 40, 16, 4, 0], {**lift, "fore4": -12, "fore5": -36, "neck1": -54, "neck2": -34, "head": 6})
    ks = with_tongue(up, (.10, .20, .55, .66), 1.2)
    k.loop_of("alert", 4.0, ks, [osc("rattle", "ry", 5, 0, 60)])
    high = {t1: 66, t2: 58, t3: 26}
    back = k.lay([*c[:-6], 84, 58, 8, -42, -28, 0], {**high, "fore4": -26, "fore5": -46, "neck1": -46, "neck2": -22, "head": 12})
    tight = k.lay([*c[:-6], 92, 66, 4, -56, -38, 0], {**high, "fore4": -30, "fore5": -50, "neck1": -50, "neck2": -20, "head": 10})
    k.loop_of("threat", 2.4, [(0, back), (.4, tight), (.7, tight), (1, back)], shake(17, 36) + [osc("jaw", "rx", 4, .5), osc("body", "ry", 1.0, .1)])
    thrown = k.lay([*c[:-8], 14, 8, 4, 0, 0, 0, 0, 0], {**high, "fore3": -10, "fore4": -20, "fore5": -14, "neck1": 0, "neck2": 6, "head": -12})
    k.once("strike", [(0, back), (.26, {**tight, "jaw": [6, 0, 0]}), (.36, {**thrown, "jaw": [68, 0, 0]}), (.44, {**thrown, "jaw": [10, 0, 0]}), (.72, {**tight, "jaw": [4, 0, 0]}), (1, back)], 1.0)
    k.clips["strike"]["osc"] = shake(17, 15)
    s = k.coil(4.6, 1.9)
    s = [v - s[0] + c[0] + turn for v, turn in zip(s, [0] * (n - 3) + [6, 24, 52])]          # the head turned in from the ring
    k.loop("sleep", k.lay(s), [osc("fore3", "ry", .5), osc("body", "ry", .5, .2)], 8.0)
    wave = [26 * math.sin(math.tau * i / 10) for i in range(n)]
    eat = k.lay([*wave[:-3], 12, 4, 0], {"neck1": -7, "neck2": -5, "head": 8})
    k.loop("graze", {**eat, "jaw": [15, 0, 0]}, [osc("jaw", "rx", 8, 0, 3), osc("head", "ry", 8, .1, 3), osc("head", "rx", 3, .3, 3), osc("neck2", "ry", -5, .1, 3), osc("jaw", "ry", 5, .3, 3), osc("neck1", "ry", 5, .2)], 4.0)
    dying(k, 2.2)


SPECIES = {"rattlesnake": rattlesnake}
