#!/usr/bin/env python3
"""Roadside storytelling spacing check (overhaul gate: "a vignette every 45-75 m along roads outside towns").

Input is a world layout: road centre lines plus vignette sites (anything a traveller would stop and look
at: shrine, milestone, ruin, camp, bridge, mill ...), each with a type.
  - Static (default, runs anywhere): read from the road_defs, landmarks and combat_anchors literals in
    game/scenes/valley/valley_landscape_builder.gd, with the same Catmull-Rom sampling the game uses, plus the
    world grammar's seeded plan (config static_plan, docs/world-grammar/valley_plan_seed1.json: the placed
    roadside vignettes the game builds at those exact positions). Other runtime props (waystones, activity
    stations, road encounters) are not counted; use the probe layout for the full picture.
  - Probe (`--layout file.json`): written on the PC by game/tests/overhaul_checks/world_layout_probe.gd
    from the built world. Schema: {"roads": [{"id", "points": [[x, z], ...]}],
                                   "vignettes": [{"id", "type", "x", "z"}], "exclude_circles": [...]}.
    The overhaul's new world grammar should put each roadside vignette's root node in the Godot group
    "roadside_vignette" with metadata "vignette_type", and the probe picks them up.

Per road, only the stretches outside settlement circles count. Vignettes within corridor_m of the centre
line are projected onto it (sites closer than merge_m are merged). Gaps are measured along the road,
including from where the road leaves a settlement to the first vignette and from the last one to the road's
end. A road fails when any gap is over max_gap_m, any gap between two vignettes is under min_gap_m
(min_gap_near_m where the gap's midpoint is within near_settlement_m of a settlement edge, per
VOXEL_WORLD_OVERHAUL_SPEC 5.2 rule 1), or the same type appears twice within repeat_m.

Usage:  python3 tools/overhaul_checks/road_vignettes.py [--root .] [--layout probe.json] [--json out.json]
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "road_vignettes"


# ------------------------------------------------------------------------------------------- static extraction
def catmull_rom(ctrl: list[tuple[float, float]], segs: int) -> list[tuple[float, float]]:
    """Mirror of ValleyLandscapeBuilder._sample_catmull_rom()."""
    out: list[tuple[float, float]] = []
    n = len(ctrl)
    if n < 2:
        return out
    for i in range(n - 1):
        p0, p1, p2, p3 = ctrl[max(0, i - 1)], ctrl[i], ctrl[i + 1], ctrl[min(n - 1, i + 2)]
        steps = segs if i < n - 2 else segs + 1
        for s in range(steps):
            t = s / segs
            t2, t3 = t * t, t * t * t
            pt = tuple(
                0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                       + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3)
                for k in (0, 1)
            )
            out.append(pt)  # type: ignore[arg-type]
    return out


def _consts(text: str) -> dict[str, tuple[float, float]]:
    out = {}
    for m in re.finditer(rf"^const\s+(\w+)\s*:?=\s*Vector2\(\s*({oc._NUM})\s*,\s*({oc._NUM})\s*\)", text, re.M):
        out[m.group(1)] = (float(m.group(2)), float(m.group(3)))
    return out


def _xz(expr: str, consts: dict[str, tuple[float, float]]) -> tuple[float, float] | None:
    m = re.search(rf"g\.call\(\s*({oc._NUM})\s*,\s*({oc._NUM})\s*\)", expr)
    if m:
        return float(m.group(1)), float(m.group(2))
    m = re.search(r"Vector3\(\s*(\w+)\.x\s*,[^,]+,\s*(\w+)\.y\s*\)", expr)
    if m and m.group(1) in consts and m.group(1) == m.group(2):
        return consts[m.group(1)]
    m = re.search(rf"Vector3\(\s*({oc._NUM})\s*,[^,]+,\s*({oc._NUM})\s*\)", expr)
    if m:
        return float(m.group(1)), float(m.group(2))
    return None


def extract_static(root: str, cfg: dict) -> dict:
    rc = cfg["road_vignettes"]
    path = os.path.join(root, rc["static_source"])
    text = open(path, encoding="utf-8").read()
    consts = _consts(text)
    roads = []
    blk = oc.find_block(text, r"var\s+road_defs\b[^=]*=", "[", "]")
    if blk is None:
        raise ValueError(f"{rc['static_source']}: road_defs block not found")
    body = blk[0]
    for m in re.finditer(r'"id"\s*:\s*"(\w+)"', body):
        pts_blk = oc.find_block(body[m.end():], r'"pts"\s*:', "[", "]")
        if pts_blk is None:
            continue
        ctrl = [(float(a), float(b)) for a, b in oc.VEC2_RE.findall(pts_blk[0])]
        roads.append({"id": m.group(1), "control": ctrl,
                      "points": [list(p) for p in catmull_rom(ctrl, int(rc["catmull_rom_segs"]))]})
    vignettes = []
    lm = oc.find_block(text, r"\blandmarks\s*=", "{", "}")
    if lm:
        for m in re.finditer(r'"(\w+)"\s*:\s*([^\n]+)', lm[0]):
            p = _xz(m.group(2), consts)
            if p:
                vignettes.append({"id": m.group(1), "type": m.group(1), "x": p[0], "z": p[1], "from": "landmarks"})
    ca = oc.find_block(text, r"\bcombat_anchors\s*=", "{", "}")
    if ca:
        inner = ca[0][1:-1]
        for m in re.finditer(r'"(\w+)"\s*:\s*\{', inner):
            sub = oc.find_block(inner[m.start():], r'"\w+"\s*:', "{", "}")
            if not sub:
                continue
            cm = re.search(r'"center"\s*:\s*([^\n]+)', sub[0])
            p = _xz(cm.group(1), consts) if cm else None
            if p:
                vignettes.append({"id": m.group(1), "type": m.group(1), "x": p[0], "z": p[1], "from": "combat_anchors"})
    # The world grammar's seeded plan: the game reproduces it exactly (test_world_grammar WG-13/WG-14 compare the
    # live planner with this file) and the site plan builds every placement at the planner's position, so its
    # placed list is the roadside vignettes the static tables alone miss.
    plan_rel = rc.get("static_plan", "")
    plan_path = os.path.join(root, plan_rel) if plan_rel else ""
    sources = [rc["static_source"]]
    if plan_path and os.path.isfile(plan_path):
        with open(plan_path, encoding="utf-8") as f:
            plan = json.load(f)
        for pl in plan.get("placed", []):
            vignettes.append({"id": str(pl["id"]), "type": str(pl["type"]), "x": float(pl["x"]), "z": float(pl["z"]),
                              "from": "plan"})
        sources.append(plan_rel)
    return {"source": "static:" + "+".join(sources), "roads": roads, "vignettes": vignettes,
            "exclude_circles": rc["exclude_circles"]}


# ------------------------------------------------------------------------------------------- geometry
def _project(pts: list[list[float]], cum: list[float], x: float, z: float) -> tuple[float, float]:
    """(distance along the polyline, distance from it) of the nearest point."""
    best = (math.inf, 0.0)
    for i in range(len(pts) - 1):
        ax, az = pts[i]
        bx, bz = pts[i + 1]
        dx, dz = bx - ax, bz - az
        l2 = dx * dx + dz * dz
        t = 0.0 if l2 < 1e-9 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / l2))
        px, pz = ax + dx * t, az + dz * t
        d = math.hypot(x - px, z - pz)
        if d < best[0]:
            best = (d, cum[i] + t * math.sqrt(l2))
    return best[1], best[0]


def _outside_spans(pts: list[list[float]], cum: list[float], circles: list[dict], step: float = 1.0) -> list[tuple[float, float]]:
    """Arc-length intervals of the road that lie outside every exclusion circle (sampled every `step` m)."""
    total = cum[-1] if cum else 0.0
    spans: list[tuple[float, float]] = []
    start = None
    s = 0.0
    seg = 0
    while s <= total + 1e-9:
        while seg < len(cum) - 2 and cum[seg + 1] < s:
            seg += 1
        a, b = pts[seg], pts[seg + 1]
        L = cum[seg + 1] - cum[seg]
        t = 0.0 if L < 1e-9 else (s - cum[seg]) / L
        x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        inside = any(math.hypot(x - c["x"], z - c["z"]) < c["r"] for c in circles)
        if not inside and start is None:
            start = s
        if inside and start is not None:
            spans.append((start, s))
            start = None
        s += step
    if start is not None:
        spans.append((start, total))
    return [sp for sp in spans if sp[1] - sp[0] > step]


def _point_at(pts, cum, s: float) -> tuple[float, float]:
    for i in range(1, len(pts)):
        if cum[i] >= s or i == len(pts) - 1:
            seg = cum[i] - cum[i - 1]
            t = 0.0 if seg <= 0 else max(0.0, min(1.0, (s - cum[i - 1]) / seg))
            return (pts[i - 1][0] + (pts[i][0] - pts[i - 1][0]) * t, pts[i - 1][1] + (pts[i][1] - pts[i - 1][1]) * t)
    return (pts[0][0], pts[0][1])


def evaluate(layout: dict, cfg: dict) -> oc.CheckResult:
    rc = cfg["road_vignettes"]
    corridor, merge_m = float(rc["corridor_m"]), float(rc["merge_m"])
    lo, hi, rep = float(rc["min_gap_m"]), float(rc["max_gap_m"]), float(rc["repeat_m"])
    # World spec 5.2 rule 1: target spacing 45-75 m in open country, 25-45 m within near_m of a settlement.
    lo_near = float(rc.get("min_gap_near_m", lo))
    near_m = float(rc.get("near_settlement_m", 0.0))
    ignore = set(rc.get("ignore_vignette_types", []))
    circles = layout.get("exclude_circles", rc["exclude_circles"])
    vigs = [v for v in layout.get("vignettes", []) if v.get("type") not in ignore]
    per_road = []
    findings: list[str] = []
    worst_gap = 0.0
    smallest_gap = math.inf
    repeats = 0
    total_len = 0.0
    for road in layout.get("roads", []):
        pts = road["points"]
        if len(pts) < 2:
            continue
        cum = [0.0]
        for i in range(1, len(pts)):
            cum.append(cum[-1] + math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]))
        spans = _outside_spans(pts, cum, circles)
        proj = []
        for v in vigs:
            s, d = _project(pts, cum, float(v["x"]), float(v["z"]))
            if d <= corridor and any(a - 1e-6 <= s <= b + 1e-6 for a, b in spans):
                proj.append((s, v))
        proj.sort(key=lambda p: p[0])
        merged: list[tuple[float, list[dict]]] = []
        for s, v in proj:
            if merged and s - merged[-1][0] < merge_m:
                merged[-1][1].append(v)
            else:
                merged.append((s, [v]))
        road_len = sum(b - a for a, b in spans)
        total_len += road_len
        gaps = []  # (length, label, between_two_sites)
        for a, b in spans:
            sites = [m for m in merged if a - 1e-6 <= m[0] <= b + 1e-6]
            marks = [a] + [m[0] for m in sites] + [b]
            for i in range(len(marks) - 1):
                between = 0 < i < len(marks) - 2
                mid = _point_at(pts, cum, 0.5 * (marks[i] + marks[i + 1]))
                near = any(math.hypot(mid[0] - c["x"], mid[1] - c["z"]) - c["r"] <= near_m for c in circles)
                gaps.append((marks[i + 1] - marks[i], f"{marks[i]:.0f}-{marks[i + 1]:.0f} m", between,
                             lo_near if near else lo))
        last_seen: dict[str, float] = {}
        road_repeats = []
        for s, group in merged:
            for t in {v["type"] for v in group}:
                if t in last_seen and s - last_seen[t] < rep:
                    road_repeats.append(f"{t} at {last_seen[t]:.0f} m and {s:.0f} m")
                last_seen[t] = s
        long_gaps = [g for g in gaps if g[0] > hi]
        short_gaps = [g for g in gaps if g[2] and g[0] < g[3]]
        if gaps:
            worst_gap = max(worst_gap, max(g[0] for g in gaps))
        between = [g[0] for g in gaps if g[2]]
        if between:
            smallest_gap = min(smallest_gap, min(between))
        repeats += len(road_repeats)
        ok = not long_gaps and not short_gaps and not road_repeats
        per_road.append({
            "road": road["id"], "length_outside_m": round(road_len, 1), "vignettes": len(merged),
            "max_gap_m": round(max((g[0] for g in gaps), default=0.0), 1),
            "min_gap_between_m": round(min(between), 1) if between else None,
            "long_gaps": len(long_gaps), "short_gaps": len(short_gaps), "type_repeats": len(road_repeats), "pass": ok,
        })
        for g in long_gaps:
            findings.append(f"{road['id']}: {g[0]:.0f} m with no vignette ({g[1]} along the road), limit {hi:.0f} m")
        for g in short_gaps:
            findings.append(f"{road['id']}: vignettes only {g[0]:.0f} m apart ({g[1]}), minimum {g[3]:.0f} m"
                            + (" near a settlement" if g[3] != lo else ""))
        for r in road_repeats:
            findings.append(f"{road['id']}: same type within {rep:.0f} m: {r}")
    failing = [r for r in per_road if not r["pass"]]
    need = math.ceil(total_len / hi) if total_len else 0
    have = sum(r["vignettes"] for r in per_road)
    status = oc.FAIL if (failing or not per_road) else oc.PASS
    return oc.CheckResult(
        check=CHECK,
        status=status,
        summary=(f"{len(failing)}/{len(per_road)} roads fail; longest bare stretch {worst_gap:.0f} m (limit {hi:.0f}); "
                 f"{have} roadside vignettes over {total_len:.0f} m of road outside towns (at least {need} needed)"),
        metrics={"roads": len(per_road), "roads_failing": len(failing), "road_length_outside_m": round(total_len, 1),
                 "roadside_vignettes": have, "min_vignettes_needed": need, "max_gap_m": round(worst_gap, 1),
                 "min_gap_between_m": None if smallest_gap == math.inf else round(smallest_gap, 1),
                 "type_repeats": repeats, "per_road": per_road},
        limits={"min_gap_m": lo, "min_gap_near_m": lo_near, "near_settlement_m": near_m, "max_gap_m": hi, "repeat_m": rep, "corridor_m": corridor, "merge_m": merge_m},
        findings=findings,
        source=layout.get("source", "layout"),
        notes=(["static layout: literal tables plus the world grammar's seeded plan; other runtime props (waystones, "
                "stations, road encounters) are not counted; world_layout_probe.gd (headless) gives the full layout"]
               if str(layout.get("source", "")).startswith("static:") else []),
    )


def run(root: str, cfg: dict, layout_path: str | None = None) -> oc.CheckResult:
    if layout_path:
        with open(layout_path, encoding="utf-8") as f:
            layout = json.load(f)
        layout.setdefault("source", "probe:" + os.path.basename(layout_path))
    else:
        layout = extract_static(root, cfg)
    return evaluate(layout, cfg)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(oc.HERE)))
    ap.add_argument("--config", default=None)
    ap.add_argument("--layout", default=None, help="probe layout JSON (default: static extraction)")
    ap.add_argument("--dump-layout", default=None, help="write the layout used to this JSON file")
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    cfg = oc.load_config(a.config)
    if a.dump_layout and not a.layout:
        with open(a.dump_layout, "w", encoding="utf-8") as f:
            json.dump(extract_static(a.root, cfg), f, indent=1)
    r = run(a.root, cfg, a.layout)
    print(f"{r.check}: {r.status}: {r.summary}")
    for row in r.metrics.get("per_road", []):
        print(f"  {row['road']}: {row['length_outside_m']} m outside towns, {row['vignettes']} vignettes, "
              f"longest gap {row['max_gap_m']} m{'' if row['pass'] else '  FAIL'}")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
