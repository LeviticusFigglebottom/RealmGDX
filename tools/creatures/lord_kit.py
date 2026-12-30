"""How the lords of the halls are posed. A moment is told by what one sees: where a fist is, where the blade points and
which way its edge looks; the joints are found from it. The shapes of their wind-ups are docs/prod/creatures/BOSSES.md."""
from monster_kit import *                                           # noqa: F401,F403
import pymodel as pm

np = pm.np


def euler_of(R):
    """Godot's YXZ, degrees."""
    return [r(math.degrees(math.asin(max(-1, min(1, -R[1, 2])))), 2), r(math.degrees(math.atan2(R[0, 2], R[2, 2])), 2), r(math.degrees(math.atan2(R[1, 0], R[1, 1])), 2)]


def one_hand(k, globs, away="r"):
    """Pieces made for both sides, from now on two pieces: the left keeps its name, the right is called `rgt_<name>`. A
    `drop` of either side is left to the caller."""
    import copy
    import fnmatch
    out = []
    for p in k.parts:
        out.append(p)
        if not p.get("mirror") or not any(fnmatch.fnmatchcase(p["name"], g) for g in globs):
            continue
        p.pop("mirror")
        p["lopsided"] = True
        q = copy.deepcopy(p)
        q["name"] = "rgt_" + p["name"][:-2]
        if q.get("bone"):
            q["bone"] = pm.other(p["bone"])
        if q.get("bones"):
            q["bones"] = [pm.other(b) for b in q["bones"]]
        for t in q.get("tube", []):
            t[0] = r(-t[0])
        if "up" in q:
            q["up"] = [-q["up"][0]] + list(q["up"][1:])
        for t in q.get("rings", []):
            if "x" in t:
                t["x"] = r(-t["x"])
            if "bone" in t:
                t["bone"] = pm.other(t["bone"])
        if "at" in q:
            q["at"][0] = r(-q["at"][0])
        if "rot" in q:
            q["rot"] = [q["rot"][0], -q["rot"][1], -q["rot"][2]]
        out.append(q)
    k.parts = out


def fingers_that_open(k, side="l", spread=16):
    """The fist of one hand made again in two rows of joints: bones `fist1_*` (knuckles) and `fist2_*` (middle joints),
    drawn open; SHUT is the fist. The hand's own fingers must be gone (one_hand first)."""
    sg = 1 if side == "l" else -1
    wx, wy, wz = k.geo["wrist"]
    s = k.geo["hand_s"]
    mine = "finger%d_l" if side == "l" else "rgt_finger%d"
    mat = next(p["mat"] for p in k.parts if p["name"] == mine % 0)
    n = sum(1 for p in k.parts if p["name"].startswith("finger" if side == "l" else "rgt_finger"))
    k.parts = [p for p in k.parts if not p["name"].startswith(("finger", "claw") if side == "l" else ("rgt_finger", "rgt_claw"))]
    w = 1.44 * s / n
    h = "hand_" + side
    k.bone("fist1_" + side, [sg * (wx + .06 * s), wy - 1.12 * s, wz + .06 * s], h)
    k.bone("fist2_" + side, [sg * (wx + .08 * s), wy - 1.92 * s, wz + .06 * s], "fist1_" + side)
    for i in range(n):
        z = wz + .06 * s - .72 * s + w * (i + .5)
        a = (i - (n - 1) / 2) / max(1, (n - 1) / 2)
        rad = w * .43
        L = 1.0 - .13 * abs(i - 1.2) / 1.8
        k.tube("open%d_%s" % (i, side), mat, "fist1_" + side, [[sg * (wx + .06 * s), wy - 1.0 * s, z, rad * 1.1, rad], [sg * (wx + .08 * s), wy - 1.97 * s, z + a * .10 * s, rad, rad]], mirror=False, lopsided=True)
        k.tube("tip%d_%s" % (i, side), mat, "fist2_" + side, [[sg * (wx + .08 * s), wy - 1.87 * s, z + a * .10 * s, rad, rad], [sg * (wx + .06 * s), wy - (1.95 + .55 * L) * s, z + a * .16 * s, rad * .9, rad * .88], [sg * (wx + .0 * s), wy - (1.95 + 1.0 * L) * s, z + a * .22 * s, rad * .55, rad * .55]], mirror=False, lopsided=True)
    return n


def fist(side="l", shut=1.0):
    sg = 1 if side == "l" else -1
    return {"fist1_" + side: [0, 0, r(sg * (8 - 98 * shut))], "fist2_" + side: [0, 0, r(sg * (4 - 104 * shut))]}


class Poser:
    """Turns moments into keys. A moment: dict(t, pose, feet, attach, R=(x, y, z) the right fist, L= the left one, blade=(dir, edge))
    in voxels, x to its left, y up, z before it, as the body stands in the world at that moment."""

    def __init__(self, k, edge=(0, -1, 0)):
        self.k = k
        self.spec = k.spec()
        self.spec["clips"] = {"_": {"pose": {}}}
        self.mo = pm.Motion(self.spec)
        self.names = [b[0] for b in self.mo.bones]
        self.size = k.size or 1.0
        self.set_down = {}                                            # side -> bones that stand on the floor and do not go into it
        self.ground = None
        self.bad = []

    def M(self, pose, feet=None, attach=0):
        self.mo.spec["clips"]["_"] = {"keys": [{"t": 0, "pose": pose, "feet": feet or {}, "attach": attach}, {"t": 1, "pose": pose, "feet": feet or {}, "attach": attach}]}
        return self.mo.pose("_", 0) / self.size

    def under(self, pose, feet, attach, bones):
        if self.ground is None:
            self.ground = mk_ground(self.k)
        g, M = self.ground, self.M(pose, feet, attach)
        w = np.isin(g.b, [self.names.index(b) for b in bones])
        return float((np.einsum("nj,nj->n", M[g.b[w]][:, 1, :3], g.v[w]) + M[g.b[w]][:, 1, 3]).min()) * 16

    def fist_at(self, M, side):
        i = self.names.index("hand_" + side)
        g = np.array(self.k.life["points"]["weapon_" + side]["at"], float) - self.mo.bones[i][2]
        return (M[i][:, :3] @ g / 16 + M[i][:, 3]) * 16

    def arm(self, pose, side, goal, feet=None, attach=0, near=None, out=.25):
        """The joints of one arm that bring its fist to `goal`, the elbow kept out and down, near how they were."""
        sg = 1 if side == "l" else -1
        ua, la = "upper_arm_" + side, "lower_arm_" + side
        ei, ci = self.names.index(la), self.names.index("chest")
        goal = np.array(goal, float)
        starts = [near] if near else []
        starts += [([-60, 0, 20 * sg], [-50, 0, 0]), ([-140, 0, -10 * sg], [-50, 0, 0]), ([-30, 0, 70 * sg], [-40, 0, 0]), ([20, 0, 20 * sg], [-60, 0, 0]), ([-80, -50 * sg, 10 * sg], [-70, 0, 0])]
        best = None
        for q, s in enumerate(starts):
            a = list(s[0]) + [s[1][0]]

            def miss():
                pose[ua], pose[la] = [r(v, 2) for v in a[:3]], [r(a[3], 2), 0, 0]
                M = self.M(pose, feet, attach)
                d = float(np.linalg.norm(self.fist_at(M, side) - goal))
                e = M[ei][:, 3] * 16                                  # the elbow in the chest's own frame
                c = M[ci][:, :3].T @ (e - M[ci][:, 3] * 16)
                m = d + .3 * max(0.0, self.k.geo["sh"] * (1 - out) - c[0] * sg) + .05 * max(0.0, c[1] - (self.k.geo["sy"] - self.mo.bones[ci][2][1]) - 2)
                if near:
                    m += .002 * sum(abs(x - y) for x, y in zip(a, list(near[0]) + [near[1][0]]))
                return m
            got = miss()
            for step in (30, 15, 8, 4, 2, 1):
                for _ in range(10):
                    moved = False
                    for ax in range(4):
                        for d in (step, -step):
                            o = a[ax]
                            a[ax] = o + d
                            lim = -150 <= a[3] <= -3 if ax == 3 else (-190 <= a[0] <= 75 if ax == 0 else (-80 <= a[1] <= 80 if ax == 1 else -60 <= a[2] * sg <= 125))
                            n = miss() if lim else 1e9
                            if n < got - 1e-4:
                                got, moved = n, True
                            else:
                                a[ax] = o
                    if not moved:
                        break
            if best is None or got < best[0] - (1.0 if q else 0):
                best = (got, list(a))
            if got < .6:
                break
        a = best[1]
        pose[ua], pose[la] = [r(v, 2) for v in a[:3]], [r(a[3], 2), 0, 0]
        return best[0]

    def blade(self, pose, want, feet=None, attach=0, side="r"):
        d, e = (np.array(v, float) for v in want)
        d /= np.linalg.norm(d)
        e = e - d * (e @ d)
        e /= np.linalg.norm(e)
        W = np.stack([np.cross(-e, d), -e, d], 1)
        M = self.M(pose, feet, attach)
        pose["hand_" + side] = euler_of(M[self.names.index("lower_arm_" + side)][:, :3].T @ W)

    def keys(self, name, moments):
        out, near = [], {}
        for m in moments:
            pose = {b: list(v) for b, v in both(m.get("pose", {})).items()}
            feet, at = m.get("feet"), m.get("attach", 0)
            for side in "rl":
                goal = m.get(side.upper())
                if goal is not None:
                    q = self.arm(pose, side, goal, feet, at, near.get(side))
                    for _ in range(4):                                # what is set down there stands on the ground, not in it
                        low = self.under(pose, feet, at, self.set_down[side]) if side in self.set_down and goal[1] < 9 else 0.0
                        if low >= -.2:
                            break
                        goal = (goal[0], goal[1] - low, goal[2])
                        q = self.arm(pose, side, goal, feet, at, (pose["upper_arm_" + side][:3], pose["lower_arm_" + side]))
                    if q > 1.0:
                        self.bad.append("%s @%.2f %s misses by %.1f" % (name, m["t"], side, q))
                if "upper_arm_" + side in pose:
                    near[side] = (pose["upper_arm_" + side][:3], pose.get("lower_arm_" + side, [0, 0, 0]))
            if m.get("blade"):
                self.blade(pose, m["blade"], feet, at)
            if m.get("palm"):
                self.blade(pose, m["palm"], feet, at, "l")
            q = {"t": m["t"], "pose": pose}
            if feet:
                q["feet"] = feet
            if "attach" in m:
                q["attach"] = at
            out.append(q)
        # an angle written the long way round would spin the joint between two keys
        for a, b in zip(out, out[1:]):
            for n, v in b["pose"].items():
                w = a["pose"].get(n, [0, 0, 0])
                if n == "body" or n.startswith("oath"):
                    continue
                for alt in ([v[0], v[1], v[2]], [180 - v[0], v[1] + 180, v[2] + 180]):
                    alt = [x - 360 * round((x - y) / 360) for x, y in zip(alt, w)]
                    if sum(abs(x - y) for x, y in zip(alt, w)) < sum(abs(x - y) for x, y in zip(v, w)) - .1:
                        v[:3] = [r(x, 2) for x in alt]
        return out

    def once(self, name, moments, cycle):
        self.k.clips[name] = {"once": True, "cycle_s": cycle, "keys": self.keys(name, moments)}

    def held(self, m):
        """One moment as a pose for a loop."""
        q = self.keys("loop", [dict(m, t=0)])[0]
        return q["pose"], q.get("feet")


def dragged(k, side="l", tip=(15.0, -26.0)):
    """A wing that is not folded any more but trails: the turn of its joints at which the ends of its fingers lie on the
    ground beside and behind it, clear of the leg. {bone: pose}."""
    P = Poser(k)
    sg = 1 if side == "l" else -1
    names = P.names
    tips = ["wing2%s_%s" % (c, side) for c in "abcd"]
    ids = [names.index(t) for t in tips]
    g = mk_ground(k)
    w = np.isin(g.b, [i for i, n in enumerate(names) if n.startswith("wing") and n.endswith("_" + side)])
    b, v = g.b[w], g.v[w]
    fine = {i: v[b == i][np.argmax(np.linalg.norm(v[b == i], axis=1))] for i in ids}

    def pose(a):
        out = {"wing0_" + side: [a[0], a[1] * sg, a[2] * sg], "wing1_" + side: [0, a[3] * sg, a[4] * sg]}
        for j, t in enumerate(tips):
            out[t] = [0, r((a[5] - a[6] * j) * sg, 2), r(a[7] * sg, 2)]
        return out

    def bad(a):
        M = P.M(pose(a)) * P.size
        q = np.einsum("nij,nj->ni", M[b][:, :, :3], v) + M[b][:, :, 3]
        T = np.array([M[i][:, :3] @ fine[i] + M[i][:, 3] for i in ids]) * 16 / P.size
        q = q * 16 / P.size
        return (float(np.abs(T[:, 1]).mean()) * 1.2 + 3 * float(np.clip(-q[:, 1], 0, None).mean()) + 2 * max(0.0, -float(q[:, 1].min()) - .4) + .25 * float(np.abs(T[:, 0] * sg - tip[0]).mean()) + .2 * float(np.abs(T[:, 2] - tip[1]).mean())
                + 1.5 * float(np.clip(6.5 - q[:, 0] * sg, 0, None).mean()) + .15 * float(np.clip(q[:, 1] - 26, 0, None).mean()) + 2e-3 * sum(abs(x) for x in a))
    best = None
    for z in (-30, 20, 60):
        for y in (30, 70):
            for e in (20, 70, -30):
                a = [0, y, z, e, 0, 60 - e, 4, 0]
                q = bad(a)
                for step in (24, 12, 6, 3):
                    for _ in range(3):
                        for c in range(8):
                            for d in (-step, step):
                                a[c] += d
                                n = bad(a) if abs(a[4]) <= 25 and abs(a[7]) <= 14 and 2 <= a[6] <= 20 and -30 <= a[3] <= 110 else 1e9
                                if n < q:
                                    q = n
                                else:
                                    a[c] -= d
                if best is None or q < best[0]:
                    best = (q, list(a))
    return {n: [r(x, 2) for x in v] for n, v in pose(best[1]).items()}


def mk_ground(k):
    import monster_kit as mk
    return mk._Ground(dict(k.spec(), clips={"_": {"pose": {}}}))
