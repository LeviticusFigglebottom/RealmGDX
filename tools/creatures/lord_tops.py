"""How much air each lord needs, by what he is doing, for the halls that are built for him.

Writes data/dungeons/db/lord_tops.json from data/creatures/boss_*.json: for every lord and every posture the height of
his body over the floor he stands on, by direction (WAYS of them, the first straight
ahead, then round towards his +x side) and metre by metre from his middle outward, and the width of his way. game/world/dungeons/tests/test_lord_rooms.gd holds the halls against it.

  python -B tools/creatures/lord_tops.py          write it
  python -B tools/creatures/lord_tops.py check    exit 1 when it is not what the bodies say
"""
import fnmatch
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import tuck  # noqa: E402

OUT = os.path.join(ROOT, "data", "dungeons", "db", "lord_tops.json")
STEPS = 25
WAYS = 16
# what he cannot choose by the roof, first; `_c` (and the tearing): with a pillar of his own place in his hands
POSTURES = {
    "stands": ["stand", "notice", "rest", "feed", "idle", "offer"],
    "walks": ["walk", "run"],
    "struck": ["hurt"],
    "reels": ["reel"],
    "falls": ["dead"],
    "shows": ["signature", "open", "breath", "breath_in", "breath_out", "lie_down", "mend"],
    "flies": ["fly", "glide", "land", "up"],
    "leaps": ["leap"],
    "strikes": ["rear", "strike", "rear2", "strike2", "feint", "blow", "gaze", "charge", "scrape"],
}

# only in the place that is called his: there are pillars to rise from and to tear out
HIS_PLACE = ("tear", "pillar", "rise", "to_stone")
# the leap off the ledge is asked moment by moment: under the rock it is low, over the hole it may open its wings
MOMENTS = 21


def tops(spec):
    g = tuck.mk._Ground(spec)
    np = g.np
    cut = [q["parts"] for q in next(iter(spec.get("coats", {}).values()), {}).get("paint", []) if q.get("mode") == "cut"]
    away = []
    for st in g.pm.Mesh(spec).strips:
        gone = any(fnmatch.fnmatchcase(st["part"], n) for names in cut for n in names)
        away += [gone] * ((len(st["a"]) - 1) * 4 * (2 if st["two"] else 1))
    bare = ~np.array(away)
    out = {}
    left = set(spec["clips"])
    for name, clips in list(POSTURES.items()) + [("carries", [c for c in spec["clips"] if c.endswith("_c") or c in HIS_PLACE])]:
        rings = {}
        for clip in clips:
            if clip not in spec["clips"]:
                continue
            left.discard(clip)
            for i in range(STEPS):
                m = g.pose(clip, i / (STEPS - 1))[g.b]
                p = np.einsum("nij,nj->ni", m[:, :, :3], g.v) + m[:, :, 3]
                if not (clip.endswith("_c") or clip in ("tear", "pillar")):
                    p = p[bare]
                ring = np.floor(np.hypot(p[:, 0], p[:, 2])).astype(int)
                way = np.round(np.arctan2(p[:, 0], p[:, 2]) / (2.0 * np.pi) * WAYS).astype(int) % WAYS
                key = way * 1000 + ring
                for k in np.unique(key):
                    rings[int(k)] = max(rings.get(int(k), 0.0), float(p[key == k, 1].max()))
        if rings:
            out[name] = []
            for w in range(WAYS):
                far = max([k % 1000 for k in rings if k // 1000 == w], default=-1)
                out[name].append([round(max(0.0, rings.get(w * 1000 + r, 0.0)), 2) for r in range(far + 1)])
    if "leap" in spec["clips"]:
        out["leaps"] = [[] for _ in range(MOMENTS)]
        for i in range(MOMENTS):
            m = g.pose("leap", i / (MOMENTS - 1))[g.b]
            p = (np.einsum("nij,nj->ni", m[:, :, :3], g.v) + m[:, :, 3])[bare]
            ring = np.floor(np.hypot(p[:, 0], p[:, 2])).astype(int)
            way = np.round(np.arctan2(p[:, 0], p[:, 2]) / (2.0 * np.pi) * WAYS).astype(int) % WAYS
            for w in range(WAYS):
                on = way == w
                out["leaps"][i].append([[round(float(p[on & (ring == r), 1].min()), 2), round(float(p[on & (ring == r), 1].max()), 2)] if (on & (ring == r)).any() else [] for r in range(int(ring[on].max()) + 1 if on.any() else 0)])
    if left:
        out["other"] = sorted(left)
    wide = 0.0
    for clip in ("walk", "run"):
        if clip in spec["clips"]:
            for i in range(STEPS):
                m = g.pose(clip, i / (STEPS - 1))[g.b]
                p = np.einsum("nij,nj->ni", m[:, :, :3], g.v) + m[:, :, 3]
                wide = max(wide, float(np.abs(p[bare][:, 0]).max()) * 2.0)
    out["way_m"] = round(wide, 2)
    return out


def text():
    lords = {}
    for f in sorted(glob.glob(os.path.join(ROOT, "data", "creatures", "boss_*.json"))):
        with open(f, encoding="utf8") as h:
            spec = json.load(h)
        lords[spec["id"]] = tops(spec)
        print(spec["id"], {k: (max(max(w, default=0.0) for w in v) if k not in ("way_m", "other", "leaps") else v) for k, v in lords[spec["id"]].items() if k != "leaps"})
    doc = ("What air each lord needs: by posture, the height of his body (metres over his floor) in 16 directions (the first ahead of him), metre by metre from his middle outward; "
           "`carries`: with a pillar of his own place in his hands, and what he does with one; `leaps`: for each of 21 moments of the leap off the ledge the lowest and the highest of him there; `way_m`: how wide he goes. tools/creatures/lord_tops.py writes it.")
    body = ",\n".join('  %s: {\n%s\n  }' % (json.dumps(k), ",\n".join("   %s: %s" % (json.dumps(c), json.dumps(v[c])) for c in v)) for k, v in lords.items())
    return '{\n "doc": %s,\n "lords": {\n%s\n }\n}\n' % (json.dumps(doc), body)


if __name__ == "__main__":
    new = text()
    if sys.argv[1:] == ["check"]:
        with open(OUT, encoding="utf8") as h:
            same = h.read() == new
        print("lord_tops: %s" % ("as the bodies say" if same else "STALE: run it"))
        sys.exit(0 if same else 1)
    with open(OUT, "w", encoding="utf8", newline="\n") as h:
        h.write(new)
