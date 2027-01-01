"""The third three of the lords: the forge thrall, the obsidian warden and the deep serpent."""
from lord_kit import *                                              # noqa: F401,F403
from monsters_lords import end_of, leaves, lord_clips, own_shape, ring_of
import copy
import falls

SPECIES = {}


def lord(f):
    SPECIES[f.__name__] = f
    return f


# ------------------------------------------------------------------ the forge thrall

LINKS, LONG = 5, 4.3                                                  # so many joints of chain between the fist and the anvil, voxels each
RING = (0, 3.0, -4.4)                                                 # where it is made fast on the anvil


@lord
def boss_forge_thrall():
    k = Kit("boss_forge_thrall", "The forge thrall: a giant sold to a hold so long ago that the hold has forgotten it. An iron collar, a chain from the collar round its arm, and at the end of the chain the anvil it was given to mind. One eye is white from the fire. The anvil has never been let go cold.", .5, 1.2)
    H = 45.0
    biped(k, H=H, hip=.36, sh=8.2, shy=.70, fore=(4.0, 7.6), chest=(7.0, 5.0), waist=(5.3, 4.2), hips=(5.0, 3.8), belly=(5.7, 4.9, .9), head=(2.75, 3.1, 3.0), neck_y=H * .735, head_y=H * .80, arm=.42, thick=1.55, splay=1.25, hipx=3.1,
          hand=2.1, fingers=4, claw=.4, grip=False, foot=(1.8, 3.3, .95), foot_mat="hide", arm_r=(1.12, .90, 1.24, .84), leg_r=(1.32, .98, 1.08, .84), round=.46, trouser="hose")
    std_mats(k, skin="#8a5f49", deep="#4a2f26", light="#b58a6c", inner="#8d4a3e", eye="#d08a35", pupil="#1c0f08", soot="#241c19", burn="#a85a48", scar="#c99c86", iron="#4a484a", iron_deep="#2b2a2d", iron_lite="#77777c", rust="#6e4226", hide="#3f2c1e", hide_deep="#251911", hose="#38302a", hose_deep="#211c19",
             ember="#ff7a22", tooth="#b9a67c", blind="#d9d6cc", hair="#2a211c")
    for m, kd, f in (("iron", "metal", dict(grain=.14, edge=.12)), ("hide", "leather", dict(grain=.16)), ("hose", "cloth", {}), ("ember", "ember", dict(grain=0, top=0, under=0, edge=0)), ("hair", "hair", dict(grain=.2)), ("blind", "eye", dict(grain=0, top=0, under=0, edge=0))):
        k.mat(m, kd, **f)
    face(k, crown=.72, nose="bulb", nose_size=(.72, .62), ear="round", eye=(.44, .05, .13, .10), jaw=(1.02, .52, 1.06), brow=(.98, .26, .18), cheek=1.06, front=.90)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    ank, kn = g["ank"], g["knee"]
    one_hand(k, ["finger*", "palm_l", "thumb_l", "claw*"])
    k.parts = [p for p in k.parts if not p["name"].startswith(("claw", "rgt_claw"))]
    for sd in "lr":
        fingers_that_open(k, sd)
    # one eye is white
    for p in list(k.parts):
        if p["name"].startswith("eye"):
            one_hand(k, [p["name"]])
    for p in k.parts:
        if p["name"].startswith("rgt_eye"):
            p["mat"] = "blind"
    # a back that has carried: one mass from the neck over both shoulders
    k.slices("yoke", "skin", "chest", [(sy + 4.0, 0, fs - .4, 3.0, 2.9), (sy + 2.2, 0, fs - .8, 6.4, 3.8), (sy - .4, 0, fs - .7, 8.7, 4.4), (sy - 3.6, 0, fs - .6, 8.2, 4.6), (sy - 6.4, 0, fs - .4, 6.6, 4.4)], c=1.6, smooth=2)
    # the collar, and the chain from it: over the shoulder, round the arm, into the fist
    ny = g["neck_y"]
    k.slices("collar", "iron", "neck", [(ny + 1.7, 0, fs + .7, 3.5, 3.4), (ny - .5, 0, fs + .5, 3.75, 3.6)], c=1.4, two_sided=True, caps=[False, False])
    for i, a in enumerate((0, 2.3, -2.3)):
        k.block("collarbolt%d" % i, "iron", "neck", [math.sin(a) * 3.7, ny + .6, fs + .6 + math.cos(a) * 3.55], (.9, .9, .7), rot=[0, math.degrees(a), 0], c=.25, lopsided=True)
    n_link = [0]

    def link(bone, at, way, flat=False, s=1.0):
        """One link: an oval of iron, `way` along the chain."""
        d = np.array(way, float)
        d /= np.linalg.norm(d)
        w = np.cross(d, [0, 0, 1] if abs(d[2]) < .8 else [1, 0, 0])
        w /= np.linalg.norm(w)
        if flat:
            w = np.cross(d, w)
        n = np.cross(d, w)
        pts = []
        for i in range(7):
            t = math.tau * i / 6
            p = np.array(at) + d * math.cos(t) * 1.62 * s + w * math.sin(t) * .92 * s
            pts.append([*(r(x, 3) for x in p), .30 * s, .34 * s])
        k.tube("link%d" % n_link[0], "iron", bone, pts, up=[r(x, 3) for x in n], lopsided=True, caps=[False, False])
        n_link[0] += 1

    def run(bone, pts, step=2.05):
        """Links along a way."""
        pts = [np.array(p, float) for p in pts]
        L = [float(np.linalg.norm(b - a)) for a, b in zip(pts, pts[1:])]
        whole, m = sum(L), max(1, round(sum(L) / step))
        for i in range(m):
            s = whole * (i + .5) / m
            j = 0
            while j < len(L) - 1 and s > L[j]:
                s -= L[j]
                j += 1
            link(bone, pts[j] + (pts[j + 1] - pts[j]) * s / L[j], pts[j + 1] - pts[j], i % 2 == 1)
    run("chest", [(-1.6, ny - .8, fs + 4.2), (-4.2, sy + 1.6, fs + 4.1), (-7.2, sy + 3.3, fs + .4), (-7.6, sy + 1.6, fs - 4.4)])
    ua, fa = g["ua"], g["fa"]
    way = []
    for i in range(9):                                                # one and a half times round the upper arm
        t, a = i / 8, math.pi + i * 1.18
        x, y, z = [lerp(p, q, .30 + .50 * t) for p, q in zip((ax, ay, az), (ex, ey, ez))]
        way.append((-x + math.sin(a) * (ua * 1.12 + .3), y, z + math.cos(a) * (ua * 1.18 + .3)))
    run("upper_arm_r", way)
    way = []
    for i in range(10):
        t, a = i / 9, .6 + i * 1.12
        x, y, z = [lerp(p, q, .22 + .66 * t) for p, q in zip((ex, ey, ez), (wx, wyy, wz))]
        q = lerp(1.14, .92, t)
        way.append((-x + math.sin(a) * (fa * q + .3), y, z + math.cos(a) * (fa * q + .3)))
    run("lower_arm_r", way)
    # what runs out of the fist: joints of two links, and the anvil
    gx, gy, gz = -g["grip"][0], g["grip"][1], g["grip"][2]
    for i in range(LINKS):
        b = "chain%d" % i
        k.bone(b, [gx, gy, gz], "hand_r")
        link(b, (gx, gy + LONG * .25, gz), (0, 1, 0), False, 1.08)
        link(b, (gx, gy - LONG * .25, gz), (0, 1, 0), True, 1.08)
    A = "anvil"
    k.bone(A, [gx, gy, gz], "hand_r")
    c = lambda x, y, z: [gx + x, gy + y, gz + z]      # noqa: E731
    k.block("anvilfoot", "iron", A, c(0, -2.5, 0), (3.1, .95, 4.1), c=.6, lopsided=True)
    k.block("anvilwaist", "iron", A, c(0, -.7, 0), (1.75, 1.4, 2.5), c=.5, lopsided=True)
    k.block("anvilbody", "iron", A, c(0, 1.6, -.4), (2.45, 1.5, 4.7), c=.45, lopsided=True)
    k.tube("anvilhorn", "iron", A, [c(0, 1.7, 4.1) + [2.0, 1.3], c(0, 1.9, 6.4) + [1.45, .95], c(0, 2.25, 8.6) + [.7, .55], c(0, 2.45, 9.8) + [.12, .12]], smooth=2, lopsided=True)
    k.block("anvilheel", "iron", A, c(0, 2.0, -5.8), (2.0, 1.0, 1.3), c=.3, lopsided=True)
    k.block("anvilface", "ember", A, c(0, 3.12, -.9), (2.1, .16, 5.0), loose=[.02, .5], lopsided=True)      # never let go cold: it still glows where it is struck
    for i, (y, z, w) in enumerate(((2.0, 2.0, 1.9), (1.0, -3.2, 1.3), (1.4, -.8, 1.0))):
        k.block("anvilglow%d" % i, "ember", A, c(0, y, z), (2.52, .13, w), rot=[(12, -20, 8)[i], 0, 0], loose=[.3 + .2 * i] * 2, lopsided=True)
    k.block("anvilring", "iron", A, c(*RING), (.8, .8, .5), c=.25, lopsided=True)
    k.tint("iron_deep", .8, ["anvil*"], spots={"scale": 1.8, "min": .5, "seed": 4})
    k.tint("iron_lite", .8, ["anvilbody", "anvilheel", "anvilhorn", "anvilfoot"], n=[0, 1, 0], nmin=.6, spots={"scale": 1.0, "min": .42, "seed": 9})
    k.tint("rust", .6, ["anvilfoot", "anvilwaist", "link*", "collar"], spots={"scale": 1.1, "min": .6, "seed": 12})
    k.tint("iron_lite", .5, ["link*", "collar"], spots={"scale": .5, "min": .62, "seed": 14})
    # the apron: burnt through in a hundred places, and some of them still go
    k.bone("sway", [0, hip + 2.0, .6], "body")
    skirt(k, "apron", "hide", "sway", hip + 3.4, 5.6, 5.5, 4.6, 6.4, 5.6, z0=.5, z1=.9, hem=.2)
    k.cut(["apron"], z=[-99, -1.2])
    k.slices("bib", "hide", "chest", [(cy + 3.2, 0, fs + 1.0, 4.0, 4.9), (cy - 1.0, 0, fs * .6 + .5, 5.4, 5.0), (wy, 0, 1.0, 5.9, 5.4, {"bone": "spine"}), (wy - 2.4, 0, 1.0, 5.95, 5.4, {"bone": "spine"}), (hip + 2.4, 0, .7, 5.7, 4.9, {"bone": "body"})], c=1.4, two_sided=True, caps=[False, False], smooth=2)
    k.cut(["bib"], z=[-99, 1.4])
    k.cut(["bib", "apron"], spots={"scale": 1.2, "min": .78, "seed": 6, "kind": "cells"})
    k.tint("hide_deep", .8, ["bib", "apron"], spots={"scale": 1.7, "min": .48, "seed": 8})
    k.tint("soot", .8, ["bib", "apron"], spots={"scale": 1.3, "min": .60, "seed": 18})
    for x, n in ((3.3, "a"), (-3.3, "b")):
        k.tube("strap_" + n, "hide", "chest", [[x, cy + 3.0, fs + 5.6, .55, .18], [x * 1.08, sy + 2.9, fs + 2.4, .55, .18], [x * .9, sy + 2.6, fs - 3.4, .55, .18], [x * .5, cy, -4.6, .55, .18]], up=[0, 0, 1], lopsided=True)
    k.tube("belt", "hide", "body", [[math.sin(math.tau * i / 10) * 5.75, hip + 2.6, .5 + math.cos(math.tau * i / 10) * 4.9, .28, .75] for i in range(11)], up=[0, 1, 0], lopsided=True)
    # tongs it is not allowed to use, and a row of notches it has cut for the years
    k.tube("tongs_a", "iron", "body", [[5.6, hip + 2.8, 1.6, .3, .3], [6.3, hip - 1.0, 1.9, .28, .28], [6.1, hip - 4.4, 1.4, .3, .3], [6.6, hip - 6.0, 1.9, .34, .34]], lopsided=True)
    k.tube("tongs_b", "iron", "body", [[6.0, hip + 2.8, .6, .3, .3], [5.9, hip - 1.0, 1.3, .28, .28], [6.5, hip - 4.4, 1.6, .3, .3], [6.2, hip - 6.0, .7, .34, .34]], lopsided=True)
    # the brand on its breast: the mark of the hold, a bar and three strokes, and it has not healed either
    zb = fs + g["cd"] + .5
    for i, (x, y, w, h, rz) in enumerate(((0, sy + .1, 1.5, .16, 0), (-.95, sy - 1.0, .13, .8, 10), (0, sy - 1.15, .13, .95, 0), (.95, sy - 1.0, .13, .8, -10))):
        k.block("brand%d" % i, "ember", "chest", [x, y, zb - .02 * i], (w, h, .16), rot=[-14, 0, rz], loose=[.1, .1], lopsided=True)
    # skin: soot to the elbows, burns, scars of the yoke
    k.tint("deep", .55, ["torso", "yoke", "arm_*", "skull", "neck"], spots={"scale": 2.4, "min": .56, "seed": 5})
    k.tint("light", .45, ["torso", "yoke", "arm_*"], n=[0, .7, .5], nmin=.45, spots={"scale": 1.8, "min": .42, "seed": 25})
    k.tint("soot", .85, ["arm_*"], y=[-9, ey - .6], soft=5.0, spots={"scale": 1.1, "min": .30, "seed": 3})
    k.tint("soot", .8, ["open*", "tip*", "palm*", "thumb*", "rgt_palm", "rgt_thumb"], spots={"scale": .8, "min": .28, "seed": 23})
    k.tint("soot", .6, ["skull", "brow", "jaw"], spots={"scale": 1.2, "min": .55, "seed": 13})
    k.tint("burn", .75, ["arm_*", "torso", "yoke", "skull"], spots={"scale": 1.5, "min": .72, "seed": 41})
    k.tint("scar", .75, ["yoke", "torso", "arm_*"], spots={"scale": .8, "min": .74, "seed": 31, "stretch": [2.6, .35, 1]})
    k.tint("burn", .8, ["skull", "cheek*", "brow"], x=[-9, -.8], spots={"scale": 1.2, "min": .36, "seed": 7})
    k.tint("hose_deep", .7, ["leg_*"], y=[ank, hip], spots={"scale": 1.0, "min": .5, "seed": 4, "stretch": [.6, 1.2, .6]})
    k.tint("hide_deep", .7, ["foot_*"], spots={"scale": .9, "min": .5, "seed": 2})
    k.coats = {"thrall": {}}
    leaves(k, ["tongs_*"], "body", [6.1, hip - 2.0, 1.5])
    k.look = {"rim": .32, "eye_shine": .7, "glow_energy": 2.2, "hot_peak": .8}
    k.extra.update(grand=True, hot=["rear", "strike", "rear2", "strike2", "feint", "signature"])
    k.life["points"]["weapon_r"] = {"bone": "hand_r", "at": [r(gx), r(gy), r(gz)]}
    k.life["points"].setdefault("weapon_l", {"bone": "hand_l", "at": [r(-gx), r(gy), r(gz)]})
    _thrall_clips(k)
    return k


def chain_way(F, E, floor=.75, size=1.0):
    """Points and ways of the joints of the chain between the fist and the anvil: straight if it is drawn out, else it hangs."""
    F, E = np.array(F, float), np.array(E, float)
    whole, floor = LINKS * LONG * size, floor * size

    def line(s, m=24):
        t = np.linspace(0, 1, m + 1)[:, None]
        p = F + (E - F) * t - np.array([0, 4 * s, 0]) * t * (1 - t)
        p[:, 1] = np.maximum(p[:, 1], floor)
        return p
    s = 0.0
    while s < 40 and np.linalg.norm(np.diff(line(s), axis=0), axis=1).sum() < whole:
        s += .5
    p = line(s)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    out = []
    for i in range(LINKS):
        u = [np.array([np.interp(L[-1] * (i + q) / LINKS, L, p[:, c]) for c in range(3)]) for q in (.08, .5, .92)]
        out.append((u[1], u[2] - u[0]))
    return out, float(np.linalg.norm(E - F)) - whole


def chain_pose(q, M, names, loc, F, C, turn_, near, size=1.0, line=None):
    """The turns of the chain's joints and of the anvil in a key: its middle at `C`, turned by `turn_` (a matrix), voxels in the world."""
    h = names.index("hand_r")
    Rp, op = M[h][:, :3] / size, M[h][:, 3] * 16
    E = np.array(C, float) + turn_ @ np.array(RING, float) * size
    rows, over = (line, 0.0) if line else chain_way(F, E, size=size)
    for i, (p, d) in enumerate(rows):
        y = -d / np.linalg.norm(d)
        x = np.cross(y, [0, 0, 1])
        x = np.cross(y, [1, 0, 0]) if np.linalg.norm(x) < .3 else x
        x /= np.linalg.norm(x)
        R = np.stack([x, y, np.cross(x, y)], 1)
        n = "chain%d" % i
        near[n] = falls.eul(Rp.T @ R, near.get(n, (0, 0, 0)))
        off = Rp.T @ (p - op) / size - np.array(loc[names.index(n)])
        q["pose"][n] = [r(v, 1) for v in near[n]] + [r(v, 2) for v in off]
    near["anvil"] = falls.eul(Rp.T @ turn_, near.get("anvil", (0, 0, 0)))
    off = Rp.T @ (np.array(C, float) - op) / size - np.array(loc[names.index("anvil")])
    q["pose"]["anvil"] = [r(v, 1) for v in near["anvil"]] + [r(v, 2) for v in off]
    return over


def _thrall_clips(k):
    u, P = k.u, Poser(k)
    keys_ = P.keys

    def keys(name, moments):
        """As Poser.keys, and "A" where the anvil is, "T" how it is turned; the chain finds its way between."""
        for m in moments:
            p = m["pose"] = dict(m["pose"])
            for sd, d in (("r", 1.0), ("l", .45)):
                for b, v in fist(sd, m.get("H" + sd, d)).items():
                    p[b] = v
        rows, near = keys_(name, [{a: b for a, b in m.items() if a not in ("A", "T", "Hr", "Hl")} for m in moments]), {}
        for q, m in zip(rows, moments):
            M = P.M(q["pose"], q.get("feet"), q.get("attach", 0))
            over = chain_pose(q, M, P.names, P.mo.loc, P.fist_at(M, "r"), m["A"], falls.rot(m.get("T", (0, 0, 0))), near)
            if over > .6:
                P.bad.append("%s @%.2f the chain is %.1f too short" % (name, m["t"], over))
        return rows
    P.keys = keys
    low = 3.45                                                        # the anvil's middle when it stands on the floor
    gf = {"leg_l": [1.0, 0, 2.6], "leg_r": [-1.0, 0, -2.4]}
    stand = {"pose": {"body": [8, 6, 0, 0, -1.4 * u, 0], "spine": [6, 2, 0], "chest": [10, -4, -4], "head": [-20, -4, 3]}, "feet": gf, "R": (-14.0, 13.0, 8.0), "L": (13.0, 11.0, 8.5), "A": (-17.0, low, 1.0), "T": (0, 24, 0)}
    osc = [{"bone": "chest", "ch": "rx", "amp": 1.0, "at": .1}, {"bone": "head", "ch": "ry", "amp": 6, "at": .35}, {"bone": "upper_arm_l", "ch": "rx", "amp": 2.5, "at": .3}, {"bone": "jaw", "ch": "rx", "amp": 2, "at": .2}]
    drag = dict({q: v for q, v in stand.items() if q != "feet"}, pose=mix(stand["pose"], {"body": [4, -6, 0], "chest": [2, -10, -4]}), R=(-13.0, 13.5, -2.0), A=(-15.5, low, -17.0), T=(0, 188, 0))
    lord_clips(k, P, stand, drag, osc, 4.8, stride=1.15, run=2.1, duty=.64)
    for n in ("walk", "run"):                                         # it draws the anvil after it: that arm does not swing, and what is on the floor stays there
        k.clips[n]["osc"] = [dict(o, amp=r(o["amp"] * .35)) if o["bone"] in ("body", "chest") else o for o in k.clips[n]["osc"] if o["bone"] != "upper_arm_r"]
    # PARRY: the anvil over its head on both hands, the glowing face to him
    high = {"pose": {"body": [-5, 0, 0, 0, -3.0 * u, -1.2 * u], "spine": [-5, 0, 0], "chest": [-10, 0, 0], "head": [12, 0, 0], "jaw": [20, 0, 0]}, "feet": {"leg_l": [2.0, 0, 4.0], "leg_r": [-2.0, 0, -4.2]}, "R": (-4.4, 40.2, 1.6), "L": (4.4, 40.2, 1.6), "A": (0, 43.8, 1.8), "T": (66, 0, 0), "Hr": .1, "Hl": .1}
    high1 = dict(high, pose=mix(high["pose"], {"chest": [-3, 0, 0], "body": [-1, 0, 0, 0, .2 * u, -.5 * u]}), R=(-4.4, 40.4, -1.2), L=(4.4, 40.4, -1.2), A=(0, 44.0, -1.2))
    down = {"pose": {"body": [22, 0, 0, 0, -4.4 * u, 2.2 * u], "spine": [14, 0, 0], "chest": [20, 0, 0], "head": [-34, 0, 0], "jaw": [28, 0, 0]}, "feet": {"leg_l": [2.0, 0, 3.4], "leg_r": [-2.0, 0, 2.6]}, "R": (-4.0, 7.6, 24.5), "L": (4.0, 7.6, 24.5), "A": (0, low + .2, 26.5), "T": (4, 0, 0), "Hr": .2, "Hl": .2}
    lifting = dict(stand, pose=mix(stand["pose"], {"body": [12, 0, 0, 0, -3.0 * u, 0], "chest": [10, -6, 0], "head": [6, 0, 0]}), R=(-10.5, 12.0, 14.0), L=(-2.0, 11.0, 15.5), A=(-6.0, 9.0, 16.0), T=(20, 12, 0))
    P.once("rear", [dict(stand, t=0), dict(lifting, t=.26), dict(high, t=.60), dict(high, t=.82), dict(high1, t=1)], 1.15)
    P.once("strike", [dict(high1, t=0), dict(down, t=.32, R=(-4.2, 35.5, 18.5), L=(4.2, 35.5, 18.5), A=(0, 38.5, 21.0), T=(50, 0, 0), pose=mix(down["pose"], {"body": [-10, 0, 0, 0, 2 * u, 0], "chest": [-8, 0, 0]})), dict(down, t=LAND + .02), dict(down, t=.78), dict(stand, t=1)], .56)
    # NO PARRY: right down, turned away, the chain run out along the floor behind it to the anvil, both arms wide at its shoulders
    wide = {"pose": {"body": [14, -8, 0, 0, -5.8 * u, -.4 * u], "spine": [8, -2, 0], "chest": [12, -4, 0], "head": [-28, 14, 0], "jaw": [18, 0, 0]}, "feet": {"leg_l": [3.0, 0, 4.6], "leg_r": [-3.2, 0, -4.8]}, "R": (-22.5, 23.0, .5), "L": (25.5, 23.5, 3.0), "A": (-31.0, low, -6.5), "T": (0, 30, 0)}
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [2, -5, 0, 0, -.5 * u, 0]}), A=(-30.5, low, -8.5))
    front = {"pose": {"body": [14, 16, 0, 0, -4.8 * u, 1.0 * u], "spine": [8, 6, 0], "chest": [12, 14, 0], "head": [-26, -26, 0], "jaw": [28, 0, 0]}, "feet": {"leg_l": [2.6, 0, 3.0], "leg_r": [-2.8, 0, 1.0]}, "R": (-6.0, 15.0, 21.0), "L": (17.0, 20.0, -5.0), "A": (-7.0, 11.0, 41.0), "T": (0, 8, -40)}
    past = {"pose": {"body": [12, 40, 0, 0, -4.2 * u, .8 * u], "spine": [6, 12, 0], "chest": [8, 26, 0], "head": [-20, -56, 0], "jaw": [20, 0, 0]}, "feet": front["feet"], "R": (12.5, 15.0, 15.0), "L": (16.0, 17.0, -10.0), "A": (30.0, 9.0, 22.0), "T": (0, 80, -30)}
    P.once("rear2", [dict(stand, t=0), dict(stand, t=.22, pose=mix(stand["pose"], {"body": [0, -12, 0, 0, -1.6 * u, 0], "chest": [0, -10, 0]}), R=(-17.0, 16.0, 2.0), A=(-21.5, low, -5.0), T=(0, 40, 0)), dict(wide, t=.60), dict(wide, t=.82), dict(wide1, t=1)], 1.15)
    P.once("strike2", [dict(wide1, t=0), dict(wide, t=.24, pose=mix(wide["pose"], {"body": [0, 22, 0], "chest": [0, 12, 0]}), R=(-20.0, 18.5, 9.0), A=(-33.0, 9.5, 24.0), T=(0, 50, -30)), dict(front, t=LAND), dict(past, t=.72), dict(past, t=.84, R=(2.0, 13.0, 15.0), A=(13.0, low + 1.2, 27.0), T=(0, 60, 0)), dict(stand, t=1)], .72)
    # the false one: the anvil goes up on one hand; the other is on the chain already. It pulls it down, and round
    lie = {"pose": {"body": [-4, -10, 4, 0, -2.6 * u, -1.0 * u], "spine": [-4, 0, 2], "chest": [-10, -10, 6], "head": [10, 18, -8], "jaw": [10, 0, 0]}, "feet": high["feet"], "R": (-9.5, 40.0, 1.5), "L": (-1.0, 28.0, 12.5), "A": (-9.0, 43.8, 1.5), "T": (66, 0, 0), "Hr": .2, "Hl": 1}
    pull = dict(wide, pose=mix(wide["pose"], {"body": [-4, 12, 0, 0, 1.6 * u, 0]}), R=(-18.0, 30.0, 2.0), L=(8.0, 22.0, 13.0), A=(-25.0, 20.0, -2.0), T=(30, 20, 0), Hl=1)
    P.once("feint", [dict(stand, t=0), dict(lifting, t=.14), dict(lie, t=.34), dict(lie, t=.44), dict(pull, t=.58), dict(wide, t=.72), dict(wide, t=.88), dict(wide1, t=1)], 2.0)
    # ... and from the start it is one arm's work: the anvil comes up at his side, not before him
    hoist = dict(lie, pose={"body": [7, -8, 2, 0, -2.4 * u, -.2 * u], "spine": [2, -2, 1], "chest": [5, -10, 3], "head": [-4, 14, -4], "jaw": [6, 0, 0]}, feet=stand["feet"], R=(-15.5, 18.5, 10.0), L=(-3.0, 14.5, 15.0), A=(-16.0, 22.0, 11.0), T=(40, 0, 0))
    own_shape(P, k, [dict(hoist, t=.16), dict(lie, t=.34), dict(lie, t=.44)], .58, dict(pull, t=.58))
    k.extra["feint"] = {"turn": .44, "end": 1.0, "hit": "strike2"}
    # the plain blow: the free fist, the elbow drawn straight back
    cock = dict(stand, pose=mix(stand["pose"], {"body": [0, 26, 0, 0, -.8 * u, -1.0 * u], "spine": [0, 6, 0], "chest": [0, 14, 0], "head": [2, -40, 0]}), L=(13.0, 20.0, -9.0), R=(-13.0, 15.0, 9.0))
    punch = dict(stand, pose=mix(stand["pose"], {"body": [6, -18, 0, 0, -1.6 * u, 2.0 * u], "spine": [0, -6, 0], "chest": [2, -16, 0], "head": [-8, 34, 0], "jaw": [22, 0, 0]}), Hl=1, L=(2.0, 21.5, 28.0), R=(-15.5, 14.0, 1.0), feet={"leg_l": [1.2, 0, 4.0], "leg_r": [-1.4, 0, -3.4]})
    P.once("blow", [dict(stand, t=0), dict(cock, t=.32), dict(cock, t=.5), dict(punch, t=.5 + LAND / 2), dict(punch, t=.87), dict(stand, t=1)], 1.4)
    P.once("hurt", [dict(stand, t=0), dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-8, 8, 4, 0, -.4 * u, -1.0 * u], "chest": [-12, 10, 6], "head": [-6, -18, 10], "jaw": [26, 0, 0]}), L=(15.0, 15.0, 5.0)), dict(stand, t=1)], .36)
    # staggered: the weight takes it with it; down on one knee over the anvil, both hands on it
    back = dict(stand, pose={"body": [-14, 12, 8, 0, -1.8 * u, -3.0 * u], "chest": [-16, 10, 8], "head": [-20, -10, 14], "jaw": [32, 0, 0]}, feet={"leg_l": [2.0, 0, 1.0], "leg_r": [-2.0, 0, -7.0]}, R=(-19.0, 17.0, 3.0), L=(22.0, 28.0, 4.0), A=(-18.5, low, 3.0))
    knee = {"pose": {"body": [22, -8, 0, 0, -8.0 * u, 0], "spine": [12, 0, 0], "chest": [16, -6, -4], "head": [16, 6, -6], "jaw": [24, 0, 0]}, "feet": {"leg_l": [2.0, 0, 6.0], "leg_r": [-1.0, 0, -7.0, 48]}, "R": (-9.5, 8.2, 18.0), "L": (-1.5, 8.2, 19.0), "A": (-6.0, low, 19.0), "T": (0, 80, 0)}
    P.once("reel", [dict(stand, t=0), dict(back, t=.14), dict(knee, t=.36, A=(-10.0, low, 14.0), T=(0, 50, 0)), dict(knee, t=.55, pose=mix(knee["pose"], {"chest": [4, 0, 0], "head": [8, 0, 6]})), dict(knee, t=.74), dict(stand, t=1)], 2.0)
    # at rest: it sits with the anvil between its knees and its forehead almost on it: that is the warm place
    sat = {"pose": {"body": [16, 0, 0, 0, -k.geo["hip"] * .74, -3.0 * u], "spine": [20, 0, 0], "chest": [20, 0, 0], "head": [14, 0, 6]}, "feet": {"leg_l": [3.6, 0, 9.0], "leg_r": [-3.6, 0, 9.0]}, "R": (-8.0, 7.6, 12.5), "L": (8.0, 7.6, 12.5), "A": (0, low, 13.5), "T": (0, 90, 0)}
    p, f = P.held(sat)
    k.loop("rest", p, [{"bone": "head", "ch": "rx", "amp": 2.0}, {"bone": "jaw", "ch": "rx", "amp": 4, "at": .2}], 5.5, feet=f)
    # seen: the head comes up; it stands, and tears at the chain until the anvil jumps
    up = dict(stand, pose=mix(stand["pose"], {"body": [-6, 0, 0], "chest": [-6, 0, 0], "head": [-8, 0, 0], "jaw": [36, 0, 0]}))
    tug = dict(up, pose=mix(up["pose"], {"body": [-10, 14, 0, 0, -.8 * u, -1.6 * u], "chest": [-8, 14, 0]}), R=(-6.0, 26.0, 7.0), Hl=1, L=(1.0, 21.0, 11.0), A=(-15.0, low + 3.0, 4.5), T=(-14, 24, 10))
    P.once("signature", [dict(sat, t=0), dict(sat, t=.10, pose=mix(sat["pose"], {"head": [-46, 0, -6]})), dict(stand, t=.30), dict(tug, t=.40), dict(up, t=.48, A=(-15.0, low, 4.5)), dict(tug, t=.58), dict(up, t=.66, A=(-15.0, low, 4.5)), dict(up, t=.86, pose=mix(up["pose"], {"head": [0, -12, 0]}), A=(-16.0, low, 3.0)), dict(stand, t=1)], 3.8)
    P.once("notice", [dict(stand, t=0), dict(tug, t=.28), dict(up, t=.44, A=(-15.0, low, 4.5)), dict(up, t=.76, A=(-16.0, low, 3.0)), dict(stand, t=1)], 1.6)
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


@end_of("boss_forge_thrall")
def _chain_runs_out(spec, clip, A):
    """The anvil stays where it stood; the giant falls away from it as far as the chain lets it. Then the hand opens, and
    the chain runs out of it link by link, and the last of it is the anvil: it goes over on its side."""
    A.drape(["sway"], .45, .85)
    A.scene(2.4)
    names, size, h = A.names, A.size, A.names.index("hand_r")
    grip = (np.array(spec["life"]["points"]["weapon_r"]["at"], float) - A.mo.bones[h][2]) / 16
    keys = [(q["t"], q) for q in clip["keys"] + A.done]
    end = A.share
    span = lambda t, a, b: max(0.0, min(1.0, (t - a) / (b - a)))      # noqa: E731
    C, T0 = np.array((-17.0, 3.45, 1.0)) * size, falls.rot((0, 24, 0))
    edge, near, lay = np.array((3.1, -3.45, 0)) * size, {}, None
    foot = C + T0 @ edge
    for t, q in keys:
        w = span(t, end + .02, end + .10)
        for b, v in fist("r", 1.0 - .85 * w).items():
            q["pose"][b] = v
        A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
        M = A.mo.pose("_", 0)
        F = (M[h][:, :3] @ grip + M[h][:, 3]) * 16
        over = span(t, end + .74 * (1 - end), end + .92 * (1 - end))
        a = 90 * over * over - 7 * math.sin(math.pi * span(t, end + .92 * (1 - end), 1.0))
        turn_ = T0 @ falls.rot((0, 0, -a))
        rows, far = chain_way(F, C + T0 @ np.array(RING, float) * size, size=size)
        if t <= end and far > 0:                                      # as far as the chain is long; then the anvil comes after
            d = (F - C) * [1, 0, 1]
            C = C + d / np.linalg.norm(d) * far
            foot = C + T0 @ edge
        at_ = foot - turn_ @ edge
        run = span(t, end + .06 * (1 - end), end + .72 * (1 - end))
        if run > 0:                                                   # what has run out lies in a heap by the anvil, one joint after the other
            E = C + T0 @ np.array(RING, float) * size
            if lay is None:
                rng = np.random.RandomState(5)
                away = (F - E) * [1, 0, 1]
                away /= np.linalg.norm(away)
                side_ = np.array([away[2], 0, -away[0]])
                lay = [(E * [1, 0, 1] + away * size * (2.6 + 3.1 * i) + side_ * size * (2.2 if i % 2 else -2.0) + [0, (.8 + .25 * (i % 2)) * size, 0], away * .75 + side_ * (.9 if i % 2 else -.9) + rng.uniform(-.1, .1, 3) * [1, 0, 1]) for i in range(LINKS)][::-1]
            new = []
            for i, ((p, d), (p1, d1)) in enumerate(zip(rows, lay)):
                j = LINKS - 1 - i                                     # the one nearest the hand goes last
                z = span(run, .16 * j, .16 * j + .30)
                z = z * z
                d = d / np.linalg.norm(d)
                d1 = d1 / np.linalg.norm(d1) * (1 if d @ d1 >= 0 else -1)
                new.append((p + (p1 - p) * z + [0, 0, 0], d + (d1 - d) * z))
            rows = new
        chain_pose(q, M, names, A.mo.loc, F, at_, turn_, near, size=size, line=rows)


# ------------------------------------------------------------------ the obsidian warden

@lord
def boss_obsidian_warden():
    k = Kit("boss_obsidian_warden", "The obsidian warden: a gaoler knapped out of black glass, with no face but a seam and a keyhole where its heart would be. There is one light in it, and it goes where it is needed: the plates of an arm open, and the arm that shines is the arm that strikes. Set to keep a door until a word is said. The word is lost.", .5)
    H = 45.0
    biped(k, H=H, hip=.47, sh=6.2, shy=.755, fore=(.6, 1.4), chest=(4.4, 2.9), waist=(2.5, 2.1), hips=(3.0, 2.3), head=(1.9, 3.0, 2.2), neck_y=H * .79, head_y=H * .875, arm=.36, thick=1.0, splay=.9, hipx=2.1, hand=1.3, fingers=4, foot=(1.1, 2.6, .7))
    k.parts, k.paint = [], []
    k.colors.update({"glass": "#17151b", "glass_deep": "#08070a", "glass_pale": "#5e5a6d", "glass_brown": "#33211d", "fire": "#ff6a1c", "slate": "#3a3a40", "slate_deep": "#222226"})
    k.mat("glass", "chitin", grain=.05, top=.20, under=.2, edge=.34)      # a pale line runs along every edge of it
    k.mat("fire", "ember", grain=0, top=0, under=0, edge=0)
    k.mat("slate", "matte", grain=.12)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    kn, ank, hx = g["knee"], g["ank"], g["hx"]

    def shard(name, bone, p0, p1, p2, w, h, up=(0, 0, 1), mat="glass", **kw):
        """A struck blade: thick in the middle, an edge all round, a point at one end."""
        k.tube(name, mat, bone, [list(p0) + [w * .62, h * .7], list(p1) + [w, h], list(p2) + [.06, .05]], up=list(up), **kw)
    # the trunk: a wedge, few and large faces
    k.slices("trunk", "glass", "chest", [(g["neck_y"] + .2, 0, fs, 1.5, 1.5), (sy + 1.4, 0, fs - .1, 4.6, 2.9), (sy - 2.4, 0, fs + .1, 5.4, 3.6), (cy - .6, 0, fs * .5, 3.9, 3.0), (wy + .3, 0, 0, 2.5, 2.0, {"bone": "spine"}), (wy - 1.4, 0, 0, 2.4, 1.9, {"bone": "spine"}), (hip + 1.4, 0, 0, 3.2, 2.4, {"bone": "body"}), (hip - 1.6, 0, 0, 2.2, 1.8, {"bone": "body"})], c=1.3)
    # the keyhole, sunk between four plates; what is in it is there always
    zf = fs + 3.55
    ky = cy + 1.9
    k.block("key_round", "fire", "chest", [0, ky + 1.1, zf - .15], (.85, .85, .5), c=.42, loose=[.0, .0])
    k.block("key_slot", "fire", "chest", [0, ky - .9, zf - .2], (.62, 1.35, .5), taper=.62, rot=[0, 0, 180], loose=[.1, .1])
    for i, (x0, y0, x1, y1, x2, y2, w) in enumerate(((3.9, 5.6, 2.6, 2.6, 1.15, -.6, 1.6), (4.6, 2.2, 3.0, -1.0, 1.0, -4.6, 1.5), (3.4, -1.8, 2.0, -4.6, .3, -8.2, 1.3))):
        shard("breast%d_l" % i, "chest" if i < 2 else "spine", (x0, ky + y0, zf - 1.5), (x1, ky + y1, zf - .25 - .3 * i), (x2, ky + y2, zf - .75 - .4 * i), w, .62)
    shard("throat", "chest", (0, g["neck_y"] + .6, fs + 1.6), (0, sy - .2, fs + 3.1), (0, ky + 2.0, zf + .35), 1.2, .5)
    # the sign of the false stroke: a thin line from shoulder to hip that is not there else
    k.bone("crossline", [0, cy + 1.0, fs], "chest")
    k.tube("line", "fire", "crossline", [[-4.2, sy + .6, fs + 2.5, .15, .3], [-1.2, ky + 2.9, zf + .55, .17, .3], [1.6, ky - 1.8, zf + .45, .17, .3], [3.1, cy - 4.2, fs + 2.3, .12, .3]], up=[0, 0, 1], lopsided=True, loose=[0, .9])
    # the ruff: blades that stand up behind the head like the wards of a lock
    for i, (a, n, w) in enumerate(((0, 9.4, 1.3), (26, 8.0, 1.2), (52, 7.2, 1.15), (78, 5.4, 1.0))):
        t = math.radians(a)
        nm = "ward%d" % i + ("" if i == 0 else "_l")
        b0 = (math.sin(t) * 2.4, sy + 2.0 + math.cos(t) * .6, fs - 2.0)
        shard(nm, "chest", b0, (math.sin(t) * (2.4 + n * .45), b0[1] + math.cos(t) * n * .5, fs - 3.0), (math.sin(t) * (2.4 + n), b0[1] + math.cos(t) * n, fs - 2.5 - .8 * (i % 2)), w, .42)
    # the head: a mask with a seam down it
    hh = g["hh"]
    k.slices("mask", "glass", "head", [(hy + hh * .95, 0, hz - .5, .9, 1.1), (hy + hh * .5, 0, hz, 1.75, 2.0), (hy - hh * .1, 0, hz + .15, 1.8, 2.15), (hy - hh * .7, 0, hz + .25, 1.15, 1.7), (hy - hh * 1.08, 0, hz + .7, .45, .9)], c=.75)
    k.block("seam", "fire", "head", [0, hy + .2, hz + 2.22], (.16, 1.9, .22), rot=[5, 0, 0], loose=[0, .7])
    for i, (y, w) in enumerate(((.95, .95), (.15, .8))):              # cheek plates either side of it
        k.block("visor%d_l" % i, "glass", "head", [.98, hy + y * 1.3 - .3, hz + 1.95 - .2 * i], (w * .72, .85, .32), rot=[4, 22, -10 + 16 * i], taper=.7)
    shard("crest", "head", (0, hy + 1.6, hz + .8), (0, hy + 4.6, hz - 1.0), (0, hy + 8.2, hz - 2.6), .42, 1.25, up=(0, 0, 1))
    # arms: a burning core, and four plates that shut on it
    for sd, sg in (("l", 1), ("r", -1)):
        kw = {"lopsided": True}
        for part, bone, (x0, y0, z0), (x1, y1, z1), w0, w1 in (("up", "upper_arm_" + sd, (ax, ay + .6, az), (ex, ey, ez), 1.15, .78), ("lo", "lower_arm_" + sd, (ex, ey, ez), (wx, wyy, wz), 1.0, .7)):
            k.tube("core_%s_%s" % (part, sd), "fire", bone, [[sg * x0, y0, z0, w0 * .62, w0 * .66], [sg * lerp(x0, x1, .5), lerp(y0, y1, .5), lerp(z0, z1, .5), w0 * .74, w0 * .78], [sg * x1, y1, z1, w1 * .6, w1 * .64]], loose=[(.0 if part == "up" else .4), (.4 if part == "up" else .8)], **kw)
            for side, out in (("a", 1), ("b", -1)):                   # the outer half and the inner one
                b = "%s%s_%s" % (part, side, sd)
                k.bone(b, [sg * lerp(x0, x1, .5), lerp(y0, y1, .5), lerp(z0, z1, .5)], bone)
                c = w0 * .78 * out
                top = y0 + (.9 if part == "up" else .3)
                k.slices("plate_%s" % b, "glass", b, [(top, sg * (x0 + c * .8), z0, w0 * .52, w0 * 1.0), (lerp(y0, y1, .32), sg * (lerp(x0, x1, .32) + c), lerp(z0, z1, .32), w0 * .64, w0 * 1.28), (lerp(y0, y1, .72), sg * (lerp(x0, x1, .72) + c * .86), lerp(z0, z1, .72), w0 * .54, w0 * 1.06), (y1 + .1, sg * (x1 + c * .62), z1, w1 * .42, w1 * .74)], c=.22, **kw)
        shard("pauldron_" + sd, "chest", (sg * (ax - 2.2), ay + 1.4, az), (sg * (ax + .6), ay + 2.0, az), (sg * (ax + 4.6), ay + (.6 if sd == "l" else 3.8), az - .6), 1.7, .75, up=(0, 1, 0), **kw)
        k.block("fist_" + sd, "glass", "hand_" + sd, [sg * wx, wyy - 1.35, wz + .1], (.75, 1.15, 1.0), c=.4, **kw)
    # in the right fist the blade it was given, in the left the leaf of a door
    x, y, z = grip_r(k)
    k.tube("glaive", "glass", "hand_r", [[x, y, z - 2.6, .10, .10], [x, y, z - 1.0, .34, .7], [x, y, z + 1.6, .34, 1.1], [x, y - .3, z + 7.0, .30, 1.7], [x, y - .1, z + 12.0, .22, 1.35], [x, y + .5, z + 16.2, .03, .06]], up=[0, 1, 0])
    k.tube("glaive_fire", "fire", "hand_r", [[x, y, z + 1.4, .36, .13], [x, y - .1, z + 7.0, .335, .16], [x, y, z + 12.4, .23, .05]], up=[0, 1, 0], loose=[.5, .98], lopsided=True)
    lx = -x
    k.block("door", "slate", "hand_l", [lx + .9, y, z + 3.2], (.55, 4.4, 8.4), c=0, lopsided=True)
    for i, zz in enumerate((-2.6, 3.2, 9.0)):
        k.block("doorband%d" % i, "glass", "hand_l", [lx + 1.0, y, z + zz], (.68, 4.6, .55), lopsided=True)
    k.block("doorlock", "glass", "hand_l", [lx + 1.3, y - 1.0, z + 5.6], (.5, 1.2, 1.2), c=.4, lopsided=True)
    k.block("doorkey", "fire", "hand_l", [lx + 1.75, y - 1.0, z + 5.6], (.12, .6, .24), loose=[.2, .2], lopsided=True)
    k.tint("slate_deep", .7, ["door"], spots={"scale": 1.6, "min": .5, "seed": 3, "stretch": [1, 1, .3]})
    # the coat: long blades from the hip, open before
    for i, (a, n) in enumerate(((34, 13.0), (72, 14.5), (108, 15.0), (146, 15.5), (180, 16.0))):
        t = math.radians(a)
        p = lambda q, d: (math.sin(t) * q * 1.12, hip + 1.6 - d, math.cos(t) * q)      # noqa: E731
        shard("tasset%d%s" % (i, "" if a == 180 else "_l"), "sway" if a == 180 else "skirt_l", p(2.6, 0), p(3.9, n * .45), p(4.6, n), 1.55, .4, up=(math.sin(t), 0, math.cos(t)))
    k.bone("sway", [0, hip + 1.0, 0], "body")
    k.bone("skirt_l", [2.2, hip + 1.0, 0], "sway")
    k.bone("skirt_r", [-2.2, hip + 1.0, 0], "sway")
    # legs: greaves to a point
    k.tube("thigh_l", "glass", "leg_l0", [[hx, hip, 0, 1.25, 1.35], [hx * 1.05, lerp(hip, kn, .5), .4, 1.35, 1.5], [hx * 1.1, kn, .3, .8, .85]])
    shard("knee_l", "leg_l1", (hx * 1.1, kn - 2.2, 1.1), (hx * 1.1, kn, 1.5), (hx * 1.12, kn + 3.2, 1.6), .9, .5)
    k.tube("shin_l", "glass", "leg_l1", [[hx * 1.1, kn + .2, .2, .85, .9], [hx * 1.12, lerp(kn, ank, .35), -.3, 1.1, 1.35], [hx * 1.12, ank - .2, -.1, .62, .7]])
    k.tube("foot_l", "glass", "leg_l2", [[hx * 1.12, .75, -1.6, .75, .72], [hx * 1.12, .85, .8, 1.0, .82], [hx * 1.12, .55, 4.4, .12, .5]])
    # how glass breaks: rings of light and dark, a brown breath in the deep of it
    k.tint("glass_deep", .7, mats=["glass"], spots={"scale": 2.4, "min": .54, "seed": 15})
    k.tint("glass_pale", .50, mats=["glass"], spots={"scale": 1.5, "min": .60, "max": .67, "seed": 5, "stretch": [1, .5, 1]})
    k.tint("glass_brown", .75, mats=["glass"], spots={"scale": 3.2, "min": .62, "seed": 25})
    k.tint("glass_pale", .55, mats=["glass"], n=[0, 1, .2], nmin=.78)
    k.coats = {"warden": {}}
    leaves(k, ["key_*"], "chest", [0, ky, zf])
    k.look = {"rim": .5, "glow_energy": 2.5, "hot_peak": .7}
    k.extra.update(grand=True, hot=["rear", "strike", "rear2", "strike2", "feint", "signature"])
    k.life["points"].setdefault("weapon_l", {"bone": "hand_l", "at": [r(lx), r(y), r(z)]})
    k.unsettled = True
    _warden_clips(k)
    return k


def lit(r_=0.0, l_=0.0, line=0.0):
    """Which arm the light is in: how far its plates stand open; and the line across the breast."""
    p = {}
    for sd, sg, v in (("r", -1, r_), ("l", 1, l_)):
        for part, far in (("up", .95), ("lo", .9)):
            p["%sa_%s" % (part, sd)] = [0, 0, r(sg * 9 * v), r(sg * far * v, 2), 0, 0]
            p["%sb_%s" % (part, sd)] = [0, 0, r(-sg * 9 * v), r(-sg * far * v, 2), 0, 0]
    p["crossline"] = [0, 0, 0, 0, 0, r(-2.6 * (1 - line), 2)]
    return p


def _warden_clips(k):
    u, P = k.u, Poser(k)
    dark = lit()
    # on guard: planted wide, the door before its left side, the blade lifted out at its right, and it does not breathe
    gs = {"leg_l": [2.6, 0, 3.2], "leg_r": [-2.6, 0, -2.4]}
    stand = {"pose": mix({"body": [2, -14, 0, 0, -1.5 * u, 0], "chest": [3, -4, 0], "head": [-2, 16, 0]}, dark), "feet": gs, "R": (-13.0, 26.5, 8.0), "L": (8.0, 19.5, 7.0), "blade": ((-.20, .90, .38), (0, -.38, .92)), "palm": ((.0, -.97, .25), (1, 0, 0))}
    osc = [{"bone": "head", "ch": "ry", "amp": 9, "at": .35}, {"bone": "chest", "ch": "ry", "amp": 1.5, "at": .4}, {"bone": "sway", "ch": "rx", "amp": .8, "at": .1}]
    lord_clips(k, P, stand, {q: v for q, v in stand.items() if q != "feet"}, osc, 6.0, stride=1.2, run=2.2)
    # PARRY: the plates of the right arm open, all the light runs up into the blade over its head
    high = {"pose": mix({"body": [-5, -8, 0, 0, .3 * u, -.8 * u], "spine": [-4, 0, 0], "chest": [-8, -8, 0], "head": [10, 14, 0]}, lit(1.0)), "feet": {"leg_l": [.7, 0, 2.6], "leg_r": [-.9, 0, -3.4]}, "R": (-6.0, 45.0, 0), "L": (7.0, 20.5, 5.0), "blade": ((.12, .90, -.42), (0, .42, .90)), "palm": stand["palm"]}
    high1 = dict(high, pose=mix(high["pose"], {"chest": [-3, 0, 0], "body": [-1, 0, 0, 0, .2 * u, -.4 * u]}))
    down = {"pose": mix({"body": [16, 8, 0, 0, -3.0 * u, 2.6 * u], "spine": [8, 4, 0], "chest": [16, 10, 0], "head": [-24, -10, 0]}, lit(1.0)), "feet": {"leg_l": [.7, 0, 1.4], "leg_r": [-.8, 0, 5.4]}, "R": (-1.0, 15.0, 18.5), "L": (11.5, 20.0, -1.0), "blade": ((.02, -.34, .94), (0, -.94, -.34)), "palm": stand["palm"]}
    P.once("rear", [dict(stand, t=0), dict(stand, t=.20, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, lit(.7))), dict(high, t=.58), dict(high, t=.82), dict(high1, t=1)], 1.0)
    P.once("strike", [dict(high1, t=0), dict(down, t=.30, R=(-4.5, 38.0, 14.5), blade=((.05, .60, .80), (0, -.80, .60))), dict(down, t=LAND + .03), dict(down, t=.76), dict(stand, t=1)], .46)
    # NO PARRY: it goes down; the light goes through both arms; the blade far out on the one side, the door on the other
    wide = {"pose": mix({"body": [8, -18, 0, 0, -6.2 * u, -.6 * u], "spine": [5, -6, 0], "chest": [8, -12, 0], "head": [-14, 34, 0]}, lit(.55, .55)), "feet": {"leg_l": [2.4, 0, 3.6], "leg_r": [-2.8, 0, -4.6]}, "R": (-18.5, 26.0, -1.5), "L": (17.5, 25.5, 7.5), "blade": ((-.96, .18, -.05), (0, -.2, .98)), "palm": ((.95, .10, .25), (0, 1, 0))}
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [1, -4, 0, 0, -.5 * u, 0]}))
    front = {"pose": mix({"body": [10, 12, 0, 0, -5.4 * u, 1.4 * u], "spine": [6, 6, 0], "chest": [10, 14, 0], "head": [-18, -20, 0]}, lit(.8, .3)), "feet": {"leg_l": [1.8, 0, 2.2], "leg_r": [-2.0, 0, 2.2]}, "R": (-5.0, 17.5, 17.5), "L": (14.0, 21.0, -5.0), "blade": ((-.12, -.04, .99), (1, 0, .12)), "palm": ((.6, -.5, -.5), (0, .5, .8))}
    past = {"pose": mix({"body": [9, 36, 0, 0, -4.6 * u, 1.2 * u], "spine": [4, 12, 0], "chest": [9, 30, 0], "head": [-13, -54, 0]}, lit(.4)), "feet": front["feet"], "R": (12.0, 20.0, 12.5), "L": (13.0, 20.0, -7.5), "blade": ((.94, .05, .30), (.3, 0, -.94)), "palm": front["palm"]}
    P.once("rear2", [dict(stand, t=0), dict(wide, t=.58), dict(wide, t=.82), dict(wide1, t=1)], 1.0)
    P.once("strike2", [dict(wide1, t=0), dict(front, t=LAND), dict(past, t=.76), dict(stand, t=1)], .5)
    # the false one: the light is in the left arm while the right goes up, and a thin line of it crosses the breast; then both arms part
    lie = dict(high, pose=mix({q: v for q, v in high["pose"].items() if q not in dark}, lit(.0, 1.0, 1.0)))
    fall = dict(wide, pose=mix({q: v for q, v in wide["pose"].items() if q not in dark}, {"body": [-4, 0, 0, 0, 2.6 * u, 0]}, lit(.3, 1.0, 1.0)), R=(-15.0, 37.0, -3.0), blade=((-.72, .62, -.30), (-.2, .3, .9)), L=(12.0, 24.0, 9.0))
    P.once("feint", [dict(stand, t=0), dict(lie, t=.30), dict(lie, t=.45), dict(fall, t=.58), dict(wide, t=.74), dict(wide, t=.88), dict(wide1, t=1)], 1.6)
    # ... and one sees it in its outline: it holds the blade across over itself, like the lintel of its own door
    lie = dict(lie, pose=mix(lie["pose"], {"body": [2, -4, 0], "chest": [2, -4, 0]}), R=(-14.5, 47.0, 1.0), L=(10.5, 22.5, 7.0), blade=((.78, .60, -.12), (-.1, -.1, .99)))
    own_shape(P, k, [dict(lie, t=.32), dict(lie, t=.45)], .58, dict(fall, t=.58))
    k.extra["feint"] = {"turn": .45, "end": 1.0, "hit": "strike2"}
    # the plain blow: the door, edge on
    cock = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, {"body": [0, 26, 0, 0, -.6 * u, -.8 * u], "chest": [0, 12, 0], "head": [0, -36, 0]}, lit(0, .5)), L=(8.5, 24.0, -3.0), palm=((.1, -.35, .93), (0, .93, .35)))
    push = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, {"body": [8, -22, 0, 0, -1.4 * u, 2.0 * u], "chest": [6, -16, 0], "head": [-12, 38, 0]}, lit(0, .8)), L=(3.0, 25.0, 17.0), palm=((-.1, -.1, .99), (0, .99, .1)), feet={"leg_l": [.8, 0, 4.4], "leg_r": [-.9, 0, -2.6]})
    P.once("blow", [dict(stand, t=0), dict(cock, t=.32), dict(cock, t=.5), dict(push, t=.5 + LAND / 2), dict(push, t=.87), dict(stand, t=1)], 1.3)
    ring = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, {"body": [-5, 10, 4, 0, -.4 * u, -1.2 * u], "chest": [-9, 10, 6], "head": [-10, -14, 9]}, lit(.3, .3)))
    P.once("hurt", [dict(stand, t=0), dict(ring, t=.30), dict(ring, t=.46, pose=mix(ring["pose"], {"chest": [3, -5, -5], "head": [5, 5, -6]})), dict(ring, t=.62, pose=mix(ring["pose"], {"chest": [1, 1, 2], "head": [0, -4, 3]})), dict(stand, t=1)], .36)
    # staggered: every plate of it springs open and the light spills; it kneels behind the door and draws them shut one by one
    burst = dict(ring, pose=mix({q: v for q, v in ring["pose"].items() if q not in dark}, {"body": [-8, 4, 3, 0, -1.0 * u, -2.0 * u], "chest": [-8, 0, 0]}, lit(1.5, 1.5, 1.0)), R=(-15.0, 28.0, 2.0), L=(14.0, 28.0, 3.0), blade=((-.6, .7, .4), (0, -.5, .8)), feet={"leg_l": [.8, 0, .6], "leg_r": [-1.0, 0, -6.2]})
    knee = {"pose": mix({"body": [14, 0, 0, 0, -10.2 * u, -1.0 * u], "spine": [10, 0, 0], "chest": [14, -6, 0], "head": [16, 6, 6]}, lit(1.4, 1.4, 1.0)), "feet": {"leg_l": [.8, 0, 5.6], "leg_r": [-1.0, 0, -7.0, 52]}, "R": (-10.5, 13.0, 9.0), "L": (4.5, 15.0, 14.0), "blade": ((-.35, -.60, .72), (0, -.7, -.6)), "palm": ((.0, -.99, .12), (1, 0, 0))}
    shutting = dict(knee, pose=mix({q: v for q, v in knee["pose"].items() if q not in dark}, lit(.4, 1.2, .0)))
    P.once("reel", [dict(stand, t=0), dict(burst, t=.12), dict(knee, t=.34), dict(knee, t=.50, pose=mix(knee["pose"], {"head": [6, 0, -8]})), dict(shutting, t=.70), dict(stand, t=1)], 1.9)
    # at rest: a statue at a door, both hands on it, no light but the keyhole
    tomb = {"pose": mix({"head": [14, 0, 0]}, dark), "R": (-6.5, 22.0, 6.0), "L": (2.0, 22.0, 8.0), "blade": ((.05, -.99, .10), (0, .1, .99)), "palm": ((.0, -.99, .1), (1, 0, 0))}
    p, _ = P.held(tomb)
    k.loop("rest", p, [{"bone": "head", "ch": "rx", "amp": .2}], 8.0)
    # seen: the light goes through it once, arm by arm, and it brings the door down on the floor
    one, two = mix({"head": [-12, 0, 0]}, lit(1.0)), mix({"head": [-12, 0, 0]}, lit(.0, 1.0))
    lift = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, {"body": [-3, 0, 0], "chest": [-4, 0, 0]}, lit(.6, .6, .6)), L=(8.0, 28.0, 8.0))
    bang = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if q not in dark}, {"body": [5, 0, 0, 0, -1.4 * u, .6 * u], "chest": [5, 0, 0], "head": [-10, 0, 0]}, lit(.6, .6, .6)), L=(7.0, 16.5, 9.0))
    P.once("signature", [dict(tomb, t=0), dict(tomb, t=.14, pose=one), dict(tomb, t=.28, pose=two), dict(lift, t=.50), dict(bang, t=.58), dict(bang, t=.74), dict(stand, t=1)], 3.4)
    P.once("notice", [dict(stand, t=0), dict(lift, t=.30), dict(bang, t=.42), dict(bang, t=.72), dict(stand, t=1)], 1.4)
    k.once("dead", [(0, k.clips["stand"]["pose"], gs), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


@end_of("boss_obsidian_warden")
def _light_looks_for_a_way(spec, clip, A):
    """The light goes through the whole of it once more, arm by arm, looking for a way out. There is none."""
    for b in ("sway", "skirt_l", "skirt_r"):
        A.drape([b], .45, .85)
    A.scene(2.8)
    turns = [(.06, (1.2, 0, 0)), (.22, (0, 0, 1.0)), (.38, (0, 1.2, 0)), (.54, (0, 0, 1.0)), (.68, (.7, 0, 0)), (.80, (.35, .35, .5)), (.94, (0, 0, 0))]
    n = len(A.keys)
    for u, q in A.keys:
        a = max([(0.0, (0, 0, 0))] + [t for t in turns if t[0] <= u], key=lambda t: t[0])
        b = min([t for t in turns if t[0] > u] or [(1.0, (0, 0, 0))], key=lambda t: t[0])
        w = (u - a[0]) / max(1e-6, b[0] - a[0])
        w = w * w * (3 - 2 * w)
        for name, v in lit(*[x + (y - x) * w for x, y in zip(a[1], b[1])]).items():
            q["pose"][name] = v
    for q in clip["keys"]:                                            # the plates keep shut as it falls
        for name, v in lit(.0).items():
            q["pose"][name] = v


# ------------------------------------------------------------------ the deep serpent

@lord
def boss_deep_serpent():
    from monsters_wild import scaled, snake_head
    from odd_kit import serpent
    k = Kit("boss_deep_serpent", "The deep serpent: black above and drowned-white beneath, blind, from water no light ever went down to. It brought its own: a lantern of living light that it carries in its throat and moves as it likes. One sees that first, under the water, and it is always nearer than one thought.", .55, 1.08)
    k.colors.update({"skin": "#1d2a2f", "deep": "#0e1518", "light": "#50666a", "belly": "#b4b7a4", "belly_deep": "#7c8577", "fin": "#31454a", "fin_deep": "#18262a", "eye": "#c9cfc4", "pupil": "#aab1a8", "lamp": "#d9f27c", "maw": "#341a1f", "tooth": "#b3ab8c", "gum": "#2b1216", "scar": "#8f9c98", "weed": "#3a4526"})
    girth = lambda t: (2.1 + 1.1 * math.sin(math.pi * min(1, t / .9) ** .8) * .8 if t > 0 else lerp(2.1, .5, (-t) ** 1.3) + 1.1 * math.sin(math.pi * (-t) ** .7))      # noqa: E731
    front, back = 5, 10
    serpent(k, 8.6, front, back, girth, flat=.96, c=.46)
    snake_head(k, 1.9, wide=.86)
    scaled(k, scale=1.2)
    k.mat("skin", "scale", "skin")
    k.mat("fin", "membrane")
    k.mat("lamp", "ember", grain=0, top=0, under=0, edge=0)
    k.mat("weed", "hair")
    g = k.geo
    L, rad, y, z, s = g["L"], g["rad"], g["hy"], g["hz"], 1.9
    k.parts = [p for p in k.parts if not p["name"].startswith(("fang", "tongue", "brow", "eye"))]
    # the head: a trap of needles that does not shut, a chin like a scoop, eyes grown over
    k.along("chin", "belly", "jaw", [(z - .2 * s, 0, y - 1.35 * s, 1.35 * s, .55 * s), (z + 2.6 * s, 0, y - 1.75 * s, 1.55 * s, .75 * s), (z + 5.2 * s, 0, y - 1.35 * s, .95 * s, .5 * s), (z + 6.5 * s, 0, y - .8 * s, .35 * s, .22 * s)], c=.35 * s, smooth=2)
    for i, (dz, dx, n) in enumerate(((5.6, .62, 2.3), (4.7, .82, 3.2), (3.8, .98, 2.4), (2.9, 1.12, 2.9), (2.0, 1.24, 1.8))):
        k.tube("needle%d_l" % i, "tooth", "head", [[dx * s, y - .45 * s, z + dz * s, .17, .17], [dx * s * 1.1, y - .45 * s - n * .6, z + dz * s + .5, .12, .12], [dx * s * 1.04, y - .45 * s - n, z + dz * s + .1, .03, .03]])
    for name, bone, yy, h, wide in (("gum_low", "jaw", -.74, .20, 1.33), ("gum_top", "head", -.40, .17, 1.27)):      # dark flesh the needles stand in, all round the rim
        k.along(name, "gum", bone, [(z + .5 * s, 0, y + yy * s, wide * s, h * s), (z + 3.0 * s, 0, y + yy * s, wide * .99 * s, h * s), (z + 5.3 * s, 0, y + (yy + .06) * s, .84 * s, h * s), (z + 6.2 * s, 0, y + (yy + .1) * s, .5 * s, h * .8 * s)], c=.12 * s)
    k.mat("gum", "matte")
    k.tint("skin", .92, ["jaw", "chin"], n=[0, 1, 0], nmin=-.72)            # white only right underneath: the flanks of the jaw are as black as the head
    k.tint("deep", .55, ["jaw", "chin"], n=[0, 1, 0], nmin=-.72, spots={"scale": 1.2, "max": .4, "min": -1, "kind": "cells", "seed": 4})
    k.tint("belly_deep", .7, ["jaw", "chin"], n=[0, -1, 0], nmin=.72)
    for i, (dz, dx, n) in enumerate(((6.1, .45, 1.9), (5.0, .85, 1.7), (3.9, 1.12, 2.1), (2.8, 1.25, 1.5))):
        k.tube("spike%d_l" % i, "tooth", "jaw", [[dx * s, y - .75 * s, z + dz * s, .18, .18], [dx * s * 1.16, y - .75 * s + n * .6, z + dz * s + .5, .12, .12], [dx * s * 1.12, y - .75 * s + n, z + dz * s + .1, .03, .03]])
    k.along("eye_l", "eye", "head", [(z + 1.9 * s, 1.52 * s * .86, y + .55 * s, .22 * s, .22 * s), (z + 2.5 * s, 1.40 * s * .86, y + .5 * s, .2 * s, .2 * s)])
    k.along("brow_l", "skin", "head", [(z + .8 * s, 1.3 * s, y + 1.0 * s, .5 * s, .3 * s), (z + 3.0 * s, 1.05 * s, y + .95 * s, .42 * s, .22 * s), (z + 4.9 * s, .7 * s, y + .55 * s, .25 * s, .12 * s)], smooth=2)
    for i, (dx, dy, n, a) in enumerate(((1.2, -1.2, 7.5, .55), (.7, -1.5, 5.5, .3), (1.5, .2, 6.0, .9))):       # barbels it feels its way with
        k.tube("barbel%d_l" % i, "fin", "jaw" if i < 2 else "head", [[dx * s, y + dy * s, z + 4.0 * s, .26, .26], [(dx + a) * s, y + (dy - .7) * s, z + 4.0 * s - n * .45, .18, .18], [(dx + a * 1.7) * s, y + (dy - .9) * s, z + 4.0 * s - n, .05, .05]], loose=[.05, .7], smooth=2)
    # the lantern: a light that is wherever it wants to be along the throat and the belly. Each joint has its own window:
    # a pouch that comes down out of the neck, a lit flank on either side where it lies, a lit floor in the mouth
    where = ["tail%d" % i for i in range(4, -1, -1)] + ["body"] + k.fore + ["head"]
    k.lamp_way = where
    LAMP.clear()
    for b in where:
        if b == "head":
            k.bone("glim_head", [0, y - 1.5 * s, z + 2.4 * s], "jaw")
            k.along("glim_head", "lamp", "glim_head", [(z + .4 * s, 0, y - 1.5 * s, .7 * s, .34 * s), (z + 2.2 * s, 0, y - 1.5 * s, .95 * s, .46 * s), (z + 4.4 * s, 0, y - 1.45 * s, .6 * s, .3 * s)], c=.2 * s)
            LAMP[b] = {"glim_head": (0, .95 * s, 0, 0)}
            continue
        zz = -L * (int(b[4:]) + 1.0) if b.startswith("tail") else (0 if b == "body" else L * int(b[4:]))
        w = rad(zz)
        yy = w * g["flat"]
        if b.startswith("neck"):
            n = "glim_" + b
            k.bone(n, [0, yy, zz], b)
            k.slices(n, "lamp", n, [(yy - w * .80, 0, zz, w * .42, w * .8), (yy - w * .45, 0, zz, w * .80, w * 1.3), (yy + w * .1, 0, zz, w * .80, w * 1.3), (yy + w * .4, 0, zz, w * .6, w * 1.0)], c=w * .3)
            for q in (-.8, 0, .8):                                    # the skin that holds it, in ribs
                k.tube("rib_%s_%d" % (b, int(q * 10 + 8)), "belly", n, [[w * .86 * math.sin(t), yy - w * .06 - w * .80 * math.cos(t), zz + q * w, .16, .22] for t in (-1.5, -.75, 0, .75, 1.5)], up=[0, 0, 1], lopsided=True, caps=[False, False])
            LAMP[b] = {n: (0, -.50 * w, 0, (.3 if b == "neck1" else .16) * w) + ((.3 * w,) if b == "neck1" else ())}      # (the first one lies in the bend: drawn up the neck too)
        else:
            LAMP[b] = {}
            for sd, sg in (("l", 1), ("r", -1)):
                n = "glim_%s_%s" % (b, sd)
                k.bone(n, [sg * w * .5, yy, zz], b)
                k.slices(n, "lamp", n, [(yy - w * .52, sg * w * .42, zz, w * .30, w * .9), (yy - w * .1, sg * w * .46, zz, w * .38, w * 1.3), (yy + w * .34, sg * w * .42, zz, w * .28, w * .8)], c=w * .16, lopsided=True)
                for q in (-.7, 0, .7):
                    k.tube("rib_%s_%s_%d" % (b, sd, int(q * 10 + 7)), "belly", n, [[sg * w * x, yy + w * h, zz + q * w, .16, .2] for x, h in ((.60, -.62), (.84, -.12), (.62, .42))], up=[0, 0, 1], lopsided=True, caps=[False, False])
                LAMP[b][n] = (sg * .34 * w, 0, -sg * .30 * w, .45 * w, (-.5 if b == "body" else 0) * w)

    # a sail that is more holes than sail, and the paddle at the end
    for i in range(20):
        zz = g["zf"] - 2 - i * 5.9
        w = rad(zz)
        b = "neck%d" % min(front, max(1, int(zz / L + .5))) if zz > L * .5 else ("body" if zz > -L * .5 else "tail%d" % min(back - 1, int(-zz / L - .5)))
        n = 4.4 - 1.6 * abs(i - 7) / 12
        k.tube("sail%d" % i, "fin", b, [[0, w * 1.75, zz + 1.8, .14, 2.9], [0, w * 1.85 + n * .6, zz - .2, .10, 2.5], [0, w * 1.9 + n, zz - 2.4, .04, .9]], up=[0, 0, 1], two_sided=True, loose=[0, .5])
        k.tube("ray%d" % i, "skin", b, [[0, w * 1.7, zz + 2.2, .22, .26], [0, w * 1.9 + n * .65, zz - .4, .14, .16], [0, w * 1.95 + n * 1.12, zz - 3.0, .03, .03]])
    k.cut(["sail*"], spots={"scale": 1.4, "min": .68, "seed": 9})
    zt = -L * (back + .5)
    k.tube("paddle", "fin", "tail%d" % (back - 1), [[0, .7, zt + 9.0, .12, .9], [0, .8, zt + 3.0, .12, 3.6], [0, .9, zt - 3.0, .08, 3.2], [0, 1.0, zt - 7.0, .03, .4]], up=[0, 1, 0], two_sided=True, loose=[0, .4], smooth=2)
    k.cut(["paddle"], y=[-99, .06])
    k.tint("fin_deep", .7, ["sail*", "paddle"], spots={"scale": 1.0, "min": .5, "seed": 4, "stretch": [1, 1, .3]})
    # its marks: ropes, a hook that stayed in
    k.tint("scar", .3, ["trunk", "skull"], spots={"scale": .8, "min": .80, "seed": 31, "stretch": [2.6, 1, .3]})
    k.tint("light", .22, ["trunk", "skull"], n=[0, 1, 0], nmin=.5, spots={"scale": 2.2, "min": .62, "seed": 11})
    k.tint("belly_deep", .6, ["trunk", "chin", "rib_*"], spots={"scale": 1.1, "min": .52, "seed": 12})
    k.tube("hook", "tooth", "head", [[1.55 * s, y - .2 * s, z + 3.0 * s, .16, .16], [2.0 * s, y - 1.0 * s, z + 2.6 * s, .16, .16], [1.9 * s, y - 1.7 * s, z + 3.2 * s, .15, .15], [1.6 * s, y - 1.5 * s, z + 3.8 * s, .04, .04]], lopsided=True)
    k.coats = {"deep": {}}
    k.look = {"rim": .4, "eye_shine": .5, "glow_energy": 2.0, "hot_peak": .7}
    k.extra.update(grand=True, hot=["rear", "strike", "rear2", "strike2", "feint", "signature"])
    leaves(k, ["glim_tail3_l", "rib_tail3_l_*"], "glim_tail3_l", [rad(-4 * L), rad(-4 * L), -4 * L])
    _serpent_clips(k)
    return k


LAMP = {}                                                             # joint -> its windows and which way each comes out


def lamp(k, x, much=1.0):
    """Where the lantern is: 0 far back in the belly .. len - 1 in the mouth. It fills one window, or two by halves."""
    p = {}
    for i, b in enumerate(k.lamp_way):
        w = min(1.0, max(0.0, 1.0 - abs(x - i) * .85) * 1.25) * much
        for n, (dx, dy, ix, iy, *iz) in LAMP[b].items():                           # else it is drawn back into the body, out of sight
            p[n] = [0, 0, 0, r(lerp(ix, dx, w), 2), r(lerp(iy, dy, w), 2), r(lerp(iz[0], 0, w), 2) if iz else 0]
    return p


def _serpent_clips(k):
    from odd_kit import serpent_clips
    u, L, F, T = k.u, k.geo["L"], k.fore, k.aft
    lift, level = (-42, -28, 4, 28, 26), 26
    serpent_clips(k, lift=lift, level=level, stride=2.2, roar=46, wave=15)
    C, top = k.clips, len(k.lamp_way) - 1
    C.pop("feed", None)
    neck = lambda *a: {n: [v, 0, 0] if not isinstance(v, (list, tuple)) else list(v) for n, v in zip(F, a)}      # noqa: E731
    tail = lambda f: {n: [r(v, 1) for v in f(i)] for i, n in enumerate(T)}      # noqa: E731
    s_curve = tail(lambda i: (0, 26 * math.cos(i * 1.15), 0))
    base = mix({n: [v, 0, 0] for n, v in zip(F, lift)}, {"head": [level, 0, 0], "jaw": [16, 0, 0]}, s_curve)
    here = lamp(k, top - 3)
    for n in ("stand", "walk", "run", "rest", "notice", "hurt"):
        for q in C[n].get("keys", [C[n]]):
            q["pose"] = mix(q["pose"], lamp(k, top - 3), {"jaw": [{"rest": 0, "notice": 12, "hurt": 12}.get(n, -9), 0, 0]})
    s0 = mix(base, here)
    # PARRY: it stands up out of itself, the mouth open over him, and the lantern has gone up into the mouth
    high = mix(neck(-80, -12, 4, 14, 36), {"head": [34, 0, 0], "jaw": [52, 0, 0], "body": [0, 0, 0, 0, 0, -5 * u]}, s_curve, lamp(k, top))
    high1 = mix(high, {F[0]: [-4, 0, 0], "head": [-6, 0, 0], "jaw": [6, 0, 0]})
    bite = mix(neck(-16, 4, 8, 4, 0), {"head": [2, 0, 0], "jaw": [14, 0, 0], "body": [0, 0, 0, 0, 0, 7 * u]}, s_curve, lamp(k, top))
    k.once("rear", [(0, s0), (.28, mix(neck(-62, -24, 2, 22, 34), {"head": [30, 0, 0], "jaw": [26, 0, 0]}, s_curve, lamp(k, top - 1))), (.6, high), (.82, high), (1, high1)], 1.1)
    k.once("strike", [(0, high1), (.24, mix(neck(-48, -18, 8, 20, 22), {"head": [16, 0, 0], "jaw": [58, 0, 0], "body": [0, 0, 0, 0, 0, 3 * u]}, s_curve, lamp(k, top))), (LAND, bite), (.72, mix(bite, {F[0]: [-4, 0, 0], "head": [-8, 10, 12]})), (1, s0)], .55)
    # NO PARRY: flat along the floor, the neck out to the one side and back, so the head lies before him with its mouth open;
    # the tail stands off the floor on the other, drawn back
    wide = mix(neck((-20, 74, 0), (-16, 30, 0), (10, -40, 0), (10, -62, 0), (6, -30, 0)), {"head": [-14, 26, 0], "jaw": [34, 0, 0], "body": [0, 0, 0, 0, 0, -13 * u]}, tail(lambda i: (9 if i in (2, 3) else (5 if i == 4 else (-4 if i in (6, 7) else 0)), 24 if i < 4 else (6 if i < 7 else -12), 0)), lamp(k, 3.0))
    wide1 = mix(wide, {T[0]: [0, 5, 0], T[1]: [0, 5, 0], F[0]: [0, 4, 0]})
    # it goes right round, the tail after it: across him, and once about
    comes = mix(neck((-20, -20, 0), (-10, -16, 0), (4, -10, 0), (8, 0, 0), (8, 0, 0)), {"head": [14, 0, 0], "jaw": [26, 0, 0], "body": [0, -146, 0]}, tail(lambda i: (3 if i in (1, 2) else 0, -9, 0)), lamp(k, 3.0))
    past = mix(neck((-30, -14, 0), (-18, -10, 0), (4, 0, 0), (16, 0, 0), (16, 0, 0)), {"head": [22, 0, 0], "jaw": [20, 0, 0], "body": [0, -262, 0]}, tail(lambda i: (0, -16 + 2.5 * i, 0)), lamp(k, top - 6))
    home = mix(s0, {"body": [0, -360, 0]})
    k.once("rear2", [(0, s0), (.58, wide), (.82, wide), (1, wide1)], 1.15)
    k.once("strike2", [(0, wide1), (.26, mix(wide1, {"body": [0, -52, 0]})), (LAND, comes), (.76, past), (1, home)], .85)
    # the false one: up goes the head, and the light does not: it stays low in the breast, and the water moves behind him
    lie = mix({n: v for n, v in high.items() if not n.startswith("glim")}, {"jaw": [-22, 0, 0]}, {T[1]: [0, 14, 0], T[2]: [6, 18, 0], T[3]: [8, 14, 0]}, lamp(k, top - 5))
    drop = mix({n: [(a + b) * .5 for a, b in zip((list(lie.get(n, [])) + [0] * 6)[:6], (list(wide.get(n, [])) + [0] * 6)[:6])] for n in sorted(set(lie) | set(wide))})
    k.once("feint", [(0, s0), (.28, lie), (.45, lie), (.58, drop), (.74, wide), (.88, wide), (1, wide1)], 1.8)
    k.extra["feint"] = {"turn": .45, "end": 1.0, "hit": "strike2"}
    # the plain blow: the head drawn straight back over the coil, and out again: a bite no higher than it stands
    back = mix(neck(-54, -44, 18, 40, 26), {"head": [22, 0, 0], "jaw": [30, 0, 0], "body": [0, 0, 0, 0, 0, -4 * u]}, s_curve, here)
    snap = mix(neck(-34, -8, 14, 14, 8), {"head": [6, 0, 0], "jaw": [10, 0, 0], "body": [0, 0, 0, 0, 0, 5 * u]}, s_curve, here)
    k.once("blow", [(0, s0), (.32, back), (.5, back), (.5 + LAND / 2, snap), (.86, mix(snap, {"head": [-6, 0, 0]})), (1, s0)], 1.2)
    # staggered: it comes down along its length, the light runs back into it, and it lies with its mouth open
    whip = mix(neck((-60, 20, 12), (-30, 24, 10), (0, 16, 0), (10, -10, 0), (14, -20, 0)), {"head": [-18, 20, 20], "jaw": [58, 0, 0]}, s_curve, lamp(k, top - 3))
    down = mix(neck((-4, 16, 0), (2, 20, 0), (2, 10, 0), (0, -10, 0), (0, -18, 0)), {"head": [0, -12, 14], "jaw": [30, 0, 0]}, s_curve, lamp(k, top - 6))
    k.once("reel", [(0, s0), (.14, whip), (.34, down), (.52, mix(down, {F[3]: [-4, 0, 0], "head": [-3, 6, 0]})), (.74, down), (1, s0)], 2.0)
    # seen: nothing but the light, that comes up through it from far back; then the head behind it
    coil = copy.deepcopy(C["rest"]["pose"])
    coil = {n: v for n, v in coil.items() if not n.startswith("glim")}
    k.once("signature", [(0, mix(coil, lamp(k, 0))), (.16, mix(coil, lamp(k, top * .45))), (.30, mix(coil, lamp(k, top - 1))), (.52, mix(s0, {F[0]: [-8, 0, 0]})), (.66, mix({n: v for n, v in s0.items() if not n.startswith("glim")}, {F[0]: [-14, 0, 0], F[4]: [-12, 0, 0], "head": [-20, 0, 0], "jaw": [40, 0, 0]}, lamp(k, top))), (.84, mix({n: v for n, v in s0.items() if not n.startswith("glim")}, {F[0]: [-14, 0, 0], F[4]: [-12, 0, 0], "head": [-20, 14, 0], "jaw": [40, 0, 0]}, lamp(k, top))), (1, s0)], 4.0)


@end_of("boss_deep_serpent")
def _lantern_goes_down(spec, clip, A):
    """The lantern goes back down into it, from the throat into the belly, slower and slower, and stays there."""
    A.scene(3.0)

    class K:
        lamp_way = list(LAMP)
    top = len(K.lamp_way) - 1
    for q in clip["keys"]:
        q["pose"].update(lamp(K, top - 3))
    for u, q in A.keys:
        w = 1 - (1 - u / .92) ** 2.2 if u < .92 else 1.0
        q["pose"].update(lamp(K, top - 3 + (1 - (top - 3)) * w))
