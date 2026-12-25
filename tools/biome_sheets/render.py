#!/usr/bin/env python3
"""Render biome contact sheets and the distinctness report.

    python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/biome_sheets

Writes <out>/<biome>.png, overview.png, similarity.png, report.md and report.json, and prints the
flagged pairs and contradicted distinct_from claims. See docs/BIOME_SHEETS.md.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bsheets import metrics  # noqa: E402
from bsheets.claims import check_all  # noqa: E402
from bsheets.housekeeping import RAMP_DUP_DE, ramp_duplicates, unused_local  # noqa: E402
from bsheets.draw import draw_biome_sheet, draw_matrix, draw_overview  # noqa: E402
from bsheets.metrics import all_pairs, look_stats  # noqa: E402
from bsheets.model import load_biomes  # noqa: E402


def neighbours(pairs, bid, k=3):
    mine = [p for p in pairs if bid in (p.a, p.b)]
    return mine[:k]  # pairs are already sorted by similarity, high first


def build(data_dir, ref=None):
    biomes, res = load_biomes(data_dir, ref)
    pairs = all_pairs(biomes)
    claims = check_all(biomes)
    return biomes, pairs, claims


def report(biomes, pairs, claims) -> tuple[str, dict]:
    flagged = [p for p in pairs if p.flags]
    failed = [r for rs in claims.values() for r in rs if r.status == "fail"]
    checks = [r for rs in claims.values() for r in rs if r.status == "check"]
    missing = {b.id: b.missing for b in biomes if b.missing}
    pressure = []
    for p in flagged:
        if "look-alike" in p.flags or "palette-twin" in p.flags:
            pressure.append(p)
    md = [f"# Biome distinctness report ({len(biomes)} biomes, {len(pairs)} pairs)", "",
          "Thresholds: look-alike = palette ΔE < "
          f"{metrics.LOOKALIKE_DE:g} and feature Jaccard ≥ {metrics.LOOKALIKE_J:g}; palette-twin = ΔE < "
          f"{metrics.PALETTE_TWIN_DE:g}; feature-twin = Jaccard ≥ {metrics.FEATURE_TWIN_J:g}.", "",
          "## Flagged pairs (most similar first)", "", "| pair | palette ΔE | Jaccard | flags | shared features |",
          "|---|---|---|---|---|"]
    for p in flagged:
        md.append(f"| {p.a} / {p.b} | {p.palette_de:.1f} | {p.jaccard:.2f} | {', '.join(p.flags)} | "
                  f"{', '.join(p.shared_features) or '-'} |")
    md += ["", "## distinct_from claims the numbers contradict", ""]
    for r in failed:
        md.append(f"- **{r.biome}**, \"{r.phrase}\": {r.detail}")
    if not failed:
        md.append("- none")
    md += ["", "## distinct_from wording to check", ""]
    for r in checks:
        md.append(f"- **{r.biome}**, \"{r.phrase}\": {r.detail}")
    if not checks:
        md.append("- none")
    md += ["", "## Claims under pressure from a look-alike neighbour", "",
           "Each biome in a look-alike or palette-twin pair, with its claim. The claim names what should set it "
           "apart; the reviewer checks that on both sheets.", ""]
    seen = set()
    for p in pressure:
        for bid, other in ((p.a, p.b), (p.b, p.a)):
            if (bid, other) in seen:
                continue
            seen.add((bid, other))
            b = next(x for x in biomes if x.id == bid)
            md.append(f"- **{bid}** vs {other} (ΔE {p.palette_de:.1f}, J {p.jaccard:.2f}): "
                      f"\"{b.raw.get('distinct_from', '')}\"")
    unused = unused_local(biomes)
    dups = ramp_duplicates(biomes)
    md += ["", "## Palette housekeeping", "",
           "Biome-local groups that no role, strata, ground cover, flora palette or settlement field uses:", ""]
    for k, v in unused.items():
        md.append(f"- {k}: {', '.join(v)}")
    if not unused:
        md.append("- none")
    md += ["", f"Local ramps in two biomes that are identical or closer than dE {RAMP_DUP_DE:g} (art rule 7: "
           "promote to _shared_palette.json):", ""]
    for d in dups:
        md.append(f"- {d['a']} / {d['b']}: " + ("identical hex" if d["identical"] else f"dE {d['de']:.2f}"))
    if not dups:
        md.append("- none")
    if missing:
        md += ["", "## Unresolved palette groups", ""]
        for k, v in missing.items():
            md.append(f"- {k}: {', '.join(v)}")
    md += ["", "## Look statistics (non-glow visible shades)", "", "| biome | mean L* | mean C* | nearest | ΔE | J |",
           "|---|---|---|---|---|---|"]
    for b in biomes:
        s = look_stats(b)
        n = metrics.nearest(pairs, b.id)
        other = (n.b if n.a == b.id else n.a) if n else "-"
        md.append(f"| {b.id} | {s['L']:.1f} | {s['C']:.1f} | {other} | {n.palette_de:.1f} | {n.jaccard:.2f} |")
    js = {
        "biomes": [b.id for b in biomes],
        "thresholds": {"lookalike_de": metrics.LOOKALIKE_DE, "lookalike_j": metrics.LOOKALIKE_J,
                       "palette_twin_de": metrics.PALETTE_TWIN_DE, "feature_twin_j": metrics.FEATURE_TWIN_J,
                       "absence_de": metrics.ABSENCE_DE},
        "pairs": [{"a": p.a, "b": p.b, "palette_de": p.palette_de, "channel_de": p.channel_de,
                   "jaccard": p.jaccard, "score": p.score, "flags": p.flags, "shared_features": p.shared_features}
                  for p in pairs],
        "claims": {k: [{"phrase": r.phrase, "status": r.status, "detail": r.detail} for r in v]
                   for k, v in claims.items()},
        "look": {b.id: look_stats(b) for b in biomes},
        "missing_groups": missing,
        "unused_local_groups": unused,
        "ramp_duplicates": dups,
    }
    return "\n".join(md) + "\n", js


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", required=True, help="biome folder (data/biomes)")
    ap.add_argument("--out", required=True, help="output folder; keep it outside the repo")
    ap.add_argument("--ref", help="reference voxel_palette.gd (default: <repo>/reference/game/world/voxel_palette.gd)")
    ap.add_argument("--only", nargs="*", help="draw sheets for these biome ids only (metrics still use all)")
    ap.add_argument("--no-sheets", action="store_true", help="write the report only")
    a = ap.parse_args(argv)

    biomes, pairs, claims = build(a.data, a.ref)
    os.makedirs(a.out, exist_ok=True)
    md, js = report(biomes, pairs, claims)
    with open(os.path.join(a.out, "report.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(md)
    with open(os.path.join(a.out, "report.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(js, f, indent=1)

    if not a.no_sheets:
        poi_dark = {}
        pp = os.path.join(a.data, "_pois.json")
        if os.path.exists(pp):
            with open(pp, encoding="utf-8") as f:
                poi_dark = {p["id"]: bool(p.get("dark")) for p in json.load(f)["pois"]}
        flagged = {x for p in pairs if p.flags for x in (p.a, p.b)}
        for b in biomes:
            if a.only and b.id not in a.only:
                continue
            draw_biome_sheet(b, claims[b.id], neighbours(pairs, b.id), poi_dark).save(
                os.path.join(a.out, f"{b.id}.png"), optimize=True)
        draw_overview(biomes, flagged).save(os.path.join(a.out, "overview.png"), optimize=True)
        draw_matrix(biomes, pairs).save(os.path.join(a.out, "similarity.png"), optimize=True)

    flagged = [p for p in pairs if p.flags]
    failed = [r for rs in claims.values() for r in rs if r.status == "fail"]
    print(f"{len(biomes)} biomes, {len(pairs)} pairs -> {a.out}")
    print(f"flagged pairs: {len(flagged)}")
    for p in flagged:
        print(f"  {p.a:18s} {p.b:18s} dE {p.palette_de:5.1f}  J {p.jaccard:.2f}  {','.join(p.flags)}")
    print(f"contradicted distinct_from claims: {len(failed)}")
    for r in failed:
        print(f"  {r.biome}: \"{r.phrase}\": {r.detail}")
    print(f"unused biome-local groups: {sum(len(v) for v in js['unused_local_groups'].values())} "
          f"in {len(js['unused_local_groups'])} biomes")
    print(f"cross-biome ramp duplicates (dE < {RAMP_DUP_DE:g}): {len(js['ramp_duplicates'])}")
    for d in js["ramp_duplicates"]:
        print(f"  {d['a']} / {d['b']}: " + ("identical" if d["identical"] else f"dE {d['de']:.2f}"))
    for b in biomes:
        if b.missing:
            print(f"  WARNING {b.id}: unresolved groups {', '.join(b.missing)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
