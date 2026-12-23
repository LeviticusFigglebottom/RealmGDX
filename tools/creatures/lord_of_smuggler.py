"""The smuggler queen: a ship's lamp in one hand, a boathook in the other. She is a person, built on monsters_folk.person().

She is posed by things: a moment says where the haft is and which way it points, where along it a hand holds it, and where the lamp
is; _Hands finds the arms. The sapper captain (lord_of_sapper.py, not begun) can be posed by the same.

WHERE IT STANDS (2026-12-23, stopped by the lead until bandit_captain has been seen): body, face, coat, lamp, hook and all fifteen clips
are there and it builds (.userdata/boss_smuggler_queen.json); reach 2.73 / 2.69 / 2.68, needs 3.76 / 2.5, tuck clear. Seen in pictures: stand,
rear, rear2, strike, strike2, feint, reel. NOT yet looked at: walk, run, blow, rest, signature and the end (dead). OPEN: lord_chk.py says
that rear/strike, rear2/strike2, feint/strike2 and several clips against `stand` do not join (a bone differs by 1.4 to 2.0 in its matrix): find
which bone and why before anything else. boss_text.json still speaks of a hook-chain, a cutlass and a sinking ledger: she has none of these."""
import copy

import falls
import monsters_folk as folk
from lord_kit import *                                              # noqa: F401,F403
from lord_of_founder import _Mason, eulers, more, thin, turned, unit
from monsters_lords import end_of, leaves, ring_of

SPECIES = {}


# ------------------------------------------------------------------ what any person among the lords needs

def figure(sid, doc, shape, **colors):
    """monsters_folk.person() with a build of its own: the same joints, face and wardrobe, other measures."""
    real = folk.biped
    folk.biped = lambda k, **P: real(k, **dict(P, **shape))
    try:
        return folk.person(sid, doc, **colors)
    finally:
        folk.biped = real


class _Hands(_Mason):
    """A moment: t, pose, feet, tool=dict(at|butt=(x, y, z), along, edge) in the world, and what each hand does:
    ("tool", how far up the haft from its bone[, knuckles[, -1 if the thumb looks to the butt]]) | ("free", at, along, knuckles, shut).
    lamp = "held" (hangs from the left fist) | ("stands", x, y, z, turn) | None; swing = (fore, aside), degrees it hangs out of plumb."""
    TOOL, BUTT, HEAD = "tool", 14.0, 22.0                              # its bone; how far its butt and its head are from that
    PANELS = {}                                                        # {bone: (1 before | -1 behind, legs that push it)}
    LONG = 9.0
    marks = ()
    LAMP = 0.0                                                         # how far under the ring its foot is

    def hold(self, m, clip):
        return None

    def tool(self, m):
        q = m["tool"]
        z = unit(q["along"])
        y = np.array(q.get("edge", (0, -1, 0)), float)
        y = unit(y - z * (y @ z))
        o = np.array(q["at"] if "at" in q else np.array(q["butt"], float) + z * self.BUTT, float)
        return np.stack([np.cross(y, z), y, z], 1), o

    def grasp(self, side, mode, T, W):
        """The grip of that hand in the world, its frame, how far shut."""
        if mode[0] == "tool":
            g = T[1] + T[0][:, 2] * mode[1]
            z = T[0][:, 2] * (mode[3] if len(mode) > 3 else 1)
            if len(mode) > 2 and mode[2]:
                e = np.array(mode[2], float)
            else:                                                     # the fingers go round it the way the arm comes
                Rc, oc = W["chest"]
                s = Rc @ (np.array(self.k.geo["shoulder"], float) * [1 if side == "l" else -1, 1, 1] - self.at["chest"]) + oc
                e = unit(g - s) + Rc[:, 2] * .25 + np.array([0, -.15, 0])
            shut = 1.0
        else:
            g, z, e = (np.array(v, float) for v in mode[1:4])
            shut = mode[4] if len(mode) > 4 else 1.0
        z = unit(z)
        e = unit(e - z * (e @ z))
        return g, np.stack([np.cross(-e, z), -e, z], 1), shut

    def solve(self, a, b, u, near, tag, clip=None, ph=0.0):
        def blend(x, y, n):
            out = {}
            for c in sorted(set(x) | set(y)):
                p, q = ((list(z.get(c, [])) + [0] * n)[:n] for z in (x, y))
                out[c] = [lerp(i, j, u) for i, j in zip(p, q)]
            return out
        pose = blend(both(a["pose"]), both(b["pose"]), 6)
        for n in ("lower_arm_l", "lower_arm_r", "upper_arm_l", "upper_arm_r"):
            pose.pop(n, None)
        feet = blend(a.get("feet", {}), b.get("feet", {}), 4)
        W = self.world(pose, feet, clip, ph)
        (Ra, oa), (Rb, ob) = self.tool(a), self.tool(b)
        T = [falls.between(Ra, Rb, u) if 0 < u < 1 else (Rb if u >= 1 else Ra), oa * (1 - u) + ob * u]
        if b.get("arc"):
            T[1] = T[1] + np.array(b["arc"], float) * math.sin(math.pi * u)
        dip = min((T[1] + T[0] @ np.array(q, float))[1] for q in self.marks) if self.marks else 1.0
        if dip < .1:                                                  # nothing of it goes into the floor
            T[1] = T[1] + np.array([0, .1 - dip, 0])
        hands = {}
        for side, key in (("l", "L"), ("r", "R")):
            ma, mb = a[key], b[key]
            ga, gb = self.grasp(side, ma, T, W), self.grasp(side, mb, T, W)
            if ma[0] == mb[0] == "tool" and 0 < u < 1:                # it slides along the haft
                g = self.grasp(side, ("tool", lerp(ma[1], mb[1], u)) + ((None, mb[3]) if len(mb) > 3 else ()), T, W)
                g = (g[0], falls.between(ga[1], gb[1], u), 1.0)
            else:
                g = (ga[0] * (1 - u) + gb[0] * u, falls.between(ga[1], gb[1], u) if 0 < u < 1 else (gb if u >= 1 else ga)[1], lerp(ga[2], gb[2], u))
            if b.get("arc" + key):
                g = (g[0] + np.array(b["arc" + key], float) * math.sin(math.pi * u), g[1], g[2])
            pole = np.array(a.get("pole" + key, (.75, -.65, -.45)), float) * (1 - u) + np.array(b.get("pole" + key, (.75, -.65, -.45)), float) * u
            RU, RL, hand, Rc = self.arm(side, W, g[0], g[1], pole, tag, u == 0 and a["t"] == 0)
            hands[side] = hand
            for n, X in (("upper_arm_", Rc.T @ RU), ("lower_arm_", RU.T @ RL), ("hand_", RL.T @ hand[0])):
                near[n + side] = pose[n + side] = eulers(X, near.get(n + side, [0, 0, 0]))
            pose.update(fist(side, g[2]))

        def hang(n, parent, X):
            Rp, op = parent
            near[n] = e = eulers(Rp.T @ X[0], near.get(n, [0, 0, 0]))
            pose[n] = list(e) + list(Rp.T @ (X[1] - op) - (self.at[n] - self.at[self.mo.bones[self.ix[n]][1]]))
        hang(self.TOOL, hands["r"], T)
        if self.LAMP:
            Rh, wr = hands["l"]
            ring = wr + Rh @ (np.array(self.k.geo["grip"], float) - self.at["hand_l"])

            def place(m):
                q = m.get("lamp", "held")
                if q == "held":
                    s = m.get("swing", (0, 0))
                    return turned(s[0], m.get("face", 0), s[1]), ring
                return turned(0, q[4], 0), np.array(q[1:4], float) + [0, self.LAMP, 0]
            la, lb = place(a), place(b)
            X = [falls.between(la[0], lb[0], u) if 0 < u < 1 else (lb if u >= 1 else la)[0], la[1] * (1 - u) + lb[1] * u]
            low = X[1][1] - self.LAMP
            if low < .05:
                X[1] = X[1] + np.array([0, .05 - low, 0])
            hang("lamp", W["body"], X)
        self.also(a, b, u, pose, W)
        self.cloth(pose, feet, clip, ph)
        return {n: [r(x, 2) for x in (v if len(v) < 6 or any(abs(x) > .004 for x in v[3:]) else v[:3])] for n, v in pose.items()}, {n: [r(x, 2) for x in v] for n, v in feet.items()}

    def also(self, a, b, u, pose, W):
        pass

    def cloth(self, pose, feet, clip, ph):
        """The panels of a coat hang down; a thigh pushes them out, and none goes into the floor."""
        W = self.world(pose, feet, clip, ph)
        Rb, ob = W["body"]
        down = Rb.T @ np.array([0, -1.0, 0])
        base = math.degrees(math.atan2(-down[2], -down[1]))
        for n, (d, legs) in self.PANELS.items():
            root = self.at[n] - self.at["body"]
            push = []
            for s in legs:
                kn = Rb.T @ (W["leg_%s1" % s][1] - ob) - root
                v = kn + np.array([0, 0, d * 1.5])
                push.append(math.degrees(math.atan2(-v[2], -v[1])))
            if -down[1] < .35:
                best = sum(push) / len(push) + 6 * d
            else:
                best = min([base] + push) if d > 0 else max([base] + push)
            top = Rb @ root + ob
            for _ in range(60):
                if (top + Rb @ turned(best) @ np.array([0, -self.LONG, 0]))[1] > .4:
                    break
                best -= 2 * d
            pose[n] = [max(-140, min(120, best)), 0, 0]

    def off(self, a, m, b, clip):
        six = lambda v: (list(v) + [0] * 6)[:6]                        # noqa: E731
        p = {n: [(x + y) / 2 for x, y in zip(six(a["pose"].get(n, [])), six(b["pose"].get(n, [])))] for n in sorted(set(a["pose"]) | set(b["pose"]))}
        f = {n: [(x + y) / 2 for x, y in zip(a["feet"].get(n, [0] * 4), b["feet"].get(n, [0] * 4))] for n in sorted(set(a["feet"]) | set(b["feet"]))}
        X, Y = self.world(p, f, clip, m["t"]), self.world(m["pose"], m["feet"], clip, m["t"])
        far = 0.0
        for n, q in [("lower_arm_l", (0, 0, 0)), ("lower_arm_r", (0, 0, 0)), ("hand_l", (0, -2, 0)), ("hand_r", (0, -2, 0)), (self.TOOL, (0, 0, self.HEAD * .6)), (self.TOOL, (0, 0, 0))] + ([("lamp", (0, -self.LAMP, 0))] if self.LAMP else []):
            q = np.array(q, float)
            far = max(far, float(np.linalg.norm(X[n][0] @ q + X[n][1] - Y[n][0] @ q - Y[n][1])))
        return far


def topple(spec, clip, P, first, lies, tool, secs, lamp=None, strikes=.8):
    """From the last moment one knelt (the last of the keys `first`) over to how falls.py laid him (`lies`); the haft goes to the
    place in the world called `tool` = (R, at); the lamp stays where it stands. Returns the keys, t from 0 to 1."""
    import monster_kit as mk
    spec["clips"]["_t"] = {}
    g = mk._Ground(spec)
    trunk = [i for i, n in enumerate(g.names) if n in ("body", "spine", "chest", "neck", "head", "upper_arm_l", "upper_arm_r") or n.startswith("leg_") and not n.endswith("2")]
    six = lambda v: (list(v) + [0] * 6)[:6]                            # noqa: E731
    a = first
    names = sorted(set(a["pose"]) | set(lies["pose"]))
    skip = (P.TOOL, "lamp") + tuple(P.PANELS)
    W0 = P.world(a["pose"], a.get("feet"))
    t0 = W0[P.TOOL]
    out, near = [], {n: six(a["pose"].get(n, []))[:3] for n in names}
    n = max(8, int(secs / .06))
    for i in range(1, n + 1):
        t = i / n
        u = falls.at([(0, 0), (strikes, 1, "in"), (1, 1)], t)
        pose = {}
        for b in names:
            if b in skip or b.startswith("sway"):
                continue
            p, q = six(a["pose"].get(b, [])), six(lies["pose"].get(b, []))
            v = min(1.0, u * (1.25 if b.startswith("leg") else 1.0))
            near[b] = e = eulers(falls.between(falls.rot(p), falls.rot(q), v) if 0 < v < 1 else (falls.rot(q) if v >= 1 else falls.rot(p)), near[b])
            pose[b] = list(e) + [lerp(x, y, v) for x, y in zip(p[3:], q[3:])]
        feet = {}
        for b in sorted(set(a.get("feet", {})) | set(lies.get("feet", {}))):
            p, q = ((list(z.get("feet", {}).get(b, [])) + [0] * 4)[:4] for z in (a, lies))
            feet[b] = [lerp(x, y, u) for x, y in zip(p, q)]
        att = lerp(a.get("attach", 0), lies.get("attach", 0), u)
        key = {"t": t, "pose": pose, "feet": feet, "attach": att}
        for _ in range(2):                                             # what comes first to the floor is on it, not in it
            spec["clips"]["_t"] = {"keys": [dict(key, t=0), dict(key, t=1)]}
            low = g.low(g.pose("_t", 0), trunk) * 16 / (spec.get("size") or 1.0)
            if low < 0 or t >= strikes:
                pose["body"][4] -= low
        P.mo.spec["clips"]["_"] = {"keys": [dict(key, t=0), dict(key, t=1)]}
        M = P.mo.pose("_", 0)
        W = {b: (M[j][:, :3].astype(float) / P.mo.size, M[j][:, 3].astype(float) * 16 / P.mo.size) for b, j in P.ix.items()}

        def hang(b, X):
            par = P.mo.bones[P.ix[b]][1]
            Rp, op = W[par]
            near[b] = e = eulers(Rp.T @ X[0], near.get(b, six(a["pose"].get(b, []))[:3]))
            pose[b] = list(e) + list(Rp.T @ (X[1] - op) - (P.at[b] - P.at[par]))
        w = falls.at([(0, 0), (strikes * .9, 1, "in"), (1, 1)], t)
        hang(P.TOOL, (falls.between(t0[0], tool[0], w) if w < 1 else tool[0], t0[1] * (1 - w) + np.array(tool[1], float) * w))
        if lamp is not None:
            hang("lamp", lamp)
        Rb, ob = W["body"]
        for b, (d, legs) in P.PANELS.items():                          # they come down along his legs
            root = P.at[b] - P.at["body"]
            push = []
            for s in legs:
                v = Rb.T @ (W["leg_%s1" % s][1] - ob) - root + np.array([0, 0, d * 1.2])
                push.append(math.degrees(math.atan2(-v[2], -v[1])))
            pose[b] = [lerp(six(a["pose"].get(b, []))[0], sum(push) / len(push), u), 0, 0]
        key["pose"] = {b: [r(x, 2) for x in (v if any(abs(x) > .004 for x in v[3:]) else v[:3])] for b, v in pose.items()}
        key["feet"] = {b: [r(x, 2) for x in v] for b, v in feet.items()}
        key["attach"] = r(att, 3)
        out.append(key)
    del spec["clips"]["_t"]
    return out


def even(clip):
    """Every key names the same bones."""
    ks = clip["keys"]
    used, legs = (sorted({n for q in ks for n in q.get(w, {})}) for w in ("pose", "feet"))
    wide = {n for n in used if any(len(q["pose"].get(n, [])) > 3 for q in ks)}
    for q in ks:
        q["pose"] = {n: (list(q["pose"].get(n, [])) + [0] * 6)[:6 if n in wide else 3] for n in used}
        q["feet"] = {n: (list(q.get("feet", {}).get(n, [])) + [0] * 4)[:4] for n in legs}
        q["attach"] = q.get("attach", 0)


# ------------------------------------------------------------------ the queen

BUTT, HEAD = 16.0, 20.0                                                # of the boathook: from its bone to the butt and to the ferrule
LAMP = 10.2                                                            # of the lamp: from the ring in her fist to its foot


def _hook(k):
    """A bargeman's hook, longer than she is: ash, tarred twine where it is held, and iron with a spike and a crook."""
    gx, gy, gz = k.geo["grip"]
    x, y, z = -gx, gy, gz
    k.bone("tool", [x, y, z], "hand_r")
    o = dict(lopsided=True)
    k.tube("hookhaft", "wood", "tool", [[x, y, z - BUTT, .46, .46], [x + .06, y, z - 6, .42, .44], [x - .05, y + .05, z + 6, .40, .42], [x, y, z + HEAD, .42, .42]], **o)
    k.tube("hookshoe", "iron", "tool", [[x, y, z - BUTT - .3, .34, .34], [x, y, z - BUTT, .56, .56], [x, y, z - BUTT + 1.5, .54, .54]], **o)
    for i, (a, b) in enumerate(((-9.4, -6.2), (-1.8, 1.9), (3.6, 4.4), (14.4, 15.2))):
        k.tube("hooktwine%d" % i, "wrap", "tool", [[x, y, z + a, .52, .52], [x, y, z + b, .50, .52]], **o)
    e = z + HEAD
    k.along("hooksocket", "iron", "tool", [(e - 2.6, x, y, .56, .56), (e - .4, x, y, .66, .72), (e + .7, x, y, .50, .62)], c=.16, **o)
    k.tube("hookspike", "iron", "tool", [[x, y, e + .3, .40, .52], [x, y, e + 2.4, .36, .46], [x, y - .1, e + 4.6, .26, .30], [x, y - .1, e + 6.6, .04, .04]], **o)
    k.tube("hookcrook", "iron", "tool", [[x, y + .2, e + .5, .36, .62], [x, y + 1.7, e + 1.7, .34, .56], [x, y + 3.2, e + 1.6, .32, .50], [x, y + 4.0, e + .2, .28, .44], [x, y + 3.9, e - 1.6, .20, .30], [x, y + 3.5, e - 2.9, .03, .04]], **o)
    k.tint("rust", .5, ["hookspike", "hookcrook", "hooksocket", "hookshoe"], spots={"scale": .7, "min": .52, "seed": 31})
    k.tint("iron_lite", .8, ["hookspike"], z=[e + 3.6, 99])
    k.tint("iron_lite", .7, ["hookcrook"], y=[y + 3.6, 99], spots={"scale": .5, "min": .35, "seed": 2})
    k.tint("wood_deep", .7, ["hookhaft"], spots={"scale": .8, "min": .52, "seed": 12, "stretch": [1, 1, .3]})
    k.tint("salt", .22, ["hookhaft"], spots={"scale": .9, "min": .68, "seed": 14, "stretch": [1, 1, .4]})


def _lamp(k):
    """A riding light off a ship that did not come in: brass gone green, six panes in a cage, a vented hood, a ring to carry it by."""
    x, y, z = k.geo["grip"]
    k.bone("lamp", [x, y, z], "body")
    o = dict(lopsided=True)
    b = "lamp"
    k.tube("lampbail", "brass", b, [[x + math.sin(a) * 1.75, y - 1.75 + math.cos(a) * 1.75, z, .20, .22] for a in [math.tau * i / 10 for i in range(11)]], up=[0, 0, 1], **o)
    k.slices("lamphood", "brass", b, [(y - 3.0, x, z, .55, .55), (y - 3.3, x, z, .95, .95), (y - 3.6, x, z, .90, .90), (y - 4.4, x, z, 1.75, 1.75), (y - 5.0, x, z, 2.35, 2.35), (y - 5.35, x, z, 2.35, 2.35)], c=.75, **o)
    k.slices("lampglass", "glow", b, [(y - 5.2, x, z, 1.55, 1.55), (y - 7.0, x, z, 1.72, 1.72), (y - 8.9, x, z, 1.55, 1.55)], c=.7, **o)
    k.slices("lampflame", "flame", b, [(y - 5.9, x, z, .12, .12), (y - 7.0, x, z, .5, .5), (y - 8.4, x, z, .45, .45)], c=.2, **o)
    k.slices("lampfoot", "brass", b, [(y - 8.8, x, z, 1.95, 1.95), (y - 9.4, x, z, 2.35, 2.35), (y - LAMP, x, z, 2.40, 2.40)], c=.75, **o)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        s, c = math.sin(a) * 2.0, math.cos(a) * 2.0
        k.tube("lampbar%d" % i, "brass", b, [[x + s, y - 5.2, z + c, .19, .19], [x + s, y - 9.0, z + c, .19, .19]], **o)
    k.slices("lampband", "brass", b, [(y - 6.95, x, z, 2.08, 2.08), (y - 7.25, x, z, 2.08, 2.08)], c=.7, two_sided=True, caps=[False, False], **o)
    k.tint("brass_deep", .6, ["lamphood", "lampfoot", "lampbail", "lampbar*", "lampband"], spots={"scale": .8, "min": .50, "seed": 21})
    k.tint("verdigris", .42, ["lamphood", "lampfoot", "lampbail", "lampbar*", "lampband"], spots={"scale": .6, "min": .62, "seed": 22})


def _queen_face(k):
    """Forty winters of salt: a long hard face, hollow under the cheekbone; a gaff went through the left eye once."""
    g = k.geo
    hw, hh, hd, hy, hz = [g[q] for q in ("hw", "hh", "hd", "hy", "hz")]
    fz = hz + hd
    ex, ey = hw * .42, hy + hh * .03
    k.parts = [p for p in k.parts if p["name"] not in ("eye_l", "lid_l", "browline_l", "nose", "skull")]
    k.paint = [q for q in k.paint if q.get("parts") not in (["eye_*"], ["lid_*"])]
    k.slices("skull", "skin", "head", [(hy + hh, 0, hz - hd * .14, hw * .60, hd * .60), (hy + hh * .70, 0, hz - hd * .06, hw * .92, hd * .90), (hy + hh * .30, 0, hz, hw * .98, hd * .97), (hy - hh * .10, 0, hz + hd * .01, hw * .95, hd * .95),
                                       (hy - hh * .46, 0, hz + hd * .03, hw * .76, hd * .90), (hy - hh * .78, 0, hz + hd * .09, hw * .50, hd * .82), (hy - hh * .98, 0, hz + hd * .14, hw * .30, hd * .64)], c=hw * .40, top=.80)
    k.along("socket_l", "hollow", "head", [(fz - hd * .32, ex, ey, hw * .235, hh * .11), (fz - hd * .055, ex, ey, hw * .215, hh * .10)])
    k.along("eyeseeing", "eye_lit", "head", [(fz - hd * .30, -ex, ey, hw * .175, hh * .085), (fz - hd * .035, -ex, ey, hw * .165, hh * .078)], lopsided=True)
    k.along("eyeblind", "eye_milk", "head", [(fz - hd * .30, ex, ey, hw * .175, hh * .075), (fz - hd * .035, ex, ey, hw * .165, hh * .068)], lopsided=True)
    k.along("pupilseeing", "lash", "head", [(fz - hd * .2, -ex, ey, hw * .06, hh * .06), (fz - hd * .015, -ex, ey, hw * .055, hh * .055)], lopsided=True)
    for n, sg in (("lidseeing", -1), ("lidblind", 1)):
        k.along(n, "skin", "head", [(fz - hd * .30, sg * ex, ey + hh * .135, hw * .27, hh * .055), (fz + hd * .02, sg * ex, ey + hh * .125, hw * .25, hh * .045)], lopsided=True)
    k.along("lidlow_l", "skin", "head", [(fz - hd * .30, ex, ey - hh * .135, hw * .25, hh * .045), (fz + hd * .0, ex, ey - hh * .13, hw * .22, hh * .035)])
    # the lid she shuts: it waits inside her head
    k.bone("wink", [-ex, ey, fz], "head")
    k.along("winklid", "skin", "wink", [(fz - hd * .34, -ex, ey, hw * .27, hh * .15), (fz + hd * .045, -ex, ey - hh * .01, hw * .25, hh * .13)], lopsided=True)
    k.along("winkline", "lash", "wink", [(fz - hd * .1, -ex, ey - hh * .06, hw * .22, hh * .022), (fz + hd * .065, -ex, ey - hh * .06, hw * .21, hh * .02)], lopsided=True)
    for sg, n in ((-1, "browseeing"), (1, "browblind")):
        k.tube(n, "hair", "head", [[sg * hw * .15, ey + hh * .235, fz + hd * .05, .10, .09], [sg * hw * .44, ey + hh * .325, fz + hd * .035, .10, .10], [sg * hw * .78, ey + hh * .25, fz - hd * .16, .06, .06]], up=[0, 0, 1], lopsided=True)
    k.along("browridge", "skin", "head", [(fz - hd * .3, 0, ey + hh * .24, hw * .80, hh * .11), (fz + hd * .035, 0, ey + hh * .23, hw * .72, hh * .085)])
    k.tube("nose", "skin", "head", [[0, ey + hh * .15, fz - hd * .02, .17, .16], [.04, ey - hh * .06, fz + hd * .13, .17, .16], [0, ey - hh * .21, fz + hd * .20, .22, .16], [0, ey - hh * .27, fz + hd * .02, .19, .10]], up=[0, 0, 1], lopsided=True)
    k.along("cheekbone_l", "skin", "head", [(fz - hd * .5, hw * .74, ey - hh * .19, hw * .22, hh * .11), (fz - hd * .02, hw * .60, ey - hh * .21, hw * .20, hh * .08)])
    k.along("chin", "skin", "head", [(fz - hd * .5, 0, hy - hh * .82, hw * .32, hh * .12), (fz + hd * .015, 0, hy - hh * .80, hw * .19, hh * .085)])
    k.tint("inner", .55, ["skull"], z=[r(fz - hd * .7), 99], y=[r(hy - hh * .66), r(hy - hh * .28)], ax=[r(hw * .50), 99], soft=.2)
    k.along("lipup", "lips", "head", [(fz - hd * .4, 0, hy - hh * .45, hw * .30, hh * .045), (fz + hd * .015, 0, hy - hh * .45, hw * .21, hh * .03)])
    k.along("liplow", "lips", "head", [(fz - hd * .4, 0, hy - hh * .555, hw * .28, hh * .05), (fz + hd * .02, 0, hy - hh * .555, hw * .18, hh * .034)])
    k.tint("scar", .95, ["skull", "browridge", "cheekbone_*", "lidblind", "lidlow_*"], x=[r(ex - hw * .07), r(ex + hw * .09)], y=[r(hy - hh * .52), r(hy + hh * .62)], z=[r(fz - hd * .6), 99])
    k.tint("inner", .45, ["skull"], z=[r(fz - hd * .5), 99], y=[r(hy - hh * .62), r(hy - hh * .30)], ax=[r(hw * .27), r(hw * .36)])
    k.tint("light", .5, ["nose", "browridge", "cheekbone_*", "chin"], spots={"scale": .5, "min": .5, "seed": 8})


def _queen_hair(k):
    """Iron hair scraped back from the brow, shorn over the scar, and one rope of a plait before the right shoulder with a sounding lead at its end."""
    g = k.geo
    hw, hh, hd, hy, hz = [g[q] for q in ("hw", "hh", "hd", "hy", "hz")]
    fz = hz + hd
    k.slices("hairback", "hair", "head", [(hy + hh * 1.20, 0, hz - hd * .26, hw * .58, hd * .60), (hy + hh * .84, 0, hz - hd * .14, hw * 1.06, hd * 1.04), (hy + hh * .20, 0, hz - hd * .24, hw * 1.17, hd * .98), (hy - hh * .40, 0, hz - hd * .48, hw * 1.10, hd * .72), (hy - hh * .85, 0, hz - hd * .75, hw * .80, hd * .40)], c=hw * .36, two_sided=True)
    k.cut("hairback", z=[hz + hd * .42, 99], y=[0, hy + hh * .74])
    k.cut("hairback", z=[hz + hd * .20, 99], y=[0, hy + hh * .02])
    k.tube("temple_l", "hair", "head", [[hw * .70, hy + hh * .74, fz - hd * .36, .34, .20], [hw * 1.03, hy + hh * .34, fz - hd * .44, .36, .20], [hw * 1.08, hy - hh * .10, fz - hd * .78, .34, .20], [hw * .98, hy - hh * .46, hz - hd * .30, .22, .16]], up=[1, 0, .3])
    k.along("hairknot", "hair", "head", [(hz - hd * 1.50, 0, hy + hh * .10, hw * .40, hh * .28), (hz - hd * 1.24, 0, hy + hh * .06, hw * .72, hh * .48), (hz - hd * .8, 0, hy + hh * .08, hw * .60, hh * .42)], c=.3)
    for i, (x, w) in enumerate(((-.62, .16), (-.25, .18), (.14, .18), (.52, .15))):      # combed, in strands
        k.tube("strand%d" % i, "hair" if i % 2 else "hair_lite", "head", [[hw * x, hy + hh * .80, hz + hd * .76, w, .13], [hw * x * .95, hy + hh * 1.19, hz + hd * .06, w * 1.2, .14], [hw * x * .7, hy + hh * .84, hz - hd * .80, w, .13]], lopsided=True)
    sy = g["sy"]
    k.bone("sway_plait", [-hw * .7, hy - hh * .5, hz - hd * .55], "chest")
    pts = [(-hw * .55, hy - hh * .10, hz - hd * .95), (-hw * 1.15, hy - hh * .85, hz - hd * .60), (-2.7, sy + 1.6, g["fs"] + .9), (-2.75, sy - .8, g["fs"] + 2.55), (-2.5, sy - 3.4, g["fs"] + 2.95), (-2.35, sy - 6.0, g["fs"] + 2.85)]
    n = 11
    f = lambda u: [lerp(a, b, u * (len(pts) - 1) - int(min(u * (len(pts) - 1), len(pts) - 2))) for a, b in zip(pts[int(min(u * (len(pts) - 1), len(pts) - 2))], pts[int(min(u * (len(pts) - 1), len(pts) - 2)) + 1])]      # noqa: E731
    for i in range(n):
        a, b = f(i / n), f((i + 1.25) / n if i < n - 1 else 1)
        s = .22 * (-1) ** i
        w = .62 - .02 * i
        k.tube("plait%d" % i, "hair" if i % 3 else "hair_lite", "sway_plait" if i > 2 else "head", [[a[0] + s, a[1], a[2], w * .72, w * .66], [lerp(a[0], b[0], .5) + s * .6, lerp(a[1], b[1], .5), lerp(a[2], b[2], .5), w, w * .84], [b[0] - s, b[1], b[2], w * .6, w * .55]], lopsided=True)
    x, y, z = pts[-1]
    k.tube("plaitcord", "wrap", "sway_plait", [[x, y + .3, z, .46, .44], [x, y - .6, z, .42, .40]], lopsided=True)
    k.slices("plaitlead", "lead", "sway_plait", [(y - .5, x, z, .22, .22), (y - .9, x, z, .44, .44), (y - 2.5, x, z, .52, .52), (y - 2.8, x, z, .34, .34)], c=.18, lopsided=True)
    k.tint("hair_deep", .7, ["hairback", "hairknot", "plait*"], spots={"scale": .45, "min": .5, "seed": 3, "stretch": [1, .3, 1]})


def _queen_coat(k):
    """A pilot's coat of tarred cloth to the calf, its collar up to the ears, and over the shoulders a cape of old sail."""
    g = k.geo
    hip, wy, cy, sy, fs = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    R = lambda y, x, z, w, d, b: (y, x, z, w, d, {"bone": b})         # noqa: E731
    k.slices("coat", "coat", "chest", [R(sy + .85, 0, fs, 2.3, 1.62, "chest"), R(sy - .5, 0, fs, 3.42, 2.10, "chest"), R(cy, 0, .16, 3.02, 2.14, "chest"), R(wy, 0, .08, 2.46, 1.84, "spine"), R(hip + 1.0, 0, 0, 2.70, 2.02, "body"), R(hip - .4, 0, 0, 2.95, 2.25, "body")], c=.85, two_sided=True, caps=[False, False])
    k.cut(["coat"], z=[fs + .5, 99], ax=[0, .75], y=[wy + .6, 99])
    for i in range(4):                                                 # horn buttons, one lost
        if i != 2:
            k.block("button%d" % i, "bone", "chest" if i < 2 else "spine", [1.15, sy - 1.5 - 1.55 * i, fs + 2.08 - .06 * i], (.22, .22, .10), lopsided=True)
    # the skirt of it: two flaps before, one behind, each its own way
    prof = [(hip + .2, 2.9, 2.2), (hip - 3.4, 3.5, 2.85), (hip - 7.4, 4.15, 3.55), (hip - 10.4, 4.6, 4.05)]
    for n, at, cuts in (("fl", [1.2, hip + .1, 1.5], (dict(x=[-99, .35]), dict(z=[-99, -.25]))), ("fr", [-1.2, hip + .1, 1.5], (dict(x=[-.35, 99]), dict(z=[-99, -.25]))), ("b", [0, hip + .1, -1.5], (dict(z=[.05, 99]),))):
        k.bone("sway_" + n, at, "body")
        k.slices("skirt" + n, "coat", "sway_" + n, [(y, 0, 0, w, d) for y, w, d in prof], c=1.2, two_sided=True, caps=[False, False], lopsided=n != "b")
        for q in cuts:
            k.cut(["skirt" + n], **q)
        k.fringe(["skirt" + n], hip - 9.2, hip - 10.5)
    k.cut(["skirtb"], ax=[0, .16], y=[0, hip - 3.0])                   # its vent
    k.slices("coatsleeve_l", "coat", None, [R(ay + .78, ax - .15, az, .82, .92, "upper_arm_l"), R(ay - .4, ax + .1, az, 1.05, 1.14, "upper_arm_l"), R(lerp(ay, ey, .6), lerp(ax, ex, .6), lerp(az, ez, .6), .90, .98, "upper_arm_l"), R(ey, ex, ez, .82, .90, "upper_arm_l"),
                                            R(ey - .5, ex, ez + .05, .84, .92, "lower_arm_l"), R(lerp(ey, wyy, .75), lerp(ex, wx, .75), lerp(ez, wz, .75), .86, .92, "lower_arm_l")], c=.32, two_sided=True)
    k.slices("cuff_l", "lining", "lower_arm_l", [(lerp(ey, wyy, .58), lerp(ex, wx, .58), lerp(ez, wz, .58), .98, 1.05), (lerp(ey, wyy, .90), lerp(ex, wx, .90), lerp(ez, wz, .90), 1.08, 1.16)], c=.35, two_sided=True)
    # collar: stands round the neck, open before, nothing of the head touches it
    ny = g["neck_y"]
    ring = [(math.radians(a), h) for a, h in ((-138, .55), (-105, 1.5), (-70, 2.15), (-35, 2.45), (0, 2.5), (35, 2.45), (70, 2.15), (105, 1.5), (138, .55))]
    for i, ((a, h), (b, h2)) in enumerate(zip(ring, ring[1:])):
        p, q = ([math.sin(t) * 1.95, -math.cos(t) * 1.75] for t in (a, b))
        m = [(u + v) / 2 for u, v in zip(p, q)]
        w = math.hypot(p[0] - q[0], p[1] - q[1]) / 2 + .16
        out = unit([m[0], 0, m[1]])
        hm = (h + h2) / 2
        k.tube("collar%d" % i, "coat", "chest", [[m[0] * 1.08, sy + .35, fs + m[1] * 1.02, w * 1.12, .22], [m[0] * 1.12, ny + .4, fs + m[1] * 1.12 - .1, w * 1.12, .17], [m[0] * 1.42, ny + .5 + hm, fs + m[1] * 1.42 - .15, w * 1.45, .14]], up=[r(v, 3) for v in out], lopsided=True)
    k.tint("lining", .9, ["collar*"], n=[0, 0, 1], nmin=.35)
    # the cape: sailcloth, tarred once, laced at the throat, longer on the lamp's side
    k.slices("cape", "sail", "chest", [(sy + 1.35, 0, fs - .1, 1.9, 1.7), (sy + .75, 0, fs - .05, 3.4, 2.15), (sy - .4, .1, fs - .1, 4.75, 2.65), (sy - 2.6, .2, fs - .2, 5.25, 3.0), (sy - 4.8, .3, fs - .3, 5.4, 3.2)], c=1.3, two_sided=True, caps=[False, False], lopsided=True)
    k.cut(["cape"], z=[fs + .2, 99], x=[-99, 1.0])
    k.cut(["cape"], x=[-99, -2.2], y=[0, sy - 1.6])
    k.cut(["cape"], z=[fs + .6, 99], x=[.9, 2.4], y=[0, sy - 1.2])
    k.fringe(["cape"], sy - 3.2, sy - 4.9)
    k.bone("sway_cape", [1.2, sy + .2, fs - 2.2], "chest")
    k.slices("capelong", "sail", "sway_cape", [(sy + .3, .6, fs - 1.1, 3.9, 1.5), (sy - 3.0, 1.2, fs - 1.5, 4.6, 2.1), (hip + .5, 1.5, fs - 2.0, 4.9, 2.7), (hip - 7.0, 1.7, fs - 2.6, 5.2, 3.1)], c=1.3, two_sided=True, caps=[False, False], lopsided=True)
    k.cut(["capelong"], z=[fs - 1.0, 99], x=[-99, 4.4])
    k.cut(["capelong"], z=[fs - .2, 99])
    k.fringe(["capelong"], hip - 4.6, hip - 7.1)
    k.cut(["capelong"], spots={"scale": 1.6, "min": .80, "seed": 35}, y=[0, sy - 5])
    k.tube("capecord", "wrap", "chest", [[-1.75, sy + .75, fs + 1.35, .16, .14], [-.4, sy + .15, fs + 2.18, .16, .14], [1.2, sy + .55, fs + 2.0, .16, .14]], lopsided=True)
    k.tint("sail_deep", .8, ["cape", "capelong"], spots={"scale": 1.3, "min": .50, "seed": 32, "stretch": [1.2, .35, 1.2]})
    k.tint("coat_deep", .55, ["capelong"], y=[-9, hip - 1], soft=6, spots={"scale": 1.2, "min": .4, "seed": 36})
    k.tint("salt", .4, ["cape"], y=[-9, sy - 3.0], spots={"scale": .8, "min": .45, "seed": 33})
    # a wide sash, a belt over it, and what hangs there: the book, a ring of rings that were on other fingers
    k.slices("sash", "sash", "body", [(hip + 2.9, 0, .05, 2.66, 2.02), (hip + 1.7, 0, .05, 2.82, 2.16), (hip + .5, 0, .02, 2.96, 2.26)], c=.85)
    k.slices("belt", "leather", "body", [(hip + 1.35, 0, .04, 2.98, 2.30), (hip + .55, 0, .04, 3.04, 2.34)], c=.9)
    k.block("buckle", "brass", "body", [0, hip + .95, 2.42], (.62, .58, .14), c=.12)
    k.block("bucklehole", "lash", "body", [0, hip + .95, 2.54], (.32, .28, .06))
    k.bone("sway_book", [-2.55, hip + .7, 1.3], "body")
    k.block("ledger", "leather", "sway_book", [-2.95, hip - 1.0, 1.55], (.36, 1.35, 1.0), rot=[0, -24, 4], lopsided=True)
    k.block("ledgerleaves", "bone", "sway_book", [-2.95, hip - 1.0, 1.62], (.24, 1.22, 1.02), rot=[0, -24, 4], lopsided=True)
    k.bone("sway_rings", [2.4, hip + .6, 1.7], "body")
    k.tube("ringcord", "wrap", "sway_rings", [[2.55, hip + .8, 1.85, .12, .12], [2.7, hip - 1.9, 2.0, .12, .12]], lopsided=True)
    for i, (dy, a) in enumerate(((-.9, 10), (-1.35, 70), (-1.75, -30), (-2.1, 40))):
        c, s = math.cos(math.radians(a)) * .42, math.sin(math.radians(a)) * .42
        k.tube("ring%d" % i, "gold", "sway_rings", [[2.68 + math.sin(t) * c, hip + dy + math.cos(t) * .42, 2.0 + math.sin(t) * s, .11, .11] for t in [math.tau * q / 6 for q in range(7)]], lopsided=True)
    k.tint("coat_deep", .75, ["coat*", "skirt*", "coatsleeve_*", "collar*"], spots={"scale": 1.4, "min": .52, "seed": 25, "stretch": [1.2, .3, 1.2]})
    k.tint("coat_pale", .55, ["coat*", "skirt*", "coatsleeve_*"], spots={"scale": 1.0, "min": .66, "seed": 26, "stretch": [1.2, .3, 1.2]})
    k.tint("salt", .45, ["skirt*"], y=[hip - 9.0, hip - 7.4], spots={"scale": 1.0, "min": .42, "seed": 27, "stretch": [1, .5, 1]})
    k.tint("coat_deep", .9, ["skirt*"], y=[-9, hip - 8.4], soft=1.5)
    k.tint("sash_deep", .7, ["sash"], spots={"scale": .9, "min": .5, "seed": 28, "stretch": [.6, 1.6, .6]})


def boss_smuggler_queen():
    k = figure("boss_smuggler_queen", "The smuggler queen: tall, grey and straight as a post in the tide, in a pilot's coat with a cape of old sail. On her blind side she carries the riding light of a ship that did not come in, in the other hand a bargeman's hook longer than herself. While both her eyes look at you she means the blow she shows.",
               dict(H=29.6, hip=.492, sh=3.55, shy=.785, fore=(.25, .75), chest=(2.65, 1.75), waist=(1.95, 1.45), hips=(2.35, 1.65), head=(1.46, 1.98, 1.70), arm=.335, thick=.84, splay=.5, hand=1.12, hipx=1.42, foot=(.92, 2.3, .62), neck_y=24.4),
               skin="#a5826a", deep="#6f5140", light="#c3a38a", inner="#7f5a4c", hair="#77736b", hair_deep="#48443f", hair_lite="#a19c90", lips="#865b4b", lash="#1c1512", hollow="#5a3d32", scar="#d2ac9a", eye_lit="#e0a548", eye_milk="#c9d2cc", shirt="#8b826c", shirt_deep="#5e5746",
               coat="#2f3230", coat_deep="#181a1a", coat_pale="#50534b", lining="#2f5450", lining_deep="#1b3230", sail="#7d6f55", sail_deep="#4a4132", salt="#a6a290", sash="#54231f", sash_deep="#331513", hose="#38352f", hose_deep="#201e1b", boot="#2b211a", boot_deep="#17110d",
               leather="#4a3424", leather_deep="#2a1c13", brass="#8a6d34", brass_deep="#54411f", verdigris="#4e7a68", iron="#5d5f5f", iron_lite="#9aa09f", rust="#6b3f26", wood="#6d5439", wood_deep="#3e2e1f", lead="#4c5054", glow="#f3a63c", flame="#fff0b8", gold="#b9964a", bone="#a89c80")
    for m, kd, f in (("lining", "cloth", dict(grain=.12)), ("sail", "cloth", dict(grain=.15, streak=3)), ("coat", "cloth", dict(grain=.12, streak=3)), ("sash", "cloth", dict(grain=.12)), ("brass", "metal", dict(grain=.14)), ("lead", "metal", {}), ("hair_lite", "hair", dict(grain=.2, streak=4)), ("scar", "matte", {})):
        k.mat(m, kd, **f)
    for m, kd in (("lash", "matte"), ("hollow", "matte"), ("lips", "matte"), ("eye_lit", "ember"), ("eye_milk", "eye"), ("flame", "ember"), ("glow", "glow")):
        k.mat(m, kd, grain=.05 if m == "glow" else 0, top=0, under=0, edge=0)
    one_hand(k, ["finger*", "palm_l", "thumb_l"])
    fingers_that_open(k, "l")
    fingers_that_open(k, "r")
    _queen_face(k)
    _queen_hair(k)
    _queen_coat(k)
    g = k.geo
    kn, hx = g["knee"], g["hx"]
    k.slices("boottop_l", "boot", "leg_l1", [(kn + .3, hx * 1.11, .05, 1.30, 1.38), (kn - 1.0, hx * 1.11, 0, 1.22, 1.30)], c=.4, two_sided=True)
    k.tint("salt", .3, ["bootleg_*", "foot_*", "boottop_*"], y=[-9, 3.2], spots={"scale": .8, "min": .45, "seed": 41})
    _lamp(k)
    _hook(k)
    k.armed = False
    k.tint("deep", .4, ["skull", "palm_*", "rgt_*", "open*", "tip*", "thumb_*", "neck", "neck_base"], spots={"scale": .8, "min": .60, "seed": 5})
    k.coats = {"queen": {}}
    k.look = {"rim": .34, "glow_energy": 1.5}
    k.extra.update(grand=True, stature={"height": 1.86, "radius": .34, "length": .8, "clear": 0.0})
    x, y, z = g["grip"]
    leaves(k, ["lamp*"], "lamp", [x, y - 7, z])
    k.life["points"]["weapon_l"] = {"bone": "hand_l", "at": [r(x), r(y), r(z)]}
    _queen_clips(k)
    return k


class _Queen(_Hands):
    BUTT, HEAD, LAMP, LONG = BUTT, HEAD, LAMP, 10.2
    PANELS = {"sway_fl": (1, "l"), "sway_fr": (1, "r"), "sway_b": (-1, "lr")}
    marks = ((0, 0, -BUTT - .3), (0, 0, HEAD + 6.6), (0, 4.4, HEAD), (0, 3.6, HEAD - 2.9))

    def also(self, a, b, u, pose, W):
        s = lerp(a.get("wink", 0), b.get("wink", 0), u)                # open, it is a finger's breadth inside her head
        pose["wink"] = [0, 0, 0, 0, r(.25 * (1 - s), 2), r(-1.1 * (1 - s), 2)]
        for n, k_ in (("sway_book", .8), ("sway_rings", .9), ("sway_plait", .35), ("sway_cape", 1)):
            R, o = W[self.mo.bones[self.ix[n]][1]]
            d = R.T @ np.array([0, -1.0, 0])
            if n == "sway_cape":                                      # it hangs behind her, never through her nor through the floor
                a = max(2, min(75, math.degrees(math.atan2(-d[2], -d[1]))))
                for _ in range(40):
                    if (R @ turned(a) @ np.array([1.5, -16.5, -2.0]))[1] + o[1] + (R @ (self.at[n] - self.at["chest"]))[1] > .4:
                        break
                    a += 3
                pose[n] = [a, 0, 0]
                continue
            pose[n] = [max(-60, min(60, math.degrees(math.atan2(-d[2], -d[1])) * k_)), 0, max(-40, min(40, math.degrees(math.atan2(d[0], -d[1])) * k_))]


_QUEEN = {}


def _queen_clips(k):
    P = _Queen(k)
    k.unsettled = True
    hold = lambda x, y, z, e=(.1, -1, .25), al=(.25, 0, 1): ("free", (x, y, z), al, e, 1.0)      # noqa: E731
    gf = {"leg_l": [.9, 0, 2.0], "leg_r": [-.3, 0, -.8]}
    # she stands with her weight on the right leg and the hook, the lamp a little out from her on the blind side
    stand = {"pose": {"body": [0, 8, 2.5, -.5, -.35, 0], "spine": [1, 0, -2], "chest": [2, -2, -1.5], "neck": [2, 0, 0], "head": [-1, -8, 1]}, "feet": gf,
             "tool": {"butt": (-8.0, .3, 5.0), "along": (.03, 1, -.04), "edge": (-.55, 0, .85)}, "R": ("tool", 6.0), "L": hold(8.6, 17.6, 6.2), "poleL": (.7, -.7, -.6), "poleR": (.8, -.8, -.2)}
    breath = more(stand, {"spine": [-.8, 0, 0], "chest": [-1.4, .6, 0], "head": [1.0, 2, 0]}, L=hold(8.7, 17.9, 6.3), swing=(3, 2))
    P.stand = P.loop("stand", [dict(stand, t=0), dict(breath, t=.45), dict(stand, t=1, swing=(0, 0))], 5.0, step=.5)
    s0, end = dict(stand, t=0), dict(stand, t=1)
    # PARRY: the hook goes up behind and over her, straight as a mast, and stops there; the lamp is drawn in low
    take = {"pose": {"body": [2, -14, 0, 0, -1.2, -.8], "spine": [0, -4, 0], "chest": [0, -10, 0], "neck": [0, 0, 0], "head": [-4, 24, 0]}, "feet": {"leg_l": [1.2, 0, 3.2], "leg_r": [-1.0, 0, -2.6]},
            "tool": {"at": (-9.5, 23.0, 4.5), "along": (-.05, .98, -.15), "edge": (-.75, 0, .66)}, "R": ("tool", -2.0), "L": hold(8.4, 14.8, 2.0), "swing": (-10, 4), "poleR": (1, -.5, -.2), "poleL": (.8, -.4, -.8)}
    high = {"pose": {"body": [-5, -10, 0, 0, .1, -1.0], "spine": [-4, -4, 0], "chest": [-7, -8, 3], "neck": [2, 0, 0], "head": [6, 20, 0]}, "feet": {"leg_l": [1.2, 0, 3.6], "leg_r": [-1.0, .3, -3.2]},
            "tool": {"at": (-5.0, 34.0, 2.6), "along": (.03, .985, -.17), "edge": (-.75, 0, .66)}, "R": ("tool", -3.0), "L": hold(8.0, 14.4, 1.0), "swing": (6, 2), "poleR": (1, .1, .2), "poleL": (.8, -.4, -.8)}
    high1 = more(high, {"body": [-1.5, 0, 0, 0, .1, -.3], "chest": [-2, 0, 0]}, tool={"at": (-5.0, 34.0, 1.4), "along": (.03, .955, -.30), "edge": (-.75, .1, .66)}, swing=(0, 0))
    P.once("rear", [s0, dict(take, t=.28), dict(high, t=.60), dict(high, t=.80), dict(high1, t=1)], 1.05)
    over = more(high, {"body": [10, 8, 0, 0, -.8, 1.6], "chest": [10, 8, 0], "head": [-10, -16, 0]}, feet={"leg_l": [1.2, 1.0, 6.0], "leg_r": [-1.0, 0, -3.2]}, tool={"at": (-3.8, 33.0, 10.0), "along": (.03, .62, .78), "edge": (0, -.78, .62)}, R=("tool", -7.0), poleR=(1, .1, 0))
    down = {"pose": {"body": [20, 10, 0, 0, -4.4, 3.4], "spine": [8, 4, 0], "chest": [12, 12, 0], "neck": [0, 0, 0], "head": [-28, -22, 0]}, "feet": {"leg_l": [1.3, 0, 8.6], "leg_r": [-1.2, 1.0, -4.6, 24]},
            "tool": {"at": (-2.0, 13.0, 22.0), "along": (.05, -.42, .91), "edge": (0, -.91, -.42)}, "R": ("tool", -8.5), "L": hold(9.4, 14.0, -5.0), "swing": (-24, 6), "poleR": (.9, .5, -.3), "poleL": (.9, -.1, -.8)}
    P.once("strike", [dict(high1, t=0), dict(over, t=.32), dict(down, t=LAND, how="in"), dict(down, t=.68), dict(take, t=.86), end], .85, step=.05)
    # NO PARRY: down on her haunches, arms wide: the hook out flat behind her right hand, the lamp out on the left
    crouch = {"leg_l": [2.4, 0, 3.2], "leg_r": [-2.8, 0, -2.4]}
    low = {"pose": {"body": [22, -16, 0, 0, -6.4, -1.4], "spine": [8, -6, 0], "chest": [8, -14, 0], "neck": [0, 0, 0], "head": [-32, 34, 0]}, "feet": crouch,
           "tool": {"at": (-14.0, 16.4, -1.0), "along": (-.97, .04, -.22), "edge": (.22, .1, -.97)}, "R": ("tool", -2.0), "L": hold(11.4, 19.4, 6.4, (.5, -.86, .1)), "swing": (0, 10), "poleR": (.7, -.6, -.6), "poleL": (.7, -.8, -.4)}
    low1 = more(low, {"body": [1, -6, 0, 0, -.4, 0], "chest": [0, -4, 0], "head": [0, 8, 0]}, tool={"at": (-13.6, 15.8, -2.6), "along": (-.93, .02, -.36), "edge": (.36, .1, -.93)})
    P.once("rear2", [s0, dict(low, t=.54), dict(low, t=.82), dict(low1, t=1)], 1.05)
    sw1 = {"pose": {"body": [24, 12, 0, 0, -6.8, 1.6], "spine": [8, 6, 0], "chest": [10, 14, 0], "neck": [0, 0, 0], "head": [-36, -24, 0]}, "feet": {"leg_l": [2.4, 0, 3.2], "leg_r": [-2.6, 0, .6]},
           "tool": {"at": (-1.5, 11.0, 17.0), "along": (.22, -.18, .96), "edge": (.97, 0, -.22)}, "R": ("tool", -8.0), "L": hold(11.0, 19.0, 0.0, (.5, -.86, .1)), "swing": (-26, 12), "poleR": (.9, -.3, -.4), "poleL": (.7, -.8, -.4)}
    sw2 = {"pose": {"body": [18, 34, 0, 0, -6.0, 1.0], "spine": [6, 10, 0], "chest": [8, 20, 0], "neck": [0, 0, 0], "head": [-26, -44, 0]}, "feet": {"leg_l": [2.4, 0, 3.2], "leg_r": [-2.4, 0, 1.4]},
           "tool": {"at": (10.0, 15.0, 13.0), "along": (.93, .0, .36), "edge": (.36, 0, -.93)}, "R": ("tool", -8.0), "L": hold(9.4, 17.0, -7.0, (.3, -.95, .1)), "swing": (-10, 14), "poleR": (.7, -.4, .2), "poleL": (.7, -.8, -.6)}
    mid = {"pose": {"body": [24, -2, 0, 0, -7.0, .4], "spine": [8, 0, 0], "chest": [10, 0, 0], "neck": [0, 0, 0], "head": [-36, 2, 0]}, "feet": crouch,
           "tool": {"at": (-10.5, 11.6, 10.0), "along": (-.66, -.14, .74), "edge": (.74, 0, .66)}, "R": ("tool", -5.0), "L": hold(11.0, 18.8, 5.0, (.5, -.86, .1)), "swing": (-14, 12), "poleR": (.9, -.4, -.5), "poleL": (.7, -.8, -.4)}
    P.once("strike2", [dict(low1, t=0), dict(mid, t=.36), dict(sw1, t=LAND, how="lin"), dict(sw2, t=.72, how="out"), dict(take, t=.88, arc=(0, 0, 3)), end], .85, step=.05)
    # the false one: up goes the hook as if she meant it, but the lamp comes at your face, and behind it she has shut her eye
    dazzle = more(high, {"body": [4, 14, 0, 0, -.4, 1.2], "chest": [6, 14, 0], "head": [-6, -26, -13]}, L=hold(4.4, 31.6, 11.4, (0, .1, 1), (1, 0, .1)), swing=(5, 0), wink=1, poleL=(.9, -.5, 0))
    draws = more(take, {"head": [0, -8, -10]}, L=hold(7.6, 21.0, 9.0, (0, -.7, .8), (.8, 0, .6)), swing=(-8, 0), wink=1)
    drops = more(low, {"body": [-8, 10, 0, 0, 2.6, 1.0], "head": [6, -14, -6]}, tool={"at": (-13.6, 24.0, -1.0), "along": (-.72, .62, -.30), "edge": (.3, .3, -.9)}, L=hold(8.0, 24.0, 12.5, (0, -.5, .9), (.9, 0, .3)), wink=1, poleR=(1, -.2, -.4))
    P.once("feint", [s0, dict(draws, t=.14), dict(dazzle, t=.34), dict(dazzle, t=.50), dict(drops, t=.64), dict(low, t=.80, wink=.6), dict(low, t=.88), dict(low1, t=1)], 1.7)
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}
    # the plain one: from the shoulder, across, hooking at the collar
    cock = {"pose": {"body": [2, -26, 0, 0, -1.4, -1.0], "spine": [0, -8, 0], "chest": [0, -20, 0], "neck": [0, 0, 0], "head": [-2, 46, 0]}, "feet": {"leg_l": [1.0, 0, 3.6], "leg_r": [-1.2, 0, -2.6]},
            "tool": {"at": (-9.6, 24.6, -3.0), "along": (-.40, .42, -.80), "edge": (-.5, -.86, -.1)}, "R": ("tool", -3.0), "L": hold(8.6, 17.4, 7.0), "swing": (4, 0), "poleR": (1, -.1, -.4), "poleL": (.7, -.7, -.6)}
    cut = {"pose": {"body": [10, 16, 0, 0, -2.0, 2.4], "spine": [4, 6, 0], "chest": [6, 16, 0], "neck": [0, 0, 0], "head": [-14, -30, 0]}, "feet": {"leg_l": [1.0, 0, 5.8], "leg_r": [-1.2, .4, -3.0, 12]},
           "tool": {"at": (-1.5, 22.5, 17.5), "along": (.16, -.10, .98), "edge": (.96, -.2, -.16)}, "R": ("tool", -7.0), "L": hold(9.8, 16.4, -2.0), "swing": (-20, 6), "poleR": (.9, -.2, -.3), "poleL": (.8, -.5, -.7)}
    past = {"pose": {"body": [8, 30, 0, 0, -1.8, 1.6], "spine": [2, 8, 0], "chest": [4, 20, 0], "neck": [0, 0, 0], "head": [-8, -44, 0]}, "feet": {"leg_l": [1.0, 0, 5.8], "leg_r": [-1.2, 0, -1.8]},
            "tool": {"at": (7.0, 20.5, 14.0), "along": (.82, -.12, .56), "edge": (.55, -.2, -.82)}, "R": ("tool", -6.0), "L": hold(9.0, 16.0, -5.0), "swing": (-8, 8), "poleR": (.7, -.4, .1), "poleL": (.8, -.5, -.7)}
    P.once("blow", [s0, dict(cock, t=.36), dict(cock, t=.5), dict(cut, t=.5 + LAND / 2, how="in"), dict(past, t=.86, how="out"), end], 1.25, step=.06)
    knock = more(stand, {"body": [-6, 10, 4, 0, -.5, -1.2], "chest": [-10, 12, 6], "head": [-8, -16, 10]}, L=hold(10.0, 19.0, 3.4), swing=(24, 10))
    P.once("hurt", [s0, dict(knock, t=.35), end], .42, step=.06)
    P.once("notice", [s0, dict(more(stand, {"chest": [-2, 10, 0], "head": [-3, 18, 0]}, L=hold(8.4, 22.0, 8.6)), t=.40), dict(more(stand, {"chest": [-2, -4, 0], "head": [0, -12, 0]}, L=hold(8.2, 22.6, 9.0)), t=.72), end], 1.6, step=.12)
    # staggered: down on the right knee, all her weight on the hook, the lamp swinging at arm's length
    jolt = {"pose": {"body": [-10, 6, 5, 0, -.8, -2.2], "chest": [-12, 8, 8], "head": [-14, -10, 12]}, "feet": {"leg_l": [1.0, 0, 2.4], "leg_r": [-1.0, 0, -4.4]}, "tool": {"butt": (-9.0, .3, 6.0), "along": (.12, 1, -.16), "edge": (-.55, 0, .85)}, "R": ("tool", 5.0), "L": hold(11.5, 20.5, 1.0), "swing": (30, 14)}
    knee = {"pose": {"body": [14, 14, -8, .6, -7.6, -1.0], "spine": [10, 0, -4], "chest": [14, 4, -6], "neck": [12, 0, 0], "head": [16, 6, 8]}, "feet": {"leg_l": [1.6, 0, 6.0], "leg_r": [-1.0, 2.4, -6.6, 58]},
            "tool": {"butt": (-7.0, .3, 9.0), "along": (.10, 1, -.10), "edge": (-.55, 0, .85)}, "R": ("tool", 6.6), "L": hold(9.6, 11.4, 6.4), "swing": (-14, 10), "poleR": (1, -.3, .2), "poleL": (.8, -.5, -.6)}
    sag = more(knee, {"chest": [4, 0, 0], "head": [6, 4, 4], "body": [1, 0, 0, 0, -.2, 0]}, swing=(8, -4))
    P.once("reel", [s0, dict(jolt, t=.14), dict(knee, t=.36, how="in"), dict(sag, t=.52), dict(knee, t=.68), dict(sag, t=.78, swing=(0, 0)), end], 2.05, step=.09)
    # how she is found: on her heels behind the light she has set down, the hook against her shoulder, going through the book in her head
    squat = {"pose": {"body": [16, 0, 0, 0, -9.0, -1.6], "spine": [12, 0, 0], "chest": [10, 0, 0], "neck": [6, 0, 0], "head": [-14, 6, 0]}, "feet": {"leg_l": [1.8, 0, 4.4], "leg_r": [-1.4, .5, 0.2, 16]},
             "tool": {"butt": (-6.4, .3, 6.0), "along": (.02, 1, -.12), "edge": (-.55, 0, .85)}, "R": ("tool", 1.4), "L": ("free", (4.4, 11.4, 9.6), (.9, 0, .2), (0, -.55, .8), .45), "lamp": ("stands", 6.6, 0, 14.6, 12), "poleL": (.9, -.6, -.2), "poleR": (.9, -.6, -.2)}
    P.loop("rest", [dict(squat, t=0), dict(more(squat, {"chest": [-1.4, 0, 0], "head": [1.2, 2, 0]}), t=.5), dict(squat, t=1)], 5.2, step=1.3)
    # seen: she takes the light by its ring, gets up, holds it out at you and looks along it with the one eye that sees
    reach = more(squat, {"chest": [6, -6, 0], "head": [-4, 0, 0]}, L=("free", (6.6, LAMP - .4, 14.6), (.98, 0, .2), (0, -.8, .6), .3))
    grips = dict(reach, L=("free", (6.6, LAMP, 14.6), (.98, 0, .2), (0, -.8, .6), 1.0))
    lift = dict(grips, lamp="held", face=12)
    rise = more(stand, {"body": [8, 0, 0, 0, -3.0, .4], "chest": [6, 0, 0], "head": [-10, 0, 0]}, L=hold(6.8, 17.0, 11.6, (0, -.8, .6), (.98, 0, .2)))
    shows = {"pose": {"body": [2, 10, 0, 0, -.6, 1.0], "spine": [2, 4, 0], "chest": [4, 16, 0], "neck": [4, 0, 0], "head": [-4, -22, -4]}, "feet": {"leg_l": [1.0, 0, 3.4], "leg_r": [-.6, 0, -1.4]},
             "tool": {"butt": (-8.6, .3, 4.0), "along": (.02, 1, -.05), "edge": (-.55, 0, .85)}, "R": ("tool", 6.0), "L": hold(5.0, 27.8, 11.0, (0, -.35, 1), (1, 0, .1)), "poleL": (.9, -.5, 0), "poleR": (.8, -.8, -.2)}
    looks = more(shows, {"head": [2, 6, 10], "neck": [4, 0, 0], "chest": [2, 0, 0]}, L=hold(5.4, 27.4, 11.2, (0, -.35, 1), (1, 0, .1)))
    knocks = more(stand, {"body": [-2, 0, 0, 0, .2, 0]}, tool={"butt": (-8.0, 4.4, 5.4), "along": (.03, 1, -.04), "edge": (-.55, 0, .85)}, R=("tool", 2.8))
    P.once("signature", [dict(squat, t=0), dict(reach, t=.10), dict(grips, t=.14), dict(lift, t=.145), dict(rise, t=.30), dict(shows, t=.44), dict(looks, t=.58), dict(looks, t=.68), dict(more(stand, {}), t=.82, swing=(10, 0)), dict(knocks, t=.90), dict(stand, t=.945, how="in"), dict(stand, t=1)], 3.7, step=.12)
    # her end, as far as she does it herself: to one knee by the hook, the lamp put down upright, the hand taken from it; then she lets go
    sink = {"pose": {"body": [12, 6, -4, 0, -7.6, -.6], "spine": [8, 0, 0], "chest": [10, 4, -2], "neck": [6, 0, 0], "head": [6, 4, 4]}, "feet": {"leg_l": [1.6, 0, 6.0], "leg_r": [-1.0, 2.4, -6.6, 58]},
            "tool": {"butt": (-7.4, .3, 8.0), "along": (.10, 1, -.10), "edge": (-.55, 0, .85)}, "R": ("tool", 5.0), "L": hold(8.4, 12.8, 10.0, (.1, -.9, .5)), "swing": (6, 4), "poleR": (1, -.3, .2), "poleL": (.8, -.5, -.6)}
    AT = (8.6, 0, 14.8)
    sets = more(sink, {"body": [10, 0, 2, 0, -.8, 1.4], "chest": [6, 0, 4], "head": [2, 6, 0]}, L=("free", (AT[0], LAMP, AT[2]), (.98, 0, .2), (.1, -.8, .6), 1.0))
    down_ = dict(sets, lamp=("stands",) + AT + (0,))
    lets = dict(down_, L=("free", (AT[0] - .2, LAMP + .9, AT[2] - 1.0), (.98, 0, .2), (.1, -.8, .6), .1))
    sees = more(dict(lets, L=("free", (6.4, 8.6, 9.6), (.8, -.1, .5), (.1, -.8, .6), .35)), {"body": [-4, 0, 0, 0, .3, -.6], "chest": [-4, 0, 0], "head": [8, 0, 6]})
    P.once("dead", [s0, dict(jolt, t=.10), dict(sink, t=.32), dict(sets, t=.56), dict(down_, t=.58), dict(lets, t=.66), dict(sees, t=.82), dict(more(sees, {"head": [6, 0, 4], "chest": [3, 0, 0]}), t=1)], 3.0, step=.12)
    _QUEEN.update(P=P, dead=copy.deepcopy(k.clips["dead"]), lamp=(turned(0, 0, 0), np.array([AT[0], AT[1] + LAMP, AT[2]])))
    _queen_gaits(k, P, stand, hold)
    for c in sorted(k.clips):
        if c != "dead":
            thin(k.clips[c])
    k.reach_bad = P.bad


def gait_clips(k, walk=1.0, run=1.9):
    L = k.geo["hip"] / 16
    k.clips["walk"] = {"stride": r(walk * L, 2), "legs": {"duty": .63, "lift": 1.6, "tuck": 32, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": {"body": [3, 0, 0, 0, -.5, 0]}}
    k.clips["run"] = {"stride": r(run * L, 2), "legs": {"duty": .43, "lift": 2.8, "tuck": 46, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": {"body": [12, 0, 0, 0, -1.2, 0]}}
    import monster_kit as mk
    mk.fit_gait(k)


def _queen_gaits(k, P, stand, hold):
    """She walks with the hook as with a third leg; running she trails it, its iron low before her."""
    gait_clips(k, 1.25, 2.3)
    for name in ("walk", "run"):
        c = k.clips[name]
        sink = (list(c["pose"]["body"]) + [0] * 6)[4]
        step = c["stride"] * 16
        ms = []
        n = 16
        for i in range(n + 1):
            t = i / n
            s, w = math.sin(math.tau * t), math.cos(math.tau * t)
            bob = .28 * math.cos(2 * math.tau * (t - .3)) - .28
            if name == "walk":
                q = (t + .08) % 1
                stay = .56
                if q < stay:                                           # its shoe stands and the ground goes by under her
                    z, y, lean = 8.4 - step * q, 0.3, lerp(-.10, .30, q / stay)
                else:
                    v = (q - stay) / (1 - stay)
                    e = v * v * (3 - 2 * v)
                    z, y, lean = lerp(8.4 - step * stay, 8.4, e), .3 + 2.6 * math.sin(math.pi * v), lerp(.30, -.10, e)
                pose = {"body": [3, r(5 * w), r(1.5 * s), 0, r(sink + bob), 0], "spine": [2, 0, 0], "chest": [3, r(-8 * w), 0], "neck": [2, 0, 0], "head": [-6, r(3 * w), 0]}
                m = {"t": t, "pose": pose, "tool": {"butt": (-8.4, y, z), "along": (.02, 1, lean), "edge": (-.55, 0, .85)}, "R": ("tool", 5.4), "L": hold(8.6, 17.4 + .3 * s, 7.0 + 1.2 * w), "swing": (r(7 * s), 2), "poleL": (.7, -.7, -.6), "poleR": (.8, -.8, -.2)}
            else:
                pose = {"body": [13, r(7 * w), r(2 * s), 0, r(sink + 1.4 * bob), 0], "spine": [6, 0, 0], "chest": [8, r(-12 * w), 0], "neck": [2, 0, 0], "head": [-20, r(5 * w), 0]}
                m = {"t": t, "pose": pose, "tool": {"at": (-7.6, 15.4 + .5 * s, 2.0 - 2.4 * w), "along": (.10, -.16, .98), "edge": (.9, 0, -.1)}, "R": ("tool", 0), "L": hold(9.4, 18.4 + .5 * s, 7.6 + 2.0 * w), "swing": (r(-16 + 12 * s), 5), "poleL": (.8, -.5, -.7), "poleR": (.8, -.4, -.8)}
            ms.append(dict(m, how="lin"))
        P.loop(name, ms, 1.0, step=1, clip={q: v for q, v in c.items() if q not in ("pose", "keys")})
        k.clips[name].pop("cycle_s", None)


SPECIES["boss_smuggler_queen"] = boss_smuggler_queen


@end_of("boss_smuggler_queen")
def _burns_on(spec, clip, A):
    """She has put the lamp down; the rest is falls.py's lying, reached from her knees. The lamp stands and burns."""
    if not _QUEEN:
        boss_smuggler_queen()
    P, first = _QUEEN["P"], copy.deepcopy(_QUEEN["dead"])
    lies = clip["keys"][-1]
    s1, s2, s3 = first["cycle_s"], .95, 1.3
    tool = (np.stack([unit(np.cross([0, 1.0, 0], unit((-.45, 0, .89)))), [0, 1.0, 0], unit((-.45, 0, .89))], 1), np.array([-13.0, .6, 4.0]))
    over = topple(spec, clip, P, first["keys"][-1], lies, tool, s2, _QUEEN["lamp"])
    whole = s1 + s2 + s3
    ks = [dict(q, t=r(q["t"] * s1 / whole, 4)) for q in first["keys"]] + [dict(q, t=r((s1 + q["t"] * s2) / whole, 4)) for q in over]
    ks.append(dict(copy.deepcopy(ks[-1]), t=1))
    clip["keys"][:] = ks
    even(clip)
    clip["cycle_s"], clip["even"] = r(whole, 2), True
    spec["falls"] = [[r(.32 * s1 / whole, 3), .3, 0.0], [r((s1 + .8 * s2) / whole, 3), 1.0, .3]]
    A.done, A.share = [], 1.0
