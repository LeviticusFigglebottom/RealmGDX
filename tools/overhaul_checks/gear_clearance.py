#!/usr/bin/env python3
"""Gear clipping and gear style check (overhaul gates: weapon/shield never inside the body, voxel gear only).

Evaluates the JSON written on the PC by game/tests/overhaul_checks/gear_clearance_probe.gd. The probe
spawns the default player body exactly as the game does (RigWorld.spawn_actor, so RigActor.setup's
Craft_* overlays are included), holds every weapon archetype in weapon_r and every shield in weapon_l,
drives RigAnimator through the scenarios in config gear_clearance.required_scenarios (10 frames each) and,
per frame, measures the signed distance from every item vertex to every body part's box (the part mesh's
local AABB in its bone frame). Negative clearance = the item is inside that part.

Gates (config gear_clearance):
  - deepest penetration of any item into a gated bone (arms, torso, head) <= max_penetration_vox (1 voxel),
    with per-pair overrides (shield into torso: 0) and exemptions (the gripping hand, the strapped forearm)
  - every required scenario was sampled for at least one item
  - crisp gear only: no held item has a soft triangle (a vertex normal more than 15 degrees off its face) and none
    costs more than MAX_TRIANGLES; the default body carries 0 Craft_* overlay meshes. Until 2026-12-17 this gate
    asked for axis-aligned faces only; the owner's art direction allows facets on gear (docs/STYLE_RULES.md 1), so
    smooth_share is now reported, not judged. A probe without soft_share is judged by the old rule.

Probe JSON: {"rows": [{"item", "item_kind", "socket", "scenario", "bone", "min_clearance_vox", "worst_frame"}],
             "items": [{"item", "item_kind", "triangles", "smooth_share", "soft_share"}], "craft_meshes": n,
             "scenarios": [...], "rig_scale": [x, y, z], "voxel_m": 0.0625}

Usage:  python3 tools/overhaul_checks/gear_clearance.py PROBE.json [--json out.json]
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "gear_clearance"
MAX_SOFT_SHARE = 0.0
MAX_TRIANGLES = 3000


def _matches(rule: dict, row: dict) -> bool:
    return all(row.get(k) == v for k, v in rule.items() if k not in ("why", "max_penetration_vox"))


def evaluate(probe: dict | None, cfg: dict, probe_name: str = "probe") -> oc.CheckResult:
    gc = cfg["gear_clearance"]
    if probe is None:
        return oc.needs_pc(CHECK, "no gear clearance probe output",
                           "on the PC: godot --headless --path game --script "
                           "res://tests/overhaul_checks/gear_clearance_probe.gd -- out=<dir>/gear_clearance.json")
    gated = set(gc["gated_bones"])
    default_limit = float(gc["max_penetration_vox"])
    findings: list[str] = []
    worst: dict[tuple, dict] = {}
    for row in probe.get("rows", []):
        if row.get("bone") not in gated or any(_matches(e, row) for e in gc["exempt"]):
            continue
        limit = default_limit
        for pl in gc["pair_limits"]:
            if _matches(pl, row):
                limit = float(pl["max_penetration_vox"])
        pen = -float(row["min_clearance_vox"])
        if pen > limit:
            key = (row["item"], row["bone"])
            if key not in worst or pen > worst[key]["pen"]:
                worst[key] = {"pen": pen, "limit": limit, **row}
    for (item, bone), w in sorted(worst.items(), key=lambda kv: -kv[1]["pen"]):
        findings.append(f"{item} into {bone}: {w['pen']:.1f} voxels deep in {w['scenario']} frame {w.get('worst_frame', '?')} "
                        f"(limit {w['limit']:.0f})")
    sampled = {r.get("scenario") for r in probe.get("rows", [])}
    missing = [s for s in gc["required_scenarios"] if s not in sampled]
    for s in missing:
        findings.append(f"scenario not sampled: {s}")
    def soft_share(i: dict) -> float:
        return float(i.get("soft_share", i.get("smooth_share", 0.0)))
    smooth = [i for i in probe.get("items", []) if soft_share(i) > MAX_SOFT_SHARE]
    for i in smooth:
        findings.append(f"soft-shaded mesh on the default path: {i['item']} ({i.get('item_kind')}), "
                        f"{100 * soft_share(i):.1f}% of {i.get('triangles', '?')} triangles")
    heavy = [i for i in probe.get("items", []) if int(i.get("triangles", 0)) > MAX_TRIANGLES]
    for i in heavy:
        findings.append(f"too many triangles: {i['item']} has {i['triangles']} (limit {MAX_TRIANGLES})")
    craft = int(probe.get("craft_meshes", 0))
    if craft:
        findings.append(f"{craft} Craft_* overlay meshes on the default player body")
    deepest = max((-float(r["min_clearance_vox"]) for r in probe.get("rows", [])
                   if r.get("bone") in gated and not any(_matches(e, r) for e in gc["exempt"])), default=0.0)
    items = {r["item"] for r in probe.get("rows", [])}
    status = oc.FAIL if (worst or missing or smooth or heavy or craft) else oc.PASS
    return oc.CheckResult(
        check=CHECK,
        status=status,
        summary=(f"{len(worst)} item/bone pairs clip past the limit (deepest {max(deepest, 0.0):.1f} voxels); "
                 f"{len(smooth)} soft-shaded and {len(heavy)} too heavy meshes; {craft} Craft_* overlays; {len(missing)} scenarios missing"),
        metrics={"items_tested": len(items), "rows": len(probe.get("rows", [])), "clipping_pairs": len(worst),
                 "deepest_penetration_vox": round(max(deepest, 0.0), 2), "smooth_items": len(smooth), "heavy_items": len(heavy),
                 "craft_meshes": craft, "missing_scenarios": missing, "rig_scale": probe.get("rig_scale")},
        limits={"max_penetration_vox": default_limit, "pair_limits": gc["pair_limits"],
                "max_soft_triangle_share": MAX_SOFT_SHARE, "max_triangles": MAX_TRIANGLES, "craft_meshes": 0},
        findings=findings,
        source="probe:" + probe_name,
    )


def run(probe_path: str | None, cfg: dict) -> oc.CheckResult:
    if not probe_path or not os.path.exists(probe_path):
        return evaluate(None, cfg)
    with open(probe_path, encoding="utf-8") as f:
        return evaluate(json.load(f), cfg, os.path.basename(probe_path))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("probe", nargs="?")
    ap.add_argument("--config", default=None)
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    r = run(a.probe, oc.load_config(a.config))
    print(f"{r.check}: {r.status}: {r.summary}")
    for f in r.findings[:40]:
        print("  " + f)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
