"""The lord of the stone garden: an old basilisk on eight legs, a ruined crown of horn on its brow, and two lids to each eye."""
from lord_kit import *                                              # noqa: F401,F403
from monsters_lords import end_of, leaves
import copy                                                         # noqa: F401
import random

SPECIES = {}
BIG = 1.2                                                            # the head, by so much larger than it is drawn below, from the nape
NAPE = np.array([0, 15.0, 24.5])
LEGS = (("fore", 11.5, 58), ("mida", 3.5, 80), ("midb", -5.0, 100), ("hind", -13.5, 124))      # the pairs: where the hip is, which way it points
EYE = np.array([4.3, 18.0, 30.7])                                   # the left eye's middle, how large it is, and which way it looks
BALL = 1.6
OUT = np.array([math.sin(math.radians(25)), .06, math.cos(math.radians(25))])
OUT = OUT / np.linalg.norm(OUT)
SIDE = np.cross([0, 1.0, 0], OUT)
SIDE = SIDE / np.linalg.norm(SIDE)
OVER = np.cross(OUT, SIDE)
TAIL = 7


def boss_basilisk():
    k = Kit("boss_basilisk", "The old basilisk: eight legs under one long low back, so old that lichen and broken stone have grown into it, and pieces of the men it looked at. What stands on its brow was a cock's crown once, of horn. It is in no hurry. Each eye has two lids, a grey one of hide and a pale one beneath, and it opens them one after the other, and then only to look at you: at all other times its eyes are blank and white.", .4, 1.2)
    k.u = 1.0
    k.colors.update({"hide": "#6e6a5f", "deep": "#3f3b34", "ochre": "#82683f", "light": "#8e8776", "belly": "#a89a7e", "belly_deep": "#7a6c55", "horn": "#a59677", "horn_deep": "#4d4336", "horn_light": "#b9ab8c",
                     "rock": "#64666a", "rock_deep": "#3b3d40", "rock_light": "#898b8c", "lichen": "#8d9160", "rust": "#a5713a", "man": "#a3a5a3", "man_deep": "#65686a", "mandeep": "#45474a", "claw": "#3a332b", "maw": "#7c2f29", "tooth": "#c9bd9c",
                     "lid": "#6b665e", "film": "#cfc9b6", "eye": "#d0a438", "eye_deep": "#8a5a1e", "pupil": "#1c140a", "socket": "#1d1815", "stoneeye": "#8d8c86", "wattle": "#7a5a48", "wattle_deep": "#51392f"})
    k.finish["all"] = {"grain": .11, "streak": 2, "top": .08, "under": .22, "edge": .05}
    for m, kd in (("hide", "scale"), ("belly", "scale"), ("horn", "matte"), ("rock", "stone"), ("man", "stone"), ("mandeep", "stone"), ("claw", "matte"), ("maw", "matte"), ("tooth", "matte"), ("lid", "leather"), ("film", "membrane"), ("socket", "matte"), ("stoneeye", "stone"), ("wattle", "leather")):
        k.mat(m, kd)
    k.mat("eye", "glow", grain=0, top=0, under=0, edge=0)
    k.mat("pupil", "matte", grain=0, top=0, under=0, edge=0)
    _trunk(k)
    _legs(k)
    n, m = len(k.parts), len(k.bones)
    _head(k)
    _larger(k.parts[n:], k.bones[m:])
    _garden(k)
    _colours(k)
    k.coats = {"old": {}}
    k.look = {"rim": .35, "eye_shine": .8, "glow_energy": .6}
    k.life = {"body": "body", "head": "head", "look": [["neck2", .3, .3, 0], ["head", .4, .35, 0]], "tail": ["tail%d" % i for i in range(1, 5)], "points": {"head": {"bone": "head", "at": [0, 17, 30]}}}
    k.extra.update(grand=True, hot=["gaze"])
    leaves(k, ["stone_eye"], "petri_l", list(NAPE + (EYE + OUT * .6 - NAPE) * BIG))
    _clips(k)
    return k


SPECIES["boss_basilisk"] = boss_basilisk


# ------------------------------------------------------------------ the body

def _trunk(k):
    k.bone("body", [0, 11.4, 0])
    k.bone("chest", [0, 11.6, 6], "body")
    k.bone("hind", [0, 11.2, -8], "body")
    k.bone("neck1", [0, 12.0, 17], "chest")
    k.bone("neck2", [0, 13.4, 21.5], "neck1")
    k.bone("head", [0, 15.4, 25.5], "neck2")
    k.bone("jaw", [0, 14.6, 26.0], "head")
    k.along("torso", "hide", "body", [(-21, 0, 9.6, 4.9, 4.3, {"bone": "hind"}), (-16, 0, 10.4, 6.9, 5.3, {"bone": "hind"}), (-10, 0, 10.9, 9.2, 5.9, {"bone": "hind"}), (-4, 0, 11.1, 10.4, 6.2, {"bone": "body"}), (2.5, 0, 11.2, 10.6, 6.2, {"bone": "body"}),
                                      (8.5, 0, 11.4, 9.9, 6.2, {"bone": "chest"}), (13.5, 0, 11.6, 8.4, 5.8, {"bone": "chest"}), (17.5, 0, 11.9, 6.3, 5.0, {"bone": "chest"})], c=2.6, top=.72, bot=.82, smooth=2)
    k.along("neck", "hide", "neck1", [(15.5, 0, 11.9, 7.0, 5.0, {"bone": "chest"}), (18.8, 0, 12.6, 6.2, 4.9, {"bone": "neck1"}), (22.5, 0, 13.9, 5.5, 4.5, {"bone": "neck2"}), (26.0, 0, 15.6, 4.8, 4.0, {"bone": "head"})], c=1.9, top=.8, smooth=2)
    rows, y, z, w = [(-18.5, 0, 9.9, 5.2, 4.5, {"bone": "hind"})], 9.4, -21.0, 4.6
    par = "hind"
    k.tail = []
    for i in range(TAIL):
        n = "tail%d" % i
        k.bone(n, [0, y, z], par)
        k.tail.append(n)
        par = n
        L = 6.0
        w1 = lerp(4.6, 2.2, (i + 1) / TAIL)
        y1 = lerp(9.4, 3.1, ((i + 1) / TAIL) ** .7)
        rows += [(z - L * .3, 0, lerp(y, y1, .3), lerp(w, w1, .3), lerp(w, w1, .3) * .92, {"bone": n}), (z - L * .8, 0, lerp(y, y1, .8), lerp(w, w1, .8), lerp(w, w1, .8) * .92, {"bone": n})]
        y, z, w = y1, z - L, w1
    k.along("tail", "hide", "tail0", rows, c=1.0, top=.75, smooth=2)
    k.geo = dict(tz=z, ty=y)
    # plates along the back, keeled, no two worn alike; where they are gone there is stone
    rnd = random.Random(7)
    line = [(16.5, 16.0, "chest"), (13.0, 17.1, "chest"), (9.4, 17.3, "chest"), (-7.2, 16.9, "hind"), (-11.0, 16.3, "hind"), (-15.0, 15.4, "hind"), (-18.8, 14.0, "hind")]
    for i, (pz, py, b) in enumerate(line):
        h = 1.5 + 1.2 * rnd.random()
        k.tube("keel%d" % i, "horn", b, [[0, py - .8, pz + .6, 1.5, 1.9], [0, py + h * .5, pz - .3, .9, 1.3], [0, py + h, pz - 1.3, .25, .5]], up=[0, 0, 1])
        for j, (fx, dy) in enumerate(((.42, -.25), (.80, -1.9))):
            wd = {"chest": 9.2, "hind": 8.6 - (abs(pz) - 7) * .24}[b]
            h = .9 + 1.0 * rnd.random()
            x = wd * fx
            k.tube("scute%d%s_l" % (i, "ab"[j]), "horn" if (i + j) % 3 else "hide", b, [[x, py + dy - .7, pz + .3, 1.1, 1.5], [x + .35 * h * (j + .4), py + dy + h * .5, pz - .3, .75, 1.0], [x + .7 * h * (j + .4), py + dy + h, pz - 1.3, .2, .3]], up=[0, 0, 1])
    for i in range(TAIL - 1):
        t = (i + .5) / TAIL
        pz, w1 = -21 - 6 * (i + .5), lerp(4.6, 2.2, t)
        py = lerp(9.4, 3.1, t ** .7) + w1 * .85
        for s in ("m", "l"):
            h = (1.9 if s == "m" else 1.4) * (.7 + .6 * rnd.random())
            x = 0 if s == "m" else w1 * .85
            dy = 0 if s == "m" else -w1 * .5
            k.tube("tkeel%d" % i if s == "m" else "tscute%d_l" % i, "horn", "tail%d" % i, [[x, py + dy - .5, pz + .5, .9 if s == "m" else .7, 1.3], [x * 1.12, py + dy + h * .5, pz - .3, .5, .9], [x * 1.3, py + dy + h, pz - 1.4, .12, .2]], up=[0, 0, 1])
    # the end of the tail: a fist of horn and broken stone
    b, y, z = "tail%d" % (TAIL - 1), k.geo["ty"], k.geo["tz"]
    k.along("club", "rock", b, [(z - 5.4, 0, y + .5, 1.5, 1.3), (z - 3.6, 0, y + .5, 3.0, 2.5), (z - .6, 0, y + .4, 3.5, 2.8), (z + 2.0, 0, y + .2, 2.4, 2.1)], c=1.0)
    for i, (a, h) in enumerate(((0, 3.4), (52, 3.8), (104, 3.0))):
        a = math.radians(a)
        nm = "spur%d" % i if i == 0 else "spur%d_l" % i
        k.tube(nm, "horn", b, [[math.sin(a) * 2.4, y + .4 + math.cos(a) * 1.8, z - 1.2, 1.1, 1.1], [math.sin(a) * (2.6 + h * .6), y + .4 + math.cos(a) * (2.0 + h * .6), z - 2.0, .7, .7], [math.sin(a) * (2.6 + h), y + .4 + math.cos(a) * (2.0 + h), z - 3.2, .08, .08]], up=[0, 0, 1])


def _legs(k):
    for i, (n, z, h) in enumerate(LEGS):
        a = math.radians(h)
        dx, dz = math.sin(a), math.cos(a)
        s = (1.0, .92, .94, 1.08)[i]
        hip = (7.4 if i in (1, 2) else 6.4, 10.4, z)
        at = lambda d, y: [hip[0] + dx * d * s, y, hip[2] + dz * d * s]      # noqa: E731
        elbow, wrist, sole = at(9.0, 10.8), at(12.4, 2.6), at(12.9, 0)
        k.leg(n + "_l", {"fore": "chest", "mida": "body", "midb": "body", "hind": "hind"}[n], [list(hip), elbow, wrist, sole], [40, -92], .05, axis=[r(-dz), 0, r(dx)])
        mid = lambda p, q, t: [lerp(p[c], q[c], t) for c in range(3)]       # noqa: E731
        L = n + "_l"
        k.tube(L, "hide", None, [mid(hip, elbow, -.08) + [3.0 * s, 3.3 * s], mid(hip, elbow, .45) + [3.2 * s, 3.2 * s], mid(hip, elbow, .92) + [2.5 * s, 2.4 * s], mid(elbow, wrist, .28) + [2.7 * s, 2.4 * s], mid(elbow, wrist, .62) + [2.2 * s, 2.0 * s], mid(elbow, wrist, 1.0) + [1.65 * s, 1.55 * s]],
               bones=[L + "0", L + "0", L + "0", L + "1", L + "1", L + "1"], up=[0, 1, 0], smooth=2)
        e = elbow
        k.tube(n + "spur_l", "horn", L + "0", [[e[0] - dx * .3, e[1] + .6, e[2] - dz * .3, 1.3, 1.3], [e[0] + dx * 1.4, e[1] + 2.0, e[2] + dz * 1.0 - .6, .8, .8], [e[0] + dx * 2.2, e[1] + 3.3 - .5 * (i % 2), e[2] + dz * 1.6 - 1.8, .12, .12]])
        w = wrist
        k.tube(n + "wrist_l", "hide", L + "2", [[w[0] - dx * .25, 3.9, w[2] - dz * .25, 1.5 * s, 1.4 * s], [w[0], 2.4, w[2], 1.75 * s, 1.65 * s], [w[0] + dx * .2, .9, w[2] + dz * .2, 1.7 * s, 1.6 * s]], up=[dx, 0, dz])
        k.tube(n + "paw_l", "hide", L + "2", [[w[0] - dx * 1.4, 1.5, w[2] - dz * 1.4, 1.7, 1.4], [w[0] + dx * .6, 1.4, w[2] + dz * .6, 2.4, 1.35], [w[0] + dx * 2.2, .9, w[2] + dz * 2.2, 2.2, .8]])
        for j, da in enumerate((-46, -14, 18, 52)):
            b = math.radians(h + da * .9 - (14 if n != "hind" else 24))
            tx, tz = math.sin(b), math.cos(b)
            o = (w[0] + dx * 1.2, w[2] + dz * 1.2)
            g = (3.6, 4.4, 4.2, 3.2)[j] * (.9 if i in (1, 2) else 1.0)
            k.tube("%stoe%d_l" % (n, j), "hide", L + "2", [[o[0] + tx * .4, .95, o[1] + tz * .4, 1.0, .9], [o[0] + tx * g * .6, .95, o[1] + tz * g * .6, .8, .85], [o[0] + tx * g, .55, o[1] + tz * g, .5, .5]])
            k.tube("%sclaw%d_l" % (n, j), "claw", L + "2", [[o[0] + tx * (g - .3), .7, o[1] + tz * (g - .3), .42, .48], [o[0] + tx * (g + 1.0), .72, o[1] + tz * (g + 1.0), .3, .34], [o[0] + tx * (g + 2.1), .1, o[1] + tz * (g + 2.1), .05, .05]])


def _arc(plane_a, plane_b, R, spread, w, thick, n=5):
    """A strip bent round the eye: from one side of `plane_a` to the other, in the plane it makes with `plane_b`."""
    out = []
    for i in range(n):
        q = -1 + 2 * i / (n - 1)
        a = math.radians(spread * q)
        p = EYE + (plane_a * math.cos(a) + plane_b * math.sin(a)) * R
        out.append(list(p) + [w * (1 - .20 * abs(q) ** 3), thick])
    return out


def _head(k):
    k.along("skull", "hide", "head", [(23.2, 0, 16.2, 4.3, 3.7), (26.2, 0, 17.0, 6.1, 3.9, {"top": .84}), (29.6, 0, 17.0, 6.1, 3.7, {"top": .90}), (30.6, 0, 16.8, 5.2, 3.4, {"top": .72}), (32.4, 0, 16.6, 4.0, 2.8), (35.0, 0, 16.1, 3.0, 2.2), (38.0, 0, 15.6, 2.3, 1.7)], c=1.3, top=.74, smooth=2)
    k.along("beak", "horn", "head", [(35.6, 0, 16.5, 2.9, 2.2), (38.2, 0, 16.0, 2.4, 2.0), (40.2, 0, 15.0, 1.5, 1.6), (41.2, 0, 13.7, .8, 1.3), (41.3, 0, 12.3, .3, .5)], c=.7, top=.5)
    k.tube("nostril_l", "socket", "head", [[1.42, 16.95, 37.4, .34, .16], [1.72, 16.35, 38.6, .26, .14]], up=[.8, .6, 0])
    k.along("lip_l", "hide", "head", [(27.0, 4.9, 14.0, .9, 1.0), (31.0, 3.9, 13.9, .9, .9), (35.0, 2.6, 13.9, .7, .8), (37.6, 1.8, 13.9, .5, .7)], c=.3)
    k.along("chin", "belly", "jaw", [(25.6, 0, 12.9, 4.3, 1.5), (30.0, 0, 12.5, 3.9, 1.4), (34.5, 0, 12.5, 2.6, 1.15), (38.4, 0, 12.7, 1.5, .8)], c=.6, bot=.7)
    k.along("palate", "maw", "head", [(27.5, 0, 13.6, 3.8, .5), (36.5, 0, 13.7, 1.9, .5)])
    k.bone("tongue", [0, 13.9, 28.0], "jaw")                            # it hangs out of him when he is dead
    k.along("tongue", "maw", "tongue", [(28.0, 0, 13.9, 1.5, .4), (33.5, 0, 13.9, 1.2, .4), (36.4, 0, 14.1, .6, .25)])
    for i, (x, z, n) in enumerate(((1.9, 37.0, 1.9), (2.7, 34.4, 1.4), (3.4, 31.9, 1.7), (3.9, 29.4, 1.1))):
        k.tube("tooth%d_l" % i, "tooth", "head", [[x, 13.7, z, .38, .38], [x * 1.02, 13.7 - n * .6, z + .1, .28, .28], [x, 13.7 - n, z - .2, .05, .05]])
    for i, (x, z, n) in enumerate(((1.35, 37.4, 1.6), (2.3, 34.0, 1.2), (3.0, 31.0, 1.3))):
        k.tube("ltooth%d_l" % i, "tooth", "jaw", [[x, 13.2, z, .36, .36], [x * 1.05, 13.2 + n * .6, z + .1, .26, .26], [x * 1.05, 13.2 + n, z, .05, .05]])
    # the eye: a hollow, the ball, the pale lid that comes from the nose, the grey one from above
    yaw = math.degrees(math.atan2(OUT[0], OUT[2]))
    pit = -math.degrees(math.asin(OUT[1]))
    disc = lambda n, m, b, rows, **kw: k.part(dict(k._p(n, m, b, dict(kw)), at=[r(v) for v in EYE], rot=[r(pit), r(yaw), 0], c=.6, rings=[{"s": s, "w": w, "h": h} for s, w, h in rows]))      # noqa: E731
    k.bone("ball_l", list(EYE), "head", True)
    k.bone("petri_l", list(EYE), "head", True)
    k.bone("lid_l", list(EYE), "head", True)
    k.bone("film_l", list(EYE), "head", True)
    disc("socket_l", "socket", "head", [(-2.4, 2.1, 1.8), (-.7, 2.1, 1.8)])
    B = BALL
    disc("eye_l", "eye", "ball_l", [(-.8, B * .85, B * .85), (0, B, B), (B * .62, B * .80, B * .80), (B * .96, B * .42, B * .42)])
    disc("pupil_l", "pupil", "ball_l", [(B * .60, .28, B * .82), (B * .97, .26, B * .62), (B * 1.03, .16, B * .4)])
    for sd, sg in (("l", 1), ("r", -1)):                              # what the eyes become: it waits behind them
        k.part({"name": "stone_eye" if sg > 0 else "stone_eye_too", "mat": "stoneeye", "bone": "petri_" + sd, "at": [r(EYE[0] * sg), r(EYE[1]), r(EYE[2])], "rot": [r(pit), r(yaw * sg), 0], "c": .6, "lopsided": True,
                "rings": [{"s": -1.0, "w": B * .7, "h": B * .7}, {"s": -.2, "w": B * 1.02, "h": B * 1.02}, {"s": B * .6, "w": B * .84, "h": B * .84}, {"s": B * .99, "w": B * .45, "h": B * .45}]})
    k.tube("film_l", "film", "film_l", _arc(OUT, SIDE, B * 1.13, 76, B * 1.12, .10, 7), up=[r(v) for v in OUT])
    k.tube("lid_l", "lid", "lid_l", _arc(OUT, OVER, B * 1.30, 66, B * 1.34, .16, 7), up=[r(v) for v in OUT])
    # heavy brows, on a bone of their own, and the bags under the eye
    k.bone("brow_l", [3.6, 19.6, 28.5], "head", True)
    k.tube("brow_l", "horn", "brow_l", [[2.5, 19.3, 33.2, .9, .8], [4.0, 20.1, 32.2, 1.5, 1.0], [5.5, 20.3, 30.4, 1.6, 1.15], [6.1, 20.0, 28.0, 1.4, 1.1], [6.6, 20.6, 25.0, .9, .8], [7.0, 21.8, 22.2, .15, .15]])
    k.tube("bag_l", "hide", "head", [[3.0, 15.6, 32.6, .7, .7], [4.6, 15.5, 31.8, .9, .8], [5.8, 15.7, 29.8, .9, .8], [5.9, 16.4, 27.6, .7, .9]])
    k.tube("cheek_l", "horn", "head", [[5.2, 15.2, 27.2, 1.2, 1.2], [6.5, 14.8, 25.0, .9, .9], [7.6, 14.6, 22.4, .12, .12]])
    k.tube("cheekb_l", "horn", "head", [[4.8, 13.8, 26.4, .9, .9], [5.8, 12.9, 24.6, .6, .6], [6.6, 12.2, 22.8, .1, .1]])
    # the crown: five blades of horn, a cock's comb once. One is whole, one leans, one is a stump, two are splintered
    k.along("comb_root", "horn", "head", [(23.0, 0, 20.0, 1.3, 1.0), (27.0, 0, 21.0, 1.7, 1.3), (31.5, 0, 20.3, 1.4, 1.1), (34.6, 0, 18.5, .8, .8)], c=.4)
    blades = ((33.4, 19.2, 3.6, .6, .0, 1), (31.0, 20.4, 6.4, 1.0, .5, 0), (28.2, 21.2, 4.6, 1.2, -.2, 2), (25.4, 20.8, 8.6, 1.2, -.6, 0), (22.8, 19.4, 4.2, 1.0, .9, 1))
    for i, (z, y, h, d, lean, broken) in enumerate(blades):
        top = 1.0 if not broken else .62
        pts = [[0, y - .6, z, .95, d * 1.25], [lean * .4, y + h * .4, z - .7, .82, d * 1.35], [lean, y + h * .78 * top + h * .1, z - 1.9, .45, d * (1.0 if not broken else 1.15)]]
        pts.append([lean * 1.3, y + h, z - 3.4, .10, .2] if not broken else [lean * 1.1, y + h * (.80 if broken == 1 else .82), z - 2.1, .38, d * .8])
        k.tube("comb%d" % i, "horn", "head", pts, up=[0, 0, 1], lopsided=True)
        if broken:                                                    # splinters where it went
            k.tube("comb%d_split" % i, "horn", "head", [[lean * 1.05, y + h * .70, z - 1.2, .34, .5], [lean * 1.2, y + h * 1.12, z - 1.7, .06, .1]], up=[0, 0, 1], lopsided=True)
    for i, (z, h, sg, b) in enumerate(((30.0, 4.6, 1, 0), (30.2, 2.4, -1, 1), (26.8, 6.2, 1, 1), (26.6, 7.2, -1, 0), (23.6, 3.0, 1, 1), (23.8, 4.4, -1, 0))):      # and on either side of it the smaller ones, as far as they are there
        x, y = 2.5 * sg, 20.2 - abs(z - 28) * .16
        w = (.62, .9)
        pts = [[x, y - .7, z, w[0], w[1] * 1.3], [x + sg * h * .22, y + h * .5, z - .8, w[0] * .85, w[1] * 1.3]]
        pts.append([x + sg * h * .52, y + h, z - 2.2, .10, .18] if not b else [x + sg * h * .34, y + h * .74, z - 1.3, .42, w[1]])
        k.tube("tine%d" % i, "horn", "head", pts, up=[0, 0, 1], lopsided=True)
    # wattles: folds of old hide below the jaw
    for i, (x, z, n, b) in enumerate(((1.7, 31.0, 4.6, "sway_a"), (2.5, 27.4, 5.6, "sway_b"))):
        k.bone(b + "_l", [x, 12.0, z], "jaw", True)
        k.tube("wattle%d_l" % i, "wattle", b + "_l", [[x * .8, 12.4, z, .42, 1.3], [x, 11.6 - n * .3, z - .2, .5, 1.6], [x * 1.1, 11.6 - n * .75, z - .4, .5, 1.3], [x * 1.1, 11.6 - n, z - .5, .2, .5]], up=[0, 0, 1], loose=[0, .5])


def _larger(parts, bones):
    go = lambda p: [r(v) for v in NAPE + (np.array(p, float) - NAPE) * BIG]      # noqa: E731
    for b in bones:
        b["at"] = go(b["at"])
    for p in parts:
        if "c" in p:
            p["c"] = r(p["c"] * BIG)
        if "tube" in p:
            p["tube"] = [go(q[:3]) + [r(v * BIG) for v in q[3:]] for q in p["tube"]]
        elif "at" in p:
            p["at"] = go(p["at"])
            p["rings"] = [{n: r(v * BIG) for n, v in q.items()} for q in p["rings"]]
        else:
            for q in p["rings"]:
                x, y, z = go([q["x"], q["v"], q["s"]])
                q.update(x=x, v=y, s=z, w=r(q["w"] * BIG), h=r(q["h"] * BIG))


def _garden(k):
    """What grew into its back while it lay still: slabs, and men."""
    rnd = random.Random(3)
    slabs = ((1.8, 17.2, 4.8, "chest", (2.2, 1.0, 2.6), (14, 20, -16)), (-3.0, 17.0, 3.0, "body", (2.0, 2.6, 1.6), (-18, 40, 22)), (3.6, 17.0, -.8, "body", (1.7, 3.4, 1.4), (-24, -20, -18)), (-.6, 17.6, -2.8, "body", (1.7, 2.3, 1.9), (-10, 10, 8)),
             (-4.8, 16.0, -3.2, "body", (1.6, 1.6, 1.8), (-8, -30, 30)), (4.6, 15.8, 3.4, "body", (1.5, 1.3, 1.7), (12, 50, -28)), (1.8, 16.8, -5.2, "hind", (1.6, 2.6, 1.2), (-34, 25, -10)), (-2.4, 16.4, -9.0, "hind", (1.4, 1.5, 1.6), (-16, -20, 20)), (-5.8, 15.0, 7.0, "chest", (1.4, 1.3, 1.6), (6, 25, 36)))
    for i, (x, y, z, b, (w, h, d), rot) in enumerate(slabs):
        k.block("slab%d" % i, "rock", b, (x, y, z), (w, d, h), dir=-90, rot=list(rot), c=.45 * min(w, d), taper=1.0, lopsided=True)
        k.parts[-1]["rings"] = [{"s": r(-h), "w": r(w), "h": r(d)}, {"s": r(h * .25), "w": r(w * .96), "h": r(d * .9), "x": r(.2 * rnd.random())}, {"s": r(h), "w": r(w * .55), "h": r(d * .6), "x": r(w * .35 * (rnd.random() - .5)), "v": r(d * .3 * (rnd.random() - .5)), "tilt": r(16 * (rnd.random() - .5))}]
    # a man's arm out of the right shoulder, the hand still open against what he saw
    a = [np.array(p, float) for p in ((-6.6, 14.6, 9.6), (-9.0, 18.4, 9.4), (-9.2, 22.8, 11.8))]
    k.bone("stonearm", [r(v) for v in a[0]], "chest")                  # it breaks off under him when he falls
    k.tube("manarm", "man", "stonearm", [list(a[0]) + [1.15, 1.15], list((a[0] + a[1]) / 2) + [1.2, 1.2], list(a[1]) + [.95, .95]], lopsided=True)
    k.tube("manarm_fore", "man", "stonearm", [list(a[1] - [0, .3, 0]) + [1.0, 1.0], list(a[1] * .6 + a[2] * .4) + [.95, .95], list(a[2]) + [.62, .62]], lopsided=True)
    d = (a[2] - a[1]) / np.linalg.norm(a[2] - a[1])
    s = np.cross(d, [0, 0, 1.0])
    s /= np.linalg.norm(s)
    pal = a[2] + d * 1.1
    k.tube("manpalm", "man", "stonearm", [list(a[2]) + [.6, .5], list(pal) + [1.05, .45], list(a[2] + d * 2.0) + [1.1, .42]], up=[0, 0, 1], lopsided=True)
    for i, (q, n) in enumerate(((-.85, 1.5), (-.28, 2.0), (.3, .9), (.88, 1.6))):      # the ring finger is gone
        o = a[2] + d * 1.8 + s * q
        k.tube("manfinger%d" % i, "man", "stonearm", [list(o) + [.27, .27], list(o + d * n * .6 + s * q * .35) + [.25, .25], list(o + d * n + s * q * .5 + np.array([0, 0, .35])) + [.17, .17]], lopsided=True)
    k.tube("manthumb", "man", "stonearm", [list(a[2] + d * .6 - s * .8) + [.3, .3], list(a[2] + d * 1.5 - s * 1.9) + [.26, .26], list(a[2] + d * 2.2 - s * 2.1) + [.16, .16]], lopsided=True)
    # half a face between the scales of the left one, looking where it goes
    R = pm.euler([math.radians(v) for v in (-12, 30, -14)])
    c = np.array([6.2, 15.6, 14.4])
    P = lambda x, y, z: [r(v) for v in c + R @ np.array([x, y, z]) * 1.25]      # noqa: E731
    rot = [-12, 30, -14]
    blk = lambda n, x, y, z, w, h, d, t=1.0, m="man", cc=.0: k.block(n, m, "chest", P(x, y, z), (w * 1.25, h * 1.25, d * 1.25), rot=rot, taper=t, c=cc, lopsided=True)      # noqa: E731
    blk("face", .0, .3, -.6, 1.75, 2.3, 1.5, .78, cc=.6)
    blk("facebrow", .1, 1.0, .85, 1.35, .32, .42)
    blk("facenose", .1, .2, 1.1, .34, .85, .5, .6)
    blk("facemouth", .1, -1.15, .95, .62, .38, .18, m="mandeep")
    blk("facechin", .1, -1.8, .55, .8, .42, .5)
    for i, x in enumerate((-.55, .8)):
        blk("faceeye%d" % i, x, .45, .92, .36, .26, .12, m="mandeep")
    # and a sword nobody drew again, by the haunch
    k.bone("oldsword", [-4.6, 14.6, -11.2], "hind")                    # and this is pressed flat
    k.tube("oldblade", "man", "oldsword", [[-4.6, 14.6, -11.2, .7, .22], [-6.3, 18.6, -12.6, .7, .22], [-7.0, 20.2, -13.2, .5, .2]], up=[0, 0, 1], lopsided=True)
    k.tube("oldguard", "man", "oldsword", [[-7.4, 19.6, -11.6, .3, .3], [-6.6, 20.0, -14.6, .3, .3]], lopsided=True)
    k.tube("oldgrip", "man", "oldsword", [[-7.0, 20.0, -13.1, .3, .3], [-7.8, 22.0, -13.8, .3, .3], [-7.9, 22.5, -13.9, .5, .5]], lopsided=True)


def _colours(k):
    skin = ["torso", "neck", "tail", "skull", "fore*", "mida*", "midb*", "hind*", "lip_*", "bag_*"]
    k.tint("ochre", .55, skin, mats=["hide"], spots={"scale": 5.5, "min": .52, "seed": 5}, soft=1)
    k.tint("light", .34, skin, mats=["hide"], n=[0, 1, 0], nmin=.1, spots={"scale": 2.6, "min": .55, "seed": 8})
    k.tint("deep", .5, skin, mats=["hide"], spots={"scale": 1.5, "max": .2, "min": -1, "kind": "cells", "seed": 7})
    k.tint("deep", .38, skin, mats=["hide"], spots={"scale": 6.0, "max": .40, "min": -1, "seed": 21})
    k.tint("belly", .8, ["torso", "neck", "tail", "skull"], n=[0, -1, 0], nmin=.25)
    k.tint("belly", .45, ["torso", "neck"], y=[-9, 9.0], soft=3.0, spots={"scale": 1.6, "min": .42, "seed": 14})
    k.tint("belly_deep", .5, ["torso", "neck", "tail", "chin"], n=[0, -1, 0], nmin=.0, spots={"scale": 1.4, "min": .55, "seed": 12, "stretch": [.4, 1, 1.5]})
    k.tint("belly", .35, ["fore_*", "mida_*", "midb_*", "hind_*"], y=[-1, 4.0], spots={"scale": 1.2, "min": .55, "seed": 19})
    k.tint("horn_deep", .42, mats=["horn"], spots={"scale": 1.3, "min": .56, "seed": 4, "stretch": [1.6, .3, 1.6]})
    k.tint("horn_deep", .55, ["beak", "brow_*", "cheek*"], spots={"scale": 1.6, "min": .60, "seed": 44})
    k.tint("horn_deep", .72, ["comb*", "comb_root", "tine*"], y=[17, 22.6], soft=3.0)
    k.tint("rock_deep", .7, mats=["rock"], spots={"scale": 1.1, "max": .3, "min": -1, "kind": "cells", "seed": 9})
    k.tint("rock_light", .6, mats=["rock"], n=[0, 1, 0], nmin=.3, spots={"scale": 1.0, "min": .5, "seed": 2})
    k.tint("lichen", .75, mats=["rock", "man", "hide"], parts=["slab*", "club", "torso", "man*", "tail"], n=[0, 1, 0], nmin=.1, spots={"scale": 1.5, "min": .66, "seed": 31})
    k.tint("rust", .8, mats=["rock", "horn", "hide"], parts=["slab*", "club", "keel*", "scute*", "torso"], spots={"scale": .8, "min": .82, "seed": 33})
    k.tint("man_deep", .6, mats=["man"], spots={"scale": .7, "min": .58, "seed": 6})
    k.tint("wattle_deep", .7, mats=["wattle"], spots={"scale": .8, "min": .5, "seed": 6, "stretch": [1, .4, 1]})
    k.tint("deep", .6, ["lid_*"], spots={"scale": .5, "min": .56, "seed": 6})
    k.tint("belly_deep", .5, ["film_*"], spots={"scale": .5, "min": .62, "seed": 16})
    k.tint("eye_deep", .85, ["eye_*"], space="part", z=[-2, .75])
    k.tint("eye_deep", .5, ["eye_*"], spots={"scale": .45, "min": .56, "seed": 3})
    k.tint("man_deep", .7, ["stone_eye*"], spots={"scale": .5, "min": .6, "seed": 26})


# ------------------------------------------------------------------ how it moves

def lids(outer, film, brow=None, stone=0.0, left=None, ball=None):
    """The two lids of either eye: 0 open, 1 shut. `stone`: 1, and the eyes are stone. `left`: (outer, film) of the left one alone.
    Behind a shut film the ball lies back in the skull, so that nothing of its light comes past the edges; `ball` 1 has it out."""
    out = {}
    for sd, sg in (("l", 1), ("r", -1)):
        o, f = left if left and sd == "l" else (outer, film)
        a, s = OUT * [sg, 1, 1], SIDE * [sg, 1, 1]
        out["lid_" + sd] = euler_of(pm.rot_axis(s * sg, math.radians(-120 * (1 - o) + 15 * o)))
        out["film_" + sd] = euler_of(pm.rot_axis(np.array([0, 1.0, 0]), math.radians(sg * (12 * f - 138 * (1 - f))))) + [0, 0, 0]
        out["film_" + sd][3:] = [r(v) for v in a * -.5 * BALL * BIG * max(0, o) * f]      # under the grey lid the film lies closer
        b = 1 - o if brow is None else brow
        out["brow_" + sd] = [r(-3 * b), 0, r(3 * b * sg), 0, r(.62 * b - .40), 0]
        for n, w in (("ball_", max(stone, (1.0 if f > .99 else 0.0) if ball is None else 1 - ball)), ("petri_", 1 - stone)):
            out[n + sd] = [0, 0, 0] + [r(v) for v in a * -4.2 * BIG * w]
    return out


def feet(**kw):
    out = {}
    for n, v in kw.items():
        v = list(v) + [0] * (4 - len(v))
        if n[-2:] in ("_l", "_r"):
            out[n] = v
        else:
            out[n + "_l"], out[n + "_r"] = v, [-v[0]] + v[1:]
    return out


def _clips(k):
    rest_ = {q["name"][:-2] + s: np.array(q["joints"][-1], float) * [g, 1, 1] for q in k.legs for s, g in (("_l", 1), ("_r", -1))}
    T = k.tail
    tail = lambda *rows: {n: list(v) for n, v in zip(T, rows)}         # noqa: E731
    C = k.clips
    calm = lids(.36, 1)
    lazy = tail((0, -10, 0), (0, -14, 0), (0, -12, 0), (0, -2, 0), (0, 10, 0), (0, 16, 0), (0, 16, 0))
    base = mix({"body": [0, 0, 0, 0, -3.2, 0], "neck1": [-9, 0, 0], "neck2": [-8, 0, 0], "head": [18, 0, 0], "jaw": [5, 0, 0]}, lazy)
    s0 = mix(base, calm)
    f0 = feet(fore_l=(.6, 0, 2.2), fore_r=(-.2, 0, -.8), mida_l=(0, 0, -1.4), mida_r=(0, 0, 1.4), midb_l=(0, 0, 1.0), midb_r=(0, 0, -1.2), hind_l=(0, 0, -1.4), hind_r=(0, 0, 1.6))
    breath = [{"bone": "chest", "ch": "rx", "amp": .8}, {"bone": "neck1", "ch": "rx", "amp": -.8}, {"bone": "sway_a_l", "ch": "rz", "amp": 3, "at": .2}, {"bone": "sway_a_r", "ch": "rz", "amp": 3, "at": .3}, {"bone": "sway_b_l", "ch": "rz", "amp": 4, "at": .3}, {"bone": "sway_b_r", "ch": "rz", "amp": 4, "at": .4}]
    sway = lambda a, k_=1: [{"bone": n, "ch": "ry", "amp": r(a * (.6 + .2 * i), 2), "k": k_, "at": r(.10 * i, 2)} for i, n in enumerate(T)]      # noqa: E731
    k.loop("stand", s0, breath + sway(1.6), 6.2, feet=f0)
    # it walks one leg after another, and the head stays where it is while the body goes to and fro under it
    order = ("hind", "midb", "mida", "fore")
    gait = {n + s: r((i * .125 + o) % 1, 3) for i, n in enumerate(order) for s, o in (("_l", 0), ("_r", .5))}
    fast = {n + s: r((i * .16 + o) % 1, 3) for i, n in enumerate(order) for s, o in (("_l", 0), ("_r", .5))}
    for n, st, duty, lift, a, con, low in (("walk", .62, .80, 2.4, 6.0, gait, -.4), ("run", .95, .60, 3.0, 8.0, fast, -1.0)):
        wave = [{"bone": "body", "ch": "ry", "amp": a}, {"bone": "chest", "ch": "ry", "amp": r(-2.3 * a, 1)}, {"bone": "neck1", "ch": "ry", "amp": r(1.0 * a, 1)}, {"bone": "neck2", "ch": "ry", "amp": r(.3 * a, 1)}, {"bone": "hind", "ch": "ry", "amp": r(-1.9 * a, 1)},
                {"bone": "body", "ch": "rz", "amp": r(a * .4, 1), "at": .25}, {"bone": "neck1", "ch": "rz", "amp": r(-a * .4, 1), "at": .25}]
        C[n] = {"stride": st, "legs": {"duty": duty, "lift": lift, "tuck": 14, "contact": con}, "pose": both(mix(base, lids(.30, 1), {"body": [0, 0, 0, 0, low, 0]})), "osc": wave + breath[2:] + sway(3.4 if n == "walk" else 1.8)}

    # PARRY: the whole fore half of it goes up, four legs off the ground, and the crown stands over him
    up_ = {"body": [-20, 0, 0, 0, 2.2, -3.0], "hind": [21, 0, 0], "chest": [-30, 0, 0], "neck1": [-4, 0, 0], "neck2": [6, 0, 0], "head": [55, 0, 0], "jaw": [30, 0, 0], "sway_a_*": [-40, 0, 0], "sway_b_*": [-40, 0, 0]}
    high = mix(up_, lazy, lids(0, 1))
    hf = feet(fore=(1.5, 25.0, 1.0, 46), mida=(2.6, 9.0, 2.5, 26), midb=(.6, 0, -.6), hind=(1.0, 0, -1.6))
    high1 = mix(high, {"body": [-2, 0, 0], "chest": [-3, 0, 0], "head": [4, 0, 0], "jaw": [6, 0, 0]})
    bite = mix({"body": [4, 0, 0, 0, -1.6, 7.0], "hind": [-4, 0, 0], "chest": [4, 0, 0], "neck1": [6, 0, 0], "neck2": [2, 0, 0], "head": [-10, 0, 0], "jaw": [8, 0, 0], "sway_a_*": [30, 0, 0], "sway_b_*": [30, 0, 0]}, lazy, lids(.1, 1))
    bf = feet(fore=(2.0, 0, 5.0), mida=(1.0, 0, 5.0), midb=(.4, 0, 3.0), hind=(.6, 0, 1.0))
    mid = mix(high1, {"chest": [16, 0, 0], "neck1": [8, 0, 0], "head": [-30, 0, 0], "jaw": [10, 0, 0], "body": [6, 0, 0, 0, 0, 5.0]})
    mf = feet(fore=(1.6, 18.0, 5.0, 30), mida=(1.6, 5.0, 4.0, 14), midb=(.4, 0, 1.0), hind=(.6, 0, 0))
    k.once("rear", [(0, s0, f0), (.58, high, hf), (.82, high, hf), (1, high1, hf)], 1.25)
    k.once("strike", [(0, high1, hf), (.28, mid, mf), (LAND, bite, bf), (.76, mix(bite, {"jaw": [-2, 0, 0], "head": [4, 0, 0]}), bf), (1, s0, f0)], .60)

    # NO PARRY: down on its belly and turned a little away; the tail stands out at a man's shoulder on the one side, on the other
    # the fore claws
    reach_ = tail((38, -30, 0), (20, -24, 0), (-2, -20, 0), (-12, -18, 0), (-10, -12, 0), (-2, -8, 0), (6, -4, 0))
    wide = mix({"body": [3, -16, 0, 0, -3.6, -1.0], "hind": [0, -20, 0], "chest": [2, 6, 0], "neck1": [2, 6, 0], "neck2": [0, 4, 0], "head": [-4, 12, 0], "jaw": [-4, 0, 0]}, reach_, lids(.1, 1))
    wf = feet(fore_l=(3.0, 0, 1.0), fore_r=(-8.5, 12.5, -1.0, -30), mida_l=(2.6, 0, 1.0), mida_r=(-7.0, 9.0, -1.0, -24), midb_l=(2.0, 0, -1.0), midb_r=(-3.4, 0, 0), hind_l=(4.6, 0, 1.0), hind_r=(0, 0, 2.0))
    wide1 = mix(wide, {"body": [0, 4, 0, 0, -.3, 0], T[0]: [0, -5, 0], T[1]: [0, -5, 0]})
    k.once("rear2", [(0, s0, f0), (.58, wide, wf), (.82, wide, wf), (1, wide1, wf)], 1.15)

    def turned(deg, lift=0.0, phase=0, out=1.0):
        """Where the feet are when the body has turned: each on its own circle, every other one in the air."""
        a = math.radians(deg)
        q = {}
        for j, (n, p) in enumerate(sorted(rest_.items())):
            x, z = p[0] * out, p[2] * out
            q[n] = [r(x * math.cos(a) + z * math.sin(a) - p[0], 2), r(lift * ((j + phase) % 2), 2), r(-x * math.sin(a) + z * math.cos(a) - p[2], 2), 0]
        return q
    # it bends like a bow, haunches first, and the tail comes round before it: past his chest and on
    gone = tail((26, -22, 0), (8, -14, 0), (-10, -10, 0), (-12, -6, 0), (-6, -6, 0), (0, -6, 0), (0, -6, 0))
    past = tail((25, -30, 0), (9, -26, 0), (-8, -24, 0), (-8, -20, 0), (-4, -16, 0), (0, -12, 0), (0, -10, 0))
    low = {"chest": [0, 14, 0], "neck1": [-5, 16, 0], "neck2": [-3, 14, 0], "head": [4, 18, 0], "jaw": [-4, 0, 0]}
    bow = lambda deg, h, x, z, t_: mix(low, t_, {"body": [2, deg, 0, x, -3.0, z], "hind": [0, h, 0]}, lids(.1, 1))      # noqa: E731
    k.once("strike2", [(0, wide1, wf), (.26, bow(-50, -30, -3, 0, mix({n: [v[0] * .5, v[1] * .5, 0] for n, v in reach_.items()}, {n: [v[0] * .5, v[1] * .5 + 5, 0] for n, v in gone.items()})), turned(-46, 2.2, 0)), (LAND, bow(-88, -46, -9, 2, gone), turned(-82, 0)), (.65, bow(-96, -52, -11, 2, past), turned(-88, 1.2, 1)),
                       (.83, mix({n: [v * .5 for v in q] for n, q in bow(-96, -40, -8, 0, past).items() if n[:3] not in ("lid", "fil", "bro", "bal", "pet")}, lids(.2, 1)), turned(-46, 2.0, 0)), (1, s0, f0)], 1.35)

    # the false one: down it goes and out goes the tail, but it cannot keep its beak shut: the head is up already and the red mouth
    # gapes at him, the wattles swinging. In the true one the beak is shut hard. Then it is the head that comes, from above
    gape = lambda w: mix(wide, {"chest": [-12, 0, 0], "neck1": [-30, 0, 0], "neck2": [-22, 0, 0], "head": [24, 0, 0], "jaw": [50, 0, 0], "sway_a_l": [-14, 0, w], "sway_a_r": [-14, 0, w], "sway_b_l": [-10, 0, w * .8], "sway_b_r": [-10, 0, w * .8]})      # noqa: E731
    half = mix(up_, {"body": [10, -4, 0, 0, -2.0, 0], "chest": [14, 0, 0], "head": [-24, 0, 0], "jaw": [6, 0, 0]}, tail((8, -18, 0), (4, -16, 0), (-4, -14, 0), (-4, -12, 0), (0, -4, 0), (0, 2, 0), (0, 4, 0)), lids(0, 1))
    gf = feet(fore=(2.0, 12.0, 1.0, 26), mida=(2.0, 4.0, 1.5, 12), midb=(.6, 0, -.4), hind=(1.2, 0, -1.0))
    k.once("feint", [(0, s0, f0), (.24, gape(26), wf), (.35, gape(-26), wf), (.46, gape(20), wf), (.60, half, gf), (.76, high, hf), (.88, high, hf), (1, high1, hf)], 1.8)
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike"}

    # LOOK AWAY: it lets itself down, draws its head in, and there is nothing: stone. The grey lids go up. Then the pale ones go aside
    still = mix({"body": [0, 0, 0, 0, -2.4, -1.6], "chest": [3, 0, 0], "neck1": [-4, 0, 0], "neck2": [-8, 0, 0], "head": [18, 0, 0], "jaw": [-3, 0, 0]}, lazy)
    comes = mix({"body": [0, 0, 0, 0, -3.6, 6.4], "chest": [-3, 0, 0], "neck1": [-10, 0, 0], "neck2": [2, 0, 0], "head": [10, 0, 0], "jaw": [-3, 0, 0]}, lazy)
    gz = feet(fore=(.6, 0, 1.0), mida=(.6, 0, 0), midb=(.6, 0, 0), hind=(.6, 0, 0))
    k.once("gaze", [(0, s0, f0), (.22, mix(still, lids(1, 1)), gz), (.38, mix(still, lids(1, 1)), gz), (.50, mix(still, lids(0, 1), {"head": [-6, 0, 0]}), gz), (.60, mix(comes, lids(0, 1, ball=1)), gz), (.74, mix(comes, lids(-.05, 0, 1.0)), gz), (.88, mix(comes, lids(-.05, 0, 1.0)), gz), (.95, mix(base, lids(.2, 1, ball=1)), gz), (1, s0, f0)], 2.3)

    # the plain blow: the head drawn aside and back, and a snap with the beak
    cock = mix({"body": [0, 4, 0, 0, -.8, -4.0], "chest": [2, 16, 0], "neck1": [-14, 18, 0], "neck2": [-8, 10, 0], "head": [20, -36, 10], "jaw": [18, 0, 0]}, lazy, lids(.15, 1))
    snap = mix({"body": [2, -4, 0, 0, -1.2, 4.4], "chest": [3, -10, 0], "neck1": [10, -8, 0], "neck2": [4, 0, 0], "head": [-12, 14, -12], "jaw": [4, 0, 0]}, lazy, lids(.4, 1))
    cf = feet(fore_l=(.6, 0, 0), fore_r=(-.4, 0, -1.0), mida=(0, 0, -.8), midb=(0, 0, -.6), hind=(0, 0, -.8))
    pf = feet(fore_l=(1.0, 0, 4.4), fore_r=(-1.0, 0, 3.0), mida=(.2, 0, 3.0), midb=(0, 0, 2.0), hind=(0, 0, 1.2))
    k.once("blow", [(0, s0, f0), (.32, cock, cf), (.5, cock, cf), (.5 + LAND / 2 - .1, mix(snap, {"jaw": [30, 0, 0], "body": [0, 0, 0, 0, 0, -3.0]}), pf), (.5 + LAND / 2, snap, pf), (.87, snap, pf), (1, s0, f0)], 1.25)
    k.once("hurt", [(0, s0, f0), (.35, mix(base, lids(.9, 1), {"body": [-3, 0, 5, 0, -1.0, -2.0], "chest": [-4, 10, 0], "neck1": [-8, 14, 0], "head": [-6, 14, 16], "jaw": [26, 0, 0]}), f0), (1, s0, f0)], .45)

    # staggered: the legs of the one side give, it comes down on that shoulder, and the eyes do not close together
    jolt = mix({"body": [-10, 0, -6, 0, 1.0, -3.0], "chest": [-12, 0, 0], "neck1": [-14, -12, 0], "head": [-12, -10, -18], "jaw": [40, 0, 0]}, lazy, lids(0, 1, left=(.9, 1)))
    slump = mix({"body": [1, 6, 13, 1.5, -5.4, 1.0], "hind": [0, 0, -8], "chest": [2, 6, 2], "neck1": [6, 12, 2], "neck2": [2, 10, 0], "head": [-9, 8, 24], "jaw": [17, 0, 0], "sway_a_*": [0, 0, 0]}, tail((-6, 10, 0), (0, 14, 0), (0, 12, 0), (0, 8, 0), (0, -6, 0), (0, -12, 0), (0, -12, 0)), lids(.75, 1, left=(.2, 1)))
    rf = feet(fore_l=(3.0, 0, 5.5), fore_r=(-6.5, 0, -3.0), mida_l=(3.5, 0, 3.0), mida_r=(-5.0, 0, 0), midb_l=(4.0, 0, -3.0), midb_r=(-4.0, 0, 1.0), hind_l=(3.0, 0, -4.0), hind_r=(-3.0, 0, 1.0))
    k.once("reel", [(0, s0, f0), (.12, jolt, f0), (.34, slump, rf), (.52, mix(slump, {"neck1": [-3, -8, 0], "head": [-3, -8, -14]}), rf), (.74, slump, rf), (1, s0, f0)], 2.1)

    # at rest: a heap of stones in a garden of men; the tail lies round it
    flat = feet(fore=(3.2, 0, 2.4), mida=(4.0, 0, .8), midb=(4.0, 0, -1.4), hind=(3.4, 0, -2.6))
    curl = tail((-4, -30, 0), (0, -30, 0), (0, -28, 0), (0, -26, 0), (0, -22, 0), (0, -20, 0), (0, -18, 0))
    sleep = mix({"body": [0, 0, 0, 0, -5.8, 0], "chest": [2, 4, 0], "neck1": [17, 10, 0], "neck2": [8, 10, 0], "head": [-25, 6, 0], "jaw": [-3, 0, 0]}, curl, lids(1, 1))
    k.loop("rest", sleep, [{"bone": "chest", "ch": "rx", "amp": .5}], 8.0, feet=flat)
    # seen: not a stone of it moves. A grey lid goes up, and the other, and there is nothing behind them but white; only then does it get to its feet
    rise = mix({"body": [-7, 0, 0, 0, 1.2, 0], "hind": [5, 0, 0], "chest": [-12, 0, 0], "neck1": [-10, 0, 0], "neck2": [-4, 0, 0], "head": [18, 0, 0], "jaw": [40, 0, 0], "sway_a_*": [-20, 0, 0], "sway_b_*": [-20, 0, 0]}, lazy, lids(0, 1, 1.4))
    k.once("signature", [(0, sleep, flat), (.10, sleep, flat), (.18, _eyes(sleep, lids(1, 1, left=(0, 1))), flat), (.27, _eyes(sleep, lids(0, 1)), flat), (.48, _eyes(sleep, lids(0, 1)), flat), (.70, rise, gz), (.84, mix(rise, {"head": [2, 0, 0]}), gz), (1, s0, f0)], 4.0)
    k.once("notice", [(0, s0, f0), (.3, mix(base, lids(0, 1), {"neck1": [-8, 0, 0], "neck2": [-6, 0, 0], "head": [10, 0, 0]}), f0), (.6, mix(base, lids(0, 1, 1.2), {"neck1": [-8, 0, 0], "neck2": [-6, 0, 0], "head": [10, 0, 0], "jaw": [12, 0, 0]}), f0), (1, s0, f0)], 1.5)
    _settle(k)
    k.once("dead", [(0, s0, f0), (1, {"body": [0, 0, 8, 0, -6, 0]}, f0)], 1.4)


def _in_reach(mo, pose, feet_, part=.994):
    """No foot is asked for more than its leg has: else the whole body is dragged down after it."""
    mo.spec["clips"]["_"] = {"keys": [{"t": t, "pose": pose, "feet": feet_, "attach": 0} for t in (0, 1)]}
    rot, off, foot, pit, _ = mo._gather("_", 0)
    X = {}
    for i in range(len(mo.bones)):
        if i not in mo.legb:
            R, o, p = pm.euler(rot[i]), mo.loc[i] + off[i], mo.par[i]
            X[i] = (X[p][0] @ R, X[p][1] + X[p][0] @ o) if p >= 0 else (R, o)
    for j, q in enumerate(mo.legs):
        R, o = X[q["p"]]
        h = o + R @ q["hip"]
        fix = q["rest"] - pm.rot_axis(q["axis"], pit[j]) @ q["sole"]
        to, most = fix + foot[j] - h, q["dist"][0] * part
        if np.linalg.norm(to) <= most:
            continue
        if foot[j][1] > .5 or abs(to[1]) > most * .98:             # in the air: nearer altogether
            to = to * most / np.linalg.norm(to)
        else:
            flat_ = np.array([to[0], 0, to[2]])
            to = np.array([0, to[1], 0]) + flat_ / np.linalg.norm(flat_) * math.sqrt(most ** 2 - to[1] ** 2)
        f = list(feet_.get(q["name"], [])) + [0] * 4
        feet_[q["name"]] = [r(v, 2) for v in to + h - fix] + [f[3]]


def _settle(k):
    """Every moment held to the ground: no foot is asked for more than its leg has, no belly or chin or tail is in the floor, and a
    tail that is no weapon just then lies on it, joint by joint."""
    P = Poser(k)
    g = P.ground = mk_ground(k)
    mo = P.mo
    of = lambda *ns: np.isin(g.b, [P.names.index(n) for n in ns])      # noqa: E731
    at = [of(n) for n in k.tail]
    firm = of("body", "chest", "hind", "neck1", "neck2", "head", "jaw")
    hangs = {n: of(n) for n in P.names if n.startswith("sway")}

    def low(M, w):
        return float((np.einsum("nj,nj->n", M[g.b[w]][:, 1, :3], g.v[w]) + M[g.b[w]][:, 1, 3]).min()) * 16

    def mend(name, q, t):
        pose, feet_ = q.setdefault("pose", {}), q.setdefault("feet", {})
        for _ in range(4):
            _in_reach(mo, pose, feet_)
            y = low(P.M(pose, feet_), firm)
            if y > -.15:
                break
            b = (list(pose.get("body", [])) + [0] * 6)[:6]
            b[4] = r(b[4] - y + .1, 2)
            pose["body"] = b
        for n, w in hangs.items():
            was = list(pose.get(n, [0, 0, 0]))[:3]
            for a in (0, -20, 20, -40, 40, -60, 60, -80, 80, -95, 95):
                pose[n] = [r(was[0] + a, 2)] + was[1:]
                if low(P.M(pose, feet_), w) > -.2:
                    break
        arm = name == "strike2" and t < .9 or name == "rear2" and t > 0 or name == "feint" and 0 < t < .5
        for j, n in enumerate(k.tail):
            was, best = list(pose.get(n, [0, 0, 0]))[:3], None
            for a in range(-45, 46, 3):
                pose[n] = [r(was[0] + a, 2)] + was[1:]
                M = P.M(pose, feet_)
                y, nxt = low(M, at[j]), low(M, at[j + 1]) if j + 1 < len(at) else .2
                bad = 4 * max(0.0, .1 - y) + 2 * max(0.0, .1 - nxt) + .03 * abs(a)
                if not arm:
                    bad += .5 * max(0.0, y - .2) + .5 * max(0.0, nxt - .2)
                if best is None or bad < best[0] - 1e-6:
                    best = (bad, list(pose[n]))
            pose[n] = best[1]

    def between(a, b, u):
        w = u * u * (3 - 2 * u)
        q = {"t": r(lerp(a["t"], b["t"], u))}
        for part, n in (("pose", 6), ("feet", 4)):
            q[part] = {}
            for c in sorted(set(a.get(part, {})) | set(b.get(part, {}))):
                x, y = ((list(z.get(part, {}).get(c, [])) + [0] * n)[:n] for z in (a, b))
                v = [r(lerp(i, j, w), 2) for i, j in zip(x, y)]
                q[part][c] = v if n == 4 or any(v[3:]) else v[:3]
        return q
    every = firm.copy()
    for w in at:
        every |= w
    k.clips = copy.deepcopy(k.clips)                                  # two moments may share one table of feet
    for c in k.clips.values():
        for q in c.get("keys", []):
            q.update(copy.deepcopy({n: q[n] for n in ("pose", "feet") if n in q}))
    for name, c in k.clips.items():
        if "keys" not in c:
            mend(name, c, 0)
            continue
        for q in c["keys"]:
            mend(name, q, q["t"])
        for a, z in (("rear", "strike"), ("rear2", "strike2")):
            if name == z:
                c["keys"][0] = dict(copy.deepcopy(k.clips[a]["keys"][-1]), t=0)
        for _ in range(4):                                             # and on the way from one to the next
            worst = []
            for a, b in zip(c["keys"], c["keys"][1:]):
                if b["t"] - a["t"] > .05:
                    y, u = min((low(P.M(q["pose"], q["feet"]), every), u) for u in (.25, .5, .75) for q in (between(a, b, u),))
                    if y < -.55:
                        worst.append((a, b, u))
            for a, b, u in worst:
                q = between(a, b, u)
                mend(name, q, q["t"])
                c["keys"].append(q)
            c["keys"].sort(key=lambda q: q["t"])
            if not worst:
                break


def _eyes(pose, eyes):
    return dict(copy.deepcopy(pose), **eyes)


FALL = 3.7                                                           # seconds, until the last of the tail is down


def _over(spec):
    """It rears once more; the legs of its right side give way under it, and it goes over on that side and half on its back: the legs of the
    other side stay in the air and close, the neck comes down after the body, the tail last of all. The left eye lies uppermost."""
    import falls
    at = falls.at
    f = falls.Fall(spec)
    n, keys = 48, []
    stand, trunk = spec["clips"]["stand"], f.ids("body", "chest", "hind")
    neck, tails = ["neck1", "neck2", "head"], ["tail%d" % i for i in range(TAIL)]
    front = {"fore": 0, "mida": .05, "midb": .10, "hind": .16}
    for i in range(n):
        t = FALL * i / (n - 1)
        up = at([(0, 0), (.62, 1, "soft"), (.92, 1.03), (1.42, 0, "in")], t)
        p = f.base(t / FALL, (.1, .6))
        roll = at([(0, 0), (.62, -3), (.95, 5), (1.35, 30, "in"), (1.98, 110, "in"), (2.16, 99, "out"), (2.36, 105, "in"), (2.6, 104)], t)
        p["body"] = f._six([-20 * up + at([(1.0, 0), (1.42, 5), (1.98, 0)], t), at([(.8, 0), (1.98, 13)], t), roll, 0, 0, -3.0 * up])
        p["body"][4] = -3.2 + 5.4 * up
        p["hind"] = f._six([21 * up, 0, at([(1.0, 0), (1.5, -26, "soft"), (2.1, 0, "in")], t)])
        p["chest"] = f._six([-30 * up + at([(1.98, 0), (2.5, 7)], t), at([(1.4, 0), (2.2, -6)], t), at([(1.98, 0), (2.4, -6)], t)])
        p["neck1"] = f._six([-9 + 5 * up + at([(1.0, 0), (1.5, -16, "out"), (2.5, 4, "in")], t), at([(1.0, 0), (1.6, 16), (2.55, 8, "in")], t), 0])
        p["neck2"] = f._six([-8 + 14 * up + at([(1.0, 0), (1.6, -14, "out"), (2.55, -6, "in")], t), at([(1.0, 0), (1.7, 14), (2.55, 6, "in")], t), 0])
        p["head"] = f._six([18 + 37 * up + at([(1.0, 0), (1.7, 14), (2.55, -34, "in"), (2.7, -28, "out")], t), at([(1.0, 0), (1.7, 18), (2.55, 4, "in")], t), at([(1.9, 0), (2.55, -20, "in")], t)])
        p["jaw"] = f._six([at([(0, 5), (.5, 46, "out"), (1.1, 40), (1.9, 22), (2.05, 48, "out"), (2.55, 30, "in"), (2.68, 37, "out"), (3.0, 34)], t), at([(2.2, 0), (2.7, -7)], t), 0])
        out = at([(1.7, 0), (2.62, 1, "in")], t)
        p["tongue"] = [-6 * out, -30 * out, 22 * out, -.4 * out, .5 * out, 5.4 * out]
        for j, b in enumerate(tails):                                  # it whips up as the haunches go over, and falls from the root to the club
            late = 2.30 + .16 * j
            lie = (-7, -10, -9, -6, 4, 12, 14)[j]
            p[b] = f._six([at([(.6, 0), (1.5 + .06 * j, (-9 if j < 3 else 5), "soft"), (late, 0, "in")], t), stand["pose"].get(b, [0, 0])[1] * at([(1.2, 1), (2.0, 0)], t) + at([(1.4, 0), (1.9 + .05 * j, 7), (late, lie, "in")], t), 0])
        att = at([(1.38, 0), (1.92, 1, "soft")], t)
        fs = {}
        for q in f.legs:
            stem, sd = q[:-2], q[-1]
            sg = 1 if sd == "l" else -1
            w = front[stem]
            g = (list(stand["feet"].get(q, [])) + [0] * 4)[:4]
            h = {"fore": (1.5, 25.0, 1.0, 46), "mida": (2.6, 9.0, 2.5, 26), "midb": (.6, 0, -.6, 0), "hind": (1.0, 0, -1.6, 0)}[stem]
            s_ = max(0.0, min(1.0, up))
            v = [g[c] * (1 - s_) + h[c] * (sg if c == 0 else 1) * s_ for c in range(4)]
            if sd == "r":                                              # this side gives: the feet slide out from under him
                a = at([(.95 + w, 0), (1.5 + w, 1, "in")], t)
                v[0] -= 3.4 * a
                d = {"fore": (9.4, -5.0, 4.0, 30), "mida": (9.0, -7.5, -1.5, 14), "midb": (9.6, -6.2, -4.0, 24), "hind": (8.6, -4.0, -6.5, 8)}[stem]
            else:                                                      # and these are left in the air, and close
                d = {"fore": (-9.0, -2.0, -4.5, 60), "mida": (-12.6, -2.6, 2.4, 34), "midb": (-10.0, -4.0, -3.0, 66), "hind": (-7.6, -5.0, -6.4, 30)}[stem]
            kick = at([(1.7 + w, 0), (1.95 + w, 1, "out"), (2.45 + w, 0, "in")], t) * (1 if sd == "l" else 0)
            d = (d[0] + 4.5 * kick, d[1] - 1.5 * kick, d[2] + (2.5 if stem in ("fore", "midb") else -2.5) * kick, d[3] - 30 * kick)
            fs[q] = [x * (1 - att) + y * att for x, y in zip(v, d)]
        key = {"t": t / FALL, "pose": p, "feet": fs, "attach": att}
        if att < 1:
            feet_ = {q: list(v) for q, v in fs.items()}
            if att == 0:
                _in_reach(f.g.mo, p, feet_, .985)
                key["feet"] = feet_
            f.drop(key, trunk, -.01, only_up=True)
        if att > .5:
            y = p["body"][4]
            f.drop(key, trunk, -.02)
            p["body"][4] = y + (p["body"][4] - y) * at([(1.62, 0), (1.92, 1, "soft")], t)
        flat_ = at([(1.7, 0), (1.98, 1, "in")], t)                     # the old sword in his haunch lies down along the hide
        p["oldsword"] = [0.0, 0.0, -44 * flat_, 0.0, 0.0, 0.0]
        if att > 0:
            f.lift_legs(key)
        if t > 1.5:
            for _ in range(2 if t > 2.5 else 1):
                f.lay(key, neck, both=t > 2.5, ch=1)
            for _ in range(24):                                        # lids and brow and crest are not under it either
                if f.low(key, f.under("head")) > -.02:
                    break
                p["neck1"][1] += 1.2
                p["neck2"][1] += .6
        f.lay(key, tails, both=t > 3.4, reach=60, ch=1 if roll > 60 else 0)
        keys.append(key)
    for _ in range(3):                                                 # the floor was asked at each moment by itself: joints and feet flow from one to the next
        was = copy.deepcopy(keys)
        for i in range(1, n - 1):
            if 1.2 < FALL * keys[i]["t"] < 3.3:
                for part, names in (("pose", tails), ("feet", list(f.legs))):
                    for b in names:
                        keys[i][part][b] = [(x + 2 * y + z) / 4 for x, y, z in zip(was[i - 1][part][b], was[i][part][b], was[i + 1][part][b])]
    f.keys = keys
    f.soften(30.0)
    under = trunk + f.ids("tail*")
    for _ in range(3):                                                 # and nothing is in the floor between two of them
        for a, b in zip(keys, keys[1:]):
            if FALL * a["t"] < 1.3:
                continue
            for u in (0, .5):
                q = {"pose": {c: [x + (y - x) * u for x, y in zip(a["pose"][c], b["pose"][c])] for c in a["pose"]}, "feet": {c: [x + (y - x) * u for x, y in zip(a["feet"][c], b["feet"][c])] for c in a["feet"]}, "attach": a["attach"] + (b["attach"] - a["attach"]) * u}
                lift = -.05 - f.low(q, under)
                if lift > 0:
                    for k_ in (a, b) if u else (a,):
                        k_["pose"]["body"][4] += min(lift, .25) * 16 / f.size
    return f._write(FALL)


@end_of("boss_basilisk")
def _the_eyes_are_stone(spec, clip, A):
    """It goes over and lies on its side, the grey lids half shut. The lower eye stays so; the other opens once more, and there is stone behind it."""
    tr = lambda u, a, b: (lambda w: w * w * (3 - 2 * w))(max(0.0, min(1.0, (u - a) / (b - a))))      # noqa: E731
    clip.update(_over(spec))
    n = len(clip["keys"]) - 1
    for i, q in enumerate(clip["keys"]):
        u = i / n
        o = lerp(.36, .10, tr(u, 0, .16)) + .62 * tr(u, .3, .6)        # wide open once, as it rears
        q["pose"].update({b: list(v) for b, v in lids(lerp(o, 1.0, tr(u, .5, .7)), 1, left=(o, 1)).items()})
    A.mo.spec["clips"]["_"] = clip
    A.fell = FALL
    spec["falls"] = [[r(1.40 / FALL, 3), .6, .9], [r(1.98 / FALL, 3), 1.0, 0.0], [r(2.56 / FALL, 3), .5, 2.0], [r(3.30 / FALL, 3), .45, -3.6]]
    A.mo = pm.Motion(A.spec)
    A.last = clip["keys"][-1]
    out = np.array([-2.3, .10, 1.0])                                   # snapped by his weight, it slides out from under him and lies on the floor
    A.roll("stonearm", [(1.86, None, None), (2.02, lambda p_: p_ * [1, 0, 1] + [-.45, .30, .1], {"yaw": 30, "lean": 20, "roll": 40}), (2.5, out, {"yaw": 75, "lean": 40, "roll": 60})], keys=[(q["t"] * FALL, q) for q in clip["keys"]])
    A.mo.spec["clips"]["_"] = clip
    A.last = clip["keys"][-1]
    A.M = A.mo.pose("_", 1.0)
    A.scene(3.4)
    for u, q in A.keys:
        left = lerp(.72, 1.0, tr(u, .14, .32)) - .86 * tr(u, .60, .90)
        q["pose"].update({b: list(v) for b, v in lids(1.0, 1.0, .7 * tr(u, .6, .9), stone=tr(u, .38, .50), left=(left, 1.0 if u < .45 else 0.0)).items()})
