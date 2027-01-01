"""The lords of the halls: a body for every boss (docs/prod/creatures/BOSSES.md), no two alike and none borrowed.

Every one answers the same three questions with its whole outline: `rear` (one limb or weapon high, held: parry it),
`rear2` (low and wide: no parry) and `gaze` (still, the head forward: look away). `feint` begins as the one and ends as
the other (`feint` in the file says when: `turn` it changes, `end` it is ready, and what blow follows: `hit` another clip,
or the rest of this one). `blow` is the plain stroke between them, wound up and struck in one clip; it has none of the
three shapes. `reel` is how it staggers. After its fall comes its end: AFTER writes on what lies there."""
from lord_kit import *                                              # noqa: F401,F403
import lord_event_clips
import copy

from beast_kit import beast_clips, on_head, ridge, topline
from monsters_beasts import drake
from monsters_dead import longhair

SPECIES, AFTER = {}, {}


def lord(f):
    SPECIES[f.__name__] = f
    return f


class After:
    """What still happens when it lies: the fall is written, this goes on from its last key. Times are shares of the scene."""
    N = 24

    def __init__(self, spec, clip):
        import falls
        self.f, self.spec, self.clip = falls, dict(spec, clips={"_": clip}), clip
        self.mo, self.size = pm.Motion(self.spec), spec.get("size", 1.0)
        self.names = [b[0] for b in self.mo.bones]
        self.fell = clip["cycle_s"]
        self.last = clip["keys"][-1]
        self.M = self.mo.pose("_", 1.0)

    def scene(self, s):
        whole = self.fell + s
        for q in self.clip["keys"]:
            q["t"] = r(q["t"] * self.fell / whole, 4)
        self.keys = []
        for i in range(1, self.N + 1):
            u = i / self.N
            self.keys.append((u, dict(copy.deepcopy(self.last), t=r((self.fell + s * u) / whole, 4))))
        self.clip["cycle_s"] = r(whole, 2)
        self.share = self.fell / whole                                # of the clip that is the fall
        self.done = [k for _, k in self.keys]

    def hold(self, *bones):
        """What the fall let go of too early."""
        for q in self.clip["keys"] + self.done:
            for b in bones:
                q["pose"][b] = list(self.spec_stand.get(b, [0, 0, 0]))

    def drape(self, bones, start, lands, starts=None, aside=50):
        """Cloth falls after the body, over it and down to the ground: `bones` from its hem's root on, let go at `start`,
        lying at `lands` (shares of the fall)."""
        import monster_kit as mk
        g = mk._Ground(self.spec)
        ids = [self.names.index(b) for b in bones]
        cloth = np.isin(g.b, ids)
        end = self.clip["keys"][-1]
        first = {b: (list(end["pose"].get(b, [0, 0, 0])) + [0, 0, 0])[:3] for b in bones}
        top = {}
        W = np.einsum("nij,nj->ni", self.M[g.b][:, :, :3], g.v) + self.M[g.b][:, :, 3]
        cell = .10 * self.size
        for q, inside in zip(W, cloth):
            if not inside:
                for dx in (-1, 0, 1):
                    for dz in (-1, 0, 1):
                        c = (int(q[0] // cell) + dx, int(q[2] // cell) + dz)
                        top[c] = max(top.get(c, 0.0), q[1])
        now = {b: list(v) for b, v in first.items()}

        def bad():
            self.mo.spec["clips"]["_"] = {"keys": [dict(end, t=0, pose=dict(end["pose"], **now)), dict(end, t=1, pose=dict(end["pose"], **now))]}
            M = self.mo.pose("_", 0)
            q = np.einsum("nij,nj->ni", M[g.b[cloth]][:, :, :3], g.v[cloth]) + M[g.b[cloth]][:, :, 3]
            on = np.array([top.get((int(x // cell), int(z // cell)), 0.0) for x, z in q[:, [0, 2]]])
            up = q[:, 1] - on
            return float(np.mean(np.maximum(q[:, 1], 0))) + 3.0 * float(np.mean(np.maximum(-up + .02, 0))) + 4 * max(0.0, -float(q[:, 1].min()) - .02) + 2.5e-4 * sum(abs(x) for v in now.values() for x in v)
        best = bad()
        for s in starts or []:                                        # a long skirt has several ways to lie: begin from the best of these
            was = {b: list(v) for b, v in now.items()}
            for b, x in zip(bones, s):
                now[b][0] = first[b][0] + x
            q = bad()
            if q < best - 1e-5:
                best = q
            else:
                now.update(was)
        for step in (30, 30, 15, 8, 4, 2):
            for b in bones:
                for c in (0, 2, 1):
                    for d in (-step, step):
                        while abs(now[b][c] + d) < (95 if c == 0 else aside):
                            now[b][c] += d
                            q = bad()
                            if q < best - 1e-5:
                                best = q
                            else:
                                now[b][c] -= d
                                break
        n = len(self.clip["keys"]) - 1
        for i, q in enumerate(self.clip["keys"]):
            w = self.f.at([(start, 0), (lands, 1, "in")], i / n)
            for b in bones:
                a = (list(q["pose"].get(b, [0, 0, 0])) + [0, 0, 0])[:3]
                q["pose"][b] = [r(x + (y - x) * w, 1) for x, y in zip(a, now[b])]
        self.last = self.clip["keys"][-1]
        self.mo.spec["clips"]["_"] = self.clip
        self.M = self.mo.pose("_", 1.0)

    def shins_down(self, start=.45, lands=.80):
        """Who lies has his feet on the ground too, not a hand's breadth or two over it: knee and ankle give until they are."""
        import monster_kit as mk
        g = mk._Ground(self.spec)
        end = self.clip["keys"][-1]
        up = float(self.spec["stature"]["height"]) / 1.8
        for q in self.mo.legs:
            leg = q["name"]
            if leg not in end.get("feet", {}):
                continue
            w = np.isin(g.b, q["ids"])
            b, v, foot = g.b[w], g.v[w], (g.b[w] == q["ids"][-1])
            first = (list(end["feet"][leg]) + [0, 0, 0, 0])[:4]
            now = list(first)

            def cost():
                feet = dict(end["feet"], **{leg: now})
                self.mo.spec["clips"]["_"] = {"keys": [dict(end, t=0, feet=feet), dict(end, t=1, feet=feet)]}
                M = self.mo.pose("_", 0)
                y = np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]
                at_ = [M[i][:, 3] for i in q["ids"]]
                whole = sum(float(np.linalg.norm(c - a)) for a, c in zip(at_, at_[1:]))
                far = float(np.linalg.norm(at_[-1] - at_[0])) / max(1e-6, whole)
                return max(0.0, float(y[foot].min()) - .01 * up) + .25 * max(0.0, float(y[foot].max()) - .30 * up) + 4 * max(0.0, -float(y.min()) - .02 * up) + 12 * max(0.0, far - .92) + 4e-4 * up * (sum(abs(a - c) for a, c in zip(now[:3], first)) + .05 * abs(now[3] - first[3]))
            def settle():
                best = cost()
                for step in (6, 3, 1.5, .7):
                    for _ in range(6):
                        moved = False
                        for c in range(4):
                            for d in (step, -step):
                                d = d * 6 if c == 3 else d
                                now[c] += d
                                n = cost()
                                if n < best - 1e-5 and (c != 3 or abs(now[3] - first[3]) <= 70):
                                    best, moved = n, True
                                else:
                                    now[c] -= d
                        if not moved:
                            break
                return best
            best = settle()
            if best > .10 * up:                                       # caught with the shin in the air: look for a place for it from other sides
                kept = list(now)
                for dx, dz in ((0, -9), (0, 9), (9, 0), (-9, 0), (8, -8), (-8, -8)):
                    now[:] = [first[0] + dx, first[1] - 6, first[2] + dz, first[3]]
                    b2 = settle()
                    if b2 < best:
                        best, kept = b2, list(now)
                now[:] = kept
            n = len(self.clip["keys"]) - 1
            for i, k in enumerate(self.clip["keys"]):
                u = self.f.at([(start, 0), (lands, 1)], i / n)
                if u > 0 and leg in k.get("feet", {}):
                    k["feet"] = dict(k["feet"], **{leg: [r(x + (y - z) * u, 2) for x, y, z in zip((list(k["feet"][leg]) + [0, 0, 0, 0])[:4], now, first)]})
        self.last = self.clip["keys"][-1]
        self.mo.spec["clips"]["_"] = self.clip
        self.M = self.mo.pose("_", 1.0)

    def feet_out(self, most=.02):
        """No foot goes through the floor on the way down."""
        import monster_kit as mk
        g = mk._Ground(self.spec)
        for q in self.clip["keys"]:
            for n in q.get("feet", {}):
                ids = [i for i, b in enumerate(self.names) if b.startswith(n)]
                w = np.isin(g.b, ids)
                for _ in range(3):
                    self.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
                    M = self.mo.pose("_", 0)
                    low = float((np.einsum("nj,nj->n", M[g.b[w]][:, 1, :3], g.v[w]) + M[g.b[w]][:, 1, 3]).min())
                    if low > -most:
                        break
                    v = (list(q["feet"][n]) + [0] * 4)[:4]
                    v[1] = r(v[1] - low * 16 / self.size, 2)
                    q["feet"][n] = v

    def turn(self, t0, t1, to):
        for b, v in to.items():
            a = self.done[0]["pose"].get(b, [0, 0, 0])
            for u, q in self.keys:
                w = self.f.at([(t0, 0), (t1, 1)], u)
                q["pose"][b] = [r(x + (y - x) * w, 1) for x, y in zip(a[:3], v[:3])]

    def turn_on(self, t0, t1, to):
        """The same from wherever it has got to."""
        for b, v in to.items():
            for u, q in self.keys:
                w = self.f.at([(t0, 0), (t1, 1)], u)
                if w > 0:
                    q["pose"][b] = [r(x + (y - x) * w, 1) for x, y in zip(q["pose"].get(b, [0, 0, 0])[:3], v[:3])]

    def at(self, bone):
        return self.M[self.names.index(bone)][:, 3].copy()

    def axis(self, bone, v):
        return self.M[self.names.index(bone)][:, :3] @ np.array(v, float) / self.size

    @staticmethod
    def flat(v):
        v = np.array([v[0], 0, v[2]])
        n = np.linalg.norm(v)
        return v / n if n > .05 else np.array([0, 0, 1.0])

    def before(self, s, keys):
        """What it still does before it falls: `s` seconds of the keys the maker wrote (the last of them as it stands)."""
        whole = self.fell + s
        for q in self.clip["keys"]:
            q["t"] = r((s + q["t"] * self.fell) / whole, 4)
        self.spec["clips"]["_b"] = {"keys": keys}
        names, new = sorted({b for q in keys + self.clip["keys"] for b in q["pose"]}), []
        n = 14
        for i in range(n):
            u = i / n
            k = max(j for j in range(len(keys)) if keys[j]["t"] <= u + 1e-9)
            a, b = keys[k], keys[min(k + 1, len(keys) - 1)]
            w = self.f.at([(a["t"], 0), (max(b["t"], a["t"] + 1e-3), 1)], u)
            six = lambda q, c: (list(q.get(c, [])) + [0] * 6)[:6]      # noqa: E731
            q = {"t": r(s * u / whole, 4), "pose": {c: [r(x + (y - x) * w, 2) for x, y in zip(six(a["pose"], c), six(b["pose"], c))] for c in names}}
            q["feet"] = {c: [r(x + (y - x) * w, 2) for x, y in zip((list(a.get("feet", {}).get(c, [])) + [0] * 4)[:4], (list(b.get("feet", {}).get(c, [])) + [0] * 4)[:4])] for c in sorted(set(a.get("feet", {})) | set(b.get("feet", {})))}
            new.append(q)
        self.clip["keys"][:0] = new
        self.clip["cycle_s"] = r(whole, 2)
        for g in self.spec["falls"]:
            g[0] = r((s + g[0] * self.fell) / whole, 3)
        self.fell = whole

    def roll(self, bone, path, keys=None):
        """A thing let go (a wheel's axle is the bone's x) sent along `path`: [(t, metres, {roll, lean, yaw})], the first
        where it is; whatever it hung from goes its own way. `keys` [(t, key)]: the scene's, if none are given."""
        i = self.names.index(bone)
        p = self.mo.par[i]
        R0, near = None, self.last["pose"].get(bone, [0, 0, 0])[:3]

        def world(d):
            y, l, w = (math.radians(d[c]) for c in ("yaw", "lean", "roll"))
            if d.get("lying"):                                        # what stands upright by itself and rolls on its side: a pot, a drum
                return pm.euler([0, y, 0]) @ pm.euler([0, 0, l]) @ pm.euler([w, 0, 0]) @ pm.euler([0, 0, math.pi / 2])
            return pm.euler([0, y, 0]) @ pm.euler([0, 0, l]) @ pm.euler([w, 0, 0])
        for u, q in keys or self.keys:
            self.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
            M = self.mo.pose("_", 0)
            Rp, op = M[p][:, :3] / self.size, M[p][:, 3]
            if R0 is None or u <= path[0][0]:
                R0 = M[i][:, :3] / self.size
                if path[0][1] is None:
                    start = M[i][:, 3].copy()
            if u <= path[0][0]:
                continue
            k = max(j for j in range(len(path)) if path[j][0] <= u + 1e-9)
            a, b = path[k], path[min(k + 1, len(path) - 1)]
            w = (u - a[0]) / max(1e-6, b[0] - a[0]) if b is not a else 0
            pa, pb = (start if c[1] is None else c[1](start) if callable(c[1]) else c[1] for c in (a, b))
            at_ = pa + (pb - pa) * w
            Ra, Rb = (R0 if c[2] is None else world(c[2]) @ R0 if c[2].get("from_here") else world(c[2]) for c in (a, b))
            if a[2] is not None and b[2] is not None and not a[2].get("from_here") and not b[2].get("from_here"):
                R = world({c: a[2][c] + (b[2][c] - a[2][c]) * w for c in a[2]})
            else:
                R = self.f.between(Ra, Rb, w)
            near = self.f.eul(Rp.T @ R, near)
            off = Rp.T @ (at_ - op) / self.size * 16 - np.array(self.mo.loc[i])
            q["pose"][bone] = [r(x, 1) for x in near] + [r(x, 2) for x in off]

    def close(self):
        self.clip["keys"] += self.done


def thing_low(spec, M, parts):
    """The lowest point of the pieces called so, metres."""
    import fnmatch
    import monster_kit as mk
    mesh, g, keep = pm.Mesh(spec), mk._Ground(spec), []
    for st in mesh.strips:
        keep += [any(fnmatch.fnmatchcase(st["part"], q) for q in parts)] * ((len(st["a"]) - 1) * 4 * (2 if st["two"] else 1))
    w = np.array(keep)
    return float((np.einsum("nj,nj->n", M[g.b[w]][:, 1, :3], g.v[w]) + M[g.b[w]][:, 1, 3]).min())


def after(spec, first=None):
    """Called by falls.dress when the fall is written."""
    f = AFTER.get(spec["id"])
    if f:
        clip = spec["clips"]["dead"]
        A = After(spec, clip)
        A.spec_stand = spec["clips"]["stand"]["pose"]
        A.share, A.done, A.first = 1.0, [], first
        if {q["name"] for q in A.mo.legs} == {"leg_l", "leg_r"}:
            A.shins_down()
        f(spec, clip, A)
        if {q["name"] for q in A.mo.legs} == {"leg_l", "leg_r"}:
            A.feet_out()
        A.close()
        # every key names the same bones
        used = sorted({b for q in clip["keys"] for b in q["pose"]})
        for q in clip["keys"]:
            for b in used:
                q["pose"].setdefault(b, [0, 0, 0])
            for b in used:
                if any(len(k["pose"].get(b, [])) > 3 for k in clip["keys"]):
                    q["pose"][b] = (list(q["pose"][b]) + [0, 0, 0])[:6]
        for g in spec.get("falls", []):
            g[0] = r(g[0] * A.share, 3)
    t = spec.get("trophy")
    if t:                                                             # where the thing lies that one takes: metres, in the body's own frame
        mo = pm.Motion(spec)
        i = [b[0] for b in mo.bones].index(t["bone"])
        M = mo.pose("dead", 1.0)[i]
        t["at"] = [r(x, 3) for x in M[:, :3] @ (np.array(t.pop("on"), float) - mo.bones[i][2]) / 16 + M[:, 3]]
        t["low"] = r(thing_low(spec, mo.pose("dead", 1.0), t["parts"]), 3)       # how far it falls when the body is not there any more
    return spec


def end_of(sid):
    def put(f):
        AFTER[sid] = f
        return f
    return put


def ring_of(cx, cy, cz, R, w, plane="yz", n=12, squash=1.0):
    pts = []
    for i in range(n + 1):
        a = math.tau * i / n
        s, c = math.sin(a) * R, math.cos(a) * R * squash
        pts.append([cx, cy + c, cz + s, w, w] if plane == "yz" else ([cx + s, cy, cz + c, w, w] if plane == "xz" else [cx + s, cy + c, cz, w, w]))
    return pts


def leaves(k, parts, bone, on):
    """The one thing taken from the body by hand: its pieces, and a coat without them for when it has been."""
    k.extra["trophy"] = {"parts": parts, "bone": bone, "on": [r(v) for v in on]}
    k.coats["taken"] = {"paint": [{"mode": "cut", "parts": parts}]}
    import fnmatch
    every = sorted({p["name"] for p in k.parts})
    k.coats["alone"] = {"paint": [{"mode": "cut", "parts": [n[:-2] + "_*" if n.endswith("_l") else n for n in every if not any(fnmatch.fnmatchcase(n, g) for g in parts)]}]}      # it lies there though the body is gone


def lord_clips(k, P, hold, walk, osc, breath=4.4, stride=1.35, run=2.5, duty=.62):
    """stand, walk and run from one way to hold itself."""
    u = k.u
    pose, feet = P.held(hold)
    k.loop("stand", pose, osc, breath, feet=feet)
    legs = lambda d, l: {"duty": d, "lift": r(l * u, 2), "tuck": 34, "contact": {"leg_l": 0, "leg_r": .5}}      # noqa: E731
    L = k.geo["hip"] / 16
    for n, st, d, lift, lean, sw in (("walk", stride, duty, 1.6, 3, 1.0), ("run", run, .42, 2.8, 12, 1.8)):
        q, _ = P.held(dict(walk, pose=mix(walk.get("pose", {}), {"chest": [lean, 0, 0], "head": [-lean * .6, 0, 0]})))
        k.clips[n] = {"stride": r(st * L, 2), "legs": legs(d, lift), "pose": q,
                      "osc": [{"bone": "body", "ch": "y", "amp": r(.32 * u * sw), "k": 2, "at": .2}, {"bone": "body", "ch": "rz", "amp": r(2.0 * sw), "at": .25}, {"bone": "body", "ch": "ry", "amp": r(4 * sw)}, {"bone": "chest", "ch": "ry", "amp": r(-6 * sw)},
                              {"bone": "head", "ch": "ry", "amp": r(3 * sw)}, {"bone": "upper_arm_r", "ch": "rx", "amp": r(-5 * sw)}, {"bone": "upper_arm_l", "ch": "rx", "amp": r(4 * sw)}] + [o for o in osc if any(b.startswith("sway") for b in [o.get("bone", "")])]}


def own_shape(P, k, new, first, back):
    """The false stroke told from the true one by its outline: the clip `feint`, as it was made, gets other moments up to its turn.
    `first`: the first of its old keys that stays; `back`: the moment of that key. Everything from there on is as it was. An arm
    comes to a place by more than one turn of the shoulder: each is found from how it stands and from how it goes on, and passes
    from the one to the other where that moves it least."""
    c = k.clips["feint"]
    s0, late = c["keys"][0], [q for q in c["keys"] if q["t"] >= first - 1e-6]
    at = lambda q: dict({"t": q["t"], "pose": q["pose"]}, **({"feet": q["feet"]} if "feet" in q else {}))      # noqa: E731
    more = {n: back[n] for n in ("A", "T", "Hr", "Hl") if n in back}   # forge thrall: where the anvil is
    ahead = P.keys("feint", [dict(at(s0), **more)] + new)[1:]
    behind = P.keys("feint", [dict(at(late[0]), **more)] + new[::-1])[1:][::-1]

    def near(v, w):
        return [r(x - 360 * round((x - y) / 360), 2) for x, y in zip(v[:3], w[:3])] + list(v[3:])
    rows = [dict(q, pose=dict(q["pose"])) for q in ahead]
    for side in "rl":
        ours = lambda n: n.endswith(("arm_" + side, "hand_" + side)) or side == "r" and n.startswith(("chain", "anvil"))      # noqa: E731
        best = None
        for cut in range(len(new) + 1):
            way = [s0] + ahead[:cut] + behind[cut:] + [late[0]]
            cost = sum(sum(((x - y + 180) % 360 - 180) ** 2 for n in b["pose"] if n.startswith(("upper", "lower")) and ours(n) for x, y in zip(b["pose"][n], a["pose"].get(n, [0, 0, 0]))) / (b["t"] - a["t"]) for a, b in zip(way, way[1:]))
            if best is None or cost < best[0] - 1:
                best = (cost, cut)
        for i in range(best[1], len(new)):
            rows[i]["pose"].update({n: v for n, v in behind[i]["pose"].items() if ours(n)})
    goes = late[0]
    rows = [dict(s0, pose=dict(s0["pose"]))] + rows
    for q in rows[::-1]:                                               # no joint the long way round, told from the key that stays
        q["pose"] = {n: v if n == "body" or n.startswith(("mask_", "lids_")) else near(v, goes["pose"].get(n, [0, 0, 0])) for n, v in q["pose"].items()}
        goes = q
    c["keys"] = rows + late


# ------------------------------------------------------------------ the barrow king

@lord
def boss_barrow_king():
    k = Kit("boss_barrow_king", "The barrow king: a head taller than any man, dry as his own roof-beams, in the grave-gold they gave him: scaled corselet, arm-rings to the elbow, the crown. In his left fist the oath-ring his men swore on. When the blade goes up the hand opens, as it did for each of them.", .22)
    H = 37.0
    biped(k, H=H, hip=.475, sh=5.3, shy=.775, fore=(.5, 1.5), chest=(3.7, 2.4), waist=(2.5, 1.8), hips=(2.7, 1.9), head=(1.95, 2.45, 2.15), arm=.345, thick=.80, splay=.7, hipx=1.9, arm_r=(1.05, .8, .88, .6), leg_r=(1.3, .95, .98, .68), hand=1.08, fingers=4,
          foot=(.95, 2.2, .6), neck_y=30.0, head_y=33.4, foot_mat="hide", trouser="hose", round=.44)
    std_mats(k, skin="#7a786c", deep="#3f3e38", light="#a3a08f", inner="#54443c", glow="#74cdf5", gold="#a57d31", gold_deep="#573b17", gold_lite="#cfa94f", garnet="#8c1f22", iron="#5b5f63", iron_deep="#33363a", iron_lite="#8f979c", rust="#5f3a24",
             cloak="#43201f", cloak_deep="#241112", hem="#8a6a2c", fur="#4a4138", fur_deep="#2a241f", hair="#b9b6a8", hair_deep="#7b776a", hose="#39382f", hose_deep="#22211c", hide="#41301f", hide_deep="#251a11", rag="#5a4a35", rag_deep="#332a1e", frost="#cfe2ea", rune="#74cdf5", tooth="#b7ad8c")
    for m, kd, f in (("gold", "metal", dict(grain=.12, top=.12, under=.24, edge=.14)), ("garnet", "metal", {}), ("iron", "metal", dict(grain=.12)), ("cloak", "cloth", dict(grain=.10, streak=3)), ("fur", "hair", dict(grain=.26, streak=3)), ("hair", "hair", dict(grain=.18, streak=5)),
                     ("hose", "cloth", {}), ("hide", "leather", {}), ("rag", "cloth", {}), ("rune", "ember", dict(grain=0, top=0, under=0, edge=0)), ("glow", "ember", dict(grain=0, top=0, under=0, edge=0))):
        k.mat(m, kd, **f)
    face(k, crown=.90, nose="none", ear="round", eye=(.43, .05, .17, .11), eye_mat="glow", jaw=(.78, .38, .96), brow=(.90, .24, .18), cheek=.92, front=.84)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    s = g["hand_s"]
    kn, ank, hx, fx = g["knee"], g["ank"], g["hx"], g["foot"][0]
    # the ring hand has joints of its own
    one_hand(k, ["finger*", "palm_l", "thumb_l"])
    fingers_that_open(k, "l")
    k.bone("oath", [wx - .55 * s, wyy - 1.35 * s, wz + .1 * s], "hand_l")
    k.tube("oathring", "gold", "oath", ring_of(wx - .55 * s, wyy - 1.35 * s, wz + .1 * s, 1.75, .30, n=14), smooth=2, lopsided=True)
    for i, a in enumerate((.0, 2.1, 4.2)):
        k.block("oathstone%d" % i, "garnet" if i else "rune", "oath", [wx - .55 * s, wyy - 1.35 * s + math.cos(a) * 1.78, wz + .1 * s + math.sin(a) * 1.78], (.36, .36, .36), c=.12, lopsided=True, **({"loose": [.4, .4]} if not i else {}))
    # corselet: gold scales over a hide coat, open at the ribs where the worms were
    k.slices("corselet", "gold", "chest", [(sy + 1.1, 0, fs * .8, 3.5, 2.3, {"bone": "chest"}), (sy - .8, 0, fs * .8, 4.75, 2.95, {"bone": "chest"}), (cy, 0, .35, 4.35, 3.0, {"bone": "chest"}), (wy + .4, 0, .1, 3.35, 2.5, {"bone": "spine"}), (hip + 1.2, 0, .05, 3.4, 2.55, {"bone": "body"})], c=1.15, smooth=2, bulge=.2, two_sided=True, caps=[False, False])
    for i in range(4):
        y0 = hip + 2.0 - i * 1.55
        k.slices("scale_skirt%d" % i, "gold", "body", [(y0 + .5, 0, .05, 3.35 + .2 * i, 2.5 + .17 * i), (y0 - 1.35, 0, .05, 3.75 + .24 * i, 2.85 + .2 * i)], c=1.05, two_sided=True, caps=[False, False])
    k.tint("gold_deep", .95, ["corselet", "scale_skirt*"], spots={"scale": 1.7, "max": .24, "min": -1, "kind": "cells", "seed": 5})
    k.tint("gold_lite", .75, ["corselet", "scale_skirt*"], spots={"scale": 1.7, "min": .80, "kind": "cells", "seed": 5})
    k.tint("hide_deep", .9, ["corselet"], spots={"scale": 3.2, "min": .70, "seed": 23})
    k.cut(["scale_skirt2", "scale_skirt3"], spots={"scale": 1.6, "min": .66, "seed": 12, "stretch": [1, .5, 1]})
    k.slices("wargirdle", "hide", "body", [(hip + 2.2, 0, .1, 3.62, 2.75), (hip + .9, 0, .1, 3.66, 2.78)], c=1.1)
    k.block("buckle", "gold", "body", [0, hip + 1.55, 2.95], (1.35, .85, .28), c=.35)
    k.block("bucklestone", "garnet", "body", [0, hip + 1.55, 3.25], (.45, .4, .12), c=.15)
    k.tube("torque", "gold", "chest", [[1.0, g["neck_y"] - .6, fs + 2.5, .42, .42], [2.1, g["neck_y"] - .1, fs + 1.4, .4, .4], [2.3, g["neck_y"] + .4, fs - .6, .36, .36], [0, g["neck_y"] + .6, fs - 2.1, .34, .34], [-2.3, g["neck_y"] + .4, fs - .6, .36, .36], [-2.1, g["neck_y"] - .1, fs + 1.4, .4, .4], [-1.0, g["neck_y"] - .6, fs + 2.5, .42, .42]], smooth=2, lopsided=True)
    k.block("torqueend_l", "gold", "chest", [.95, g["neck_y"] - .75, fs + 2.65], (.55, .55, .45), c=.2)
    # a breast chain of three lords' brooches
    for i, x in enumerate((-2.3, 0, 2.3)):
        k.block("brooch%d" % i, "gold", "chest", [x, cy + 2.7 - .55 * (x == 0), 3.0 - .1 * abs(x)], (.78, .78, .22), c=.4, rot=[-8, x * 6, 0], lopsided=True)
        k.block("broochstone%d" % i, "garnet", "chest", [x, cy + 2.7 - .55 * (x == 0), 3.24 - .1 * abs(x)], (.32, .32, .1), c=.12, rot=[-8, x * 6, 0], lopsided=True)
    # arms bare to the shoulder but for the gold: he was the ring-giver
    for i, t in enumerate((.30, .46, .62)):
        x, y, z = [lerp(a, b, t) for a, b in zip((ax, ay, az), (ex, ey, ez))]
        k.slices("armring%d_l" % i, "gold", "upper_arm_l", [(y + .42, x, z, 1.02 - .1 * i, 1.08 - .1 * i), (y - .22, x, z, 1.04 - .1 * i, 1.1 - .1 * i)], c=.42, smooth=2)
    for i, t in enumerate((.42, .60, .78)):
        x, y, z = [lerp(a, b, t) for a, b in zip((ex, ey, ez), (wx, wyy, wz))]
        k.slices("wristring%d_l" % i, "gold", "lower_arm_l", [(y + .45, x, z, .92 - .08 * i, .98 - .08 * i), (y - .35, x, z, .95 - .08 * i, 1.0 - .08 * i)], c=.4, smooth=2)
    k.tint("gold_deep", .8, ["armring*", "wristring*", "torque", "oathring"], spots={"scale": .5, "min": .60, "seed": 7, "stretch": [1, 1, .3]})
    # the cloak drags; bearskin over the shoulders, gold thread in the hem, frost on what lies on the floor
    k.slices("bearskin", "fur", "chest", [(sy + 2.5, 0, fs - .7, 2.7, 1.9), (sy + 1.5, 0, fs - .7, 5.4, 2.9), (sy - .6, 0, fs - .9, 6.9, 3.5), (sy - 3.2, 0, fs - 1.6, 6.6, 3.1)], c=1.5, two_sided=True, caps=[False, False], smooth=2)
    k.cut(["bearskin"], z=[fs + 1.0, 99], ax=[0, 2.9])
    k.fringe(["bearskin"], sy - 1.2, sy - 3.4)
    k.tint("fur_deep", .7, ["bearskin"], spots={"scale": .7, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    for sd, x in (("a", 3.6), ("b", -3.6)):
        k.block("claspdisc_" + sd, "gold", "chest", [x, sy + .7, fs + 2.55], (1.0, 1.0, .28), c=.5, rot=[-16, 14 if x > 0 else -14, 0], lopsided=True)
    k.bone("sway0", [0, sy - 1, -2.6], "chest")
    k.bone("sway1", [0, hip - 2, -4.4], "sway0")
    k.bone("sway2", [0, 7.5, -5.5], "sway1")
    k.slices("cloak", "cloak", "sway0", [(sy + .6, 0, -2.1, 4.6, .5, {"bone": "sway0"}), (cy, 0, -3.5, 5.4, .45, {"bone": "sway0"}), (hip + 1, 0, -4.3, 5.7, .4, {"bone": "sway0"}), (hip - 6, 0, -5.0, 6.2, .35, {"bone": "sway1"}), (7.0, 0, -5.5, 6.5, .32, {"bone": "sway2"}), (4.0, 0, -5.9, 6.7, .3, {"bone": "sway2"}), (.9, 0, -7.0, 6.9, .3, {"bone": "sway2"})], c=.15, two_sided=True, caps=[False, False], smooth=2, loose=[.02, .5])
    k.fringe(["cloak"], 3.4, .5)
    k.tint("cloak_deep", .75, ["cloak"], spots={"scale": 2.0, "min": .52, "seed": 9, "stretch": [1.2, .16, 1.2]})
    for y in (6.6, 5.2):
        k.tint("hem", .95, ["cloak"], y=[y - .24, y + .24])
    k.tint("hem", .95, ["cloak"], y=[5.3, 6.5], spots={"scale": 1.0, "min": .58, "seed": 3, "kind": "weave"})
    k.cut(["cloak"], y=[0, hip], spots={"scale": 1.6, "min": .80, "seed": 3, "kind": "cells"})
    # what is under the gold: a coat gone to strips, hose bound with thongs
    k.bone("sway", [0, hip - .4, 0], "body")
    k.slices("undercoat", "rag", "sway", [(hip - 1.0, 0, 0, 3.5, 2.6), (hip - 5.5, 0, 0, 4.0, 3.1), (hip - 9.0, 0, 0, 4.2, 3.3)], c=1.0, two_sided=True, caps=[False, False], loose=[0, .5])
    k.fringe(["undercoat"], hip - 4.6, hip - 9.2)
    k.tint("rag_deep", .7, ["undercoat"], spots={"scale": .9, "min": .5, "seed": 14, "stretch": [1, .2, 1]})
    k.tint("hose_deep", .9, ["leg_*"], y=[ank, kn - .6], spots={"scale": .55, "min": .52, "seed": 4, "stretch": [.5, 1.2, .5]})
    for i in range(5):
        y = ank + 1.0 + i * 1.3
        k.tint("hide", 1, ["leg_*"], y=[y - .17, y + .17])
    # the crown: a warrior's helm-ring with four boar-topped plates, garnets, and what is left of the hair under it
    longhair(k, "hair", y1=hy - hh * 2.7)
    k.tint("hair_deep", .6, ["hair"], spots={"scale": .45, "min": .5, "seed": 12, "stretch": [1, .15, 1]})
    cy0 = hy + hh * .50
    k.slices("crown", "gold", "head", [(cy0 + 1.0, 0, hz - .05, hw * 1.20, hd * 1.18), (cy0 - .45, 0, hz - .05, hw * 1.22, hd * 1.20)], c=hw * .42, two_sided=True, caps=[False, False])
    for i in range(8):
        a = math.tau * i / 8
        x, z = math.sin(a) * hw * 1.2, hz + math.cos(a) * hd * 1.18
        tall = 3.1 if i == 0 else (2.7 if i % 2 == 0 else 1.7)
        k.tube("crownpoint%d" % i, "gold", "head", [[x, cy0 + .7, z, .62 if i % 2 == 0 else .4, .16], [x * 1.05, cy0 + .9 + tall * .55, z + math.cos(a) * .12, .5 if i % 2 == 0 else .28, .14], [x * 1.10, cy0 + 1.0 + tall, z + math.cos(a) * .22, .05, .05]], up=[math.sin(a), 0, math.cos(a)], lopsided=True)
        if i % 2 == 0:
            k.block("crownstone%d" % i, "garnet", "head", [x * 1.05, cy0 + .35, z + math.cos(a) * .12], (.34, .36, .34), c=.12, lopsided=True)
    k.tint("gold_deep", .7, ["crown*"], spots={"scale": .7, "min": .60, "seed": 15})
    # beard in two plaits, each through a gold ring
    by, bz = hy - hh * .56, hz + hd * .55
    k.slices("beard", "hair", "jaw", [(by + .3, 0, bz - .5, hw * 1.0, hd * .62), (by - 1.6, 0, bz + .3, hw * .96, hd * .5), (by - 3.0, 0, bz + .5, hw * .8, hd * .36)], c=.5, two_sided=True)
    k.cut(["beard"], z=[bz + hd * .25, 99], ax=[0, hw * .42], y=[by - .3, 99])
    for sd in (1, -1):
        n = "a" if sd > 0 else "b"
        k.tube("plait_" + n, "hair", "jaw", [[sd * .85, by - 2.4, bz + 1.0, .62, .5], [sd * 1.1, by - 4.8, bz + 1.5, .5, .42], [sd * 1.15, by - 7.6, bz + 1.6, .42, .36], [sd * 1.1, by - 9.4, bz + 1.5, .10, .10]], loose=[0, .4], lopsided=True, smooth=2)
        k.block("plaitring_" + n, "gold", "jaw", [sd * 1.12, by - 6.3, bz + 1.6], (.62, .34, .56), c=.2, lopsided=True)
    k.tint("hair_deep", .6, ["beard", "plait_*"], spots={"scale": .5, "min": .5, "seed": 6, "stretch": [1, .3, 1]})
    # dry flesh
    k.tint("deep", .6, ["torso", "arm_*", "skull", "jaw", "neck", "palm_*", "rgt_*"], spots={"scale": 1.3, "min": .55, "seed": 5})
    k.tint("light", .45, ["arm_*", "skull", "cheek_*", "brow"], spots={"scale": .9, "min": .64, "seed": 11})
    k.tint("deep", .8, ["arm_*"], spots={"scale": .5, "min": .68, "seed": 19, "stretch": [.4, 3, .4]})
    # the blade: older than his house. One cold line runs in it
    x, y, z = grip_r(k)
    k.tube("grip", "hide", "hand_r", [[x, y, z - 1.7, .32, .32], [x, y, z + 1.1, .30, .32]])
    k.block("pommel", "gold", "hand_r", [x, y, z - 2.3], (.5, .85, .55), c=.25)
    k.block("pommelstone", "garnet", "hand_r", [x, y, z - 2.3], (.56, .32, .3), c=.1)
    k.block("guard", "gold", "hand_r", [x, y, z + 1.4], (.42, 1.75, .36), c=.15)
    L = 20.0
    k.tube("blade", "iron", "hand_r", [[x, y, z + 1.6, .20, 1.02], [x, y, z + L * .5, .17, .98], [x, y, z + L * .86, .13, .86], [x, y, z + L * .97, .08, .5], [x, y, z + L + .6, .02, .04]])
    k.tint("iron_deep", .8, ["blade"], spots={"scale": .8, "min": .52, "seed": 3, "stretch": [1, 1, .22]})
    k.tint("iron_lite", .7, ["blade"], spots={"scale": .6, "min": .70, "seed": 31, "stretch": [1, 1, .3]})
    k.tint("rust", .7, ["blade"], spots={"scale": 1.3, "min": .68, "seed": 13})
    for sd in (1, -1):
        k.tube("runeline_" + ("a" if sd > 0 else "b"), "rune", "hand_r", [[x + sd * .20, y, z + 2.4, .03, .16], [x + sd * .17, y, z + L * .55, .03, .14], [x + sd * .14, y, z + L * .84, .02, .03]], up=[sd, 0, 0], loose=[.05, .95], lopsided=True)
    # frost comes from where he stands
    k.tint("frost", .7, ["cloak", "undercoat"], y=[0, 4.2], soft=3.0, spots={"scale": 1.2, "min": .42, "seed": 21})
    k.tint("frost", .45, ["foot_*", "leg_*"], y=[0, 4.2], soft=3.0, spots={"scale": .8, "min": .58, "seed": 21})
    k.tint("frost", .35, ["bearskin", "hair", "beard", "brow"], n=[0, 1, .2], nmin=.35, spots={"scale": 1.2, "min": .52, "seed": 22})
    k.coats = {"king": {}}
    leaves(k, ["oathring", "oathstone*"], "oath", [wx - .55 * s, wyy - 1.35 * s, wz + .1 * s])
    k.look = {"rim": .3, "glow_energy": 2.3, "hot_peak": .58}
    k.extra["grand"] = True
    k.extra["hot"] = ["rear", "strike", "rear2", "strike2", "feint", "signature"]
    k.unsettled = True
    _barrow_clips(k)
    return k


def _barrow_clips(k):
    u, P = k.u, Poser(k)
    shut, open_ = fist("l", 1), fist("l", -.05)
    gf = {"leg_l": [.5, 0, 2.2], "leg_r": [-.7, 0, -1.8]}
    # at rest: the king, upright, the ring at his breast, the blade by his side
    stand = {"pose": mix({"body": [0, -10, 0, 0, -.5 * u, 0], "chest": [1, -4, 0], "head": [2, 14, 0]}, shut), "feet": gf, "R": (-9.2, 17.2, 5.0), "L": (3.2, 21.5, 6.2), "blade": ((.10, -.52, .85), (0, -.85, -.52)), "palm": ((-.45, .1, .9), (-.85, .2, -.4))}
    osc = [{"bone": "chest", "ch": "rx", "amp": 1.2, "at": .1}, {"bone": "head", "ch": "ry", "amp": 4, "at": .35}, {"bone": "body", "ch": "y", "amp": .1 * u, "at": .1}, {"bone": "upper_arm_r", "ch": "rx", "amp": 1.4, "at": .3}, {"bone": "sway0", "ch": "rx", "amp": 1.2, "at": .4}, {"bone": "sway1", "ch": "rx", "amp": 2.0, "at": .5}, {"bone": "oath", "ch": "rx", "amp": 5, "at": .2}]
    walk = {k_: v for k_, v in stand.items() if k_ != "feet"}
    lord_clips(k, P, stand, dict(walk, pose=mix(stand["pose"], {"sway1": [10, 0, 0]})), osc, 5.2, stride=1.25, run=2.3)
    k.clips["walk"]["osc"] = [o for o in k.clips["walk"]["osc"] if not o.get("bone", "").startswith("oath")]
    # PARRY: the blade goes up and stays; the ring hand opens, out to his left, where one sees it past a shield
    high = {"pose": mix({"body": [-6, -8, 0, 0, .5 * u, -1.0 * u], "spine": [-4, 0, 0], "chest": [-8, -8, 0], "head": [10, 14, 0], "jaw": [8, 0, 0]}, open_), "feet": {"leg_l": [.5, 0, 2.6], "leg_r": [-.8, 0, -3.4]}, "R": (-5.0, 39.0, -1.5), "L": (14.2, 29.5, 6.5), "blade": ((.10, .93, -.36), (0, .36, .93)), "palm": ((-1, .05, 0), (.30, .92, .1))}
    down = {"pose": mix({"body": [16, 8, 0, 0, -3.0 * u, 2.6 * u], "spine": [8, 4, 0], "chest": [16, 10, 0], "head": [-22, -10, 0], "jaw": [18, 0, 0]}, fist("l", .6)), "feet": {"leg_l": [.5, 0, 1.4], "leg_r": [-.6, 0, 5.2]}, "R": (-1.0, 14.0, 16.5), "L": (10.5, 21.0, 1.0), "blade": ((.02, -.42, .9), (0, -.9, -.42)), "palm": ((-.6, 0, .8), (0, -1, 0))}
    P.once("rear", [dict(stand, t=0), dict(high, t=.55, pose=mix(high["pose"], {"chest": [2, 0, 0]}, fist("l", 0))), dict(high, t=.8), dict(high, t=1, pose=mix(high["pose"], {"chest": [-3, 0, 0], "body": [-1, 0, 0, 0, .3 * u, -.4 * u]}))], .9)
    P.once("strike", [dict(high, t=0, pose=mix(high["pose"], {"chest": [-3, 0, 0], "body": [-1, 0, 0, 0, .3 * u, -.4 * u]})), dict(down, t=.30, R=(-4.0, 33.0, 12.0), blade=((.05, .55, .83), (0, -.83, .55))), dict(down, t=LAND + .03), dict(down, t=.76), dict(stand, t=1)], .46)
    # NO PARRY: he sinks, and both arms go out wide at the height of his shoulders, the blade beyond them
    wide = {"pose": mix({"body": [10, -20, 0, 0, -5.4 * u, -.8 * u], "spine": [6, -6, 0], "chest": [10, -14, 0], "head": [-16, 38, 0], "jaw": [10, 0, 0]}, shut), "feet": {"leg_l": [2.0, 0, 3.4], "leg_r": [-2.4, 0, -4.4]}, "R": (-16.5, 23.0, -3.0), "L": (15.0, 22.5, 8.0), "blade": ((-.93, .20, -.10), (0, -.2, .98)), "palm": ((-.2, -.2, .95), (1, 0, .1))}
    front = {"pose": mix({"body": [12, 10, 0, 0, -5.0 * u, 1.6 * u], "spine": [6, 6, 0], "chest": [12, 14, 0], "head": [-20, -18, 0], "jaw": [16, 0, 0]}, shut), "feet": {"leg_l": [1.4, 0, 2.0], "leg_r": [-1.8, 0, 2.0]}, "R": (-5.0, 15.0, 15.0), "L": (12.0, 19.0, -5.0), "blade": ((-.15, -.05, .98), (1, 0, .15)), "palm": ((0, 0, 1), (.8, -.6, 0))}
    past = {"pose": mix({"body": [10, 34, 0, 0, -4.4 * u, 1.4 * u], "spine": [4, 12, 0], "chest": [10, 30, 0], "head": [-14, -52, 0], "jaw": [12, 0, 0]}, shut), "feet": front["feet"], "R": (10.5, 17.5, 10.5), "L": (11.5, 18.0, -7.0), "blade": ((.93, .05, .30), (.3, 0, -.93)), "palm": ((0, 0, 1), (.8, -.6, 0))}
    P.once("rear2", [dict(stand, t=0), dict(wide, t=.55), dict(wide, t=.8), dict(wide, t=1, pose=mix(wide["pose"], {"body": [1, -3, 0, 0, -.5 * u, 0]}))], .9)
    P.once("strike2", [dict(wide, t=0, pose=mix(wide["pose"], {"body": [1, -3, 0, 0, -.5 * u, 0]})), dict(front, t=LAND), dict(past, t=.78), dict(stand, t=1)], .46)
    # the false one: the blade goes up and the ring hand stays shut at his breast. Then it drops, and he with it
    lie = dict(high, pose=mix({q: v for q, v in high["pose"].items() if not q.startswith("fist")}, shut), L=(3.6, 23.0, 6.6), palm=stand["palm"])
    fall = {"pose": mix({"body": [4, -30, 0, 0, -2.6 * u, -1.0 * u], "spine": [0, -8, 0], "chest": [0, -20, -6], "head": [-4, 50, 0]}, shut), "feet": wide["feet"], "R": (-13.5, 33.0, -4.0), "L": (9.5, 23.0, 9.0), "blade": ((-.70, .60, -.38), (-.2, .4, .9)), "palm": wide["palm"]}
    P.once("feint", [dict(stand, t=0), dict(lie, t=.30), dict(lie, t=.46), dict(fall, t=.58), dict(wide, t=.72), dict(wide, t=1)], 1.5)
    # ... and one sees it in his outline: the blade comes up out at his side and leans away, the ring held to him
    lie = dict(lie, pose=mix(lie["pose"], {"body": [2, -8, 5], "chest": [2, -10, 6], "head": [0, 14, -8]}), R=(-15.5, 36.5, -2.5), L=(3.0, 24.5, 6.6), blade=((-.55, .80, -.24), (-.24, .12, .96)))
    swing = dict(lie, pose=mix(stand["pose"], {"body": [0, -10, 3], "chest": [0, -8, 4], "head": [0, 14, -4]}), R=(-12.5, 26.5, 3.6), blade=((-.42, .88, .20), (-.05, -.2, .98)))
    own_shape(P, k, [dict(swing, t=.19), dict(lie, t=.32), dict(lie, t=.46)], .58, dict(fall, t=.58))
    # struck; and staggered: down on the blade, the ring hand on his knee, a long breath, and up
    P.once("hurt", [dict(stand, t=0), dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-6, 12, 4, 0, -.6 * u, -1.4 * u], "chest": [-12, 12, 8], "head": [-14, -18, 10], "jaw": [16, 0, 0]}), R=(-11.0, 17.5, 2.0), L=(7.0, 22.0, 5.0)), dict(stand, t=1)], .32)
    kf = {"leg_l": [.6, 0, 4.6], "leg_r": [-.8, 0, -6.0, 52]}
    back = {"pose": mix({"body": [-14, 14, 6, 0, -1.2 * u, -3.0 * u], "chest": [-16, 12, 8], "head": [-22, -12, 12], "jaw": [22, 0, 0]}, fist("l", .3)), "feet": {"leg_l": [.6, 0, .6], "leg_r": [-1.0, 0, -6.2]}, "R": (-13.5, 22.0, -1.0), "L": (12.0, 27.0, 3.0), "blade": ((-.7, .55, .45), (0, -.6, .8)), "palm": ((-.4, 0, .9), (.8, .5, 0))}
    knee = {"pose": mix({"body": [14, 0, 0, 0, -7.6 * u, -1.2 * u], "spine": [10, 0, 0], "chest": [18, 4, 0], "head": [22, 0, 8], "jaw": [10, 0, 0], "sway1": [-24, 0, 0]}, fist("l", .5)), "feet": kf, "R": (-6.5, 18.6, 10.5), "L": (5.5, 11.0, 9.0), "blade": ((.02, -.99, -.10), (0, -.1, .99)), "palm": ((-.9, 0, .3), (0, -.3, .95))}
    P.once("reel", [dict(stand, t=0), dict(back, t=.14), dict(knee, t=.34), dict(knee, t=.55, pose=mix(knee["pose"], {"chest": [4, 0, 0], "head": [6, 0, -4]})), dict(knee, t=.74), dict(stand, t=1)], 1.7)
    # asleep on his feet, both hands on the pommel, as they carved him over his own door
    tomb = {"pose": mix({"head": [22, 0, 0], "chest": [3, 0, 0]}, fist("l", .8)), "R": (-.4, 20.4, 7.0), "L": (.9, 22.6, 6.6), "blade": ((0, -1, .03), (0, .03, 1)), "palm": ((-1, 0, 0), (0, -.3, .95))}
    p, _ = P.held(tomb)
    k.loop("rest", p, [{"bone": "head", "ch": "rx", "amp": .5}], 7.0)
    look = dict(stand, L=(3.5, 25.0, 8.4), palm=((-.9, .1, -.4), (-.2, .75, .6)))
    P.once("idle", [dict(stand, t=0), dict(look, t=.2, pose=mix(look["pose"], {"head": [14, -2, 0]})), dict(look, t=.36, pose=mix({q: v for q, v in look["pose"].items() if not q.startswith("fist")}, open_, {"head": [16, -4, 6]})), dict(look, t=.62, pose=mix({q: v for q, v in look["pose"].items() if not q.startswith("fist")}, open_, {"head": [18, -4, 4]})), dict(look, t=.76, pose=mix(look["pose"], {"head": [10, 0, 0]})), dict(stand, t=1)], 6.0)
    # seen: he wakes from the head down, shows the ring, and points
    show = {"pose": mix({"body": [-2, -6, 0], "chest": [-4, -4, 0], "head": [-4, 8, 0], "jaw": [10, 0, 0]}, open_), "R": (-9.0, 18.0, 5.5), "L": (6.5, 28.5, 12.0), "blade": ((.10, -.5, .86), (0, -.86, -.5)), "palm": ((-1, .05, 0), (.1, .95, -.2))}
    level = {"pose": mix({"body": [2, 14, 0, 0, -.6 * u, .6 * u], "chest": [2, 10, 0], "head": [-4, -20, 0], "jaw": [22, 0, 0]}, shut), "R": (-5.0, 27.0, 14.5), "L": (5.0, 21.0, 5.5), "blade": ((.10, .02, .99), (0, -1, 0)), "palm": stand["palm"]}
    P.once("signature", [dict(tomb, t=0), dict(tomb, t=.12, pose=mix(tomb["pose"], {"head": [-30, 0, 0]})), dict(show, t=.36), dict(show, t=.54), dict(level, t=.72), dict(level, t=.88), dict(stand, t=1)], 3.2)
    k.clips["notice"] = dict(copy.deepcopy(k.clips["signature"]), cycle_s=1.4)
    k.clips["notice"]["keys"] = P.keys("notice", [dict(stand, t=0), dict(show, t=.3), dict(level, t=.6), dict(level, t=.8), dict(stand, t=1)])
    # the plain blow: the blade back past his right hip, the ring held to him, and across
    cock = {"pose": mix({"body": [2, -30, 0, 0, -1.0 * u, -.6 * u], "spine": [0, -8, 0], "chest": [4, -14, 0], "head": [-4, 44, 0]}, shut), "feet": gf, "R": (-14.0, 19.0, -5.0), "L": (3.5, 20.0, 7.0), "blade": ((-.45, .30, -.84), (-.6, -.7, .1)), "palm": stand["palm"]}
    P.once("blow", [dict(stand, t=0), dict(cock, t=.30), dict(cock, t=.5), dict(front, t=.5 + LAND / 2, R=(-4.0, 18.0, 16.0), pose=mix(front["pose"], {"body": [0, 0, 0, 0, 3.0 * u, 0]})), dict(past, t=.89, R=(9.0, 18.5, 11.0), pose=mix(past["pose"], {"body": [0, 0, 0, 0, 2.8 * u, 0]})), dict(stand, t=1)], 1.3)
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike2"}
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    # on his guard between two blows: the blade stands up across him, the ring hand before his breast
    ward = {"pose": mix({"body": [3, -14, 0, 0, -1.6 * u, .5 * u], "chest": [6, -8, 0], "head": [-6, 20, 0]}, shut), "feet": gf, "R": (-4.6, 19.5, 10.0), "L": (5.0, 19.4, 8.4), "blade": ((.30, .85, .43), (0, -.45, .89)), "palm": stand["palm"]}
    guard_clips(k, whole=P.held(ward)[0], feet=gf)
    k.reach_bad = P.bad


@end_of("boss_barrow_king")
def _ring_rolls(spec, clip, A):
    """The hand opens; the ring stands up on its edge, rolls out of it in a curve, leans, and lies."""
    A.drape(["sway0", "sway1", "sway2"], .5, .80)
    A.scene(1.5)
    A.hold(*fist("l"))
    A.turn(.0, .30, dict(fist("l", .10)))
    h = A.at("oath")
    ahead = A.flat(A.axis("hand_l", (0, -1, 0)))
    side = np.array([ahead[2], 0, -ahead[0]])
    R = 2.05 * A.size / 16
    path = [(.22, h, None)]
    for i in range(1, 9):
        q = i / 8
        e = 1 - (1 - q) ** 2
        p = h * [1, 0, 1] + ahead * (.95 * e) + side * (.34 * e * e)
        lean = 0 if i < 6 else (i - 5) / 3
        p[1] = R * math.cos(math.radians(80 * lean ** 1.6)) + .03
        path.append((.22 + .78 * q, p, dict(roll=math.degrees(.95 * e / R), lean=80 * lean ** 1.6, yaw=math.degrees(math.atan2(ahead[0] + side[0] * .7 * e, ahead[2] + side[2] * .7 * e)))))
    A.roll("oath", path)


# ------------------------------------------------------------------ the pillar troll

@lord
def boss_pillar_troll():
    k = Kit("boss_pillar_troll", "The pillar troll: it held up a fallen hall for so long that the pillar grew into its arm. Broad as a cart, clay-brown, one tusk of two, moss on its back. It walks on the pillar as on a third leg, sleeps with it stood upright beside it, and hits with the carved end.", .5, 1.15)
    H = 50.0
    biped(k, H=H, hip=.35, sh=9.0, shy=.665, fore=(5.4, 11.6), chest=(8.0, 5.9), waist=(6.2, 5.0), hips=(5.9, 4.6), belly=(6.9, 6.0, 1.4), head=(3.9, 4.0, 4.3), neck_y=H * .70, head_y=H * .735, arm=.43, thick=1.72, splay=1.6, hipx=3.7,
          hand=2.7, fingers=4, claw=1.4, grip=False, foot=(2.1, 3.3, .95), toes=3, toe_claw=.8, arm_r=(1.12, .80, 1.10, .72), leg_r=(1.3, .98, 1.1, .92), round=.46)
    std_mats(k, skin="#7b6c52", deep="#44392b", light="#a8977a", inner="#8d5a4e", eye="#e9a23a", pupil="#2a1408", tooth="#cbbd93", tooth_deep="#7d6c49", stone="#a9a596", stone_deep="#66645b", stone_lite="#cfcab8", moss="#5b6b34", moss_deep="#38431f", root="#4b3a28", hide="#43352a", hide_deep="#2a2019", iron="#55524e", rust="#6e4226", gilt="#9c8145")
    for m, kd, f in (("stone", "matte", dict(grain=.14, edge=.12)), ("moss", "hair", dict(grain=.3)), ("root", "leather", {}), ("hide", "leather", {}), ("iron", "metal", {}), ("tooth", "metal", dict(grain=.1))):
        k.mat(m, kd, **f)
    face(k, crown=.50, front=.88, nose="bulb", nose_size=(.95, .72), ear="round", eye=(.50, .06, .13, .11), jaw=(1.10, .58, 1.16), brow=(.96, .24, .16), cheek=1.12, snout=.42)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    one_hand(k, ["finger*", "claw*", "palm_l", "thumb_l", "arm_l"])
    k.parts = [p for p in k.parts if not p["name"].startswith(("rgt_finger", "rgt_claw", "rgt_palm", "rgt_thumb"))]
    # the pillar: an eight-sided shaft with flutes, a ring, and the carved head it strikes with
    def along(t):                                                     # down the forearm and on, 1 is the wrist
        return [-lerp(ex, wx, t), lerp(ey, wyy, t), lerp(ez, wz, t)]
    n = 1.86                                                          # how far the shaft goes
    dirn = np.array(along(1)) - np.array(along(0))
    tilt = [r(math.degrees(math.atan2(-dirn[2], -dirn[1])), 1), 0, r(-math.degrees(math.atan2(-dirn[0], -dirn[1])), 1)]
    def drum(name, t0, t1, w0, w1, mat="stone", bone="lower_arm_r", c=.38, **kw):
        a, b = along(t0), along(t1)
        k.slices(name, mat, bone, [(a[1], a[0], a[2], w0, w0), (b[1], b[0], b[2], w1, w1)], c=c * min(w0, w1) * 1.5, smooth=1, lopsided=True, **kw)
    drum("shaft0", .30, 1.02, 3.15, 3.2)
    drum("shaft1", 1.05, 1.52, 3.25, 3.3)
    k.bone("capital", along(1.56), "lower_arm_r")
    drum("shaft2", 1.55, n, 3.3, 3.25, bone="capital")
    drum("astragal", n, n + .07, 3.75, 3.75, bone="capital")
    drum("bell", n + .07, n + .42, 3.3, 5.0, bone="capital", c=.22)
    a = along(n + .52)
    k.block("abacus", "stone", "capital", a, (5.3, 1.05, 5.3), rot=tilt, c=.35, lopsided=True)
    top = along(n + .60)
    for i in range(8):                                                # leaves round the bell, two of them broken away
        if i in (2, 5):
            continue
        an = math.tau * (i + .5) / 8
        p0, p1 = along(n + .10), along(n + .40)
        k.tube("leaf%d" % i, "stone", "capital", [[p0[0] + math.sin(an) * 3.4, p0[1], p0[2] + math.cos(an) * 3.4, 1.0, .35], [p1[0] + math.sin(an) * 5.0, p1[1] + .6, p1[2] + math.cos(an) * 5.0, .9, .35], [p1[0] + math.sin(an) * 5.7, p1[1] + 1.4, p1[2] + math.cos(an) * 5.7, .35, .2]], up=[math.sin(an), 0, math.cos(an)], lopsided=True)
    for i in range(8):                                                # flutes: dark lines down the shaft
        an = math.tau * i / 8
        for q, (t0, t1, b) in enumerate(((.34, 1.0, "lower_arm_r"), (1.08, 1.5, "lower_arm_r"), (1.58, n - .02, "capital"))):
            p0, p1 = along(t0), along(t1)
            w = 3.24 if q == 0 else 3.32
            k.tube("flute%d%d" % (q, i), "stone_deep", b, [[p0[0] + math.sin(an) * w, p0[1], p0[2] + math.cos(an) * w, .34, .08], [p1[0] + math.sin(an) * w, p1[1], p1[2] + math.cos(an) * w, .34, .08]], up=[math.sin(an), 0, math.cos(an)], lopsided=True)
    k.mat("stone_deep", "matte", "stone_deep")
    # flesh that closed over it: thick folds down the stone, and roots of it going on
    for i in range(7):
        an = math.tau * i / 7 + .3
        t1 = (.62, .82, .55, .95, .70, .60, .88)[i]
        p0, p1, p2 = along(.12), along(.42), along(t1)
        k.tube("grown%d" % i, "skin", "lower_arm_r", [[p0[0] + math.sin(an) * 1.5, p0[1], p0[2] + math.cos(an) * 1.5, 1.3, 1.0], [p1[0] + math.sin(an) * 3.1, p1[1], p1[2] + math.cos(an) * 3.1, 1.15, .75], [p2[0] + math.sin(an) * 3.35, p2[1], p2[2] + math.cos(an) * 3.35, .3, .2]], up=[math.sin(an), 0, math.cos(an)], smooth=2, lopsided=True)
    k.slices("collar", "skin", "lower_arm_r", [(along(-.02)[1], along(-.02)[0], along(-.02)[2], 2.0, 2.0), (along(.18)[1], along(.18)[0], along(.18)[2], 3.5, 3.4), (along(.36)[1], along(.36)[0], along(.36)[2], 3.55, 3.5)], c=1.4, smooth=2, lopsided=True)
    # stone has gone on up the arm and over that shoulder
    for i, (x, y, z, w, h, d, rz) in enumerate(((-sh - 1.6, sy + 1.4, fs - .6, 2.2, 1.5, 2.6, 24), (-sh + 1.6, sy + 3.0, fs - 1.6, 2.0, 1.2, 2.2, 12), (-sh - 2.6, sy - 2.6, fs - .8, 1.2, 2.0, 1.9, 8))):
        k.block("plate%d" % i, "stone", "chest" if i < 2 else "upper_arm_r", [x, y, z], (w, h, d), rot=[-14, 0, rz], c=.6, lopsided=True)
    # a yoke of muscle from the neck over both shoulders: it carried a roof
    k.slices("yoke", "skin", "chest", [(sy + 4.6, 0, fs - .2, 3.6, 3.4), (sy + 2.8, 0, fs - .4, 7.4, 4.3), (sy + .2, 0, fs - .3, 10.0, 4.7), (sy - 3.4, 0, fs - .1, 9.4, 4.9), (sy - 6.2, 0, fs - .2, 7.6, 5.0)], c=1.8, smooth=2)
    # its back: ridge, moss, ferns of root
    for i in range(6):
        t = i / 5
        k.block("spine%d" % i, "skin", "chest" if i < 4 else "spine", [0, lerp(sy + 3.0, wy + 1.4, t), lerp(fs - 5.6, -5.2, t)], (1.1, 1.3 - .4 * t, 1.0), rot=[-30, 0, 0], taper=.45)
    k.slices("mossback", "moss", "chest", [(sy + 4.0, 0, fs - 2.2, 5.0, 2.2), (sy + 1.6, 0, fs - 3.6, 8.2, 3.2), (cy, 0, fs * .3 - 4.2, 7.0, 2.4), (cy - 4.0, 0, -4.4, 5.4, 1.8)], c=1.6, smooth=2, two_sided=True, caps=[False, False])
    k.cut(["mossback"], z=[fs - .8, 99])
    k.cut(["mossback"], spots={"scale": 2.2, "min": .60, "seed": 17})
    k.fringe(["mossback"], cy - 1.6, cy - 4.2)
    k.tint("moss_deep", .7, ["mossback"], spots={"scale": 1.0, "min": .5, "seed": 3})
    skirt(k, "loin", "hide", "body", hip + 2.4, hip - 5.8, 6.7, 5.6, 6.9, 5.7, hem=.8)
    k.tint("hide_deep", .7, ["loin"], spots={"scale": 1.6, "min": .5, "seed": 8, "stretch": [1, .3, 1]})
    k.tube("rope", "root", "body", [[math.sin(math.tau * i / 10) * 6.6, hip + 2.6 + .4 * math.sin(i * 2.2), math.cos(math.tau * i / 10) * 5.7, .5, .5] for i in range(11)], lopsided=True)
    for i, x in enumerate((-3.4, -1.0, 2.2)):                         # what it has had: a helm, a hinge, a bell
        k.block("hung%d" % i, "iron", "body", [x, hip + .4, 5.9 - .06 * x * x], ((1.1, 1.0, .8), (.45, 1.2, .3), (.8, .9, .8))[i], rot=[8, 0, (-8, 5, 10)[i]], taper=.7 if i != 1 else 1, c=.3, lopsided=True)
    # the tusk, and the stump of the other
    my, mz = g["mouth"][0], hz + hd * 1.02
    k.tube("tusk_whole", "tooth", "jaw", [[hw * .78, my - .8, mz - .5, .82, .80], [hw * 1.08, my + 1.0, mz + 1.6, .78, .74], [hw * 1.22, my + 3.6, mz + 2.4, .60, .56], [hw * 1.06, my + 6.0, mz + 1.9, .32, .30], [hw * .86, my + 7.4, mz + 1.0, .06, .06]], smooth=2, lopsided=True)
    k.tube("tusk_band", "gilt", "jaw", [[hw * 1.17, my + 2.4, mz + 2.15, .88, .84], [hw * 1.21, my + 3.1, mz + 2.35, .84, .80]], lopsided=True)
    k.mat("gilt", "metal")
    k.tube("tusk_stump", "tooth", "jaw", [[-hw * .78, my - .8, mz - .5, .82, .80], [-hw * 1.02, my + .7, mz + 1.2, .74, .70], [-hw * 1.05, my + 1.2, mz + 1.45, .40, .55]], lopsided=True)
    k.tint("tooth_deep", .7, ["tusk*"], y=[-9, my + 1.0], soft=1.5)
    # hide
    k.tint("light", .55, ["torso", "yoke", "arm_l", "neck"], z=[2.4, 99], soft=2.0, n=[0, 0, 1], nmin=.2)
    k.tint("deep", .6, ["torso", "yoke", "arm_l", "rgt_arm", "leg_*", "skull", "jaw", "grown*", "collar"], spots={"scale": 2.6, "min": .56, "seed": 5})
    k.tint("deep", .7, ["torso", "leg_*", "arm_l", "skull"], spots={"scale": .8, "min": .68, "seed": 15, "stretch": [2.2, .5, 1]})
    k.tint("deep", .6, ["spine*", "finger*", "palm_l", "foot_*", "toe*"])
    k.tint("inner", .5, ["jaw"], y=[my - .8, 99])
    k.tint("inner", .35, ["nose", "ear_*"])
    k.tint("moss", .8, ["skull", "brow", "arm_l", "rgt_arm", "plate*"], n=[0, 1, -.1], nmin=.45, spots={"scale": 1.4, "min": .50, "seed": 19})
    k.tint("stone", .8, ["rgt_arm"], spots={"scale": 1.5, "min": .54, "seed": 27})
    k.tint("stone_deep", .6, ["shaft*", "bell", "abacus", "astragal", "plate*", "leaf*"], spots={"scale": 1.7, "min": .56, "seed": 9})
    k.tint("stone_lite", .55, ["shaft*", "bell", "abacus", "leaf*"], spots={"scale": .9, "min": .66, "seed": 29})
    k.tint("moss", .6, ["shaft*", "bell"], spots={"scale": 2.0, "min": .62, "seed": 33})
    k.tint("inner", .55, ["abacus"], spots={"scale": 1.4, "min": .60, "seed": 37})
    k.tint("rust", .6, mats=["iron"], spots={"scale": 1.0, "min": .45, "seed": 6})
    k.life["points"]["weapon_r"] = {"bone": "hand_r", "at": [r(v) for v in top]}
    lord_event_clips.troll_drum(k)
    k.coats = {"moss": {"paint": [{"mode": "cut", "parts": ["drum*", "grip*"]}]}, "carries": {"paint": [{"mode": "cut", "parts": ["finger*_l", "thumb_l"]}]}}
    e = next(q for q in k.parts if q["name"] == "eye_l")["rings"][-1]         # painted it was finer than his skin's grain, and his eyes two lamps
    k.along("pupil_l", "socket", "head", [(e["s"] - .4, e["x"] - .06, e["v"], .15, .34), (e["s"] + .05, e["x"] - .06, e["v"], .13, .28)])
    leaves(k, ["tusk_whole", "tusk_band"], "jaw", [hw * 1.15, my + 3.0, mz + 2.2])
    k.coats["taken"]["paint"][0]["parts"] += ["drum*", "grip*"]
    k.look = {"rim": .3, "eye_shine": .7}
    k.extra.update(grand=True, hot=["rear"], falls_right=True)
    _troll_clips(k)
    return k


def _troll_clips(k):
    u, P = k.u, Poser(k)
    P.set_down["r"] = ["capital", "lower_arm_r"]
    up = {"leg_l": [1.0, 0, 3.4], "leg_r": [-1.0, 0, -3.0]}
    stand = {"pose": {"body": [6, 0, 0, 0, -1.6 * u, 0], "spine": [4, 0, 0], "chest": [8, -6, -4], "head": [-16, 8, 4]}, "feet": up, "R": (-13.5, .8, 12.0), "L": (14.5, 8.5, 11.0)}
    osc = [{"bone": "chest", "ch": "rx", "amp": 1.0, "at": .1}, {"bone": "head", "ch": "ry", "amp": 6, "at": .35}, {"bone": "upper_arm_l", "ch": "rx", "amp": 3, "at": .3}, {"bone": "jaw", "ch": "rx", "amp": 2, "at": .2}]
    lord_clips(k, P, stand, dict({q: v for q, v in stand.items() if q != "feet"}, R=(-13.5, 3.4, 12.0)), osc, 4.6, stride=1.15, run=2.2, duty=.64)
    for n in ("walk", "run"):                                         # the pillar comes down with the left foot, like a third leg
        k.clips[n]["osc"] = [o for o in k.clips[n]["osc"] if o["bone"] != "upper_arm_r"] + [{"bone": "upper_arm_r", "ch": "rx", "amp": 13 if n == "walk" else 24, "at": .5}, {"bone": "lower_arm_r", "ch": "rx", "amp": -6 if n == "walk" else -12, "at": .25}]
        k.clips[n]["pose"]["lower_arm_r"][0] -= 9
    # PARRY: the pillar straight up beside its head, as high as the roofs of its halls let it (4.1 m the lowest), knees bent under the weight, the free hand down
    high = {"pose": {"body": [-4, -12, 5, 0, -3.4 * u, -1.0 * u], "spine": [-4, 0, 2], "chest": [-10, -10, 8], "head": [10, 18, -8], "jaw": [20, 0, 0]}, "feet": {"leg_l": [2.0, 0, 4.6], "leg_r": [-2.2, 0, -5.0]}, "R": (-23.5, 46.5, -7.0), "L": (13.5, 10.0, 14.0)}      # (no higher: from chest to chest under a low roof it left the picture)
    high1 = dict(high, pose=mix(high["pose"], {"chest": [-3, 0, 0], "body": [-2, 0, 0, 0, .2 * u, -.6 * u]}), R=(-22.5, 46.5, -11.0))
    down = {"pose": {"body": [20, 8, 0, 0, -4.4 * u, 2.4 * u], "spine": [12, 4, 0], "chest": [20, 8, 0], "head": [-34, -8, 0], "jaw": [26, 0, 0]}, "feet": {"leg_l": [1.0, 0, 3.0], "leg_r": [-1.2, 0, 4.0]}, "R": (-5.0, 1.0, 34.0), "L": (18.0, 8.0, 2.0)}
    P.once("rear", [dict(stand, t=0), dict(stand, t=.18, pose=mix(stand["pose"], {"body": [4, 6, 0, 0, -1.4 * u, 0], "chest": [6, 8, -4]}), R=(-15.0, 3.0, 8.0)), dict(high, t=.62), dict(high, t=.82), dict(high1, t=1)], 1.1)
    P.once("strike", [dict(high1, t=0), dict(down, t=.32, R=(-8.0, 47.0, 21.0), pose=mix(down["pose"], {"body": [-8, 0, 0, 0, 2 * u, 0]})), dict(down, t=LAND + .02), dict(down, t=.80), dict(stand, t=1)], .56)
    # NO PARRY: it goes down on its haunches and the pillar lies out sideways as far as it reaches, the free hand the other way
    wide = {"pose": {"body": [14, -26, 0, 0, -5.4 * u, -.6 * u], "spine": [6, -8, 0], "chest": [8, -18, 0], "head": [-20, 72, 0], "jaw": [14, 0, 0]}, "feet": {"leg_l": [3.0, 0, 5.0], "leg_r": [-3.4, 0, -5.0]}, "R": (-36.0, 26.0, -4.0), "L": (25.0, 25.0, 12.0)}
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [2, -5, 0, 0, -.6 * u, 0]}))
    front = {"pose": {"body": [16, 14, 0, 0, -5.0 * u, 1.4 * u], "spine": [8, 8, 0], "chest": [12, 14, 0], "head": [-28, -26, 0], "jaw": [24, 0, 0]}, "feet": {"leg_l": [2.4, 0, 3.0], "leg_r": [-2.8, 0, 1.5]}, "R": (-7.0, 12.0, 34.0), "L": (20.0, 20.0, -6.0)}
    past = {"pose": {"body": [12, 40, 0, 0, -4.2 * u, 1.2 * u], "spine": [6, 14, 0], "chest": [8, 28, 0], "head": [-20, -58, 0], "jaw": [18, 0, 0]}, "feet": front["feet"], "R": (17.0, 14.0, 24.0), "L": (18.0, 18.0, -12.0)}
    P.once("rear2", [dict(stand, t=0), dict(wide, t=.6), dict(wide, t=.82), dict(wide1, t=1)], 1.1)
    P.once("strike2", [dict(wide1, t=0), dict(front, t=LAND), dict(past, t=.78), dict(stand, t=1)], .58)
    # the false one: the pillar goes up without its weight having come off it first; it lets it drop at its side and the hand comes
    drop = {"pose": {"body": [12, 24, 0, 0, -4.6 * u, 0], "spine": [6, 8, 0], "chest": [8, 20, 0], "head": [-18, -44, 0], "jaw": [16, 0, 0]}, "feet": {"leg_l": [2.6, 0, -4.0], "leg_r": [-3.0, 0, 5.0]}, "R": (-19.0, 1.0, 12.0), "L": (28.0, 24.0, -5.0)}
    drop1 = dict(drop, pose=mix(drop["pose"], {"body": [1, 5, 0, 0, -.5 * u, 0]}))
    claw = {"pose": {"body": [14, -14, 0, 0, -4.6 * u, 1.6 * u], "spine": [8, -8, 0], "chest": [12, -16, 0], "head": [-26, 28, 0], "jaw": [26, 0, 0]}, "feet": {"leg_l": [2.4, 0, 2.0], "leg_r": [-2.8, 0, 3.0]}, "R": (-19.0, 3.6, 10.0), "L": (4.0, 15.0, 27.0)}
    gone = {"pose": {"body": [12, -36, 0, 0, -4.0 * u, 1.4 * u], "spine": [6, -12, 0], "chest": [8, -26, 0], "head": [-20, 54, 0], "jaw": [18, 0, 0]}, "feet": claw["feet"], "R": (-19.0, 3.0, 9.0), "L": (-12.0, 16.0, 18.0)}
    P.once("feint", [dict(stand, t=0), dict(high, t=.22), dict(high, t=.32), dict(drop, t=.47), dict(drop, t=.60), dict(drop1, t=.70), dict(claw, t=.70 + .3 * LAND), dict(gone, t=.93), dict(stand, t=1)], 2.3)
    # ... and one sees it in its outline: the pillar is not held up straight, and the free hand is out already, open
    lie = dict(high, pose=mix(high["pose"], {"body": [4, 6, -8, 0, 0, 0], "chest": [4, 4, -10], "head": [-6, -10, 10]}), R=(-27.0, 47.0, -6.0), L=(29.6, 22.5, -6.0))
    own_shape(P, k, [dict(stand, t=.06, pose=mix(stand["pose"], {"body": [2, 3, 0, 0, -.7 * u, 0], "chest": [3, 4, -2]}), R=(-14.5, 2.0, 10.0)), dict(lie, t=.24), dict(lie, t=.32)], .47, dict(drop, t=.47))
    k.extra["feint"] = {"turn": .32, "end": .70}
    # the plain blow: the pillar drawn back along the ground, and butted into him
    cock = {"pose": {"body": [8, -20, 0, 0, -2.2 * u, -1.4 * u], "spine": [4, -6, 0], "chest": [8, -14, -4], "head": [-18, 32, 4], "jaw": [8, 0, 0]}, "feet": up, "R": (-20.0, 6.0, -10.0), "L": (15.0, 13.0, 14.0)}
    butt = {"pose": {"body": [12, 12, 0, 0, -3.0 * u, 2.2 * u], "spine": [8, 6, 0], "chest": [12, 12, 0], "head": [-28, -20, 0], "jaw": [18, 0, 0]}, "feet": {"leg_l": [1.0, 0, 3.0], "leg_r": [-1.2, 0, 3.6]}, "R": (-6.0, 13.0, 36.0), "L": (17.0, 10.0, 2.0)}
    P.once("blow", [dict(stand, t=0), dict(cock, t=.32), dict(cock, t=.5), dict(butt, t=.5 + LAND / 2), dict(butt, t=.88), dict(stand, t=1)], 1.5)
    P.once("hurt", [dict(stand, t=0), dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-5, 8, 4, 0, -.4 * u, -1.0 * u], "chest": [-10, 10, 6], "head": [-10, -16, 10], "jaw": [24, 0, 0]}), L=(16.0, 13.0, 8.0)), dict(stand, t=1)], .36)
    # staggered: it reels, and hangs on the pillar with both arms
    back = {"pose": {"body": [-14, 12, 8, 0, -1.8 * u, -3.0 * u], "chest": [-18, 10, 10], "head": [-18, -10, 14], "jaw": [30, 0, 0]}, "feet": {"leg_l": [2.0, 0, 1.0], "leg_r": [-2.0, 0, -8.5]}, "R": (-21.0, 9.0, 8.0), "L": (24.0, 32.0, 4.0)}
    hang = {"pose": {"body": [16, -10, -6, 0, -6.2 * u, .4 * u], "spine": [10, -4, 0], "chest": [18, -8, -8], "head": [18, 8, -10], "jaw": [22, 0, 0]}, "feet": {"leg_l": [2.0, 0, 5.0], "leg_r": [-1.0, 0, -6.0, 40]}, "R": (-8.5, .8, 20.0), "L": (-1.0, 14.5, 21.0)}
    P.once("reel", [dict(stand, t=0), dict(back, t=.14), dict(hang, t=.36), dict(hang, t=.55, pose=mix(hang["pose"], {"chest": [4, 0, 0], "head": [8, 0, 6]})), dict(hang, t=.76), dict(stand, t=1)], 2.0)
    # asleep: sat down among the ruins with the pillar stood up beside it, one more column in the dark
    sat = {"pose": {"body": [10, 0, 0, 0, -6.6 * u, -1.0 * u], "spine": [14, 0, 0], "chest": [14, 0, 0], "head": [24, 10, 8]}, "feet": {"leg_l": [2.4, 0, 6.0], "leg_r": [-2.4, 0, 6.0]}, "R": (-18.0, 48.0, 6.0), "L": (8.0, 6.0, 20.0)}
    p, f = P.held(sat)
    k.loop("rest", p, [{"bone": "chest", "ch": "rx", "amp": 1.4}, {"bone": "jaw", "ch": "rx", "amp": 4, "at": .2}], 5.5, feet=f)
    # it holds the carved end up before its eyes, scrapes at it with a nail, and sets it down
    look = {"pose": {"body": [2, -6, 0, 0, -1.8 * u, 0], "spine": [4, 0, 0], "chest": [4, -10, -4], "head": [-4, -22, 8]}, "feet": up, "R": (-10.0, 27.0, 29.0), "L": (1.0, 21.0, 25.0)}
    P.once("idle", [dict(stand, t=0), dict(look, t=.26), dict(look, t=.40, L=(-1.0, 25.0, 25.0)), dict(look, t=.52, L=(1.0, 21.0, 25.5)), dict(look, t=.64, L=(-1.0, 25.0, 25.0), pose=mix(look["pose"], {"head": [4, 0, 6]})), dict(stand, t=.88), dict(stand, t=1)], 6.5)
    slam = dict(stand, R=(-20.0, .6, 14.0), L=(24.0, 20.0, 12.0), pose={"body": [10, -4, -4, 0, -3.4 * u, .6 * u], "spine": [6, 0, 0], "chest": [6, -6, -6], "head": [-26, 10, 0], "jaw": [40, 0, 0]})
    lifted = dict(stand, R=(-22.0, 24.0, 12.0), L=(18.0, 14.0, 12.0), pose=mix(stand["pose"], {"body": [-10, 0, 4, 0, 1.4 * u, 0], "chest": [-12, 0, 6]}))
    P.once("signature", [dict(sat, t=0), dict(sat, t=.10, pose=mix(sat["pose"], {"head": [-40, 0, -8]})), dict(stand, t=.30), dict(lifted, t=.44), dict(slam, t=.54), dict(slam, t=.62, pose=mix(slam["pose"], {"head": [-6, -10, 0], "jaw": [6, 0, 0]})), dict(slam, t=.84, pose=mix(slam["pose"], {"head": [-4, 10, 0]})), dict(stand, t=1)], 3.6)
    P.once("notice", [dict(stand, t=0), dict(lifted, t=.28), dict(slam, t=.46), dict(slam, t=.78, pose=mix(slam["pose"], {"head": [-6, 0, 0]})), dict(stand, t=1)], 1.7)
    more = lambda d, **q: dict(stand, pose=mix(stand["pose"], d), **q)      # noqa: E731
    rows = P.keys("before", [dict(stand, t=0), more({"body": [-5, 6, 4], "chest": [-10, 6, 6], "head": [-14, -6, 8], "jaw": [30, 0, 0]}, t=.22, L=(19.0, 16.0, 7.0)),
                                                  more({"body": [4, -4, -5, 0, -1.4 * u, 0], "spine": [5, 0, 0], "chest": [8, -4, -8], "head": [24, 0, -8], "jaw": [14, 0, 0]}, t=.55, L=(-4.0, 13.5, 15.5)),
                                                  more({"body": [5, -5, -6, 0, -1.9 * u, 0], "spine": [6, 0, 0], "chest": [9, -5, -9], "head": [10, 0, -10], "jaw": [18, 0, 0]}, t=.82, L=(-4.0, 13.0, 15.5)),
                                                  more({"body": [4, -3, -4, 0, -1.6 * u, 0], "spine": [5, 0, 0], "chest": [6, -4, -7], "head": [20, 0, -6], "jaw": [10, 0, 0]}, t=1, L=(-2.0, 11.0, 14.5))])
    k.once("dead", [(0, k.clips["stand"]["pose"], up), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.clips["dead"]["before"] = rows
    k.reach_bad = P.bad + lord_event_clips.troll(k, stand, high, osc)


@end_of("boss_pillar_troll")
def _pillar_breaks(spec, clip, A):
    """It props itself on the pillar, as it has all its life. The shaft cracks through; the carved end stands there a
    moment longer than it does, and goes over."""
    A.before(1.5, A.first)
    keys = [(q["t"], q) for q in clip["keys"]]
    t0 = r(1.5 / A.fell, 4)                                           # as the keys have it: unrounded, the first key of the fall was left out and it stood up for a moment
    # it never stands up again: the fall was reckoned from standing, so what it hangs down by goes over into it bit by bit
    hung = {b: [a - c for a, c in zip((list(v) + [0] * 6)[:6], (list(A.spec_stand.get(b, [])) + [0] * 6)[:6])] for b, v in A.first[-1]["pose"].items()}
    for t, q in keys:
        w = 1 - (t - t0) / .20
        if t >= t0 - 1e-6 and w > 0:
            w = w * w * (3 - 2 * w)
            for b, d in hung.items():
                q["pose"][b] = [r(a + c * w, 2) for a, c in zip((list(q["pose"].get(b, [])) + [0] * 6)[:6], d)]
    out = lambda x, y, z: (lambda s: s * [1, 0, 1] + np.array([x, y, z]))      # noqa: E731
    A.roll("capital", [(t0, None, None), (t0 + .02, None, None), (t0 + .16, None, None), (t0 + .30, out(-.44, .50, .10), {"from_here": 1, "yaw": 0, "lean": 88, "roll": 0}),
                       (t0 + .36, out(-.62, .46, .14), {"from_here": 1, "yaw": 0, "lean": 97, "roll": 0}), (t0 + .44, out(-.70, .44, .16), {"from_here": 1, "yaw": 6, "lean": 90, "roll": 0})], keys)


# ------------------------------------------------------------------ the dragon of the roost

def grown(k):
    return k.size or 1.0


def under_roof(k, high, skip=("dead", "fly", "rest", "glide", "land", "up")):
    """No wing goes through the roof of its hall, on the way from one pose to the next neither: what reaches over `high`
    voxels is let down at the shoulder in the keys on both sides of that moment."""
    P = Poser(k)
    g = mk_ground(k)
    wings = [i for i, n in enumerate(P.names) if n.startswith("wing")]
    w = np.isin(g.b, wings)
    b, v = g.b[w][::3], g.v[w][::3]
    for n, c in k.clips.items():
        if n in skip or "keys" not in c:
            continue
        for a, z in (("rear", "strike"), ("rear2", "strike2")):       # a stroke begins as its wind-up ended
            if n == z:
                c["keys"][0]["pose"].update({q: list(v) for q, v in k.clips[a]["keys"][-1]["pose"].items() if q.startswith("wing")})
        P.mo.spec["clips"]["_w"] = c
        for _ in range(70):
            top = []
            for i in range(49):
                M = P.mo.pose("_w", i / 48) / P.size
                y = (np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]) * 16
                j = int(y.argmax())
                top.append((float(y[j]), i / 48, P.names[b[j]][-2:]))
            y, t, side = max(top)
            if y <= high:
                break
            ks = c["keys"]
            j = max(i for i in range(len(ks)) if ks[i]["t"] <= t + 1e-9)
            bone, best = "wing0" + side, None
            mine = [q for i, q in enumerate(ks) if j <= i <= j + 1 and (i > 0 or n == "breath_out") and (i < len(ks) - 1 or n in ("rear", "breath_in", "breath_out", "lie_down")) and (abs(q["t"] - t) < .09 or i == j)]
            if not mine:                                              # both ends belong to others as well: a moment of its own between them
                a, z = ks[j], ks[j + 1]
                u = (t - a["t"]) / (z["t"] - a["t"])
                six = lambda q: (list(q) + [0] * 6)[:6]               # noqa: E731
                mid = {"t": r(t, 4), "pose": {o: [r(x + (y_ - x) * u, 2) for x, y_ in zip(six(a["pose"].get(o, [])), six(z["pose"].get(o, [])))] for o in sorted(set(a["pose"]) | set(z["pose"]))}}
                fa, fz = a.get("feet", {}), z.get("feet", {})
                if fa or fz:
                    mid["feet"] = {o: [r(x + (y_ - x) * u, 2) for x, y_ in zip((list(fa.get(o, [])) + [0] * 4)[:4], (list(fz.get(o, [])) + [0] * 4)[:4])] for o in sorted(set(fa) | set(fz))}
                ks.insert(j + 1, mid)
                mine = [mid]

            def reach():
                M = P.mo.pose("_w", t) / P.size
                return float((np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]).max()) * 16
            was = [list((q["pose"].get(bone) or [0, 0, 0])) for q in mine]
            for ax, d in ((2, 4), (2, -4), (0, 4), (0, -4), (1, 4), (1, -4)):      # the way of letting it down that helps most
                for q, o in zip(mine, was):
                    q["pose"][bone] = [r(x + (d if c_ == ax else 0), 2) for c_, x in enumerate(o[:3])]
                m = reach()
                if best is None or m < best[0]:
                    best = (m, [list(q["pose"][bone]) for q in mine])
            for q, o in zip(mine, best[1]):
                q["pose"][bone] = o
        else:
            k.reach_bad = getattr(k, "reach_bad", []) + ["%s: a wing still reaches %.1f" % (n, y)]


def wing_on_floor(k, side="l", most=.5):
    """The dragged wing lies on the ground in every clip and never in it: lifted at the shoulder by as much as it needs."""
    P = Poser(k)
    g = mk_ground(k)
    w = np.isin(g.b, [i for i, n in enumerate(P.names) if n.startswith("wing") and n.endswith("_" + side)])
    b, v = g.b[w][::2], g.v[w][::2]
    root, sg = "wing0_" + side, 1 if side == "l" else -1

    def low(M):
        return float((np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]).min()) * 16
    for n, c in k.clips.items():
        if n in ("dead", "fly", "rest", "glide", "land", "up"):
            continue
        if "keys" in c:
            for q in c["keys"]:
                p = q["pose"][root] = list(q["pose"][root])
                for _ in range(40):
                    if low(P.M(q["pose"], q.get("feet"))) >= -most:
                        break
                    p[2] = r(p[2] + 3 * sg, 2)
        else:                                                         # over the whole of a stride
            p = c["pose"][root] = list(c["pose"][root])
            P.mo.spec["clips"]["_w"] = c
            for _ in range(40):
                if min(low(P.mo.pose("_w", i / 12) / P.size) for i in range(12)) >= -most:
                    break
                p[2] = r(p[2] + 2 * sg, 2)



@lord
def boss_roost_dragon():
    k = drake("boss_roost_dragon", "The dragon of the roost: old, char-black, the horns grown into a crown, one of them broken. The left wing was torn in some war and never healed; it is dragged like a cloak, and under it the wound is open yet. Between its breast scales one sees the fire before it comes.",
              {"coat": "#3b3634", "deep": "#1b1817", "light": "#6d5b4c", "points": "#2a2523", "scale": "#121010", "membrane": "#6b3a2b", "web_deep": "#3f2019", "horn": "#6f604b", "horn_deep": "#3a3026", "ember": "#ff8a2e", "claw": "#191513", "eye": "#ffc23c", "raw": "#4a1512", "raw_deep": "#1c0908", "scar": "#8a7360", "ash": "#8d8782", "scute": "#26211f"},
              {"old": {}}, wing=(17, 19, (37, 38, 34, 26)), horns=False, plates=None, size=4.3, texel=.5,
              torso=[(-16.5, 18.6, 2.8, 3.2), (-13.5, 18.6, 4.6, 5.2), (-8.0, 18.2, 5.2, 5.6), (-1.5, 17.8, 5.4, 6.0), (5.0, 17.8, 6.2, 7.6), (10.5, 19.0, 5.6, 7.2), (14.0, 20.2, 4.2, 5.6)],
              neck=((21.4, 11.5), (35.0, 22.5), [(-.12, 0, 4.7, 5.8), (.25, .1, 3.7, 4.4), (.6, .1, 2.9, 3.4), (1.0, 0, 2.6, 2.9)]), head_at=(36.2, 22.0, -14),
              head=[(-2.6, .4, 2.6, 2.5), (.8, .5, 3.5, 3.0), (3.6, .2, 2.9, 2.4), (6.2, -.4, 2.1, 1.75), (10.4, -.5, 1.9, 1.5), (12.4, -.3, 1.35, 1.2)], jaw=[(.6, -2.7, 2.7, .95), (5.4, -2.6, 2.1, .85), (11.6, -2.3, 1.35, .65)], eye=([2.75, 1.2, 3.9], .62, .40),
              tail=[(18.8, -15.0, 3.0, 3.2), (16.0, -23.0, 2.4, 2.5), (12.4, -31.0, 1.8, 1.9), (9.4, -39.0, 1.3, 1.3), (8.2, -47.0, .85, .85), (8.8, -55.0, .4, .4)], shoulder=(2.8, 4.6), thigh=(3.2, 5.8), k=1.6, c=2.7, paw=(2.5, 1.7, 5.8))
    k.mat("ember", "ember", grain=0, top=0, under=0, edge=0)
    k.mat("raw", "matte", grain=.2)
    k.mat("horn", "metal", grain=.16)
    k.parts = [p for p in k.parts if not p["name"].startswith(("ear", "fang", "lfang"))]
    k.paint = [q for q in k.paint if not (q.get("parts") and str(q["parts"][0]).startswith("ear"))]
    # teeth uneven, some gone
    for i, (x, y, z, n, w, side) in enumerate(((1.5, -1.6, 11.2, 2.4, .36, 0), (1.9, -1.8, 8.8, 1.5, .30, 0), (2.1, -1.9, 6.6, 1.9, .32, 1), (2.2, -2.0, 4.8, 1.2, .26, 0))):
        kw = {} if not side else {"mirror": False, "lopsided": True}
        on_head(k, "ufang%d%s" % (i, "_l" if not side else ""), "tooth", [[x, y, z, w, w], [x * 1.03, y - n * .6, z + .1, w * .7, w * .7], [x, y - n, z - n * .1, .04, .04]], **kw)
    for i, (x, y, z, n, w) in enumerate(((1.15, -2.0, 11.0, 2.0, .32), (1.75, -2.0, 7.6, 1.3, .26))):
        on_head(k, "dfang%d_l" % i, "tooth", [[x, y, z, w, w], [x * 1.1, y + n * .6, z, w * .7, w * .7], [x * 1.1, y + n, z, .04, .04]], bone="jaw")
    # the crown of horns: three pairs swept back; the great left one is broken off, the great right one is what is taken
    whole = [[2.0, 2.2, -.6, 1.15, 1.10], [3.6, 4.6, -4.2, 1.0, .95], [4.7, 5.6, -8.8, .76, .72], [4.6, 7.6, -13.2, .46, .44], [3.6, 10.4, -15.6, .06, .06]]
    on_head(k, "horn_great", "horn", [[-p[0]] + p[1:] for p in whole], mirror=False, lopsided=True, smooth=2)
    on_head(k, "horn_stump", "horn", whole[:2] + [[4.0, 5.0, -5.6, .86, .80], [4.1, 5.0, -5.9, .30, .55]], mirror=False, lopsided=True, smooth=2)
    for i, pts in enumerate(([[2.9, .9, -.6, .70, .70], [5.0, 1.4, -3.6, .52, .52], [6.0, 2.8, -7.0, .06, .06]], [[2.6, -1.2, -.4, .55, .55], [4.2, -1.8, -2.8, .40, .40], [4.9, -1.4, -5.2, .05, .05]], [[.9, 2.9, .8, .50, .50], [1.2, 4.6, -1.0, .36, .36], [1.2, 5.6, -3.0, .05, .05]])):
        on_head(k, "horn%d_l" % i, "horn", pts, smooth=2)
    for i, (x, z, n) in enumerate(((2.3, 1.2, 1.8), (1.9, 4.4, 2.3), (1.5, 7.6, 1.6))):
        on_head(k, "beard%d_l" % i, "horn", [[x, -3.3, z, .42, .42], [x * 1.12, -3.3 - n * .6, z - n * .4, .30, .30], [x * 1.05, -3.3 - n, z - n * .9, .04, .04]], bone="jaw")
    for i, (z, h_) in enumerate(((5.2, 1.0), (7.4, .8), (9.6, .9))):
        on_head(k, "snoutscale%d" % i, "scute", [[0, 1.5 - .11 * z + .55, z + .8, .7, .5], [0, 1.6 - .11 * z + .6 + h_, z - .5, .05, .05]])
    k.tint("horn_deep", .75, ["horn*", "beard*"], spots={"scale": .9, "min": .52, "seed": 3, "stretch": [3, .5, 3]})
    ridge(k, "plate", "scute", topline(k), 24, (1.6, 4.4), .55, 1.0)
    # breast plates from the throat to the belly, and what burns between them
    P = k.P
    (y0, z0), (y1, z1), rows = P["neck"]
    a = math.atan2(y1 - y0, z1 - z0)
    n = math.hypot(y1 - y0, z1 - z0)

    def pick(rows_, s):
        rows_ = sorted(rows_)
        for p, q in zip(rows_, rows_[1:]):
            if s <= q[0]:
                t = max(0, (s - p[0]) / (q[0] - p[0]))
                return [lerp(u_, v_, t) for u_, v_ in zip(p, q)]
        return list(rows_[-1])
    way = []
    for i in range(9):                                                # down the neck
        f = .94 - .86 * i / 8
        _, v, w, h = pick(rows, f)
        s = f * n
        way.append((y0 + math.sin(a) * s + math.cos(a) * (v - h), z0 + math.cos(a) * s - math.sin(a) * (v - h), w, math.degrees(a) - 0, "neck2" if f > .5 else "neck1"))
    for i in range(8):                                                # round the breast and along the belly
        z = lerp(13.4, -9.0, i / 7)
        _, v, w, h = pick(P["torso"], z)
        way.append((v - h, z, w, (58, 30, 10, 2, 0, -2, -4, -8)[i], "chest" if z > 3 else ("hind" if z < -7 else "body")))
    m = len(way)
    for i, (y, z, w, tip_, bone) in enumerate(way):
        q = i / (m - 1)
        t = math.radians(tip_)
        out_y, out_z = -math.cos(t), math.sin(t)
        k.block("breast%d" % i, "scute", bone, [0, y - out_y * .35, z - out_z * .35], (w * .60, .62, 1.12 if i < 9 else 1.30), rot=[-tip_, 0, 0], c=.25, taper=.86)
        k.block("fire%d" % i, "ember", bone, [0, y - out_y * .30 - math.sin(t) * 1.45, z - out_z * .30 - math.cos(t) * 1.45], (w * .56, .42, .46), rot=[-tip_, 0, 0], loose=[r(.02 + .86 * q, 3)] * 2)
        if i % 2 == 0 and i < 14:                                     # and up the flanks, between the scales
            for sd in (0, 1):
                k.tube("vein%d%d_l" % (i, sd), "ember", bone, [[w * .60, y - out_y * .9, z - out_z * .9, .07, .22], [w * .88, y - out_y * 2.6, z - out_z * 2.6 - sd * 1.1, .07, .30], [w * 1.02, y - out_y * (4.4 + sd), z - out_z * (4.4 + sd) - sd * 1.6, .06, .05]], up=[1, 0, 0], loose=[r(.05 + .86 * q, 3), r(min(.98, .12 + .86 * q), 3)])
    k.block("maw_fire", "ember", "jaw", [0, 33.9, 25.2], (1.1, .22, 3.2), rot=[14, 0, 0], loose=[0, 0])
    # the torn wing: two fingers broken short, the web in strips
    one_hand(k, ["web_l", "wingbone*"])
    k.cut(["web_l"], spots={"scale": 4.6, "min": .50, "seed": 7, "stretch": [1, 1, .4]})
    k.cut(["web_l"], spots={"scale": 1.4, "min": .66, "seed": 17})
    k.cut(["rgt_web"], spots={"scale": 3.4, "min": .80, "seed": 23})
    for p in k.parts:
        if p["name"] == "wingbonea_l":
            p["tube"][1:] = [[lerp(u_, v_, .74) for u_, v_ in zip(p["tube"][0], p["tube"][1])]]
            p["tube"][-1][3:] = [.32, .5]
        if p["name"] == "wingbonec_l":
            p["tube"][2] = [lerp(u_, v_, .45) for u_, v_ in zip(p["tube"][1], p["tube"][2])][:3] + [.2, .42]
    k.tint("web_deep", .6, ["rgt_web", "web_l"], spots={"scale": 3.0, "min": .5, "seed": 31})
    k.tint("scar", .5, ["rgt_web", "web_l"], spots={"scale": 1.0, "min": .70, "seed": 41, "stretch": [3, 1, .5]})
    # the wound beneath it
    k.block("wound", "raw", "chest", [5.55, 20.4, 3.6], (.65, 2.5, 3.7), rot=[0, -6, 10], c=1.1, lopsided=True)
    k.block("wound_deep", "raw_deep", "chest", [6.02, 20.3, 3.6], (.36, 1.5, 2.5), rot=[0, -6, 10], c=.7, lopsided=True)
    k.mat("raw_deep", "matte", "raw_deep")
    for i, (y, z, d) in enumerate(((23.0, 2.0, 40), (23.2, 5.2, 10), (18.0, 1.0, 150), (17.6, 5.0, 170), (20.4, 7.4, -80), (20.8, -.4, 90))):
        k.block("curl%d" % i, "scute", "chest", [6.0, y, z], (.35, .9, .8), rot=[d, 0, -28 if y > 20.6 else 28], taper=.5, lopsided=True)
    k.tube("weep", "raw", "chest", [[6.0, 18.4, 3.2, .1, .8], [5.9, 16.0, 3.0, .1, .45], [5.0, 13.4, 2.8, .1, .08]], up=[1, 0, 0], lopsided=True)
    k.tint("raw_deep", .7, ["wound"], spots={"scale": .9, "min": .5, "seed": 5})
    # an old skin: scars on the snout, ash along the back
    k.tint("scar", .8, ["head"], space="part", x=[.6, 1.1], z=[3.0, 9.0], y=[0, 9])
    k.tint("scar", .7, ["torso", "neck"], spots={"scale": 2.2, "min": .74, "seed": 13, "stretch": [.3, 1, 2]})
    k.tint("ash", .45, ["torso", "neck", "tail", "head", "plate*"], n=[0, 1, 0], nmin=.45, spots={"scale": 1.6, "min": .52, "seed": 21})
    k.coats = {"old": {}}
    leaves(k, ["horn_great"], "head", [-4.4, 41.6, 12.4])
    k.look = {"rim": .36, "eye_shine": .9, "glow_energy": 2.4, "hot_peak": .85}
    k.extra.update(grand=True, hot=["rear", "breath", "feint", "signature"])
    _dragon_clips(k)
    return k


def _dragon_clips(k):
    beast_clips(k, ("slam", "tail"), fly=True, rest_curl=1.0)
    u, C, T = k.u, k.clips, k.geo["tails"]
    trail = dragged(k)
    fold = {n: v for n, v in k.wing["fold"].items() if n.endswith("_r")}
    show = {n: v for n, v in k.wing["show"].items() if n.endswith("_r")}
    up = {n: v for n, v in k.wing["up"].items() if n.endswith("_r")}
    flat = {n: v for n, v in k.wing["flat"].items() if n.endswith("_r")}
    half = {n: [r(x * .45 + y * .55, 1) for x, y in zip(trail[n], (k.wing["show"][n] + [0, 0, 0])[:3])] for n in trail}      # as high as it still goes
    rest_w = mix(fold, trail)
    # its height is in its back; the neck is carried low and forward, so that whoever stands before it is looked in the eye
    carry = {"neck1": [10, 0, 0], "neck2": [46, 0, 0], "head": [-34, 0, 0], "jaw": [3, 0, 0]}
    for n in ("stand", "walk", "run"):
        C[n]["pose"].update(copy.deepcopy(rest_w))
        C[n]["pose"].update(copy.deepcopy(carry))
    for n in ("walk", "run"):                                         # it catches on the ground at every step
        C[n]["osc"] += [{"bone": "wing0_l", "ch": "rz", "amp": 3.0 if n == "walk" else 5.0, "k": 2, "at": .1}, {"bone": "wing1_l", "ch": "ry", "amp": 4.0, "at": .3}, {"bone": "body", "ch": "rz", "amp": 1.6, "at": .1}]
    base = {"pose": rest_w}

    def once(name, rows, cycle):
        k.once(name, [(t, both(p) if not any(b.startswith("wing") for b in p) else p, f) for t, p, f in rows], cycle)
        for q in C[name]["keys"]:
            for b, v in rest_w.items():
                q.setdefault("pose", {}).setdefault(b, list(v))
    s0 = carry
    # PARRY: up on its haunches, the breast open and alight, both forefeet over him (17.5 m: its hall has 18)
    high = mix({"body": [-43, 0, 0, 0, 3.2 * u - 3.4, -3.4 * u], "chest": [-8, 0, 0], "neck1": [10, 0, 0], "neck2": [14, 0, 0], "head": [32, 0, 0], "jaw": [30, 0, 0], "tail0": [40, 0, 0]}, up, half)
    high1 = mix(high, {"body": [-3, 0, 0], "neck1": [-4, 0, 0]})
    hf = {"fore_l": [1.4 * u, 14.0 * u, 2.0 * u, 30], "fore_r": [-1.4 * u, 12.6 * u, 3.4 * u, 30], "hind_l": [.8 * u, 0, 0], "hind_r": [-.8 * u, 0, 0]}
    low = mix({"body": [8, 0, 0, 0, -2.2 * u, 2.0 * u], "chest": [5, 0, 0], "neck1": [22, 0, 0], "neck2": [6, 0, 0], "head": [-16, 0, 0], "jaw": [22, 0, 0]}, show, trail)
    lf = {"fore_l": [.9 * u, 0, 4.6 * u], "fore_r": [-.9 * u, 0, 4.0 * u]}
    once("rear", [(0, s0, {}), (.6, high, hf), (.82, high, hf), (1, high1, hf)], 1.3)
    once("strike", [(0, high1, hf), (LAND, low, lf), (.80, mix(low, {"head": [4, 0, 0]}), lf), (1, s0, {})], .62)
    # NO PARRY: flat to the floor, the whole of it turned, the tail out as wide as it is long on the one side and the head on the other
    tail = lambda y, x=0: {n: [r(x / len(T), 2), r(y / len(T), 2), 0] for n in T}      # noqa: E731
    wide = mix({"body": [3, 44, 0, 0, -5.4 * u, -.6 * u], "chest": [2, 12, 0], "neck1": [30, -34, 0], "neck2": [8, -32, 0], "head": [-30, -18, 0], "jaw": [26, 0, 0]}, tail(66, 2), fold, half)
    wf = {"fore_l": [3.0 * u, 0, 3.0 * u], "fore_r": [-3.0 * u, 0, 1.0 * u], "hind_l": [3.0 * u, 0, 1.6 * u], "hind_r": [-3.0 * u, 0, -1.6 * u]}
    wide1 = mix(wide, {"body": [0, 4, 0, 0, -.3 * u, 0]}, tail(8))
    comes = mix({"body": [2, -78, 0, 0, -4.8 * u, 1.0 * u], "chest": [2, -14, 0], "neck1": [24, 42, 0], "neck2": [6, 36, 0], "head": [-24, 24, 0], "jaw": [30, 0, 0]}, tail(-96, 6), show, half)
    round_ = mix({"body": [2, -90, 0, 0, -4.4 * u, .8 * u], "chest": [2, -10, 0], "neck1": [22, 50, 0], "neck2": [6, 40, 0], "head": [-22, 30, 0], "jaw": [24, 0, 0]}, tail(-132, 6), show, half)
    cf = {"fore_l": [1.0 * u, 2.0 * u, 0], "fore_r": [-1.0 * u, 1.2 * u, 0], "hind_l": [1.0 * u, 0, 0], "hind_r": [-1.0 * u, .8 * u, 0]}
    once("rear2", [(0, s0, {}), (.6, wide, wf), (.82, wide, wf), (1, wide1, wf)], 1.2)
    once("strike2", [(0, wide1, wf), (.26, mix(wide1, {"body": [0, -34, 0]}), wf), (LAND, comes, cf), (.72, round_, cf), (1, s0, {})], .85)
    # the false one: the torn wing lifts off the floor first; then the head goes up as if to bite; then all of it turns
    lift = mix({"body": [-2, 0, -4], "neck1": [-6, 0, 0], "head": [4, 0, 0]}, fold, half)
    bite = mix({"body": [-20, 0, 0, 0, 1.0 * u, -2.0 * u], "chest": [-8, 0, 0], "neck1": [-26, 0, 0], "neck2": [-6, 0, 0], "head": [44, 0, 0], "jaw": [38, 0, 0]}, up, half)
    bf = {"fore_l": [.6 * u, 3.0 * u, .6 * u, 20], "fore_r": [-.6 * u, 2.4 * u, .8 * u, 20]}
    once("feint", [(0, s0, {}), (.18, lift, {}), (.40, bite, bf), (.52, bite, bf), (.74, wide, wf), (.88, wide, wf), (1, wide1, wf)], 1.9)
    # fire: the neck is drawn back and low, the glow climbs; then it leans into it and turns its head across
    draw = mix({"body": [-8, 0, 0, 0, -1.0 * u, -2.6 * u], "chest": [-10, 0, 0], "neck1": [-30, 0, 0], "neck2": [-26, 0, 0], "head": [50, 0, 0], "jaw": [4, 0, 0]}, show, trail)
    blow = mix({"body": [6, 0, 0, 0, -2.0 * u, 1.4 * u], "chest": [5, 0, 0], "neck1": [30, 14, 0], "neck2": [16, 12, 0], "head": [-32, 10, 0], "jaw": [50, 0, 0]}, show, trail)
    over = mix(blow, {"neck1": [0, -28, 0], "neck2": [0, -24, 0], "head": [0, -20, 0]})
    once("breath", [(0, s0, {}), (.30, draw, {}), (.44, draw, {}), (.54, blow, lf), (.80, over, lf), (.88, mix(over, {"jaw": [-34, 0, 0]}), lf), (1, s0, {})], 2.6)
    once("hurt", [(0, s0, {}), (.35, mix({"body": [0, 0, 7, 0, -1.2 * u, -1.4 * u], "chest": [6, 0, 0], "neck1": [6, 26, 0], "neck2": [0, 16, 0], "head": [6, 18, 14], "jaw": [30, 0, 0]}, fold, half), {}), (1, s0, {})], .42)
    # staggered: the legs on the bad side go, it lies down on the torn wing and cannot lift its head
    fall = mix({"body": [-6, 0, 12, 0, -1.6 * u, -2.0 * u], "neck1": [-22, 18, 0], "neck2": [-14, 10, 0], "head": [10, 10, 16], "jaw": [34, 0, 0]}, show, half)
    down = mix({"body": [6, 0, -9, 0, -7.4 * u, .6 * u], "chest": [4, 0, 0], "neck1": [36, 10, 0], "neck2": [14, 10, 0], "head": [-20, 8, -10], "jaw": [18, 0, 0]}, {n: v for n, v in flat.items()}, trail)
    df = {"fore_l": [3.2 * u, 0, 4.0 * u], "fore_r": [-2.0 * u, 0, 2.4 * u], "hind_l": [2.6 * u, 0, 2.6 * u], "hind_r": [-2.0 * u, 0, 1.0 * u]}
    once("reel", [(0, s0, {}), (.14, fall, {}), (.34, down, df), (.52, mix(down, {"head": [6, 0, 4], "jaw": [8, 0, 0]}), df), (.74, down, df), (1, s0, {})], 2.4)
    # the plain blow: a bite, the neck drawn back no higher than it is carried
    back = mix({"body": [-3, 0, 0, 0, -1.2 * u, -2.2 * u], "neck1": [4, 0, 0], "neck2": [-26, 0, 0], "head": [22, 0, 0], "jaw": [24, 0, 0]}, fold, trail)
    snap = mix({"body": [5, 0, 0, 0, -1.4 * u, 2.4 * u], "chest": [4, 0, 0], "neck1": [30, 0, 0], "neck2": [14, 0, 0], "head": [-26, 0, 0], "jaw": [40, 0, 0]}, fold, trail)
    once("blow", [(0, s0, {}), (.32, back, {}), (.5, back, {}), (.5 + LAND / 2 - .06, snap, lf), (.5 + LAND / 2, mix(snap, {"jaw": [-34, 0, 0]}), lf), (.86, mix(snap, {"jaw": [-30, 0, 0], "neck1": [-6, 0, 0]}), lf), (1, s0, {})], 1.4)
    k.extra["feint"] = {"turn": .52, "end": 1.0, "hit": "strike2"}
    # seen: the head comes up, and it opens everything it has, the torn one too
    call0 = mix({"body": [-6, 0, 0, 0, .2 * u, -1.0 * u], "neck1": [-18, 0, 0], "neck2": [-10, 0, 0], "head": [18, 0, 0], "jaw": [4, 0, 0]}, fold, trail)
    call = mix({"body": [-14, 0, 0, 0, .8 * u, -.8 * u], "chest": [-6, 0, 0], "neck1": [-4, 0, 0], "neck2": [4, 0, 0], "head": [2, 0, 0], "jaw": [48, 0, 0]}, up, half)
    down2 = mix({"body": [4, 0, 0, 0, -1.8 * u, .8 * u], "chest": [4, 0, 0], "neck1": [28, 0, 0], "neck2": [8, 0, 0], "head": [-24, 0, 0], "jaw": [30, 0, 0]}, show, trail)
    once("signature", [(0, s0, {}), (.22, call0, {}), (.38, call, {}), (.50, mix(call, {"head": [-6, 12, 0]}), {}), (.62, mix(call, {"head": [-6, -12, 0]}), {}), (.78, down2, lf), (1, s0, {})], 3.6)
    for n in ("rest", "dead"):
        for q in C[n].get("keys", [C[n]]):
            q["pose"].update({b: list(v) for b, v in rest_w.items() if n == "rest" or b not in q["pose"]})
    lord_event_clips.dragon(k, once, s0, both, {"up": up, "half": half, "show": show, "flat": flat, "fold": fold, "trail": trail, "spread": {n: [r(x * .25 + y * .75, 1) for x, y in zip(trail[n], (k.wing["show"][n] + [0, 0, 0])[:3])] for n in trail}}, blow, over, draw, lf)
    for n in ("feed", "idle", "notice"):      # of notice there is room for none: the call serves
        C.pop(n, None)
    under_roof(k, 17.6 / grown(k) * 16)                               # the roost has 18 m of clear air (site_dressing_roost.gd)
    wing_on_floor(k)


@end_of("boss_roost_dragon")
def _last_breath(spec, clip, A):
    """The fire goes out from the throat back (the light of a dead body, creature_body.gdshaderinc); what is left of it
    is breathed out."""
    A.scene(1.6)
    j = A.last["pose"].get("jaw", [0, 0, 0])[0]
    A.turn(.0, .40, {"jaw": [j + 7, 0, 0]})
    A.turn_on(.55, 1.0, {"jaw": [j - 3, 0, 0]})
