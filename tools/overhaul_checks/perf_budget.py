#!/usr/bin/env python3
"""Draw-call and frame-time budget check (overhaul gates: <= 350 draw calls, 60 FPS 1% lows at 1080p High).

There is no honest static estimate: every mesh, chunk and prop in the game is built in GDScript at run time,
so the count only exists once the scene is running. This evaluates the JSON written on the PC by
game/tests/overhaul_checks/perf_probe.gd, which opens a scene windowed at 1920x1080, flies a fixed camera
path and records one sample per frame.

Probe JSON: {"scene", "resolution": [w, h], "gpu", "quality",
             "samples": [{"t", "draw_calls", "frame_ms", "pose"}]}   (several files may be passed, one per scene)

Per run: max and p95 draw calls, p50 frame time, 1% low FPS (1000 / the 99th percentile frame time).
A run with fewer than min_samples samples, or not at 1920x1080, fails as unusable.

Usage:  python3 tools/overhaul_checks/perf_budget.py PROBE.json [PROBE.json ...] [--json out.json]
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "perf_budget"


def analyse_run(run: dict, cfg: dict) -> dict:
    pc = cfg["perf_budget"]
    samples = run.get("samples", [])
    dc = [float(s["draw_calls"]) for s in samples if "draw_calls" in s]
    ft = [float(s["frame_ms"]) for s in samples if float(s.get("frame_ms", 0)) > 0]
    out = {"scene": run.get("scene", "?"), "gpu": run.get("gpu", "?"), "resolution": run.get("resolution"),
           "samples": len(samples), "problems": []}
    if dc:
        worst = max(samples, key=lambda s: float(s.get("draw_calls", 0)))
        out.update(max_draw_calls=int(max(dc)), p95_draw_calls=round(oc.percentile(dc, 95), 1),
                   worst_pose=worst.get("pose", worst.get("t")))
    if ft:
        p99 = oc.percentile(ft, 99)
        out.update(p50_frame_ms=round(oc.percentile(ft, 50), 2), one_pct_low_fps=round(1000.0 / p99, 1))
    if len(samples) < pc["min_samples"]:
        out["problems"].append(f"only {len(samples)} samples (need {pc['min_samples']})")
    if list(run.get("resolution") or []) != [1920, 1080]:
        out["problems"].append(f"resolution {run.get('resolution')} is not 1920x1080")
    if dc and max(dc) > pc["max_draw_calls"]:
        out["problems"].append(f"{int(max(dc))} draw calls at {out['worst_pose']} (limit {pc['max_draw_calls']})")
    if ft and out["one_pct_low_fps"] < pc["min_1pct_low_fps"]:
        out["problems"].append(f"1% low {out['one_pct_low_fps']} FPS (limit {pc['min_1pct_low_fps']:.0f})")
    if not dc or not ft:
        out["problems"].append("no draw-call or frame-time samples")
    return out


def evaluate(runs: list[tuple[str, dict]], cfg: dict) -> oc.CheckResult:
    pc = cfg["perf_budget"]
    if not runs:
        return oc.needs_pc(CHECK, "no performance probe output",
                           "on the PC, windowed (not headless): godot --path game --script "
                           "res://tests/overhaul_checks/perf_probe.gd -- scene=valley out=<dir>/perf_valley.json")
    per = [analyse_run(r, cfg) for _, r in runs]
    findings = [f"{p['scene']}: {msg}" for p in per for msg in p["problems"]]
    mdc = max((p.get("max_draw_calls", 0) for p in per), default=0)
    low = min((p.get("one_pct_low_fps", 0.0) for p in per), default=0.0)
    return oc.CheckResult(
        check=CHECK,
        status=oc.FAIL if findings else oc.PASS,
        summary=f"worst {mdc} draw calls, worst 1% low {low} FPS over {len(per)} scene runs",
        metrics={"runs": per, "max_draw_calls": mdc, "worst_1pct_low_fps": low},
        limits={k: pc[k] for k in ("max_draw_calls", "min_1pct_low_fps", "min_samples")},
        findings=findings,
        source="probe:" + ",".join(os.path.basename(n) for n, _ in runs),
    )


def run(paths: list[str], cfg: dict) -> oc.CheckResult:
    runs = []
    for p in paths:
        if os.path.exists(p):
            with open(p, encoding="utf-8") as f:
                runs.append((p, json.load(f)))
    return evaluate(runs, cfg)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("probes", nargs="*")
    ap.add_argument("--config", default=None)
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    r = run(a.probes, oc.load_config(a.config))
    print(f"{r.check}: {r.status}: {r.summary}")
    for f in r.findings[:40]:
        print("  " + f)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
