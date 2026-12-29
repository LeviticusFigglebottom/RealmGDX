"""Writes the wild beasts of the lands (data/creatures/<id>.json), each from a maker of its own, wild_of_<id>.py.

    python -I -B tools/creatures/make_wild.py [id ...]     writes all, or the named
    python -I -B tools/creatures/make_wild.py --check      writes nothing; exit 1 if a file on disk differs, a foot slides,
                                                           a leg is asked for more than it has, or a body is in the ground

Then bake: godot --headless --path game --script res://tools/creatures/bake_creatures.gd -- only=<id,...>

A maker is a module with SPECIES = {id: function -> Beast}. Lengths are voxels (1/16 m): x to the animal's left, y up from
the ground, z forward. Every row of a path() is placed where it is on the standing animal, so what is drawn is what is
read: (height, forward, half width, half height, bone). rx + leans forward: on `chest` it lowers the shoulders, on `hind`
it lifts the rump, so an arched back is chest + and hind -.

`clips.<gait>.cycle_s` of a clip with a stride is the time one stride takes when the beast goes at its own pace:
stride / cycle_s is its natural speed (m/s). The game plays a gait by the way gone, so no foot slides at another speed.
`track` is what it leaves behind it: see wild_of_*.py `track=`.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import monster_kit as mk                                            # noqa: E402
from monster_kit import Kit, both, lerp, mix, r                      # noqa: E402,F401

OUT = os.path.join(HERE, "..", "..", "data", "creatures")
SLIDE_M, REACH_M, FLOOR_M = .02, .03, .035                           # as game/creatures/tests/test_creatures.gd


class Beast(Kit):
    def __init__(self, sid, doc, texel=.25, size=0.0):
        super().__init__(sid, doc, texel, size)
        self.lies = []                                               # clips in which the trunk comes to rest on the ground
        self.track = None
        self.own_death = False
        self.under = {}                                              # clips whose zero is not the ground (swim): not measured against it
        self.finish = {"all": {"grain": .1, "streak": 3, "top": .07, "under": .16, "edge": .04}, "eye": {"grain": 0.0, "top": 0.0, "under": 0.0, "edge": 0.0}}
        self.mats = {"coat": {"kind": "coat", "color": "coat"}, "eye": {"kind": "eye", "color": "eye"}}
        self.colors = {"eye": "#120d0a", "eye_lit": "#e9e2d2"}

    # ---- shape
    def path(self, name, mat, rows, c=0.0, x=0.0, caps=None, **kw):
        """A loft along a line in the side plane: rows (y, z, half width, half height, bone[, {x, top, bot, c, tilt}]), each
        section square to the line."""
        n = len(rows)
        seg = [math.degrees(math.atan2(rows[i + 1][0] - rows[i][0], rows[i + 1][1] - rows[i][1])) for i in range(n - 1)]
        for i in range(1, n - 1):                                    # no jump of a whole turn
            while seg[i] - seg[i - 1] > 180:
                seg[i] -= 360
            while seg[i] - seg[i - 1] < -180:
                seg[i] += 360
        out = []
        for i, q in enumerate(rows):
            a = seg[0] if i == 0 else seg[-1] if i == n - 1 else (seg[i - 1] + seg[i]) / 2
            o = dict(q[5]) if len(q) > 5 else {}
            d = {"s": r(q[1]), "v": r(q[0]), "w": r(q[2]), "h": r(q[3]), "bone": q[4], "tilt": r(o.pop("tilt", a), 2)}
            xx = o.pop("x", 0) + x
            if xx:
                d["x"] = r(xx)
            d.update(o)
            out.append(d)
        d = {"name": name, "mat": mat, "rings": out}
        if name.endswith("_l"):
            d["mirror"] = True
        if c:
            d["c"] = r(c)
        if caps:
            d["caps"] = caps
        d.update(kw)
        return self.part(d)

    def limb(self, name, parent, joints, bend, rows, mat="coat", c=.1, glide=.25, axis=None):
        """A leg: joints hip ... foot joint, sole; rows (joint, how far on to the next, half width, half depth[, forward[, out]])."""
        self.leg(name, parent, joints, bend, glide, axis=axis)
        n = len(joints) - 1
        out = []
        for q in rows:
            i, t, w, h = q[:4]
            a, b = joints[i], joints[i + 1]
            fw, ox = q[4] if len(q) > 4 else 0, q[5] if len(q) > 5 else 0
            bone = "%s%d" % (name, min(i, n - 1)) if t < .93 else "%s%d" % (name, min(i + 1, n - 1))
            out.append((lerp(a[1], b[1], t), lerp(a[2], b[2], t) + fw, w, h, bone, {"x": lerp(a[0], b[0], t) + ox}))
        return self.path(name, mat, out, c=c)

    def on(self, name, mat, bone, frame, rings, at=None, c=0.0, **kw):
        """A loft in another part's frame (the head's): rings (along, up, half width, half height[, {}])."""
        d = {"name": name, "mat": mat, "bone": bone}
        if frame:
            d["on"] = frame
        if name.endswith("_l"):
            d["mirror"] = True
        if at:
            d["at"] = [r(v) for v in at]
        if c:
            d["c"] = r(c)
        d.update(kw)
        d["rings"] = [dict({"s": r(q[0]), "v": r(q[1]), "w": r(q[2]), "h": r(q[3])}, **(q[4] if len(q) > 4 else {})) for q in rings]
        return self.part(d)

    def eye(self, at, half_len, half_high, thick=.1, frame="head", glint=.15, bone="head"):
        """An eye let into the side of the head, with a light in its upper fore corner."""
        self.bones.append({"name": "eye_l", "parent": bone, "at": [r(v) for v in at], "mirror": True, **({"on": frame} if frame else {})})
        self.shut = {"eye_l": [0, 0, 0, r(-2.5 * thick - .12), 0, 0], "eye_r": [0, 0, 0, r(2.5 * thick + .12), 0, 0]}        # drawn in: it sleeps
        self.on("eye_l", "eye", "eye_l", frame, [(-half_len, 0, thick, half_high), (half_len, 0, thick, half_high)], at=at)
        if glint:
            self.tint("eye_lit", 1, mats=["eye"], space="part", y=[r(half_high * glint), 9], z=[r(half_len * .1), 9])

    def frame4(self, spine, neck, head, jaw, ear, tail):
        """The bones of a four-legged one. spine: (y, z) of hind, loin, body, rib, chest; neck: two joints; jaw (up, along)
        and ear (x, up, along) in the head's frame."""
        hind, loin, body, rib, chest = spine
        self.bone("body", [0, *body])
        self.bone("rib", [0, *rib], "body")
        self.bone("chest", [0, *chest], "rib")
        self.bone("loin", [0, *loin], "body")
        self.bone("hind", [0, *hind], "loin")
        self.bone("neck1", [0, *neck[0]], "chest")
        self.bone("neck2", [0, *neck[1]], "neck1")
        self.bone("head", [0, *head], "neck2")
        self.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, r(jaw[0]), r(jaw[1])]})
        self.bones.append({"name": "ear_l", "parent": "head", "on": "head", "at": [r(v) for v in ear], "mirror": True})
        for i, q in enumerate(tail):
            self.bone("tail%d" % i, [0, *q], "tail%d" % (i - 1) if i else "hind")
        self.life = {"body": "body", "head": "head", "look": [["neck1", .3, .3, 0], ["neck2", .3, .3, 0], ["head", .4, .4, 0]], "ears": ["ear_l", "ear_r"], "ears_flat": [-50, 0, -14],
                     "tail": ["tail%d" % i for i in range(len(tail))], "tail_stream": .2}

    def paw(self, leg, w, h, ln, toes=3, mat="paw", heel=.4, spread=.3, claw=0.0, claw_mat="claw", back=0.0):
        """A pad and its toes on the last bone of a leg, sole down. heel: how much of it lies behind the sole's point."""
        q = next(q for q in self.legs if q["name"] == leg)
        x, _, z = q["joints"][-1]
        bone = "%s%d" % (leg, len(q["joints"]) - 2)
        n = leg[:-2]
        z0, z1 = z - ln * heel, z + ln * (1 - heel)
        self.along(n + "paw_l", mat, bone, [(z0 - back, x, h * .75, w * .62, h * .72), (z0 + (z1 - z0) * .35, x, h * .95, w * .92, h * .92), (z0 + (z1 - z0) * .72, x, h * .62, w * .95, h * .6)], c=min(w, h) * .3)
        for i in range(toes):
            f = -1 + 2 * i / (toes - 1)
            tz = z1 - abs(f) * ln * .10
            self.along("%stoe%d_l" % (n, i), mat, bone, [(z0 + (z1 - z0) * .5, x + f * w * .60, h * .5, w * spread, h * .5), (tz - .12 * ln, x + f * w * .68, h * .5, w * spread * 1.02, h * .48), (tz, x + f * w * .68, h * .36, w * spread * .7, h * .32)], caps=[False, True])
            if claw:
                self.tube("%sclaw%d_l" % (n, i), claw_mat, bone, [[x + f * w * .68, h * .62, tz - .1 * ln, w * .12, h * .16], [x + f * w * .71, h * .42, tz + claw * .6, w * .09, h * .12], [x + f * w * .72, .04, tz + claw, .03, .03]])

    # ---- motion
    def gait(self, name, stride, cycle, duty, lift, contact, pose=None, osc=None, tuck=40, feet=None, lift_of=None):
        c = {"stride": r(stride), "cycle_s": cycle}
        if pose:
            c["pose"] = both(pose)
        if feet:
            c["feet"] = feet
        c["legs"] = {"duty": duty, "lift": r(lift), "tuck": tuck, "contact": contact}
        if lift_of:
            c["legs"]["lift_of"] = lift_of
        c["osc"] = osc or []
        self.clips[name] = c

    def spec(self):
        d = super().spec()
        d["doc"] = self.doc + " Written by tools/creatures/make_wild.py; do not edit by hand."
        return d


def osc(bone, ch, amp, at=0.0, k=1):
    d = {"bones" if isinstance(bone, (list, tuple)) else "bone": list(bone) if isinstance(bone, tuple) else bone, "ch": ch, "amp": amp}
    if k != 1:
        d["k"] = k
    if at:
        d["at"] = at
    return d


def about(k, point, rx, dy=0.0, dz=0.0, rz=0.0):
    """The pose of `body` turned nose down by rx (up: minus) with a point (y, z) of the standing animal, a hip say, kept where it is."""
    at = k.at["body"]
    a = math.radians(rx)
    y, z = point[0] - at[1], point[1] - at[2]
    return [rx, 0, rz, 0, r(y - (y * math.cos(a) - z * math.sin(a)) + dy, 2), r(z - (y * math.sin(a) + z * math.cos(a)) + dz, 2)]


def bring(k, name, bone, point, y, vary, key=None, least=-1.0, most=3.0):
    """Bends the bones of `vary` {bone: degrees} further until a point of the standing animal (x, y, z; a muzzle, a beak) that
    `bone` carries comes down to height y in clip `name` (or in key `key` of it)."""
    import pymodel as pm
    c = k.clips[name]
    q = c["keys"][key] if key is not None else c
    ph = q["t"] if key is not None else 0.0
    q.setdefault("pose", {})
    first = {b: list(v) for b, v in q["pose"].items()}
    mo = pm.Motion(k.spec())
    i = mo.ix[bone]
    v = pm.np.array(point, float) - mo.bones[i][2]
    held = c.pop("osc", None) if key is None else None

    def at(t):
        for b, d in vary.items():
            o = list(first.get(b, [0, 0, 0]))
            q["pose"][b] = [r(o[0] + d * t, 2)] + o[1:]
        mo.spec = k.spec()
        x = mo.pose(name, ph)[i]
        return float(x[1, 3] * 16 / mo.size + x[1, :3] @ v / mo.size) - y
    steps = [(abs(at(least + (most - least) * j / 60)), least + (most - least) * j / 60) for j in range(61)]
    at(min(steps)[1])
    if held is not None:
        c["osc"] = held
    return min(steps)[0]


def hang(k, pose, leg, dy, dz, dx=0.0, pitch=0.0):
    """Where a fore foot must be sent so that it hangs dy, dz from its own shoulder when the body stands in `pose` (reared)."""
    import pymodel as pm
    np = pm.np
    spec = k.spec()
    spec["clips"] = {"_": {"pose": both(pose)}}
    mo = pm.Motion(spec)
    q = next(q for q in mo.legs if q["name"] == leg)
    x = mo.pose("_", 0)[q["p"]] / mo.size
    at = x[:, :3] @ q["hip"] + x[:, 3] * 16
    f = np.array([at[0] + (dx if leg.endswith("_l") else -dx), at[1] + dy, at[2] + dz]) - q["rest"]
    return [r(float(v), 2) for v in f] + [pitch]


def prop(k, pose, bone, at, turn=(0, 0, 0)):
    """The pose of a thing it handles (a log, a stick), set down at a point (x, y, z) of the ground it stands on, whatever its body does."""
    import falls
    import pymodel as pm
    np = pm.np
    spec = k.spec()
    spec["clips"] = {"_": {"pose": both({b: v for b, v in pose.items() if b != bone}), "attach": 1}}
    mo = pm.Motion(spec)
    x = mo.pose("_", 0)[mo.par[mo.ix[bone]]] / mo.size
    R = x[:, :3].astype(float)
    off = R.T @ (np.array(at, float) - x[:, 3] * 16) - mo.loc[mo.ix[bone]]
    e = falls.eul(R.T @ falls.rot(turn), turn)
    return [r(float(v), 2) for v in e] + [r(float(v), 2) for v in off]


def where(k, pose, bone, point):
    """Where a point (x, y, z) of the standing animal that `bone` carries is when the body stands in `pose`, voxels."""
    import pymodel as pm
    spec = k.spec()
    spec["clips"] = {"_": {"pose": both(pose), "attach": 1}}
    mo = pm.Motion(spec)
    i = mo.ix[bone]
    x = mo.pose("_", 0)[i] / mo.size
    v = pm.np.array(point, float) - mo.bones[i][2]
    return [float(q) for q in x[:, 3] * 16 + x[:, :3] @ v]


def mouth(k, z, lip, low, wide, skin="coat"):
    """What joins the jaws of an open mouth: a cheek on either side from the lip (head) to the edge of the lower jaw, and behind
    it a dark gullet across. In the head's frame: z = (hinge, corner of the mouth), lip and low = heights, wide = half widths
    (above, below)."""
    m, h = (z[0] + z[1]) / 2, (z[1] - z[0]) / 2
    k.mats["gullet"] = {"kind": "matte", "color": "gullet"}
    k.colors.setdefault("gullet", "#35130f")
    d = .10 * (lip - low)
    k.tube("jowl_l", skin, None, [[wide[0], lip + d, m, .05 * wide[0] + .012, h], [wide[1], low - d, m, .05 * wide[1] + .012, h * .96]], bones=["head", "jaw"], on="head", up=[0, 0, 1])
    k.tube("gullet", "gullet", None, [[0, lip + d, z[0] + h * .7, wide[0] * .97, h * .22], [0, low - d, z[0] + h * .7, wide[1] * .97, h * .22]], bones=["head", "jaw"], on="head", up=[0, 0, 1])


def topple(k, down, limp, seconds, kneel=None, sink=-1.5):
    """A plain death of its own: the legs give, it goes over on to its right side, jolts once and lies. down: how it lies (its
    body's roll, neck, head, tail); limp: the feet then, hung from the body."""
    k.own_death = True
    b = down["body"]
    kneel = kneel or {"body": [4, 0, 12, 0, sink, 0], "neck1": [16, 0, 0], "head": [8, 0, 0]}
    jolt = dict(down, body=[b[0], b[1], b[2] - 5, *b[3:]])
    k.once("dead", [(0,), (.30, kneel), (.62, down, limp), (.73, jolt, limp), (.86, down, limp), (1, down, limp)], seconds)
    for q in k.clips["dead"]["keys"][2:]:
        q["attach"] = 1
        q["lies"] = True
    k.clips["dead"]["_down"] = 2                                      # from this key on it lies: settle() lifts none of them
    k.lies.append("dead")


def rest_on_ground(k):
    """In the clips it lies in, the body comes down (or up) until it bears on the ground, whatever leg is folded under it."""
    if not k.lies:
        return
    g = mk._Ground(k.spec())
    size = k.size or 1.0
    ids = [i for i, n in enumerate(g.names) if i not in g.legs and not n.startswith(("tail", "catch", "feel"))]
    for name in k.lies:
        c = k.clips[name]
        for q in (c["keys"] if "keys" in c else [c]):
            if "keys" in c and not q.get("lies"):
                continue
            q.pop("lies", None)
            ph = [q["t"]] if "keys" in c else [i / 8 for i in range(8)]
            lo = min(g.low(g.pose(name, p), ids) for p in ph)
            b = list(q.setdefault("pose", {}).get("body", [0, 0, 0]))
            b += [0] * (6 - len(b))
            b[4] = r(b[4] - (lo + .008) * 16 / size, 2)
            q["pose"]["body"] = b


def clear_tail(k, clips=None, to=-.004):
    """A tail that would be drawn through the ground is carried higher, joint by joint from the root, each further joint
    turned back by as much, so that it trails along the ground and does not stand up: clip by clip, key by key."""
    g = mk._Ground(k.spec())
    bones = sorted((n for n in g.names if n.startswith("tail") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    for name in clips or k.clips:
        if name in k.under or name == "dead":
            continue
        c = k.clips[name]
        for q in (c["keys"] if "keys" in c else [c]):
            ph = [q["t"]] if "keys" in c else [i / 12 for i in range(12)]
            pose = q.setdefault("pose", {})
            sg = 1 if math.cos(math.radians(pose.get("body", [0, 0, 0])[2])) > 0 else -1          # on its back, up is the other way
            for j, b in enumerate(bones):
                ids = [g.names.index(b)]
                turned = 0.0
                while turned < 80 and min(g.low(g.pose(name, p), ids) for p in ph) < to:
                    o = list(pose.get(b, [0, 0, 0]))
                    pose[b] = [r(o[0] + sg * 1.5, 2)] + o[1:]
                    turned += 1.5
                if turned and j + 1 < len(bones):
                    o = list(pose.get(bones[j + 1], [0, 0, 0]))
                    pose[bones[j + 1]] = [r(o[0] - sg * turned, 2)] + o[1:]


def reach(mo, name, n=48):
    """How far, m, a foot stays from where the clip sends it, at worst. `attach` counts as in the game (creature_motion.gd, the
    legs): a foot that hangs is sent to a point of its body, not to one of the ground."""
    import pymodel as pm
    np = pm.np
    out = (0.0, "", 0.0)
    for i in range(n):
        M = mo.pose(name, i / n) / mo.size
        _r, _o, foot, _p, att = mo._gather(name, i / n)
        for j, q in enumerate(mo.legs):
            x, P = M[q["ids"][-1]], M[q["p"]]
            hang = P[:, 3] * 16 + P[:, :3] @ (q["hip"] + q["sole"] + sum(q["segs"]) + foot[j])
            want = (q["rest"] + foot[j]) * (1 - att) + hang * att
            d = float(np.linalg.norm(x[:, 3] * 16 + x[:, :3] @ q["sole"] - want)) / 16 * mo.size
            out = max(out, (d, q["name"], i / n))
    return out


def measure(spec, loose=()):
    """[(clip, what is wrong)] by the rules of test_creatures: PLANT, REACH, FLOOR (and the end of a fall)."""
    import pymodel as pm
    np = pm.np
    mo = pm.Motion(spec)
    m = pm.Mesh(spec).arrays()
    bone = m["bk"][:, 0].astype(int)
    legs = np.isin(bone, list(mo.legb))
    bad, note = [], {}
    for name, c in spec["clips"].items():
        lg = c.get("legs")
        if lg and c.get("stride") and c.get("attach"):
            d, leg, ph = reach(mo, name)
            if d > REACH_M:
                bad.append((name, "%s falls %.0f mm short at %.2f" % (leg, d * 1000, ph)))
        if lg and c.get("stride") and not c.get("attach"):
            worst = short = 0.0
            for j, q in enumerate(mo.legs):
                al = []
                for i in range(48):
                    ph = i / 48
                    x = mo.pose(name, ph)[q["ids"][-1]]
                    p = x[:, 3] + x[:, :3] @ q["sole"] / 16
                    foot = mo._gather(name, ph)[2][j]
                    short = max(short, float(np.linalg.norm(p - (q["rest"] + foot) / 16 * mo.size)))
                    s = (ph - lg["contact"].get(q["name"], 0)) % 1
                    if s < lg["duty"] * .94:
                        al.append(float(p[2]) + s * c["stride"] * mo.size)
                worst = max(worst, max(al) - min(al))
            if worst > SLIDE_M:
                bad.append((name, "slides %.0f mm" % (worst * 1000)))
            if short > REACH_M:
                bad.append((name, "a foot falls %.0f mm short" % (short * 1000)))
        if name in loose:
            continue
        lo, lg_lo, hi = 9.0, 9.0, 0.0
        if name == "dead":                                            # from half way on something of it bears on the ground
            for i in range(24 if spec.get("hovers") else 12, 25):     # one that flew has till its end to come down
                M = mo.pose(name, i / 24)[bone]
                up = float((np.einsum("nj,nj->n", M[:, 1, :3], m["v"]) + M[:, 1, 3]).min())
                if up > max(.06, .05 * spec["stature"]["height"]):
                    bad.append((name, "hangs %.0f mm up at %.2f" % (up * 1000, i / 24)))
                    break
        for i in range(13):
            M = mo.pose(name, i / 12)[bone]
            y = np.einsum("nj,nj->n", M[:, 1, :3], m["v"]) + M[:, 1, 3]
            lo, lg_lo = min(lo, float(y[~legs].min())), min(lg_lo, float(y[legs].min()) if legs.any() else 9)
        note[name] = (round(lo * 1000), round(lg_lo * 1000))
        if lo < -FLOOR_M:
            bad.append((name, "%.0f mm in the ground" % (-lo * 1000)))
    return bad, note


AFLOAT = ("swim", "dive", "fly", "glide", "takeoff", "climb", "cling", "swing", "hang")


def settle(spec, loose=()):
    """The last look at the ground. No part may lie in it further than 14 mm (4.5 mm for one under .4 m): a paw that digs as it
    leaves is bent less and lifted more; a leg folded under a lying body is folded anew, key by key, until it lies along the
    ground; and what still dips between two keys is carried over by the body."""
    import pymodel as pm
    np = pm.np
    lim = .014 if spec["stature"]["length"] >= .4 else .0045
    mo = pm.Motion(spec)
    m = pm.Mesh(spec).arrays()
    bone = m["bk"][:, 0].astype(int)
    unit = 16 / (spec.get("size") or 1.0)
    legs = [(q["name"], np.isin(bone, list(q["ids"]))) for q in mo.legs]
    trunk = ~np.isin(bone, list(mo.legb))
    knee = ~np.isin(bone, [q["ids"][-1] for q in mo.legs])            # all but the feet, which stand where they are put

    def ys(name, ph, sel):
        M = mo.pose(name, ph)[bone[sel]]
        return np.einsum("nj,nj->n", M[:, 1, :3], m["v"][sel]) + M[:, 1, 3]

    def fold(name, ph, n, sel, f):
        """Makes the best of one leg's offsets f = [x, y, z, pitch] (a list the clip holds)."""
        top = float(ys(name, ph, trunk).max())
        first = list(f)
        leg = next(q for q in mo.legs if q["name"] == n)
        paw = bone == leg["ids"][-1]
        thick = float(np.ptp(m["v"][paw][:, 1]))
        slip = max(abs(first[2] * leg["glide"]), .16 * sum(float(np.linalg.norm(s)) for s in leg["segs"]))          # how far the hip may be drawn along the body

        def cost(v):
            f[:] = v
            y = ys(name, ph, sel)
            lo, hi = float(y.min()), float(y.max())
            d = [v[i] - first[i] for i in range(4)]
            return 60 * max(0, -lo - lim * .8) + .5 * max(0, lo - .01) + 2.4 * max(0, float(ys(name, ph, paw).mean()) - .5 * thick) + .25 * max(0, abs(v[2] * leg["glide"]) - slip) * 16 / unit + 6 * max(0, hi - top) + (.0025 * math.sqrt(d[0] ** 2 * 3 + d[1] ** 2 + d[2] ** 2) + .00012 * abs(d[3])) * 16 / unit
        best = (cost(first), first)
        for dy in (-3, 0, 3):
            for dz in (-first[2], -4, 0, 4):
                for dp in (-50, 0, 50):
                    v = [first[0], first[1] + dy, first[2] + dz, first[3] + dp]
                    best = min(best, (cost(v), v))
        st = [1.0, 2.0, 2.0, 24.0]
        while st[1] > .15:
            c0 = best[0]
            for i in range(4):
                for s in (-1, 1):
                    v = list(best[1])
                    v[i] += s * st[i]
                    best = min(best, (cost(v), v))
            if best[0] >= c0 - 1e-6:
                st = [s / 2 for s in st]
        f[:] = [r(v, 2) for v in best[1]]

    for name, c in spec["clips"].items():
        if name in loose or name in AFLOAT:
            continue
        if c.get("stride") and c.get("legs"):
            g = c["legs"]
            if min(float(ys(name, i / 32, slice(None)).min()) for i in range(32)) > -lim:
                continue
            tk, lf = g.get("tuck", 0), g["lift"]
            by = (list(c.setdefault("pose", {}).get("body", [])) + [0] * 6)[:6]
            best = None
            for dy in (0, .12, .25, .45):
                for a in (1, .8, .62, .45, .3, .15):
                    for b in (1, .85, .7, 1.2, 1.45):
                        g["tuck"], g["lift"] = r(tk * a, 1), r(lf * b, 2)
                        c["pose"]["body"] = by[:4] + [r(by[4] + dy * unit / 16 * spec["stature"]["height"] * 2, 2), by[5]]
                        lo = min(float(ys(name, i / 24, slice(None)).min()) for i in range(24))
                        cost = 900 * max(0, -lo - lim * .92) + (1 - a) + 1.2 * abs(b - 1) + 1.5 * dy
                        if best is None or cost < best[0]:
                            if _short(mo, name) < .026:
                                best = (cost, g["tuck"], g["lift"], c["pose"]["body"])
            if best:
                g["tuck"], g["lift"], c["pose"]["body"] = best[1:]
            else:
                g["tuck"], g["lift"], c["pose"]["body"] = tk, lf, by
            continue
        ks = c.get("keys")
        down = c.pop("_down", 99)
        if ks:
            for q in ks:
                if q.get("attach", c.get("attach", 0)) < .5:
                    continue
                for n, sel in legs:
                    if float(ys(name, q["t"], sel).min()) < -lim:
                        fe = q.setdefault("feet", {})
                        fe[n] = (list(fe.get(n, [])) + [0, 0, 0, 0])[:4]
                        fold(name, q["t"], n, sel, fe[n])
        elif c.get("attach", 0) >= .5:
            for n, sel in legs:
                worst = min((float(ys(name, i / 8, sel).min()), i / 8) for i in range(8))
                if worst[0] < -lim:
                    f = (list(c.get("feet", {}).get(n, [])) + [0, 0, 0])[:3] + [0]
                    c["keys"] = [{"t": 0, "feet": {n: f}}]
                    keep = c.setdefault("feet", {}).pop(n, None)
                    fold(name, worst[1], n, sel, f)
                    c["feet"][n] = f[:3]
                    del c["keys"]
                    if abs(f[3]) > 2:
                        c.setdefault("_turn", {})[n] = [0, 0, 0, f[3]]
            if "_turn" in c:
                w = c.pop("_turn")
                c["keys"] = [{"t": 0, "feet": w}, {"t": 1, "feet": dict(w)}]
                ks = None
        for _ in range(10):                                           # the body carries over what is left
            todo = {}
            n = 48 if ks else 12
            for i in range(n + 1):
                ph = i / n
                low = float(ys(name, ph, slice(None) if ks and _att(c, ph) > .5 else knee).min())
                if low >= -lim * .95:
                    continue
                d = (-low - lim * .9) * unit
                if ks:
                    j = max([0] + [j for j in range(len(ks) - 1) if ks[j]["t"] <= ph])
                    if j < down <= j + 1:                             # what digs on the way down is the legs giving too soon
                        todo[j] = max(todo.get(j, 0), d)
                        continue
                    for q in {j, min(j + 1, len(ks) - 1)}:
                        if abs(ks[q]["t"] - ph) < .75 * max(.02, ks[min(j + 1, len(ks) - 1)]["t"] - ks[j]["t"]):
                            todo[q] = max(todo.get(q, 0), d)
                else:
                    todo[0] = max(todo.get(0, 0), d)
            if not todo:
                break
            for q, d in todo.items():
                p = (ks[q] if ks else c).setdefault("pose", {})
                b = (list(p.get("body", [])) + [0] * 6)[:6]
                b[4] = r(b[4] + d if q >= down or down == 99 else min(b[4] + d, max(0, b[4])), 2)          # a dying one is never lifted off its feet
                p["body"] = b
    return spec


def _short(mo, name):
    import pymodel as pm
    np = pm.np
    out = 0.0
    for i in range(24):
        X = mo.pose(name, i / 24)
        foot = mo._gather(name, i / 24)[2]
        for j, q in enumerate(mo.legs):
            x = X[q["ids"][-1]]
            out = max(out, float(np.linalg.norm(x[:, 3] + x[:, :3] @ q["sole"] / 16 - (q["rest"] + foot[j]) / 16 * mo.size)))
    return out


def _att(c, ph):
    ks = c["keys"]
    j = max([0] + [j for j in range(len(ks) - 1) if ks[j]["t"] <= ph])
    a, b = ks[j], ks[min(j + 1, len(ks) - 1)]
    u = (ph - a["t"]) / max(1e-4, b["t"] - a["t"])
    return a.get("attach", c.get("attach", 0)) * (1 - u) + b.get("attach", c.get("attach", 0)) * u


def every():
    out = {}
    for f in sorted(os.listdir(HERE)):
        if f.startswith("wild_of_") and f.endswith(".py"):
            out.update(__import__(f[:-3]).SPECIES)
    return out


def one(sid):
    """One beast from its maker to the text of its file, and what is wrong with it."""
    k = every()[sid]()
    afloat = {n: k.clips.pop(n) for n in list(k.clips) if n in k.under}
    order = list(k.clips)
    mk.fit_gait(k)
    k.clips = dict({n: k.clips[n] for n in order}, **afloat) if "stand" not in afloat else dict(afloat, **k.clips)          # one that never lands stands first
    if "sleep" in k.clips and getattr(k, "shut", None):
        k.clips["sleep"]["pose"].update(k.shut)
    rest_on_ground(k)
    clear_tail(k)
    spec = k.spec()
    clips = spec.pop("clips")
    spec["stature"] = mk.stature(k, dict(spec, clips=clips))
    if k.track:
        spec["track"] = k.track
    spec["clips"] = clips
    if not k.own_death and "dead" in clips:
        import falls
        spec = falls.dress(spec)
    settle(spec, k.under)
    bad, note = measure(spec, k.under)
    if len(clips) > 16:
        bad.append(("all", "more than 16 clips"))
    import pymodel as pm
    m = pm.Mesh(spec)
    gaits = " ".join("%s %.2f m / %.2f s = %.2f m/s;" % (n, c["stride"] * (k.size or 1), c["cycle_s"], c["stride"] * (k.size or 1) / c["cycle_s"]) for n, c in clips.items() if c.get("stride"))
    info = "%s: %d triangles, %.2f m long, %.2f m high; %s clips %s" % (sid, len(m.arrays()["i"]), spec["stature"]["length"], spec["stature"]["height"], gaits, " ".join(clips))
    return mk.dump(spec), bad, info, note


def main():
    check, tell = "--check" in sys.argv, "--tell" in sys.argv
    out = next((a[6:] for a in sys.argv if a.startswith("--out=")), OUT)          # another folder than the game's, for a beast still in the making
    want = [a for a in sys.argv[1:] if not a.startswith("-")]
    sp = every()
    wrong = 0
    for w in want:
        if w not in sp:
            print("no such beast: " + w)
            wrong += 1
    from concurrent.futures import ProcessPoolExecutor
    ids = [s for s in sp if not want or s in want]
    with ProcessPoolExecutor(min(5, max(1, len(ids)))) as pool:
        made = list(pool.map(one, ids))
    for sid, (text, bad, info, note) in zip(ids, made):
        print(info)
        if tell:
            print("   lowest, mm (body, legs): " + "  ".join("%s %d %d" % (n, a, b) for n, (a, b) in note.items()))
        for n, what in bad:
            print("   WRONG %s %s: %s" % (sid, n, what))
            wrong += 1
        path = os.path.join(out, sid + ".json")
        if check:
            if not os.path.exists(path) or open(path, encoding="utf8", newline="").read().replace("\r\n", "\n") != text:
                print("   DIFFERS " + sid)
                wrong += 1
        else:
            with open(path, "w", encoding="utf8", newline="\n") as f:
                f.write(text)
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
