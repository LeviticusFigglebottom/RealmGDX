"""The second three of the lords: the bone lich and the goblin warchief (the bandit captain is one of the people)."""
from lord_kit import *                                              # noqa: F401,F403
from monsters_dead import corpse
from monsters_goblins import goblin_body
from monsters_lords import end_of, leaves, lord_clips, own_shape, ring_of
import copy

SPECIES = {}


def lord(f):
    SPECIES[f.__name__] = f
    return f


def laid(k, watch, turns, most=.4):
    """What hangs lies on the ground and never in it, at every moment of every clip: `turns` are tried one after the other,
    (bone, axis, degrees a step, how far at most), until nothing of `watch` is under the floor."""
    P = Poser(k)
    for n, c in k.clips.items():
        if n == "dead":
            continue
        for q in c.get("keys", [c]):
            p, feet, at = q.get("pose", {}), q.get("feet"), q.get("attach", 0)
            for bone, ax, step, far in turns:
                v = p[bone] = list(p.get(bone, [0, 0, 0]))
                v0 = v[ax]
                while abs(v[ax] - v0) < far and P.under(p, feet, at, watch) < -most:
                    v[ax] = r(v[ax] + step, 2)


def hung(k, upper, lower, most=.5):
    """A long skirt on two joints hangs by its weight: of all ways it can hang, the one that lies lowest and is not in the floor."""
    P = Poser(k)
    g = mk_ground(k)
    P.ground = g
    ids = [P.names.index(upper), P.names.index(lower)]
    w = np.isin(g.b, ids)
    b, v = g.b[w][::3], g.v[w][::3]

    def cost(p, feet, at, a, c):
        p[upper][0], p[lower][0] = a, c
        M = P.M(p, feet, at)
        y = (np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]) * 16
        z = M[ids[1]][2, 3] - M[ids[0]][2, 3]                         # it does not swing forward through the legs
        return float(y.mean()) + 30 * max(0.0, -most - float(y.min())) + .03 * abs(c) + 60 * max(0.0, float(z))
    near = None
    for n, c in k.clips.items():
        if n == "dead":
            continue
        near = None
        for q in c.get("keys", [c]):
            p, feet, at = q["pose"], q.get("feet"), q.get("attach", 0)
            for x in (upper, lower):
                p[x] = list(p.get(x, [0, 0, 0]))
            best = min(((cost(p, feet, at, a, d) + (.02 * (abs(a - near[0]) + abs(d - near[1])) if near else 0), a, d) for a in range(-60, 101, 16) for d in range(-48, 101, 16)))
            for st in (8, 4, 2):
                best = min([best] + [(cost(p, feet, at, best[1] + i * st, best[2] + j * st), best[1] + i * st, best[2] + j * st) for i in (-1, 0, 1) for j in (-1, 0, 1)])
            p[upper][0], p[lower][0] = best[1:]
            near = best[1:]


# ------------------------------------------------------------------ the bone lich

@lord
def boss_bone_lich():
    k = corpse("boss_bone_lich", "The bone lich: a scholar who would not stop reading. Dead so long that it has grown into the shape of its reading, folded over the book that is chained to its wrist, and half as tall again as a man when it unfolds. Candles stand on its shoulders in their own wax. The pages turn by themselves.",
               dict(skin="#b3a98e", deep="#5f573f", light="#d6ccb0", glow="#8fe8d0", robe="#26332f", robe_deep="#131b19", robe_pale="#41524a", trim="#8a7440", wax="#d9cfb4", flame="#ffd98a", leaf="#d8caa2", leaf_deep="#a08d61", ink="#2e261c", board="#4a2a1e", board_deep="#2a170f", iron="#55575a", soul="#8fe8d0"),
               H=44.0, texel=.22, hip=.46, sh=4.5, shy=.775, thick=.66, fore=(3.6, 8.6), arm=.40, hand=1.5, claw=.5, neck_y=34.6, head_y=35.4, head=(1.9, 2.5, 2.2), chest=(3.2, 2.2), waist=(1.6, 1.3), hips=(2.5, 1.6), hipx=1.8, foot=(1.0, 2.7, .6), splay=.7,
               skull=dict(crown=1.0, ear="none", jaw=(.66, .40, .92), cheek=.92, brow=(.90, .22, .14), eye=(.43, .05, .20, .17)))
    g = k.geo
    for m, kd, f in (("robe", "cloth", dict(grain=.1, streak=4)), ("trim", "metal", {}), ("wax", "matte", dict(grain=.05)), ("flame", "ember", dict(grain=0, top=0, under=0, edge=0)), ("soul", "ember", dict(grain=0, top=0, under=0, edge=0)), ("leaf", "matte", dict(grain=.06)), ("board", "leather", {}), ("iron", "metal", {})):
        k.mat(m, kd, **f)
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    s = g["hand_s"]
    one_hand(k, ["finger*", "claw*", "palm_l", "thumb_l"])
    fingers_that_open(k, "r")
    # ribs, and what it lives on behind them
    k.slices("heart", "soul", "chest", [(cy + 2.6, 0, fs * .62, 1.0, .9), (cy + .6, 0, fs * .5, 1.7, 1.3), (cy - 1.6, 0, fs * .32, 1.0, .9)], c=.6, smooth=2, loose=[.8, .95])
    k.cut(["torso"], y=[wy + 1.0, cy + 3.2], ax=[.5, g["cw"] * 1.1], z=[.4, 99])
    for i in range(6):
        y = cy + 2.9 - i * 1.25
        z0 = lerp(fs * .72, .4, i / 5)
        w = g["cw"] * (1.02 - .07 * abs(i - 1.5))
        k.tube("rib%d_l" % i, "skin", "chest", [[.35, y - .3, z0 + 2.15, .34, .26], [w * .72, y, z0 + 1.7, .32, .25], [w * 1.03, y + .3, z0, .32, .25], [w * .8, y + .6, z0 - 1.7, .30, .24]], up=[0, 1, 0], smooth=2)
    k.block("sternum", "skin", "chest", [0, cy + .2, fs * .55 + 2.35], (.5, 3.3, .3), rot=[-14, 0, 0], taper=.8, c=.15)
    # a gown that was a scholar's: open in front, dragging, the sleeves hung over the wrists
    k.bone("sway1", [0, hip - 6, -1.6], "sway")
    k.slices("gown", "robe", "chest", [(sy + 1.6, 0, fs * .8, 2.6, 2.0, {"bone": "chest"}), (sy - .4, 0, fs * .78, sh * 1.02, 3.0, {"bone": "chest"}), (cy, 0, fs * .4, g["cw"] * 1.25, 3.0, {"bone": "chest"}), (wy, 0, .1, 2.9, 2.5, {"bone": "spine"}), (hip, 0, 0, 3.3, 2.7, {"bone": "body"}),
                                      (hip - 6, 0, -.5, 4.0, 3.2, {"bone": "sway"}), (6.0, 0, -1.2, 4.5, 3.5, {"bone": "sway1"}), (.8, 0, -1.8, 4.9, 3.5, {"bone": "sway1"})], c=1.0, smooth=2, two_sided=True, caps=[False, False], loose=[0, .5])
    k.cut(["gown"], z=[.6, 99], ax=[0, .85])
    k.fringe(["gown"], 6.0, .5)
    k.tint("trim", .95, ["gown"], z=[.6, 99], ax=[.85, 1.5])
    k.tint("robe_deep", .7, ["gown", "sleeve_*", "hood"], spots={"scale": 1.6, "min": .5, "seed": 11, "stretch": [1, .22, 1]})
    k.tint("robe_pale", .55, ["gown", "sleeve_*", "hood"], spots={"scale": 1.0, "min": .68, "seed": 5, "stretch": [1, .3, 1]})
    k.cut(["gown"], y=[0, hip - 4], spots={"scale": 1.8, "min": .78, "seed": 3, "kind": "cells"})
    k.slices("sleeve_l", "robe", "upper_arm_l", [(ay + 1.3, ax - .1, az, 1.2, 1.35, {"bone": "upper_arm_l"}), (ay - 1.2, ax + .1, az, 1.55, 1.65, {"bone": "upper_arm_l"}), (ey, ex, ez, 1.5, 1.7, {"bone": "upper_arm_l"}), (lerp(ey, wyy, .7), lerp(ex, wx, .7), ez - .4, 1.7, 2.6, {"bone": "lower_arm_l"}), (wyy - .4, wx, wz - 1.8, 1.2, 3.0, {"bone": "lower_arm_l"})], c=.5, smooth=2, two_sided=True, caps=[True, False], loose=[0, .4])
    k.cut(["sleeve_l"], y=[-9, wyy + 1.6], z=[wz + .3, 99])
    k.fringe(["sleeve_*"], wyy + 1.4, wyy - .6)
    # a doctor's flat cap, moth-eaten, and the neck-cloth
    k.block("cap", "robe", "head", [0, hy + hh * 1.10, hz - .3], (hw * 1.5, .34, hd * 1.45), rot=[-8, 45, 0], c=.3, lopsided=True)
    k.slices("capband", "robe", "head", [(hy + hh * 1.0, 0, hz - .1, hw * 1.04, hd * 1.02), (hy + hh * .52, 0, hz - .05, hw * 1.08, hd * 1.05)], c=.7, two_sided=True, caps=[True, False])
    k.tint("trim", .9, ["capband"], y=[hy + hh * .52, hy + hh * .72])
    k.slices("ruff", "wax", "neck", [(g["neck_y"] + 1.1, 0, fs + .9, 1.9, 1.8), (g["neck_y"] + .2, 0, fs + .6, 2.7, 2.5)], c=.6, two_sided=True, caps=[False, False])
    k.fringe(["ruff"], g["neck_y"] + .9, g["neck_y"] + .1)
    # candles in their own wax
    for i, (x, z, h, lit) in enumerate(((3.6, -.3, 3.0, 1), (5.0, .4, 1.9, 1), (4.4, -1.6, 4.2, 0), (-3.4, -.6, 3.7, 1), (-4.8, .3, 2.4, 0), (-4.3, -1.8, 1.7, 1))):
        y = sy + 1.7 - .16 * abs(x)
        k.slices("candle%d" % i, "wax", "chest", [(y + h, x, fs + z, .42, .42), (y + .5, x, fs + z, .46, .46), (y - .3, x * 1.03, fs + z, 1.0, .95), (y - 1.1, x * 1.06, fs + z + .3, .5, .5)], c=.2, smooth=1, lopsided=True)
        if lit:
            k.tube("candleflame%d" % i, "flame", "chest", [[x, y + h - .05, fs + z, .10, .10], [x, y + h + .35, fs + z, .26, .26], [x, y + h + 1.1, fs + z, .03, .03]], loose=[.1 + .1 * i, .1 + .1 * i], lopsided=True)
    for i, (x, l) in enumerate(((3.9, 3.0), (-3.8, 3.8), (-4.8, 2.2), (4.9, 1.7))):
        k.tube("drip%d" % i, "wax", "chest", [[x, sy + 1.0, fs + 1.4, .30, .22], [x * 1.05, sy + 1.0 - l * .6, fs + 2.4, .22, .16], [x * 1.05, sy + 1.0 - l, fs + 2.5, .05, .05]], smooth=2, lopsided=True)
    # the book lies open on the left hand, chained to its wrist
    k.bone("book", [wx, wyy - 1.35 * s, wz + .1 * s], "hand_l")
    bx, by, bz = wx - .1, wyy - 1.55 * s, wz + .1 * s
    # in the hand's own frame: the palm looks inward (-x); the book lies on it, its spine along y
    B = dict(lopsided=True)
    k.block("bookspine", "board", "book", [bx - .9, by, bz], (.35, 4.4, .6), c=.15, **B)
    for sd in (1, -1):
        q = "a" if sd > 0 else "b"
        k.block("bookboard_" + q, "board", "book", [bx - 1.15, by, bz + sd * 3.1], (.22, 4.6, 3.0), rot=[0, sd * -9, 0], c=.1, **B)
        k.block("bookleaves_" + q, "leaf", "book", [bx - 1.75, by, bz + sd * 2.85], (.50, 4.2, 2.65), rot=[0, sd * -9, 0], c=.12, **B)
        k.tint("ink", .8, ["bookleaves_" + q], space="part", y=[-3.4, 3.4], z=[-2.0, 2.0], spots={"scale": .55, "min": .50, "seed": 21 + sd, "stretch": [1, .8, 3.5]})
        for e, yy in enumerate((4.2, -4.2)):
            k.block("bookcorner_%s%d" % (q, e), "trim", "book", [bx - 1.12, by + yy, bz + sd * 5.55], (.30, .55, .6), rot=[0, sd * -9, 0], **B)
    for i in range(3):                                                # what turns
        k.bone("page%d" % i, [bx - 2.0, by, bz], "book")
        k.block("page%d" % i, "leaf", "page%d" % i, [bx - 2.0 - 2.35, by, bz], (2.35, 4.05 - .1 * i, .05), two_sided=False, **B)
        k.tint("ink", .7, ["page%d" % i], space="part", y=[-3.2, 3.2], x=[-1.8, 1.8], spots={"scale": .55, "min": .52, "seed": 31 + i, "stretch": [3.5, .8, 1]})
    k.tint("leaf_deep", .5, ["bookleaves_*", "page*"], spots={"scale": 1.4, "min": .6, "seed": 7})
    k.tint("board_deep", .7, ["bookboard_*", "bookspine"], spots={"scale": 1.2, "min": .5, "seed": 8})
    k.slices("shackle", "iron", "lower_arm_l", [(wyy + 1.5, wx, wz - .1, 1.05, 1.15), (wyy + .5, wx, wz, 1.05, 1.15)], c=.35, **B)
    for i in range(6):
        t = i / 5
        k.block("chain%d" % i, "iron", "hand_l" if i < 3 else "book", [wx + .9 - .3 * t, wyy + .6 - 3.0 * t - 2.0 * t * (1 - t), wz + 1.0 + 1.6 * t], (.34 if i % 2 else .13, .52, .13 if i % 2 else .34), rot=[-22, 0, 0], **B)
    # dry bone, not a spotted hide: the kit's blotches go, the hollows are darkened instead
    k.paint = [q for q in k.paint if not (q.get("color") in ("deep", "light") and "spots" in q and any(x in q.get("parts", []) for x in ("leg_*", "palm_*")))]
    k.tint("deep", .45, ["leg_*", "arm_*", "skull", "foot_*", "toe*", "palm_*", "finger*", "rgt_*"], spots={"scale": 1.0, "min": .5, "seed": 5, "stretch": [.45, 3.2, .45]})
    k.tint("deep", .6, ["skull", "jaw", "cheek_*"], y=[0, hy - hh * .2], soft=.8)
    k.life["points"]["weapon_l"] = {"bone": "hand_l", "at": [r(bx), r(by), r(bz)]}
    k.coats = {"reader": {}}
    leaves(k, ["book*", "page*"], "book", [bx - 1.4, by, bz])
    k.look = {"rim": .36, "glow_energy": 2.2, "hot_peak": .9}
    k.extra.update(grand=True, hot=["rear", "gaze", "signature"])
    _lich_clips(k)
    return k


def _lich_clips(k):
    u, P = k.u, Poser(k)
    open_, shut = fist("r", -.1), fist("r", 1.0)
    loose_ = fist("r", .35)
    turn = lambda a, b, c: {"page0": [0, a, 0], "page1": [0, b, 0], "page2": [0, c, 0]}      # noqa: E731
    lies = turn(74, 66, -70)
    # the book is held flat before it: its leaves look up at the face
    flat = ((-1, 0, 0), (0, -.45, -.89))
    gf = {"leg_l": [.4, 0, 1.8], "leg_r": [-.5, 0, -1.4]}
    stand = {"pose": mix({"body": [6, 0, 0, 0, -1.0 * u, -.5 * u], "spine": [12, 0, 0], "chest": [16, 0, 0], "neck": [6, 0, 0], "head": [6, 6, 0]}, loose_, lies), "feet": gf, "R": (-3.6, 25.5, 15.5), "L": (4.2, 17.0, 15.0), "book": 1}

    def solve(m):
        """The left wrist so that the open book looks up at it (or at him, `book` 2)."""
        return m
    lift = [{"bone": "chest", "ch": "rx", "amp": 1.0, "at": .1}, {"bone": "head", "ch": "ry", "amp": 7, "at": .3}, {"bone": "upper_arm_r", "ch": "rx", "amp": 2.0, "at": .4}, {"bone": "sway1", "ch": "rx", "amp": 2.0, "at": .5}]
    pages = [{"bone": "page0", "ch": "ry", "amp": 66, "at": .0}, {"bone": "page1", "ch": "ry", "amp": 58, "at": .13}]
    for m_ in (stand,):
        m_["palm_up"] = flat
    keys_ = P.keys

    def keys(name, moments):
        """As Poser.keys, with the book laid open upward or towards him."""
        rows = []
        for m in moments:
            m = dict(m)
            up = m.pop("palm_up", None)
            m.pop("book", None)
            if up:
                m["palm"] = up
            rows.append(m)
        return keys_(name, rows)
    P.keys = keys
    lord_clips(k, P, dict(stand, pose=mix(stand["pose"], {"page0": [0, -74, 0], "page1": [0, -66, 0]})), {q: v for q, v in stand.items() if q != "feet"}, lift + pages, 5.6, stride=1.1, run=2.0)
    book_at = {"L": (5.5, 24.0, 13.0), "palm_up": flat}
    # PARRY: it unfolds, all of it, and one closed fist stands over its head
    high = dict({"pose": mix({"body": [-4, 6, 0, 0, .8 * u, -.8 * u], "spine": [-10, 4, 0], "chest": [-14, 8, 6], "neck": [-4, 0, 0], "head": [18, -10, 0], "jaw": [14, 0, 0]}, shut, lies), "feet": {"leg_l": [.5, 0, 2.4], "leg_r": [-.6, 0, -2.8]}, "R": (-7.5, 53.0, 1.0)}, **book_at)
    high1 = dict(high, R=(-7.0, 52.5, -1.5), pose=mix(high["pose"], {"chest": [-4, 0, 0]}))
    down = dict({"pose": mix({"body": [18, 0, 0, 0, -3.4 * u, 2.4 * u], "spine": [14, 0, 0], "chest": [22, 4, 0], "head": [-30, 0, 0], "jaw": [22, 0, 0]}, shut, lies), "feet": {"leg_l": [.5, 0, 1.2], "leg_r": [-.6, 0, 4.4]}, "R": (-2.5, 8.0, 25.0)}, L=(8.0, 18.0, 17.0), palm_up=flat)
    P.once("rear", [dict(stand, t=0), dict(high, t=.55), dict(high, t=.8), dict(high1, t=1)], 1.0)
    P.once("strike", [dict(high1, t=0), dict(down, t=.32, R=(-6.0, 43.0, 18.0), pose=mix(down["pose"], {"body": [-9, 0, 0, 0, 2.0 * u, 0], "chest": [-10, 0, 0]})), dict(down, t=LAND + .02), dict(down, t=.8), dict(stand, t=1)], .5)
    # NO PARRY: it goes down between its knees and spreads its hands; the book hangs from the left one, leaves down
    wide = {"pose": mix({"body": [12, 0, 0, 0, -8.6 * u, -1.0 * u], "spine": [14, 0, 0], "chest": [16, 0, 0], "neck": [4, 0, 0], "head": [-34, 0, 0], "jaw": [26, 0, 0]}, open_, turn(30, 0, -30)), "feet": {"leg_l": [2.6, 0, 2.6], "leg_r": [-2.6, 0, 2.6]}, "R": (-22.5, 26.0, 7.0), "L": (22.0, 25.5, 7.0), "palm_up": ((.96, 0, .28), (0, -1, 0)), "palm_r": 1}
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [2, 0, 0, 0, -.7 * u, 0]}), R=(-22.5, 26.5, 4.0), L=(22.0, 26.0, 4.0))
    clap = dict(wide, pose=mix(wide["pose"], {"body": [6, 0, 0, 0, .6 * u, 2.4 * u], "chest": [8, 0, 0], "head": [-10, 0, 0]}), R=(-3.4, 19.0, 24.0), L=(5.0, 19.0, 23.0))
    cross = dict(clap, R=(9.0, 17.0, 17.0), L=(-6.0, 21.0, 18.0), pose=mix(clap["pose"], {"chest": [0, 14, 0]}))
    for m_ in (wide, wide1, clap, cross):
        m_.pop("palm_r", None)
    P.once("rear2", [dict(stand, t=0), dict(wide, t=.58), dict(wide, t=.82), dict(wide1, t=1)], 1.0)
    P.once("strike2", [dict(wide1, t=0), dict(clap, t=LAND), dict(cross, t=.76), dict(stand, t=1)], .5)
    # LOOK AWAY: quite still, bent forward over the shut book, and only the face comes nearer
    stare = {"pose": mix({"body": [14, 0, 0, 0, -1.6 * u, .8 * u], "spine": [16, 0, 0], "chest": [18, 0, 0], "neck": [20, 0, 0], "head": [-42, 0, 0], "jaw": [4, 0, 0]}, loose_, turn(80, 78, 76)), "feet": gf, "R": (-2.6, 21.0, 14.0), "L": (3.2, 17.0, 14.0), "palm_up": flat}
    near = dict(stare, pose=mix(stare["pose"], {"body": [4, 0, 0, 0, 0, 1.0 * u], "neck": [8, 0, 0], "head": [-10, 0, 0], "jaw": [24, 0, 0]}))
    P.once("gaze", [dict(stand, t=0), dict(stare, t=.18), dict(stare, t=.50), dict(near, t=.80), dict(near, t=.90, pose=mix(near["pose"], {"jaw": [14, 0, 0], "head": [-3, 0, 0]})), dict(stand, t=1)], 2.0)
    # the false one: the fist goes up, and the pages have stopped turning; the fist opens
    lie = dict(high, pose=mix({q: v for q, v in high["pose"].items() if not q.startswith("page")}, turn(20, 6, -8)))
    P.once("feint", [dict(stand, t=0), dict(lie, t=.30), dict(lie, t=.46), dict(lie, t=.54, pose=mix({q: v for q, v in lie["pose"].items() if not q.startswith("fist")}, open_)), dict(wide, t=.76), dict(wide, t=.9), dict(wide1, t=1)], 1.7)
    # ... and one sees it in its outline: the book is shut and hugged to the breast, the arm crooked, not stretched
    lie = dict(lie, pose=mix({q: v for q, v in lie["pose"].items() if not q.startswith("page")}, turn(82, 80, 78), {"body": [4, -8, 4], "spine": [4, -4, 2], "chest": [6, -6, 5], "head": [-4, 14, -6]}), R=(-14.5, 49.0, .5), L=(3.2, 25.0, 10.5), palm_up=((-.9, .35, -.1), (0, -.2, -.98)))
    own_shape(P, k, [dict(lie, t=.35), dict(lie, t=.46), dict(lie, t=.54, pose=mix({q: v for q, v in lie["pose"].items() if not q.startswith("fist")}, open_))], .76, dict(wide, t=.76))
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike2"}
    # the plain blow: a long finger laid on him, from the page
    cock = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if not q.startswith("fist")}, fist("r", .1), {"body": [-2, -8, 0, 0, -.6 * u, -1.2 * u], "chest": [-6, -8, 0], "head": [-8, 14, 0]}), R=(-6.5, 20.5, -3.0), L=(3.0, 18.0, 14.0))
    jab = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if not q.startswith("fist")}, fist("r", .1), {"body": [4, 16, 0, 0, -1.4 * u, 1.8 * u], "chest": [4, 16, 0], "head": [-20, -26, 0], "jaw": [16, 0, 0]}), R=(-3.0, 22.0, 30.0), feet={"leg_l": [.4, 0, 1.0], "leg_r": [-.5, 0, 3.8]})
    P.once("blow", [dict(stand, t=0), dict(cock, t=.30), dict(cock, t=.5), dict(jab, t=.5 + LAND / 2), dict(jab, t=.87), dict(stand, t=1)], 1.3)
    P.once("hurt", [dict(stand, t=0), dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-6, 8, 3, 0, 0, -1.4 * u], "chest": [-16, 8, 6], "head": [-20, -12, 10], "jaw": [20, 0, 0]}), R=(-9.0, 27.0, 10.0), L=(5.0, 24.0, 13.0)), dict(stand, t=1)], .34)
    # staggered: it folds up like a rule, the book on the ground before it, and gathers itself over that
    back = {"pose": mix({"body": [-16, 10, 5, 0, -.8 * u, -3.0 * u], "spine": [-8, 0, 0], "chest": [-18, 10, 8], "head": [-20, -10, 10], "jaw": [30, 0, 0]}, open_, lies), "feet": {"leg_l": [.6, 0, .6], "leg_r": [-1.0, 0, -6.4]}, "R": (-17.0, 34.0, 4.0), "L": (14.0, 30.0, 8.0), "palm_up": flat}
    fold = {"pose": mix({"body": [22, 0, 0, 0, -10.4 * u, -1.0 * u], "spine": [20, 0, 0], "chest": [20, 0, 0], "neck": [6, 0, 0], "head": [-6, 0, 0], "jaw": [12, 0, 0]}, open_, turn(40, 10, -40)), "feet": {"leg_l": [1.4, 0, 3.2], "leg_r": [-1.4, 0, -3.4, 14]}, "R": (-8.5, 2.6, 17.0), "L": (5.0, 5.0, 16.0), "palm_up": ((-1, 0, 0), (0, 0, -1))}
    P.once("reel", [dict(stand, t=0), dict(back, t=.14), dict(fold, t=.36), dict(fold, t=.55, pose=mix(fold["pose"], {"chest": [4, 0, 0], "head": [6, 6, 0]})), dict(fold, t=.74), dict(stand, t=1)], 1.9)
    # at rest it reads on
    p, f = P.held(dict(stand, pose=mix(stand["pose"], {"spine": [4, 0, 0], "neck": [10, 0, 0], "head": [10, 0, 0]})))
    p["page0"] = [0, 0, 0]
    k.loop("rest", p, [{"bone": "page0", "ch": "ry", "amp": 72}, {"bone": "chest", "ch": "rx", "amp": .8, "at": .2}, {"bone": "head", "ch": "ry", "amp": 5, "at": .1}], 7.0, feet=f)
    # seen: a page more; then the head comes up and up
    read = dict(stand, pose=mix(stand["pose"], {"neck": [10, 0, 0], "head": [10, 0, 0]}))
    rise = dict(high, R=(-8.5, 24.0, 10.0), L=(5.0, 24.0, 12.0), pose=mix({q: v for q, v in high["pose"].items() if not q.startswith("fist")}, loose_, {"head": [6, 0, 0], "jaw": [10, 0, 0]}))
    point = dict(rise, R=(-3.5, 33.0, 23.0), pose=mix({q: v for q, v in rise["pose"].items() if not q.startswith("fist")}, fist("r", .1), {"body": [6, 8, 0], "head": [-6, 0, 0]}))
    P.once("signature", [dict(read, t=0), dict(read, t=.10, pose=mix({q: v for q, v in read["pose"].items() if q != "page0"}, {"page0": [0, -74, 0]})), dict(read, t=.24, pose=mix({q: v for q, v in read["pose"].items() if q != "page0"}, {"page0": [0, -74, 0], "neck": [-14, 0, 0], "head": [-24, 0, 0]})), dict(rise, t=.50), dict(point, t=.68), dict(point, t=.84), dict(stand, t=1)], 3.8)
    # it writes on the air: the book held up open beside it, one long finger high, a stroke down, across, and round; it may stand so with the
    # hand up as long as the hall wants, and then the hand comes down through what it wrote
    one = fist("r", .1)
    w0 = {"pose": mix({"body": [0, 4, 0, 0, .2 * u, -.4 * u], "spine": [-2, 2, 0], "chest": [-2, 6, 3], "neck": [0, 0, 0], "head": [-2, -6, 0], "jaw": [6, 0, 0]}, one, lies), "feet": {"leg_l": [.5, 0, 1.0], "leg_r": [-.5, 0, -2.2]}, "R": (-5.0, 46.0, 19.0), "L": (11.0, 25.0, 9.0), "palm_up": flat}
    at_ = lambda x, y, z=17.0, j=0, h=0, **q: dict(w0, R=(x, y, z), pose=mix(w0["pose"], {"head": [j * .4 - 4, h, 0], "jaw": [j, 0, 0]}), **q)      # noqa: E731
    up_ = at_(-4.0, 48.5, 17.0, 12)
    P.once("write", [dict(stand, t=0), dict(w0, t=.22), dict(at_(-5.0, 30.0, 22.0, 4, 2), t=.36), dict(at_(3.0, 38.0, 21.0, 8, -6), t=.48), dict(at_(-13.0, 39.0, 18.0, 4, 8), t=.60), dict(at_(-4.0, 29.0, 22.0, 8, 2), t=.72), dict(at_(4.0, 33.0, 21.0, 4, -6), t=.82), dict(up_, t=1)], 1.2)
    k.extra["still"] = {"write": 1}
    press = dict(w0, pose=mix({q: v for q, v in w0["pose"].items() if not q.startswith("fist")}, open_, {"body": [14, 4, 0, 0, -2.6 * u, 1.6 * u], "spine": [10, 0, 0], "chest": [14, 0, 0], "head": [-16, 6, 0], "jaw": [22, 0, 0]}), R=(-4.0, 20.0, 24.0), feet={"leg_l": [.5, 0, 3.0], "leg_r": [-.5, 0, -2.2]})
    P.once("write_end", [dict(up_, t=0), dict(press, t=.40), dict(press, t=.66), dict(stand, t=1)], .6)
    # somebody is there: the finger stays on the line, and only the face comes up
    P.once("notice", [dict(stand, t=0), dict(stand, t=.30, pose=mix(stand["pose"], {"neck": [-10, 0, 0], "head": [-16, 8, 8], "jaw": [8, 0, 0]}), R=(-3.0, 21.0, 16.0)), dict(stand, t=.72, pose=mix(stand["pose"], {"neck": [-12, 0, 0], "chest": [-4, 0, 0], "head": [-16, -8, -8], "jaw": [4, 0, 0]}), R=(-3.0, 21.0, 16.0)), dict(stand, t=1)], 1.6)
    hung(k, "sway", "sway1")
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


@end_of("boss_bone_lich")
def _pages_settle(spec, clip, A):
    """Its fire goes out, and the loose leaves of the book go up in the draught of it, and settle."""
    A.drape(["sway", "sway1"], .4, .85, [(a, c) for a in range(-80, 81, 10) for c in range(-80, 81, 10)])
    A.scene(2.4)
    for i, (up, ahead, side, yaw, t0) in enumerate(((.95, .55, .70, 130, .04), (.70, .95, -.35, -160, .10), (.50, .30, 1.10, 220, .0))):
        at_ = A.at("page%d" % i)
        f = A.flat(A.axis("head", (0, 0, 1)))
        s = np.array([f[2], 0, -f[0]])
        path = [(t0, None, None)]
        for j in range(1, 9):
            q = j / 8
            p = at_ * [1, 0, 1] + f * ahead * q + s * (side * q + .12 * math.sin(q * 9 + i))
            h = at_[1] + (up - at_[1]) * math.sin(min(1, q * 2.2) * math.pi / 2) if q < .45 else up * (1 - (q - .45) / .55) ** 1.1 + .03
            p[1] = max(.03, h)
            rock = 40 * (1 - q) * math.sin(q * 11 + i)
            path.append((t0 + (.98 - t0) * q, p, dict(roll=90 + rock, lean=rock * .6, yaw=yaw * q)))
        A.roll("page%d" % i, path)


# ------------------------------------------------------------------ the goblin warchief

@lord
def boss_goblin_warchief():
    k = Kit("boss_goblin_warchief", "The goblin warchief: twice as broad as any of them, a cooking pot for a crown, and on his back the throne he does not trust them with: every shield they ever took, lashed into a fan. It opens when he means it.", .22)
    H = 27.0
    goblin_body(k, H, sh=5.4, shy=.67, chest=(4.3, 3.2), waist=(4.0, 3.4), hips=(3.7, 2.9), belly=(4.7, 4.1, 1.2), thick=1.22, head=(3.5, 3.9, 3.4), hand=1.7, foot=(1.5, 3.0, .75), hipx=2.4, fore=(1.6, 4.0), arm=.43, neck_y=H * .70, head_y=H * .84)
    std_mats(k, skin="#4b5031", deep="#2a2e1c", light="#7d7a4a", inner="#a8664c", eye="#f2c53a", hide="#5a4230", hide_deep="#33251a", iron="#6d6b66", iron_deep="#3b3a38", rust="#75472a", wood="#6b4a2e", wood_deep="#3f2b1a", red="#5f2c26", blue="#35424f", ochre="#8a703c", sallow="#8a7440", seam="#a58a72", dirt="#2a2218", bone="#c3b48f", rope="#87734a", gold="#a98436", fur="#54463a", fur_deep="#30271f", soot="#1c1a19", black="#26221f", white="#b9b09a")
    for m, kd, f in (("hide", "leather", {}), ("iron", "metal", {}), ("gold", "metal", {}), ("wood", "matte", dict(grain=.16, streak=4)), ("red", "matte", dict(grain=.12)), ("blue", "matte", dict(grain=.12)), ("ochre", "matte", dict(grain=.12)), ("black", "matte", dict(grain=.1)), ("white", "matte", dict(grain=.1)), ("bone", "matte", {}), ("rope", "matte", {}), ("fur", "hair", dict(grain=.26, streak=3)), ("soot", "matte", {})):
        k.mat(m, kd, **f)
    face(k, crown=.74, nose="hook", nose_size=(1.5, 1.2), ear="long", ear_len=1.35, ear_up=.30, eye=(.46, .06, .20, .15), jaw=(1.02, .44, 1.08), brow=(.98, .30, .18), tusks=[(.60, 1.5, .26, True), (.36, .9, .20, False)], cheek=1.14)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    wx, wyy, wz = g["wrist"]
    one_hand(k, ["finger*", "claw*", "palm_l", "thumb_l"])
    k.bone("sway", [0, hip + .4, 0], "body")
    # the throne: a frame of poles on straps, the fan of shields on two hinges, and one that stays behind his head
    bz = fs * .5 - 4.6
    k.tube("pole_l", "wood", "chest", [[2.2, hip + 1.0, bz + .6, .42, .42], [3.0, sy + 6.0, bz - .6, .36, .36]])
    for i, y in enumerate((hip + 3.0, cy + .5, sy + 3.0)):
        k.tube("rung%d" % i, "wood", "chest", [[-3.4, y, bz + .2 - .14 * i, .34, .34], [3.4, y, bz + .2 - .14 * i, .34, .34]])
    k.block("seat", "wood", "chest", [0, hip + 3.2, bz - 2.0], (3.0, .35, 1.9), rot=[8, 0, 0])
    k.tube("strap_l", "hide", "chest", [[2.6, sy + 1.6, bz + .6, .6, .12], [2.9, sy + 1.3, fs + 1.6, .6, .12], [2.6, cy, fs + 3.0, .6, .12], [3.3, wy + .6, 1.6, .6, .12], [2.6, hip + 2.2, bz + .8, .6, .12]], two_sided=True, up=[0, 0, 1])
    k.bone("fan_l", [1.6, sy + 1.0, bz - .6], "chest", True)

    def disc(name, bone, x, y, z, R, mat, sign, turn=0, mirror=False, dz=0.0):
        kw = {} if mirror else dict(lopsided=True)
        n = "_l" if mirror else ""
        k.block(name + "_board" + n, mat, bone, [x, y, z + dz], (R, R, .24), c=R * .58, rot=[0, 0, turn], mirror=mirror, **kw)
        k.block(name + "_rim" + n, "iron", bone, [x, y, z + dz - .05], (R * 1.07, R * 1.07, .15), c=R * .62, rot=[0, 0, turn], mirror=mirror, **kw)
        k.block(name + "_boss" + n, "gold" if sign == "sun" else "iron", bone, [x, y, z + dz + .5], (R * .26, R * .26, .42), c=R * .13, taper=.55, rot=[0, 0, turn], mirror=mirror, **kw)
        pt = name + "_board" + n
        if sign == "cross":
            k.tint("white", .95, [pt], space="part", ax=[0, R * .16])
            k.tint("white", .95, [pt], space="part", y=[-R * .16, R * .16])
        elif sign == "half":
            k.tint("white", .95, [pt], space="part", x=[0, 9])
        elif sign == "ring":
            k.tint("black", .95, [pt], space="part", ax=[0, R * .55], y=[-R * .55, R * .55])
        elif sign == "bars":
            for q in (-.62, 0, .62):
                k.tint("ochre", .95, [pt], space="part", x=[q * R - R * .13, q * R + R * .13])
    hx0, hy0 = 1.6, sy + 1.0
    fan = [(100, 11.0, 3.7, "red", "cross"), (62, 11.6, 4.0, "ochre", "ring"), (26, 11.0, 3.6, "blue", "half")]
    other_side = [(100, 10.6, 3.9, "wood", "bars"), (63, 11.8, 3.6, "blue", "cross"), (24, 11.2, 4.1, "red", "ring")]
    for sd, rows in ((1, fan), (-1, other_side)):
        for i, (deg, L, R, mat, sign) in enumerate(rows):
            a_ = math.radians(deg)
            x, y = sd * (hx0 + math.cos(a_) * L), hy0 + math.sin(a_) * L
            nm = "shield%s%d" % ("a" if sd > 0 else "b", i)
            disc(nm, "fan_l" if sd > 0 else "fan_r", x, y, bz - 1.3, R, mat, sign, turn=sd * (deg - 90), dz=-.55 * i - (0 if sd > 0 else 1.7))
            k.tube(nm + "_arm", "wood", "fan_l" if sd > 0 else "fan_r", [[sd * hx0, hy0, bz - 1.7 - .55 * i - (0 if sd > 0 else 1.7), .30, .30], [x, y, bz - 1.7 - .55 * i - (0 if sd > 0 else 1.7), .24, .24]], lopsided=True)
    disc("shieldmid", "chest", 0, sy + 9.4, bz - .3, 4.4, "black", "sun")
    k.tint("rust", .6, ["shield*_rim", "shield*_boss"], spots={"scale": .8, "min": .5, "seed": 6})
    k.tint("wood_deep", .75, ["shield*_board"], spots={"scale": 1.0, "min": .64, "seed": 16, "stretch": [.5, 2.4, 1]})
    k.cut(["shielda2_board", "shieldb0_board", "shieldb2_board"], spots={"scale": 1.5, "min": .80, "seed": 26, "kind": "cells"})
    # the crown: a pot, its handle over one ear, a rim of spoons
    k.bone("pot", [0, hy + hh * .62, hz - .1], "head")
    k.slices("pot_wall", "iron", "pot", [(hy + hh * 1.50, 0, hz - .3, hw * .98, hd * .98), (hy + hh * 1.30, 0, hz - .25, hw * 1.14, hd * 1.12), (hy + hh * .62, 0, hz - .1, hw * 1.12, hd * 1.10), (hy + hh * .48, 0, hz - .1, hw * 1.22, hd * 1.20)], c=hw * .5, smooth=2, two_sided=True, caps=[True, False])
    k.tint("soot", .8, ["pot_wall"], y=[hy + hh * 1.02, 99], soft=1.6)
    k.tint("rust", .7, ["pot_wall"], spots={"scale": 1.0, "min": .56, "seed": 9})
    k.tube("pot_handle", "iron", "pot", [[hw * 1.0, hy + hh * .98, hz - hd * .3, .34, .24], [hw * 1.9, hy + hh * 1.16, hz - hd * .7, .32, .22], [hw * 2.9, hy + hh * 1.12, hz - hd * 1.1, .42, .22]], lopsided=True)
    for i, (a_, l) in enumerate(((-.62, 2.4), (0, 3.2), (.62, 2.6))):   # spoons stuck in its band for points
        x, z = math.sin(a_) * hw * 1.18, hz - .1 + math.cos(a_) * hd * 1.16
        k.tube("spoon%d" % i, "gold", "pot", [[x, hy + hh * .55, z, .20, .12], [x * 1.04, hy + hh * .55 + l, z + .15, .20, .12], [x * 1.05, hy + hh * .55 + l + .5, z + .2, .52, .16], [x * 1.05, hy + hh * .55 + l + 1.4, z + .15, .40, .12]], lopsided=True)
    k.slices("potband", "hide", "pot", [(hy + hh * .92, 0, hz - .12, hw * 1.18, hd * 1.16), (hy + hh * .72, 0, hz - .1, hw * 1.18, hd * 1.16)], c=hw * .5, two_sided=True, caps=[False, False])
    # his dress: wolfskin, a belly-plate that was a pan, belts of other people's buckles
    skirt(k, "mantle", "fur", "chest", sy + 1.7, sy - 3.0, 2.8, 2.4, 6.0, 3.9, fs * .9, fs * .8, hem=.5)
    k.tint("fur_deep", .7, ["mantle"], spots={"scale": .8, "min": .5, "seed": 3, "stretch": [1, .3, 1]})
    k.block("bellypan", "iron", "spine", [0, wy + .2, 5.0], (2.7, 2.7, .42), c=1.4, taper=.8, rot=[-6, 0, 0])
    k.tint("rust", .7, ["bellypan"], spots={"scale": .9, "min": .52, "seed": 19})
    skirt(k, "loin", "hide", "body", hip + 1.2, hip - 5.4, 4.2, 3.5, 4.5, 3.8, hem=.5, bone2="sway")
    k.tint("hide_deep", .65, ["loin", "strap_*"], spots={"scale": .9, "min": .54, "seed": 2})
    for i, (y, w) in enumerate(((hip + 1.7, 4.3), (hip + .7, 4.4))):
        k.slices("belt%d" % i, "hide", "body", [(y + .45, 0, .2, w, w * .85), (y - .3, 0, .2, w, w * .85)], c=1.2)
        k.block("buckle%d" % i, "gold" if i else "iron", "body", [.9 - 1.6 * i, y + .05, w * .85 + .3], (.8, .62, .2), c=.15, lopsided=True)
    for i, x in enumerate((-2.6, -1.7, 1.8, 2.7)):
        k.block("tooth_charm%d" % i, "bone", "chest", [x, cy + 1.8 - .3 * abs(x), fs + 2.6 - .1 * x * x], (.24, .62, .24), taper=.4, rot=[90, 0, 0], lopsided=True)
    # a cleaver as long as his arm, and a chain with a lump on it
    x, y, z = grip_r(k)
    k.tube("cl_grip", "wood", "hand_r", [[x, y, z - 1.8, .42, .44], [x, y, z + 1.8, .36, .40]])
    k.tube("cl_blade", "iron", "hand_r", [[x, y - .3, z + 1.8, .20, .9], [x, y - .9, z + 3.2, .19, 1.6], [x, y - 1.1, z + 10.6, .16, 2.1], [x, y - .1, z + 12.6, .08, .9]])
    # whetted till it shines, and toothed with limewash: it has to be seen against a black roof, and he knows it
    k.colors.update({"whet": "#e6ebe6", "lime": "#d8d2bd"})
    k.mat("whet", "matte", "whet", grain=.05)
    k.tube("cl_edge", "whet", "hand_r", [[x, y - 2.35, z + 3.0, .13, .34], [x, y - 3.0, z + 7.0, .13, .40], [x, y - 3.1, z + 10.6, .12, .40], [x, y - .9, z + 12.9, .07, .30]])
    k.tint("rust", .6, ["cl_blade"], spots={"scale": 1.0, "min": .5, "seed": 29})
    k.tint("lime", .8, ["cl_blade"], spots={"scale": .55, "min": .60, "seed": 6, "stretch": [1, .3, 1]})
    k.cut(["cl_blade", "cl_edge"], ball={"at": [r(x), r(y - 3.4), r(z + 7.0)], "r": [2, .9, .9]})
    k.cut(["cl_blade", "cl_edge"], ball={"at": [r(x), r(y - 3.4), r(z + 4.6)], "r": [2, .6, .5]})
    lx, ly, lz = -x, y, z
    k.tube("fl_grip", "wood", "hand_l", [[lx, ly, lz - 1.6, .36, .36], [lx, ly, lz + 2.4, .34, .34]], lopsided=True)
    k.bone("flail0", [lx, ly, lz + 2.4], "hand_l")
    k.bone("flail1", [lx, ly, lz + 5.4], "flail0")
    for i in range(6):
        k.block("fl_link%d" % i, "iron", "flail0" if i < 3 else "flail1", [lx, ly, lz + 2.9 + i * 1.0], (.32 if i % 2 else .13, .13 if i % 2 else .32, .62), lopsided=True)
    k.block("fl_lump", "iron", "flail1", [lx, ly, lz + 10.2], (1.5, 1.5, 1.6), c=.7, lopsided=True)
    for i, d in enumerate(((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1))):
        k.tube("fl_spike%d" % i, "iron", "flail1", [[lx + d[0] * 1.2, ly + d[1] * 1.2, lz + 10.2 + d[2] * 1.2, .42, .42], [lx + d[0] * 2.7, ly + d[1] * 2.7, lz + 10.2 + d[2] * 2.7, .05, .05]], up=[0, 0, 1] if d[2] == 0 else [0, 1, 0], lopsided=True)
    k.tint("iron_deep", .6, mats=["iron"], spots={"scale": 1.1, "min": .58, "seed": 39})
    # skin and paint
    k.tint("light", .55, ["torso"], z=[1.0, 99], y=[hip, sy - .5], soft=.8)
    k.tint("deep", .3, ["torso", "arm_*", "leg_*"], spots={"scale": 2.4, "min": .54, "seed": 5, "stretch": [1, .45, 1]})
    k.tint("light", .4, ["nose", "cheek_*", "jaw", "brow"])
    k.tint("inner", .4, ["nose"], y=[0, hy - hh * .12], soft=.4)
    k.tint("deep", .5, ["palm_*", "finger*", "toe*", "foot_*", "rgt_*"])
    body_ = ["torso", "arm_*", "leg_*", "skull", "jaw", "nose", "ear*", "brow", "cheek_*", "neck*", "belly*"]
    k.tint("sallow", .26, body_, spots={"scale": 3.0, "min": .52, "seed": 12})
    k.tint("sallow", .22, body_, spots={"scale": .5, "min": .62, "seed": 13})
    k.tint("deep", .24, body_, spots={"scale": .45, "min": .60, "seed": 44})
    k.tint("dirt", .7, ["arm_*", "leg_*", "torso", "palm_*", "foot_*"], spots={"scale": 1.0, "min": .55, "seed": 31, "stretch": [1, .4, 1]}, y=[0, hip * .55], soft=2.5)
    k.tint("dirt", .55, ["skull", "jaw"], y=[0, hy - hh * .5], soft=1.2)
    for i, (x0, y0, w0, seed) in enumerate(((1.8, cy + 1.2, 2.6, 0), (-2.2, cy - 1.0, 2.2, 0), (hw * .55, hy + hh * .1, .9, 0))):      # old cuts, healed badly
        k.tint("seam", .8, ["torso"] if i < 2 else ["skull", "cheek_*", "brow"], ball={"at": [r(x0), r(y0), r(fs + 1.0 if i < 2 else hz + hd)], "r": [r(w0), .22, 3.0]})
    k.tint("red", .85, ["cheek_*", "brow"], ax=[hw * .5, hw * .8])
    k.tint("red", .8, ["jaw"], ax=[0, hw * .2])
    k.coats = {"chief": {}}
    leaves(k, ["pot_*", "potband", "spoon*"], "pot", [0, hy + hh * .95, hz - .15])
    k.look = {"rim": .3, "eye_shine": .7}
    k.extra.update(grand=True, hot=["rear"])
    _warchief_clips(k)
    return k


def _warchief_clips(k):
    u, P = k.u, Poser(k)
    fan = lambda a, b=None: {"fan_l": [0, 0, r(-a)], "fan_r": [0, 0, r(a if b is None else b)]}      # + shuts it over his head      noqa: E731
    half, open_, shut, down_ = fan(-16), fan(6), fan(-52), fan(38)
    hang = {"flail0": [70, 0, 0], "flail1": [14, 0, 0]}
    gf = {"leg_l": [1.0, 0, 1.6], "leg_r": [-1.0, 0, -1.2]}
    stand = {"pose": mix({"body": [4, -6, 0, 0, -1.8 * u, 0], "chest": [4, -4, 0], "head": [-8, 10, 0]}, half, hang), "feet": gf, "R": (-9.0, 9.0, 5.0), "L": (9.6, 10.0, 4.0), "blade": ((-.10, .62, .78), (0, -.78, .62)), "palm": ((.25, .15, .95), (0, -.95, .15))}
    osc = [{"bone": "chest", "ch": "rx", "amp": 1.6, "at": .1}, {"bone": "head", "ch": "ry", "amp": 9, "at": .35}, {"bone": "body", "ch": "y", "amp": .16 * u, "at": .1}, {"bone": "fan_l", "ch": "rz", "amp": 2.0, "at": .2}, {"bone": "fan_r", "ch": "rz", "amp": -2.0, "at": .2}, {"bone": "flail0", "ch": "rz", "amp": 5, "at": .4}]
    lord_clips(k, P, stand, {q: v for q, v in stand.items() if q != "feet"}, osc, 3.2, stride=1.3, run=2.6)
    for n, a in (("walk", 4), ("run", 8)):
        k.clips[n]["osc"] += [{"bone": "fan_l", "ch": "rz", "amp": a, "k": 2, "at": .1}, {"bone": "fan_r", "ch": "rz", "amp": -a, "k": 2, "at": .1}, {"bone": "flail0", "ch": "rx", "amp": a * 2, "at": .2}]
    # PARRY: up on his toes, the cleaver as high as he can, and the whole fan open behind him
    high = {"pose": mix({"body": [-8, -8, 0, 0, 1.6 * u, -.4 * u], "spine": [-6, 0, 0], "chest": [-10, -8, 0], "head": [14, 14, 0], "jaw": [26, 0, 0]}, open_, hang), "feet": {"leg_l": [1.4, .5, 1.8, 24], "leg_r": [-1.4, .5, -2.2, 24]}, "R": (-6.0, 31.5, .5), "L": (13.5, 14.0, 3.0), "blade": ((.10, .95, -.30), (-.96, .15, .25)), "palm": stand["palm"]}
    high1 = dict(high, R=(-5.5, 31.0, -1.0), pose=mix(high["pose"], {"chest": [-3, 0, 0]}))
    hit = {"pose": mix({"body": [18, 6, 0, 0, -3.6 * u, 2.4 * u], "spine": [8, 4, 0], "chest": [16, 8, 0], "head": [-26, -10, 0], "jaw": [30, 0, 0]}, half, {"flail0": [40, 0, 0], "flail1": [10, 0, 0]}), "feet": {"leg_l": [1.0, 0, 1.0], "leg_r": [-1.0, 0, 3.8]}, "R": (-2.5, 8.8, 16.0), "L": (12.5, 13.0, -2.0), "blade": ((.04, -.30, .95), (0, -.95, -.30)), "palm": stand["palm"]}
    P.once("rear", [dict(stand, t=0), dict(high, t=.5), dict(high, t=.8), dict(high1, t=1)], .9)
    P.once("strike", [dict(high1, t=0), dict(hit, t=.30, R=(-4.0, 27.0, 11.0), blade=((.05, .55, .83), (0, -.83, .55))), dict(hit, t=LAND + .02), dict(hit, t=.78), dict(stand, t=1)], .44)
    # NO PARRY: down on his hams, the fan shut away behind him, the flail out one way and the cleaver the other
    out = {"flail0": [0, 0, 0], "flail1": [0, 0, 0]}
    wide = {"pose": mix({"body": [14, 26, 0, 0, -4.6 * u, -.4 * u], "spine": [6, 6, 0], "chest": [10, 12, 0], "head": [-20, -42, 0], "jaw": [18, 0, 0]}, down_, out), "feet": {"leg_l": [2.0, 0, -3.0], "leg_r": [-2.0, 0, 3.0]}, "R": (-15.0, 14.0, 4.0), "L": (15.5, 15.0, -3.0), "blade": ((-.96, .16, .20), (0, -.2, .98)), "palm": ((.98, .10, -.15), (0, -1, 0))}
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [1, 4, 0, 0, -.4 * u, 0]}))
    front = {"pose": mix({"body": [14, -20, 0, 0, -4.2 * u, 1.0 * u], "spine": [6, -8, 0], "chest": [10, -14, 0], "head": [-22, 38, 0], "jaw": [30, 0, 0]}, down_, out), "feet": {"leg_l": [1.6, 0, 1.6], "leg_r": [-1.6, 0, -1.0]}, "R": (-12.5, 13.0, -4.0), "L": (4.5, 13.5, 14.5), "blade": ((-.80, .10, -.60), (0, -.2, .98)), "palm": ((.05, -.02, 1), (0, -1, 0))}
    past = {"pose": mix({"body": [12, -64, 0, 0, -3.8 * u, .8 * u], "spine": [4, -12, 0], "chest": [8, -22, 0], "head": [-18, 78, 0], "jaw": [24, 0, 0]}, down_, out), "feet": front["feet"], "R": (-8.0, 13.0, -9.0), "L": (-6.0, 14.5, 13.0), "blade": ((-.30, .10, -.95), (0, -.2, .98)), "palm": ((-.90, .05, .42), (0, -1, 0))}
    P.once("rear2", [dict(stand, t=0), dict(stand, t=.26, R=(-14.0, 15.0, 6.0), L=(13.5, 14.0, 2.0), blade=((-.62, .60, .50), (0, -.5, .8))), dict(wide, t=.55), dict(wide, t=.8), dict(wide1, t=1)], .9)
    P.once("strike2", [dict(wide1, t=0), dict(front, t=LAND), dict(past, t=.76), dict(stand, t=1)], .48)
    # the plain blow: the cleaver from his own shoulder
    cock = dict(stand, pose=mix(stand["pose"], {"body": [0, -18, 0, 0, -.6 * u, -.6 * u], "chest": [0, -14, 0], "head": [2, 26, 0]}), R=(-11.0, 18.5, -1.0), blade=((-.35, .62, -.70), (-.5, -.75, -.4)))
    chop = dict(hit, R=(-1.5, 10.5, 14.5), pose=mix({q: v for q, v in hit["pose"].items()}, {"body": [-6, 8, 0, 0, 1.6 * u, 0]}), blade=((.35, -.05, .93), (.7, -.65, -.3)))
    P.once("blow", [dict(stand, t=0), dict(cock, t=.30), dict(cock, t=.5), dict(chop, t=.5 + LAND / 2), dict(chop, t=.87), dict(stand, t=1)], 1.1)
    # for a place where he is not met first: the cleaver goes up and the fan stays shut
    lie = dict(high, pose=mix({q: v for q, v in high["pose"].items() if not q.startswith("fan")}, shut))
    P.once("feint", [dict(stand, t=0), dict(lie, t=.30), dict(lie, t=.46), dict(wide, t=.72), dict(wide, t=.88), dict(wide1, t=1)], 1.5)
    # ... and up go both his arms, flail and all: too much noise for one blow
    lie = dict(lie, pose=mix(lie["pose"], {"body": [0, 8, 0], "chest": [-4, 8, 0], "head": [0, -14, 0], "jaw": [10, 0, 0]}), R=(-7.6, 29.6, .5), L=(13.0, 28.5, 1.0))
    own_shape(P, k, [dict(lie, t=.31), dict(lie, t=.46)], .72, dict(wide, t=.72))
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike2"}
    P.once("hurt", [dict(stand, t=0), dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-6, 10, 5, 0, -.6 * u, -1.4 * u], "chest": [-10, 10, 8], "head": [-14, -16, 12], "jaw": [30, 0, 0], "fan_l": [0, 0, 18], "fan_r": [0, 0, 10]}), R=(-10.0, 11.0, 2.0), L=(11.0, 12.0, 3.0)), dict(stand, t=1)], .32)
    # staggered: the throne pulls him over backwards; he sits, legs out, and works himself up again
    pull = {"pose": mix({"body": [-24, 6, 4, 0, -1.6 * u, -3.0 * u], "chest": [-14, 6, 6], "head": [20, -6, 6], "jaw": [34, 0, 0]}, fan(-34), hang), "feet": {"leg_l": [1.0, 3.0, 5.0, -20], "leg_r": [-1.4, 0, -2.0]}, "R": (-14.0, 22.0, 3.0), "L": (14.5, 21.0, 4.0), "blade": ((-.5, .7, .5), (0, -.6, .8)), "palm": ((.3, .3, .9), (0, -.9, .3))}
    sat = {"pose": mix({"body": [-12, 0, 0, 0, -hip_of(k) * .74, -3.4 * u], "spine": [10, 0, 0], "chest": [12, 0, 0], "head": [8, 0, -8], "jaw": [18, 0, 0]}, fan(-30, 44), {"flail0": [60, 0, 0], "flail1": [20, 0, 0]}), "feet": {"leg_l": [2.4, .6, 8.0, -24], "leg_r": [-2.4, .6, 7.4, -24]}, "R": (-9.5, 3.0, 5.0), "L": (10.0, 3.6, 4.0), "blade": ((-.30, .20, .93), (-1, 0, -.3)), "palm": ((.4, .05, .9), (0, -1, 0))}
    P.once("reel", [dict(stand, t=0), dict(pull, t=.14), dict(sat, t=.32), dict(sat, t=.50, pose=mix(sat["pose"], {"head": [-6, 14, 6]})), dict(sat, t=.66, pose=mix(sat["pose"], {"head": [-10, -14, 6]})), dict(stand, t=1)], 1.9)
    # at rest he sits against his throne, and snores
    p, f = P.held(dict(sat, pose=mix(sat["pose"], {"body": [2, 0, 0], "head": [10, 0, 0], "jaw": [-6, 0, 0]})))
    k.loop("rest", p, [{"bone": "chest", "ch": "rx", "amp": 2.2}, {"bone": "jaw", "ch": "rx", "amp": 7, "at": .15}, {"bone": "head", "ch": "rx", "amp": 2, "at": .2}], 4.2, feet=f)
    # he bangs the flat of the cleaver on the pot
    bang = dict(stand, pose=mix(stand["pose"], {"head": [6, 0, 6], "jaw": [30, 0, 0], "chest": [-4, 0, 0]}), R=(-10.0, 27.5, 6.0), blade=((.95, .25, -.15), (0, .3, .95)))
    off = dict(bang, R=(-12.5, 26.5, 7.0), blade=((.62, .76, -.10), (0, .15, .98)))
    P.once("signature", [dict(stand, t=0), dict(off, t=.16), dict(bang, t=.22), dict(off, t=.29), dict(bang, t=.35), dict(off, t=.42), dict(bang, t=.48), dict(high, t=.64, R=(-14.0, 24.0, 4.0), blade=((-.6, .8, .1), (0, -.1, 1)), L=(14.0, 23.0, 5.0)), dict(high, t=.84, R=(-14.0, 24.0, 4.0), blade=((-.6, .8, .1), (0, -.1, 1)), L=(14.0, 23.0, 5.0), pose=mix(high["pose"], {"head": [-8, -14, 0]})), dict(stand, t=1)], 3.0)
    P.once("notice", [dict(stand, t=0), dict(off, t=.22), dict(bang, t=.34), dict(off, t=.46), dict(bang, t=.58), dict(stand, t=1)], 1.1)
    P.once("idle", [dict(stand, t=0), dict(stand, t=.2, L=(3.0, 11.5, 9.0), pose=mix(stand["pose"], {"head": [20, 0, 0]})), dict(stand, t=.3, L=(1.0, 9.5, 9.5), pose=mix(stand["pose"], {"head": [20, 0, 0]})), dict(stand, t=.4, L=(3.0, 12.0, 9.0), pose=mix(stand["pose"], {"head": [20, 0, 0]})), dict(stand, t=.6, pose=mix(stand["pose"], {"head": [-14, 30, 0], "fan_l": [0, 0, -14], "fan_r": [0, 0, 14]})), dict(stand, t=1)], 5.0)
    laid(k, ["flail0", "flail1"], [("flail1", 0, -4, 40), ("flail0", 0, -4, 110), ("flail1", 0, -4, 60)])
    laid(k, ["sway"], [("sway", 0, -6, 96)])
    laid(k, ["fan_l"], [("fan_l", 2, 4, 90)])
    laid(k, ["fan_r"], [("fan_r", 2, -4, 90)])
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


def hip_of(k):
    return k.geo["hip"]


@end_of("boss_goblin_warchief")
def _throne_comes_down(spec, clip, A):
    """The throne has the last word: its fan claps shut over him. And the pot rolls a circle and lies still."""
    A.drape(["sway"], .4, .8)
    A.hold("fan_l", "fan_r")
    A.scene(2.2)
    A.turn(.02, .16, {"fan_l": [0, 0, 74], "fan_r": [0, 0, -74]})
    A.turn_on(.16, .24, {"fan_l": [0, 0, 66], "fan_r": [0, 0, -68]})
    A.turn_on(.24, .30, {"fan_l": [0, 0, 73], "fan_r": [0, 0, -73]})
    at_ = A.at("pot")
    f = A.flat(A.axis("head", (0, 1, 0)))
    s = np.array([f[2], 0, -f[0]])
    R = 4.45 * A.size / 16
    p, h0 = at_ * [1, 0, 1], math.atan2(f[0], f[2]) - .5
    path, n, turned = [(.08, None, None)], 16, math.radians(236)       # its handle stops it: from the one side round to the other
    for i in range(n + 1):
        q = i / n
        e = 1 - (1 - q) ** 1.8
        a = h0 + 2.2 * e
        if i:
            p = p + np.array([math.sin(a), 0, math.cos(a)]) * R * turned * (e - e0)
        e0 = e
        back = 7 * math.sin(max(0.0, q - .8) * 5 * math.pi)            # and it rocks back a little
        path.append((.20 + .78 * q, p + [0, R + .01, 0], dict(roll=-118 + math.degrees(turned) * e - back, lean=0, yaw=math.degrees(a), lying=1)))
    path.insert(1, (.13, lambda c, b=path[1]: (c + b[1]) / 2 + [0, R * .9, 0], dict(path[1][2])))      # tipped off his head, over its own handle
    A.roll("pot", path)
