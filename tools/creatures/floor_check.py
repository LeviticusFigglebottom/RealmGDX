"""The creature gate's floor, mirror and reach checks for monsters, in numpy: seconds instead of a Godot slot.

  python -B tools/creatures/floor_check.py [id ...]      prints what would fail; exit 1 if anything does"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                                                   # noqa: E402

import monster_kit as mk                                              # noqa: E402
import pymodel as pm                                                 # noqa: E402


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
        if c == "fly" or (c == "dead" and spec.get("sinks")):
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
    print("%d faults in %d" % (bad, len(ids)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
