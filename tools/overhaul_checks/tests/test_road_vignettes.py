"""Tests for road_vignettes.py: spacing along roads outside towns, merges, repeats, static extraction."""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import REPO, config, load, write  # noqa: E402

rv = load("road_vignettes")
oc = load("overhaul_common")


def cfg_no_towns():
    c = config()
    c["road_vignettes"]["exclude_circles"] = []
    return c


def straight_road(length=300.0):
    return {"id": "r", "points": [[0.0, 0.0], [length, 0.0]]}


def layout(xs, types=None, length=300.0, off=5.0):
    types = types or [f"t{i}" for i in range(len(xs))]
    return {"roads": [straight_road(length)],
            "vignettes": [{"id": f"v{i}", "type": t, "x": x, "z": off} for i, (x, t) in enumerate(zip(xs, types))]}


def test_even_spacing_passes():
    r = rv.evaluate(layout([30, 90, 150, 210, 270]), cfg_no_towns())
    assert r.status == oc.PASS, r.findings


def test_long_gap_fails():
    r = rv.evaluate(layout([30, 200, 270]), cfg_no_towns())
    assert r.status == oc.FAIL
    assert any("with no vignette" in f for f in r.findings)


def test_road_start_and_end_count_as_gaps():
    r = rv.evaluate(layout([100, 160, 220]), cfg_no_towns())
    assert r.status == oc.FAIL   # 100 m bare before the first vignette


def test_short_gap_fails():
    r = rv.evaluate(layout([30, 60, 120, 180, 240, 290]), cfg_no_towns())
    assert any("only 30 m apart" in f for f in r.findings)


def test_near_settlement_allows_closer_spacing():
    # World spec 5.2: 25-45 m within 300 m of a settlement edge, 45-75 m in open country.
    c = config()
    c["road_vignettes"]["exclude_circles"] = [{"name": "town", "x": 0.0, "z": 0.0, "r": 20.0}]
    r = rv.evaluate(layout([50, 80, 110, 140, 170, 200, 230, 260, 290]), c)
    assert r.status == oc.PASS, r.findings
    r = rv.evaluate(layout([50, 65, 110, 140, 170, 200, 230, 260, 290]), c)
    assert any("only 15 m apart" in f and "near a settlement" in f for f in r.findings)
    c["road_vignettes"]["near_settlement_m"] = 10.0
    r = rv.evaluate(layout([50, 80, 110, 140, 170, 200, 230, 260, 290]), c)
    assert any("minimum 45 m" in f for f in r.findings)


def test_close_sites_merge_into_one():
    r = rv.evaluate(layout([30, 35, 90, 150, 210, 270]), cfg_no_towns())
    assert r.status == oc.PASS, r.findings


def test_far_from_road_does_not_count():
    r = rv.evaluate(layout([30, 90, 150, 210, 270], off=40.0), cfg_no_towns())
    assert r.status == oc.FAIL


def test_type_repeat_within_150m_fails():
    r = rv.evaluate(layout([30, 90, 150, 210, 270], types=["a", "b", "a", "c", "d"]), cfg_no_towns())
    assert any("same type within" in f for f in r.findings)
    assert r.metrics["type_repeats"] == 1


def test_town_circle_is_excluded():
    c = config()
    c["road_vignettes"]["exclude_circles"] = [{"name": "town", "x": 0.0, "z": 0.0, "r": 100.0}]
    # 100..300 m outside the town: vignettes at 130, 190, 250 keep every gap <= 75 m
    r = rv.evaluate(layout([130, 190, 250]), c)
    assert r.status == oc.PASS, r.findings


def test_ignored_types_do_not_count():
    lay = layout([30, 90, 150, 210, 270], types=["a", "b", "village_center", "c", "d"])
    r = rv.evaluate(lay, cfg_no_towns())
    assert r.status == oc.FAIL


def test_catmull_rom_passes_through_controls():
    pts = rv.catmull_rom([(0.0, 0.0), (10.0, 0.0), (20.0, 5.0)], 8)
    assert tuple(pts[0]) == (0.0, 0.0)
    assert any(abs(p[0] - 10.0) < 1e-9 and abs(p[1]) < 1e-9 for p in pts)
    assert tuple(pts[-1]) == (20.0, 5.0)


def test_layout_file_overrides_static(tmp_path):
    p = tmp_path / "world_layout.json"
    p.write_text(json.dumps({**layout([30, 90, 150, 210, 270]), "exclude_circles": []}))
    r = rv.run(REPO, config(), str(p))
    assert r.status == oc.PASS, r.findings
    assert r.source.startswith("probe:")


def test_static_extraction_from_repo():
    lay = rv.extract_static(REPO, config())
    assert len(lay["roads"]) >= 1
    assert all(len(rd["points"]) >= 2 for rd in lay["roads"])
    assert lay["vignettes"]


def test_static_extraction_fixture(tmp_path):
    c = config()
    write(tmp_path, c["road_vignettes"]["static_source"],
          "const MILL := Vector2(100, 0)\n"
          "var road_defs := [\n\t{\"id\": \"a\", \"pts\": [Vector2(0, 0), Vector2(100, 0), Vector2(200, 0)]},\n]\n"
          "var landmarks = {\n\t\"mill\": Vector3(MILL.x, 0.0, MILL.y),\n\t\"shrine\": g.call(150, 4),\n}\n")
    lay = rv.extract_static(str(tmp_path), c)
    assert [rd["id"] for rd in lay["roads"]] == ["a"]
    assert {(v["id"], v["x"], v["z"]) for v in lay["vignettes"]} == {("mill", 100.0, 0.0), ("shrine", 150.0, 4.0)}


def test_static_extraction_reads_the_grammar_plan(tmp_path):
    c = config()
    write(tmp_path, c["road_vignettes"]["static_source"],
          "var road_defs := [\n\t{\"id\": \"a\", \"pts\": [Vector2(0, 0), Vector2(100, 0), Vector2(200, 0)]},\n]\n"
          "var landmarks = {\n\t\"shrine\": g.call(150, 4),\n}\n")
    write(tmp_path, c["road_vignettes"]["static_plan"],
          json.dumps({"placed": [{"id": "a#0", "type": "roadside_campfire", "x": 60.0, "z": 3.0}]}))
    lay = rv.extract_static(str(tmp_path), c)
    assert {(v["id"], v["type"], v["from"]) for v in lay["vignettes"]} == {
        ("shrine", "shrine", "landmarks"), ("a#0", "roadside_campfire", "plan")}
    assert lay["source"].endswith(c["road_vignettes"]["static_plan"])


def test_static_repo_counts_the_plan():
    lay = rv.extract_static(REPO, config())
    assert any(v["from"] == "plan" for v in lay["vignettes"])


def test_cli_exit_codes(tmp_path):
    p = tmp_path / "l.json"
    p.write_text(json.dumps({**layout([30, 250]), "exclude_circles": []}))
    assert rv.main(["--layout", str(p)]) == 0
    assert rv.main(["--layout", str(p), "--strict"]) == 1
