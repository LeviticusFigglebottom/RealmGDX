"""Summarise a run_perf_fire.ps1 directory: per variant, the median across reps of each component's p50/p95."""
import glob
import json
import os
import re
import statistics
import sys

d = sys.argv[1]
runs = {}
for f in sorted(glob.glob(os.path.join(d, "v*_r*.json"))):
    m = re.match(r"v(\d+)_r(\d+)\.json", os.path.basename(f))
    runs.setdefault(int(m.group(1)), []).append(json.load(open(f)))
keys = ["tick_total", "sim_step", "remesh_voxel", "remesh_fluid", "actors_move", "actors_sample"]
rows = []
summary = {}
for v in sorted(runs):
    rs = runs[v]
    o = rs[0]["options"]
    label = " ".join(f"{k}={o[k]}" for k in ("mode", "mover", "budget", "fbudget", "collision"))
    ent = {"options": o, "reps": len(rs), "state_md5": sorted({r["state_md5"] for r in rs}),
           "voxels_md5": sorted({r["voxels_md5"] for r in rs})}
    for k in keys:
        p50 = [r["scenario_ticks"][k]["median_ms"] for r in rs]
        p95 = [r["scenario_ticks"][k]["p95_ms"] for r in rs]
        ent[k] = {"p50": round(statistics.median(p50), 2), "p95": round(statistics.median(p95), 2),
                  "p95_range": [min(p95), max(p95)]}
    for k in ("dirty_per_tick", "fluid_per_tick", "voxel_backlog", "fluid_backlog", "batch_worker_sum", "batch_commit", "verify"):
        if k in rs[0]:
            ent[k] = rs[0][k]
    summary[v] = ent
    print(f"v{v} [{label}] reps={len(rs)} state={','.join(s[:8] for s in ent['state_md5'])}")
    print("   " + "  ".join(f"{k} {ent[k]['p50']}/{ent[k]['p95']}" for k in keys))
    extra = {k: ent[k] for k in ("voxel_backlog", "fluid_backlog", "batch_worker_sum", "batch_commit") if k in ent}
    if extra:
        print("   " + json.dumps({k: (v.get("max"), v.get("mean")) if "max" in v else (v.get("median_ms"), v.get("p95_ms")) for k, v in extra.items()}))
json.dump(summary, open(os.path.join(d, "summary.json"), "w"), indent=1)
