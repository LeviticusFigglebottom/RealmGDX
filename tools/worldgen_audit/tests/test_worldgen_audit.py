"""Tests for tools/worldgen_audit/worldgen_audit.py."""
from __future__ import annotations

import json
import os
import sys

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "worldgen_audit"))

import worldgen_audit as wa  # noqa: E402


def _make_biome(bid: str, temp: list[float], rain: list[float], layer: str = "surface", overlay_on=None) -> dict:
    pl = {"temperature_c": temp, "rainfall": rain, "layer": layer}
    if overlay_on is not None:
        pl["overlay_on"] = overlay_on
    return {
        "schema": "realm-biome/1",
        "id": bid,
        "family": "temperate" if layer == "surface" else layer,
        "rollout": "v1",
        "placement": pl,
    }


def test_static_climate_band_gap_detection():
    biomes = [
        _make_biome("meadow", [6, 15], [0.45, 0.80]),
        _make_biome("desert", [26, 38], [0.00, 0.20]),
    ]
    rep = wa.analyze_static_biomes(biomes)
    assert rep["errors"] == []
    assert rep["surface_base_count"] == 2
    by_band = {b["id"]: b for b in rep["climate_bands"]}
    assert by_band["temperate_wet"]["coverage_pct"] >= 60.0
    assert by_band["mediterranean"]["coverage_pct"] == 0.0
    assert any("mediterranean" in w for w in rep["warnings"])


def test_static_invalid_overlay_host_is_error():
    biomes = [
        _make_biome("meadow", [6, 15], [0.45, 0.80]),
        _make_biome("bad_overlay", [6, 15], [0.45, 0.80], layer="overlay", overlay_on=["ghost_biome"]),
    ]
    rep = wa.analyze_static_biomes(biomes)
    assert any("ghost_biome" in e for e in rep["errors"])


def test_parse_cli_outputs_and_aggregation():
    sites_stdout = (
        "perf: worldgen 90.0 ms, sim 120.0 ms (20 years)\n"
        "chronicle_cli preset=old_empire seed=1 years=20 settlements=2\n"
        + json.dumps([
            {"schema": "realm-poi-site/1", "kind": "dungeon", "poi": "barrow_mound", "biome": "meadow", "biome_class": 1},
            {"schema": "realm-poi-site/1", "kind": "lair", "poi": "wolf_den", "biome": "forest", "biome_class": 2},
            {"schema": "realm-poi-site/1", "kind": "landmark", "poi": "shipwreck_cove", "biome": "coastal", "biome_class": 0},
        ])
    )
    meta, sites = wa.parse_cli_sites_output(sites_stdout)
    assert meta["preset"] == "old_empire"
    assert meta["seed"] == 1
    assert len(sites) == 3

    sett_stdout = (
        "chronicle_cli preset=old_empire seed=1 years=20 settlements=2\n"
        + json.dumps({"schema": "realm-site-descriptor/1", "biome": "meadow", "tier": 1, "centre": [0, 0]}) + "\n"
        + json.dumps({"schema": "realm-site-descriptor/1", "biome": "forest", "tier": 2, "centre": [16000, 0]}) + "\n"
    )
    _, setts = wa.parse_cli_settlements_output(sett_stdout)
    assert len(setts) == 2

    agg = wa.aggregate_world_samples(
        [{"preset": "old_empire", "seed": 1, "years": 20, "meta": meta, "settlements": setts, "sites": sites}],
        ["meadow", "forest", "tundra"],
    )
    assert agg["errors"] == []
    assert agg["wet_non_shipwreck_count"] == 0
    assert agg["zero_dungeon_world_count"] == 0
    assert agg["presets"]["old_empire"]["nn_spacing_m_median"] == 1000.0
    assert agg["never_seen_surface_biomes"] == ["tundra"]


def test_wet_non_shipwreck_site_triggers_error():
    agg = wa.aggregate_world_samples(
        [{
            "preset": "old_empire",
            "seed": 9,
            "years": 20,
            "meta": {},
            "settlements": [{"biome": "meadow", "tier": 1, "centre": [0, 0]}],
            "sites": [{"kind": "battlefield", "poi": "old_battlefield", "biome": "water", "biome_class": 0}],
        }],
        ["meadow"],
    )
    assert agg["wet_non_shipwreck_count"] == 1
    assert len(agg["errors"]) == 1
    assert "old_battlefield" in agg["errors"][0]


def test_parse_seeds_ranges_and_lists():
    assert wa.parse_seeds("1-5,10,12-13") == [1, 2, 3, 4, 5, 10, 12, 13]


def test_repo_biomes_static_strict_and_markdown(tmp_path):
    out_md = tmp_path / "audit.md"
    out_js = tmp_path / "audit.json"
    rc = wa.main(["--root", REPO, "--out", str(out_md), "--json", str(out_js), "--strict"])
    assert rc == 0
    doc = json.loads(out_js.read_text(encoding="utf-8"))
    assert doc["static"]["biome_count"] >= 35
    assert doc["static"]["errors"] == []
    md = out_md.read_text(encoding="utf-8")
    assert "Climate-Envelope Coverage" in md
    assert "Warm-Dry / Mediterranean" in md


def test_climate_matrix_aggregation_and_markdown():
    samples = [
        {
            "profile": "hot_arid_desert",
            "preset": "old_empire",
            "seed": 1,
            "settlements": [{"biome": "desert_dunes", "tier": 1, "centre": [0, 0]}],
            "sites": [{"kind": "dungeon", "poi": "sunken_tomb", "biome": "obsidian_fields", "biome_class": 1}],
        },
        {
            "profile": "exotic_dark_arcane",
            "preset": "daggerfall_classic",
            "seed": 2,
            "settlements": [{"biome": "witchwood", "tier": 1, "centre": [0, 0]}],
            "sites": [{"kind": "dungeon", "poi": "barrow_mound", "biome": "crystal_barrens", "biome_class": 1}],
        },
    ]
    rep = wa.aggregate_climate_matrix(
        samples,
        ["meadow", "desert_dunes", "obsidian_fields", "witchwood", "crystal_barrens"],
        default_observed={"meadow"},
    )
    assert rep["errors"] == []
    assert rep["wet_non_shipwreck_count"] == 0
    assert rep["unreached_surface_biomes"] == []
    assert rep["surface_coverage_pct"] == 100.0
    static_rep = wa.analyze_static_biomes([
        _make_biome("meadow", [6, 15], [0.45, 0.80]),
        _make_biome("desert_dunes", [22, 34], [0.0, 0.12]),
    ])
    md = wa.render_markdown(static_rep, None, rep)
    assert "Multi-Climate & Exotic Biome Coverage Matrix" in md
    assert "Hot Arid / Desert" in md


def _dump(W, H, rb_fn):
    N = W * H
    rb = [rb_fn(i % W, i // W) for i in range(N)]
    temp = [int((i // W) * 65536) for i in range(N)]
    return {"w": W, "h": H, "cell_vox": 256, "water": [0] * N, "rbiome": rb, "temp": temp,
            "biome_ids": ["a", "b", "c", "d"], "settlements": [], "realms": []}


def test_map_metrics_band_index_separates_stripes_from_blobs():
    W = H = 48
    stripes = wa.map_metrics(_dump(W, H, lambda x, z: (z * 4) // H))
    assert stripes["biomes"] == 4
    assert stripes["band"] > 0.95
    assert stripes["temp_r2"] > 0.99
    assert abs(stripes["evenness"] - 1.0) < 1e-6
    blobs = wa.map_metrics(_dump(W, H, lambda x, z: (((x // 6) * 73856093) ^ ((z // 6) * 19349663)) % 7 % 4))
    assert blobs["band"] < 0.5
    assert blobs["top_patch"] < 0.1
