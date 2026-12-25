"""Tests for gear_clearance.py and perf_budget.py (both evaluate probe JSON written on the PC)."""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import config, load  # noqa: E402

gc = load("gear_clearance")
pb = load("perf_budget")
oc = load("overhaul_common")

SCEN = config()["gear_clearance"]["required_scenarios"]


def gear_probe(rows=(), items=(), craft=0, scenarios=SCEN):
    base = [{"item": "arming_sword", "item_kind": "weapon", "socket": "weapon_r", "scenario": s,
             "bone": "torso", "min_clearance_vox": 3.0, "worst_frame": 0} for s in scenarios]
    return {"rows": base + list(rows), "items": list(items), "craft_meshes": craft}


def row(**kw):
    r = {"item": "arming_sword", "item_kind": "weapon", "socket": "weapon_r", "scenario": "light_swing",
         "bone": "torso", "min_clearance_vox": 0.0, "worst_frame": 3}
    r.update(kw)
    return r


def test_no_probe_is_needs_pc():
    assert gc.run(None, config()).status == oc.NEEDS_PC
    assert gc.run("/nonexistent/x.json", config()).status == oc.NEEDS_PC


def test_clear_probe_passes():
    assert gc.evaluate(gear_probe(), config()).status == oc.PASS


def test_one_voxel_is_allowed_two_is_not():
    assert gc.evaluate(gear_probe([row(min_clearance_vox=-1.0)]), config()).status == oc.PASS
    r = gc.evaluate(gear_probe([row(min_clearance_vox=-2.5)]), config())
    assert r.status == oc.FAIL
    assert r.metrics["deepest_penetration_vox"] == 2.5


def test_shield_into_torso_allows_zero():
    sh = dict(item="kite_shield", item_kind="shield", socket="weapon_l", scenario="block")
    r = gc.evaluate(gear_probe([row(min_clearance_vox=-0.5, **sh)]), config())
    assert r.status == oc.FAIL
    assert "kite_shield into torso" in r.findings[0]


def test_gripping_hand_and_strap_are_exempt():
    rows = [row(bone="hand_r", min_clearance_vox=-6.0),
            row(item="kite_shield", item_kind="shield", socket="weapon_l", bone="lower_arm_l", min_clearance_vox=-4.0)]
    assert gc.evaluate(gear_probe(rows), config()).status == oc.PASS


def test_ungated_bone_is_ignored():
    assert gc.evaluate(gear_probe([row(bone="thigh_l", min_clearance_vox=-5.0)]), config()).status == oc.PASS


def test_missing_scenario_fails():
    r = gc.evaluate(gear_probe(scenarios=SCEN[:-1]), config())
    assert r.status == oc.FAIL
    assert SCEN[-1] in r.metrics["missing_scenarios"]


def test_smooth_gear_and_craft_overlays_fail():
    r = gc.evaluate(gear_probe(items=[{"item": "arming_sword", "item_kind": "weapon", "triangles": 400,
                                        "smooth_share": 0.6}]), config())
    assert r.status == oc.FAIL and r.metrics["smooth_items"] == 1
    assert gc.evaluate(gear_probe(craft=3), config()).status == oc.FAIL
    voxel = [{"item": "arming_sword", "item_kind": "weapon", "triangles": 96, "smooth_share": 0.0}]
    assert gc.evaluate(gear_probe(items=voxel), config()).status == oc.PASS


def test_crisp_facets_pass_soft_or_heavy_ones_fail():
    def item(soft, tris):
        return [{"item": "arming_sword", "item_kind": "weapon", "triangles": tris, "smooth_share": 0.5, "soft_share": soft}]
    assert gc.evaluate(gear_probe(items=item(0.0, 1200)), config()).status == oc.PASS
    assert gc.evaluate(gear_probe(items=item(0.1, 1200)), config()).status == oc.FAIL
    assert gc.evaluate(gear_probe(items=item(0.0, 9000)), config()).status == oc.FAIL


def test_gear_cli(tmp_path):
    p = tmp_path / "g.json"
    p.write_text(json.dumps(gear_probe([row(min_clearance_vox=-3.0)])))
    assert gc.main([str(p)]) == 0
    assert gc.main([str(p), "--strict"]) == 1


def perf_run(draw=300, ms=12.0, n=400, res=(1920, 1080), spike_ms=None):
    s = [{"t": i / 60.0, "draw_calls": draw, "frame_ms": ms, "pose": f"p{i // 100}"} for i in range(n)]
    if spike_ms:
        for i in range(0, n, 20):
            s[i]["frame_ms"] = spike_ms
    return {"scene": "valley", "resolution": list(res), "gpu": "test", "samples": s}


def test_perf_needs_pc_without_probe():
    assert pb.run([], config()).status == oc.NEEDS_PC


def test_perf_within_budget_passes():
    assert pb.evaluate([("a", perf_run())], config()).status == oc.PASS


def test_perf_draw_calls_over_budget_fail():
    r = pb.evaluate([("a", perf_run(draw=420))], config())
    assert r.status == oc.FAIL and r.metrics["max_draw_calls"] == 420


def test_perf_one_percent_low():
    # 5% of frames at 25 ms -> the 99th percentile frame is 25 ms -> 40 FPS 1% low
    r = pb.evaluate([("a", perf_run(spike_ms=25.0))], config())
    assert r.status == oc.FAIL
    assert r.metrics["worst_1pct_low_fps"] == 40.0


def test_perf_rejects_short_or_wrong_resolution_runs():
    assert pb.evaluate([("a", perf_run(n=50))], config()).status == oc.FAIL
    assert pb.evaluate([("a", perf_run(res=(1280, 720)))], config()).status == oc.FAIL
