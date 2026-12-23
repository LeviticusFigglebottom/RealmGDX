"""The creature gate's floor, mirror and reach checks for monsters, in numpy: seconds instead of a Godot slot.

  python -B tools/creatures/floor_check.py [id ...]      prints what would fail; exit 1 if anything does"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                                                   # noqa: E402

import monster_kit as mk                                              # noqa: E402
import pymodel as pm                                                 # noqa: E402


def lies(spec, mo, v, b):
    """The dead have bent limbs and lie where they fell: no straight leg, no long body turned round. [faults]"""
    out = []
    M = mo.pose("dead", 1)
    if spec["id"] != "skeleton_risen":
        for q in mo.legs:
            at = [M[i][:, 3] for i in q["ids"]]
            whole = sum(float(np.linalg.norm(b - a)) for a, b in zip(at, at[1:]))
            if len(q["ids"]) < 5 and float(np.linalg.norm(at[-1] - at[0])) > .955 * whole:
                out.append("STRAIGHT dead: %s is %.0f%% stretched" % (q["name"], 100 * float(np.linalg.norm(at[-1] - at[0])) / whole))
    names = [b[0] for b in mo.bones]
    ends = [n for n in names if n.startswith("tail")]
    if not mo.legs and len(ends) > 3 and "head" in names:
        one, two = names.index("head"), names.index(ends[-1])
        w = []
        for X in (mo.pose("stand", 0), M):
            d = X[one][[0, 2], 3] - X[two][[0, 2], 3]
            w.append(d / np.linalg.norm(d))
        turn = np.degrees(np.arccos(np.clip(float(w[0] @ w[1]), -1, 1)))
        if turn > 25:
            out.append("TURNED dead: it lies %.0f degrees from how it stood" % turn)
    if spec["clips"]["dead"].get("even"):
        # and nothing flicks out and back on the way down: way there and way back, less the way made, in body heights
        ends = [np.array([0, 0, 0.0]) if not (b == i).any() else v[b == i][(v[b == i] ** 2).sum(1).argmax()] for i in range(len(mo.bones))]
        P = np.array([[X[i][:, :3] @ e + X[i][:, 3] for i, e in enumerate(ends)] for X in (mo.pose("dead", k / 48) for k in range(49))])
        s = np.linalg.norm(P[:-4] - P[2:-2], axis=2) + np.linalg.norm(P[2:-2] - P[4:], axis=2) - np.linalg.norm(P[:-4] - P[4:], axis=2)
        k, i = np.unravel_index(s.argmax(), s.shape)
        X = mo.pose("stand", 0)
        tall = float(((X[b][:, 1, :3] * v).sum(1) + X[b][:, 1, 3]).max())
        if s[k, i] > .7 * tall:
            out.append("FLICK dead: %s @%.2f %.2f m out and back" % (names[i], (k + 2) / 48, s[k, i]))
    return out


def planted():
    """The dead that must be refused: a leg made straight, a long one turned round, an arm that flicks."""
    import copy
    bad = []
    for sid, word in (("wolf", "STRAIGHT"), ("frost_wyrm", "TURNED"), ("stone_giant", "FLICK")):
        spec = copy.deepcopy(pm.load(sid))
        a = pm.Mesh(spec).arrays()
        v, b = a["v"], a["bk"][:, 0].astype(int)
        keys = spec["clips"]["dead"]["keys"]
        if lies(spec, pm.Motion(spec), v, b):
            bad.append("%s is refused as it is" % sid)
        if word == "STRAIGHT":
            for q in keys[-1]["feet"].values():
                q[1] -= 30
        elif word == "TURNED":
            keys[-1]["pose"]["body"][1] += 60
        else:
            keys[14]["pose"]["upper_arm_r"][0] += 170                  # the arm with the club
        if not any(x.startswith(word) for x in lies(spec, pm.Motion(spec), v, b)):
            bad.append("%s: planted %s was not seen" % (sid, word))
    return bad


def check(sid):
    spec = pm.load(sid)
    if "stature" not in spec:
        return []
    out = []
    m = pm.Mesh(spec)
    a = m.arrays()
    v, b = a["v"], a["bk"][:, 0].astype(int)
    mo = pm.Motion(spec)
    names = [q[0] for q in mo.bones]
    if len(a["i"]) >= (12000 if spec.get("grand") else 4200) or m.size > (896 if spec.get("grand") else 448):
        out.append("BUILD %d tris, atlas %d" % (len(a["i"]), m.size))
    held = set(p["name"] for p in spec["parts"] if str(p.get("bone", "")).startswith("hand_") and not p.get("mirror"))
    keep, at = np.ones(len(v), bool), 0
    some = mk.some_wear(spec)
    worn = np.zeros(len(v), bool)
    lop = {}
    loose = {p["name"] for p in spec["parts"] if p.get("lopsided")}
    for st in m.strips:
        n = (len(st["a"]) - 1) * 4 * (2 if st["two"] else 1)
        if st["part"] in held:
            keep[at:at + n] = False
        if st["part"] in some or pm.other(st["part"]) in some:
            worn[at:at + n] = True
        at += n
        if not st["part"].endswith(("_l", "_r")) and st["part"] not in loose:
            x = np.concatenate([st["a"][:, 0], st["b"][:, 0]])
            q = lop.setdefault(st["part"], [9e9, -9e9])
            q[0], q[1] = min(q[0], x.min()), max(q[1], x.max())
    off = [k for k, q in lop.items() if abs(q[0] + q[1]) > 1e-3]
    if off:
        out.append("MIRROR lopsided and not said so: " + ", ".join(off))
    heldv = ~keep
    keep &= ~np.isin(b, [i for i, n in enumerate(names) if n.startswith("sway") or n.endswith("bone") or i in mo.legb])
    allow = .035 * max(1.0, spec["stature"]["height"] / 1.4) * 1.6
    for c, d in spec["clips"].items():
        if c == "fly" or spec.get("afloat") or (c == "dead" and spec.get("sinks")):
            continue
        worst = (0, "")
        for ph in [i / 12 for i in range(13)]:
            M = mo.pose(c, ph)
            y = (M[b][:, 1, :3] * v).sum(1) + M[b][:, 1, 3]
            y = np.where(keep, y, 9)
            if c in ("dead", "rest"):
                y = y + worn * .2 * spec["stature"]["height"] / 1.8      # a hat or a pouch is crushed under who lies on it
            i = int(y.argmin())
            if y[i] < worst[0]:
                worst = (float(y[i]), names[b[i]] + " @%.2f" % ph)
        if worst[0] < -allow:
            out.append("FLOOR %s: %s %.0f mm (allowed %.0f)" % (c, worst[1], -worst[0] * 1000, allow * 1000))
        if c == "dead" and heldv.any() and d.get("even"):
            M = mo.pose(c, 1)
            lo = float(((M[b][:, 1, :3] * v).sum(1) + M[b][:, 1, 3])[heldv].min())
            if lo < -max(.08, .03 * spec["stature"]["height"]):
                out.append("FLOOR dead: what it held is %.0f mm in the ground" % (-lo * 1000))
        if c == "dead":
            # nor does a falling one hang in the air: some of it is on the ground from the middle of its fall on
            for i in ((12,) if spec.get("hovers") else range(6, 13)):
                M = mo.pose(c, i / 12)
                y = (M[b][:, 1, :3] * v).sum(1) + M[b][:, 1, 3]
                y = np.where(np.isin(np.arange(len(v)), np.flatnonzero(heldv | worn)), 9, y)
                if y.min() > max(.06, .05 * spec["stature"]["height"]):
                    out.append("FLOAT dead @%.2f: %.0f mm up" % (i / 12, y.min() * 1000))
                    break
            # and a long dead one lies along all its length, not on its middle with the ends in the air
            if not mo.legs and sum(n.startswith("tail") for n in names) > 6:
                y = (mo.pose(c, 1)[b][:, 1, :3] * v).sum(1) + mo.pose(c, 1)[b][:, 1, 3]
                up = max((float(y[b == i].min()), n) for i, n in enumerate(names) if n.startswith(("tail", "neck", "body")) and (b == i).any())
                if up[0] > .25:
                    out.append("FLOAT dead: %s %.0f mm up" % (up[1], up[0] * 1000))
            out += lies(spec, mo, v, b)
        if d.get("legs") and d.get("stride"):
            short = 0
            for i in range(48):
                _, _, foot, _, _ = mo._gather(c, i / 48)
                X = mo.pose(c, i / 48) / mo.size
                for j, q in enumerate(mo.legs):
                    x = X[q["ids"][-1]]
                    short = max(short, float(np.linalg.norm(x[:, 3] * 16 + x[:, :3] @ q["sole"] - q["rest"] - foot[j])) / 16 * mo.size)
            if short > .028:
                out.append("REACH %s: %.0f mm" % (c, short * 1000))
    return out


def main():
    ids = sys.argv[1:] or sorted(f[:-5] for f in os.listdir(pm.DATA) if f.endswith(".json"))
    bad = 0
    with ProcessPoolExecutor(12) as ex:
        for i, res in zip(ids, ex.map(check, ids)):
            for t in res:
                print("%s  %s" % (i, t))
                bad += 1
    if not sys.argv[1:]:
        for t in planted():
            print("PLANTED  " + t)
            bad += 1
    print("%d faults in %d" % (bad, len(ids)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
