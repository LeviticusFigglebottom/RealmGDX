"""The rat king of the halls: nine rats grown together by their tails, and a dented crown (docs/prod/creatures/BOSSES.md).

Nothing in it moves as one body, so it is not posed as one: a moment says of every rat where it is, which way it looks and
what its feet do (`Heap.rat`), and of the knot where that lies. `Heap.state` finds the legs, the tails between rump and knot
and what must not go into the floor; `Heap.keys` turns it into angles. Lengths are voxels (16 = 1 m); each rat has the letter
of its bones: a b c d e run round the outside, f and g are carried, k wears the crown, x has been dead for long."""
from lord_kit import *                                                 # noqa: F401,F403
from monsters_lords import leaves
import falls
import random                                                          # seeded: the same nine every time

SPECIES = {}
V3 = lambda *a: np.array(a, float)                                     # noqa: E731
rot = falls.rot
HIGH = 5.8                                                              # how high a rat's hips stand (at size 1)
WALK = "abcde"
RATS = "abcdefgkx"
# size, girth, where it is drawn (x, z), which way its loop of the knot lies (towards, along), how wide that loop is
WHO = {"a": (0.97, 1.10, 4, 8, (.6, .3, .9), (.7, .2, -.6), 4.4), "b": (0.84, .94, -6, 7, (-.6, -.2, .8), (.2, 1, .3), 3.9), "c": (0.90, .92, 9, 0, (1, .1, .1), (.1, .3, 1), 4.2),
       "d": (0.96, 1.06, -9, -1, (-1, .2, .0), (0, -.8, .6), 4.0), "e": (0.85, 1.0, -2, -9, (.1, -.1, -1), (1, .3, .1), 4.4), "f": (0.78, 1.04, 5, 2, (.5, .8, -.2), (-.6, .3, .8), 3.6),
       "g": (0.64, .92, -5, -4, (-.6, .6, -.5), (.3, .6, .7), 3.3), "k": (0.88, .74, 0, -1, (.1, 1, .1), (1, 0, .4), 3.4), "x": (0.89, .70, 8, -9, (.6, -.4, -.8), (-.5, -.8, .1), 4.6)}
SHOULDER, ELBOW, WRIST = V3(2.2, -1.0, 7.8), V3(3.0, -2.6, 5.2), V3(2.7, -4.9, 7.7)
HIP, KNEE, ANKLE = V3(2.3, -.2, -.2), V3(3.6, -1.6, 3.0), V3(3.3, -4.5, -1.0)
FEET = ("fl", "fr", "hl", "hr")
CHEST, RIBS, HEAD, NECK = V3(0, .3, 4.8), V3(0, .6, 2.4), V3(0, .7, 11.0), V3(0, .4, 9.8)
KHEAD = V3(0, 1.0, 16.4)                                               # the crowned one's neck is as long again
JAW = V3(0, -.9, 1.6)


def frame_of(d, p):
    d = d / max(1e-9, np.linalg.norm(d))
    p = p - d * (p @ d)
    p = p / max(1e-9, np.linalg.norm(p))
    return np.stack([d, p, np.cross(d, p)], 1)


def boss_rat_king():
    k = Kit("boss_rat_king", "Nine rats whose tails have grown into one knot, so long ago that none of them remembers it otherwise. Some carry, some are carried, one has been dead for a year and comes along all the same. The one in the middle they hold up highest, and it wears a crown that was trodden on once.", .25, 1.0)
    k.u = 1.0
    k.unsettled = True                                                 # it is held to the floor here
    k.colors.update({"fa": "#5e4230", "fb": "#2d2724", "fc": "#69635a", "fd": "#5e584f", "fe": "#352c26", "ff": "#29231f", "fg": "#664834", "fk": "#716b5f", "fx": "#968c74",
                     "deep": "#2b2521", "light": "#8f8370", "rusty": "#6b4a33", "greasy": "#3a342e", "skin": "#7c655e", "skin_deep": "#4f3d3a", "skin_pale": "#94807a", "sore": "#7b3a34", "rope": "#90736d", "rope_deep": "#62494a", "rope_wet": "#b9a099", "raw": "#a5827b", "raw_deep": "#734846", "raw_wet": "#c0a8a0", "ash": "#857e71", "ember_fur": "#77563d", "soot": "#1c1816", "bleached": "#b0a78f", "umber": "#3d2a1f",
                     "socket": "#352722", "eye": "#0d0908", "blind": "#b9b5a6", "tooth": "#9a8350", "tooth_deep": "#5e4826", "claw": "#3b322b", "maw": "#2f1a19", "bone": "#a89d84", "filth": "#3a3128", "straw": "#8d7a49", "hair": "#2f2822", "crown": "#786538", "crown_deep": "#3f3422", "verdigris": "#5f7a66"})
    k.finish["all"] = {"grain": .16, "streak": 3, "top": .09, "under": .26, "edge": .05}
    for c in RATS:
        k.mat("f" + c, "coat")
    for m, kd in (("skin", "leather"), ("rope", "leather"), ("raw", "scale"), ("sore", "leather"), ("tooth", "matte"), ("claw", "matte"), ("maw", "matte"), ("socket", "matte"), ("bone", "matte"), ("filth", "matte"), ("straw", "matte"), ("hair", "hair"), ("blind", "matte"), ("crown", "metal")):
        k.mat(m, kd)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    H = Heap(k)
    _knot(k)
    for c in RATS:
        _rat(k, H, c)
    _crown(k, H)
    _colours(k, H)
    k.coats = {"nine": {}}
    k.look = {"rim": .4, "eye_shine": 1.0}
    k.life = {"body": "body", "head": "k_head", "look": [["k_neck", .3, .3, 0], ["k_head", .4, .4, 0]], "points": {"head": {"bone": "k_head", "at": [r(v) for v in H.at["k_head"] + V3(0, .5, 3)]}}}
    k.extra.update(grand=True, hot=["rear", "strike", "rear2", "strike2", "signature"])
    leaves(k, ["crown*"], "crown", list(H.at["crown"] + V3(0, 1.0, 0)))
    H.ground()
    _clips(k, H)
    return k


SPECIES["boss_rat_king"] = boss_rat_king


# ------------------------------------------------------------------ the bones, and how a moment becomes a pose

class Heap:
    def __init__(self, k):
        self.k, self.at, self.par, self.order = k, {}, {}, []
        self.bone("body", (0, 0, 0), "")
        self.bone("knot", (0, 8, 0), "body")
        self.o, self.s, self.loop = {}, {}, {}
        for c in RATS:
            s, _, x, z, to, along, R = WHO[c]
            o = self.o[c] = V3(x, HIGH * s, z)
            self.s[c] = s
            q = lambda v: o + V3(*v) * s                               # noqa: E731
            self.bone(c + "_hind", o, "body")
            if c != "x":
                self.bone(c + "_ribs", q(RIBS), c + "_hind")
            self.bone(c + "_chest", q(CHEST), c + "_hind")
            if c == "k":
                self.bone("k_neck", q(NECK), "k_chest")
                self.bone("k_head", q(KHEAD), "k_neck")
            else:
                self.bone(c + "_head", q(HEAD), c + "_chest")
            self.bone(c + "_jaw", self.at[c + "_head"] + JAW * s, c + "_head")
            for n in FEET:
                m = V3(1 if n[1] == "l" else -1, 1, 1)
                fore = n[0] == "f"
                self.bone(c + "_" + n + "0", q((SHOULDER if fore else HIP) * m), c + ("_chest" if fore else "_hind"))
                if self.two(c, n):
                    self.bone(c + "_" + n + "1", q((ELBOW if fore else KNEE) * m), c + "_" + n + "0")
                if self.two(c, n) and not fore:
                    self.bone(c + "_" + n + "2", q(ANKLE * m), c + "_" + n + "1")
            for i in range(4):
                self.bone("%s_rope%d" % (c, i), q((0, -.9 - .1 * i, -7.4 - 2.9 * i)), "body")
            T = V3(*along)
            D = V3(*to) / np.linalg.norm(to)
            T = T - D * (T @ D)
            T /= np.linalg.norm(T)
            self.loop[c] = (D * R * .86, np.stack([-D, np.cross(-T, -D), -T], 1))      # where in the knot its tail comes in, and how it is turned there
        self.bone("crown", self.at["k_head"] + V3(0, 1.95, .2) * self.s["k"], "k_head")
        for b in self.order:
            k.bone(b, self.at[b], self.par[b])
        self.ix = {b: i for i, b in enumerate(self.order)}
        self.up = [self.ix[self.par[b]] if self.par[b] else -1 for b in self.order]
        self.rest = np.array([self.at[b] - (self.at[self.par[b]] if self.par[b] else 0) for b in self.order])
        self.depth, d = [], [0 if u < 0 else None for u in self.up]
        for i, u in enumerate(self.up):
            d[i] = 0 if u < 0 else d[u] + 1
        self.depth = [np.array([i for i in range(len(d)) if d[i] == q]) for q in range(1, max(d) + 1)]
        self.up = np.array(self.up)

    @staticmethod
    def two(c, n):
        return c in WALK or c == "g" or c == "k" and n[0] == "f"

    def bone(self, n, at, parent):
        self.at[n], self.par[n] = np.array([r(v) for v in at], float), parent
        self.order.append(n)

    def ground(self):
        """The corners of what must not go into the floor, by bone, in its own frame."""
        g = mk_ground(self.k)
        self.skin = {}
        for n in self.order:
            w = g.v[g.b == g.names.index(n)] * 16
            if len(w):
                self.skin[n] = w

    # ---- one rat at one moment
    def rat(self, c, at, yaw=0, pitch=0, roll=0, bend=(0, 0, 0), neck=(0, 0, 0), head=None, look=None, tilt=0, jaw=4, fore="stand", hind="stand", tail=None, slack=(0, 0, 0), lie=False, wide=1.0):
        """at: its hips; yaw: which way it faces (0 before the heap, 90 its left); look: a point it looks at. fore, hind: `stand`
        (on the floor), `hang`, `reach`, `tuck`. tail: None (it is in the knot) or (x, y, z, yaw) where the loop of it lies."""
        s = self.s[c]
        m = {"p": V3(*at), "e": V3(pitch, yaw, roll), "b": V3(*bend), "n": V3(*neck), "h": V3(*(head or (0, 0, 0))), "j": V3(jaw), "s": V3(*slack), "br": V3(0)}
        if lie:
            m["p"][1] = 0
            m["f"] = np.zeros((4, 3))
            self.trunk(c, m)
            m["p"][1] = -self.low + .12
        F = self.trunk(c, m)
        if look is not None:
            n = c + "_head"
            P, R = F[n]
            Rc = F[self.par[n]][1]
            d = Rc.T @ (V3(*look) - P)
            y, x = math.degrees(math.atan2(d[0], d[2])), -math.degrees(math.atan2(d[1], math.hypot(d[0], d[2])))
            if d[2] < 0:
                y = max(-75, min(75, y))
            m["h"] = V3(max(-62, min(80, x)), max(-75, min(75, y)), tilt)
            F = self.trunk(c, m)
        # his feet
        flat = rot([0, yaw, 0])
        f = []
        for i, n in enumerate(FEET):
            how = fore if i < 2 else hind
            how = how[i % 2] if isinstance(how, (tuple, list)) else how
            g = V3(1 if n[1] == "l" else -1, 1, 1)
            hipP, hipR = F[c + ("_chest" if i < 2 else "_hind")]
            o = self.at[c + ("_chest" if i < 2 else "_hind")] - self.o[c]
            j = ((SHOULDER if i < 2 else HIP) * g * s - o)
            end = (WRIST if i < 2 else ANKLE) * g * s
            if isinstance(how, tuple):
                f.append(V3(*how))
            elif how == "stand":
                q = hipP + hipR @ (end - o)
                b = hipP + hipR @ j
                q = b + (q - b) * V3(1, 0, 1)
                q = b + (flat @ ((end - (SHOULDER if i < 2 else HIP) * g * s) * V3(wide * (1 if wide <= 1 else 1.6), 0, 1 / max(1, wide)))) * (1 if abs(pitch) < 40 else .8)
                q[1] = (HIGH + (WRIST if i < 2 else ANKLE)[1]) * s
                f.append(q)
            elif how == "claw" and i < 2:                              # he holds them before him, whichever way he is turned
                f.append(hipP + hipR @ j + flat @ (V3(1.5, -2.9 - .8 * (i ^ (c in "bdk")), 2.5 + .8 * (i ^ (c in "akg"))) * g * s))
            else:
                off = {"hang": (V3(.7, -4.6, 1.2), V3(.7, -4.6, -4.2)), "reach": (V3(.4, -1.0, 5.6), V3(.8, -5.4, -5.0)), "tuck": (V3(.2, -2.6, 2.2), V3(1.4, -2.8, .6)), "claw": (V3(2.0, -3.9, 2.0), V3(1.2, -4.4, -2.0))}[how][0 if i < 2 else 1]
                f.append(hipP + hipR @ (j + off * g * s))
        m["f"] = np.array(f)
        m["tw"] = V3(1.0 if tail is None else 0.0)
        if tail is None:
            m["tp"], m["tR"] = None, None
        else:
            m["tp"], m["tR"] = V3(*tail[:3]), rot([0, tail[3], 0])
        return m

    def trunk(self, c, m):
        s, F = self.s[c], {}
        at = lambda n: self.at[c + n] - self.o[c]                      # noqa: E731
        R, p = rot(m["e"]), m["p"]
        F[c + "_hind"] = (p, R)
        if c != "x":
            F[c + "_ribs"] = (p + R @ (at("_ribs") + V3(0, m["br"][0], 0)), R)
        Rc = R @ rot(m["b"])
        Pc = p + R @ at("_chest")
        F[c + "_chest"] = (Pc, Rc)
        if c == "k":
            Rn = Rc @ rot(m["n"])
            Pn = Pc + Rc @ (at("_neck") - at("_chest"))
            F["k_neck"] = (Pn, Rn)
            Ph, Rh = Pn + Rn @ (at("_head") - at("_neck")), Rn @ rot(m["h"])
        else:
            Ph, Rh = Pc + Rc @ (at("_head") - at("_chest")), Rc @ rot(m["h"])
        F[c + "_head"] = (Ph, Rh)
        F[c + "_jaw"] = (Ph + Rh @ (JAW * s), Rh @ rot([m["j"][0], 0, 0]))
        if hasattr(self, "skin"):
            self.low = min(float((self.skin[n] @ R_[1] + P_[1]).min()) for n, (P_, R_) in F.items() if n in self.skin)
        return F

    def leg(self, F, c, n, T):
        s, fore = self.s[c], n[0] == "f"
        g = V3(1 if n[1] == "l" else -1, 1, 1)
        a, b, e = [v * g * s for v in ((SHOULDER, ELBOW, WRIST) if fore else (HIP, KNEE, ANKLE))]
        up = c + ("_chest" if fore else "_hind")
        P, R = F[up]
        H = P + R @ (a + self.o[c] - self.at[up])
        d = T - H
        far = np.linalg.norm(d)
        pole = V3(.45, .1, -1) if fore else V3(.5, .3, 1)
        l1, l2 = np.linalg.norm(b - a), np.linalg.norm(e - b)
        stem = c + "_" + n
        if not self.two(c, n):
            q = frame_of(d, R @ (pole * g)) @ frame_of(e - a, pole * g).T
            F[stem + "0"] = (H, q)
            return
        reach = min(max(far, abs(l1 - l2) * 1.05 + .2), (l1 + l2) * .995)
        d = d / max(1e-6, far)
        x = (l1 * l1 - l2 * l2 + reach * reach) / (2 * reach)
        w = math.sqrt(max(0.0, l1 * l1 - x * x))
        p = R @ (pole * g)
        p = p - d * (p @ d)
        p /= max(1e-6, np.linalg.norm(p))
        K, A = H + d * x + p * w, H + d * reach
        rp = lambda u: (pole * g)                                      # noqa: E731
        F[stem + "0"] = (H, frame_of(K - H, p) @ frame_of(b - a, rp(0)).T)
        F[stem + "1"] = (K, frame_of(A - K, p) @ frame_of(e - b, rp(0)).T)
        if not fore:
            fw = R[:, 2] * V3(1, 0, 1) if abs(R[1, 2]) < .8 else R[:, 1] * V3(1, 0, 1) * (-1 if R[1, 2] < 0 else 1) * -1
            level = rot([0, math.degrees(math.atan2(fw[0], fw[2])), 0])
            u = max(0.0, min(1.0, 1 - (A[1] - (HIGH + ANKLE[1]) * s) / 2.5))
            F[stem + "2"] = (A, falls.between(F[stem + "1"][1], level, u))

    def under(self, F, *names):
        """How deep the lowest corner of these is in the floor (less than nothing: so far)."""
        return min(float((self.skin[n] @ F[n][1][1]).min() + F[n][0][1]) for n in names if n in F and n in self.skin)

    def state(self, m):
        """Every bone's place and turn, from {rat: moment, "knot": (place, turn), "crown": None or (place, turn), "spin": degrees}."""
        S = {"body": (V3(0, 0, 0), rot([0, m.get("spin", 0.0), 0]))}
        kp, kR = m["knot"]
        kp = kp - V3(0, min(0.0, self.under({"knot": (kp, kR)}, "knot")), 0)
        S["knot"] = (kp, kR)
        for c in RATS:
            q = m[c]
            F = self.trunk(c, q)
            if self.low < 0:                                           # none of it goes into the floor
                q = dict(q, p=q["p"] - V3(0, self.low, 0))
                F = self.trunk(c, q)
            for i, n in enumerate(FEET):
                to = q["f"][i].copy()
                for _ in range(6):
                    self.leg(F, c, n, to)
                    deep = self.under(F, *["%s_%s%d" % (c, n, j) for j in range(3)])
                    if deep > -.25:
                        break
                    to = to - V3(0, deep * 1.3, 0)
            s = self.s[c]
            P0, R0 = F[c + "_hind"]
            a = P0 + R0 @ (V3(0, -.7, -4.7) * s)
            lp, lR = self.loop[c]
            tp, tR = kp + kR @ lp, kR @ lR
            w = q["tw"][0]
            if w < 1:
                tp, tR = tp + (q["tp"] - tp) * (1 - w), falls.between(tR, q["tR"], 1 - w)
            deep = self.under({c + "_rope3": (tp, tR)}, c + "_rope3")
            tp = tp - V3(0, min(0.0, deep), 0)
            F[c + "_rope3"] = (tp, tR)
            L = np.linalg.norm(tp - a)
            c1 = a - R0[:, 2] * L * .38 + q["s"]
            c2 = tp + tR[:, 2] * L * .38 + q["s"]
            bz = lambda t: a * (1 - t) ** 3 + 3 * c1 * t * (1 - t) ** 2 + 3 * c2 * t * t * (1 - t) + tp * t ** 3      # noqa: E731
            for i in range(3):
                t = (i + 1) / 4
                P = bz(t)
                P[1] = max(P[1], 1.0 * s)
                d = bz(t - .04) - bz(t + .04)
                F["%s_rope%d" % (c, i)] = (P, frame_of(d, R0[:, 1] + tR[:, 1] * t + V3(0, .01, 0)) @ frame_of(V3(0, 0, 1), V3(0, 1, 0)).T)
            S.update(F)
        P, R = S["k_head"]
        S["crown"] = (P + R @ (self.at["crown"] - self.at["k_head"]), R)
        if m.get("crown") is not None:
            cw, cp, cR = m["crown"]
            S["crown"] = (S["crown"][0] + (cp - S["crown"][0]) * cw, falls.between(S["crown"][1], cR, cw))
        by = S["body"][1]
        return {n: (by @ P, by @ R) for n, (P, R) in S.items()} if m.get("spin") else S

    LAG = dict(a=0, b=.10, c=.18, d=.06, e=.26, f=.22, g=.14, k=.12, x=.32)

    def between(self, A, B, u, stagger=1.0, hop=2.2):
        """On the way from one moment to the next: each rat goes in its own time, and lifts the feet it moves."""
        if u <= 0 or u >= 1:
            return A if u <= 0 else B
        out = {}
        for c in RATS:
            lag = self.LAG[c] * stagger
            w = pm.smooth((u - lag * .8) / (1 - .34 * stagger))
            a, b, q = A[c], B[c], {}
            for n in a:
                if n in ("tR", "tp", "f"):
                    continue
                q[n] = a[n] + (b[n] - a[n]) * w
            q["f"] = np.zeros((4, 3))
            for i in range(4):
                x, y = a["f"][i], b["f"][i]
                far = np.linalg.norm((y - x) * V3(1, 0, 1))
                v = w if far > 7 else pm.smooth((w - (.4 if i in (1, 2) else 0)) / .6)
                q["f"][i] = x + (y - x) * v + V3(0, min(hop, far * .5) * math.sin(math.pi * v), 0)
            if a["tR"] is None and b["tR"] is None:
                q["tp"] = q["tR"] = None
            else:
                q["tp"] = b["tp"] if a["tp"] is None else a["tp"] if b["tp"] is None else a["tp"] + (b["tp"] - a["tp"]) * w
                q["tR"] = b["tR"] if a["tR"] is None else a["tR"] if b["tR"] is None else falls.between(a["tR"], b["tR"], w)
            out[c] = q
        w = pm.smooth((u - .05 * stagger) / (1 - .1 * stagger))
        out["knot"] = (A["knot"][0] + (B["knot"][0] - A["knot"][0]) * w, falls.between(A["knot"][1], B["knot"][1], w))
        out["spin"] = A.get("spin", 0) + (B.get("spin", 0) - A.get("spin", 0)) * u
        ca, cb = A.get("crown"), B.get("crown")
        if ca is not None or cb is not None:
            ca = ca or (0.0, cb[1], cb[2])
            cb = cb or (0.0, ca[1], ca[2])
            out["crown"] = (ca[0] + (cb[0] - ca[0]) * w, ca[1] + (cb[1] - ca[1]) * w, falls.between(ca[2], cb[2], w))
        return out

    def pose(self, S, near=None):
        """The angles of a state: whole degrees and tenths of a voxel, each bone found from where its parent has come to with that."""
        out, got = {}, {}
        whole = lambda x: int(x) if x == int(x) else x                 # noqa: E731
        for i, n in enumerate(self.order):
            P, R = S[n]
            Pp, Rp = got[self.par[n]] if self.par[n] else (V3(0, 0, 0), np.eye(3))
            e = [int(round(x)) for x in falls.eul(Rp.T @ R, (near or {}).get(n, [0, 0, 0])[:3])]
            off = [whole(r(x, 1)) for x in Rp.T @ (P - Pp) - self.rest[i]]
            free = n.endswith(("_hind", "_ribs")) or "_rope" in n or n in ("knot", "crown")
            out[n] = e + (off if free else [0, 0, 0])
            got[n] = (Pp + Rp @ (self.rest[i] + np.array(out[n][3:], float)), Rp @ rot(e))
        return out

    def stands(self, A):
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
        return np.concatenate([P, P + R @ V3(2.5, 2.5, 2.5)])

    def keys(self, name, moments, cycle, once=True, near=1.7, steps=4, stagger=1.0, over=None, hop=2.2):
        """moments: (t, moment[, stagger]). The way between is drawn too, and every key that its neighbours say as well is left out."""
        rows = []
        for a, b in zip(moments, moments[1:]):
            n = steps if a[1] is not b[1] else 1
            n = b[3] if len(b) > 3 else n
            for q in range(n):
                rows.append((a[0] + (b[0] - a[0]) * q / n, self.between(a[1], b[1], q / n, b[2] if len(b) > 2 else stagger, hop)))
        rows.append((moments[-1][0], moments[-1][1]))
        if over:
            rows = [(t, over(t, m)) for t, m in rows]
        self.bake(name, [(t, self.state(m)) for t, m in rows], cycle, once, near)

    def bake(self, name, rows, cycle, once=True, near=.8):
        poses, was = [], None
        for _, S in rows:
            was = self.pose(S, was)
            poses.append(was)
        T = [t for t, _ in rows]
        A = [np.array([p[n] for n in self.order], float) for p in poses]
        true, keep, a = [self.stands(x) for x in A], [0], 0
        while a < len(rows) - 1:
            b = a + 1
            while b + 1 < len(rows):
                if any(np.linalg.norm(self.stands(A[a] + (A[b + 1] - A[a]) * (T[i] - T[a]) / (T[b + 1] - T[a])) - true[i], axis=1).max() > near for i in range(a + 1, b + 1)):
                    break
                b += 1
            keep.append(b)
            a = b
        out = [{"t": r(T[i], 4), "pose": {n: list(v) for n, v in poses[i].items()}} for i in keep]
        for n in self.order:                                           # every key says the same of a bone
            if not any(any(q["pose"][n]) for q in out):
                for q in out:
                    del q["pose"][n]
            elif not any(any(q["pose"][n][3:]) for q in out):
                for q in out:
                    q["pose"][n] = q["pose"][n][:3]
        d = {"even": True, "cycle_s": cycle, "keys": out}
        self.k.clips[name] = dict(d, once=True) if once else d

    def once_said(self, *names):
        """A clip's `pose` is added to every key of it: what a bone does most of the time goes there, and a key names only the
        bones that do something else just then. Not a number of what is drawn changes. A wind-up and its blow share theirs."""
        clips = [self.k.clips[n] for n in names]
        keys = [q for c in clips for q in c["keys"]]
        base = {}
        for n in self.order[1:]:                                       # not the body: others (tuck.py) lift it key by key
            v = [tuple((q["pose"].get(n, []) + [0] * 6)[:6]) for q in keys]
            often = max(sorted(set(v)), key=v.count)
            if v.count(often) < 2 or not any(often):
                continue
            six = any(any(x[3:]) for x in v)
            base[n] = list(often if six else often[:3])
            for q, x in zip(keys, v):
                e = [r(a - b, 1) for a, b in zip(x, often)]
                e = [int(a) if a == int(a) else a for a in e]
                if any(e):
                    q["pose"][n] = e if any(e[3:]) else e[:3]
                else:
                    q["pose"].pop(n, None)
        for q in keys:                                                 # and what stands at nought is not said at all
            q["pose"] = {n: v for n, v in q["pose"].items() if any(v) or n == "body"}
        for c in clips:
            c["pose"] = {n: list(v) for n, v in base.items()}


# ------------------------------------------------------------------ what they are made of

def _knot(k):
    """Where they are one: tails wound through tails and grown together, worn raw and never dry. This is where to strike it."""
    rnd = random.Random(5)
    for i, (x, y, z, w, h, d, rx, ry) in enumerate(((0, 8.0, 0, 2.7, 2.5, 2.6, 10, 20), (1.8, 7.0, 1.3, 1.9, 1.7, 2.0, -20, 60), (-1.9, 8.8, -1.0, 1.8, 1.9, 1.7, 30, -30))):
        k.block("filth%d" % i, "filth", "knot", (x, y, z), (w, h, d), rot=[rx, ry, 0], c=.8, taper=.8, lopsided=True)
    for i, (p, q, big, w) in enumerate(((10, 0, 3.7, 1.15), (74, 35, 3.6, 1.05), (62, -65, 3.9, .95), (96, 100, 3.5, 1.1), (35, 150, 4.1, .85))):
        E, n, at = rot([p, q, 0]), 13, rnd.uniform(0, math.tau)
        rows = []
        for m in range(n + 1):                                         # not quite round, and over and under the others
            a = at + math.tau * 1.04 * m / n
            v = E @ V3(math.cos(a) * big, .55 * math.sin(3 * a + i), math.sin(a) * big * .86) * (1 + .09 * math.sin(2 * a + 2 * i))
            rows.append([r(u) for u in V3(0, 8.0, 0) + v] + [r(w * (1 + .16 * math.sin(m * 2.4 + i)))] * 2)
        k.tube("coil%d" % i, "raw", "knot", rows, lopsided=True)
    for i in range(15):
        a, b, n = rnd.uniform(0, math.tau), rnd.uniform(-.6, 1.0), rnd.uniform(2.6, 4.8)
        d = V3(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
        o = V3(0, 8, 0) + d * 3.0
        e = d + V3(rnd.uniform(-.7, .7), rnd.uniform(-.8, .3), rnd.uniform(-.7, .7))
        w = rnd.uniform(.12, .2) if i % 3 else .2
        k.tube("chaff%d" % i, "straw" if i % 3 else "hair", "knot", [list(o) + [w, w], list(o + d * n * .6) + [w, w], list(o + d * n * .6 + e * n * .5) + [w * .5, w * .5]], lopsided=True, loose=[0, .3])
    k.tube("finger_bone", "bone", "knot", [[2.6, 9.4, 2.6, .45, .4], [3.5, 10.5, 3.7, .3, .3], [4.2, 11.6, 4.4, .42, .4]], lopsided=True)


TORSO = ((-4.9, -.9, 1.1, 1.2, "hind"), (-3.4, -.3, 2.8, 2.7, "hind"), (-.8, .4, 3.9, 3.8, "hind"), (2.4, .8, 4.1, 4.1, "ribs"), (6.0, .3, 3.3, 3.6, "chest"), (9.0, .1, 2.5, 2.8, "chest"), (11.3, .7, 1.95, 2.1, "head"))
KTORSO = TORSO[:5] + ((8.6, .1, 2.6, 2.7, "chest"), (10.6, .4, 1.9, 1.9, "neck"), (13.6, .7, 1.6, 1.6, "neck"), (16.2, 1.0, 1.7, 1.75, "head"))
ODD = {"a": dict(scar=1), "b": dict(torn=-1), "c": dict(bald=1), "d": dict(blind=1), "e": dict(torn=1, bald=-1), "f": dict(noear=1), "g": dict(), "k": dict(gaunt=1, torn=-1), "x": dict(dead=1, torn=1)}


def _rat(k, H, c):
    s, fat = WHO[c][:2]
    o, me, odd = H.o[c], "f" + c, ODD[c]
    rnd = random.Random("rat" + c)
    j = lambda q: rnd.uniform(-q, q)                                   # noqa: E731
    B = lambda n: c + "_" + n if c + "_" + n in H.at else c + "_hind"  # noqa: E731
    dead = odd.get("dead")
    at = lambda x, y, z: [r(v) for v in o + V3(x, y, z) * s]           # noqa: E731
    pt = lambda x, y, z, w, h=None: at(x, y, z) + [r(w * s), r((w if h is None else h) * s)]      # noqa: E731
    T = lambda n, m, b, pts, **kw: k.tube(c + n, m, b, pts, lopsided=True, **kw)      # noqa: E731
    A = lambda n, m, b, rows, **kw: k.along(c + n, m, b, [(o[2] + z * s, o[0] + x * s, o[1] + y * s, w * s, h * s) + ((q[0],) if q else ()) for z, x, y, w, h, *q in rows], lopsided=True, **kw)      # noqa: E731
    lean = .82 if dead or odd.get("gaunt") else 1.0
    rings = []
    for z, y, w, h, b in (KTORSO if c == "k" else TORSO):
        g = fat if b not in ("head", "neck") else (1 + fat) / 2
        rings.append((z, j(.22), y + j(.18), w * g * rnd.uniform(.94, 1.06), h * (lean if b != "head" else 1) * rnd.uniform(.95, 1.05), B(b)))
    A("body", me, B("hind"), [(z, x, y, w, h, {"bone": b}) for z, x, y, w, h, b in rings], c=1.25 * s, top=.66, bot=.84, smooth=2)
    surf = lambda z: [float(np.interp(z, [q[0] for q in rings], [q[i] for q in rings])) for i in (1, 2, 3, 4)]      # noqa: E731
    over = lambda z: min(rings, key=lambda q: abs(q[0] - z))[5]        # noqa: E731
    # clots of fur, lying back; none where it is bald
    n = 0
    for i in range(19 if not dead else 9):
        z, a = -3.6 + 13.0 * ((i * .618) % 1), math.radians(rnd.uniform(-105, 105))
        if odd.get("bald") and math.sin(a) * odd["bald"] > .35 and -2 < z < 7:
            continue
        x0, y0, w, h = surf(z)
        S, C = math.sin(a), math.cos(a)
        L, up = rnd.uniform(1.5, 3.0), rnd.uniform(.35, .95)
        p = V3(x0 + w * S * .84, y0 + h * C * .90, z)
        d = V3(S, C, 0)
        T("clot%d" % n, me, over(z), [pt(*(p - d * .35), .85, .55), pt(*(p + d * up * .7 + V3(j(.3), 0, -L * .5)), .62, .42), pt(*(p + d * up * (1.0 if C > 0 else .5) + V3(j(.4), -.25, -L)), .12, .1)], up=[r(S), r(C), .05], loose=[0, .35])
        n += 1
    for i in range(3 if not dead else 1):                               # and what hangs under the belly and the throat
        z = (-1.0, 3.2, 8.4)[i] + j(.6)
        x0, y0, w, h = surf(z)
        T("drip%d" % i, me, over(z), [pt(j(.8), y0 - h * .85, z, .8, .6), pt(j(.8), y0 - h - .7, z - .5, .5, .4), pt(j(.8), y0 - h - 1.3, z - 1.0, .1, .1)], up=[0, 0, 1], loose=[0, .4])
    if odd.get("bald") or dead:                                         # the ribs show
        for g in ((odd.get("bald"),) if not dead else (1, -1)):
            for i, z in enumerate((.8, 2.3, 3.8, 5.3)):
                x0, y0, w, h = surf(z)
                T("rib%d%s" % (i, "" if not dead else "ab"[g < 0]), "bone" if dead and g > 0 else "skin", over(z), [pt(x0 + g * w * .62, y0 + h * .72, z + .3, .3), pt(x0 + g * w * 1.0, y0 + h * .1, z - .1, .36), pt(x0 + g * w * .92, y0 - h * .55, z + .3, .26)], up=[0, 0, 1])
    # the head
    hz, hy = (16.4, 1.0) if c == "k" else (11.0, .7)
    b, L = B("head"), {"a": 1.04, "b": .96, "d": 1.08, "g": .9, "k": 1.12, "x": 1.06}.get(c, 1.0)
    G = .86 if odd.get("gaunt") or dead else 1.0
    hd = lambda x, y, z: (x, hy + y, hz + z * L)                       # noqa: E731
    A("skull", me, b, [(hz + z * L, x, hy + y, w * G, h * G, *q) for z, x, y, w, h, *q in ((-1.4, 0, -.1, 1.75, 1.9), (1.2, 0, .2, 2.3, 2.05), (3.2, 0, -.05, 1.85, 1.65), (5.2, 0, -.55, 1.2, 1.15), (7.1, 0, -.95, .82, .8), (7.9, 0, -1.0, .5, .5))], c=.6 * s, top=.72, smooth=1)
    A("snout", "skin", b, [(hz + 7.3 * L, 0, hy - .85, .62, .55), (hz + 8.3 * L, 0, hy - .85, .42, .42)], c=.15 * s)
    A("maw", "maw", b, [(hz + 1.6 * L, 0, hy - 1.42, 1.2 * G, .3), (hz + 6.6 * L, 0, hy - 1.72, .5, .2)])
    A("chin", me, B("jaw"), [(hz + .6 * L, 0, hy - 1.75, 1.35 * G, .75), (hz + 3.6 * L, 0, hy - 2.1, .95 * G, .55), (hz + 6.2 * L, 0, hy - 2.1, .48, .34)], c=.25 * s, bot=.7)
    long = .95 if c in "adk" else .6
    for i, x in enumerate((.27, -.27)):
        crooked = j(.16)
        if not (c == "b" and i):
            T("tooth%d" % i, "tooth", b, [pt(*hd(x, -1.4, 7.25), .22, .2), pt(*hd(x + crooked, -2.1, 7.35), .2, .18), pt(*hd(x + crooked * 1.5, -1.7 - 1.35 * long, 7.0), .13, .07)], up=[0, 0, 1])
        T("ltooth%d" % i, "tooth", B("jaw"), [pt(*hd(x * .8, -1.95, 5.8), .2, .18), pt(*hd(x * .8 - crooked, -1.2, 6.4), .18, .15), pt(*hd(x * .8 - crooked, -.75, 6.4), .09, .06)], up=[0, 0, 1])
    for i, g in enumerate((1, -1)):
        q = "ab"[i]
        gone = odd.get("torn") == g
        if odd.get("noear") and g > 0:
            T("stub", "sore", b, [pt(*hd(1.4, 1.4, .3), .7, .3), pt(*hd(1.9, 2.0, .1), .45, .2)], up=[0, 0, 1])
        elif gone:                                                    # two rags of an ear
            T("ear%s" % q, "skin", b, [pt(*hd(g * 1.35, 1.2, .5), .75, .3), pt(*hd(g * 2.1, 2.3, .1), .85, .22), pt(*hd(g * 3.2, 2.9, -.3), .2, .1)], up=[0, 0, 1])
            T("rag%s" % q, "skin", b, [pt(*hd(g * 1.5, 2.0, .2), .4, .2), pt(*hd(g * 1.6, 3.3, -.1), .3, .14), pt(*hd(g * 1.9, 4.1, -.4), .06, .06)], up=[0, 0, 1])
        else:
            T("ear%s" % q, "skin", b, [pt(*hd(g * 1.35, 1.1, .5), .55, .32), pt(*hd(g * 2.2, 2.0, .0), .95, .24), pt(*hd(g * 2.9, 2.8, -.7), .85, .2), pt(*hd(g * 3.25, 3.2 + j(.4), -1.3), .25, .12)], up=[0, 0, 1])
        x, y, z = g * 1.72 * G, .55, 2.9
        blind = dead or odd.get("blind") and g > 0
        A("lid%s" % q, "sore" if blind else "socket", b, [(hz + (z - .70) * L, x * .95, hy + y + .05, .46, .52), (hz + (z + .66) * L, x * .86, hy + y - .10, .40, .40)], c=.2 * s)
        A("brow%s" % q, me, b, [(hz + (z - 1.3) * L, x * .74, hy + y + .50, .60, .30), (hz + (z + 1.0) * L, x * .74, hy + y + .34, .50, .24)])
        A("eye%s" % q, "blind" if blind else "eye", b, [(hz + (z - .34) * L, x * 1.02, hy + y - .06, .50, .30), (hz + (z + .30) * L, x * .98, hy + y - .10, .48, .28)], c=.14 * s)
        for i2, (y1, z1) in enumerate(((.5, -.4), (-.7, -1.0))):
            T("whisker%s%d" % (q, i2), "claw", b, [pt(*hd(g * .7, -.95, 6.3), .07), pt(*hd(g * 2.2, -.8 + y1 * .5, 6.2 + z1 * .4), .06), pt(*hd(g * 3.7 + j(.4), -1.2 + y1, 5.4 + z1), .03)])
    # the legs
    for n in FEET:
        g = 1 if n[1] == "l" else -1
        m = V3(g, 1, 1)
        fore, l0, l1, l2 = n[0] == "f", B(n + "0"), B(n + "1"), B(n + "2")
        if c + "_" + n + "1" not in H.at:
            l1 = l0
        if c + "_" + n + "2" not in H.at:
            l2 = l1
        a, e, w = [v * m for v in ((SHOULDER, ELBOW, WRIST) if fore else (HIP, KNEE, ANKLE))]
        up = "leg_" + n
        t = .74 if dead or odd.get("gaunt") else 1.0
        if fore:
            T(up, me, l0, [pt(*(a + V3(-g * .3, .8, .3)), 1.5 * t, 1.7 * t), pt(*(a * .5 + e * .5), 1.25 * t, 1.4 * t), pt(*e, .95 * t, 1.0 * t), pt(*(e * .45 + w * .55), .75 * t, .8 * t)], bones=[l0, l0, l1, l1], up=[0, 0, 1])
            T(up + "_wrist", "skin", l1, [pt(*(e * .5 + w * .5), .62 * t), pt(*w, .55, .5), pt(*(w + V3(0, -.55, .7)), .8, .35)], up=[0, 0, 1])
            f, y0, toes = w + V3(0, -.55, .6), -HIGH + .3, ((-.62, 1.7), (-.2, 2.2), (.24, 2.1), (.66, 1.6))
        else:
            T(up, me, l0, [pt(*(a + V3(-g * .5, .7, -1.0)), 1.8 * t, 2.5 * t), pt(*(a * .5 + e * .5 + V3(g * .1, -.1, 0)), 1.75 * t, 2.35 * t), pt(*(e + V3(0, 0, -.1)), 1.15 * t, 1.35 * t), pt(*(e * .5 + w * .5), .9 * t, .95 * t)], bones=[l0, l0, l1, l1], up=[0, 1, 0])
            T(up + "_shank", "skin", l1, [pt(*(e * .4 + w * .6), .72 * t), pt(*w, .58, .62)], up=[1, 0, 0])
            T(up + "_sole", "skin", l2, [pt(*(w + V3(0, .1, -.5)), .55, .6), pt(*(w + V3(0, -.75, .7)), .7, .42), pt(*(w + V3(0, -.9, 2.6)), .9, .32)])
            f, y0, toes = w + V3(0, -.9, 2.4), -HIGH + .3, ((-.75, 1.5), (-.26, 1.9), (.26, 1.9), (.75, 1.5))
        for i, (x, q) in enumerate(toes):
            if c in "ade" and i == 3 and n == "fr" or dead and i % 2:
                continue
            z1 = f[2] + q
            T("%s_toe%d" % (n, i), "skin", l2, [pt(f[0] + x * .8, f[1] - .05, f[2] - .2, .3, .26), pt(f[0] + x * 1.35, f[1] + .12, f[2] + q * .55, .25, .25), pt(f[0] + x * 1.7, y0 + .02, z1, .18, .18)])
            T("%s_nail%d" % (n, i), "claw", l2, [pt(f[0] + x * 1.68, y0 + .08, z1 - .1, .15, .16), pt(f[0] + x * 1.85, y0 - .22, z1 + .75, .03, .03)])
    # the tail, and the loop of it that is in the knot
    R = WHO[c][6] / s
    rows, bn = [pt(0, -.55, -3.6, 1.35, 1.2), pt(0, -.7, -5.0, 1.0, .95)], [c + "_hind"] * 2
    for i in range(4):
        rows.append(pt(0, -.9 - .1 * i, -7.4 - 2.9 * i, .88 - .07 * i))
        bn.append("%s_rope%d" % (c, i))
    x0, y0, z0 = 0, -1.2, -16.1
    m = 11
    turn = rnd.uniform(290, 345)
    for i in range(1, m + 1):
        a = math.radians(turn * i / m)
        w = lerp(.68, .16 if c not in "be" else .42, (i / m) ** 1.6)
        q = R * (1 - .22 * (i / m) ** 2)
        rows.append(pt(x0 + R - q * math.cos(a), y0 + (.9 * math.sin(a * 1.5) + 1.0 * i / m) * (1 if i % 2 else .7), z0 - q * math.sin(a), w))
        bn.append(c + "_rope3")
    T("rope", "rope", c + "_hind", rows, bones=bn)
    if odd.get("scar"):
        T("scar", "sore", B("ribs"), [pt(3.0, 2.8, 4.6, .3, .2), pt(3.75, 1.6, 2.6, .5, .25), pt(3.6, .2, 1.2, .2, .15)], up=[1, .3, 0])


def _crown(k, H):
    """Thin gilt over bad iron; it was trodden on: one side is flat, one point is gone and one leans in."""
    s, o = H.s["k"], H.at["crown"]
    R, n = 1.75, 9
    ring = []
    for i in range(n + 1):
        a = math.tau * i / n
        d = 1 - .22 * max(0.0, math.cos(a - 2.3)) ** 2
        ring.append((math.sin(a) * R * d, .16 * math.sin(2 * a + 1), math.cos(a) * R * d * .96))
    k.tube("crown_band", "crown", "crown", [[r(v) for v in o + V3(x, y + .1, z) * s] + [.17, .52] for x, y, z in ring], lopsided=True)
    k.tube("crown_rim", "crown", "crown", [[r(v) for v in o + V3(x * 1.05, y - .38, z * 1.05) * s] + [.24, .15] for x, y, z in ring], lopsided=True)
    for i in range(6):
        a = math.tau * (i + .25) / 6
        x, z = math.sin(a) * R, math.cos(a) * R * .96
        d = 1 - .22 * max(0.0, math.cos(a - 2.3)) ** 2
        h, lean = (2.6, 1.9, .5, 2.4, 2.2, 1.7)[i], (.06, .16, .0, -.75, .10, .34)[i]
        u = V3(math.sin(a), 0, math.cos(a))
        b = V3(x * d, .35, z * d)
        k.tube("crown_point%d" % i, "crown", "crown", [[r(v) for v in o + b * s] + [.62, .15], [r(v) for v in o + (b + u * lean * h * .5 + V3(0, h * .55, 0)) * s] + [.40, .13], [r(v) for v in o + (b + u * lean * h + V3(0, h * (1 - .3 * abs(lean)), 0)) * s] + [.09, .09]], up=[r(v) for v in u], lopsided=True)


def _colours(k, H):
    fur = ["f" + c for c in RATS]
    # each coat broken in its own tones, and none of them borrowed: from six metres one must be able to count them
    for who, dark, pale in (("ag", "umber", "ember_fur"), ("bef", "soot", "greasy"), ("cdk", "greasy", "ash"), ("x", "filth", "bleached")):
        mats = ["f" + c for c in who]
        k.tint(dark, .55, mats=mats, spots={"scale": 3.4, "min": .56, "seed": 5}, soft=1)
        k.tint(pale, .60, mats=mats, n=[0, 1, 0], nmin=.0, spots={"scale": 1.9, "min": .54, "seed": 8, "stretch": [1.4, 1.4, .6]})
        k.tint(dark, .60, mats=mats, spots={"scale": 1.2, "max": .22, "min": -1, "kind": "cells", "seed": 7, "stretch": [1.3, 1.3, .5]})
    k.tint("deep", .45, mats=fur, n=[0, -1, 0], nmin=.35)
    # mange: the skin comes through
    for c, seed in zip(RATS, (3, 11, 19, 27, 35, 43, 51, 59, 67)):
        k.tint("skin_deep", .8 if c in "cdkx" else .5, [c + "body", c + "skull", c + "leg_*"], mats=["f" + c], spots={"scale": 2.3, "min": .80 if c not in "xk" else .73, "seed": seed})
        k.tint("skin", .8 if c in "cdkx" else .45, [c + "body", c + "skull"], mats=["f" + c], spots={"scale": 2.3, "min": .84 if c not in "xk" else .77, "seed": seed})
    for c, g in (("c", 1), ("e", -1)):                                  # a whole flank of it
        o, s = H.o[c], H.s[c]
        ball = lambda q: {"at": [r(v) for v in o + V3(g * 4.0, .6, 3.0) * s], "r": [r(v * s * q) for v in (2.7, 3.2, 4.7)]}      # noqa: E731
        k.tint("skin_deep", 1, [c + "body"], ball=ball(1.0), soft=.5)
        k.tint("skin", 1, [c + "body"], ball=ball(.86), soft=1.2)
        k.tint("sore", .8, [c + "body"], ball=ball(.86), spots={"scale": 1.1, "min": .68, "seed": 9})
    o, s = H.o["x"], H.s["x"]
    k.tint("maw", 1, ["xbody"], ball={"at": [r(v) for v in o + V3(3.2, .2, 3.2) * s], "r": [r(v * s) for v in (2.4, 2.4, 3.6)]}, soft=.6)
    # the crowned one's face: grey, scabbed, and dark about the eyes
    o, s = H.at["k_head"], H.s["k"]
    k.tint("deep", .7, ["kskull", "kbrow*"], ball={"at": [r(v) for v in o + V3(0, .5, 3.4) * s], "r": [r(v * s) for v in (4, 1.5, 2.2)]}, soft=1.2)
    k.tint("sore", .75, ["kskull", "kchin"], spots={"scale": 1.2, "min": .74, "seed": 71})
    # skin, claws and ropes
    k.tint("skin_deep", .55, mats=["skin"], spots={"scale": 1.1, "min": .52, "seed": 12})
    k.tint("skin_pale", .45, mats=["skin"], n=[0, 1, 0], nmin=.2, spots={"scale": .9, "min": .56, "seed": 13})
    k.tint("filth", .7, ["*_toe*"] + [c + "leg_" + n + q for c in RATS for n in FEET for q in ("_wrist", "_sole", "_shank")] + [c + n + "_toe%d" % i for c in RATS for n in FEET for i in range(4)], spots={"scale": 1.2, "min": .5, "seed": 31})
    k.tint("raw_deep", .75, mats=["raw"], spots={"scale": 1.0, "min": .56, "seed": 61})
    k.tint("raw_deep", .85, mats=["raw"], ball={"at": [0, 8, 0], "r": [3.4, 3.1, 3.2]}, soft=.7)
    k.tint("raw_wet", .7, mats=["raw"], n=[0, 1, 0], nmin=.1, spots={"scale": .9, "min": .44, "seed": 62})
    k.tint("sore", .6, mats=["raw"], spots={"scale": 1.3, "min": .74, "seed": 63})
    k.tint("rope_deep", .75, mats=["rope"], spots={"scale": .8, "min": .56, "seed": 6})
    k.tint("filth", .7, mats=["rope"], spots={"scale": 2.1, "min": .60, "seed": 16})
    k.tint("rope_wet", .65, mats=["rope"], n=[0, 1, 0], nmin=.3, spots={"scale": 1.0, "min": .5, "seed": 26, "stretch": [1, 1, .5]})
    k.tint("sore", .5, mats=["rope"], spots={"scale": 1.4, "min": .74, "seed": 36})
    k.tint("skin_deep", .6, mats=["sore"], spots={"scale": .7, "min": .5, "seed": 46})
    k.tint("tooth_deep", .8, mats=["tooth"], spots={"scale": .5, "min": .56, "seed": 56})
    k.tint("deep", .6, mats=["filth"], spots={"scale": .8, "min": .5, "seed": 2})
    k.tint("straw", .6, mats=["filth"], spots={"scale": .5, "min": .74, "seed": 3})
    k.tint("filth", .6, mats=["straw", "bone"], spots={"scale": .6, "min": .55, "seed": 4})
    k.tint("crown_deep", .85, mats=["crown"], spots={"scale": .7, "min": .52, "seed": 15})
    k.tint("verdigris", .7, mats=["crown"], spots={"scale": .6, "min": .70, "seed": 25})


# ------------------------------------------------------------------ how it moves

EYES = (0, 24, 60)                                                     # where a man's face is, some way off


def _clips(k, H):
    R = H.rat
    knot = lambda x, y, z, p=0, w=0, q=0: (V3(x, y, z), rot([p, w, q]))      # noqa: E731

    def stand(t=0.0, look=1.0):
        """They hold each other up; `t` round the clock, and each has something of its own to do with it."""
        w = lambda q, a=1.0, n=1: a * math.sin(math.tau * (n * t + q))      # noqa: E731
        return dict(
            a=R("a", (7.2 + w(.1, .3), 5.5 + w(.2, .2), 8.2 + w(.0, .5)), 30, 2, 2, bend=(4, w(.3, 5) - 6, 0), look=(10 + w(.3, 9), 6, 60), jaw=6 + w(.1, 4, 2)),
            b=R("b", (-8.0, 4.8 + w(.6, .2), 7.2 + w(.4, .4)), -44, 0, -3, bend=(6, 10 + w(.8, 4), 0), look=(-14 + w(.6, 10), 5 + w(.6, 3), 50), jaw=9),
            c=R("c", (11.0 + w(.5, .5), 5.2, -1.4), 94, 0, 0, bend=(2, -14, 0), look=(46, 5 + w(.2, 4), 20 + w(.7, 9)), jaw=4),
            d=R("d", (-10.8 - w(.25, .5), 5.5 + w(.9, .2), -2.6), -104, 0, 3, bend=(3, 14, 0), look=(-46, 8 + w(.4, 3), 18 + w(.1, 9)), jaw=5 + w(.6, 4)),
            e=R("e", (-3.6, 4.9, -10.4 - w(.7, .5)), 188, 2, 0, bend=(4, w(.5, 9), 0), look=(-10 + w(.2, 8), 4, -60), jaw=4),
            f=R("f", (7.0, 10.4 + w(.35, .25), -4.0), 62, 4, 10, bend=(12, -14, 0), look=(30, 9 + w(.15, 2), 50), jaw=4, fore="hang", hind="hang"),
            g=R("g", (-6.0, 9.6 + w(.55, .3), -4.6), -42, -14, -12, bend=(-4, 10, 0), look=(-20 + w(.45, 6), 16, 60), jaw=8, fore="reach", hind="hang"),
            k=R("k", (0 + w(.0, .3), 8.0 + w(.1, .25), -6.4), w(.12, 2), -50, 0, bend=(-6, 0, w(.05, 2)), neck=(4 + w(.2, 2), 0, w(.3, 3)), look=EYES, tilt=w(.4, 4), jaw=5 + w(.2, 3), fore="claw", hind="tuck"),
            x=R("x", (9.6, 2.6, -14.0), 142, 0, 84, bend=(10, -14, 0), head=(16, -20, 14), jaw=24, fore="hang", hind="hang", lie=True),
            knot=knot(-.4, 9.4 + w(.3, .2), 5.0, 0, w(.2, 3), w(.4, 2)))
    s0 = stand()
    n = 10
    H.keys("stand", [(i / n, stand(i / n), 0, 1) for i in range(n)] + [(1, s0, 0, 1)], 5.6, once=False, near=.45)
    k.clips["stand"]["osc"] = [{"bone": c + "_ribs", "ch": "y", "amp": .28, "k": 2 + i % 3, "at": r(.13 * i, 2)} for i, c in enumerate("abcdefgk")]

    # ---- it goes: whoever is in front drags the rest after him, now the one, now the other; the last is hauled along backwards
    def gait(ph, stride, steps, duty, lift, surge, low):
        m = {}
        base = stand(ph)
        w = lambda q, a=1.0, n=1: a * math.sin(math.tau * (n * ph + q))      # noqa: E731
        L = stride * 16 / steps * duty
        own = dict(a=0, b=.5, c=.22, d=.70, e=.36)
        for c in RATS:
            q = dict(base[c])
            yaw = math.radians(q["e"][1])
            out = V3(math.sin(yaw), 0, math.cos(yaw))
            if c in WALK:
                pull = surge * math.sin(math.tau * (ph + own[c]))
                q["p"] = q["p"] + out * pull * (1.0 if c in "ab" else .6) + V3(0, low + .5 * abs(w(own[c], 1, steps)), 0)
                q["e"] = q["e"] + V3(w(own[c] + .1, 3, steps), w(own[c] + .3, 5), w(own[c], 3, steps))
                q["b"] = q["b"] + V3(w(own[c] + .4, 3, steps), w(own[c] + .55, 6), 0)
                q["h"] = q["h"] - V3(w(own[c] + .4, 3, steps), w(own[c] + .5, 6), 0)
                q["f"] = q["f"].copy()
                for i, at_ in enumerate((0, .5, .55, .05)):
                    s = (ph * steps + own[c] * 1.7 + at_) % 1
                    if s < duty:
                        q["f"][i] += V3(0, 0, L * (.5 - s / duty))
                    else:
                        u = (s - duty) / (1 - duty)
                        q["f"][i] += V3(0, lift * math.sin(math.pi * u), L * (pm.smooth(u) - .5))
            m[c] = q
        z = lambda lag: surge * (.55 * math.sin(math.tau * (ph - lag)) + .3 * math.sin(math.tau * (2 * ph - lag)))      # noqa: E731
        x = lambda lag: surge * .75 * math.sin(math.tau * (ph + .22 - lag))      # noqa: E731
        P, _ = base["knot"]
        m["knot"] = (P + V3(x(.10), low * .7 + w(.2, .4, 2), z(.10)), rot([w(.1, 6, 2), w(.0, 9), w(.3, 7)]))
        for c, lag, y in (("k", .20, .6), ("f", .16, .4), ("g", .24, .5)):
            m[c]["p"] = m[c]["p"] + V3(x(lag), low * .8 + w(lag, y, 2), z(lag))
            m[c]["e"] = m[c]["e"] + V3(w(-lag, 4, 2), w(.2 - lag, 5), w(.25 - lag, 7))
        m["k"]["n"] = m["k"]["n"] + V3(w(-.35, 5, 2), 0, w(-.12, -5))
        m["k"]["h"] = m["k"]["h"] - V3(w(-.35, 5, 2), 0, w(-.12, -5))
        m["x"] = R("x", (9.6 + x(.45), 2.6, -14.6 + z(.45)), 142 + w(.4, 9), 0, 84 + w(.7, 10), bend=(10, -14 + w(.2, 6), 0), head=(16 + w(.3, 6), -20, 14 + w(.5, 12)), jaw=24, fore="hang", hind="hang", lie=True)
        return m
    for name, cyc, stride, steps, duty, lift, surge, low, n in (("walk", 1.7, 1.05, 2, .62, 1.6, 1.7, -.2, 12), ("run", 1.15, 2.1, 3, .42, 2.2, 2.4, -.5, 15)):
        H.keys(name, [(i / n, gait(i / n % 1, stride, steps, duty, lift, surge, low), 0, 1) for i in range(n + 1)], cyc, once=False, near=.9)
        k.clips[name]["stride"] = stride

    # ---- PARRY: they climb upon each other, and whom they hold up is the crowned one
    gather = dict(
        a=R("a", (5.4, 5.0, 5.6), 30, -26, 0, look=(10, 16, 60), jaw=12, fore="claw"), b=R("b", (-4.4, 8.6, 5.0), -26, -34, 0, look=(-8, 24, 60), jaw=14, fore="claw", hind="hang"),
        c=R("c", (7.4, 5.0, -1.4), 98, -24, 0, look=(46, 16, 0), jaw=8, fore="claw"), d=R("d", (-7.4, 5.2, .0), -78, -24, 0, look=(-46, 16, 20), jaw=8, fore="claw"), e=R("e", (-2.4, 4.8, -7.6), 186, -24, 0, look=(-5, 16, -60), jaw=8, fore="claw"),
        f=R("f", (4.4, 13.0, -2.0), 70, -30, 4, look=(30, 24, 30), jaw=10, fore="claw", hind="hang"), g=R("g", (-4.4, 12.0, -4.0), -120, -30, 0, look=(-30, 24, -20), jaw=10, fore="claw", hind="hang"),
        k=R("k", (0, 14.0, -3.0), 0, -58, 0, bend=(-4, 0, 0), neck=(8, 0, 0), look=EYES, jaw=20, fore="claw", hind="tuck"), x=R("x", (9.4, 6.0, -10.6), 140, 30, 60, bend=(10, -14, 0), head=(16, -20, 14), jaw=24, fore="hang", hind="hang"), knot=knot(0, 10.6, -.4, 0, 20, 0))

    def tower(up=0.0, back=0.0, sway=0.0):
        z = lambda y: -back * y / 40                                   # noqa: E731
        return dict(
            a=R("a", (4.2, 5.2, 4.4 + z(5)), 32, -72, 0, bend=(-4, 0, 0), look=(26, 13, 50), jaw=24, fore="claw"), d=R("d", (-4.8, 5.4, 3.4 + z(5)), -50, -72, 0, bend=(-4, 0, 0), look=(-34, 14, 36), jaw=20, fore="claw"),
            c=R("c", (5.2, 5.0, -2.6 + z(5)), 112, -70, 0, bend=(-4, 0, 0), look=(50, 12, -20), jaw=14, fore="claw"), e=R("e", (-2.4, 4.8, -5.4 + z(5)), 196, -72, 0, bend=(-4, 0, 0), look=(-14, 14, -50), jaw=14, fore="claw"),
            b=R("b", (-.4 + sway, 16.6 + up * .4, 4.2 + z(16)), -10, -64, -8, bend=(-6, 6, 0), look=(-4, 16, 60), jaw=30, fore="claw", hind="hang"), f=R("f", (4.0 + sway, 16.8 + up * .4, -1.4 + z(16)), 84, -62, 14, bend=(-6, 8, 0), look=(50, 24, 14), jaw=20, fore="claw", hind="hang"),
            g=R("g", (-3.8 + sway, 17.6 + up * .4, -2.6 + z(16)), -104, -58, -16, bend=(-6, -8, 0), look=(-50, 20, 0), jaw=20, fore="claw", hind="hang"),
            k=R("k", (sway, 25.4 + up, -2.6 + z(26)), 0, -74 - back, 4, bend=(6, 0, 0), neck=(20, 0, -8), look=(0, 16, 50), tilt=6, jaw=34, fore="claw", hind="hang"),
            x=R("x", (10.6, 15.0, -6.4 + z(14)), 124, 78, 20, bend=(6, -10, 0), head=(-10, -16, 14), jaw=30, fore="hang", hind="hang"), knot=knot(sway * .5, 14.8 + up * .4, -.6 + z(14), 0, 40, 0))
    high, high1 = tower(), tower(1.2, 5.0)
    H.keys("rear", [(0, s0), (.30, gather), (.62, high), (.80, tower(.2, .5, .8), 0), (1, high1, .3)], 1.35)
    lean = dict(
        a=R("a", (6.4, 4.8, 7.0), 30, -30, 0, look=(20, 6, 60), jaw=20), d=R("d", (-7.4, 4.8, 6.0), -46, -30, 0, look=(-30, 6, 50), jaw=20), c=R("c", (7.4, 4.8, -1.0), 96, -20, 0, look=(50, 6, 0), jaw=10), e=R("e", (-2.4, 4.6, -5.0), 188, -10, 0, look=(-10, 5, -60), jaw=8),
        b=R("b", (-2.4, 17.6, 12.0), -8, -20, 0, look=(-4, 6, 60), jaw=40, fore="reach", hind="hang"), f=R("f", (4.6, 15.0, 7.0), 44, -26, 0, look=(30, 8, 50), jaw=20, fore="reach", hind="hang"), g=R("g", (-4.6, 14.0, 4.0), -70, -30, 0, look=(-30, 8, 30), jaw=20, fore="reach", hind="hang"),
        k=R("k", (0, 25.0, 10.6), 0, -34, 0, bend=(8, 0, 0), neck=(10, 0, 0), look=(0, 8, 60), jaw=46, fore="reach", hind="hang"), x=R("x", (10.6, 9.0, -8.0), 130, 60, 40, bend=(6, -10, 0), head=(-10, -16, 14), jaw=30, fore="hang", hind="hang"), knot=knot(0, 12.0, 3.4, 20, 40, 0))
    down = dict(
        k=R("k", (-.4, 5.6, 19.0), 0, 6, 0, bend=(-6, 0, 0), neck=(-4, 0, 0), look=(0, 5, 70), jaw=10, fore="stand", hind="hang", wide=1.5), b=R("b", (-9.4, 4.0, 18.0), -20, 4, -6, bend=(-4, 0, 0), look=(-20, 4, 70), jaw=16, wide=1.6), g=R("g", (8.4, 3.6, 17.0), 22, 4, 6, bend=(-4, 0, 0), look=(22, 4, 70), jaw=16, wide=1.6),
        f=R("f", (9.0, 9.8, 8.0), 34, 10, 10, look=(30, 5, 70), jaw=12, fore="reach", hind="hang"), a=R("a", (10.6, 4.2, 7.6), 46, 4, 0, look=(36, 4, 40), jaw=10, wide=1.4), d=R("d", (-11.0, 4.2, 6.0), -58, 4, 0, look=(-40, 4, 30), jaw=10, wide=1.4),
        c=R("c", (10.0, 5.0, -4.4), 112, -6, 0, look=(50, 8, -20), jaw=6), e=R("e", (-3.0, 4.8, -7.0), 190, -6, 0, look=(-10, 8, -60), jaw=6), x=R("x", (7.4, 3.0, -14.0), 150, 0, 96, bend=(10, -14, 0), head=(16, -20, 14), jaw=24, fore="hang", hind="hang", lie=True), knot=knot(-1.0, 11.2, 7.0, 40, 40, 0))
    H.keys("strike", [(0, high1), (.28, lean, 0, 3), (LAND, down, 0, 4), (.76, down), (1, s0, .6)], .95)

    # ---- NO PARRY: flat, and wide: each as far from the others as its tail lets it, chins on the floor; the heads at the ends come up
    def flat(out=0.0, y=0.0, lag=0.0, bank=0.0, jaw=14, feet="stand"):
        def one(c, ang, rad, up=-10, dy=0.0, bend=0):
            a = math.radians(ang)
            u = V3(math.sin(a), 0, math.cos(a))
            p = u * (rad + out) + V3(0, 3.5 + y + dy, 0)
            v = V3(math.sin(a - math.radians(lag)), 0, math.cos(a - math.radians(lag)))
            return R(c, p, ang - lag, 0, bank, bend=(up, -lag * .3, 0), look=p + v * 60 + V3(0, 8, 0), jaw=jaw, fore=feet, hind=feet, wide=1.5)
        return dict(a=one("a", 32, 15.5, -10), b=one("b", -30, 16), c=one("c", 86, 19.5, -30, .6), d=one("d", -88, 19, -30, .6), e=one("e", 176, 15), f=one("f", 128, 14, -12), g=one("g", -132, 16, -10),
                    k=R("k", (0, 5.4 + y * .4, -9.4), 0, 4, 0, bend=(-6, 0, 0), neck=(-14, 0, 0), look=EYES, jaw=20, fore="stand", hind="tuck", wide=1.4), x=R("x", V3(6.6, 2.6, -16.0) + V3(.35, 0, -.9) * out, 152 - lag, 0, 84, bend=(10, -14, 0), head=(16, -20, 14), jaw=24, fore="hang", hind="hang", lie=True), knot=knot(0, 6.0 + y * .4, 9.0, 0, 10, 0))
    wide = flat()
    wide1 = dict(flat(1.0, -.4, 4, 0, 26), spin=-16.0)
    H.keys("rear2", [(0, s0), (.30, flat(-5.0, .8)), (.58, wide), (.80, wide), (1, wide1, .4)], 1.25)
    whirl = lambda deg, q=1.0: dict(flat(3.0 * q, 3.6 * q, 30 * q, -16 * q, 30, "hang"), spin=float(deg))      # noqa: E731
    H.keys("strike2", [(0, wide1), (.20, whirl(44, .8), 0, 3), (LAND, whirl(214), 0, 5), (.74, whirl(330, .7), 0, 3), (.86, dict(flat(-4.0, .8), spin=360.0), 0, 2), (1, dict(s0, spin=360.0), .4)], 1.1, near=1.8)

    # ---- the plain blow: the two in front are drawn back into the heap, and thrown
    cock = dict(s0, a=R("a", (4.4, 9.0, 1.0), 12, -30, 0, bend=(12, 0, 0), look=(4, 14, 60), jaw=16, fore="claw", hind="tuck"), b=R("b", (-5.0, 9.4, .4), -12, -32, 0, bend=(12, 0, 0), look=(-4, 14, 60), jaw=18, fore="claw", hind="tuck"),
                c=R("c", (10.4, 4.6, -2.4), 104, 0, 0, bend=(2, -10, 0), look=(46, 5, 0), jaw=8, wide=1.2), d=R("d", (-10.4, 4.8, -3.6), -112, 0, 0, bend=(2, 10, 0), look=(-46, 5, 0), jaw=8, wide=1.2), e=R("e", (-3.4, 4.2, -12.0), 188, 4, 0, look=(-10, 4, -60), jaw=12, wide=1.3),
                f=R("f", (7.6, 10.4, -6.0), 74, 0, 12, look=(30, 12, 50), jaw=6, fore="hang", hind="hang"), g=R("g", (-7.0, 9.4, -6.4), -60, -10, -14, look=(-20, 14, 60), jaw=8, fore="reach", hind="hang"),
                k=R("k", (0, 9.4, -8.6), 0, -60, 0, bend=(-14, 0, 0), neck=(-2, 0, 0), look=EYES, jaw=12, fore="claw", hind="tuck"), knot=knot(-.4, 14.0, 1.0, -30, 0, 0))
    thrown = lambda z, y: dict(cock, a=R("a", (8.0, 9.0 + y, 22.0 + z), 6, 2 - y, 6, bend=(-6, 0, 0), look=(3, 14, 90), jaw=44, fore="reach", hind="reach"), b=R("b", (-8.0, 10.4 + y, 23.0 + z), -5, 0 - y, -6, bend=(-6, 0, 0), look=(-3, 16, 90), jaw=46, fore="reach", hind="reach"),      # noqa: E731
                               k=R("k", (0, 8.0, -4.4), 0, -40, 0, bend=(4, 0, 0), neck=(16, 0, 0), look=(0, 16, 60), jaw=30, fore="reach", hind="tuck"), knot=knot(0, 10.4, 7.0, 26, 0, 0))
    H.keys("blow", [(0, s0), (.32, cock), (.5, cock), (.5 + LAND / 2 - .11, thrown(-9, 3), 0, 3), (.5 + LAND / 2, thrown(0, 0), 0, 3), (.86, thrown(-3, -2.4), 0, 2), (1, s0, .3)], 1.25)

    # ---- struck: it goes through all nine
    flinch = {c: dict(s0[c], p=s0[c]["p"] + V3(0, -1.0, -2.0), h=s0[c]["h"] + V3(-20, 26 * (-1) ** i, 16 * (-1) ** i), j=V3(26.0)) for i, c in enumerate(RATS) if c != "x"}
    H.keys("hurt", [(0, s0), (.34, dict(s0, **dict(flinch, k=R("k", (-.6, 7.8, -8.4), 6, -58, 8, bend=(-16, 0, 0), neck=(-10, 0, 8), look=(24, 26, 50), tilt=20, jaw=34, fore="claw", hind="tuck"), knot=knot(0, 8.0, -1.6, -20, 0, 8))), 0, 3), (1, s0)], .45)

    # ---- staggered: they have let go of one another; the crowned one hangs down in front, and the knot lies bare
    burst = dict(s0, **{c: dict(s0[c], p=s0[c]["p"] + V3(math.sin(math.radians(s0[c]["e"][1])), .1, math.cos(math.radians(s0[c]["e"][1]))) * 3.2, h=s0[c]["h"] + V3(-26, 0, 10), j=V3(34.0)) for c in WALK},
                 k=R("k", (0, 10.4, -7.0), 0, -72, 0, bend=(-14, 0, 0), neck=(-14, 0, 0), look=(4, 40, 40), jaw=40, fore="claw", hind="tuck"))
    slack = lambda q: dict(                                            # noqa: E731
        k=R("k", (-5.4, 7.4, -1.6), -14, 16, 10, bend=(22, 4, 0), neck=(14, 0, 0), head=(-14 + q, 8, 26), jaw=22, fore="hang", hind="hang"), a=R("a", (15.0, 4.0, 9.4), 58, 0, 164, bend=(-10, 10, 0), head=(-20, 14 + q, 0), jaw=26, fore="hang", hind="hang", lie=True),
        b=R("b", (-13.0, 2.8, 9.0), -46, 0, -6, bend=(4, 16, 0), head=(6, 10 - q, -14), jaw=14, wide=1.7), c=R("c", (15.0, 2.8, -4.0), 104, 0, 8, bend=(6, -12, 0), head=(8, -8, 10 + q), jaw=12, wide=1.6), d=R("d", (-16.0, 3.4, -4.0), -110, 0, -88, bend=(6, 16, 0), head=(-10, 18, 0), jaw=26, fore="hang", hind="hang", lie=True),
        e=R("e", (-5.0, 3.2, -14.6), 192, 0, 0, head=(12, q, 0), jaw=10, wide=1.6), f=R("f", (8.6, 5.0, -12.0), 126, 14, 60, bend=(10, -10, 0), head=(10, 0, 10), jaw=20, fore="hang", hind="hang"), g=R("g", (-7.0, 6.4, -6.0), -72, 14, -34, bend=(8, 10, 0), head=(16, q, 0), jaw=12, fore="hang", hind="hang"),
        x=R("x", (4.0, 2.6, -17.0), 156, 0, 84, bend=(10, -14, 0), head=(16, -20, 14), jaw=24, fore="hang", hind="hang", lie=True), knot=knot(1.6, 8.0, 3.4, 10, q, 0))
    H.keys("reel", [(0, s0), (.12, burst, .4), (.34, slack(0)), (.54, slack(9)), (.74, slack(-2)), (1, s0)], 2.1)

    # ---- at rest: a heap of sleepers, one through the other. The dead one is no different then
    def sleep(up=()):
        """Backs outward, snouts in under the next one's flank: a heap of fur, and no eye in it but half of the crowned one's."""
        def one(c, x, z, yaw, curl, roll=0, y=None, down=48, **kw):
            q = dict(bend=(12, curl * 1.25, 0), head=(down, curl * 1.3, 0), jaw=1, wide=.85, lie=y is None)
            if c in up:                                                # its head comes out of the heap, over its shoulder, and looks
                q.update(bend=(-10, -curl * .6, 0), look=EYES, head=None, jaw=3)
            return R(c, (x, y or 0, z), yaw, 0, roll, **dict(q, **kw))
        return dict(a=one("a", 7.6, 7.0, 128, 46, 10), b=one("b", -4.4, 9.6, 66, 42, 8), c=one("c", 10.6, -4.4, 196, 44, 10), d=one("d", -10.6, 2.6, 8, 44, -8), e=one("e", -5.6, -9.4, -70, 58, -8), x=one("x", 5.6, -13.0, -96, 30, 84, bend=(42, 0, 0), head=(62, 0, 0), jaw=24, fore="hang", hind="hang"),
                    f=one("f", 5.0, -3.4, 60, -40, 8, y=8.0, down=60, fore="hang", hind="hang"), g=one("g", -5.0, -2.6, -160, -40, -8, y=7.6, down=66, fore="hang", hind="hang"),
                    k=R("k", (-1.6, 9.6, -2.0), 24, 0, 0, bend=(4, 22, 0), neck=(8, 22, 0), **(dict(look=EYES, jaw=4) if "k" in up else dict(head=(18, 16, 0), jaw=1)), fore="tuck", hind="tuck"), knot=knot(0, 4.8, 0, 0, 0, 0))
    asleep = sleep()
    H.keys("rest", [(0, asleep), (1, asleep)], 7.2, once=False)
    k.clips["rest"]["osc"] = [{"bone": c + "_ribs", "ch": "y", "amp": .62, "k": (2, 3, 2, 3, 4, 2, 5, 3)[i], "at": r((.13 + .37 * i) % 1, 2)} for i, c in enumerate("abcdefgk")]

    # ---- seen: one wakes, and wakes the next; each wants to get away from you by itself, and they find out again that they cannot
    def pull(q, up=0.0):
        m = {}
        for c in WALK:
            b = s0[c]
            yaw = b["e"][1] + 10 * q
            u = V3(math.sin(math.radians(yaw)), 0, math.cos(math.radians(yaw)))
            p = V3(b["p"][0], 0, b["p"][2]) * 1.0 + u * 5.0 + V3(0, 4.0 * H.s[c] / .9, 0)
            m[c] = R(c, p, yaw, 4, 5 * q, bend=(4, 10 * q, 0), look=p + u * 60 + V3(0, -6 + 8 * (c in "bd"), 0), jaw=20, wide=1.35)
        return dict(s0, **m, k=R("k", (q, 8.2, -5.0), 8 * q, -30, 6 * q, bend=(4, 0, 0), neck=(6, 0, 8 * q), look=EYES, tilt=12 * q, jaw=16, fore="claw", hind="tuck"), f=R("f", (6.6, 9.4, -4.4), 78, 6, 12, look=(40, 8, 0), jaw=12, fore="reach", hind="hang"), g=R("g", (-6.4, 9.0, -5.0), -70, 0, -12, look=(-40, 10, 0), jaw=12, fore="reach", hind="hang"), knot=knot(q, 7.6, -.6, 0, 14 * q, 0))

    def all_look(y=0.0):
        m = {}
        for c, at_, yaw in (("a", (7.2, 5.5, 8.2), 26), ("b", (-8.0, 4.8, 7.2), -34), ("c", (11.0, 5.4, -.4), 66), ("d", (-10.8, 5.6, -1.6), -70), ("e", (-3.6, 5.2, -10.4), 170)):
            m[c] = R(c, at_, yaw, 0, 0, bend=(-4, -.4 * yaw if c != "e" else 24, 0), look=EYES if c != "e" else (40, 14, 20), jaw=2)
        return dict(s0, **m, f=R("f", (7.0, 10.6, -4.0), 44, 0, 10, bend=(-4, -14, 0), look=EYES, jaw=2, fore="hang", hind="hang"), g=R("g", (-6.0, 9.8, -4.6), -36, -14, -10, bend=(-6, 12, 0), look=EYES, jaw=2, fore="reach", hind="hang"),
                    k=R("k", (0, 8.4 + y, -5.4), 0, -58, 0, bend=(-6, 0, 0), neck=(4, 0, 0), look=EYES, jaw=3, fore="claw", hind="tuck"))
    H.keys("signature", [(0, asleep), (.08, asleep), (.14, sleep("b"), 0), (.20, sleep("bd"), 0, 3), (.26, sleep("bda"), 0, 3), (.31, sleep("bdagf"), .6, 3), (.40, sleep("gbdafcek"), .6), (.53, pull(1)), (.63, pull(-1)), (.76, all_look(2.6)), (.90, all_look(2.6)), (1, s0)], 4.0, near=1.9)
    H.keys("notice", [(0, s0), (.34, all_look(1.2), .8), (.74, all_look(1.2)), (1, s0)], 1.5)
    _the_end(k, H, s0, pull, knot)
    for q in (("rear", "strike"), ("rear2", "strike2"), ("stand",), ("walk",), ("run",), ("blow",), ("hurt",), ("reel",), ("rest",), ("signature",), ("notice",), ("dead",)):
        H.once_said(*q)


def _the_end(k, H, s0, pull, knot):
    """They pull once more, and this time it gives: the knot has held only as long as they did. One after the other falls away
    from it and lies still. The crown rolls off; the smallest of them takes it and runs, a few metres, as far as it can."""
    R = H.rat

    def lies(c, x, z, yaw, roll, kink=30, bend=(8, 12, 0), head=(4, 10, 0), jaw=16, away=8.5, **kw):
        a = math.radians(yaw)
        s = H.s[c]
        b = V3(x, 0, z) - V3(math.sin(a), 0, math.cos(a)) * (4.7 * s + away)
        return R(c, (x, 0, z), yaw, 0, roll, bend=bend, head=head, jaw=jaw, lie=True, tail=(b[0], 1.0, b[2], yaw + kink), **dict(dict(fore="hang", hind="hang"), **kw))
    A = dict(pull(1), k=R("k", (0, 9.8, -5.4), 0, -66, 0, bend=(-10, 0, 0), neck=(0, 0, 0), look=(0, 34, 50), jaw=40, fore="claw", hind="tuck"))
    B = dict(pull(-1), k=R("k", (-1, 9.0, -5.0), -8, -50, -8, bend=(0, 0, 0), neck=(14, 0, -10), look=(-10, 10, 60), tilt=-20, jaw=26, fore="claw", hind="tuck"))
    sink = lambda y, z=0.0, w=0: knot(0, y, z, 0, w, 0)                 # noqa: E731
    C = dict(B, d=lies("d", -27.0, 3.0, -100, -92), knot=sink(7.4))
    D = dict(C, c=lies("c", 28.0, -7.0, 112, 84, bend=(8, -14, 0), head=(4, -16, 0)), f=lies("f", 15.0, -22.0, 128, 70, away=7), knot=sink(6.6, 0, 20))
    E = dict(D, e=lies("e", -10.0, -25.0, 206, -86), a=lies("a", 18.0, 15.0, 44, 100, kink=-40, bend=(-6, -10, 0), head=(-14, -12, 0)), x=lies("x", 3.0, -20.0, 160, 84, bend=(10, -14, 0), head=(16, -20, 14), jaw=24), knot=sink(5.6, 0, 40),
             k=R("k", (0, 7.0, -4.0), 0, -30, 6, bend=(6, 0, 0), neck=(16, 0, 6), look=(4, 4, 50), tilt=16, jaw=16, fore="hang", hind="tuck"), g=R("g", (-7.0, 6.4, -4.0), -50, 0, 0, look=(-20, 4, 60), jaw=8))
    lie_k = lies("k", -2.0, -1.0, 6, 78, bend=(6, -10, 0), jaw=14, away=7)
    lie_k["n"], lie_k["h"] = V3(6, -14, 0), V3(-6, -12, 0)
    F = dict(E, b=lies("b", -17.0, 17.0, -36, -84), k=lie_k, knot=sink(2.6, -8.0, 60), g=R("g", (-13.0, 4.3, -5.0), 40, 0, 0, look=(5, 2, 24), jaw=4, tail=(-20.0, 1.0, -15.0, 60)))
    skin = H.skin["crown"]
    on_floor = lambda x, z, e: (V3(x, .06 - float((skin @ rot(e).T)[:, 1].min()), z), rot(e))      # noqa: E731
    P0, R0 = on_floor(4.0, 21.0, (78, 60, 0))
    P1, R1 = on_floor(6.4, 23.6, (0, 150, 0))
    down = dict(F, crown=(1.0, P0, R0))
    still = dict(F, crown=(1.0, P1, R1))
    near = dict(still, g=R("g", (-.6, 4.2, 14.6), 38, 0, 0, bend=(8, 0, 0), look=(6.0, 1, 23), jaw=8, tail=(-9.0, 1.0, 4.0, 40)))
    took = dict(near, g=R("g", (-.6, 4.2, 14.6), 38, -6, 0, bend=(-10, 0, 0), look=(20, 8, 40), jaw=16, tail=(-9.0, 1.0, 4.0, 40)))
    way = [(-.6, 14.6), (3.4, 20.0), (8.6, 27.0), (12.0, 33.0), (11.0, 38.6), (6.0, 40.8), (1.6, 40.0)]      # out between the dead, and round: it does not get far
    gx, gz, gy = way[-1] + (260.0,)

    def path(u):
        P = [np.array(p) for p in way]
        P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
        i = min(int(u * (len(way) - 1)), len(way) - 2)
        a, b, c, d = P[i:i + 4]
        q = u * (len(way) - 1) - i
        return .5 * (2 * b + (c - a) * q + (2 * a - 5 * b + 4 * c - d) * q * q + (3 * b - a - 3 * c + d) * q ** 3)
    ax, az = math.sin(math.radians(gy)), math.cos(math.radians(gy))
    there = dict(took, g=R("g", (gx, 4.2, gz), gy, 0, 0, bend=(-6, 0, 0), look=(gx + ax * 40, 8, gz + az * 40), jaw=16, tail=(gx - ax * 11.5, 1.0, gz - az * 11.5, gy + 10)))
    P2, R2 = on_floor(gx + ax * 15.2, gz + az * 15.2, (0, 200, 0))
    laid = dict(there, crown=(1.0, P2, R2), g=R("g", (gx, 3.6, gz), gy, 0, 0, bend=(14, 0, 0), look=(gx + ax * 15, 0, gz + az * 15), jaw=12, tail=(gx - ax * 11.5, 1.0, gz - az * 11.5, gy + 10)))
    curl = R("g", (gx - .6, 0, gz + .4), gy - 26, 0, 30, bend=(10, 26, 0), head=(12, 24, 0), jaw=1, lie=True, wide=.9, tail=(gx - ax * 11 + 2, 1.0, gz - az * 11, gy + 50))
    end = dict(laid, g=curl)
    t0, t1 = .69, .83                                                 # it runs

    def over(t, m):
        if .645 < t < t1 + .02:                                        # the crown is between its teeth
            q = dict(m["g"])
            if t0 < t < t1:
                u = (t - t0) / (t1 - t0)
                n = 3.5
                v = u * u * (3 - 2 * u) * .5 + u * .5
                p, d = path(v), path(min(1, v + .02)) - path(max(0, v - .02))
                yaw = math.degrees(math.atan2(d[0], d[1]))
                yaw = 38 + ((yaw - 38 + 180) % 360 - 180) if u < .5 else yaw % 360
                hop = math.sin(math.tau * n * u)
                g = R("g", V3(p[0], 4.2, p[1]) + V3(0, .5 + .9 * abs(math.sin(math.pi * n * u)), 0), yaw, 9 * hop, 0, bend=(-9 * hop - 4, 0, 0), jaw=16)
                a = math.radians(yaw)
                for i, c in enumerate((0, .08, .5, .58)):
                    s = math.tau * (n * u + c)
                    g["f"][i] += V3(math.sin(a), 0, math.cos(a)) * 3.6 * math.cos(s) + V3(0, 1.7 * max(0.0, -math.sin(s)), 0)
                b0 = path(max(0, v - .22)) if v > .22 else V3(p[0] - math.sin(a) * 11.5, p[1] - math.cos(a) * 11.5)
                far = V3(b0[0], 0, b0[1])
                q = dict(q, p=g["p"], e=g["e"], b=g["b"], f=g["f"], tw=V3(0.0), tp=V3(far[0], 1.4, far[2]), tR=rot([0, yaw + 12 * hop, 0]))
                m = dict(m, g=q)
            F = H.trunk("g", q)
            P, Q = F["g_head"]
            w = pm.smooth((t - .645) / .025) if t < .67 else 1.0
            to, turn = P + Q @ V3(.3, -1.6, 7.4), Q @ rot([-40, 0, 24])
            low = float((skin @ turn.T)[:, 1].min()) + to[1]
            to = to + V3(0, max(0.0, .1 - low), 0)
            if t > t1:
                w = 1 - pm.smooth((t - t1) / .02)
            c = m["crown"]
            m = dict(m, crown=(1.0, c[1] + (to - c[1]) * w, falls.between(c[2], turn, w)))
        return m
    H.keys("dead", [(0, s0), (.06, A, .5), (.13, B, .5), (.20, C, .3), (.29, D, .5), (.39, E, .5), (.49, F, .6), (.53, down, 0, 3), (.56, still, 0, 3), (.62, near, 0, 4), (.65, near), (t0, took, 0, 3), (t1, there, 0, 14), (.89, laid, 0, 4), (.95, end, 0), (1, end)], 7.6, near=2.0, over=over)
    k.extra["falls"] = [[.20, .5, .2], [.29, .5, -.4], [.39, .6, .6], [.48, 1.0, .3]]
    t = k.extra["trophy"]                                              # falls.py writes this for those with a neck or legs to fall by
    t["at"] = [r(x / 16) for x in P2 + R2 @ (np.array(t.pop("on"), float) - H.at["crown"])]
    t["low"] = r(float((skin @ R2.T)[:, 1].min() + P2[1]) / 16)
