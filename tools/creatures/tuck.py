"""Holds what hangs on a great body out of the floor: skirts, mantles, aprons, roots, chains, a bell that rolls.

The lords' clips are posed by hand, and a hem or a root follows its bone. Where one of them would go into the ground, the
bone it hangs on is turned (as little as does it) at the moments that show it; only where no such bone helps is the whole
body raised. The measure is that of game/creatures/tests/test_creatures.gd FLOOR. Deaths are not touched (falls.py)."""
import fnmatch
import monster_kit as mk
from monster_kit import r

SKIP = ("dead", "fly", "glide")
FIRM = ("body", "spine", "chest", "neck1", "head", "hips", "pelvis")          # these carry the shape of the pose: never turned
STEPS = (-24, -12, -6, 6, 12, 24)


def allow(spec):
    return .035 * max(1.0, spec["stature"]["height"] / 1.4) * 1.6


def _eye(g, spec):
    np = g.np
    legs = set(g.legs)
    out = np.array([i in legs or n.startswith("sway") or n.endswith("bone") for i, n in enumerate(g.names)])
    held, at = [], 0
    own = {p["name"]: bool(p.get("mirror")) for p in spec["parts"]}
    for st in g.pm.Mesh(spec).strips:
        n = (len(st["a"]) - 1) * 4 * (2 if st["two"] else 1)
        q = next((p for p in spec["parts"] if p["name"] == st["part"]), None)
        held += [q is not None and str(q.get("bone", "")).startswith("hand_") and not own[q["name"]]] * n
    return ~(out[g.b] | np.array(held))


def dress(spec):
    """The spec with its clips held clear, and the names of what was changed."""
    g = mk._Ground(spec)
    np, size = g.np, spec.get("size") or 1.0
    see = _eye(g, spec)
    want = allow(spec) * .6
    par = g.mo.par
    done = []

    def ys(name, ph):
        M = g.pose(name, ph)[g.b]
        y = (M[:, 1, :3] * g.v).sum(1) + M[:, 1, 3]
        return np.where(see, y, 9.0)

    def under(name, phases):
        return sum(float(np.maximum(0, -want - y).max()) + .02 * float(np.maximum(0, -want - y).sum()) for y in (ys(name, p) for p in phases))
    for name, c in spec["clips"].items():
        if name in SKIP:
            continue
        keys = c.get("keys")
        grid = [i / 12 for i in range(13)] + ([q["t"] for q in keys] if keys else [])
        for _ in range(60):
            low = [(float(ys(name, p).min()), p) for p in grid]
            deep, ph = min(low)
            if deep >= -want:
                break
            if name not in done:
                done.append(name)
            if keys:
                near = sorted(keys, key=lambda q: abs(q["t"] - ph))
                a = [q for q in keys if q["t"] <= ph + 1e-6][-1:]
                b = [q for q in keys if q["t"] >= ph - 1e-6][:1]
                where = [q for q in {id(q): q for q in a + b}.values()] or near[:1]
                where = [q for q in where if min(ys(name, q["t"])) < -want * .5] or [near[0]]
                phases = [ph] + [q["t"] for q in where]
            else:
                where, phases = [c], [i / 6 for i in range(6)] + [ph]
            y = ys(name, ph)
            bone = int(g.b[int(y.argmin())])
            chain = []
            while bone >= 0 and len(chain) < 5 and g.names[bone] not in FIRM:
                chain.append(g.names[bone])
                bone = par[bone]
            was, best = under(name, phases), None
            for bn in chain:
                olds = [list(q.setdefault("pose", {}).get(bn, [0, 0, 0])) for q in where]
                for ax in (0, 2):
                    for st in STEPS:
                        for q, o in zip(where, olds):
                            n = list(o)
                            n[ax] = r(n[ax] + st, 2)
                            q["pose"][bn] = n
                        gain = (was - under(name, phases)) / (abs(st) + 6)
                        if gain > 4e-4 and (best is None or gain > best[0]):
                            best = (gain, bn, [list(q["pose"][bn]) for q in where])
                for q, o in zip(where, olds):
                    q["pose"][bn] = o
                    if not any(o):
                        del q["pose"][bn]
            if best:
                for q, n in zip(where, best[2]):
                    q["pose"][best[1]] = n
                continue
            for q in where:                                    # nothing it hangs on helps: he stands so much higher
                b = list(q.setdefault("pose", {}).get("body", [0, 0, 0]))
                b += [0] * (6 - len(b))
                b[4] = r(b[4] + max(.3, min(-want - deep, .12) * 16 / size * .6), 2)
                q["pose"]["body"] = b
    for a, z in (("rear", "strike"), ("rear2", "strike2")):    # a stroke begins as its wind-up ended
        if a in done and z in spec["clips"]:
            spec["clips"][z]["keys"][0]["pose"] = {b: list(v) for b, v in spec["clips"][a]["keys"][-1]["pose"].items()}
    return done


def clear_fall(spec):
    """The death, as falls.py made it: where something of it is still too deep, it lies that much higher at that moment."""
    c = spec["clips"].get("dead")
    if not c or "keys" not in c:
        return spec
    g = mk._Ground(spec)
    see = _eye(g, spec)
    size = spec.get("size") or 1.0
    for q in c["keys"]:
        M = g.pose("dead", q["t"])[g.b]
        y = float(g.np.where(see, (M[:, 1, :3] * g.v).sum(1) + M[:, 1, 3], 9.0).min())
        over = -allow(spec) * .7 - y
        if over > 0:
            b = list(q.setdefault("pose", {}).get("body", [0, 0, 0]))
            b += [0] * (6 - len(b))
            b[4] = r(b[4] + over * 16 / size, 2)
            q["pose"]["body"] = b
    return spec


def reaches(spec):
    """How far before his middle the drawn blow comes, in metres, between a man's shin and his crown: {plain, heavy, sweep}.
    A sweep counts all round him. Who runs the fight can let the blow hurt just as far as it is seen."""
    g = mk._Ground(spec)
    np, out = g.np, {}
    for key, name, at in (("plain", "blow", .5 + .55 / 2), ("heavy", "strike", .55), ("sweep", "strike2", .55)):
        if name not in spec["clips"]:
            continue
        far = 0.0

        def at_(t):
            M = g.pose(name, t)[g.b]
            return np.einsum("nij,nj->ni", M[:, :, :3], g.v) + M[:, :, 3]
        went = np.linalg.norm(at_(at) - at_(at - .12), axis=1)          # what strikes is what moves: not the tail that lies there
        fast = went > max(.25, .35 * float(np.percentile(went, 99)))
        for s in (-.06, 0.0, .06):
            p = at_(at + s)[fast]
            p = p[(p[:, 1] > .25) & (p[:, 1] < 2.0)]
            q = p[np.abs(p[:, 0]) < np.maximum(.5, p[:, 2] * .6)]
            far = max(far, float(q[:, 2].max()) if len(q) else 0.0)
            if key == "sweep" and len(p):
                far = max(far, float(np.hypot(p[:, 0], p[:, 2]).max()))
        out[key] = r(far, 2)
    return out


# what each blow is drawn by (game/creatures/lord_show.gd): its wind-up and the stroke itself, both must go under the roof
BLOWS = {"plain": ("blow",), "heavy": ("rear", "strike"), "sweep": ("rear2", "strike2"), "gaze": ("gaze",), "false": ("feint",)}


# what he does only because of what is in his hall (LordShow.event): a hall is not laid out for it, whoever lets him do it asks `shown`
EVENTS = ("pillar", "rise", "scrape", "charge", "tear", "to_stone", "glide", "land", "offer", "breath_in", "breath_out", "open", "up", "lie_down", "leap",
          "lain", "lain_walk", "sits_up", "shy", "askew", "askew_walk", "down", "low", "low_rear", "low_strike", "low_rear2", "low_strike2", "write", "write_end", "bends", "rises", "sinks")


# what he does of himself: this is how tall and wide he is
OWN = ("stand", "walk", "run", "guard", "guard_walk", "guard_side", "rest", "idle", "notice", "signature", "rear", "strike", "rear2", "strike2", "blow", "feint", "gaze", "breath", "mend", "hurt", "reel", "dead", "fly")


def needs(spec):
    """{high, half, tall}: his tallest moment and his widest to a side in all he does of himself, metres, for whoever lays out his
    hall; and the tallest moment of every blow, for whoever chooses one under a low roof. What he may take into his hand counts
    only while he has it: `carried`, the same blows with it. `shown`: how high each clip goes that the hall calls for."""
    g = mk._Ground(spec)
    np, top, half, tops, shown = g.np, 0.0, 0.0, {}, {}
    cut = [q["parts"] for q in next(iter(spec.get("coats", {}).values()), {}).get("paint", []) if q.get("mode") == "cut"]
    away = []
    for st in g.pm.Mesh(spec).strips:                     # parts his first coat does not show: not on him till he takes them up
        away += [any(fnmatch.fnmatchcase(st["part"], n) for names in cut for n in names)] * ((len(st["a"]) - 1) * 4 * (2 if st["two"] else 1))
    bare = ~np.array(away)
    for name in spec["clips"]:
        if name not in OWN + EVENTS and not name.endswith("_c"):
            raise SystemExit("%s: is the clip `%s` his own (OWN: it counts into his height) or his hall's (EVENTS)? tools/creatures/tuck.py" % (spec["id"], name))
        if name in ("fly", "run", "hurt", "notice"):
            continue
        with_it = name.endswith("_c") or name == "tear"
        for i in range(17):
            M = g.pose(name, i / 16)[g.b]
            p = np.einsum("nij,nj->ni", M[:, :, :3], g.v) + M[:, :, 3]
            p = p if with_it else p[bare]
            tops[name] = max(tops.get(name, 0.0), float(p[:, 1].max()))
            if not with_it and name not in EVENTS:
                half = max(half, float(np.abs(p[:, 0]).max()))
        if name in EVENTS:
            shown[name] = r(tops[name], 2)
        elif not with_it:
            top = max(top, tops[name])

    def of(end):
        return {k: r(max(tops[c + end] for c in v if c + end in tops), 2) for k, v in BLOWS.items() if v[0] + end in tops}
    out = {"high": r(top, 2), "half": r(half, 2), "tall": of("")}
    if of("_c"):
        out["carried"] = of("_c")
    if shown:
        out["shown"] = shown
    return out


def report(spec):
    g = mk._Ground(spec)
    see = _eye(g, spec)
    out = []
    for name in spec["clips"]:
        if name in ("fly", "glide"):
            continue
        worst = (0, "", 0)
        for i in range(13):
            M = g.pose(name, i / 12)[g.b]
            y = g.np.where(see, (M[:, 1, :3] * g.v).sum(1) + M[:, 1, 3], 9.0)
            j = int(y.argmin())
            worst = min(worst, (float(y[j]), g.names[g.b[j]], i / 12))
        if worst[0] < -allow(spec):
            out.append("%s: %s %.0f mm at %.2f" % (name, worst[1], -worst[0] * 1000, worst[2]))
    return out


if __name__ == "__main__":
    import json
    import os
    import sys
    for sid in sys.argv[1:]:
        s = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "creatures", sid + ".json"), encoding="utf8"))
        print(sid, "allowed %.0f mm" % (allow(s) * 1000), report(s) or "clear")
