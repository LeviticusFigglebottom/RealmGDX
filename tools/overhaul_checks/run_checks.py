#!/usr/bin/env python3
"""Runs every overhaul quality check and writes one summary (summary.md + summary.json).

  python3 tools/overhaul_checks/run_checks.py --out /tmp/overhaul_checks            # report only (CI default)
  python3 tools/overhaul_checks/run_checks.py --probe-dir <dir> --strict --require-probes   # hard gate on the PC

Probe files looked for in --probe-dir (written by tools/overhaul_checks/run_probes.sh on the PC):
  gear_clearance.json, terrain/*.rvxd, world_layout.json, perf_*.json, ui_layout.json

Exit code: 0 in report-only mode, whatever the results. With --strict (or OVERHAUL_CHECKS_STRICT=1) any FAIL
exits 1; with --require-probes (or OVERHAUL_CHECKS_REQUIRE_PROBES=1) any NEEDS_PC also exits 1, so the gate
can't pass on the PC just because a probe wasn't run. Errors inside a check exit 2 in every mode.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import sys
import traceback

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402
import gear_clearance  # noqa: E402
import ground_confetti  # noqa: E402
import perf_budget  # noqa: E402
import rig_scale  # noqa: E402
import road_vignettes  # noqa: E402
import ui_layout  # noqa: E402

ORDER = ["rig_scale", "gear_clearance", "ground_confetti", "road_vignettes", "perf_budget", "ui_layout"]


def _env(name: str) -> bool:
    return os.environ.get(name, "").strip().lower() in ("1", "true", "yes", "on")


def _pf(probe_dir: str | None, name: str) -> str | None:
    if not probe_dir:
        return None
    p = os.path.join(probe_dir, name)
    return p if os.path.exists(p) else None


def run_all(root: str, cfg: dict, probe_dir: str | None) -> tuple[list[oc.CheckResult], list[str]]:
    jobs = {
        "rig_scale": lambda: rig_scale.run(root, cfg),
        "gear_clearance": lambda: gear_clearance.run(_pf(probe_dir, "gear_clearance.json"), cfg),
        "ground_confetti": lambda: ground_confetti.evaluate(
            sorted(glob.glob(os.path.join(probe_dir, "terrain", "*.rvxd"))) if probe_dir else [], cfg),
        "road_vignettes": lambda: road_vignettes.run(root, cfg, _pf(probe_dir, "world_layout.json")),
        "perf_budget": lambda: perf_budget.run(
            sorted(glob.glob(os.path.join(probe_dir, "perf_*.json"))) if probe_dir else [], cfg),
        "ui_layout": lambda: ui_layout.run(root, cfg, _pf(probe_dir, "ui_layout.json")),
    }
    results, errors = [], []
    for name in ORDER:
        try:
            results.append(jobs[name]())
        except Exception as e:  # a broken check must never look like a pass
            errors.append(f"{name}: {type(e).__name__}: {e}")
            traceback.print_exc()
            results.append(oc.CheckResult(check=name, status="ERROR", summary=f"check crashed: {e}"))
    return results, errors


def write_summary(results: list[oc.CheckResult], out: str, strict: bool, require: bool) -> str:
    os.makedirs(out, exist_ok=True)
    mode = "hard gate" if strict else "report only"
    lines = [f"# Overhaul quality checks ({mode}{', probes required' if require else ''})", "",
             "| Check | Status | Result |", "|---|---|---|"]
    for r in results:
        lines.append(f"| {r.check} | {r.status} | {r.summary.replace('|', '/')} |")
    for r in results:
        if r.findings or r.notes:
            lines += ["", f"## {r.check}", ""]
            lines += [f"- {f}" for f in r.findings[:50]]
            if len(r.findings) > 50:
                lines.append(f"- ... and {len(r.findings) - 50} more (see summary.json)")
            lines += [f"- note: {n}" for n in r.notes]
    md = "\n".join(lines) + "\n"
    with open(os.path.join(out, "summary.md"), "w", encoding="utf-8") as f:
        f.write(md)
    with open(os.path.join(out, "summary.json"), "w", encoding="utf-8") as f:
        json.dump({"mode": mode, "require_probes": require, "results": [r.to_dict() for r in results]}, f, indent=2)
    return md


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=os.path.abspath(os.path.join(oc.HERE, "..", "..")))
    ap.add_argument("--config", default=None)
    ap.add_argument("--probe-dir", default=os.environ.get("OVERHAUL_PROBE_DIR") or None)
    ap.add_argument("--out", default=os.path.join(os.environ.get("TMPDIR", "/tmp"), "overhaul_checks"))
    ap.add_argument("--strict", action="store_true", default=_env("OVERHAUL_CHECKS_STRICT"))
    ap.add_argument("--require-probes", action="store_true", default=_env("OVERHAUL_CHECKS_REQUIRE_PROBES"))
    a = ap.parse_args(argv)
    results, errors = run_all(a.root, oc.load_config(a.config), a.probe_dir)
    print(write_summary(results, a.out, a.strict, a.require_probes))
    print(f"(written to {a.out}/summary.md and summary.json)")
    if errors:
        return 2
    failed = [r.check for r in results if r.status == oc.FAIL]
    missing = [r.check for r in results if r.status == oc.NEEDS_PC]
    if a.strict and failed:
        print("FAIL: " + ", ".join(failed))
        return 1
    if a.require_probes and missing:
        print("NEEDS_PC (probes required): " + ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
