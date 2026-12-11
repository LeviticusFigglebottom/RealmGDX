"""Print the key numbers of a stream spike walk JSON: python -I tools/summary.py results/walk.json"""
import json
import sys

r = json.load(open(sys.argv[1]))
m = r["metrics"]
for k in ["update_ms", "world_update_ms", "upload_ms", "upload_item_ms", "schedule_ms", "visibility_ms", "collision_shape_ms",
          "rs_flush_ms", "drain_ms", "collision_frame_ms", "collision_tris", "apply_ms", "evict_ms", "upload_vertices_frame",
          "upload_vertex_budget", "section_upload_job_ms", "lod_column_job_ms", "lod_chunk_job_ms", "far_job_ms", "mesh_job_ms",
          "section_gen_ms"]:
    if k not in m:
        continue
    print(f"{k:24s}", {a: round(b, 2) if isinstance(b, float) else b for a, b in m.get(k, {}).items()})
for w in m.get("section_gen_per_worker", []):
    print(f"  gen worker {w['thread']:2d}: n {w['n']} p50 {w['p50']:.2f} p95 {w['p95']:.2f} max {w['max']:.2f}")
print({k: m[k] for k in ["uploads", "backlog_max", "hole_frames", "max_holes", "overlap_column_frames", "frames", "section_upload_inflight_max",
                         "collision_us_per_tri", "collision_over_budget", "collision_deferred_frames", "upload_queue_max"] if k in m})
print("frame", r["frame_ms"], "over33", r["frames_over_33ms"], "secs", round(r["seconds"], 1), "walked", round(r["walked_m"]), "flown", round(r["flown_m"]))
print("walker", r["walker"], "unstuck", r["unstuck_hops"])
print("biomes", r["biomes_crossed"])
for s in r["seam_audits"]:
    print("seam", s)
