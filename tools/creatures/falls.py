"""How things die: the `dead` clip of every body that leaves one, made from what holds it up.

A death is a few tracks in time (what gives way, when, and whether it drops or is let down) sampled into close keys, and
at every key the body is held to the ground: it drops until something of it touches, a neck or a tail lies along the floor
joint by joint, an arm or a wing is never under it. Nothing ends on straight legs, and it lies where it fell.

    long bodies   the neck and head go first, a wave runs back through the coils, the tail is last
    four legs     the forelegs give, the chest strikes, the haunches follow, the neck comes down in an arc; then it rolls
                  onto its flank with its legs drawn up, or, if it is winged, great or low, lies on its breast with the legs
                  bent under it, one wing half open over the ground and the other folded
    two legs      to its knees and over onto its side, or backwards with a knee up

`falls` in the species file says when it strikes the ground, how hard and how far before its middle: [[t, much, ahead]],
for the dust, the shake and the sound (MonsterPresence).

    python -I -B tools/creatures/falls.py wolf deer ...     rewrites the death of the hand-corrected farm and forest animals
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np                                                   # noqa: E402

import monster_kit as mk                                              # noqa: E402
import pymodel as pm                                                 # noqa: E402

N = 25                                                               # keys: as close as the crowd's own samples need
FARM = ("boar", "cow", "deer", "dog", "fox", "goat", "pig", "sheep", "stag", "wolf", "cat")


def at(track, t):
    """[(t, value, how)] : `in` drops (faster and faster), `out` is let down, `soft` both, `hold` stays till then."""
    if t <= track[0][0]:
        return track[0][1]
    for a, b in zip(track, track[1:]):
        if t <= b[0]:
            u = (t - a[0]) / max(1e-6, b[0] - a[0])
            how = b[2] if len(b) > 2 else "soft"
            u = {"in": u * u, "out": 1 - (1 - u) ** 2, "soft": u * u * (3 - 2 * u), "hold": 0.0 if u < 1 else 1.0}[how]
            return a[1] + (b[1] - a[1]) * u
    return track[-1][1]


def rot(e):
    return pm.euler([math.radians(x) for x in e[:3]])


def eul(R, near=(0, 0, 0)):
    """The Euler angles (degrees, the kit's order) of a rotation, the set of them that lies nearest `near`."""
    ex = math.asin(max(-1, min(1, -R[1, 2])))
    ey, ez = math.atan2(R[0, 2], R[2, 2]), math.atan2(R[1, 0], R[1, 1])
    best = None
    for a in ((ex, ey, ez), (math.pi - ex, ey + math.pi, ez + math.pi)):
        d = [math.degrees(x) for x in a]
        d = [x - 360 * round((x - n) / 360) for x, n in zip(d, near)]
        q = sum(abs(x - n) for x, n in zip(d, near))
        if best is None or q < best[0]:
            best = (q, d)
    return best[1]


def between(a, b, u):
    """Part of the way from one rotation to another, by the shortest turn."""
    R = a.T @ b
    w = math.acos(max(-1, min(1, (np.trace(R) - 1) / 2)))
    if w < 1e-4:
        return b
    ax = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]])
    if np.linalg.norm(ax) < 1e-6:
        return a if u < .5 else b
    return a @ pm.rot_axis(ax / np.linalg.norm(ax), w * u)


class Fall:
    def __init__(self, spec):
        self.spec = dict(spec, clips=dict(spec["clips"]))
        self.g = mk._Ground(self.spec)
        g = self.g
        self.names, self.size = g.names, spec.get("size", 1.0)
        self.has = set(g.names)
        self.y = {n: float(g.mo.bones[i][2][1]) for i, n in enumerate(g.names)}
        self.legs = {q["name"]: q for q in g.mo.legs}
        c = spec["clips"].get("stand", {})
        self.stand = {n: self._six(v) for n, v in c.get("pose", {}).items()}
        self.keys, self.falls = [], []
        self.y = {n: float(g.mo.bones[i][2][1]) for i, n in enumerate(g.names)}
        self.legs = {q["name"]: q for q in g.mo.legs}
        c = spec["clips"].get("stand", {})
        self.stand = {n: self._six(v) for n, v in c.get("pose", {}).items()}
        self.keys, self.falls = [], []
        self.long = [float(np.ptp(g.v[g.b == i][:, 2])) if (g.b == i).any() else 0.0 for i in range(len(g.names))]
        self.high = float(np.percentile(g.v[:, 1], 99.5))
        self.sink = .028 * max(1.0, self.high / 1.4)                  # a big one presses deeper (as floor_check allows)
        kids = {}
        for i, p in enumerate(g.mo.par):
            kids.setdefault(p, []).append(i)
        self.kids = kids
        self.spec["clips"]["_f"] = {}
        M = self.M({"pose": self.stand})
        self.at = np.einsum("nij,nj->ni", M[g.b][:, :, :3], g.v) + M[g.b][:, :, 3]       # every point as it stands, metres
        self.long = [float(np.ptp(g.v[g.b == i][:, 2])) * self.size if (g.b == i).any() else 0.0 for i in range(len(g.names))]
        self.high = float(np.percentile(self.at[:, 1], 99.5))
        self.sink = .028 * max(1.0, self.high / 1.4)                  # a big one presses deeper (as floor_check allows)
        g.crush = .2 * spec.get("stature", {}).get("height", self.high) / 1.8                                # what only some looks wear is pressed flat (as floor_check)
        self.near = {}                                                # what the chain's joints had a moment ago
        self.floor = [min(0.0, g.low(M, [i])) for i in range(len(g.names))]      # what is under it as it stands may stay so

    @staticmethod
    def _six(v):
        return [float(x) for x in v] + [0.0] * (6 - len(v))

    def ids(self, *names):
        return [i for i, n in enumerate(self.names) if any(n == q or q.endswith("*") and n.startswith(q[:-1]) for q in names)]

    def under(self, root):
        """A bone and all that hangs from it."""
        out, todo = [], [self.names.index(root)]
        while todo:
            i = todo.pop()
            out.append(i)
            todo += self.kids.get(i, [])
        return out

    def M(self, key):
        self.spec["clips"]["_f"] = {"keys": [dict(key, t=0), dict(key, t=1)]}
        return self.g.pose("_f", 0)

    def low(self, key, ids):
        return self.g.low(self.M(key), ids)

    def drop(self, key, ids, to=0.0, only_up=False):
        """The body up or down until the lowest of `ids` is at `to` metres."""
        lo = self.low(key, ids)
        if lo < 9 and (lo < to or not only_up):
            key["pose"]["body"][4] -= (lo - to) * 16 / self.size

    def lay(self, key, chain, both=True, reach=70, to=.012, ch=0):
        """Each joint of a chain in turn pitched (one on its flank: turned, `ch` 1) until its piece lies on the floor (or, not `both`, is only not under it)."""
        for n, after in zip(chain, chain[1:] + [None]):
            p = key["pose"].setdefault(n, [0.0] * 6)
            me = [self.names.index(n)]
            if self.low(key, me) > 8:
                continue
            aim = me + ([self.names.index(after)] if after else [])
            if not both and all(self.low(key, [i]) >= self.floor[i] - .004 for i in aim):
                self.near[n, ch] = p[ch]
                continue
            near = self.near.get((n, ch), p[ch])
            at0, best = p[ch], None
            for a in range(-reach, reach + 1, 5):
                p[ch] = at0 + a
                M = self.M(key)
                q = self._off(M, me, aim, to) + (abs(a) * 1.2e-3 + abs(p[ch] - near) * 4e-3) * self.size
                if best is None or q < best[0]:
                    best = (q, p[ch])
            for step in (2, .7):
                c = best[1]
                for a in (-2, -1, 1, 2):
                    p[ch] = c + a * step
                    M = self.M(key)
                    q = self._off(M, me, aim, to) + (abs(p[ch] - at0) * 1.2e-3 + abs(p[ch] - near) * 4e-3) * self.size
                    if q < best[0]:
                        best = (q, p[ch])
            p[ch] = self.near[n, ch] = best[1]

    def _off(self, M, me, aim, to):
        """How badly a piece lies: off the floor, not level, or (much worse) under it."""
        i = me[0]
        low = self.g.low(M, me) - self.floor[i]
        q = abs(low - to) * (1 if low > to else .5) + 5.0 * max(0.0, -low - .3 * self.sink)
        if aim == me:
            q += .8 * self.long[i] * abs(float(M[i][1, 2])) / self.size
        else:
            k = aim[-1]
            lo = self.g.low(M, [k]) - self.floor[k]
            q += 1.0 * max(0.0, lo - to) + 3.0 * max(0.0, -lo - .3 * self.sink)
        return q

    def lay_arms(self, key):
        """Dead arms lie: each turned at the shoulder and the elbow until it is as low as the floor lets it."""
        for s in "lr":
            ids = self.g.sets[s]
            if not ids:
                continue
            sg = 1 if s == "l" else -1

            def bad():
                M = self.M(key)
                lo = self.g.low(M, ids)
                turned = sum(abs(a - b) for n in was for a, b in zip(key["pose"][n], was[n]))
                return self.g.mean(M, ids) + 6 * max(0.0, -lo - .5 * self.sink) + turned * 4e-4 * self.high
            for n in ("upper_arm_" + s, "lower_arm_" + s):
                key["pose"].setdefault(n, [0.0] * 6)
            was = {n: list(key["pose"][n]) for n in ("upper_arm_" + s, "lower_arm_" + s)}
            ends = []
            for a, c in ((0, 0), (0, 45), (-45, 0), (45, 20)):         # from more than one side: the first rest may be a bad one
                for n in was:
                    key["pose"][n] = list(was[n])
                key["pose"]["upper_arm_" + s][0] += a
                key["pose"]["upper_arm_" + s][2] += c * sg
                best = bad()
                for step in (24, 24, 12, 12, 6, 6, 3):
                    for n, ch in (("upper_arm_" + s, 0), ("upper_arm_" + s, 2), ("lower_arm_" + s, 0), ("upper_arm_" + s, 1)):
                        for d in (-step, step):
                            o = key["pose"][n][ch]
                            if n[0] == "l" and not -120 <= o + d <= 0 or n[0] == "u" and ch == 2 and (o + d) * sg < -20:
                                continue
                            key["pose"][n][ch] = o + d
                            q = bad()
                            if q < best - 1e-5:
                                best = q
                            else:
                                key["pose"][n][ch] = o
                ends.append((best, {n: list(key["pose"][n]) for n in was}))
            key["pose"].update(min(ends, key=lambda e: e[0])[1])

    def lay_legs(self, key, over=0.0):
        """Nor does a dead leg hang in the air: its foot goes down until it lies (the upper of two a little over the other)."""
        R = rot(key["pose"]["body"])
        down = R.T @ np.array([0, -1.0, 0])
        lows = {n: self.g.low(self.M(key), q["ids"][-1:]) for n, q in self.legs.items()}
        for n, q in self.legs.items():
            to = over if lows[n] > min(lows.values()) + .25 * over + .02 and over else 0.0
            for _ in range(24):
                lo = self.g.low(self.M(key), q["ids"][-1:]) - to
                if abs(lo) < .02 * self.size:
                    break
                f = key["feet"].setdefault(n, [0.0] * 4)
                step = max(-2.0, min(2.0, lo * 16 / self.size * .8))
                for c in range(3):
                    f[c] += float(down[c]) * step

        for n, q in self.legs.items():                                # and none is straight
            for _ in range(20):
                P = [self.M(key)[i][:, 3] for i in q["ids"]]
                if np.linalg.norm(P[-1] - P[0]) < .92 * sum(np.linalg.norm(b - a) for a, b in zip(P, P[1:])):
                    break
                key["feet"].setdefault(n, [0.0] * 4)[1] += .03 * float(q["joints"][0][1])

    def lift_legs(self, key):
        """The legs kneel and roll on the ground, not through it."""
        for q in self.g.mo.legs:
            f = key["feet"].setdefault(q["name"], [0.0] * 4)
            for _ in range(10):
                lo = self.low(key, q["ids"][1:])
                if lo > min(0.0, min(self.floor[i] for i in q["ids"])) - .5 * self.sink:
                    break
                k = key.get("attach", 0)
                up = np.array([0, 1.0, 0]) * (1 - k) + k * (rot(key["pose"]["body"]).T @ np.array([0, 1.0, 0]))
                for c in range(3):
                    f[c] += float(up[c]) * min(3.0, (-lo + .01) * 16 / self.size)

    def clear(self, key, had):
        """Whatever is still under the floor (a hanging jaw, a trunk, a wing half way) turns at its own joint until it is
        not; at the last the body comes up. It begins with the most of what it `had` to turn a moment ago, so that nothing
        flicks from one way out to another; returns what it turned this time."""
        pose = key["pose"]
        first = {n: list(v) for n, v in pose.items()}
        for n, d in had.items():
            pose[n] = [a + .75 * b for a, b in zip(pose.get(n, [0.0] * 6), d)]
        legs = set(self.g.legs)
        mine = [i for i, n in enumerate(self.names) if i not in legs and not n.startswith("sway") and not n.endswith("bone")]
        for i in mine:
            n = self.names[i]
            lim = -.8 * self.sink + min(0.0, self.floor[i])
            if n in ("body", "chest", "hind", "spine", "waist") or self.low(key, [i]) >= lim:
                continue
            p = pose.setdefault(n, [0.0] * 6)
            if n == "jaw":
                while p[0] > 0 and self.low(key, [i]) < lim:
                    p[0] = max(0.0, p[0] - 3)
                continue
            up = self.g.mo.par[i] if n.startswith("hand") else i      # a hand on the ground bends the elbow, not the wrist
            for _ in range(3):                                        # its own joint, or, its foot under too, the one before
                self._lift(key, i, self.names[up], lim)
                up = self.g.mo.par[up]
                if self.low(key, [i]) >= lim or up < 0 or up in legs or self.names[up] in ("body", "chest", "hind", "spine", "waist"):
                    break
        lo = self.g.low_all(self.M(key), mine, True)
        if lo < -1.6 * self.sink:
            pose["body"][4] += (-lo - 1.5 * self.sink) * 16 / self.size
        for _ in range(3):                                            # and nothing hovers: it comes down until a part bears it
            lo = self.g.low_all(self.M(key), mine + list(legs), True)
            if lo < .25 * self.sink or key["t"] < .2:
                break
            pose["body"][4] -= lo * 16 / self.size
        turned = {n: [a - b for a, b in zip(v, first.get(n, [0.0] * 6))] for n, v in pose.items() if n not in ("body", "jaw")}
        return {n: d for n, d in turned.items() if max(map(abs, d)) > .3}

    def _lift(self, key, i, n, lim):
        p = key["pose"].setdefault(n, [0.0] * 6)
        for _ in range(16):
            best = (self.low(key, [i]), None)
            if best[0] >= lim:
                return
            for c in range(3):
                for d in (-6, 6):
                    p[c] += d
                    lo = self.low(key, [i])
                    p[c] -= d
                    if lo > best[0] + 1e-4:
                        best = (lo, (c, d))
            if best[1] is None:
                return
            p[best[1][0]] += best[1][1]

    def flat_hand(self, pose, key):
        """What a dead fist held lies flat: the turn of the hand that keeps the haft level."""
        if "hand_r" not in self.has:
            return None
        w = self.g.b == self.names.index("hand_r")
        if not (w & self.g.held).any():
            return None
        best = None
        for rx in range(-80, 81, 20):
            for rz in range(-80, 81, 20):
                pose["hand_r"] = [rx, 0, rz, 0, 0, 0]
                M = self.M(key)
                y = (M[self.g.b[w]][:, 1, :3] * self.g.v[w]).sum(1) + M[self.g.b[w]][:, 1, 3]
                q = float(y.max() - y.min()) + .3 * abs(float(y.min())) + (abs(rx) + abs(rz)) * 5e-4
                if best is None or q < best[0]:
                    best = (q, [rx, 0, rz, 0, 0, 0])
        return [float(x) for x in best[1]]

    def write(self, cycle):
        had = {}
        for q in self.keys[1:]:
            had = self.clear(q, had)
            self.lift_legs(q)
        return self._write(cycle)

    def _write(self, cycle):
        """The clip: a tenth of a degree, a hundredth of a voxel; what stays at nought left out."""
        used = {n for q in self.keys for n, v in q["pose"].items() if any(abs(x) > .004 for x in v)}
        out = []
        for q in self.keys:
            d = {"t": round(q["t"], 4), "pose": {}}
            for n in sorted(used):
                v = [round(x, 1 if c < 3 else 2) + 0.0 for c, x in enumerate(q["pose"].get(n, [0.0] * 6))]
                d["pose"][n] = v if any(any(abs(x) > .004 for x in p["pose"].get(n, [0] * 6)[3:]) for p in self.keys) else v[:3]
            f = {n: [round(x, 2) + 0.0 for x in v] for n, v in q.get("feet", {}).items() if any(abs(x) > .004 for x in v)}
            if f:
                d["feet"] = f
            if q.get("attach", 0) > .001:
                d["attach"] = round(q["attach"], 3)
            out.append(d)
        return {"once": True, "even": True, "cycle_s": round(cycle, 2), "keys": out}

    def base(self, t, fade=(0, .5)):
        """How it stood, let go of by and by."""
        k = 1 - at([(fade[0], 0), (fade[1], 1, "soft")], t)
        return {n: [x * k for x in v] for n, v in self.stand.items() if not n.startswith("wing")}

    def add(self, pose, n, v):
        if n in self.has:
            o = pose.get(n, [0.0] * 6)
            pose[n] = [a + b for a, b in zip(o, self._six(v))]

    # -------------------------------------------------------------- wings

    def wing(self, key, t, prev, opens, sag=0.0, supine=0.0):
        """`opens` {side: (how far from folded to spread, tilt)}. The upper arm goes by the shortest turn; a wing never
        passes under the floor: it is lifted at the shoulder till it lies on it."""
        pose = key["pose"]
        for s in "lr":
            root = "wing0_" + s
            if root not in self.has:
                continue
            sg = 1 if s == "l" else -1
            k, tilt, back = opens[s]
            for n in self.names:
                if n.startswith("wing") and n.endswith("_" + s) and n != root:
                    pose[n] = [x * (1 - k) for x in self.stand.get(n, [0.0] * 6)]
            fold = pm.rot_axis(np.array([0, 0, 1.0]), math.radians(-sag * sg)) @ rot(self.stand.get(root, [0] * 6))
            ids = self.under(root)

            def put(z):
                spread = pm.rot_axis(np.array([1.0, 0, 0]), math.radians(-90 * supine)) @ pm.rot_axis(np.array([0, 0, 1.0]), math.radians(z * sg)) @ pm.rot_axis(np.array([0, 1.0, 0]), math.radians(back * sg))
                pose[root] = eul(between(fold, spread, min(1, k * 1.5)), prev.get(root, self.stand.get(root, [0] * 6))[:3]) + [0.0] * 3
                return self.low(key, ids)
            lo = put(tilt)
            z = tilt
            while lo < -.03 * self.size and abs(z - tilt) < 100 and k > .15:
                z += 4 if supine < .5 else -4
                lo = put(z)
            ease = at([(.6, 0), (.82, 70, "in")], t)                   # and a spread one comes down until it lies there
            while k > .4 and lo > .02 * self.size and abs(z - tilt) < ease:
                z -= 3 if supine < .5 else -3
                lo = put(z)


def seconds(h, slow=1.0):
    """How long the fall of a body whose hips are `h` metres up takes: a great one is slow because it falls far."""
    return (.62 + .85 * math.sqrt(max(.05, h))) * slow


# ------------------------------------------------------------------ long bodies

def long_fall(f):
    fore = sorted((n for n in f.names if n.startswith("neck") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    aft = sorted((n for n in f.names if n.startswith("tail") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    front = fore + ["head"]
    nf, na = len(front), len(aft)
    L = abs(float(f.g.mo.bones[f.names.index(aft[1])][2][2] - f.g.mo.bones[f.names.index(aft[0])][2][2]))
    high = max(float((f.M({"pose": {n: list(v) for n, v in f.stand.items()}})[f.names.index("head")][1, 3])), .2)
    flat = {n: f.stand.get(n, [0.0] * 6)[1] * (.75 if i % 2 else 1.1) + (5 if i % 3 == 0 else -4) for i, n in enumerate(aft)}
    side = {n: [12, -20, -16, 14, 10, -12][i % 6] for i, n in enumerate(front)}
    hit = .46
    cyc = 1.5 + .75 * math.sqrt(high) + .035 * na * math.sqrt(f.size)
    for i in range(N):
        t = i / (N - 1)
        p = {n: list(v) for n, v in f.stand.items()}
        for j, n in enumerate(front):
            back = nf - 1 - j                                         # 0: the head
            a = .05 + .24 * back / nf
            give = at([(a, 0), (min(hit, a + .30), 1, "in")], t)
            s = f.stand.get(n, [0.0] * 6)
            p[n] = [s[0] * (1 - give), s[1] + side[n] * at([(a, 0), (hit + .14, 1, "soft")], t), 0, 0, 0, 0]
            # the last of its will: the throat arches before the strength goes out of it
            p[n][0] += -9 * at([(0, 0), (.09, 1, "out"), (.22, 0, "soft")], t) * (1 if back else -1.5)
        p["head"][2] = 34 * at([(hit - .1, 0), (hit + .1, 1, "soft")], t)
        if fore:
            p[fore[-1]][2] = 16 * at([(hit - .1, 0), (hit + .14, 1, "soft")], t)
        if "jaw" in f.has:
            p["jaw"] = [at([(0, 0), (.1, 30, "out"), (.4, 12, "soft"), (hit + .06, 27, "out"), (1, 22)], t), 0, 0, 0, 0, 0]
        # the wave: a hump and a sway that run back along it from the blow of the head, and each coil is slack behind it
        lead = at([(hit - .06, -2.0), (.97, na + 2.0, "soft")], t)
        slope = []
        for j, n in enumerate(aft):
            d = lead - j
            done = at([(-1.5, 0), (1.8, 1, "soft")], d)
            s = f.stand.get(n, [0.0] * 6)
            p[n] = [0, s[1] + (flat[n] - s[1]) * done + 15 * math.exp(-d * d / 1.6) * (1 if j % 2 else -1), 0, 0, 0, 0]
            slope.append(-11 * d * math.exp(-d * d / 1.8) * (1 - .4 * j / na))
        for j, n in enumerate(aft):
            p[n][0] = slope[j] - (slope[j - 1] if j else 0)
        key = {"t": t, "pose": p, "attach": 0}
        p.setdefault("body", [0.0] * 6)
        f.lay(key, front, both=t > hit + .02)
        f.lay(key, aft, both=lead < -1.4 or lead > na + 1.2)
        f.keys.append(key)
    reach = L * (nf - .5) * f.size / 16
    f.falls = [[hit, 1.0, round(reach * .75, 2)], [.86, .35, round(-L * na * .7 * f.size / 16, 2)]]
    return f.write(cyc)


def torso_fall(f):
    """Half a man on a serpent's tail: the man falls, the coils slacken."""
    aft = sorted((n for n in f.names if n.startswith("tail") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    trunk = f.ids("body", "spine", "chest", "neck", "head", "jaw")
    hand = None
    hit = .5
    for i in reversed(range(N)):
        t = i / (N - 1)
        p = f.base(t, (.05, .5))
        tip = at([(.14, 0), (hit, 1, "in")], t)
        f.add(p, "body", [84 * tip, 16 * tip, 20 * tip, 0, -40 * at([(.1, 0), (hit + .1, 1, "in")], t), 0])
        f.add(p, "chest", [at([(0, 0), (.1, -12, "out"), (.3, 14), (hit, 0)], t), 0, 0])
        f.add(p, "head", [at([(0, 0), (.1, -14, "out"), (.32, 26), (hit, -14, "in"), (hit + .1, -4, "out"), (.75, -10)], t), 30 * tip, 0])
        f.add(p, "jaw", [at([(0, 0), (.1, 18, "out"), (.6, 12)], t), 0, 0])
        f.add(p, "upper_arm_l", [-120 * tip, 0, 16 * tip])
        f.add(p, "upper_arm_r", [-30 * tip, 0, -34 * tip])
        for j, n in enumerate(aft):
            s = f.stand.get(n, [0.0] * 6)
            d = at([(hit, -2), (.95, len(aft) + 1)], t) - j
            p[n] = [0, s[1] * (1 - .3 * at([(-1, 0), (1.5, 1)], d)) + 13 * math.exp(-d * d / 1.6) * (1 if j % 2 else -1), 0, 0, 0, 0]
        if hand is None:
            key = {"t": t, "pose": p, "attach": 0}
            hand = f.flat_hand(p, key) or [0.0] * 6
        if hand is not None and any(hand):
            q = at([(.2, 0), (hit, 1)], t)
            s = f.stand.get("hand_r", [0.0] * 6)
            p["hand_r"] = [a + (b - a) * q for a, b in zip(s, hand)]
        key = {"t": t, "pose": p, "attach": 0}
        f.drop(key, trunk, .0, only_up=t < hit)
        f.lay(key, aft, both=True)
        f.keys.insert(0, key)
    f.falls = [[hit, 1.0, 1.0]]
    return f.write(1.5)


# ------------------------------------------------------------------ four legs, and two with wings

def beast_fall(f):
    spec, g = f.spec, f.g
    winged = "wing0_l" in f.has
    fore = "fore_l" in f.legs
    bh = f.y["body"]
    hip = bh * f.size / 16
    wide = float(np.percentile(np.abs(f.at[np.isin(g.b, f.ids("body", "chest", "hind"))][:, 0]), 92)) * 16 / f.size
    breast = winged or bool(spec.get("grand")) or not fore or bh < wide * (2.3 if sum(n.startswith("tail") for n in f.names) > 3 else 1.5)        # it is too broad or too low to roll over
    roll = (20 if winged else 15) if breast else 74
    paw = "hoof" not in spec.get("mats", {})
    neck = [n for n in ("neck1", "neck2", "head") if n in f.has]
    tails = sorted((n for n in f.names if n.startswith("tail") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    fH = float(f.legs["fore_l"]["joints"][0][1]) if fore else bh
    hH = float(f.legs["hind_l"]["joints"][0][1])
    u = bh / 16.0
    trunk = f.ids("body", "chest", "hind")
    man = "upper_arm_l" in f.has                                       # half a man where the neck would be
    chest_at, hind_at, roll_at = .36, .54, .72
    head_at = .70 if breast else .78
    flat = min(1.0, bh / (2.6 * wide))                                 # a low one has little way to pitch
    loll = 10 if not breast or flat < 1 else 26
    prev = {}
    hand = None
    order = [N - 1] + list(range(N - 1))                               # how it comes to lie is found on the last key
    keys, end = {}, None
    for i in order:
        t = i / (N - 1)
        p = f.base(t, (.1, .6))
        pitch = at([(.02, 0), (.12, -4, "out"), (chest_at, 15 if fore else 11, "in"), (hind_at + .06, 1 if breast else 0, "in"), (1, 0)], t)
        turn = at([(.3, 0), (hind_at, .22, "soft"), (roll_at, 1.04, "in"), (roll_at + .12, .97, "out"), (1, 1)], t)
        sink = at([(.10, 0), (chest_at, -bh * .62, "in"), (hind_at, -bh * 1.3, "in"), (.8, -bh * 1.6)], t)
        f.add(p, "body", [pitch * flat, at([(.3, 0), (.8, 7)], t), roll * turn, at([(.4, 0), (roll_at, (.10 if breast else .16) * bh, "in")], t), sink, at([(.12, 0), (hind_at, 1.6 * u)], t)])
        f.add(p, "chest", [at([(.2, 0), (chest_at, 5, "in"), (.6, 0)], t), 0, 0])
        # the neck: thrown up as the blow goes in, then its strength goes and the head comes down in an arc, last of all
        if man:
            f.add(p, "waist", [at([(0, 0), (.12, -14, "out"), (chest_at, 12, "in"), (.62, 34, "in"), (roll_at, 26), (1, 24)], t), 0, 10 * turn])
            f.add(p, "breastb", [at([(0, 0), (.12, -8, "out"), (.6, 14)], t), 0, 0])
            f.add(p, "head", [at([(0, 0), (.12, -16, "out"), (.5, 22), (roll_at, 6, "in")], t), 0, 14 * turn])
            f.add(p, "upper_arm_l", [at([(.1, 0), (.5, -60), (1, -70)], t), 0, 6 * turn])
            f.add(p, "upper_arm_r", [at([(.1, 0), (.5, -50), (1, -44)], t), 0, -6 * turn])
        else:
            f.add(p, "neck1", [flat * at([(0, 0), (.13, -20, "out"), (.3, -12), (head_at, 58 if breast else 10, "in"), (head_at + .1, 52 if breast else 6, "out")], t), loll * .5 * turn, 0])
            f.add(p, "neck2", [flat * at([(0, 0), (.13, -10, "out"), (.34, -14), (head_at, 20 if breast else -4, "in")], t), loll * turn, 0])
            f.add(p, "head", [flat * at([(0, 0), (.13, 16, "out"), (.45, 26), (head_at, -20 if breast else -30, "in"), (head_at + .08, -12 if breast else -22, "out"), (.96, -16 if breast else -26)], t), loll * .4 * turn, (16 if breast else 4) * turn])
        f.add(p, "jaw", [(.4 + .6 * flat) * at([(0, 0), (.12, 24, "out"), (.45, 10), (head_at, 20, "in"), (1, 14)], t), 0, 0])
        for j, n in enumerate(tails):
            f.add(p, n, [at([(0, 0), (.16, -8 if j == 0 else 0, "out"), (.5, -4 if j == 0 else 0), (.86, 0)], t), at([(.3, 0), (.86, (-9 if breast else -5), "soft")], t), 0])
        feet = {}
        att = 0.0
        if breast:                                                    # it lies on its legs: one drawn under it, one thrown out
            a, b = at([(.12, 0), (chest_at, 1, "in")], t), at([(.34, 0), (hind_at + .04, 1, "in")], t)
            if fore:
                feet["fore_l"] = [.34 * fH * a, 0, .40 * fH * a, 0]
                feet["fore_r"] = [-.16 * fH * a, 0, -.46 * fH * a, 52 * a]
            feet["hind_l"] = [.40 * hH * b, 0, .30 * hH * b, 0]
            feet["hind_r"] = [-.34 * hH * b, 0, .02 * hH * b, 10 * b]
        else:                                                         # over on its flank: knees drawn up, no two alike
            a, b = at([(.12, 0), (chest_at, 1, "in")], t), at([(.34, 0), (hind_at + .04, 1, "in")], t)
            o = at([(hind_at - .06, 0), (roll_at, 1, "soft")], t)
            att = o
            kneel = {"fore_l": [0, 0, -.34 * fH * a, 40 * a], "fore_r": [0, 0, -.42 * fH * a, 48 * a], "hind_l": [0, 0, .20 * hH * b, 0], "hind_r": [0, 0, .12 * hH * b, 0]}
            lies = {"fore_l": [0, .34 * fH, .10 * fH, 46], "fore_r": [0, .24 * fH, .34 * fH, 30], "hind_l": [0, .30 * hH, .22 * hH, 26], "hind_r": [0, .17 * hH, -.04 * hH, 34]}
            if end:
                lies = end[1]
            feet = {n: [x * (1 - o) + y * o for x, y in zip(kneel[n], lies[n])] for n in kneel}
        if end and man:
            q = at([(chest_at, 0), (roll_at + .04, 1, "in")], t)
            for n, w in end[0].items():
                p[n] = [a + (b - a) * q for a, b in zip(p.get(n, [0.0] * 6), w)]
        key = {"t": t, "pose": p, "feet": feet, "attach": att}
        f.drop(key, trunk, -.01 * f.size, only_up=t < chest_at)
        side = 1 if not breast and turn > .6 else 0
        if not end:
            if not breast:
                f.lay_legs(key, over=.07 * hip)
            if man:
                f.lay_arms(key)
            end = ({n: list(p[n]) for n in p if n.startswith(("upper_arm", "lower_arm"))}, {n: list(v) for n, v in key["feet"].items()})
        if hand is None and man:
            hand = f.flat_hand(p, key) or [0.0] * 6
        if man and any(hand):
            q = at([(.2, 0), (roll_at, 1)], t)
            s = f.stand.get("hand_r", [0.0] * 6)
            p["hand_r"] = [x + (y - x) * q for x, y in zip(s, hand)]
        if winged:
            openr = at([(.04, 0), (.22, .34, "out"), (.5, .5), (.74, .66, "in"), (1, .62)], t)
            openl = at([(.04, 0), (.22, .30, "out"), (.6, .12), (.8, .05)], t)
            f.wing(key, t, prev, {"r": (openr, at([(0, 40), (.22, 46), (.5, 34), (.76, -26, "in"), (1, -26)], t), 24), "l": (openl, at([(0, 50), (1, 40)], t), 20)}, sag=at([(.3, 0), (.84, 88, "in")], t))
        if not man:
            lies = t >= head_at + .01
            for _ in range(2 if lies else 1):                          # again, now that the head is level at the end of it
                f.lay(key, neck, both=lies, ch=side)
        f.lay(key, tails, both=t >= .84, reach=60, ch=side)
        prev = p
        keys[i] = key
    f.keys = [keys[i] for i in range(N)]
    z = (float(f.legs["fore_l"]["joints"][0][2]) if fore else 4.0) * f.size / 16
    f.falls = [[chest_at, 1.0 if breast else .8, round(z, 2)], [hind_at, .5, round(-z * .6, 2)], [head_at if breast else roll_at, .45 if breast else .8, round(z * (2.0 if breast else .3), 2)]]
    return f.write(seconds(hip, 1.12 if winged or spec.get("grand") else 1.0))


# ------------------------------------------------------------------ two legs

def man_fall(f, back):
    spec, g = f.spec, f.g
    winged = "wing0_l" in f.has
    hip = f.y["body"]
    m = hip * f.size / 16
    trunk = [i for i in g.trunk if f.names[i] not in ("sway",) and not f.names[i].startswith(("sway", "wing")) and not f.names[i].endswith("bone")]
    tails = sorted((n for n in f.names if n.startswith("tail") and n[4:].isdigit()), key=lambda n: int(n[4:]))
    hand, prev, keys, end = None, {}, {}, None
    knees, down = (.30, .66) if not back else (.24, .56)
    body = g.np.isin(g.b, f.ids("body", "spine", "chest"))
    deep = float(np.percentile(np.abs(f.at[body][:, 2]), 85)) * 16 / f.size
    for i in [N - 1] + list(range(N - 1)):
        if i == 0:
            f.near = {}
        t = i / (N - 1)
        p = f.base(t, (.02, .5))
        if back:                                                      # the knees go, it sits, it is over on its back
            tip = at([(.10, 0), (knees, .20, "in"), (down, 1.03, "in"), (down + .1, .985, "out"), (1, 1)], t)
            f.add(p, "body", [-88 * tip, 24 * tip, 7 * tip, 0, at([(.06, 0), (knees, -hip * .42, "in"), (down, -hip * 1.3, "in")], t), at([(.06, 0), (down, -hip * .42, "soft")], t)])
            f.add(p, "chest", [at([(0, 0), (.09, 12, "out"), (.34, 22), (down, 0, "in")], t), 0, 5 * tip])
            f.add(p, "head", [at([(0, 0), (.09, 12, "out"), (.34, 28), (down + .04, -12, "in"), (down + .12, 4, "out"), (.82, -6, "in")], t), 52 * at([(down, 0), (.86, 1)], t), 0])
            f.add(p, "jaw", [at([(0, 0), (.1, 16, "out"), (.6, 14)], t), 0, 0])
            swing = at([(.08, 0), (.34, -46, "out"), (down + .05, 0, "in")], t)
            f.add(p, "upper_arm_l", [swing, 0, 64 * at([(.2, 0), (down + .05, 1, "in")], t)])
            f.add(p, "upper_arm_r", [swing * .8, 0, -34 * at([(.2, 0), (down + .05, 1, "in")], t)])
            f.add(p, "lower_arm_l", [-34 * at([(.3, 0), (.7, 1)], t), 0, 0])
            f.add(p, "lower_arm_r", [-20 * at([(.3, 0), (.7, 1)], t), 0, 0])
            o = at([(knees, 0), (down, 1, "soft")], t)
            a = at([(.05, 0), (knees, 1, "in")], t)
            stood = {"leg_l": [0, 0, .20 * hip * a, 0], "leg_r": [0, 0, .06 * hip * a, 8 * a]}
            lies = {"leg_l": [.10 * hip, .46 * hip, -deep * .7, 62], "leg_r": [-.30 * hip, .22 * hip, -deep * .5, 40]}
        else:                                                         # on its knees, a breath there, and over onto its side
            tip = at([(knees + .06, 0), (down, 1.03, "in"), (down + .1, .98, "out"), (1, 1)], t)
            f.add(p, "body", [at([(.05, 0), (knees, 10, "in"), (.42, 5)], t) * (1 - tip) + 30 * tip, -64 * tip, -90 * tip, 0,
                              at([(.05, 0), (knees, -hip * .50, "in"), (knees + .08, -hip * .47, "out"), (down, -hip * 1.3, "in")], t), at([(.05, 0), (knees, -hip * .10), (down, hip * .22, "in")], t)])
            f.add(p, "chest", [at([(0, 0), (.08, -8, "out"), (knees, 22, "in"), (.44, 14), (down, 6)], t), 0, -4 * tip])
            f.add(p, "head", [at([(0, 0), (.08, -12, "out"), (knees + .03, 30, "in"), (.46, 24), (down, 4, "in")], t), 12 * tip, at([(down - .12, 0), (down + .03, -14, "in"), (down + .1, -4, "out"), (.85, -9)], t)])
            f.add(p, "jaw", [at([(0, 0), (.1, 16, "out"), (.6, 12)], t), 0, 0])
            reach = at([(.10, 0), (knees, .5, "soft"), (down, 1, "in")], t)
            f.add(p, "upper_arm_l", [-96 * reach, 0, 12 * reach])
            f.add(p, "upper_arm_r", [-52 * reach, 0, 20 * reach])
            f.add(p, "lower_arm_l", [-22 * reach, 0, 0])
            f.add(p, "lower_arm_r", [-30 * reach, 0, 0])
            o = at([(.40, 0), (down, 1, "soft")], t)
            a = at([(.05, 0), (knees, 1, "in")], t)
            stood = {"leg_l": [0, 0, -.44 * hip * a, 66 * a], "leg_r": [0, 0, -.34 * hip * a, 58 * a]}
            lies = {"leg_l": [0, .16 * hip, -.10 * hip, 36], "leg_r": [0, .36 * hip, .22 * hip, 30]}
        feet = {n: [x * (1 - o) + y * o for x, y in zip(stood[n], lies[n])] for n in stood}
        if end:                                                       # how it lies was found on the last key: it comes to that
            q = at([(knees, 0), (down + .04, 1, "in")], t)
            for n, w in end[0].items():
                p[n] = [a + (b - a) * q for a, b in zip(p.get(n, [0.0] * 6), w)]
            feet = {n: [x * (1 - o) + y * o for x, y in zip(stood[n], end[1][n])] for n in stood}
        key = {"t": t, "pose": p, "feet": feet, "attach": o}
        f.drop(key, trunk, 0.0, only_up=t < down)
        if not end:
            f.lay_legs(key)
            f.lay_arms(key)
            end = ({n: list(p[n]) for n in p if n.startswith(("upper_arm", "lower_arm"))}, {n: list(v) for n, v in key["feet"].items()})
        if hand is None:
            hand = f.flat_hand(p, key) or [0.0] * 6
        if any(hand):
            q = at([(.2, 0), (down, 1)], t)
            s = f.stand.get("hand_r", [0.0] * 6)
            p["hand_r"] = [x + (y - x) * q for x, y in zip(s, hand)]
        if winged:
            w = at([(.04, 0), (.24, .3, "out"), (down + .06, .62, "in"), (1, .58)], t)
            z = at([(0, 40), (.24, 50), (down + .06, 0 if back else -20, "in")], t)
            f.wing(key, t, prev, {"l": (w * 1.2, z, 20), "r": (w * .9, z, 24)}, supine=at([(knees, 0), (down, 1)], t) if back else 0.0)
        f.lay(key, tails, both=t >= .8, reach=60)
        # nor does a knee or an elbow hold the whole of it in the air, or a leg go through the floor
        prev = p
        keys[i] = key
    f.keys = [keys[i] for i in range(N)]
    f.falls = [[knees, .5, 0.0], [down, 1.0, round(m * (-.5 if back else .5), 2)]]
    return f.write(seconds(m, 1.0 if back else 1.22))


def dress(spec):
    """The species with its death made anew (one that leaves no body, or is no such shape, keeps its own)."""
    old = spec.get("clips", {}).get("dead")
    if old is None or spec.get("sinks") or spec["id"] == "skeleton_risen":
        return spec
    f = Fall(spec)
    legs = set(f.legs)
    tails = sum(n.startswith("tail") for n in f.names)
    if not legs and tails > 3 and "neck1" in f.has:
        clip = long_fall(f)
    elif not legs and tails > 3 and "upper_arm_l" in f.has:
        clip = torso_fall(f)
    elif legs == {"leg_l", "leg_r"}:
        clip = man_fall(f, (old["keys"][-1].get("pose", {}).get("body", [0])[0]) < 0)
    elif "hind_l" in legs:
        clip = beast_fall(f)
    else:
        return spec
    out = {}
    for k, v in spec.items():
        if k == "falls":
            continue
        if k == "clips":
            out["falls"] = [[round(x, 3) for x in q] for q in f.falls]
            v = {n: (clip if n == "dead" else c) for n, c in v.items()}
        out[k] = v
    return out


def _span(s, key, start=0):
    """Where the value of `key` stands in a JSON text."""
    i = s.index('"%s":' % key, start) + len(key) + 3
    while s[i] == " ":
        i += 1
    _, j = json.JSONDecoder().raw_decode(s, i)
    return i, j


def main():
    from tidy import tidy
    for sid in sys.argv[1:] or FARM:
        path = os.path.join(HERE, "..", "..", "data", "creatures", sid + ".json")
        with open(path, encoding="utf8", newline="") as fh:
            s = fh.read()
        d = tidy(dress(pm.load(sid)))
        i, j = _span(s, "dead", s.index('"clips"'))
        s = s[:i] + json.dumps(d["clips"]["dead"]) + s[j:]
        if '"falls":' in s:
            i, j = _span(s, "falls")
            s = s[:i] + json.dumps(d["falls"]) + s[j:]
        else:
            i = s.index('"clips"')
            s = s[:i] + '"falls": ' + json.dumps(d["falls"]) + ",\n  " + s[i:]
        json.loads(s)
        with open(path, "w", encoding="utf8", newline="") as fh:
            fh.write(s)
        print(sid)


if __name__ == "__main__":
    main()
