"""The lord of the forge deep: a wyrm of cooling slag, a lava field that hauls itself along on two spades. Its crust is plates on
hinges over the fire: what glows is only where they stand open."""
from lord_kit import *                                              # noqa: F401,F403
from monsters_lords import end_of, leaves
import copy
import random

SPECIES = {}
_END = {}
# the pieces of it from the tail forward: bone, from z to z, half width, top
SEG = (("tail3", -35.0, -27.5, 6.6, 6.4), ("tail2", -29.0, -21.0, 9.0, 9.4), ("tail1", -22.5, -14.5, 11.4, 12.6), ("tail0", -16.0, -7.5, 13.4, 16.0), ("body", -9.0, .5, 14.6, 19.6), ("hump", -1.0, 8.5, 14.8, 22.4), ("chest", 7.0, 15.5, 12.4, 19.6))
LOW = 3.0                                                            # where the middle of every arch is
TAILS = ("tail0", "tail1", "tail2", "tail3")
SHOULDER, ELBOW, WRIST = np.array([10.5, 11.5, 11.0]), np.array([18.6, 14.6, 8.0]), np.array([20.4, 4.4, 12.6])
AHEAD = np.array([.42, -.16, .88]) / np.linalg.norm([.42, -.16, .88])
HOLD = np.array([0, 9.3, 27.5])                                     # where the last ember lies, in its mouth
CRACKS = 6
SHEDS = {"roof5a": "b", "flank4b": "b", "roof3b": "b", "skirt5a": "b", "flank6a": "b", "breast3b": "b", "roof6b": "c", "flank5b": "c", "roof4a": "c", "skirt4b": "c", "flank3a": "c", "roof2a": "c", "breast2a": "c", "gorget0b": "c", "gorget1a": "b"}      # what falls off it for the second bout, and for the third


def arch(i, deg, f=1.0):
    _, z0, z1, w, top = SEG[i]
    a = math.radians(deg)
    return np.array([w * f * math.sin(a), LOW + (top - LOW) * f * math.cos(a), (z0 + z1) / 2])


def boss_ember_wyrm():
    k = Kit("boss_ember_wyrm", "The ember wyrm: a low hill of cooling slag that hauls itself along on two great spades, with no legs behind them. Its crust is plates that ride and grind on one another; while it is calm they lie shut and it is a black heap with an ash vent on its back, and the angrier it gets the wider they stand open over the fire. It carries one coal in its shovel of a mouth.", .4, 1.2)
    k.u = 1.0
    k.colors.update({"slag": "#3b3633", "slag_deep": "#1d1a19", "rust": "#6a4030", "iron": "#494552", "dust": "#7d766d", "cinder": "#2a2625", "glass": "#26232a", "claw": "#4a4543", "claw_pale": "#85796c",
                     "fire": "#6e1d08", "fire_vein": "#f0701e", "fire_hot": "#ffb04a", "eye": "#f08a2a", "coal": "#f2621a", "coal_dark": "#4d1507", "ash": "#7d7871", "ash_deep": "#64605b", "ash_pale": "#97928a", "maw": "#46130a"})
    k.finish["all"] = {"grain": .13, "streak": 2, "top": .10, "under": .24, "edge": .07}
    for m, kd in (("slag", "stone"), ("cinder", "stone"), ("claw", "stone"), ("glass", "stone"), ("ash", "stone")):
        k.mat(m, kd)
    for m in ("fire", "maw", "eye", "coal"):
        k.mat(m, "ember", grain=.05, top=0, under=0, edge=0)
    _body(k)
    _head(k)
    _arms(k)
    _ash(k)
    _colours(k)
    k.look = {"rim": .30, "glow_energy": 1.25, "hot_peak": .56}
    k.extra.update(grand=True, impact="stone", hot=["blow", "feint", "reel"])
    k.life = {"body": "body", "head": "head", "look": [["neck2", .3, .3, 0], ["head", .4, .35, 0]], "points": {"head": {"bone": "head", "at": [0, 12, 30]}}}
    k.coats = {"crust": {}, "second": {"paint": [{"mode": "cut", "parts": ["scabb*"]}]}, "third": {"paint": [{"mode": "cut", "parts": ["scabb*", "scabc*"]}]}}
    leaves(k, ["coal*"], "coal", list(HOLD))
    _clips(k)
    return k


SPECIES["boss_ember_wyrm"] = boss_ember_wyrm


# ------------------------------------------------------------------ the body

def shed(n):
    return "scab%s_%s" % (SHEDS[n], n) if n in SHEDS else n


def slab(k, name, mat, bone, at, half, rot, rnd, rough=.16, c=.5, sides=8):
    """A broken plate, `half` = across, along, thick; no two edges alike."""
    w, d, h = half
    j = lambda a: 1 + a * (rnd.random() * 2 - 1)                       # noqa: E731
    k.block(name, mat, bone, [r(v) for v in at], (w, d, h), dir=-90, rot=[r(v) for v in rot], c=r(c * min(w, d)) if sides == 8 else 0, lopsided=True)
    k.parts[-1]["rings"] = [{"s": r(-h), "w": r(w * .80 * j(rough)), "h": r(d * .80 * j(rough)), "x": r(w * rough * (rnd.random() - .5)), "v": r(d * rough * (rnd.random() - .5)), "tilt": r(14 * (rnd.random() - .5))},
                            {"s": r(-h * .1), "w": r(w * j(rough * .6)), "h": r(d * j(rough * .6))}, {"s": r(h), "w": r(w * .86 * j(rough)), "h": r(d * .86 * j(rough))}]


def shard(k, name, mat, bone, foot, tip, w, d, rnd, up=(0, 0, 1)):
    """A piece set on edge by the pressure: broad below, a slanting break above."""
    a, b = np.array(foot, float), np.array(tip, float)
    k.tube(name, mat, bone, [list(a) + [w, d], list(a + (b - a) * .55 + [rnd.random() * .6 - .3, 0, 0]) + [w * .92, d * .9], list(b) + [w * (.30 + .3 * rnd.random()), d * .45]], up=list(up), lopsided=True)


def _body(k):
    k.bone("body", [0, 8.0, -4])
    k.bone("hump", [0, 9.0, 3], "body")
    k.bone("chest", [0, 10.0, 9], "hump")
    k.bone("neck1", [0, 10.4, 15], "chest")
    k.bone("neck2", [0, 10.4, 18.4], "neck1")
    k.bone("head", [0, 10.8, 21.6], "neck2")
    k.bone("jaw", [0, 8.6, 22.4], "head")
    par = "body"
    for n, y, z in zip(TAILS, (6.6, 5.4, 4.2, 3.2), (-9.5, -16.0, -22.5, -28.5)):
        k.bone(n, [0, y, z], par)
        par = n
    # the fire: one long loaf, everywhere under the crust
    rows = []
    for b, z0, z1, w, top in SEG:
        for f in (.25, .75):
            y1, y0 = top * .84 - .3, .9
            rows.append((lerp(z0, z1, f), 0, (y0 + y1) / 2, w * .84, (y1 - y0) / 2, {"bone": b}))
    rows[0] = (-34.0, 0, 2.6, 3.4, 1.7, {"bone": "tail3"})
    k.along("core", "fire", "body", rows, c=4.2, top=.80)
    k.along("throat", "fire", "neck1", [(13.0, 0, 10.0, 6.4, 5.4, {"bone": "chest"}), (16.0, 0, 10.2, 5.2, 4.4, {"bone": "neck1"}), (19.4, 0, 10.3, 4.8, 3.9, {"bone": "neck2"}), (23.0, 0, 10.8, 4.6, 3.2, {"bone": "head"})], c=1.8)
    rnd = random.Random(11)
    for n, z, w, h in (("neck1", 16.2, 7.4, 6.3), ("neck2", 19.6, 6.5, 5.4)):      # two rings of slag slide over it, one into the other
        for j in range(9):
            a = math.radians(40 * j + 8 * (rnd.random() - .5))
            slab(k, "collar%s%d" % (n[-1], j), "slag", n, (w * math.sin(a), 10.2 + h * math.cos(a), z + rnd.random() * .5), (w * .40, 1.9, .85), (10 * math.cos(a), 0, -math.degrees(a)), rnd)
    # the crust: to either side of the back a roof plate and a flank plate on one hinge, and under them a skirt on its own
    for i in range(1, 7):
        b, z0, z1, w, top = SEG[i]
        zm, L = (z0 + z1) / 2, (z1 - z0) / 2
        hinge = arch(i, 84)
        k.bone("crust%d_l" % i, [hinge[0], hinge[1], zm], b, True)
        if i < 6:
            q = arch(i, 62)
            k.bone("skirt%d_l" % i, [q[0], q[1], zm], b, True)
        for s, sd in ((1, "l"), (-1, "r")):
            sx = np.array([s, 1, 1])
            hg = "crust%d_%s" % (i, sd)
            tag = "%d%s" % (i, "ab"[s < 0])
            a = 27 + 5 * (rnd.random() - .5)
            t = 1.0 + .7 * rnd.random()
            slab(k, shed("roof" + tag), "slag", hg, arch(i, a) * sx + [0, .1, 0], (w * .33 + .5, L * 1.16, t), (9 + 7 * rnd.random(), s * 14 * (rnd.random() - .5), -s * a * .72), rnd)
            a = 60 + 5 * (rnd.random() - .5)
            slab(k, shed("flank" + tag), "slag", hg, arch(i, a, 1.02) * sx, (w * .28 + .8, L * (1.0 + .25 * rnd.random()), .9 + .6 * rnd.random()), (6 + 8 * rnd.random(), s * 16 * (rnd.random() - .5), -s * a), rnd)
            for j in range(2):                                        # what broke off and froze where it fell
                a = 18 + 58 * rnd.random()
                g = .8 + 1.0 * rnd.random()
                slab(k, "rubble%s%d" % (tag, j), "cinder", hg, arch(i, a, 1.09) * sx + [0, 0, (rnd.random() - .5) * L * 1.5], (g * 1.1, g * .9, g * .8), [70 * (rnd.random() - .5) for _ in range(3)], rnd, .3, sides=4)
            if i < 6:
                hh = min(4.4, (top - LOW) * .30 + 1.0)
                slab(k, shed("skirt" + tag), "slag", "skirt%d_%s" % (i, sd), (s * (w * 1.00 + .2), hh + .5, zm - .4 * rnd.random()), (hh, L * 1.12, .9 + .5 * rnd.random()), (0, s * 10 * (rnd.random() - .5), -s * (84 - 10 * rnd.random())), rnd)
                p = arch(i, 77, 1.03) * sx
                slab(k, "scab%s%s" % ("bc"[(i + (s < 0)) % 2], "f" + tag), "cinder", hg, p + [s * .5, 0, 0], (1.7, L * .8, .8), (0, 0, -s * 74), rnd, .3)
        # over the middle seam: scabs, and slabs that the pressure set on edge. They fall off it as it rages
        ph = "bc"[i % 2]
        slab(k, "scab%sm%d" % (ph, i), "cinder", b, (rnd.random() - .5, top + .2, zm), (2.5, L * 1.0, 1.0), (6, 20 * (rnd.random() - .5), 8 * (rnd.random() - .5)), rnd, .25)
        for j in range(2 if i > 1 else 1):
            x, z = 2.4 * (rnd.random() - .5) * (1 + j), zm + L * (.45 - .9 * j)
            hgt = (1.6 + .16 * top) * (.75 + .6 * rnd.random())
            shard(k, "scab%se%d%d" % (ph, i, j), "slag", b, (x, top - .3, z), (x + 1.2 * (rnd.random() - .5), top + hgt, z - 1.0 - hgt * .5), 1.7 + 1.0 * rnd.random(), .55 + .3 * rnd.random(), rnd)
    # the end of it: a blunt toe of rope lava
    for j, (z, w, h) in enumerate(((-29.0, 6.9, 3.5), (-31.6, 6.0, 2.9), (-34.0, 4.6, 2.2))):
        slab(k, "toe%d" % j, "slag", "tail3", (.4 * (j - 1), h * .82 + .4, z), (w, 2.2, h * .86), (8, 6 * (j - 1), 0), rnd, .12)
        slab(k, "toerope%d" % j, "cinder", "tail3", (.5 - j * .3, h * 1.6 + .5, z - .3), (w * .55, 1.0, .7), (14, -8 * (j - 1), 0), rnd, .2)
    # its belly: broad scales of slag, and before them two that open like doors when it stands up
    for j, (z, b, w) in enumerate(((-13.0, "tail0", 9.0), (-6.4, "body", 10.0), (-1.0, "body", 10.0))):
        slab(k, "belly%d" % j, "slag", b, (0, 1.2, z), (w, 3.0, .8), (0, 0, 0), rnd, .1)
    k.bone("breast_l", [8.0, 2.6, 8], "chest", True)
    for s, sd in ((1, "l"), (-1, "r")):
        for j, (z, w, b) in enumerate(((1.6, 6.4, "hump"), (4.8, 6.3, "hump"), (7.6, 6.2, "breast_" + sd), (10.8, 5.8, "breast_" + sd), (14.0, 5.0, "breast_" + sd))):
            slab(k, shed("breast%d%s" % (j, "ab"[s < 0])), "slag", b, (s * (w * .92), 1.4 + (0, .1, .1, .7, 1.7)[j], z), (w * 1.08, 2.7, .8), (-5 - 4 * j, 6 * (rnd.random() - .5), s * (4 + 3 * j)), rnd, .10)
    slab(k, "bib", "cinder", "chest", (0, 2.7, 6.6), (7.4, 3.4, .8), (4, 0, 0), rnd, .1)
    for s, sd in ((1, "l"), (-1, "r")):                               # and it is shut in front, beside the throat
        for j, (x, y, z, w, l, yaw) in enumerate(((8.6, 6.0, 15.0, 2.8, 3.6, 24), (9.2, 12.0, 15.2, 2.8, 3.4, 30), (6.4, 3.9, 16.0, 3.0, 2.2, 12))):
            slab(k, shed("gorget%d%s" % (j, "ab"[s < 0])), "slag", "chest", (s * x, y, z), (w, l, .8), (-82, s * yaw, s * 6), rnd, .12)
    # the vent: a chimney of spatter on the shoulder of the hump, not in the middle
    P = lambda t: np.array([3.8 + 2.2 * t, 20.4 + 11.0 * t, 1.6 - 3.6 * t])      # noqa: E731
    for j, (t, w) in enumerate(((.0, 4.3), (.30, 3.5), (.58, 2.8))):
        slab(k, "vent%d" % j, "cinder", "hump", P(t), (w, w * .95, 2.2), (-16, 35 * j, -12), rnd, .22)
    k.tube("ventfire", "fire", "hump", [list(P(.60)) + [1.5, 1.5], list(P(.80)) + [1.45, 1.45]], lopsided=True)
    for j in range(5):
        a = math.tau * (j + .3) / 5
        o = P(.72) + np.array([math.sin(a) * 2.2, 0, math.cos(a) * 2.2])
        shard(k, "ventlip%d" % j, "slag", "hump", o - [0, .6, 0], o + [math.sin(a) * .3 + .3, 2.0 + 2.6 * rnd.random(), math.cos(a) * .3 - .7], 1.25, .6, rnd, up=(math.sin(a), 0, math.cos(a)))


def _head(k):
    rnd = random.Random(23)
    # a ploughshare above and a shovel below, and the shovel is the longer
    k.along("visor", "slag", "head", [(20.0, 0, 12.6, 5.4, 3.0), (24.5, 0, 13.4, 7.0, 3.4), (29.0, 0, 12.7, 6.7, 2.7), (33.0, 0, 11.5, 5.2, 1.6), (35.6, 0, 10.7, 3.4, .8)], c=1.5, top=.74)
    k.along("palate", "maw", "head", [(24.5, 0, 9.9, 5.0, .5), (32.5, 0, 9.9, 3.9, .4)])
    k.along("shovel", "slag", "jaw", [(20.6, 0, 8.2, 5.6, 1.5), (26.0, 0, 6.9, 6.8, 1.5), (32.0, 0, 6.5, 7.5, 1.2), (37.0, 0, 7.3, 7.0, .95), (40.0, 0, 8.6, 5.8, .6)], c=.8, bot=.72)
    k.along("gullet", "maw", "jaw", [(24.0, 0, 8.3, 4.4, .35), (28.5, 0, 7.95, 4.6, .35), (32.0, 0, 7.75, 3.4, .3)])
    for i, (x, n, z) in enumerate(((-5.6, 3.6, 37.6), (-3.0, 4.6, 39.2), (-.2, 2.4, 39.8), (2.5, 5.0, 39.3), (5.3, 3.2, 37.8))):      # tines: what is left of the edge
        k.tube("tine%d" % i, "claw", "jaw", [[x, 7.6, z - 1.6, 1.25, .8], [x * 1.05, 8.6, z + n * .4, 1.0, .6], [x * 1.12, 8.8 + n * .42, z + n, .22, .16]], lopsided=True)
    for i, (x, z, n) in enumerate(((4.9, 30.4, 1.7), (3.5, 33.4, 1.3))):
        k.tube("fang%d_l" % i, "claw", "head", [[x, 10.8, z, .7, .6], [x * .98, 10.8 - n, z + .3, .12, .12]])
    for i, (x, z, n) in enumerate(((-4.2, 25.0, 2.6), (-1.6, 28.0, 3.6), (1.2, 25.6, 2.2), (3.4, 29.4, 3.0), (5.2, 25.6, 1.8))):      # what ran out of its mouth hangs there, hard
        k.tube("drip%d" % i, "cinder", "jaw", [[x, 5.9, z, .95, .95], [x + .1, 5.6 - n * .5, z, .55, .55], [x, 5.2 - n, z - .3, .12, .12]], lopsided=True)
    k.bone("lid_l", [4.1, 15.4, 30.2], "head", True)
    slab(k, "crownm", "cinder", "head", (.3, 16.4, 25.4), (3.6, 3.6, 1.2), (-8, 10, 3), rnd, .2)
    k.tube("facefire", "fire", "head", [[1.3, 15.3, 29.0, .7, .35], [-.7, 14.4, 31.2, .85, .35], [.6, 13.2, 33.2, .6, .35], [-.4, 11.9, 35.0, .25, .3]], lopsided=True)      # a crack down its face, under a scab till the second bout
    slab(k, "scabb_face0", "cinder", "head", (.1, 15.0, 30.6), (2.0, 2.3, .55), (24, 14, 0), rnd, .2)
    slab(k, "scabb_face1", "cinder", "head", (.1, 13.2, 33.5), (1.5, 2.2, .5), (30, -10, 0), rnd, .2)
    k.tube("eye_l", "eye", "head", [[3.0, 13.9, 31.0, .45, .36], [4.3, 14.15, 30.5, .72, .55], [5.4, 13.9, 29.7, .45, .34]], up=[.2, .6, .8])
    k.tube("lid_l", "slag", "lid_l", [[2.2, 14.5, 30.4, .8, .6], [4.2, 14.9, 29.9, 1.35, .85], [6.0, 14.5, 28.8, .8, .6]], up=[.2, .6, .8])
    k.tube("brow_l", "slag", "head", [[1.4, 15.9, 30.2, 1.0, .8], [4.2, 15.8, 30.4, 1.6, 1.05], [6.5, 14.9, 28.4, 1.5, 1.2], [7.8, 15.6, 24.6, 1.0, .9]])
    k.tube("cheek_l", "slag", "head", [[5.2, 12.2, 30.6, 1.0, 1.0], [6.9, 11.8, 27.4, 1.3, 1.5], [7.4, 11.6, 23.6, 1.1, 1.4]])
    for i, (x, y, z, dx, dy, w) in enumerate(((-3.4, 15.8, 26.0, -1.4, 4.6, 2.2), (2.9, 15.8, 24.6, 1.2, 6.6, 2.6), (-.6, 16.0, 22.2, -.6, 7.8, 2.4), (5.9, 14.8, 22.4, 3.0, 3.4, 1.7), (-6.0, 14.8, 21.8, -3.6, 4.8, 1.8))):      # and the field has broken over its nape
        shard(k, "nape%d" % i, "slag", "head", (x, y, z), (x + dx, y + dy, z - 3.0 - dy * .55), w, .75, rnd)
    # the last ember, in a shell of slag
    k.bone("coal", list(HOLD), "head")
    x, y, z = HOLD
    k.along("coal", "coal", "coal", [(z - 1.5, 0, y, .8, .7), (z - .6, 0, y, 1.5, 1.4), (z + .6, 0, y, 1.5, 1.4), (z + 1.5, 0, y, .8, .7)], c=.5, loose=[.95, .95])
    slab(k, "coalshell0", "cinder", "coal", (x, y - 1.2, z), (1.7, 1.9, .55), (0, 0, 0), rnd, .2)
    slab(k, "coalshell1", "cinder", "coal", (x - 1.3, y - .1, z - .3), (1.2, 1.6, .5), (0, 10, 78), rnd, .25)
    slab(k, "coalshell2", "cinder", "coal", (x + .4, y - .2, z - 1.4), (1.2, 1.0, .45), (-80, 0, 10), rnd, .25)


def _arms(k):
    k.bone("arm0_l", list(SHOULDER), "chest", True)
    k.bone("arm1_l", list(ELBOW), "arm0_l", True)
    k.bone("arm2_l", list(WRIST), "arm1_l", True)
    S_, E_, W_ = SHOULDER, ELBOW, WRIST
    at = lambda a, b, t: list(a + (b - a) * t)                         # noqa: E731
    k.tube("sinew_l", "fire", None, [at(S_, E_, 0) + [2.0, 2.0], at(S_, E_, .9) + [1.9, 1.9], at(E_, W_, .12) + [1.9, 1.9], at(E_, W_, 1.0) + [1.7, 1.6]], bones=["arm0_l", "arm0_l", "arm1_l", "arm1_l"])
    k.tube("upper_l", "slag", "arm0_l", [at(S_, E_, -.18) + [3.4, 3.6], at(S_, E_, .25) + [4.2, 4.4], at(S_, E_, .72) + [3.3, 3.3]], up=[0, 1, 0])
    k.tube("fore_l", "slag", "arm1_l", [at(E_, W_, .02) + [2.9, 3.0], at(E_, W_, .34) + [4.1, 3.7], at(E_, W_, .80) + [3.3, 3.0]], up=[0, 0, 1])
    k.tube("elbow_l", "slag", "arm0_l", [at(S_, E_, .92) + [2.5, 2.5], list(E_ + [2.0, 1.2, -1.6]) + [2.0, 2.0], list(E_ + [4.0, 2.6, -4.6]) + [.35, .35]])
    d = AHEAD
    side = np.cross([0, 1.0, 0], d)
    side /= np.linalg.norm(side)
    up = np.cross(d, side)
    k.tube("spade_l", "slag", "arm2_l", [list(W_ - d * 1.8 + up * .6) + [2.6, 2.1], list(W_ + d * 1.4) + [4.5, 1.8], list(W_ + d * 5.2 - up * .5) + [5.0, 1.1]], up=[r(v) for v in up])
    k.tube("spadeback_l", "cinder", "arm2_l", [list(W_ + d * .4 + up * 1.5) + [3.2, .8], list(W_ + d * 4.0 + up * .9) + [3.8, .7]], up=[r(v) for v in up])
    for j, (q, n) in enumerate(((-3.7, 4.0), (-1.3, 5.4), (1.2, 5.0), (3.6, 3.6))):
        o = W_ + d * 4.6 - up * .5 + side * q
        e = d + side * q * .035
        k.tube("claw%d_l" % j, "claw", "arm2_l", [list(o) + [1.05, .85], list(o + e * n * .55 + up * .25) + [.9, .7], list(o + e * n - up * .9) + [.2, .14]], up=[r(v) for v in up])
    e = (W_ - E_) / np.linalg.norm(W_ - E_)
    out_ = np.cross([0, 0, 1.0], e)
    out_ /= np.linalg.norm(out_)
    k.tube("armfire_l", "fire", "arm1_l", [at(E_ + out_ * 4.0, W_ + out_ * 3.3, t) + [w_, .3] for t, w_ in ((.12, .4), (.40, 1.0), (.62, .8), (.86, .3))], up=[r(v) for v in out_])
    rnd = random.Random(5)
    for s, sd in ((1, "l"), (-1, "r")):
        for j, t in enumerate((.30, .66)):
            p = np.array(at(E_ + out_ * 4.3, W_ + out_ * 3.7, t)) * [s, 1, 1]
            slab(k, "scab%s_arm%d%s" % ("bc"[s < 0], j, "ab"[s < 0]), "cinder", "arm1_" + sd, p, (2.2, 2.3, .6), (0, 0, -s * math.degrees(math.atan2(out_[0], out_[1]))), rnd, .2)
    for s, sd in ((1, "l"), (-1, "r")):                               # worn on the one side otherwise than on the other
        for j, (b, a, c, t, o) in enumerate((("arm0", S_, E_, .15, (0, 4.0, 0)), ("arm1", E_, W_, .45, (3.4, 1.0, -.6)), ("arm1", E_, W_, .12, (2.2, 2.2, -1.4)))):
            p = np.array(at(a, c, t)) + o
            slab(k, "scab%sa%d%s" % ("bc"[j % 2], j, "ab"[s < 0]), "cinder", "%s_%s" % (b, sd), p * [s, 1, 1], (2.4 * (.8 + .5 * rnd.random()), 2.2, 1.0), (20 * rnd.random(), 40 * rnd.random(), -s * (8, 62, 40)[j]), rnd, .3)


def _ash(k):
    """What closes over it at the end: grey skin that waits inside the fire until then."""
    rnd = random.Random(41)
    for i, (b, z0, z1, w, top) in enumerate(SEG):
        at = arch(i, 45)
        k.bone("ash%d_l" % i, [r(at[0]), r(at[1]), r(at[2])], b, True)
        L = (z1 - z0) / 2
        out = np.array(_out(i))
        a_, b_ = SEG[max(0, i - 1)], SEG[min(6, i + 1)]
        slope = math.degrees(math.atan2(b_[4] - a_[4], (b_[1] + b_[2] - a_[1] - a_[2]) / 2))      # it lies as the back does there
        for s in (1, -1):
            sd = "l" if s > 0 else "r"
            for j, (a, f, wd) in enumerate(((14, 1.10, .27), (38, 1.11, .28), (59, 1.12, .21))):
                p = arch(i, a, f) - out
                slab(k, "ash%d%s%d" % (i, "ab"[s < 0], j), "ash", "ash%d_%s" % (i, sd), p * [s, 1, 1] + [0, 0, .6 * (rnd.random() - .5)], (w * wd, L * (.90 if i else .7), .7), (3 * rnd.random() - slope * math.cos(math.radians(a)), s * 12 * (rnd.random() - .5), -s * a), rnd, .14)
    k.bone("ashhead", [0, 13.0, 27.0], "head")
    slab(k, "ashhead0", "ash", "ashhead", (-.4, 12.9, 26.6), (4.6, 3.9, .6), (4, 8, 0), rnd, .16)
    slab(k, "ashhead1", "ash", "ashhead", (.3, 11.9, 31.0), (3.4, 1.7, .5), (20, -6, 0), rnd, .16)


def _out(i):
    """How far the grey skin of a piece comes out of it, to the side and up."""
    w, top = SEG[i][3:5]
    return (r(w * (.44 if i else .5)), r((top - LOW) * (.44 if i else .7)), 0)


def _colours(k):
    k.tint("rust", .50, mats=["slag"], spots={"scale": 4.5, "min": .56, "seed": 5}, soft=1)
    k.tint("iron", .55, mats=["slag", "cinder"], spots={"scale": 3.2, "min": .60, "seed": 8})
    k.tint("slag_deep", .55, mats=["slag"], spots={"scale": 1.5, "max": .24, "min": -1, "kind": "cells", "seed": 7})
    k.tint("slag_deep", .5, mats=["slag"], n=[0, -1, 0], nmin=.2)
    k.tint("dust", .50, mats=["slag", "cinder"], n=[0, 1, 0], nmin=.55, spots={"scale": 1.7, "min": .46, "seed": 14})
    k.tint("dust", .30, mats=["slag"], n=[0, 1, 0], nmin=.3, spots={"scale": 5.0, "min": .5, "seed": 24})
    k.tint("rust", .6, mats=["cinder"], spots={"scale": .9, "min": .70, "seed": 33})
    k.tint("claw_pale", .6, mats=["claw"], spots={"scale": .8, "min": .56, "seed": 4, "stretch": [1.5, 1.5, .4]})
    k.tint("slag_deep", .6, ["claw*", "tine*"], spots={"scale": 1.1, "max": .3, "min": -1, "seed": 9})
    k.tint("fire_vein", .85, mats=["fire"], spots={"scale": 2.4, "min": .54, "seed": 3})
    k.tint("fire_hot", .7, mats=["fire"], spots={"scale": 1.5, "min": .70, "seed": 13})
    k.tint("cinder", .75, mats=["fire"], spots={"scale": 1.9, "max": .26, "min": -1, "kind": "cells", "seed": 17})
    k.tint("fire_vein", .6, mats=["maw"], spots={"scale": 1.3, "min": .66, "seed": 6})
    k.tint("coal_dark", .8, mats=["coal"], spots={"scale": .7, "max": .42, "min": -1, "seed": 2})
    k.tint("fire_hot", .7, mats=["coal"], spots={"scale": .6, "min": .62, "seed": 12})
    k.tint("ash_deep", .6, mats=["ash"], spots={"scale": 1.8, "min": .56, "seed": 6})
    k.tint("ash_pale", .5, mats=["ash"], n=[0, 1, 0], nmin=.3, spots={"scale": 1.2, "min": .5, "seed": 26})
    k.tint("slag_deep", .6, mats=["ash"], spots={"scale": 1.4, "max": .16, "min": -1, "kind": "cells", "seed": 27})


# ------------------------------------------------------------------ how it moves

def frame_of(d, p):
    d = d / np.linalg.norm(d)
    n = np.cross(d, p)
    n = n / np.linalg.norm(n)
    return np.stack([d, n, np.cross(n, d)], 1)


def moment(base=None, **kw):
    """One moment of it, everything told: the trunk by its joints, the tail by its headings (it lies on the ground by itself), the
    crust by how far each piece stands open, the spades by where they are."""
    m = {"body": [0] * 6, "hump": [0] * 6, "chest": [0] * 6, "neck1": [0] * 6, "neck2": [0] * 6, "head": [0] * 6, "jaw": [0] * 6, "tail": [0] * 4, "cl": [0] * CRACKS, "cr": [0] * CRACKS, "sl": [0] * 5, "sr": [0] * 5, "breast": [0, 0], "lid": [0, 0], "ash": [0] * 8,
         "l": list(WRIST) + [.5, .8, -.4] + list(AHEAD) + [0, 1, 0], "r": list(WRIST) + [.5, .8, -.4] + list(AHEAD) + [0, 1, 0], "round": [0], "coal": [0] * 5} if base is None else {n: list(v) for n, v in base.items()}
    for n, v in kw.items():
        if n == "arms":
            m["l"], m["r"] = list(v), list(v)
        elif n in ("crust", "skirt"):
            v = v if isinstance(v, (list, tuple)) else [v] * len(m[n[0] + "l"])
            m[n[0] + "l"], m[n[0] + "r"] = list(v), list(v)
        else:
            v = v if isinstance(v, (list, tuple)) else [v] * len(m[n])
            m[n] = list(v) + [0] * (len(m[n]) - len(v))
    return m


def arm(wrist, pole=(.5, .8, -.4), ahead=tuple(AHEAD), up=(0, 1, 0)):
    return list(wrist) + list(pole) + list(ahead) + list(up)


class Mover:
    def __init__(self, k):
        self.k = k
        self.g = mk_ground(k)
        self.bones = self.g.mo.bones
        self.names = [b[0] for b in self.bones]
        self.ix = {n: i for i, n in enumerate(self.names)}
        self.par, self.loc = self.g.mo.par, self.g.mo.loc
        of = lambda f: np.isin(self.g.b, [i for i, n in enumerate(self.names) if f(n)])      # noqa: E731
        self.trunk = of(lambda n: n in ("body", "hump", "chest") + TAILS)
        self.rest = of(lambda n: not n.startswith(("arm", "ash", "coal")))
        self.hand = {s: of(lambda n: n == "arm2_" + s) for s in "lr"}
        self.coal = of(lambda n: n == "coal")
        self.bind = {}
        for s, g in (("l", 1), ("r", -1)):
            f = np.array([g, 1, 1])
            S_, E_, W_ = SHOULDER * f, ELBOW * f, WRIST * f
            u = (W_ - S_) / np.linalg.norm(W_ - S_)
            p = (E_ - S_) - u * ((E_ - S_) @ u)
            self.bind[s] = (frame_of(E_ - S_, p), frame_of(W_ - E_, p), frame_of(AHEAD * f, np.array([0, 1.0, 0])))
        self.L = (float(np.linalg.norm(ELBOW - SHOULDER)), float(np.linalg.norm(WRIST - ELBOW)))
        self.missed = 0.0

    def fk(self, pose):
        X = [None] * len(self.names)
        for i, n in enumerate(self.names):
            v = pose.get(n)
            R = pm.euler(np.radians(v[:3])) if v else np.eye(3)
            o = self.loc[i] + (np.array(v[3:6]) if v and len(v) > 3 else 0)
            p = self.par[i]
            X[i] = (X[p][0] @ R, X[p][1] + X[p][0] @ o) if p >= 0 else (R, o)
        return X

    def low(self, X, w):
        b, v = self.g.b[w], self.g.v[w]
        R = np.array([x[0][1] for x in X])
        return float(((R[b] * v).sum(1) * 16 + np.array([x[1][1] for x in X])[b]).min())

    def tail(self, pose, m):
        """Each piece of it lies as high as it always does, whatever the trunk before it is doing."""
        X = self.fk(pose)
        R, o = X[self.ix["body"]]
        f = R @ np.array([0, 0, 1.0])
        h = math.degrees(math.atan2(f[0], f[2]))
        lean = math.degrees(math.asin(max(-1, min(1, R[1, 0]))))
        for i, n in enumerate(TAILS):
            at = o + R @ self.loc[self.ix[n]]
            h += m["tail"][i]
            nxt = TAILS[i + 1] if i < 3 else None
            v = self.loc[self.ix[nxt]] if nxt else np.array([0, -.6, -6.0])
            goal = self.bones[self.ix[nxt]][2][1] if nxt else 2.6
            L = math.hypot(v[1], v[2])
            p = math.degrees(math.asin(max(-.64, min(.64, (goal - at[1]) / L))) - math.atan2(v[1], -v[2]))
            W = pm.euler(np.radians([0, h, 0])) @ pm.euler(np.radians([p, 0, 0])) @ pm.euler(np.radians([0, 0, lean * (.5, .2, 0, 0)[i]]))
            pose[n] = euler_of(R.T @ W)
            R, o = W, at

    def pose(self, m):
        p = {n: [r(v, 2) for v in m[n]] for n in ("body", "hump", "chest", "neck1", "neck2", "head", "jaw")}
        for s, g in (("l", 1), ("r", -1)):
            for i in range(CRACKS):
                p["crust%d_%s" % (i + 1, s)] = [0, 0, r(-g * m["c" + s][i], 2)]
            for i in range(5):
                p["skirt%d_%s" % (i + 1, s)] = [0, 0, r(g * m["s" + s][i], 2)]
            p["breast_" + s] = [0, 0, r(g * m["breast"][s == "r"], 2)]
            q = m["lid"][s == "r"]
            p["lid_" + s] = [0, 0, 0, 0, r(-.75 * q, 2), r(.95 * q, 2)]
            for i in range(7):
                p["ash%d_%s" % (i, s)] = [0, 0, 0] + [r(v * m["ash"][i], 2) for v in np.array(_out(i)) * [g, 1, 1]]
        p["ashhead"] = [0, 0, 0, 0, r(3.9 * m["ash"][7], 2), 0]
        for _ in range(3):
            self.tail(p, m)
            X = self.fk(p)
            y = self.low(X, self.trunk)
            y = min(y - .25, self.low(X, self.rest) + .35)              # it always lies on the ground, and nothing of it in it
            p["body"][4] = r(p["body"][4] - y, 2)
            if abs(y) < .04:
                break
        X = self.fk(p)
        a = math.radians(m["round"][0])
        turn = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
        mid = np.array([m["body"][3], 0, -4 + m["body"][5]])
        for s, g in (("l", 1), ("r", -1)):
            f = np.array([g, 1, 1])
            q = [np.array(m[s][j:j + 3], float) * f for j in (0, 3, 6, 9)]
            if a:
                q[0] = mid + turn @ (q[0] - mid)
                q[1:] = [turn @ v for v in q[1:]]
            for _ in range(4):
                self.arm(p, X, s, *q)
                y = self.low(self.fk(p), self.hand[s])
                if y > -.35:
                    break
                q[0] = q[0] + [0, -y - .2, 0]
        if m["coal"][0] > 0:                                           # out of its mouth and over the floor: to x, z, rolled so far
            w, x, z, roll, hop = m["coal"]
            i = self.ix["coal"]
            Rh, oh = self.fk(p)[self.ix["head"]]
            W = pm.euler(np.radians([roll, -14, 0]))
            lie = float((self.g.v[self.coal] @ W[1]).min()) * 16
            here = oh + Rh @ self.loc[i]
            to = here + (np.array([x, -lie + hop, z]) - here) * w
            p["coal"] = euler_of(Rh.T @ W) + [r(v, 2) for v in Rh.T @ (to - oh) - self.loc[i]]
        return p

    def arm(self, p, X, s, wrist, pole, ahead, up):
        R, o = X[self.ix["chest"]]
        S_ = o + R @ self.loc[self.ix["arm0_" + s]]
        to = wrist - S_
        d = float(np.linalg.norm(to))
        a, b = self.L
        far = min(max(d, abs(a - b) + .6), (a + b) * .997)
        self.missed = max(self.missed, abs(d - far))
        u = to / d
        x = (far * far + a * a - b * b) / (2 * far)
        q = pole - u * (pole @ u)
        q = q / np.linalg.norm(q)
        E_ = S_ + u * x + q * math.sqrt(max(0, a * a - x * x))
        W_ = S_ + u * far
        F = self.bind[s]
        G = (frame_of(E_ - S_, q) @ F[0].T, frame_of(W_ - E_, q) @ F[1].T, frame_of(ahead, up) @ F[2].T)
        for n, a_, b_ in zip(("arm0_", "arm1_", "arm2_"), (R,) + G[:2], G):
            p[n + s] = euler_of(a_.T @ b_)

    def keys(self, moments, sub=3):
        out = []
        rows = []
        for q, n in zip(moments, moments[1:]):
            gap = n[2] if len(n) > 2 else "soft"
            for j in range(sub):
                u = j / sub
                w = {"soft": u * u * (3 - 2 * u), "in": u ** 2.2, "out": 1 - (1 - u) ** 2, "even": u}[gap]
                rows.append((lerp(q[0], n[0], u), {c: [lerp(x, y, w) for x, y in zip(q[1][c], n[1][c])] for c in q[1]}))
        rows.append(moments[-1][:2])
        for t, m in rows:
            out.append({"t": r(t, 4), "pose": self.pose(m)})
        for a, b in zip(out, out[1:]):                                 # an angle written the long way round would spin the joint
            for n, v in b["pose"].items():
                w = a["pose"][n] if n in a["pose"] else [0, 0, 0]
                best = None
                for alt in ([v[0], v[1], v[2]], [180 - v[0], v[1] + 180, v[2] + 180]):
                    alt = [x - 360 * round((x - y) / 360) for x, y in zip(alt, w)]
                    c = sum(abs(x - y) for x, y in zip(alt, w))
                    if best is None or c < best[0] - .1:
                        best = (c, alt)
                v[:3] = [r(x, 2) for x in best[1]]
        used = sorted({n for q in out for n, v in q["pose"].items() if any(abs(x) > .004 for x in v)})
        for q in out:
            q["pose"] = {n: q["pose"].get(n, [0, 0, 0]) for n in used}
            for n in used:
                if any(len(z["pose"].get(n, [])) > 3 for z in out):
                    q["pose"][n] = (q["pose"][n] + [0, 0, 0])[:6]
        return out

    def once(self, name, moments, cycle, sub=3):
        self.k.clips[name] = {"once": True, "even": True, "cycle_s": cycle, "keys": self.keys(moments, sub)}

    def round(self, name, at, n, cycle=None, **kw):
        """A loop: `at(phase)` is the moment."""
        ks = self.keys([(i / n, at(i / n)) for i in range(n + 1)], 1)
        first = {b: list(v) for b, v in ks[0]["pose"].items()}
        for q in ks:
            q["pose"] = {b: [r(x - y, 2) for x, y in zip(v, first[b])] for b, v in q["pose"].items()}
        still = [b for b in first if not any(any(q["pose"][b]) for q in ks)]
        for q in ks:
            for b in still:
                del q["pose"][b]
        self.k.clips[name] = dict({"even": True, "pose": first, "keys": ks}, **(dict(kw, cycle_s=cycle) if cycle else kw))


def _clips(k):
    M = Mover(k)
    turnd = lambda u: math.cos(math.tau * u)                           # noqa: E731
    calm = moment(neck1=[0, 0, 0, 0, 0, -1.0], neck2=[0, 0, 0, 0, 0, -1.2], head=[5, 0, 0, 0, 0, -1.2], jaw=[2], tail=[5, 6, -5, -8])
    calm["r"] = arm((20.0, 4.4, 9.6))

    def stand(u):
        b = turnd(u)
        return moment(calm, hump=[-.9 * b, 0, 0], chest=[-.8 * b, 0, 0], head=[5 + 1.7 * b, 1.0 * turnd(u - .3), 0, 0, 0, -1.2 + .25 * b], jaw=[3 - 1.5 * b], crust=[r(max(0, 2.2 * turnd(u - .13 * i)), 2) for i in range(6)], tail=[5, 6 + .8 * turnd(u - .2), -5, -8])
    M.round("stand", stand, 10, 6.4)
    s0 = stand(0)

    # It has no gait: one spade is driven in, the hill is hauled up to it, and a wave of grinding plates runs back through the crust
    def haul(stride, duty, reach, lift, sway):
        L = stride * 16 * duty

        def at(u):
            m = moment(calm)
            for s, ph in (("l", 0.0), ("r", .5)):
                q = (u - ph) % 1.0
                if q < duty:
                    z, y, dip = reach - L * q / duty, 4.4, 0
                else:
                    w = (q - duty) / (1 - duty)
                    ww = w * w * (3 - 2 * w)
                    z, y, dip = reach - L * (1 - ww), 4.4 + lift * math.sin(math.pi * w), math.sin(math.pi * w)
                m[s] = arm((20.0 + 2.6 * dip, y, z), ahead=(.42 + .2 * dip, -.16 - .5 * dip * (1 if q > .8 else -.3), .88))
            a = turnd(u - .16)                                         # it leans on the spade that pulls
            m["body"] = [0, r(-sway * a, 2), r(-3.5 * a, 2), r(1.4 * a, 2), 0, r(.8 * turnd(2 * (u - .22)), 2)]
            m["hump"] = [r(2.5 * turnd(2 * (u - .3)), 2), r(sway * .5 * a, 2), 0]
            m["chest"] = [r(-3 * turnd(2 * (u - .22)), 2), r(sway * .7 * a, 2), r(-3 * a, 2)]
            m["head"] = [6, r(-sway * .3 * a, 2), 0, 0, 0, -1.2]
            m["tail"] = [r(sway * 1.5 * turnd(u - .30 - .14 * i), 2) for i in range(4)]
            for s, ph in (("cl", 0.0), ("cr", .5)):
                m[s] = [r(max(0, 11 * turnd(u - ph - .12 - .11 * (5 - i))), 2) for i in range(6)]
                m["s" + s[1]] = [r(max(0, 13 * turnd(u - ph - .2 - .11 * (5 - i))), 2) for i in range(5)]
            return m
        return at
    M.round("walk", haul(.62, .64, 17.5, 4.5, 5.0), 14, stride=.62)
    M.round("run", haul(1.0, .56, 19.0, 6.0, 8.0), 14, stride=1.0)

    # PARRY: half of the hill stands up on end, shut and narrow, the spades laid to its sides, the shovel at the top
    shut = arm((13.0, 13.5, 8.5), (.9, .2, -.5), (-.16, .93, .32), (-.1, .3, -.95))
    tower = moment(body=[-19, 0, 0, 0, 0, -3], hump=[-24], chest=[-25], neck1=[-4, 0, 0, 0, 0, 0], neck2=[2, 0, 0, 0, 0, 0], head=[16, 0, 0, 0, 0, 0], jaw=[3], tail=[3, 4, -4, -6], arms=shut)
    tower1 = moment(tower, body=[-20.5, 0, 0, 0, 0, -3.6], head=[13, 0, 0, 0, 0, .2], jaw=[7])
    gather = moment(calm, body=[4, 0, 0, 0, 0, -1.5], hump=[4], chest=[5], head=[10, 0, 0, 0, 0, -2.4])
    M.once("rear", [(0, s0), (.18, gather), (.62, tower), (.84, tower), (1, tower1)], 1.3, 5)
    burst = [15, 18, 22, 26, 26, 20]
    down = moment(calm, body=[2, 0, 0, 0, 0, 6.5], hump=[3], chest=[4], neck1=[0, 0, 0, 0, 0, 2], neck2=[2, 0, 0, 0, 0, 2], head=[-3, 0, 0, 0, 0, 2], jaw=[-3], crust=burst, skirt=[16, 20, 24, 26, 24], arms=arm((19.5, 4.4, 21.0)))
    toppling = moment(tower, body=[-13, 0, 0, 0, 0, 2.0], hump=[-13], chest=[-6], head=[18, 0, 0, 0, 0, 3], jaw=[10], crust=[v * .3 for v in burst], arms=arm((19.0, 17.0, 20.0), (.8, .5, -.4), (.35, .5, .8), (0, .8, -.5)))
    M.once("strike", [(0, tower1), (.27, toppling, "in"), (LAND, down, "in"), (.63, moment(down, chest=[1], head=[-6, 0, 0, 0, 0, 1.4])), (.78, moment(down, crust=[v * .7 for v in burst])), (1, s0)], .75)

    # NO PARRY: flat, the skirts stand off, and the spades are out to either side as far as they go
    span = arm((30.0, 17.0, 9.0), (0, 1, -.3), (.97, .02, .22), (0, 1, 0))
    flat = moment(calm, body=[0, 9, 0], hump=[3], chest=[3, 3, 0], neck1=[0, 0, 0, 0, 0, -1.6], neck2=[0, 0, 0, 0, 0, -1.8], head=[6, 4, 0, 0, 0, -1.8], jaw=[-3], skirt=[18, 24, 28, 28, 22], arms=span, round=9, tail=[-7, -9, -6, -4])
    flat1 = moment(flat, body=[0, 17, 0], round=17, tail=[-12, -11, -7, -4])
    M.once("rear2", [(0, s0), (.20, moment(calm, chest=[-3], arms=arm((23.0, 13.0, 13.0), (.3, .9, -.4), (.7, .1, .7)))), (.62, flat), (.84, flat), (1, flat1)], 1.2)

    def scythe(a, roll, op, z=0.0):
        """It rolls onto its left flank and goes round upon it, the spades out like the arms of a mill."""
        return moment(flat, body=[0, a, roll * .5, 0, 0, z], hump=[1, a * .06, roll * .3], chest=[1, a * .10, roll * .2], head=[4, a * .08, 0, 0, 0, -1.4], tail=[-a * .34, -a * .26, -a * .14, -a * .06], cl=[op * v for v in (.7, .9, 1, 1, 1, .8)], cr=[op * .5] * 6, sl=[op * 1.4] * 5, sr=[18] * 5, round=a * 1.16)
    M.once("strike2", [(0, flat1), (.20, scythe(26, 3, 3)), (LAND, scythe(-54, -15, 26, 1), "in"), (.68, scythe(-74, -12, 24, 1), "out"), (.84, moment(calm, body=[0, -34, 0], tail=[14, 10, 4, 0], crust=8, round=-34)), (1, s0)], 1.25)

    # the false one: up it goes, but its left flank will not stay shut: from shoulder to tail the plates stand on edge over the fire. The
    # side that is open is the side it rolls over, and it is down and wide
    bristle = [30, 44, 58, 74, 92, 98]
    lie = moment(tower, cl=bristle, sl=[30, 44, 60, 78, 84], breast=[46, 0], hump=[-24, 0, -5], chest=[-25, 0, -12], head=[21, 0, -14, 0, 0, 0])
    lie["l"] = arm((20.0, 6.5, 9.5), (.9, .3, -.3), (.35, -.55, .75), (.3, .8, .5))
    over = moment(tower, body=[-13, 10, -17, 2, 0, -1], hump=[-14, 0, -10], chest=[-12, 0, -8], head=[14, 0, 0, 0, 0, 0], cl=[v * .8 for v in bristle], sl=[30, 40, 44, 44, 38], arms=arm((24.0, 15.0, 9.0), (.2, .9, -.3), (.9, .25, .3)))
    M.once("feint", [(0, s0), (.10, moment(gather, cl=[v * .4 for v in bristle])), (.30, lie), (.46, moment(lie, body=[-20, 0, 0, 0, 0, -3.2])), (.62, over), (.78, flat, "in"), (.90, flat), (1, flat1)], 1.9, 5)
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike2"}

    # the plain blow: the head goes back into the hill like a ram into its housing, and comes out again on a neck of fire
    back = moment(calm, body=[1, 0, 0, 0, 0, -4.5], hump=[5], chest=[5], neck1=[0, 0, 0, 0, 0, -2.6], neck2=[0, 0, 0, 0, 0, -2.8], head=[9, 0, 0, 0, 0, -2.6], jaw=[-3], arms=arm((18.6, 4.4, 11.0)))
    ram = moment(calm, body=[-1, 0, 0, 0, 0, 1.4], hump=[-1], chest=[1], neck1=[0, 0, 0, 0, 0, 3.4], neck2=[1, 0, 0, 0, 0, 3.6], head=[-2, 0, 0, 0, 0, 3.4], jaw=[9], crust=[4, 7, 10, 14, 18, 20], arms=arm((18.8, 4.4, 9.0)))
    hit = .5 + LAND / 2
    M.once("blow", [(0, s0), (.36, back), (.5, moment(back, body=[2, 0, 0, 0, 0, -5.2])), (hit - .1, moment(ram, neck2=[0], head=[2, 0, 0, 0, 0, -1], neck1=[0, 0, 0, 0, 0, 1], jaw=[16]), "in"), (hit, ram, "even"), (.88, moment(ram, jaw=[2])), (1, s0)], 1.25)
    M.once("hurt", [(0, s0), (.32, moment(calm, body=[-3, -4, 4, 0, 0, -2], chest=[-5, -8, 3], head=[-6, -12, 8, 0, 0, -2], jaw=[18], crust=[3, 5, 7, 9, 10, 8])), (1, s0)], .45)

    # staggered: the one spade slips from under it, it slumps over it with its crust hanging open, and cannot shut its mouth
    jolt = moment(calm, body=[-7, 4, 5, 0, 0, -3], hump=[-9], chest=[-9, 6, 4], head=[-14, 8, 10, 0, 0, 1], jaw=[34], crust=[8, 12, 16, 18, 18, 14], l=arm((21.0, 14.0, 12.0), (.4, .8, -.4), (.7, .5, .5)), r=arm((21.0, 9.0, 6.0), (.4, .8, -.4), (.8, .2, .4)))
    slump = moment(calm, body=[2, -8, 9, -1.5, 0, 1], hump=[4, -5, 6], chest=[7, -8, 5], neck1=[3, -6, 0, 0, 0, 2], neck2=[0, -6, 0, 0, 0, 2], head=[-6, -8, 13, 0, 0, 1], jaw=[13], cl=[10, 14, 18, 22, 24, 20], cr=[14, 24, 34, 40, 40, 30], sr=[20, 28, 34, 34, 28], sl=[8] * 5, tail=[12, 12, 6, -4], l=arm((24.0, 4.4, 17.0), (.4, .9, -.2), (.8, -.1, .55)), r=arm((22.0, 4.4, 1.0), (.5, .7, -.5), (.75, -.1, -.6)))
    M.once("reel", [(0, s0), (.12, jolt), (.32, slump, "in"), (.52, moment(slump, chest=[4, -5, 3], head=[-10, 2, -4, 0, 0, 1], jaw=[24])), (.74, slump), (1, s0)], 2.1)

    # at rest: a heap of cinder, the spades folded before its face, the tail drawn round; one seam is warm
    door = arm((11.0, 13.6, 27.6), (.9, .3, -.2), (-.93, .16, .33), (.25, .5, .83))
    heap = moment(body=[0, 0, 0], hump=[4], chest=[7], neck1=[2, 0, 0, 0, 0, -2.6], neck2=[2, 0, 0, 0, 0, -2.8], head=[3, 0, 0, 0, 0, -2.6], jaw=[-3], tail=[26, 30, 30, 26], cr=[0, 0, 0, 15, 0, 0], arms=door, lid=1)
    M.round("rest", lambda u: moment(heap, cr=[0, 0, 0, 14 + 4 * turnd(u), 0, 0], hump=[4 - .5 * turnd(u)]), 8, 8.0)
    h0 = moment(heap, cr=[0, 0, 0, 18, 0, 0], hump=[3.5])

    # seen: from the tail forward one seam after another opens; the spades go apart like doors, and it gets up out of its own cinders
    wave = lambda u: [r(26 * max(0, 1 - abs(u - i) / 1.7), 1) for i in range(6)]      # noqa: E731
    roar = moment(body=[-13, 0, 0, 0, 0, -1], hump=[-15], chest=[-13], neck1=[-2, 0, 0, 0, 0, 2.5], neck2=[0, 0, 0, 0, 0, 3], head=[17, 0, 0, 0, 0, 3], jaw=[34], tail=[5, 6, -5, -8], crust=[18, 24, 30, 34, 36, 32], skirt=[14, 20, 26, 28, 24], breast=[16, 16], arms=arm((21.0, 10.0, 18.0), (.8, .5, -.4), (.5, .35, .8), (0, .8, -.5)))
    M.once("signature", [(0, h0), (.12, moment(heap, crust=wave(0))), (.22, moment(heap, crust=wave(1.6))), (.32, moment(heap, crust=wave(3.2))), (.42, moment(heap, crust=wave(5), lid=0)), (.54, moment(calm, chest=[4], tail=[16, 18, 12, 8], crust=9, arms=arm((22.0, 6.5, 19.0), ahead=(.6, .1, .8)))), (.70, roar), (.84, moment(roar, head=[13, 5, 4, 0, 0, 3.4], jaw=[38])), (1, s0)], 4.0, 4)
    M.once("notice", [(0, s0), (.35, moment(calm, chest=[-7], neck1=[-3, 0, 0, 0, 0, .5], head=[6, 0, 0, 0, 0, .5], crust=[2, 3, 4, 6, 8, 8])), (.62, moment(calm, chest=[-7], neck1=[-3, 0, 0, 0, 0, .5], head=[6, 7, 4, 0, 0, .5], jaw=[13], crust=[4, 6, 8, 10, 10, 8])), (1, s0)], 1.5)
    k.clips["dead"] = {"once": True, "cycle_s": 1.4, "keys": [{"t": 0, "pose": copy.deepcopy(k.clips["stand"]["pose"])}, {"t": 1, "pose": copy.deepcopy(k.clips["stand"]["pose"])}]}
    _dying(M, s0)


def _laid(m, turns, sinks, rolls, out):
    """The neck and the head long on the ground, whatever the trunk behind them does: each piece's heading, how far it goes down and
    how it is rolled over, all in the hall's own frame; `out`: how far each has come out of the one before."""
    at = np.eye(3)
    for b in ("body", "hump", "chest"):
        at = at @ pm.euler(np.radians(m[b][:3]))
    for b, h, p, z, o in zip(("neck1", "neck2", "head"), turns, sinks, rolls, out):
        W = pm.euler(np.radians([0, h, 0])) @ pm.euler(np.radians([p, 0, 0])) @ pm.euler(np.radians([0, 0, z]))
        m[b] = [r(v, 2) for v in euler_of(at.T @ W)] + [0, 0, o]
        at = W
    return m


SLEW = 36       # so far the hill slews round as it goes over: seen from behind, too, the neck lies out beside it


SETTLED = .24   # and so far the plates of its back still stand open once it lies: they are thrown up by the blow and drop with it


def _dying(M, s0):
    """Once more it gets up with all its seams open; the left spade slips from under it, and the hill goes over upon that flank, the other
    spade standing up over it and falling last. Then the crust closes over it: from the tail on every piece draws shut and goes grey, and
    drives the fire before it. The last of it rolls out of its mouth. Then the eyes."""
    fall, whole = 2.7, 7.6
    f = fall / whole
    wide = [24, 30, 36, 42, 42, 36]
    up = moment(body=[-11, 0, 3, 0, 0, -2], hump=[-14], chest=[-13, 6, 0], neck1=[-2, 0, 0, 0, 0, 2], neck2=[0, 0, 0, 0, 0, 2], head=[6, 8, 8, 0, 0, 2], jaw=[34], tail=[6, 8, -4, -8], crust=wide, skirt=[20, 26, 30, 30, 26], arms=arm((21.0, 11.0, 13.0), (.6, .7, -.4), (.6, .4, .6)))
    gives = moment(up, body=[-9, -4, -10, 1, 0, -1], hump=[-11, 0, -5], chest=[-10, 0, -7], head=[4, 14, 14, 0, 0, 2], jaw=[40], l=arm((25.0, 5.0, 15.0), (.9, .3, -.2), (.95, -.1, .3)), r=arm((18.0, 22.0, 12.0), (.7, .5, -.5), (.5, .8, .3)))
    limp = arm((12.5, 5.0, 24.0), (.8, .5, .2), (.72, -.52, .45), (.3, .5, .8))
    lain = moment(round=[SLEW], body=[0, 10 + SLEW, -52, 2, 0, 2], hump=[3, 2, -9], chest=[5, 9, -6], jaw=[24], tail=[-11, -13, -7, 6], cl=[0] * 6, cr=[v * SETTLED for v in wide], sl=[0] * 5, sr=[r(v * SETTLED, 2) for v in (32, 42, 46, 46, 40)],
                  l=arm((26.0, 4.0, 2.0), (.8, .5, .1), (.8, -.10, -.6)), r=limp)
    _laid(lain, (56 + SLEW, 86 + SLEW, 94 + SLEW), (17, 13, 2), (-60, -58, -56), (6.0, 6.8, 4.5))
    high = arm((11.0, 36.0, 15.0), (.9, .2, -.4), (.1, .9, .4), (0, -.4, .9))
    struck = moment(lain, body=[0, 10 + SLEW, -57, 2, 0, 2], jaw=[36], cr=[v * .8 for v in wide], sr=[26, 34, 38, 38, 32], r=high)
    back = moment(lain, body=[0, 10 + SLEW, -48, 2, 0, 2], hump=[0, 0, -8], jaw=[30], cr=[v * .55 for v in wide], sr=[17, 23, 25, 25, 21], r=arm((13.0, 33.0, 19.0), (.9, .3, -.2), (.2, .8, .5), (0, -.4, .9)))
    rows = [(0, s0), (.50 / whole, up), (.86 / whole, gives), (1.50 / whole, struck, "in"), (1.72 / whole, back, "out"), (1.95 / whole, moment(lain, r=arm((15.0, 26.0, 23.0), (.9, .4, 0), (.4, .4, .8), (0, -.2, .9)))), (2.30 / whole, moment(lain, jaw=[20]), "in"), (f, lain)]
    tr = lambda u, a, b: (lambda w: w * w * (3 - 2 * w))(max(0.0, min(1.0, (u - a) / (b - a))))      # noqa: E731
    for n in range(1, 25):
        u = n / 24
        shut = [tr(u, .06 + .085 * i, .20 + .085 * i) for i in range(8)]      # each piece from the tail to the brow
        c = [r(SETTLED * wide[i] * (1 - shut[i + 1]) + 9 * math.sin(math.pi * shut[i + 1]) * (1 - shut[i + 1]), 2) for i in range(6)]
        s = [r(lain["sr"][i] * (1 - shut[i + 1]), 2) for i in range(5)]
        m = moment(lain, cr=c, sr=s, ash=shut, lid=[tr(u, .86, .93), tr(u, .90, 1.0)])
        m["jaw"] = [r(17 + 13 * tr(u, .56, .68) - 9 * tr(u, .84, .98), 2), 0, 0, 0, 0, 0]
        m["hump"][0] = 3 - 1.5 * math.sin(math.pi * tr(u, .3, .8))
        # the neck stays out, long on the ground (one is to see which end the head was); its gaps draw half shut as the fire goes by
        m["neck1"][5], m["neck2"][5], m["head"][5] = r(6.0 - 2.6 * shut[5], 2), r(6.8 - 3.0 * shut[6], 2), r(4.5 - 1.8 * shut[7], 2)
        w = tr(u, .62, .72)
        go = 1 - (1 - max(0.0, min(1.0, (u - .70) / .24))) ** 2
        m["coal"] = [w, r(53.0 + 7.0 * go, 2), r(-13.0 - 6.0 * go, 2), r(330 * go, 2), 0]
        rows.append((f + (1 - f) * u, m))
    keys = M.keys(rows[:8], 4)[:-1] + M.keys(rows[7:], 1)
    for a, b in zip(keys, keys[1:]):
        for n, v in b["pose"].items():
            w = a["pose"].get(n, [0, 0, 0])
            v[:3] = [r(x - 360 * round((x - y) / 360), 2) for x, y in zip(v, w)]
    used = sorted({n for q in keys for n in q["pose"]})
    for q in keys:
        for n in used:
            q["pose"][n] = (q["pose"].get(n, []) + [0] * 6)[:6]
    _END["dead"] = {"keys": keys, "cycle_s": whole, "falls": [[r(1.50 / whole, 3), 1.0, .4], [r(1.80 / whole, 3), .4, -1.0], [r(2.30 / whole, 3), .55, 2.0]]}


@end_of("boss_ember_wyrm")
def _the_crust_closes(spec, clip, A):
    """What falls.py wrote for a long body is taken out for its own: it has two spades and no neck to let down."""
    own = copy.deepcopy(_END["dead"])
    clip["keys"][:] = own["keys"]
    clip.pop("pose", None)
    clip["cycle_s"], clip["even"] = own["cycle_s"], True
    spec["falls"] = own["falls"]
    A.done = []
