#!/usr/bin/env python3
"""Multi-seed Chronicle v2 worldgen, site-density & biome-coverage analyzer.

Two modes (combinable in one run):
  1. Static climate-envelope audit (`--data data`): inspects every `realm-biome/1`
     file in `data/biomes/`, scans the 2D (temperature_c, rainfall) climate space
     for uncovered climate bands (e.g., warm/dry Mediterranean holes), verifies
     overlay host validity, and summarizes family/rollout distributions. Runs
     anywhere with Python stdlib only (no native binary required).
  2. Live multi-seed Chronicle v2 sweep (`--cli PATH` or `--wsl-cli WSL_PATH` or
     `--samples FILE.json`): runs `chronicle_cli` across `--seeds` x `--presets`
     with `--set world.generator=v2`, parses `--json --sites all` and
     `--json --site all`, and reports biome representation, missing/rare biomes,
     POI/dungeon/lair density, wet-site invariant checks, and settlement spacing.

Exit code:
  0 on success; 1 if `--strict` fails hard invariants (malformed biome files,
  invalid overlay hosts, zero-dungeon worlds, or wet non-shipwreck sites).
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import math
import os
import shlex
import statistics
import subprocess
import sys
from collections import Counter, defaultdict
from typing import Any

DEFAULT_PRESETS = (
    "old_empire",
    "dark_age",
    "frontier_colonies",
    "free_cities",
    "shattered_provinces",
    "daggerfall_classic",
)

# Named climate bands checked explicitly over the static biome grid so climate holes
# (like the warm/dry Mediterranean band) are surfaced with concrete coordinates.
NAMED_CLIMATE_BANDS = (
    {"id": "polar_ice", "label": "Polar / Glacial", "temp": (-18.0, -4.0), "rain": (0.10, 0.70)},
    {"id": "boreal_taiga", "label": "Boreal / Subarctic", "temp": (-4.0, 5.0), "rain": (0.30, 0.80)},
    {"id": "temperate_wet", "label": "Temperate Oceanic", "temp": (6.0, 15.0), "rain": (0.50, 0.90)},
    {"id": "temperate_dry", "label": "Temperate Steppe", "temp": (5.0, 15.0), "rain": (0.15, 0.42)},
    {"id": "mediterranean", "label": "Warm-Dry / Mediterranean", "temp": (15.0, 24.0), "rain": (0.20, 0.45)},
    {"id": "subtropical_humid", "label": "Warm Humid / Subtropical", "temp": (16.0, 26.0), "rain": (0.55, 0.95)},
    {"id": "hot_arid", "label": "Hot Arid / Desert", "temp": (24.0, 38.0), "rain": (0.02, 0.22)},
    {"id": "tropical_wet", "label": "Tropical Rainforest", "temp": (24.0, 34.0), "rain": (0.70, 1.00)},
)

# Multi-climate & exotic biome sweep profiles proving full 32-biome reachability in Chronicle v2.
CLIMATE_MATRIX_PROFILES = (
    {
        "id": "frozen_alpine",
        "label": "Frozen / Alpine",
        "preset": "old_empire",
        "sets": ["world.climate=frozen", "world.rainfall=0.9", "world.mountainousness=1.8", "world.climate_spread=1.4"],
    },
    {
        "id": "cold_boreal",
        "label": "Cold / Boreal",
        "preset": "old_empire",
        "sets": ["world.climate=cold", "world.rainfall=1.1", "world.climate_spread=1.4"],
    },
    {
        "id": "temperate_default",
        "label": "Temperate Default",
        "preset": "old_empire",
        "sets": ["world.climate=temperate", "world.rainfall=1.0"],
    },
    {
        "id": "mediterranean_dry",
        "label": "Warm-Dry / Mediterranean",
        "preset": "old_empire",
        "sets": ["world.climate=warm", "world.rainfall=0.35", "world.climate_spread=1.4"],
    },
    {
        "id": "hot_arid_desert",
        "label": "Hot Arid / Desert",
        "preset": "old_empire",
        "sets": ["world.climate=hot", "world.rainfall=0.12", "world.climate_spread=1.4"],
    },
    {
        "id": "tropical_wet",
        "label": "Tropical Rainforest",
        "preset": "old_empire",
        "sets": ["world.climate=hot", "world.rainfall=2.2", "world.climate_spread=1.4"],
    },
    {
        "id": "exotic_volcanic_highlands",
        "label": "Volcanic / Arcane Highlands",
        "preset": "daggerfall_classic",
        "sets": [
            "world.climate=warm",
            "world.rainfall=0.45",
            "world.mountainousness=2.4",
            "world.climate_spread=2.2",
            "biomes.climate_fidelity=0.5",
            "biomes.target_count=24",
            'biomes.weights={"crystal_barrens":8,"obsidian_fields":8,"ashlands":3}',
        ],
    },
    {
        "id": "exotic_dark_arcane",
        "label": "Dark / Arcane Realms",
        "preset": "daggerfall_classic",
        "sets": [
            "world.climate=temperate",
            "world.rainfall=1.1",
            "world.mountainousness=1.8",
            "world.climate_spread=2.2",
            "biomes.climate_fidelity=0.5",
            "biomes.target_count=24",
            'biomes.weights={"necropolis_plain":8,"witchwood":8,"crystal_barrens":6}',
        ],
    },
)

VOXEL_TO_METERS = 1.0 / 16.0


def load_biomes(data_dir: str) -> tuple[list[dict[str, Any]], list[str]]:
    """Load all realm-biome/1 JSON files from `data_dir/biomes`."""
    bdir = os.path.join(data_dir, "biomes")
    biomes: list[dict[str, Any]] = []
    errors: list[str] = []
    if not os.path.isdir(bdir):
        return biomes, [f"biomes directory missing: {bdir}"]
    for fn in sorted(os.listdir(bdir)):
        if not fn.endswith(".json") or fn.startswith("_"):
            continue
        p = os.path.join(bdir, fn)
        try:
            doc = json.load(open(p, encoding="utf-8"))
        except Exception as exc:
            errors.append(f"{fn}: invalid JSON ({exc})")
            continue
        if doc.get("schema") != "realm-biome/1":
            continue
        bid = str(doc.get("id", "")).strip()
        if not bid:
            errors.append(f"{fn}: missing id")
            continue
        pl = doc.get("placement", {})
        if not isinstance(pl, dict):
            errors.append(f"{bid}: missing placement object")
            continue
        biomes.append(doc)
    return biomes, errors


def _env_covers(pl: dict[str, Any], temp: float, rain: float) -> bool:
    tr = pl.get("temperature_c")
    rr = pl.get("rainfall")
    if not (isinstance(tr, list) and len(tr) == 2 and isinstance(rr, list) and len(rr) == 2):
        return False
    return float(tr[0]) <= temp <= float(tr[1]) and float(rr[0]) <= rain <= float(rr[1])


def analyze_static_biomes(
    biomes: list[dict[str, Any]],
    temp_min: float = -18.0,
    temp_max: float = 36.0,
    temp_step: float = 2.0,
    rain_step: float = 0.05,
) -> dict[str, Any]:
    """Scan surface biome envelopes across (temperature_c, rainfall) space."""
    surface_base: list[dict[str, Any]] = []
    overlays: list[dict[str, Any]] = []
    underground: list[dict[str, Any]] = []
    family_counts: Counter[str] = Counter()
    rollout_counts: Counter[str] = Counter()
    errors: list[str] = []
    warnings: list[str] = []

    all_ids = {b["id"] for b in biomes}
    for b in biomes:
        family_counts[str(b.get("family", "unknown"))] += 1
        rollout_counts[str(b.get("rollout", "unknown"))] += 1
        pl = b.get("placement", {})
        layer = str(pl.get("layer", "surface"))
        ov_cfg = pl.get("overlay")
        is_overlay = (
            bool(b.get("overlay", False))
            or bool(ov_cfg)
            or layer == "overlay"
            or "overlay_on" in pl
            or "hosts" in pl
        )
        if layer == "underground" or b.get("family") == "underground":
            underground.append(b)
        elif is_overlay:
            overlays.append(b)
        else:
            surface_base.append(b)

    surface_ids = {b["id"] for b in surface_base}
    for ov in overlays:
        pl = ov.get("placement", {})
        ov_cfg = pl.get("overlay") if isinstance(pl.get("overlay"), dict) else {}
        hosts = ov_cfg.get("hosts") or pl.get("overlay_on") or pl.get("hosts") or ov.get("hosts") or []
        if isinstance(hosts, list):
            for h in hosts:
                if h != "*" and h not in all_ids:
                    errors.append(f"overlay {ov['id']} references unknown host '{h}'")

    temps: list[float] = []
    t = temp_min
    while t <= temp_max + 1e-6:
        temps.append(round(t, 3))
        t += temp_step
    rains: list[float] = []
    r = 0.0
    while r <= 1.0 + 1e-6:
        rains.append(round(r, 4))
        r += rain_step

    grid: list[list[int]] = []
    covered_cells = 0
    total_cells = len(temps) * len(rains)
    biome_cell_hits: Counter[str] = Counter()
    for rv in rains:
        row: list[int] = []
        for tv in temps:
            hits = [b["id"] for b in surface_base if _env_covers(b.get("placement", {}), tv, rv)]
            row.append(len(hits))
            if hits:
                covered_cells += 1
                for hid in hits:
                    biome_cell_hits[hid] += 1
        grid.append(row)

    band_reports: list[dict[str, Any]] = []
    for band in NAMED_CLIMATE_BANDS:
        t0, t1 = band["temp"]
        r0, r1 = band["rain"]
        sub_total = 0
        sub_cov = 0
        band_biomes: Counter[str] = Counter()
        for ri, rv in enumerate(rains):
            if rv < r0 - 1e-6 or rv > r1 + 1e-6:
                continue
            for ti, tv in enumerate(temps):
                if tv < t0 - 1e-6 or tv > t1 + 1e-6:
                    continue
                sub_total += 1
                hits = [b["id"] for b in surface_base if _env_covers(b.get("placement", {}), tv, rv)]
                if hits:
                    sub_cov += 1
                    for hid in hits:
                        band_biomes[hid] += 1
        pct = (100.0 * sub_cov / sub_total) if sub_total else 0.0
        entry = {
            "id": band["id"],
            "label": band["label"],
            "temp_c": [t0, t1],
            "rainfall": [r0, r1],
            "covered_cells": sub_cov,
            "total_cells": sub_total,
            "coverage_pct": round(pct, 1),
            "biomes": sorted(band_biomes.keys()),
        }
        band_reports.append(entry)
        if pct < 50.0:
            warnings.append(
                f"climate band '{band['id']}' ({band['label']}, {t0:.0f}..{t1:.0f}C, rain {r0:.2f}..{r1:.2f}) "
                f"has only {pct:.1f}% surface coverage (biomes={sorted(band_biomes.keys())})"
            )

    zero_envelope_surface = sorted(b["id"] for b in surface_base if biome_cell_hits[b["id"]] == 0)
    for bid in zero_envelope_surface:
        warnings.append(f"surface biome '{bid}' covers 0 cells on the ({temp_min}..{temp_max}C, 0..1) grid")

    return {
        "biome_count": len(biomes),
        "surface_base_count": len(surface_base),
        "overlay_count": len(overlays),
        "underground_count": len(underground),
        "surface_ids": sorted(surface_ids),
        "overlay_ids": sorted(b["id"] for b in overlays),
        "underground_ids": sorted(b["id"] for b in underground),
        "families": dict(sorted(family_counts.items())),
        "rollouts": dict(sorted(rollout_counts.items())),
        "grid_temps": temps,
        "grid_rains": rains,
        "grid_counts": grid,
        "grid_covered_pct": round(100.0 * covered_cells / total_cells, 1) if total_cells else 0.0,
        "climate_bands": band_reports,
        "zero_envelope_surface": zero_envelope_surface,
        "errors": errors,
        "warnings": warnings,
    }


def parse_cli_sites_output(stdout: str) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    """Parse `chronicle_cli --quiet --json --sites all` stdout -> (header_meta, sites_list)."""
    meta: dict[str, Any] = {}
    json_lines: list[str] = []
    for raw in stdout.splitlines():
        s = raw.strip()
        if not s:
            continue
        if s.startswith("chronicle_cli "):
            for tok in s.split()[1:]:
                if "=" in tok:
                    k, v = tok.split("=", 1)
                    meta[k] = int(v) if v.isdigit() else v
        elif s.startswith("[") or json_lines:
            json_lines.append(s)
    payload = "\n".join(json_lines)
    sites = json.loads(payload) if payload else []
    if not isinstance(sites, list):
        raise ValueError("expected JSON array from --sites")
    return meta, sites


def parse_cli_settlements_output(stdout: str) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    """Parse `chronicle_cli --quiet --json --site all` stdout -> (header_meta, settlement_descriptors)."""
    meta: dict[str, Any] = {}
    settlements: list[dict[str, Any]] = []
    for raw in stdout.splitlines():
        s = raw.strip()
        if not s:
            continue
        if s.startswith("chronicle_cli "):
            for tok in s.split()[1:]:
                if "=" in tok:
                    k, v = tok.split("=", 1)
                    meta[k] = int(v) if v.isdigit() else v
        elif s.startswith("{"):
            doc = json.loads(s)
            if doc.get("schema") == "realm-site-descriptor/1":
                settlements.append(doc)
    return meta, settlements


def _run_one_world(
    preset: str,
    seed: int,
    years: int,
    cli_path: str | None,
    wsl_cli: str | None,
    wsl_distro: str,
    wsl_root: str,
    repo_root: str,
    extra_sets: list[str] | None = None,
    profile_id: str | None = None,
) -> dict[str, Any]:
    if wsl_cli:
        preset_p = f"{wsl_root}/data/config/presets/{preset}.json"
        schema_p = f"{wsl_root}/data/config/schema.json"
        inner_cmd = [
            wsl_cli,
            "--preset", preset_p,
            "--schema", schema_p,
            "--seed", str(seed),
            "--set", "world.generator=v2",
            "--years", str(years),
            "--threads", "2",
            "--quiet", "--json",
        ]
        if extra_sets:
            for kv in extra_sets:
                inner_cmd.extend(["--set", kv])
        r_sites = subprocess.run(
            ["wsl", "-d", wsl_distro, "--", "bash", "-c", shlex.join(inner_cmd + ["--sites", "all"])],
            capture_output=True, text=True, check=True,
        )
        meta, sites = parse_cli_sites_output(r_sites.stdout)
        r_setts = subprocess.run(
            ["wsl", "-d", wsl_distro, "--", "bash", "-c", shlex.join(inner_cmd + ["--site", "all"])],
            capture_output=True, text=True, check=True,
        )
        _, settlements = parse_cli_settlements_output(r_setts.stdout)
    else:
        assert cli_path is not None
        preset_p = os.path.join(repo_root, "data", "config", "presets", f"{preset}.json")
        schema_p = os.path.join(repo_root, "data", "config", "schema.json")
        base_cmd = [
            cli_path,
            "--preset", preset_p,
            "--schema", schema_p,
            "--seed", str(seed),
            "--set", "world.generator=v2",
            "--years", str(years),
            "--threads", "2",
            "--quiet", "--json",
        ]
        if extra_sets:
            for kv in extra_sets:
                base_cmd.extend(["--set", kv])
        r_sites = subprocess.run(base_cmd + ["--sites", "all"], capture_output=True, text=True, check=True)
        meta, sites = parse_cli_sites_output(r_sites.stdout)
        r_setts = subprocess.run(base_cmd + ["--site", "all"], capture_output=True, text=True, check=True)
        _, settlements = parse_cli_settlements_output(r_setts.stdout)
    out = {
        "preset": preset,
        "seed": seed,
        "years": years,
        "meta": meta,
        "settlements": settlements,
        "sites": sites,
    }
    if profile_id is not None:
        out["profile"] = profile_id
    return out


def _nearest_neighbor_distances_m(settlements: list[dict[str, Any]]) -> list[float]:
    pts: list[tuple[float, float]] = []
    for s in settlements:
        c = s.get("centre")
        if isinstance(c, list) and len(c) == 2:
            pts.append((float(c[0]) * VOXEL_TO_METERS, float(c[1]) * VOXEL_TO_METERS))
    out: list[float] = []
    for i, (x0, z0) in enumerate(pts):
        best = float("inf")
        for j, (x1, z1) in enumerate(pts):
            if i == j:
                continue
            d = math.hypot(x1 - x0, z1 - z0)
            if d < best:
                best = d
        if best < float("inf"):
            out.append(best)
    return out


def aggregate_world_samples(
    samples: list[dict[str, Any]],
    known_surface_biomes: list[str],
) -> dict[str, Any]:
    """Aggregate multi-seed Chronicle v2 worldgen runs into preset & global metrics."""
    per_preset: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for row in samples:
        per_preset[str(row["preset"])].append(row)

    global_sett_biomes: Counter[str] = Counter()
    global_site_biomes: Counter[str] = Counter()
    global_site_kinds: Counter[str] = Counter()
    global_nn_m: list[float] = []
    wet_non_shipwreck: list[str] = []
    zero_dungeon_worlds: list[str] = []
    errors: list[str] = []
    warnings: list[str] = []
    preset_summary: dict[str, dict[str, Any]] = {}

    for preset in sorted(per_preset.keys()):
        rows = sorted(per_preset[preset], key=lambda x: int(x["seed"]))
        sett_counts: list[int] = []
        site_counts: list[int] = []
        dungeon_counts: list[int] = []
        lair_counts: list[int] = []
        nn_all: list[float] = []
        p_biomes: Counter[str] = Counter()
        p_kinds: Counter[str] = Counter()
        p_tiers: Counter[int] = Counter()

        for w in rows:
            seed = int(w["seed"])
            setts = w.get("settlements", [])
            sites = w.get("sites", [])
            sett_counts.append(len(setts))
            site_counts.append(len(sites))
            nns = _nearest_neighbor_distances_m(setts)
            nn_all.extend(nns)
            global_nn_m.extend(nns)
            for s in setts:
                b = str(s.get("biome", ""))
                if b:
                    p_biomes[b] += 1
                    global_sett_biomes[b] += 1
                p_tiers[int(s.get("tier", 0))] += 1
            d_cnt = 0
            l_cnt = 0
            for st in sites:
                k = str(st.get("kind", ""))
                p_kinds[k] += 1
                global_site_kinds[k] += 1
                b = str(st.get("biome", ""))
                if b:
                    global_site_biomes[b] += 1
                if k == "dungeon":
                    d_cnt += 1
                elif k == "lair":
                    l_cnt += 1
                # Dry-land check: biome_class == 0 (BC_WATER) is forbidden for non-shipwreck sites
                poi = str(st.get("poi", ""))
                bc = st.get("biome_class")
                if bc == 0 and "shipwreck" not in poi:
                    wet_non_shipwreck.append(f"{preset}:seed={seed}:{k}:{poi}")
            dungeon_counts.append(d_cnt)
            lair_counts.append(l_cnt)
            if d_cnt == 0:
                zero_dungeon_worlds.append(f"{preset}:seed={seed}")

        preset_summary[preset] = {
            "worlds": len(rows),
            "settlements_mean": round(statistics.mean(sett_counts), 2) if sett_counts else 0.0,
            "settlements_min": min(sett_counts) if sett_counts else 0,
            "settlements_max": max(sett_counts) if sett_counts else 0,
            "sites_mean": round(statistics.mean(site_counts), 2) if site_counts else 0.0,
            "sites_min": min(site_counts) if site_counts else 0,
            "sites_max": max(site_counts) if site_counts else 0,
            "dungeons_mean": round(statistics.mean(dungeon_counts), 2) if dungeon_counts else 0.0,
            "dungeons_min": min(dungeon_counts) if dungeon_counts else 0,
            "lairs_mean": round(statistics.mean(lair_counts), 2) if lair_counts else 0.0,
            "nn_spacing_m_min": round(min(nn_all), 1) if nn_all else 0.0,
            "nn_spacing_m_median": round(statistics.median(nn_all), 1) if nn_all else 0.0,
            "nn_spacing_m_max": round(max(nn_all), 1) if nn_all else 0.0,
            "unique_settlement_biomes": len(p_biomes),
            "tier_counts": {str(k): v for k, v in sorted(p_tiers.items())},
            "site_kinds": dict(sorted(p_kinds.items())),
        }

    all_observed = set(global_sett_biomes.keys()) | set(global_site_biomes.keys())
    never_seen = sorted(b for b in known_surface_biomes if b not in all_observed)
    rare_biomes = sorted(
        b for b in known_surface_biomes
        if b in all_observed and (global_sett_biomes[b] + global_site_biomes[b]) < max(3, len(samples) // 20)
    )

    if wet_non_shipwreck:
        errors.append(f"{len(wet_non_shipwreck)} non-shipwreck site(s) landed in water: {wet_non_shipwreck[:5]}")
    if zero_dungeon_worlds:
        warnings.append(f"{len(zero_dungeon_worlds)} world(s) generated 0 dungeons: {zero_dungeon_worlds[:5]}")
    if never_seen:
        warnings.append(
            f"{len(never_seen)} surface biome(s) never appeared in settlements or POI sites across {len(samples)} worlds: "
            f"{', '.join(never_seen)}"
        )

    return {
        "world_count": len(samples),
        "presets": preset_summary,
        "settlement_biomes": dict(global_sett_biomes.most_common()),
        "site_biomes": dict(global_site_biomes.most_common()),
        "site_kinds": dict(global_site_kinds.most_common()),
        "nn_spacing_m_global": {
            "min": round(min(global_nn_m), 1) if global_nn_m else 0.0,
            "median": round(statistics.median(global_nn_m), 1) if global_nn_m else 0.0,
            "max": round(max(global_nn_m), 1) if global_nn_m else 0.0,
        },
        "wet_non_shipwreck_count": len(wet_non_shipwreck),
        "zero_dungeon_world_count": len(zero_dungeon_worlds),
        "never_seen_surface_biomes": never_seen,
        "rare_surface_biomes": rare_biomes,
        "errors": errors,
        "warnings": warnings,
    }


def aggregate_climate_matrix(
    samples: list[dict[str, Any]],
    known_surface_biomes: list[str],
    default_observed: set[str] | None = None,
) -> dict[str, Any]:
    """Aggregate multi-climate & exotic biome sweep samples across profiles."""
    by_prof: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for row in samples:
        by_prof[str(row.get("profile", row.get("preset", "default")))].append(row)

    prof_meta = {p["id"]: p for p in CLIMATE_MATRIX_PROFILES}
    profiles_out: dict[str, dict[str, Any]] = {}
    all_biomes: Counter[str] = Counter()
    wet_all: list[str] = []
    zero_dng_all: list[str] = []
    errors: list[str] = []
    warnings: list[str] = []

    for pid in sorted(by_prof.keys()):
        rows = by_prof[pid]
        p_biomes: Counter[str] = Counter()
        p_wet = 0
        p_zdng = 0
        p_sites = 0
        for w in rows:
            seed = int(w.get("seed", 0))
            for s in w.get("settlements", []):
                b = str(s.get("biome", ""))
                if b:
                    p_biomes[b] += 1
                    all_biomes[b] += 1
            d_cnt = 0
            for st in w.get("sites", []):
                p_sites += 1
                k = str(st.get("kind", ""))
                if k == "dungeon":
                    d_cnt += 1
                b = str(st.get("biome", ""))
                if b:
                    p_biomes[b] += 1
                    all_biomes[b] += 1
                poi = str(st.get("poi", ""))
                if st.get("biome_class") == 0 and "shipwreck" not in poi:
                    p_wet += 1
                    wet_all.append(f"{pid}:seed={seed}:{k}:{poi}")
            if d_cnt == 0:
                p_zdng += 1
                zero_dng_all.append(f"{pid}:seed={seed}")
        pm = prof_meta.get(pid, {})
        profiles_out[pid] = {
            "label": pm.get("label", pid),
            "worlds": len(rows),
            "sites_total": p_sites,
            "wet_non_shipwreck_count": p_wet,
            "zero_dungeon_world_count": p_zdng,
            "unique_surface_biomes": len([b for b in p_biomes if b in known_surface_biomes]),
            "top_biomes": [b for b, _ in p_biomes.most_common(6)],
            "sets": list(pm.get("sets", [])),
        }

    known_set = set(known_surface_biomes)
    matrix_reached = {b for b in all_biomes.keys() if b in known_set}
    combined_reached = set(matrix_reached)
    if default_observed:
        combined_reached |= (default_observed & known_set)
    unreached = sorted(known_set - combined_reached)

    if wet_all:
        errors.append(f"climate_matrix: {len(wet_all)} non-shipwreck site(s) landed in water: {wet_all[:5]}")
    if unreached:
        warnings.append(
            f"climate_matrix: {len(unreached)} surface biome(s) still unreached across all climate profiles: "
            f"{', '.join(unreached)}"
        )

    return {
        "world_count": len(samples),
        "profile_count": len(profiles_out),
        "profiles": profiles_out,
        "biome_hits": dict(all_biomes.most_common()),
        "reached_surface_biomes": sorted(combined_reached),
        "unreached_surface_biomes": unreached,
        "surface_coverage_pct": round(100.0 * len(combined_reached) / len(known_set), 1) if known_set else 0.0,
        "wet_non_shipwreck_count": len(wet_all),
        "zero_dungeon_world_count": len(zero_dng_all),
        "errors": errors,
        "warnings": warnings,
    }


def render_markdown(
    static_rep: dict[str, Any],
    sweep_rep: dict[str, Any] | None,
    matrix_rep: dict[str, Any] | None = None,
) -> str:
    lines: list[str] = [
        "# RealmGDX Chronicle v2 Worldgen & Biome-Coverage Audit",
        "",
        "Generated by `tools/worldgen_audit/worldgen_audit.py`.",
        "",
        "## 1. Static Climate-Envelope Coverage (`data/biomes/`)",
        "",
        f"- **Registered biomes:** `{static_rep['biome_count']}` "
        f"(`{static_rep['surface_base_count']}` surface base, `{static_rep['overlay_count']}` overlay, "
        f"`{static_rep['underground_count']}` underground)",
        f"- **Overall climate-grid coverage** (`-18..36 °C` × `0.00..1.00` rainfall): "
        f"**`{static_rep['grid_covered_pct']:.1f}%`**",
        f"- **Static errors:** `{len(static_rep['errors'])}` | **Warnings:** `{len(static_rep['warnings'])}`",
        "",
        "| Climate Band | Temp (°C) | Rainfall | Coverage | Covering Surface Biomes |",
        "| --- | --- | --- | ---: | --- |",
    ]
    for b in static_rep["climate_bands"]:
        bs = ", ".join(f"`{x}`" for x in b["biomes"]) if b["biomes"] else "_none_"
        flag = " ⚠️" if b["coverage_pct"] < 50.0 else ""
        lines.append(
            f"| {b['label']} (`{b['id']}`) | {b['temp_c'][0]:.0f}..{b['temp_c'][1]:.0f} | "
            f"{b['rainfall'][0]:.2f}..{b['rainfall'][1]:.2f} | {b['coverage_pct']:.1f}%{flag} | {bs} |"
        )
    if static_rep["warnings"]:
        lines.extend(["", "### Static Warnings", ""])
        for w in static_rep["warnings"]:
            lines.append(f"- {w}")

    if sweep_rep is not None:
        lines.extend([
            "",
            f"## 2. Live Multi-Seed Chronicle v2 Sweep (`{sweep_rep['world_count']}` Worlds)",
            "",
            f"- **Dry-land site invariant violations (`wet_non_shipwreck`):** `{sweep_rep['wet_non_shipwreck_count']}`",
            f"- **Zero-dungeon worlds:** `{sweep_rep['zero_dungeon_world_count']}` / `{sweep_rep['world_count']}`",
            f"- **Global nearest-neighbor settlement spacing:** "
            f"min `{sweep_rep['nn_spacing_m_global']['min']} m`, "
            f"median `{sweep_rep['nn_spacing_m_global']['median']} m`, "
            f"max `{sweep_rep['nn_spacing_m_global']['max']} m`",
            "",
            "| Preset | Worlds | Setts (mean / min–max) | POI Sites (mean) | Dungeons (mean / min) | Lairs (mean) | Spacing Median (m) | Unique Sett Biomes |",
            "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
        ])
        for preset, ps in sweep_rep["presets"].items():
            lines.append(
                f"| `{preset}` | {ps['worlds']} | "
                f"{ps['settlements_mean']:.1f} ({ps['settlements_min']}–{ps['settlements_max']}) | "
                f"{ps['sites_mean']:.1f} | {ps['dungeons_mean']:.1f} ({ps['dungeons_min']}) | "
                f"{ps['lairs_mean']:.1f} | {ps['nn_spacing_m_median']:.0f} | {ps['unique_settlement_biomes']} |"
            )

        lines.extend([
            "",
            "### Site Kind Totals Across All Worlds",
            "",
            "| Site Kind | Total Placed | Mean / World |",
            "| --- | ---: | ---: |",
        ])
        wc = max(1, sweep_rep["world_count"])
        for k, cnt in sweep_rep["site_kinds"].items():
            lines.append(f"| `{k}` | {cnt} | {cnt / wc:.2f} |")

        lines.extend([
            "",
            "### Surface Biome Representation Across All Worlds",
            "",
            f"- **Never appeared in any settlement or POI site (`{len(sweep_rep['never_seen_surface_biomes'])}`):** "
            + (", ".join(f"`{b}`" for b in sweep_rep["never_seen_surface_biomes"]) or "_none_"),
            f"- **Rare biomes (`{len(sweep_rep['rare_surface_biomes'])}`):** "
            + (", ".join(f"`{b}`" for b in sweep_rep["rare_surface_biomes"]) or "_none_"),
            "",
            "| Biome | Settlements | POI / Dungeon Sites | Total |",
            "| --- | ---: | ---: | ---: |",
        ])
        all_b = sorted(
            set(sweep_rep["settlement_biomes"].keys()) | set(sweep_rep["site_biomes"].keys()),
            key=lambda x: -(sweep_rep["settlement_biomes"].get(x, 0) + sweep_rep["site_biomes"].get(x, 0)),
        )
        for b in all_b:
            sc = sweep_rep["settlement_biomes"].get(b, 0)
            pc = sweep_rep["site_biomes"].get(b, 0)
            lines.append(f"| `{b}` | {sc} | {pc} | {sc + pc} |")

    if matrix_rep is not None:
        total_sb = static_rep["surface_base_count"]
        reached_n = len(matrix_rep["reached_surface_biomes"])
        lines.extend([
            "",
            f"## 3. Multi-Climate & Exotic Biome Coverage Matrix (`{matrix_rep['world_count']}` Worlds across `{matrix_rep['profile_count']}` Climate Profiles)",
            "",
            f"- **Combined surface biome reachability:** **`{reached_n} / {total_sb}`** (`{matrix_rep['surface_coverage_pct']:.1f}%`)",
            f"- **Dry-land site invariant violations (`wet_non_shipwreck`):** `{matrix_rep['wet_non_shipwreck_count']}`",
            f"- **Zero-dungeon worlds:** `{matrix_rep['zero_dungeon_world_count']}` / `{matrix_rep['world_count']}`",
            f"- **Unreached surface biomes (`{len(matrix_rep['unreached_surface_biomes'])}`):** "
            + (", ".join(f"`{b}`" for b in matrix_rep["unreached_surface_biomes"]) or "_none (100% covered!)_"),
            "",
            "| Climate Profile | Worlds | POI Sites | Wet Sites | Zero-Dng | Unique Surface Biomes | Dominant Biomes |",
            "| --- | ---: | ---: | ---: | ---: | ---: | --- |",
        ])
        for pid, pr in matrix_rep["profiles"].items():
            tops = ", ".join(f"`{x}`" for x in pr["top_biomes"][:5])
            lines.append(
                f"| {pr['label']} (`{pid}`) | {pr['worlds']} | {pr['sites_total']} | "
                f"{pr['wet_non_shipwreck_count']} | {pr['zero_dungeon_world_count']} | "
                f"{pr['unique_surface_biomes']} | {tops} |"
            )

    lines.append("")
    return "\n".join(lines)


def render_plot(
    out_png: str,
    static_rep: dict[str, Any],
    sweep_rep: dict[str, Any] | None,
    matrix_rep: dict[str, Any] | None = None,
) -> bool:
    """Optional two-panel diagnostic PNG (requires matplotlib)."""
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        import matplotlib.patches as patches
    except Exception:
        return False

    ncols = 2 if sweep_rep is not None else 1
    fig, axes = plt.subplots(1, ncols, figsize=(15 if ncols == 2 else 8, 6.2), dpi=130)
    fig.patch.set_facecolor("#15181c")
    if ncols == 1:
        axes = [axes]

    # Panel 1: Temperature x Rainfall climate coverage heatmap
    ax = axes[0]
    ax.set_facecolor("#1c2026")
    temps = static_rep["grid_temps"]
    rains = static_rep["grid_rains"]
    grid = static_rep["grid_counts"]
    im = ax.imshow(
        grid,
        origin="lower",
        aspect="auto",
        extent=[temps[0], temps[-1], rains[0], rains[-1]],
        cmap="viridis",
        vmin=0,
        vmax=max(4, max(max(r) for r in grid)),
    )
    for b in static_rep["climate_bands"]:
        if b["coverage_pct"] < 50.0:
            t0, t1 = b["temp_c"]
            r0, r1 = b["rainfall"]
            rect = patches.Rectangle(
                (t0, r0), t1 - t0, r1 - r0,
                linewidth=2.0, edgecolor="#ff6b6b", facecolor="none", linestyle="--",
            )
            ax.add_patch(rect)
            ax.text(
                (t0 + t1) / 2.0, r1 + 0.02,
                f"{b['label']}\n({b['coverage_pct']:.0f}% cov)",
                color="#ff8e8e", fontsize=8.5, ha="center", va="bottom", fontweight="bold",
            )
    ax.set_title(
        f"Static Climate-Envelope Coverage ({static_rep['surface_base_count']} Surface Biomes, "
        f"{static_rep['grid_covered_pct']:.1f}% grid)",
        color="#f0ece2", fontsize=11, pad=10,
    )
    ax.set_xlabel("Mean Annual Temperature (°C)", color="#d8d2c5")
    ax.set_ylabel("Rainfall (0 = arid, 1 = wet)", color="#d8d2c5")
    ax.tick_params(colors="#c9c2b2")
    cbar = fig.colorbar(im, ax=ax, pad=0.02)
    cbar.set_label("# overlapping surface biomes (0 = gap)", color="#d8d2c5")
    cbar.ax.yaxis.set_tick_params(color="#c9c2b2")
    plt.setp(plt.getp(cbar.ax.axes, "yticklabels"), color="#c9c2b2")

    if sweep_rep is not None:
        ax2 = axes[1]
        ax2.set_facecolor("#1c2026")
        totals: list[tuple[str, int, int]] = []
        for b in sorted(
            set(sweep_rep["settlement_biomes"].keys()) | set(sweep_rep["site_biomes"].keys())
        ):
            sc = sweep_rep["settlement_biomes"].get(b, 0)
            pc = sweep_rep["site_biomes"].get(b, 0)
            totals.append((b, sc, pc))
        totals.sort(key=lambda x: -(x[1] + x[2]))
        top = totals[:18]
        labels = [x[0] for x in top][::-1]
        setts = [x[1] for x in top][::-1]
        pois = [x[2] for x in top][::-1]
        y = list(range(len(labels)))
        ax2.barh(y, setts, color="#68b0ab", label="Settlements")
        ax2.barh(y, pois, left=setts, color="#e8a856", label="POI / Dungeon Sites")
        ax2.set_yticks(y)
        ax2.set_yticklabels(labels, color="#e8e2d5", fontsize=8.5)
        ax2.set_xlabel(f"Placed Count Across {sweep_rep['world_count']} Chronicle v2 Worlds", color="#d8d2c5")
        title_tail = (
            f"matrix={len(matrix_rep['reached_surface_biomes'])}/{static_rep['surface_base_count']} biomes"
            if matrix_rep is not None
            else f"never_seen={len(sweep_rep['never_seen_surface_biomes'])}"
        )
        ax2.set_title(
            f"Live Chronicle v2 Biome Hits (wet_sites={sweep_rep['wet_non_shipwreck_count']}, {title_tail})",
            color="#f0ece2", fontsize=11, pad=10,
        )
        ax2.tick_params(axis="x", colors="#c9c2b2")
        ax2.legend(facecolor="#252a32", edgecolor="#444", labelcolor="#f0ece2", loc="lower right")
        ax2.grid(axis="x", color="#333842", linestyle=":", alpha=0.6)

    plt.tight_layout()
    os.makedirs(os.path.dirname(os.path.abspath(out_png)), exist_ok=True)
    fig.savefig(out_png, facecolor=fig.get_facecolor())
    plt.close(fig)
    return True


# ---------------------------------------------------------------------------------------------------------------
# Map-dump metrics (`chronicle_cli ... --set world.generator=v2 --map-dump f.json`): how organic and how distinct a
# v2 map is. Stdlib only. Land = water 0 (land) or 3 (river).
#   biomes      registry biomes on land; biomes_1pct: those holding at least 1 percent of the land
#   evenness    Pielou J = H / ln(biomes) over land shares (1 = all equal)
#   top_patch   largest 4-connected one-biome patch as a share of the land
#   band        how well a single straight axis predicts the biome: for each of 16 directions the land is cut into
#               24 strips across that axis and every strip votes its majority biome; band = (hits - base) / (1 - base)
#               for the best direction, base = the largest biome share. 1 = pure stripes, 0 = no better than a guess
#   temp_r2     best R^2 of temperature against one straight axis (16 directions): 1 = isotherms are straight lines
#   islands     land pieces of at least 0.5 percent of the map; roundness = 4 pi A / P^2 of the largest (edge count
#               perimeter; a disc of this size scores about 0.6-0.7, a ragged coast far less); solidity = its area
#               over its convex hull's (an oval is near 1, lobes, bays and sounds bring it down)
#   culture_home / culture_fit  share of settlements whose culture lists their biome as a homeland biome / whose
#               biome is a homeland biome or of a tolerated family (CultureId read as the sorted registry index)
#   road_share  share of land cells carrying a road (if the dump has `road`)
# ---------------------------------------------------------------------------------------------------------------
_DIRS16 = [(math.cos(k * math.pi / 16), math.sin(k * math.pi / 16)) for k in range(16)]
_CULTURES: dict[str, Any] | None = None


def _culture_table() -> dict[str, Any]:
    """CultureId -> (homeland biome ids, tolerated families) from data/cultures (sorted registry order)."""
    global _CULTURES
    if _CULTURES is None:
        root = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
        idx = json.load(open(os.path.join(root, "data", "cultures", "_index.json"), encoding="utf-8"))
        ids = sorted(c["id"] for c in idx["cultures"])
        fam = {}
        for b in load_biomes(os.path.join(root, "data"))[0]:
            fam[b.get("id")] = b.get("family", "")
        tab = []
        for cid in ids:
            sd = json.load(open(os.path.join(root, "data", "cultures", cid + ".json"), encoding="utf-8")).get("seeding", {})
            tab.append((set(sd.get("homeland_biomes", {})), set(sd.get("tolerated_families", {}))))
        _CULTURES = {"ids": ids, "tab": tab, "family": fam}
    return _CULTURES


def map_metrics(d: dict[str, Any]) -> dict[str, Any]:
    W, H = d["w"], d["h"]
    N = W * H
    water = d.get("water") or [0] * N
    rb = d.get("rbiome") or [255] * N
    temp = d.get("temp") or [0] * N
    land = [i for i in range(N) if water[i] in (0, 3) and rb[i] != 255]
    nl = max(1, len(land))
    cnt = Counter(rb[i] for i in land)
    shares = [c / nl for c in cnt.values()]
    nb = len(cnt)
    ent = -sum(p * math.log(p) for p in shares if p > 0)
    even = ent / math.log(nb) if nb > 1 else 0.0
    # Largest one-biome patch.
    seen = bytearray(N)
    top = 0
    for s0 in land:
        if seen[s0]:
            continue
        lab = rb[s0]
        seen[s0] = 1
        st = [s0]
        n = 0
        while st:
            c = st.pop()
            n += 1
            x, z = c % W, c // W
            for nx, nz in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
                if 0 <= nx < W and 0 <= nz < H:
                    q = nz * W + nx
                    if not seen[q] and rb[q] == lab and water[q] in (0, 3):
                        seen[q] = 1
                        st.append(q)
        top = max(top, n)
    # Band index and temperature R^2 over the 16 axes.
    base = max(shares) if shares else 1.0
    best_band, best_r2 = 0.0, 0.0
    tv = [temp[i] / 65536.0 for i in land]
    tm = sum(tv) / nl
    stt = sum((t - tm) ** 2 for t in tv) or 1e-9
    for cx, cz in _DIRS16:
        proj = [((i % W) / W - 0.5) * cx + ((i // W) / H - 0.5) * cz for i in land]
        lo, hi = min(proj), max(proj)
        span = (hi - lo) or 1e-9
        strips: dict[int, Counter] = defaultdict(Counter)
        for p, i in zip(proj, land):
            strips[min(23, int((p - lo) / span * 24))][rb[i]] += 1
        hits = sum(max(c.values()) for c in strips.values())
        band = ((hits / nl) - base) / (1 - base) if base < 1 else 0.0
        best_band = max(best_band, band)
        pm = sum(proj) / nl
        spp = sum((p - pm) ** 2 for p in proj) or 1e-9
        spt = sum((p - pm) * (t - tm) for p, t in zip(proj, tv))
        best_r2 = max(best_r2, spt * spt / (spp * stt))
    # Landmasses (8-connected over all land incl. rivers and lakes-as-land? no: water 0/3 only).
    isl = bytearray(N)
    pieces = []
    for s0 in range(N):
        if isl[s0] or water[s0] not in (0, 3):
            continue
        isl[s0] = 1
        st = [s0]
        cells = []
        while st:
            c = st.pop()
            cells.append(c)
            x, z = c % W, c // W
            for nx, nz in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
                if 0 <= nx < W and 0 <= nz < H:
                    q = nz * W + nx
                    if not isl[q] and water[q] in (0, 3):
                        isl[q] = 1
                        st.append(q)
        pieces.append(cells)
    big = [p for p in pieces if len(p) >= N * 0.005]
    round_q = 0.0
    solidity = 0.0
    if big:
        lp = max(big, key=len)
        inp = set(lp)
        per = 0
        for c in lp:
            x, z = c % W, c // W
            for nx, nz in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
                if not (0 <= nx < W and 0 <= nz < H) or (nz * W + nx) not in inp:
                    per += 1
        round_q = 4 * math.pi * len(lp) / max(1, per * per)
        # Solidity: land area over the area of its convex hull (an oval is near 1, lobes and bays bring it down).
        pts = sorted({(c % W, c // W) for c in lp if any(
            not (0 <= nx < W and 0 <= nz < H) or (nz * W + nx) not in inp
            for nx, nz in (((c % W) + 1, c // W), ((c % W) - 1, c // W), (c % W, c // W + 1), (c % W, c // W - 1)))})

        def cross(o, a, b):
            return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
        lo_h, up_h = [], []
        for p_ in pts:
            while len(lo_h) >= 2 and cross(lo_h[-2], lo_h[-1], p_) <= 0:
                lo_h.pop()
            lo_h.append(p_)
        for p_ in reversed(pts):
            while len(up_h) >= 2 and cross(up_h[-2], up_h[-1], p_) <= 0:
                up_h.pop()
            up_h.append(p_)
        hull = lo_h[:-1] + up_h[:-1]
        ha = abs(sum(hull[k][0] * hull[(k + 1) % len(hull)][1] - hull[(k + 1) % len(hull)][0] * hull[k][1]
                     for k in range(len(hull)))) / 2 + per / 4 + 1
        solidity = min(1.0, len(lp) / ha)
    road = d.get("road")
    road_share = (sum(1 for i in land if road[i]) / nl) if road else 0.0
    st_ = d.get("settlements", [])
    rl = d.get("realms", [])
    # Culture fit: share of settlements whose culture (CultureId = sorted registry index, as the host reads it) has
    # the settlement's biome among its homeland biomes (home) or at least its family among the tolerated (fit).
    ct = _culture_table()
    cv = d.get("cell_vox", 256)
    ids = d.get("biome_ids", [])
    home = fitn = 0
    for s in st_:
        c = min(H - 1, s["z"] // cv) * W + min(W - 1, s["x"] // cv)
        bid = ids[rb[c]] if rb[c] < len(ids) else ""
        ci = s.get("culture", 0) % len(ct["tab"])
        hb, tf = ct["tab"][ci]
        if bid in hb:
            home += 1
        if bid in hb or ct["family"].get(bid, "") in tf:
            fitn += 1
    return {
        "land_share": len(land) / N,
        "biomes": nb,
        "biomes_1pct": sum(1 for p in shares if p >= 0.01),
        "evenness": even,
        "top_patch": top / nl,
        "band": best_band,
        "temp_r2": best_r2,
        "islands": len(big),
        "roundness": round_q,
        "solidity": solidity,
        "road_share": road_share,
        "realms": len(rl),
        "realm_cultures": len({r.get("culture") for r in rl}),
        "realm_govs": len({r.get("government") for r in rl}),
        "cultures": len({s.get("culture") for s in st_}),
        "kinds": len({s.get("kind_id") for s in st_ if s.get("kind_id")}),
        "culture_home": home / max(1, len(st_)),
        "culture_fit": fitn / max(1, len(st_)),
        "homelands": d.get("culture_homes", []),
    }


def map_metrics_table(paths: list[str]) -> str:
    """Markdown: one row per group (file name minus `_s<seed>`), mean over its dumps (seeds)."""
    groups: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for p in paths:
        name = os.path.splitext(os.path.basename(p))[0]
        g = name.rsplit("_s", 1)[0] if "_s" in name else name
        groups[g].append(map_metrics(json.load(open(p, encoding="utf-8"))))
    cols = ["land_share", "biomes", "biomes_1pct", "evenness", "top_patch", "band", "temp_r2", "islands", "roundness",
            "solidity", "road_share", "realms", "realm_cultures", "realm_govs", "cultures", "kinds", "culture_home", "culture_fit"]
    out = ["| group | worlds | " + " | ".join(cols) + " |", "|---|---|" + "---|" * len(cols)]
    for g in sorted(groups):
        rows = groups[g]
        vals = []
        for c in cols:
            m = sum(r[c] for r in rows) / len(rows)
            vals.append(f"{m:.2f}" if isinstance(rows[0][c], float) else f"{m:.1f}")
        out.append(f"| {g} | {len(rows)} | " + " | ".join(vals) + " |")
    return "\n".join(out) + "\n"


def parse_seeds(spec: str) -> list[int]:
    out: list[int] = []
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            a, b = part.split("-", 1)
            out.extend(range(int(a), int(b) + 1))
        else:
            out.append(int(part))
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Chronicle v2 multi-seed worldgen & biome-coverage auditor.")
    ap.add_argument("--root", default=".", help="Repository root containing data/")
    ap.add_argument("--data", default=None, help="Override data/ directory (default: <root>/data)")
    ap.add_argument("--cli", default=None, help="Path to native chronicle_cli binary")
    ap.add_argument("--wsl-cli", default=None, help="Path to chronicle_cli inside WSL (Windows host)")
    ap.add_argument("--wsl-distro", default="hymn", help="WSL distro name for --wsl-cli")
    ap.add_argument("--wsl-root", default="/root/realm_ag_chronicle/cli_repo", help="Repo root inside WSL")
    ap.add_argument("--samples", default=None, help="Pre-collected world samples JSON (for offline aggregation)")
    ap.add_argument("--climate-matrix", action="store_true", help="Also run the 8-profile multi-climate & exotic biome sweep")
    ap.add_argument("--matrix-seeds", default="1-8", help="Seed range/list for --climate-matrix (default: 1-8)")
    ap.add_argument("--matrix-samples", default=None, help="Pre-collected climate-matrix samples JSON (offline)")
    ap.add_argument("--presets", default=",".join(DEFAULT_PRESETS), help="Comma-separated presets")
    ap.add_argument("--seeds", default="1-30", help="Seed range/list, e.g. 1-30 or 1,2,7")
    ap.add_argument("--years", type=int, default=20, help="Chronicle simulation years per world")
    ap.add_argument("--jobs", type=int, default=6, help="Parallel worker processes for CLI sweep")
    ap.add_argument("--out", default=None, help="Write Markdown report to this path")
    ap.add_argument("--json", dest="out_json", default=None, help="Write JSON report to this path")
    ap.add_argument("--plot", default=None, help="Write diagnostic PNG plot (requires matplotlib)")
    ap.add_argument("--strict", action="store_true", help="Exit 1 on hard errors")
    ap.add_argument("--map-dumps", nargs="+", default=None,
                    help="Only print the map-shape metrics table (Markdown) for these --map-dump JSON files and exit")
    args = ap.parse_args(argv)
    if args.map_dumps:
        sys.stdout.write(map_metrics_table(args.map_dumps))
        return 0

    data_dir = args.data or os.path.join(args.root, "data")
    biomes, load_errs = load_biomes(data_dir)
    static_rep = analyze_static_biomes(biomes)
    static_rep["errors"] = load_errs + static_rep["errors"]

    sweep_rep: dict[str, Any] | None = None
    if args.samples:
        samples = json.load(open(args.samples, encoding="utf-8"))
        sweep_rep = aggregate_world_samples(samples, static_rep["surface_ids"])
    elif args.cli or args.wsl_cli:
        presets = [p.strip() for p in args.presets.split(",") if p.strip()]
        seeds = parse_seeds(args.seeds)
        tasks = [(p, s) for p in presets for s in seeds]
        samples = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
            futs = [
                ex.submit(
                    _run_one_world,
                    p, s, args.years, args.cli, args.wsl_cli, args.wsl_distro, args.wsl_root, args.root,
                )
                for p, s in tasks
            ]
            for fut in concurrent.futures.as_completed(futs):
                samples.append(fut.result())
        samples.sort(key=lambda r: (str(r["preset"]), int(r["seed"])))
        sweep_rep = aggregate_world_samples(samples, static_rep["surface_ids"])

    default_obs: set[str] = set()
    if sweep_rep is not None:
        default_obs = set(sweep_rep["settlement_biomes"].keys()) | set(sweep_rep["site_biomes"].keys())

    matrix_rep: dict[str, Any] | None = None
    if args.matrix_samples:
        msamples = json.load(open(args.matrix_samples, encoding="utf-8"))
        matrix_rep = aggregate_climate_matrix(msamples, static_rep["surface_ids"], default_obs)
    elif args.climate_matrix and (args.cli or args.wsl_cli):
        mseeds = parse_seeds(args.matrix_seeds)
        mtasks = [(prof, s) for prof in CLIMATE_MATRIX_PROFILES for s in mseeds]
        msamples = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
            mfuts = [
                ex.submit(
                    _run_one_world,
                    prof["preset"], s, args.years, args.cli, args.wsl_cli, args.wsl_distro, args.wsl_root,
                    args.root, list(prof["sets"]), prof["id"],
                )
                for prof, s in mtasks
            ]
            for fut in concurrent.futures.as_completed(mfuts):
                msamples.append(fut.result())
        msamples.sort(key=lambda r: (str(r.get("profile", "")), int(r["seed"])))
        matrix_rep = aggregate_climate_matrix(msamples, static_rep["surface_ids"], default_obs)

    report = {"static": static_rep, "sweep": sweep_rep, "climate_matrix": matrix_rep}
    md = render_markdown(static_rep, sweep_rep, matrix_rep)

    if args.out:
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        with open(args.out, "wb") as f:
            f.write(md.encode("utf-8"))
    if args.out_json:
        os.makedirs(os.path.dirname(os.path.abspath(args.out_json)), exist_ok=True)
        with open(args.out_json, "wb") as f:
            f.write((json.dumps(report, indent=2, ensure_ascii=False) + "\n").encode("utf-8"))
    if args.plot:
        render_plot(args.plot, static_rep, sweep_rep, matrix_rep)

    total_errs = (
        len(static_rep["errors"])
        + (len(sweep_rep["errors"]) if sweep_rep else 0)
        + (len(matrix_rep["errors"]) if matrix_rep else 0)
    )
    total_warns = (
        len(static_rep["warnings"])
        + (len(sweep_rep["warnings"]) if sweep_rep else 0)
        + (len(matrix_rep["warnings"]) if matrix_rep else 0)
    )
    sweep_msg = (
        f"; sweep {sweep_rep['world_count']} worlds, wet={sweep_rep['wet_non_shipwreck_count']}, "
        f"zero_dungeon={sweep_rep['zero_dungeon_world_count']}, "
        f"never_seen={len(sweep_rep['never_seen_surface_biomes'])}"
        if sweep_rep else ""
    )
    matrix_msg = (
        f"; matrix {matrix_rep['world_count']} worlds, reached={len(matrix_rep['reached_surface_biomes'])}/"
        f"{static_rep['surface_base_count']} ({matrix_rep['surface_coverage_pct']:.1f}%), "
        f"wet={matrix_rep['wet_non_shipwreck_count']}"
        if matrix_rep else ""
    )
    print(
        f"worldgen_audit: {static_rep['biome_count']} biomes ({static_rep['surface_base_count']} surface, "
        f"{static_rep['grid_covered_pct']:.1f}% climate grid){sweep_msg}{matrix_msg}; "
        f"{total_errs} errors, {total_warns} warnings"
    )
    if args.strict and total_errs > 0:
        for e in (
            static_rep["errors"]
            + (sweep_rep["errors"] if sweep_rep else [])
            + (matrix_rep["errors"] if matrix_rep else [])
        ):
            print(f"ERROR: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
