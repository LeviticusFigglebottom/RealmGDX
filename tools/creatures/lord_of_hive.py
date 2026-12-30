"""The hive's queen: she cannot fly any more, the hive carries her (docs/prod/creatures/BOSSES.md).

She is swollen, pale and old, and hardly moves. What moves is the litter under her, and that is made of the living: six
bearers, and a floor of others that have hooked their legs into each other and do not let go. So a moment here says where
the litter is and how it leans (`raft`), how she holds herself on it, and what each bearer does; `Hive.state` finds the
bearers' backs, legs and arms from that, `Hive.bake` makes angles of it. Lengths are voxels (16 = 1 m); +z is before her,
+x her left. The bearers are a b (fore), c d (middle), e f (hind); a c e go on her left."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves, thing_low
import copy
import random                                                          # seeded: the same bearers every time
import falls

SPECIES = {}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731
rot = falls.rot
BEARERS = "abcdef"
SIDE = {c: 1 if c in "ace" else -1 for c in BEARERS}
RAFT = V3(0, 14.0, -2.0)                                               # the middle of the litter as it is drawn
HALF = 1.7                                                             # half as thick as it is
# where a bearer has the litter on its back (out, along), which way it goes, how big it is
PLACE = {"a": (6.2, 7.6, 10, 1.0), "c": (8.4, -1.5, 58, 1.06), "e": (6.0, -10.5, -8, 1.1)}
PLACE.update({b: PLACE[a] for a, b in (("a", "b"), ("c", "d"), ("e", "f"))})
MID, HIND, ARM = V3(1.6, -1.1, .3), V3(1.4, -1.2, -2.2), V3(1.5, -.9, 2.3)      # its hips, and where the arms that hold are set on
FEMUR, SHIN, HOLD = 7.6, 11.4, 9.0
FEET = ("ml", "mr", "hl", "hr")
HEAD, GASTER, WING = V3(0, .2, 3.2), V3(0, .1, -3.4), V3(.95, 1.9, -.4)
# herself, as she is drawn
WAIST, CHEST, SKULL = V3(0, 19.0, 3.4), V3(0, 26.0, 4.2), V3(0, 33.6, 4.8)
SHOULDER, ELBOW, TIP = V3(3.1, 30.4, 4.6), V3(10.2, 22.6, .6), V3(5.4, 9.0, 13.0)
BELLY = [V3(0, 20.0, 1.0), V3(0, 22.4, -7.0), V3(0, 22.0, -15.0), V3(0, 18.6, -22.5)]      # the joints of the great abdomen
CELL = V3(0, 25.2, 9.4)                                                # what she holds before her breast
SMALL = V3(1.9, 27.6, 6.4)                                             # the small hands that hold it
MANT = V3(2.5, 31.6, 1.9)
FEELER = V3(.9, 37.2, 6.6)
m_ = lambda v, s: V3(*v) * V3(s, 1, 1)                                 # noqa: E731


def unit(v):
    return v / max(1e-9, np.linalg.norm(v))


def frame_of(d, p):
    d = unit(d)
    p = unit(p - d * (p @ d))
    return np.stack([d, p, np.cross(d, p)], 1)


def bent(H, T, a, b, pole):
    """Hip, foot, two lengths: the knee, where the foot really comes to, and the axis the knee turns on: square to both halves, so neither ever rolls over."""
    d = T - H
    far = np.linalg.norm(d)
    d = unit(d)
    L = min(max(far, abs(a - b) + .6), (a + b) * .996)
    x = (a * a - b * b + L * L) / (2 * L)
    p = pole - d * (pole @ d)
    p = unit(p) if np.linalg.norm(p) > 1e-6 else V3(0, 1, 0)
    return H + d * x + p * math.sqrt(max(0.0, a * a - x * x)), H + d * L, np.cross(d, p)


def boss_hive_queen():
    k = Kit("boss_hive_queen", "The mother of the hive, older than the walls she lies in. Her wings have worn away to rags and her body has grown too great for her legs, so the hive carries her: six bearers under a floor of others that have locked their limbs together and do not let go. She sits upright on it, pale, and does not hurry. Before her breast she holds a cell of old wax that nobody has opened.", .25)
    k.u = 1.0
    k.unsettled = True                                                 # it is held to the floor here
    k.colors.update({"pale": "#b3a68c", "pale_deep": "#7f6c58", "pale_lite": "#cfc6ae", "bruise": "#7a5550", "vein": "#6b4a42", "plate": "#3f3027", "plate_deep": "#241b17", "plate_lite": "#6a5442",
                     "mask": "#a89a80", "mask_deep": "#6b5a48", "eye": "#0f0c0b", "glint": "#c98f3c", "horn": "#2c211b", "horn_lite": "#5a4635", "wax": "#74603a", "wax_deep": "#463722", "wax_pale": "#93825a", "honey": "#a8641c",
                     "rag": "#6f6452", "rag_deep": "#3f372d", "rag_pale": "#978b74", "shell": "#33291f", "shell_deep": "#1c1613", "shell_lite": "#5b4935", "ash": "#544837", "blind": "#8c8169", "claw": "#19130f",
                     "smoke": "#6a604f", "smoke_deep": "#433b31", "silver": "#8f8c80", "old": "#241a0f",
                     "bleached": "#4c4034", "bleached_deep": "#352c24", "bleached_worn": "#65584a", "smoked": "#2f2826", "smoked_deep": "#1a1615", "smoked_worn": "#574c45"})
    for m, kd, f in (("pale", "skin", dict(grain=.12, streak=1, under=.30)), ("plate", "leather", dict(grain=.16, edge=.12)), ("mask", "leather", dict(grain=.10, edge=.08)), ("horn", "leather", dict(grain=.14, streak=3, edge=.12)), ("wax", "matte", dict(grain=.18, edge=.10)),
                     ("rag", "cloth", dict(grain=.16, streak=5)), ("shell", "leather", dict(grain=.20, edge=.14)), ("bleached", "leather", dict(grain=.16, edge=-.34)), ("bleached_worn", "leather", dict(grain=.16, edge=-.24)), ("smoked", "leather", dict(grain=.16, edge=-.70)), ("smoked_worn", "leather", dict(grain=.16, edge=-.45)), ("claw", "leather", {}), ("smoke", "cloth", dict(grain=.14, streak=4)), ("blind", "matte", {}), ("silver", "metal", dict(grain=.12)), ("old", "matte", {})):
        k.mat(m, kd, **f)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    k.mat("glint", "ember", grain=0, top=0, under=0, edge=0)
    k.mat("honey", "ember", grain=.2, top=0, under=0, edge=0)
    H = Hive(k)
    _litter(k)
    for c in BEARERS:
        _bearer(k, H, c)
    _belly(k)
    _herself(k)
    _cell(k)
    _colours(k)
    k.coats = {"old": {}}
    k.look = {"rim": .36, "eye_shine": .5, "glow_energy": 1.1, "hot_peak": .7}
    k.life = {"body": "body", "head": "head", "look": [["chest", .2, .15, 0], ["head", .5, .5, 0]], "points": {"head": {"bone": "head", "at": [0, 36.0, 7.0]}}}
    k.extra.update(grand=True, impact="leather", hot=["rear", "strike", "rear2", "strike2", "signature"])
    leaves(k, ["cell*"], "cell", [float(v) for v in CELL])
    _clips(k, H)
    _lies(k)
    return k


SPECIES["boss_hive_queen"] = boss_hive_queen


# ------------------------------------------------------------------ the bones, and how a moment becomes a pose

class Hive:
    def __init__(self, k):
        self.ended = {}
        self.k, self.at, self.par, self.order = k, {}, {}, []
        B = self.bone
        B("body", (0, 0, 0), "")
        B("raft", RAFT, "body")
        B("waist", WAIST, "raft")
        B("chest", CHEST, "waist")
        B("head", SKULL, "chest")
        for n, s in (("l", 1), ("r", -1)):
            B("jaw_" + n, m_((.9, 34.0, 8.0), s), "head")
            B("feeler_" + n, m_(FEELER, s), "head")
            B("uparm_" + n, m_(SHOULDER, s), "chest")
            B("loarm_" + n, m_(ELBOW, s), "uparm_" + n)
            B("small_" + n, m_(SMALL, s), "chest")
            B("sway_mant_" + n, m_(MANT, s), "chest")
        for i, p in enumerate(BELLY):
            B("belly%d" % i, p, "belly%d" % (i - 1) if i else "raft")
        B("cell", CELL, "chest")
        self.o, self.s = {}, {}
        for c in BEARERS:
            x, z, _, s = PLACE[c]
            o = self.o[c] = V3(x * SIDE[c], 9.4, z + RAFT[2])
            self.s[c] = s
            B(c + "_trunk", o, "body")
            B(c + "_head", o + HEAD * s, c + "_trunk")
            B(c + "_gaster", o + GASTER * s, c + "_trunk")
            for g, t in ((1, "l"), (-1, "r")):
                B(c + "_wing" + t, o + m_(WING, g) * s, c + "_trunk")
                B(c + "_arm" + t, o + m_(ARM, g) * s, c + "_trunk")
            for n in FEET:
                hip, knee, foot = self.drawn(c, n)
                B(c + "_" + n + "0", hip, c + "_trunk")
                B(c + "_" + n + "1", knee, c + "_" + n + "0")
        for b in self.order:
            k.bone(b, self.at[b], self.par[b])
        ix = {b: i for i, b in enumerate(self.order)}
        up = [ix[self.par[b]] if self.par[b] else -1 for b in self.order]
        self.rest = np.array([self.at[b] - (self.at[self.par[b]] if self.par[b] else 0) for b in self.order])
        d = []
        for u in up:
            d.append(0 if u < 0 else d[u] + 1)
        self.depth = [np.array([i for i in range(len(d)) if d[i] == q]) for q in range(1, max(d) + 1)]
        self.up = np.array(up)

    def bone(self, n, at, parent):
        self.at[n], self.par[n] = np.array([r(v) for v in at], float), parent
        self.order.append(n)

    def drawn(self, c, n):
        """Hip, knee and foot of that leg as it is drawn."""
        s, g = self.s[c], 1 if n[1] == "l" else -1
        hip = self.o[c] + m_(MID if n[0] == "m" else HIND, g) * s
        foot = self.o[c] + m_((8.2, 0, 3.4) if n[0] == "m" else (7.4, 0, -7.2), g) * s
        foot[1] = .3
        knee, foot, _ = bent(hip, foot, FEMUR * s, SHIN * s, V3(g * .7, 1, 0))
        return hip, knee, foot

    # ---- a bearer
    def bearer(self, c, raft, out=0, along=0, yaw=0, dy=0, rear=None, head=(0, 0, 0), gaster=None, wing=.0, feet=None, wide=1.0, free=0.0, at=None, pitch=0, roll=0, lie=0.0):
        """Under the litter: from how high that is over it, it knows whether it lies flat, stands, or has reared up and holds it
        with stretched arms. wing: 0 folded, 1 spread. at=(x, z, yaw): it goes by itself (`free` 1), and does not hold."""
        P, R = raft
        g, s = SIDE[c], self.s[c]
        px, pz, py, _ = PLACE[c]
        q = P + R @ V3((px + out) * g, -HALF, pz + along)
        high = q[1]
        t = max(0.0, min(1.0, (high - 12.6) / 11.0)) if rear is None else rear
        y = lerp(max(2.7 * s, high - 2.4 * s), high - 10.6 * s, pm.smooth(t))
        e = [-82 * t + pitch + (0 if t else max(0, 0)), g * (py + yaw), roll * g]
        p = V3(q[0], y + dy, q[2])
        if at is not None:
            p = V3(at[0], lerp(7.6, 2.9, lie) * s + dy, at[1])
            e = [pitch, at[2], roll]
        low = max(0.0, min(1.0, (7.0 * s - p[1]) / 4.0))
        if gaster is None:
            gaster = (lerp(lerp(26, 4, low), 30, t), 0, 0)
        if feet is None:
            feet = [self.stands(c, p, e[1], n, lerp(wide, .62, t) + .30 * low) for n in FEET]
        return {"p": p, "e": V3(*e), "h": V3(*head) + V3(lerp(8, 46, t), 0, 0), "g": V3(*gaster), "w": V3(wing), "f": np.array(feet), "free": V3(free), "t": V3(t)}

    def stands(self, c, p, yaw, n, wide=1.0):
        s, g = self.s[c], 1 if n[1] == "l" else -1
        v = rot([0, yaw, 0]) @ (m_((8.2, 0, 3.4) if n[0] == "m" else (7.4, 0, -7.2), g) * s * V3(wide, 1, wide))
        return V3(p[0] + v[0], .3, p[2] + v[2])

    # ---- a moment
    def moment(self, at=(0, 0, 0), lean=(0, 0, 0), waist=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), jaw=0, L=None, R=None, pole=(1, -.35, -.6), poleR=None, belly=(0, 0, 0), mant=(0, 0, 0), feel=(0, 0, 0), small=0, cell=None, turn=0, each=None, **all_):
        """at, lean: the litter, from where it is drawn. L, R: where the points of her long arms are; R=None: as L, mirrored.
        cell: None, or (place, turn) once it is out of her hands."""
        P, Q = RAFT + V3(*at), rot(lean)
        each = each or {}
        m = {"P": P, "lean": V3(*lean), "waist": V3(*waist), "chest": V3(*chest), "head": V3(*head), "jaw": V3(jaw), "belly": V3(*belly), "mant": V3(*mant), "feel": V3(*feel), "small": V3(small), "turn": V3(turn)}
        L = L if L is not None else tuple(TIP + V3(*at))
        m["L"] = V3(*L)
        m["R"] = V3(*R) if R is not None else m_(L, -1)
        m["pole"] = V3(*pole)
        m["poleR"] = V3(*(poleR or pole))                            # as if it were the left one
        m["cw"] = V3(0.0 if cell is None else 1.0)
        m["cp"], m["cR"] = (None, None) if cell is None else (V3(*cell[0]), rot(cell[1]))
        for c in BEARERS:
            m[c] = self.bearer(c, (P, Q), **dict(all_, **each.get(c, {})))
        return m

    def state(self, m):
        """Every bone's place and turn at a moment."""
        S = {"body": (V3(0, 0, 0), rot([0, m["turn"][0], 0]))}
        at = self.at

        def on(n, e, by=None):
            P, R = S[self.par[n]]
            S[n] = (P + R @ (at[n] - at[self.par[n]]), R @ rot(e))
        F = np.eye(3)
        S0 = S["body"]
        S["body"] = (V3(0, 0, 0), F)
        S["raft"] = (m["P"], rot(m["lean"]))
        on("waist", m["waist"])
        on("chest", m["chest"])
        on("head", m["head"])
        for n, g in (("l", 1), ("r", -1)):
            on("jaw_" + n, [m["jaw"][0] * .5, g * m["jaw"][0], 0])
            on("feeler_" + n, m["feel"] * V3(1, g, g))
            on("sway_mant_" + n, m["mant"] * V3(1, g, g))
            on("small_" + n, [m["small"][0] * 30, g * m["small"][0] * 38, 0])
            H = S["chest"][0] + S["chest"][1] @ (at["uparm_" + n] - at["chest"])
            T = m["L" if g > 0 else "R"]
            a, b = np.linalg.norm(ELBOW - SHOULDER), np.linalg.norm(TIP - ELBOW)
            K, E, p = bent(H, T, a, b, S["chest"][1] @ m_(m["pole" if g > 0 else "poleR"], g))
            K0, E0, p0 = bent(m_(SHOULDER, g), m_(TIP, g), a, b, m_((1, -.35, -.6), g))
            S["uparm_" + n] = (H, frame_of(K - H, p) @ frame_of(K0 - m_(SHOULDER, g), p0).T)
            S["loarm_" + n] = (K, frame_of(E - K, p) @ frame_of(E0 - K0, p0).T)
        for i, w in enumerate((.5, 1, 1, 1)):
            on("belly%d" % i, m["belly"] * w)
        P, R = S["chest"]
        S["cell"] = (P + R @ (at["cell"] - at["chest"]), R)
        w = m["cw"][0]
        if w > 0:
            S["cell"] = (S["cell"][0] + (m["cp"] - S["cell"][0]) * w, falls.between(R, m["cR"], w) if w < 1 else m["cR"])
        for c in BEARERS:
            q, s = m[c], self.s[c]
            P, R = q["p"], rot(q["e"])
            S[c + "_trunk"] = (P, R)
            on(c + "_head", q["h"])
            on(c + "_gaster", q["g"])
            w, z = q["w"][0], q["t"][0]
            for g, t in ((1, "l"), (-1, "r")):
                on(c + "_wing" + t, [24 * w * (1 - z) + 36 * z * (1 - min(1, max(0, w))), g * (-6 - (60 + 22 * z) * w), g * 14 * w * (1 - z)])
                A = P + R @ (m_(ARM, g) * s)
                # its arm: hooked into the floor of the litter above it, or folded under its chin
                Pr, Rr = S["raft"]
                e = Pr + Rr @ V3(PLACE[c][0] * SIDE[c] + g * 1.6, -HALF * .4, PLACE[c][1] + 2.4)
                near = P + R @ (m_((2.4, -4.6, 5.2), g) * s)
                x = R @ V3(g, .2, 0)
                u = max(q["free"][0], 1 - min(1.0, q["t"][0] * 1.5))
                F0, F1, F2 = frame_of(e - A, x), frame_of(R @ V3(g * .35, .35, 1), x), frame_of(near - A, x)
                d = (falls.between(F0, F1, u * 2) if u < .5 else falls.between(F1, F2, u * 2 - 1))[:, 0]      # it swings over before its face, never through its own shoulder; and none of them goes into the floor
                d[1] = max(d[1], (1.0 - A[1]) / (9.8 * s))
                e = A + d
                S[c + "_arm" + t] = (A, frame_of(e - A, R @ V3(g, .2, 0)) @ frame_of(V3(g * .12, -1, .9), V3(g, .2, 0)).T)
            for i, n in enumerate(FEET):
                g = 1 if n[1] == "l" else -1
                H0, K0, E0 = self.drawn(c, n)
                H = P + R @ (H0 - self.o[c])
                pole = V3(0, 1.0, 0) + R @ V3(g * .75, 0, .25 if n[0] == "m" else -.35)
                K, E, p = bent(H, q["f"][i], FEMUR * s, SHIN * s, pole)
                p0 = np.cross(E0 - H0, K0 - H0)
                S[c + "_" + n + "0"] = (H, frame_of(K - H, p) @ frame_of(K0 - H0, p0).T)
                S[c + "_" + n + "1"] = (K, frame_of(E - K, p) @ frame_of(E0 - K0, p0).T)
        by = S0[1]
        return {n: (by @ P, by @ R) for n, (P, R) in S.items()}

    LAG = dict(a=0, b=.12, c=.30, d=.22, e=.42, f=.50)

    def between(self, A, B, u, stagger=.35, hop=3.0):
        """From one moment to the next: the bearers go one after another, and lift the feet they move."""
        if u <= 0 or u >= 1:
            return A if u <= 0 else B
        out = {}
        w = pm.smooth(u)
        for n in A:
            if n in BEARERS:
                a, b, q = A[n], B[n], {}
                l = self.LAG[n] * stagger                              # noqa: E741
                v = pm.smooth(max(0.0, min(1.0, (u - l) / max(.05, 1 - .5 * stagger))))
                v = lerp(v, w, .6) if a["free"][0] + b["free"][0] == 0 else v      # what carries goes with what it carries
                for x in a:
                    q[x] = a[x] + (b[x] - a[x]) * v
                for i in range(4):
                    far = np.linalg.norm(b["f"][i] - a["f"][i])
                    z = pm.smooth(max(0.0, min(1.0, (u - (.42 if i in (1, 2) else 0)) / .58)))
                    q["f"][i] = a["f"][i] + (b["f"][i] - a["f"][i]) * z + V3(0, min(hop, far * .5) * math.sin(math.pi * z), 0)
                out[n] = q
            elif n in ("cp", "cR"):
                a, b = A[n], B[n]
                out[n] = b if a is None else a if b is None else a + (b - a) * w if n == "cp" else falls.between(a, b, w)
            else:
                out[n] = A[n] + (B[n] - A[n]) * w
        return out

    # ---- keys
    def pose(self, S, near=None):
        """The angles of a state, each bone found from where its parent has come to with the rounded ones."""
        out, got = {}, {}
        for i, n in enumerate(self.order):
            P, R = S[n]
            Pp, Rp = got[self.par[n]] if self.par[n] else (V3(0, 0, 0), np.eye(3))
            fine = 0 if n[1] == "_" and n[2:] not in ("trunk",) else 1
            e = [r(x, fine) for x in falls.eul(Rp.T @ R, (near or {}).get(n, [0, 0, 0])[:3])]
            free = n in ("raft", "cell") or n.endswith("_trunk")
            out[n] = e + ([r(x, 1 if n[1] == "_" else 2) for x in Rp.T @ (P - Pp) - self.rest[i]] if free else [0, 0, 0])
            got[n] = (Pp + Rp @ (self.rest[i] + np.array(out[n][3:], float)), Rp @ rot(e))
        return out

    def drawn_at(self, A):
        """A: angles and offsets (bones x 6). Where they bring every bone, and a point a little way off each."""
        e = np.radians(A[:, :3])
        cx, sx, cy, sy, cz, sz = np.cos(e[:, 0]), np.sin(e[:, 0]), np.cos(e[:, 1]), np.sin(e[:, 1]), np.cos(e[:, 2]), np.sin(e[:, 2])
        L = np.empty((len(A), 3, 3))
        L[:, 0, 0], L[:, 0, 1], L[:, 0, 2] = cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx
        L[:, 1, 0], L[:, 1, 1], L[:, 1, 2] = cx * sz, cx * cz, -sx
        L[:, 2, 0], L[:, 2, 1], L[:, 2, 2] = -sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx
        o = self.rest + A[:, 3:]
        R, P = L.copy(), o.copy()
        for w in self.depth:
            u = self.up[w]
            P[w] = P[u] + np.einsum("nij,nj->ni", R[u], o[w])
            R[w] = R[u] @ L[w]
        return np.concatenate([P, P + R @ V3(0, -5, 0), P + R @ V3(0, 0, 5)])

    def bake(self, name, rows, secs, once=True, near=.6):
        """rows: (t, moment). Every key that its neighbours say as well is left out."""
        poses, was = [], self.ended.get({"strike": "rear", "strike2": "rear2"}.get(name, ""))      # a stroke goes on from the very angles of its wind-up
        for _, m in rows:
            was = self.pose(self.state(m), was)
            poses.append(was)
        self.ended[name] = was
        T = [t for t, _ in rows]
        A = [np.array([p[n] for n in self.order], float) for p in poses]
        true, keep, a = [self.drawn_at(x) for x in A], [0], 0
        while a < len(rows) - 1:
            b = a + 1
            while b + 1 < len(rows):
                if any(np.linalg.norm(self.drawn_at(A[a] + (A[b + 1] - A[a]) * (T[i] - T[a]) / (T[b + 1] - T[a])) - true[i], axis=1).max() > near for i in range(a + 1, b + 1)):
                    break
                b += 1
            keep.append(b)
            a = b
        # what a bone does most of the time stands once, under "pose"; a key names what does something else
        whole = lambda x: int(x) if float(x).is_integer() else x      # noqa: E731
        like = (self.k.clips.get({"strike": "rear", "strike2": "rear2"}.get(name, ""), None) or {}).get("pose")
        base, keys = {}, [{"t": r(T[i], 4), "pose": {}} for i in keep]
        for j, n in enumerate(self.order):
            v = [tuple(A[i][j]) for i in keep]
            often = max(sorted(set(v)), key=v.count)
            if like:                                                       # monster_kit writes a wind-up's last key over its stroke's first:
                e = like.get(n, [0] * 6)                                   # so both are told from the same pose
                often = tuple(float(q) for q in list(e) + [0] * (6 - len(e)))
            short = lambda e: [whole(r(x, 2)) for x in (e if any(abs(x) > 1e-6 for x in e[3:]) else e[:3])]      # noqa: E731
            if any(often):
                base[n] = short(often)
            for q, x in zip(keys, v):
                e = [r(p - o, 2) for p, o in zip(x, often)]
                if any(e) or n == "body":
                    q["pose"][n] = short(e)
        d = {"even": True, "cycle_s": secs, "pose": base, "keys": keys}
        self.k.clips[name] = dict(d, once=True) if once else d

    def once(self, name, moments, secs, step=.05, near=.6, stagger=.35, over=None):
        rows = []
        for a, b in zip(moments, moments[1:]):
            n = 1 if a[1] is b[1] else max(2, int(math.ceil((b[0] - a[0]) * secs / step)))
            for q in range(n):
                u = q / n
                v = {"in": u ** 2.2, "out": 1 - (1 - u) ** 2}.get(b[2], u) if len(b) > 2 else u
                rows.append((lerp(a[0], b[0], u), self.between(a[1], b[1], v, stagger)))
        rows.append((moments[-1][0], moments[-1][1]))
        if over:
            rows = [(t, over(t, m)) for t, m in rows]
        self.bake(name, rows, secs, True, near)


# ------------------------------------------------------------------ what they are made of

def _litter(k):
    """A floor of the living: they lie head to tail, back up and belly up, and each has its legs hooked into the next. Between them old comb."""
    rnd = random.Random(11)
    y = RAFT[1]
    k.block("comb", "wax", "raft", [0, y - .25, RAFT[2] - .8], (5.6, .75, 9.6), c=1.6)
    for i, (x, z, w) in enumerate(((5.2, 7.6, 1.5), (-4.6, 8.8, 1.7), (-6.4, -5.5, 1.2), (6.2, -8.2, 1.4), (1.2, 9.6, 1.2))):      # where it has run down and set
        h = rnd.uniform(1.6, 3.2)
        k.slices("drip%d" % i, "wax", "raft", [(y + .2, x, z, w, w * .8), (y - h * .5, x, z, w * .62, w * .5), (y - h, x, z, .22, .22)], c=.3, lopsided=True)
    for i, (x, z, yaw, up, l) in enumerate(((-3.6, 6.8, 168, 0, 1.0), (3.8, 5.0, -14, .2, 1.05), (-6.3, -1.0, 8, .1, 1.0), (6.4, -2.6, 172, 0, 1.06), (-4.6, -9.0, -170, .2, 1.0), (4.8, -10.6, 12, 0, 1.0), (.2, 9.4, 94, -.5, .95))):
        R = rot([0, yaw, 0])
        at = lambda v: [r(q) for q in V3(x, y + .5 + up, z) + R @ (V3(*v) * l)]      # noqa: E731,B023
        for n, a, b in (("t", ((-2.6, .9), (-.6, 1.65), (1.4, 1.5), (2.6, .7)), 0), ("g", ((-7.6, .3), (-6.4, 1.5), (-4.4, 1.85), (-2.9, .5)), 0), ("h", ((2.8, .7), (3.9, 1.45), (5.3, 1.2), (6.0, .5)), 0)):
            k.tube("sleeper%d%s" % (i, n), "shell", "raft", [at((0, b, q)) + [r(w * l), r(w * .82 * l)] for q, w in a], lopsided=True)
        for j, (g, z0, out, dz) in enumerate(((1, 1.4, 5.2, 2.6), (-1, 1.2, 4.8, -.6), (1, -.6, 4.6, -3.2), (-1, -1.0, 5.4, -2.8))):
            k.tube("hook%d_%d" % (i, j), "claw" if j % 2 else "shell", "raft", [at((g * 1.0, .2, z0)) + [.42, .42], at((g * out * .55, 1.5, z0 + dz * .5)) + [.38, .38], at((g * out, -.3 - (j % 2) * .9, z0 + dz)) + [.20, .20]], lopsided=True)


def _bearer(k, H, c):
    """One that carries: gaunt, blind, the colour of old smoke, worn smooth on the back where the litter lies."""
    s, o = H.s[c], H.o[c]
    rnd = random.Random(ord(c))
    coat = "smoked" if c in "cd" else "bleached"                      # every row another tone than the one it stands before
    at = lambda v: [r(q) for q in o + V3(*v) * s]                      # noqa: E731
    T = lambda n, mat, b, pts, **kw: k.tube(c + "_" + n, mat, c + "_" + b, [at(q[:3]) + [r(q[3] * s), r((q[4] if len(q) > 4 else q[3]) * s)] for q in pts], lopsided=True, **kw)      # noqa: E731
    T("breast", coat, "trunk", [(0, .1, -2.9, .7, .7), (0, .3, -1.8, 1.45, 1.6), (0, .5, .2, 1.75, 1.95), (0, .3, 2.2, 1.35, 1.6), (0, .15, 3.3, .7, .8)])
    T("yoke", coat + "_worn", "trunk", [(0, 1.7, -1.7, .9, .5), (0, 2.1, .2, 1.25, .55), (0, 1.7, 2.0, .8, .5)])
    T("stalk", "claw", "gaster", [(0, .1, -2.7, .42, .42), (0, .7, -3.5, .55, .8), (0, .2, -4.3, .45, .45)])
    T("gast", coat, "gaster", [(0, .1, -4.0, .5, .5), (0, .3, -5.1, 1.9, 1.75), (0, .1, -6.9, 2.35, 2.2), (0, -.2, -8.8, 1.9, 1.8), (0, -.5, -10.4, 1.0, 1.0), (0, -.8, -11.3, .2, .2)])
    for i, (z, w) in enumerate(((-6.0, 2.42), (-7.7, 2.38), (-9.3, 1.88))):
        T("band%d" % i, coat + "_worn", "gaster", [(0, .15, z + .28, w * .97, w * .93), (0, .1, z - .28, w, w * .96)])
    T("skull", coat, "head", [(0, .1, 3.0, .7, .7), (0, .35, 4.0, 1.9, 1.6), (0, .1, 5.6, 2.05, 1.6), (0, -.4, 7.0, 1.35, 1.15), (0, -.8, 7.7, .8, .6)])
    for g, t in ((1, "l"), (-1, "r")):
        T("scar" + t, "blind", "head", [(g * 1.62, .55, 4.7, .34, .62), (g * 1.55, .45, 6.0, .34, .55)])      # where its eyes were
        T("mand" + t, "claw", "head", [(g * 1.0, -.7, 7.0, .55, .5), (g * 1.7, -1.0, 8.6, .45, .4), (g * 1.1, -1.2, 10.0, .28, .26), (g * .25, -1.2, 10.4, .08, .08)])
        l = rnd.uniform(.85, 1.1)                                      # noqa: E741
        T("feel" + t, "claw", "head", [(g * .8, 1.0, 7.0, .22, .22), (g * 2.4, 3.2 * l, 7.6, .18, .18), (g * 3.2, 1.6 * l, 11.0 * l, .08, .08)])
        T("wing" + t, "smoke", "wing" + t, [(g * .95, 1.95, -.4, .32, .10), (g * 1.5, 2.2, -3.6, .95, .08), (g * 2.0, 2.1, -8.4, 1.6, .07), (g * 1.9, 1.8, -13.4 * l, 1.15, .06), (g * 1.5, 1.6, -15.4 * l, .12, .05)], up=[0, 1, 0], two_sided=True)
        T("vane" + t, "claw", "wing" + t, [(g * 1.0, 2.05, -.4, .20, .20), (g * 2.2, 2.3, -5.0, .16, .16), (g * 3.0, 2.15, -10.0, .06, .06)])
        a = m_(ARM, g)
        d = unit(V3(g * .12, -1, .9))
        T("arm" + t, coat, "arm" + t, [tuple(a) + (.62, .62), tuple(a + d * 4.2 + V3(g * .7, 0, .3)) + (.46, .5), tuple(a + d * 8.0) + (.32, .34), tuple(a + d * 9.6 + V3(-g * .5, .3, .4)) + (.08, .08)])
    for n in FEET:
        hip, knee, foot = H.drawn(c, n)
        P = lambda v, w, h=None: [r(q) for q in v] + [r(w * s), r((h or w) * s)]      # noqa: E731
        k.tube(c + "_" + n + "up", coat, c + "_" + n + "0", [P(hip, .62), P(lerp(hip, knee, .45), .74, .86), P(knee, .50)], lopsided=True)
        d = unit(foot - knee)
        k.tube(c + "_" + n + "lo", coat, c + "_" + n + "1", [P(knee - d * .3, .56), P(lerp(knee, foot, .30), .52, .58), P(lerp(knee, foot, .74), .30), P(foot, .20), P(foot + V3(d[0], 0, d[2]) * 1.3 + V3(0, -.12, 0), .10)], lopsided=True)
        q = lerp(knee, foot, .42)
        k.tube(c + "_" + n + "thorn", "claw", c + "_" + n + "1", [P(q, .2), P(q + V3(d[0] * 1.2, .5, d[2] * 1.2) + V3(0, -1.2, 0), .04)], lopsided=True)


def _belly(k):
    """What the hive is for: pale, tight and heavy, with the old hard plates lying on it like islands, far apart."""
    rings = [[(0, 19.6, 2.6, 1.7, 1.7), (0, 20.4, .6, 3.4, 3.3), (0, 21.8, -2.6, 5.6, 5.3), (0, 22.6, -6.0, 7.0, 6.5), (0, 22.7, -8.6, 6.7, 6.3)],
             [(0, 22.7, -7.0, 6.6, 6.2), (0, 22.9, -10.0, 7.7, 7.0), (0, 22.7, -13.4, 7.9, 7.2), (0, 22.2, -16.4, 7.2, 6.7)],
             [(0, 22.3, -14.8, 7.0, 6.6), (0, 21.6, -18.0, 7.5, 6.9), (0, 20.2, -21.4, 6.9, 6.4), (0, 19.0, -23.8, 5.7, 5.4)],
             [(0, 19.4, -22.2, 5.8, 5.5), (0, 17.6, -25.4, 5.4, 5.1), (0, 15.4, -28.4, 3.8, 3.7), (0, 13.6, -30.6, 1.9, 1.9), (0, 12.4, -32.0, .5, .5)]]
    for i, q in enumerate(rings):
        fine = []                                                      # the skin between two of its rings has folds
        for a, b in zip(q, q[1:]):
            for t in (0, .5):
                fine.append([lerp(x, y, t) for x, y in zip(a, b)])
        fine.append(list(q[-1]))
        out = []
        for n, (x, y, z, w, h) in enumerate(fine):
            f = .955 if n % 2 and w > 4 else 1.0
            out.append((z, x, y, w * f, h * f, {"c": r(w * .46)}))
        k.along("belly%d" % i, "pale", "belly%d" % i, out, c=2.0)
    for i, (b, z, y, w, h, l) in enumerate(((0, -1.6, 26.0, 3.0, .5, 1.5), (0, -6.2, 28.6, 3.7, .55, 1.3), (1, -11.4, 29.5, 4.0, .55, 1.25), (2, -17.2, 28.3, 3.7, .55, 1.3), (2, -21.6, 26.3, 3.2, .5, 1.2), (3, -26.6, 21.7, 2.5, .5, 1.3))):
        k.along("plate%d" % i, "plate", "belly%d" % b, [(z - l, 0, y - .55, w * .72, h), (z - l * .3, 0, y - .1, w, h), (z + l * .6, 0, y - .1, w * .94, h), (z + l, 0, y - .5, w * .66, h)], c=.4)
        for j, g in enumerate((1,)):
            x = w + 2.6 + (.5 if i in (2, 3) else 0)
            k.block("islet%d_l" % i, "plate", "belly%d" % b, [min(x, 6.9), y - 4.4 - .25 * i, z], (.42, .95, .8), c=.3, rot=[0, 0, 24])
    # two of the small ones that wash her, who never leave
    for i, (b, x, y, z, yaw, rz) in enumerate(((1, 6.7, 26.6, -10.6, 160, -52), (2, -6.9, 24.6, -18.4, 20, 62), (3, 3.2, 22.0, -25.6, -150, -32))):
        R = rot([0, yaw, 0]) if False else rot([0, 0, rz]) @ rot([0, yaw, 0])
        at = lambda v: [r(q) for q in V3(x, y, z) + R @ V3(*v)]        # noqa: E731,B023
        k.tube("nurse%d" % i, "shell", "belly%d" % b, [at((0, .7, -3.4)) + [.15, .15], at((0, .9, -2.3)) + [.85, .75], at((0, .7, -1.0)) + [.3, .3], at((0, .8, .1)) + [.7, .65], at((0, .7, 1.0)) + [.35, .35], at((0, .7, 1.9)) + [.75, .6], at((0, .4, 2.7)) + [.3, .3]], lopsided=True)
        for j, (g, z0) in enumerate(((1, .8), (-1, .7), (1, -.5), (-1, -.6))):
            k.tube("nurseleg%d_%d" % (i, j), "claw", "belly%d" % b, [at((g * .4, .7, z0)) + [.17, .17], at((g * 1.5, 1.4, z0 * 1.6)) + [.14, .14], at((g * 2.3, -.2, z0 * 2.4)) + [.08, .08]], lopsided=True)


def _herself(k):
    """The part of her that is still what she was: a narrow upright body, long still face, and the rags of four wings for a mantle."""
    k.tube("stem", "plate", "waist", [[0, 18.6, 2.4, 2.0, 1.8], [0, 20.4, 3.2, 1.5, 1.35], [0, 22.6, 3.8, 1.15, 1.1], [0, 24.6, 4.0, 1.5, 1.4], [0, 26.2, 4.2, 1.9, 1.7]], up=[0, 0, 1])
    for i, (y, w) in enumerate(((20.2, 2.0), (22.2, 1.6), (24.0, 1.75))):
        k.slices("stemring%d" % i, "horn", "waist", [(y + .42, 0, 3.2 + i * .35, w, w * .92), (y - .42, 0, 3.05 + i * .35, w * 1.04, w * .96)], c=w * .5)
    k.slices("breast", "plate", "chest", [(32.6, 0, 4.2, 1.5, 1.4), (31.6, 0, 4.1, 3.0, 2.2), (29.8, 0, 4.0, 3.5, 2.75), (27.4, 0, 4.2, 2.7, 2.5), (25.4, 0, 4.2, 1.6, 1.6)], c=1.1, top=.8)
    k.slices("breastplate", "mask", "chest", [(31.5, 0, 5.6, 1.6, .95), (29.8, 0, 6.0, 2.2, 1.1), (27.6, 0, 6.0, 1.5, 1.0), (25.8, 0, 5.4, .7, .7)], c=.5)
    k.block("scapular_l", "plate", "chest", [3.0, 31.5, 3.6], (1.5, .75, 1.9), c=.5, rot=[0, 0, -24], taper=.8)
    k.tube("throat", "mask", "chest", [[0, 31.8, 4.2, 1.15, 1.1], [0, 33.0, 4.5, .85, .85], [0, 34.2, 4.9, .95, .95]], up=[0, 0, 1])
    # the head: long, narrow, shut; the great eyes at the sides give back very little
    k.slices("skull", "mask", "head", [(39.4, 0, 4.6, 1.0, 1.1), (38.7, 0, 5.0, 1.85, 1.9), (37.3, 0, 5.4, 2.15, 2.25), (35.6, 0, 5.7, 1.75, 2.1), (34.0, 0, 6.1, 1.15, 1.55), (32.7, 0, 6.5, .72, .95)], c=.62, top=.72)
    k.tube("ridge", "horn", "head", [[0, 38.6, 6.5, .30, .3], [0, 37.2, 7.45, .22, .3], [0, 35.4, 7.85, .20, .26], [0, 33.9, 7.7, .12, .2]], up=[0, 0, 1])
    k.along("eye_l", "eye", "head", [(4.4, 1.78, 36.9, .30, 1.15), (6.0, 1.86, 36.7, .42, 1.45), (7.2, 1.36, 36.3, .30, 1.10)], c=.26)
    k.along("glint_l", "glint", "head", [(6.80, 1.76, 36.75, .12, .15), (7.14, 1.62, 36.75, .08, .12)], c=.05)
    k.along("lid_l", "plate", "head", [(4.2, 1.75, 38.1, .45, .26), (6.2, 1.95, 38.05, .5, .28), (7.5, 1.35, 37.55, .4, .24)], c=.1)
    k.tube("mandible_l", "horn", "jaw_l", [[1.0, 34.3, 7.2, .46, .5], [1.35, 33.2, 8.0, .38, .42], [.85, 31.9, 8.3, .26, .3], [.18, 31.2, 8.3, .06, .08]], up=[0, 0, 1])
    k.tube("feeler_l", "horn", "feeler_l", [[.9, 38.0, 6.6, .32, .32], [2.2, 41.2, 6.9, .28, .28], [3.8, 42.4, 3.4, .24, .24], [5.4, 40.0, -1.6, .18, .18], [6.2, 35.8, -5.2, .07, .07]])
    # a comb has grown on her brow: they built it there, cell by cell, and nobody has ever broken it but age
    cells = ((0, 39.55, 5.5), (1.42, 39.1, 5.2), (2.72, 38.2, 4.5), (.71, 40.75, 5.0), (2.10, 40.25, 4.6), (0, 41.95, 4.6), (1.42, 41.45, 4.35))
    for i, (x, y, z) in enumerate(cells):
        for g, t in ((1, "l"), (-1, "r")) if x else ((0, ""),):
            if i == 6 and g < 0:
                continue                                               # one has broken off
            X = x * (g or 1)
            d, w = (1.25, .84)
            k.along("diadem%d%s" % (i, t), "wax", "head", [(z - d, X * .92, y - .15, w * .8, w * .8), (z + .25, X, y, w, w), (z + .55, X, y, w * .9, w * .9)], c=.40, lopsided=bool(x))
            k.along("hollow%d%s" % (i, t), "old", "head", [(z + .2, X, y, w * .62, w * .62), (z + .60, X, y, w * .62, w * .62)], c=.26, lopsided=bool(x))
    # the long arms: a mower's blade each, and she rests on their points like an old woman on two sticks
    E, S_, T = ELBOW, SHOULDER, TIP
    k.tube("upper_l", "plate", "uparm_l", [list(S_) + [.95, .95], list(lerp(S_, E, .4)) + [1.02, 1.2], list(lerp(S_, E, .85)) + [.7, .8], list(E) + [.62, .66]])
    d = unit(T - E)
    n = unit(np.cross(d, V3(0, 1, 0)))
    b = np.cross(n, d)
    L = np.linalg.norm(T - E)
    q = lambda t, up=0.0: list(E + d * L * t + b * up)                 # noqa: E731
    k.tube("fore_l", "plate", "loarm_l", [q(-.03) + [.66, .70], q(.16, .35) + [.72, 1.02], q(.44, .55) + [.56, .92], q(.72, .35) + [.40, .66], q(.90, .1) + [.24, .36], q(1.0) + [.05, .06]], up=[r(v) for v in b])
    k.tube("edge_l", "horn", "loarm_l", [q(.10, -.75) + [.16, .4], q(.40, -.65) + [.16, .55], q(.72, -.38) + [.14, .42], q(.97, -.05) + [.05, .08]], up=[r(v) for v in b])
    for i in range(6):
        t = .16 + .115 * i
        k.tube("tooth%d_l" % i, "horn", "loarm_l", [q(t, -.8) + [.2, .26], q(t + .035, -1.9 + .16 * i) + [.05, .06]])
    k.tube("spur_l", "horn", "uparm_l", [list(E + V3(.2, .2, -.2)) + [.4, .4], list(E + V3(1.5, .9, -2.4)) + [.06, .06]])
    # the small arms, folded round what she keeps
    k.tube("smallarm_l", "mask", "small_l", [list(SMALL) + [.42, .42], [3.9, 25.6, 7.6, .36, .36], [3.0, 24.3, 9.4, .30, .32], [1.7, 24.4, 10.6, .22, .24]])
    for i, (y, z) in enumerate(((25.3, 11.0), (24.4, 11.2), (23.6, 10.7))):
        k.tube("smallfinger%d_l" % i, "horn", "small_l", [[1.75, 24.4, 10.5, .2, .2], [1.3, y, z, .15, .15], [.45, y - .1, z + .45, .06, .06]])
    # the mantle
    for i, (x0, y0, x1, y1, z1, x2, y2, z2, w) in enumerate(((2.3, 32.0, 6.4, 27.2, -3.4, 8.6, 17.4, -8.0, 2.7), (1.3, 31.6, 3.6, 29.8, -5.2, 5.2, 24.4, -12.6, 2.3))):
        k.tube("mantle%d_l" % i, "rag", "sway_mant_l", [[x0, y0, 2.2, .8, .16], [(x0 + x1) * .5, (y0 + y1) * .5 + 1.1, -.6, w * .72, .13], [x1, y1, z1, w, .11], [(x1 + x2) * .5 + .3, (y1 + y2) * .5, (z1 + z2) * .5, w * 1.05, .09], [x2, y2, z2, w * .72, .07]], up=[.55, .75, .2], two_sided=True)
        for j, f in enumerate((-.55, .1, .7)):
            k.tube("rib%d_%d_l" % (i, j), "horn", "sway_mant_l", [[x0, y0 + .2, 2.2, .2, .2], [x1 + f * w * .5, y1 + .3 - f * w * .45, z1, .15, .15], [x2 + f * w * .5, y2 + .2 - f * w * .4, z2 + (j - 1) * 1.4, .05, .05]])
    k.cut(["mantle*"], spots={"scale": 1.5, "min": .60, "seed": 8, "stretch": [.7, 1.6, 1]}, y=[0, 28.5])


def _cell(k):
    """A queen's cell, sealed. It is older than she is; behind the wax stands something round and bright that no bee ever made."""
    x, y, z = CELL
    k.slices("cell", "wax", "cell", [(y + 2.5, 0, z, .75, .75), (y + 2.0, 0, z, 1.45, 1.4), (y + .4, 0, z, 1.8, 1.7), (y - 1.2, 0, z, 1.55, 1.5), (y - 2.4, 0, z, .8, .8), (y - 3.0, 0, z, .3, .3)], c=.62)
    k.slices("cellcap", "old", "cell", [(y + 2.85, 0, z, .5, .5), (y + 2.45, 0, z, .95, .95)], c=.3)
    for i, a in enumerate((20, 95, 170, 245, 320)):
        s_, c_ = math.sin(math.radians(a)), math.cos(math.radians(a))
        k.tube("cellrib%d" % i, "wax", "cell", [[s_ * 1.3, y + 1.9, z + c_ * 1.25, .24, .2], [s_ * 1.78, y + .3, z + c_ * 1.7, .28, .22], [s_ * 1.3, y - 1.6, z + c_ * 1.25, .2, .16]], lopsided=True)
    k.block("cellwindow", "honey", "cell", [0, y + .25, z + 1.42], (.92, 1.05, .34), c=.36)
    k.tube("cellring", "silver", "cell", [[math.sin(t) * .56, y + .25 + math.cos(t) * .56, z + 1.80, .15, .13] for t in [math.tau * i / 10 for i in range(11)]], up=[0, 0, 1])
    k.block("cellstone", "silver", "cell", [0, y + .92, z + 1.86], (.26, .2, .16), c=.08)


def _colours(k):
    k.tint("pale_deep", .6, ["belly*"], n=[0, -1, 0], nmin=-.1)
    k.tint("bruise", .42, ["belly*"], spots={"scale": 3.2, "min": .56, "seed": 3})
    k.tint("vein", .75, ["belly*"], spots={"scale": 2.6, "max": .13, "min": -1, "kind": "cells", "seed": 4})
    k.tint("pale_lite", .5, ["belly*"], n=[0, 1, .1], nmin=.35, spots={"scale": 1.8, "min": .46, "seed": 5})
    k.tint("pale_deep", .55, ["belly*"], spots={"scale": .7, "min": .70, "seed": 6, "stretch": [3, 1, .3]})
    k.tint("wax_deep", .45, ["belly*"], y=[0, 18.5], spots={"scale": 1.2, "min": .52, "seed": 7})
    k.tint("plate_deep", .7, ["plate*", "islet*", "breast", "stem", "upper_*", "fore_*", "scapular_*"], spots={"scale": 1.1, "min": .54, "seed": 9})
    k.tint("plate_lite", .6, ["plate*", "islet*", "breast", "upper_*", "fore_*", "scapular_*"], spots={"scale": .7, "min": .64, "seed": 10})
    k.tint("mask_deep", .6, ["skull", "breastplate", "throat", "smallarm_*"], spots={"scale": .9, "min": .54, "seed": 12, "stretch": [1, .5, 1]})
    k.tint("pale_lite", .4, ["skull"], n=[0, .2, 1], nmin=.3, spots={"scale": .6, "min": .55, "seed": 13})
    k.tint("bruise", .5, ["skull"], y=[0, 34.6], soft=1.5)
    k.tint("horn_lite", .5, ["stemring*", "edge_*", "tooth*", "feeler_*", "mandible_*", "rib*"], spots={"scale": .6, "min": .58, "seed": 14})
    k.tint("rag_deep", .7, ["mantle*"], spots={"scale": 1.0, "max": .20, "min": -1, "kind": "cells", "seed": 15})
    k.tint("rag_deep", .6, ["mantle*"], y=[0, 24], soft=5)
    k.tint("rag_pale", .5, ["mantle*"], spots={"scale": .9, "min": .62, "seed": 16, "stretch": [.5, 2, 1]})
    sh = ["sleeper*", "hook*", "nurse*"]
    k.tint("shell_deep", .7, sh, spots={"scale": 1.0, "min": .50, "seed": 17})
    k.tint("shell_lite", .35, sh, spots={"scale": .7, "min": .68, "seed": 18})
    for tone in ("bleached", "smoked"):                                # kept few and faint: what tells one of them from the next is its tone and its light edges
        k.tint(tone + "_deep", .5, mats=[tone, tone + "_worn"], spots={"scale": 1.0, "min": .60, "seed": 19})
        k.tint(tone + "_deep", .6, mats=[tone], n=[0, -1, 0], nmin=.3)
        k.tint(tone + "_worn", .55, mats=[tone], n=[0, 1, 0], nmin=.45)
        k.tint(tone + "_worn", .5, [c + "_" + n + "lo" for c in BEARERS for n in FEET], mats=[tone])
    k.tint("smoke_deep", .7, [c + "_wing*" for c in BEARERS], spots={"scale": 1.1, "max": .22, "min": -1, "kind": "cells", "seed": 21})
    k.tint("wax_deep", .6, ["comb", "drip*", "diadem*", "cell", "cellrib*"], spots={"scale": .8, "min": .52, "seed": 22})
    k.tint("wax_pale", .55, ["comb", "drip*", "diadem*", "cell", "cellrib*"], spots={"scale": .6, "min": .62, "seed": 23})


# ------------------------------------------------------------------ what she does

def _clips(k, H):
    M = H.moment
    stand = M(chest=(2, 0, 0), head=(4, 0, 0))
    H.stand = stand
    k.clips.clear()
    _calm(k, H, M, stand)
    _strokes(k, H, M, stand)
    _hurts(k, H, M, stand)


def _calm(k, H, M, stand):
    def breath(t, m, much=1.0):
        w = math.sin(math.tau * t)
        v = math.sin(math.tau * t - 1.1)
        m = copy.deepcopy(m)
        m["belly"] = m["belly"] + V3(1.2 * w * much, .8 * v, 0)
        m["mant"] = m["mant"] + V3(1.5 * v, 1.2 * w, 0)
        m["feel"] = m["feel"] + V3(3 * v, 0, 3 * w)
        m["chest"] = m["chest"] + V3(.8 * w, 0, 0)
        m["head"] = m["head"] + V3(-.8 * w, 2.5 * v, 0)
        return m
    H.bake("stand", [(i / 8, breath(i / 8, stand)) for i in range(9)], 5.0, False, .25)
    for name, stride, secs, duty, lean, hop in (("walk", .84, 1.5, .64, 0, 2.2), ("run", 1.5, .8, .50, 7, 3.0)):
        S = stride * 16
        rows = []
        n = 24
        for i in range(n + 1):
            t = i / n
            bob = math.sin(math.tau * 2 * t)
            m = M(at=(0, (.35 if name == "walk" else -.8) * bob - (0 if name == "walk" else 1.0), 0), lean=(lean * .4, 0, .8 * math.sin(math.tau * t)), waist=(lean, 0, 0), chest=(3, 0, 0), head=(3 - lean, 0, 0), mant=(lean * 1.5, 4, 0), belly=(1.0 * math.sin(math.tau * 2 * t + 1), 1.6 * math.sin(math.tau * t), 0),
                  L=tuple(TIP + V3(1.5, 6.5, -4.0)), wing=0 if name == "walk" else .35)      # she takes up her two sticks
            for c in BEARERS:
                q = m[c]
                ph = {"a": 0, "d": .16, "e": .33, "b": .5, "c": .66, "f": .83}[c]
                for j, f in enumerate(FEET):
                    s = (t + ph + (.5 if j in (1, 2) else 0)) % 1
                    if s < duty:
                        z, y = (.5 - s / duty) * S * duty, 0.0
                    else:
                        u = (s - duty) / (1 - duty)
                        z, y = lerp(-.5, .5, pm.smooth(u)) * S * duty, hop * math.sin(math.pi * u)
                    q["f"][j] = q["f"][j] + V3(0, y, z)
                q["h"] = q["h"] + V3(0, 6 * math.sin(math.tau * (t + ph)), 0)
            rows.append((t, m))
        H.bake(name, rows, secs, False, .45)
        k.clips[name]["stride"] = stride
    listen = M(chest=(-4, 0, 0), head=(-10, 24, 6), feel=(24, 0, 16), wing=.25, each={"a": dict(head=(-14, 20, 0)), "b": dict(head=(-10, -16, 0))})
    other = M(at=(0, 1.0, .5), chest=(2, -4, 0), head=(4, -16, -4), feel=(30, 0, 20), wing=.45, each={"a": dict(head=(-18, 0, 0)), "b": dict(head=(-18, 0, 0))})
    H.once("notice", [(0, stand), (.35, listen), (.5, listen), (.8, other), (1, stand)], 1.8, .1)


FLAT = dict(at=(0, -6.4, 0), lean=(0, 0, 0))
AWAY = {"a": dict(out=5.0, along=3.0, yaw=30), "c": dict(out=8.0, along=1.0, yaw=26), "e": dict(out=6.0, along=-2.0, yaw=-24)}
AWAY.update({b: AWAY[a] for a, b in (("a", "b"), ("c", "d"), ("e", "f"))})


def _strokes(k, H, M, stand):
    # PARRY: they stand up under her on their hind legs, all of them, with stretched arms, and the wings stand out and hum
    dip = M(at=(0, -3.0, 0), chest=(12, 0, 0), head=(-6, 0, 0), L=(9, 14, 14), wing=.5)
    up = M(at=(0, 13.6, -1.0), lean=(-5, 0, 0), waist=(-4, 0, 0), chest=(-6, 0, 0), head=(10, 0, 0), feel=(20, 0, 24), mant=(60, 26, 0), L=(12.0, 60.0, 5.0), pole=(1, -.1, -.3), belly=(4, 0, 0), wing=1.0)
    up1 = M(at=(0, 14.2, -2.0), lean=(-8, 0, 0), waist=(-5, 0, 0), chest=(-7, 0, 0), head=(14, 0, 0), feel=(24, 0, 28), mant=(66, 28, 0), L=(11.0, 60.6, 2.0), pole=(1, -.1, -.3), belly=(5, 0, 0), wing=1.08)

    def hum(t, m, on=lambda t: 1.0, rate=26):
        """The wings beat; one row of keys a beat."""
        m = {n: (dict(v) if isinstance(v, dict) else v) for n, v in m.items()}
        for i, c in enumerate(BEARERS):
            m[c]["w"] = m[c]["w"] * (1 + .13 * on(t) * math.cos(math.pi * (round(t * rate) + i)))
        return m
    H.once("rear", [(0, stand), (.20, dip), (.58, up), (.80, up), (1, up1)], 1.3, .028, over=hum)
    # and they let her come down on what is before her, points first
    fall = M(at=(0, 9.0, 4.0), lean=(14, 0, 0), waist=(14, 0, 0), chest=(16, 0, 0), head=(-20, 0, 0), mant=(26, 30, 10), feel=(-10, 0, 10), L=(8.0, 40.0, 33.0), pole=(1, .2, -.2), wing=.9)
    down = M(at=(0, -2.0, 7.0), lean=(20, 0, 0), waist=(18, 0, 0), chest=(20, 0, 0), head=(-38, 0, 0), mant=(30, 26, 8), feel=(-14, 0, 8), L=(4.6, 5.0, 40.0), pole=(1, .5, 0), belly=(-8, 0, 0), wing=.6, each={"a": dict(yaw=18, out=1.5), "b": dict(yaw=18, out=1.5)})
    sag = M(at=(0, -3.2, 6.0), lean=(12, 0, 0), waist=(16, 0, 0), chest=(16, 0, 0), head=(-26, 0, 0), mant=(14, 12, 4), L=(5.2, 3.0, 34.0), pole=(1, .5, 0), belly=(3, 0, 0), wing=.2)
    H.once("strike", [(0, up1), (.32, fall), (LAND, down, "in"), (.70, sag), (1, stand)], 1.0, .018, near=.35)
    # NO PARRY: they lie down flat and go out from under her to both sides, and her blades lie out as far as they reach
    low = M(**FLAT, waist=(16, 0, 0), chest=(18, 0, 0), head=(-26, 0, 0), feel=(-20, 0, 34), mant=(14, 22, -10), L=(31.0, 11.5, 8.0), pole=(.4, .9, -.3), belly=(6, 0, 0), wing=.55, each=AWAY)
    low1 = M(**FLAT, turn=-16, waist=(18, 0, 0), chest=(20, -10, 0), head=(-28, 18, 0), feel=(-20, 0, 38), mant=(14, 24, -10), L=(31.0, 11.5, 5.0), R=(-31.0, 11.5, 8.0), pole=(.4, .9, -.3), belly=(6, -4, 0), wing=.7, each=AWAY)
    H.once("rear2", [(0, stand), (.52, low), (.80, low), (1, low1)], 1.25, .06)
    back = M(**FLAT, turn=-46, waist=(18, 0, 0), chest=(20, -14, 0), head=(-28, 26, 0), feel=(-20, 0, 38), mant=(14, 24, -10), L=(31.0, 11.0, 4.0), R=(-31.0, 11.0, 10.0), pole=(.4, .9, -.3), belly=(4, -10, 0), wing=.8, each=AWAY)
    hit = M(**FLAT, turn=34, waist=(20, 0, 0), chest=(20, 8, 0), head=(-28, -10, 0), feel=(-20, 0, 38), mant=(20, 30, -10), L=(30.0, 10.0, 12.0), R=(-29.0, 11.0, 14.0), pole=(.4, .9, -.3), belly=(4, 12, 0), wing=.8, each=AWAY)
    past = M(**FLAT, turn=82, waist=(18, 0, 0), chest=(18, 10, 0), head=(-26, -30, 0), feel=(-16, 0, 34), mant=(14, 24, -6), L=(28.0, 11.0, 8.0), R=(-28.0, 11.0, 6.0), pole=(.4, .9, -.3), belly=(4, 8, 0), wing=.4, each=AWAY)

    def run_round(t, m):
        """While the litter wheels, they step."""
        sp = 1.0 if .1 < t < .95 else 0.0
        m = {n: (dict(v) if isinstance(v, dict) else v) for n, v in m.items()}
        for j, c in enumerate(BEARERS):
            f = m[c]["f"].copy()
            for i in range(4):
                f[i][1] += sp * max(0.0, math.sin(math.tau * (t * 5 + j / 6 + (.5 if i in (1, 2) else 0)))) * 1.5
            m[c]["f"] = f
        return m
    H.once("strike2", [(0, low1), (.20, back), (LAND, hit, "in"), (.68, past, "out"), (1, stand)], 1.15, .045, over=run_round)
    # the false one: lifted as high as ever, but not a wing moves. The hum has gone down; then she does
    # told by her arms: a hint at a third of the way (one blade comes out at her side, the other begins to fold), and then it is plain:
    # ONE blade stands up, the other lies across her breast, over the cell
    fold = lambda y, z: dict(R=(7.5, 21.5 + y, 11.5 + z), poleR=(.25, -1, -.1))      # noqa: E731
    swing = M(at=(0, -.9, 0), lean=(0, 0, -1), chest=(3, 0, -2), head=(12, -4, 0), feel=(10, 0, -5), mant=(-4, -4, 0), L=(15.5, 20.0, 15.0), pole=(1, .1, -.5), wing=-.05, R=(3.0, 17.0, 14.5), poleR=(.6, -.7, -.3))      # out at her side, not past her own shoulder
    one = M(at=(0, 5.0, -.4), lean=(0, 0, -2), chest=(2, 0, -4), head=(20, -8, 0), feel=(20, 0, -10), mant=(-8, -8, 0), L=(13.0, 59.0, 5.0), pole=(1, -.1, -.3), wing=-.1, **fold(5.0, 0))
    dead_up = M(at=(0, 13.6, -1.0), lean=(-5, 0, -3), waist=(-4, 0, -2), chest=(-4, 0, -5), head=(34, -10, 0), feel=(30, 0, -14), mant=(-6, -10, 0), L=(12.5, 60.0, 5.0), pole=(1, -.1, -.3), belly=(4, 0, 0), wing=0, **fold(13.6, -1))
    drop = M(at=(0, 2.0, 0), lean=(3, 0, 0), waist=(4, 0, 0), chest=(8, 0, 0), head=(-12, 0, 0), feel=(24, 0, 20), mant=(-24, 34, -14), L=(24.0, 30.0, 8.0), R=(-14.0, 20.0, 19.0), pole=(.6, .6, -.3), belly=(-8, 0, 0), wing=0, each={c: dict(q, out=q["out"] * .5, along=q["along"] * .5, yaw=q["yaw"] * .5) for c, q in AWAY.items()})
    H.once("feint", [(0, stand), (.21, swing), (.31, one), (.40, dead_up), (.50, dead_up), (.63, drop, "in"), (.76, low), (.88, low), (1, low1)], 1.9, .022, near=.45)
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}
    # the plain blow: one blade, drawn back beside her, and put through what stands there
    cock = M(at=(-.5, 1.2, -2.5), lean=(-4, 0, 3), waist=(-4, 10, 0), chest=(-4, 20, 0), head=(6, -26, 0), feel=(8, 0, 6), L=(13.0, 38.0, -9.0), R=(-7.0, 12.0, 12.0), pole=(1, .1, -.5), wing=.2)
    stab = M(at=(.5, -1.2, 5.0), lean=(7, 0, -2), waist=(12, -8, 0), chest=(14, -20, 0), head=(-20, 26, 0), feel=(-16, 0, 8), L=(1.5, 17.0, 39.0), R=(-9.0, 5.0, 12.0), pole=(1, .2, 0), wing=.4)
    draw = M(at=(0, -.8, 3.0), lean=(3, 0, 0), waist=(6, 0, 0), chest=(6, -8, 0), head=(-6, 8, 0), L=(5.0, 14.0, 24.0), R=(-7.0, 6.5, 13.0), wing=.1)
    H.once("blow", [(0, stand), (.34, cock), (.50, cock), (.5 + LAND / 2, stab, "in"), (.87, draw), (1, stand)], 1.4, .045)


def _hurts(k, H, M, stand):
    knock = M(at=(0, -1.2, -1.8), lean=(-6, 0, 4), waist=(-6, 0, 0), chest=(-10, 10, 4), head=(-14, -12, 8), feel=(-26, 0, 10), mant=(-10, 10, 0), L=(9.5, 14, 11), R=(-8, 13, 13), belly=(-4, 0, 0), wing=.4)
    H.once("hurt", [(0, stand), (.35, knock), (1, stand)], .45, .05)
    # staggered: on her left two of them give way. The floor of the litter tips, and she has to hold on to it
    tip = M(at=(3.5, -3.0, 2.0), lean=(12, 0, -20), waist=(8, 0, -6), chest=(20, -8, -12), head=(16, -14, -14), feel=(-40, 0, -6), mant=(24, 6, 0), jaw=16, small=.3, L=(20.0, 4.0, 14.0), R=(-12.0, 20.0, 15.0), pole=(1, .5, -.2), belly=(-3, 9, 0), wing=0,
            each={"a": dict(out=5.0, along=4.0, yaw=26, head=(8, 20, 0)), "c": dict(out=7.0, yaw=30, head=(8, 0, 0)), "b": dict(wing=.7), "d": dict(wing=.7), "f": dict(wing=.5)})
    tip1 = M(at=(4.0, -3.8, 2.4), lean=(15, 0, -23), waist=(10, 0, -6), chest=(26, -4, -12), head=(26, -6, -10), feel=(-46, 0, -8), mant=(28, 6, 0), jaw=20, small=.35, L=(20.5, 2.6, 15.0), R=(-13.0, 17.0, 17.0), pole=(1, .5, -.2), belly=(-5, 11, 0), wing=0,
             each={"a": dict(out=5.0, along=4.0, yaw=26, head=(11, 24, 0)), "c": dict(out=7.0, yaw=30, head=(11, 0, 0)), "b": dict(wing=.4), "d": dict(wing=.5), "f": dict(wing=.3)})
    H.once("reel", [(0, stand), (.16, tip), (.42, tip1), (.60, tip), (.74, tip1), (1, stand)], 2.1, .08)
    # found: the litter on the floor, everything folded, the hall quite still
    LIE = {"a": dict(out=5.5, along=5.0, yaw=26), "c": dict(out=8.5, along=0, yaw=24), "e": dict(out=6.0, along=-3.0, yaw=-34)}
    LIE.update({b: LIE[a] for a, b in (("a", "b"), ("c", "d"), ("e", "f"))})
    bed = dict(at=(0, -8.0, 0), waist=(10, 0, 0), chest=(20, 0, 0), head=(28, 0, 0), feel=(10, 0, 6), mant=(-26, -6, 0), L=(5.0, 4.0, 17.5), pole=(1, .2, -.4), wing=-.05, each={c: dict(q, head=(7, 0, 0)) for c, q in LIE.items()})
    sleep = M(**bed)
    H.bake("rest", [(0, sleep), (1, sleep)], 6.0, False)
    # seen: one wing starts, then all; they get up under her, the hind ones first, and last she lifts her face
    wake = M(**dict(bed, head=(20, 0, 0), each={c: dict(q, head=(0, 0, 0), wing=.5 if c in "ef" else .2) for c, q in LIE.items()}))
    hind = M(at=(0, -3.5, 1.0), lean=(13, 0, 0), waist=(4, 0, 0), chest=(12, 0, 0), head=(24, 0, 0), feel=(-30, 0, -4), L=(6.0, 5.0, 17.0), pole=(1, .1, -.4), wing=.7, each={"a": LIE["a"], "b": LIE["b"]})
    risen = M(at=(0, .8, 0), waist=(-2, 0, 0), chest=(4, 0, 0), head=(24, 0, 0), feel=(-10, 0, 4), L=(7.5, 10.0, 13.0), wing=1.0)
    looks = M(at=(0, 2.4, 0), waist=(-4, 0, 0), chest=(-8, 0, 0), head=(-4, 0, 0), feel=(26, 0, 22), mant=(8, 34, 12), L=(17.0, 21.0, 10.0), pole=(1, .1, -.5), jaw=12, wing=1.0)

    def hum(t, m):
        m = {n: (dict(v) if isinstance(v, dict) else v) for n, v in m.items()}
        for i, c in enumerate(BEARERS):
            m[c]["w"] = m[c]["w"] * (1 + .12 * math.cos(math.pi * (round(t * 56) + i)))
        return m
    H.once("signature", [(0, sleep), (.14, wake), (.34, hind), (.52, risen), (.62, risen), (.76, looks), (.90, looks), (1, stand)], 4.0, .0715, near=.8, over=hum)
    _the_end(k, H, M, stand, LIE)




def _the_end(k, H, M, stand, LIE):
    """The hum stops. They set her down as they have always set her down. She puts away what she kept, and folds her hands; then
    they come out from under her, walk once round, and stop."""
    hush = M(chest=(6, 0, 0), head=(12, 0, 0), feel=(-14, 0, 0), wing=-.05)
    flat = {c: dict(q, wing=-.05) for c, q in LIE.items()}
    set_ = M(at=(0, -8.0, 0), waist=(6, 0, 0), chest=(10, 0, 0), head=(14, 0, 0), feel=(-14, 0, 0), mant=(-10, -4, 0), L=(6.0, 6.0, 17.0), pole=(1, .2, -.4), each=flat)
    P, R = H.state(set_)["cell"]
    laid = V3(0, 1.75, 23.0)
    flatly = [-88, 0, 0]
    hold = lambda p, w, h, cell, **kw: M(at=(0, -8.0, 0), waist=(w, 0, 0), chest=(w * 1.2, 0, 0), head=(h, 0, 0), feel=(-10, 0, 0), mant=(-w * 1.9, -6, 0), L=(2.3, p[1], p[2]), pole=(1, .1, -.3), cell=cell, each=flat, **kw)      # noqa: E731
    e0 = falls.eul(R, [0, 0, 0])
    takes = hold(P, 6, 26, (P, e0), small=.0)
    has = hold(P + V3(0, .3, 1.5), 7, 26, (P + V3(0, .3, 1.5), e0), small=1.0)
    over = hold(V3(0, 9.5, 19.0), 14, 20, (V3(0, 9.5, 19.0), [-30, 0, 0]), small=1.0)
    down = hold(laid, 22, 16, (laid, flatly), small=.8)
    lets = M(at=(0, -8.0, 0), waist=(18, 0, 0), chest=(22, 0, 0), head=(20, 0, 0), feel=(0, 0, 0), mant=(-34, -8, 0), L=(5.0, 4.0, 20.0), pole=(1, .2, -.4), cell=(laid, flatly), small=.4, each=flat)
    folds = M(at=(0, -8.0, 0), waist=(20, 0, 0), chest=(30, 0, 0), head=(34, 0, 0), feel=(70, 0, 10), mant=(-46, -10, 0), L=(4.2, 2.2, 16.5), pole=(1, .15, -.4), cell=(laid, flatly), small=.05, belly=(3, 0, 0), each=flat)
    still = M(at=(0, -8.3, 0), waist=(24, 0, 0), chest=(38, 0, 0), head=(44, 0, 0), feel=(104, 0, 14), mant=(-60, -12, 0), L=(4.4, 1.6, 16.0), pole=(1, .15, -.4), cell=(laid, flatly), small=.0, belly=(5, 0, 0), each=flat)
    secs = 11.0
    T0, T1 = .47, .93                                                  # they walk from here to here
    # each comes out on its own side, joins the round, and goes a good half of it the one way
    C = V3(0, 0, -3.5)
    RX, RZ = 22.0, 38.0
    ring = lambda a: C + V3(math.sin(a) * RX, 0, math.cos(a) * RZ)      # noqa: E731
    start = {"a": 38, "c": 88, "e": 142, "f": 206, "d": 268, "b": 322}
    ends = {"a": 200, "c": 255, "e": 310, "f": 408, "d": 462, "b": 508}      # and none of them stops before her face, where the cell lies
    way = {}
    for c in BEARERS:
        q = set_[c]
        p0, a0 = q["p"] * V3(1, 0, 1), math.radians(start[c])
        # out: from where it lay to the round, in a curve that ends the way the round goes
        tang = lambda a: unit(V3(math.cos(a) * RX, 0, -math.sin(a) * RZ))      # noqa: E731
        fwd = rot([0, q["e"][1], 0]) @ V3(0, 0, 1)
        a1 = a0 + math.radians(24)
        p3 = ring(a1)
        g = np.linalg.norm(p3 - p0)
        c1, c2 = p0 + fwd * g * .45, p3 - tang(a1) * g * .5
        pts = [p0 * (1 - t) ** 3 + 3 * c1 * t * (1 - t) ** 2 + 3 * c2 * t * t * (1 - t) + p3 * t ** 3 for t in np.linspace(0, 1, 30)]
        pts += [ring(a1 + math.radians(ends[c] - start[c] - 24) * t) for t in np.linspace(0, 1, 90)[1:]]
        pts = np.array(pts)
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        way[c] = (pts, d)
    STEP = 11.5

    def along(c, x):
        pts, d = way[c]
        x = max(0.0, min(d[-1], x))
        p = V3(*[np.interp(x, d, pts[:, i]) for i in range(3)])
        a, b = max(0, x - 1.5), min(d[-1], x + 1.5)
        v = V3(*[np.interp(b, d, pts[:, i]) - np.interp(a, d, pts[:, i]) for i in range(3)])
        return p, math.degrees(math.atan2(v[0], v[2]))

    def walker(c, t, m):
        q = set_[c]
        j = "acefdb".index(c)
        t0, t1 = T0 + .012 * j, T1 - .028 * ((j * 2) % 5)
        if t <= t0:
            return m[c]
        D = way[c][1][-1]
        u = min(1.0, (t - t0) / (t1 - t0))
        # it sets off slowly and comes to a stand slowly
        v = u * u / .3 if u < .15 else (.075 + (u - .15)) if u < .8 else 0
        full = .075 + .65 + .1
        x = (v if u < .8 else full - .1 * (1 - (u - .8) / .2) ** 2 ) / full
        x = min(1.0, x) * D
        p, yaw = along(c, x)
        near = rot([0, q["e"][1], 0]) @ V3(0, 0, 1)
        y0 = q["e"][1]
        # turned the short way from how it lay
        yaw = y0 + ((yaw - y0 + 180) % 360 - 180) if x < 4 else yaw
        e_prev = walker.yaw.get(c, y0)
        yaw = e_prev + ((yaw - e_prev + 180) % 360 - 180)
        walker.yaw[c] = yaw
        w = pm.smooth(min(1.0, u / .10))
        z = pm.smooth(max(0.0, min(1.0, (t - t1) / .055)))              # it stops: it lies down where it is
        # and before that it turns its face to her
        n = H.bearer(c, (RAFT, np.eye(3)), at=(p[0], p[2], yaw), lie=0.0, wing=-.05)
        s = H.s[c]
        y = lerp(lerp(q["p"][1], 7.6 * s + .25 * math.sin(x * .55), w), 2.8 * s, z)
        look = p * -1 + C
        rel = ((math.degrees(math.atan2(look[0], look[2])) - yaw + 180) % 360) - 180
        h = V3(lerp(lerp(q["h"][0], 12, w), 9, z), max(-46, min(46, rel)) * pm.smooth(max(0.0, min(1.0, (u - .86) / .14))), 0)
        feet = []
        for i, f in enumerate(FEET):
            ph = x / STEP + (.5 if i in (1, 2) else 0) + j * .17
            k0, b = math.floor(ph), ph - math.floor(ph)
            def print_(nr):
                xx = (nr + .32 - (.5 if i in (1, 2) else 0) - j * .17) * STEP
                if xx <= 0:
                    return q["f"][i]
                pp, yy = along(c, min(xx, D))
                return H.stands(c, pp, yy, f)
            if b < .62 or u >= 1:
                a = print_(k0)
                if u >= 1:
                    a = print_(k0 + (1 if b >= .62 else 0))
            else:
                g = (b - .62) / .38
                a = lerp(print_(k0), print_(k0 + 1), pm.smooth(g)) + V3(0, 1.8 * math.sin(math.pi * g), 0)
            o = pm.smooth(max(0.0, min(1.0, (u - .02 * (i % 2)) / .085)))      # its first step takes each foot from where it lay into the gait
            a = lerp(q["f"][i], a, o) + V3(0, min(1.6, .3 * np.linalg.norm(a - q["f"][i])) * math.sin(math.pi * o), 0)
            feet.append(a + (H.stands(c, p, yaw, f, 1.22) - a) * z)
        n.update(p=V3(p[0], y, p[2]), e=V3(0, yaw, 0), h=h, g=V3(lerp(lerp(q["g"][0], 24, w), 4, z), 0, 0), f=np.array(feet), free=V3(w), t=V3(0))
        n["p"][1] = y
        return n
    walker.yaw = {}

    def round_her(t, m):
        m = dict(m)
        for c in BEARERS:
            m[c] = walker(c, t, m)
        return m
    H.once("dead", [(0, stand), (.05, hush), (.17, set_), (.22, takes), (.245, has), (.31, over), (.36, down), (.38, down), (.42, lets), (.50, folds), (.70, still), (1, still)], secs, .06, near=.7, over=round_her)
    k.clips["dead"]["keys"][-1]["t"] = 1.0
    k.extra["falls"] = [[.17, .8, .0], [.36, .25, .5]]                       # when she is set down, and when the cell is


def _lies(k):
    """Where the cell lies at the end, metres, in her own frame. falls.py writes this only for those with a neck or legs to fall by."""
    spec = k.spec()
    t = k.extra["trophy"]
    mo = pm.Motion(spec)
    X = mo.pose("dead", 1.0)
    i = mo.ix[t["bone"]]
    t["at"] = [r(x) for x in X[i][:, :3] @ (np.array(t.pop("on"), float) - mo.bones[i][2]) / 16 + X[i][:, 3]]
    t["low"] = r(max(0.0, thing_low(spec, X, t["parts"])))
