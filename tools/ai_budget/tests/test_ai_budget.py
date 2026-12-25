"""Tests for tools/ai_budget/ai_budget.py (AI_BEHAVIOR_AUDIT_SPEC §6 draw-call calculator)."""
from __future__ import annotations

import json
import sys
from pathlib import Path

import pytest

TOOLS_DIR = Path(__file__).resolve().parents[1]
REPO_ROOT = Path(__file__).resolve().parents[3]
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import ai_budget as ab  # noqa: E402


def test_world_and_ai_spec_arithmetic_checks_clean() -> None:
    findings, summary = ab.run_check(ab.DEFAULT_SPEC, REPO_ROOT)
    assert summary["error_count"] == 0
    assert summary["warning_count"] >= 3  # W01 (80 vs 60), W02 (15-call), W03 (7-call)
    fb = summary["frame_budget"]
    assert fb["world_non_character_total"] + fb["world_character_reserve_total"] + fb["global_headroom"] == 350
    assert summary["data_stats"]["belorgard_residents"] == 18
    assert summary["data_stats"]["road_max_carts"] == 4
    assert summary["data_stats"]["road_max_people"] == 12
    assert any(f.code == "W01" for f in findings)
    assert any(f.code == "W04" for f in findings)  # 20:00 inn has 13 residents > 12 Tier A cap


def test_exact_ai_spec_6_2_tier_a_draw_counts() -> None:
    # AI §6.2 explicit numbers: 12 * 15 = 180, 12 * 7 = 84, 12 * 1 = 12 (main pass)
    s15 = ab.solve_capacity(15, 80, shadow_mult=1.0)
    assert s15.max_tier_a_alone == 5  # 5 * 15 = 75 <= 80; 6 * 15 = 90 > 80
    assert not s15.fits_full_spec_caps

    s7 = ab.solve_capacity(7, 80, shadow_mult=1.0)
    assert s7.max_tier_a_alone == 11  # 11 * 7 = 77 <= 80; 12 * 7 = 84 > 80
    assert not s7.fits_full_spec_caps

    # A caster costs 1 main call + 1 per cascade. With 4 cascades and everybody casting, 60 calls hold 12 people,
    # not the 40 that the old flat 1.5x model promised.
    s1 = ab.solve_capacity(1, 60, shadow_mult=ab.shadow_mult_for_passes(4))
    assert s1.max_total_humanoids_unconstrained == 12
    assert not s1.fits_full_spec_caps
    assert s1.tier_c_capacity == "unlimited (0 draw calls)"
    # With only the 6 nearest casting: 36 main + 6 * 4 shadow = 60 (full 12A + 24B exactly fits the reserve).
    s1_cap = ab.solve_capacity(1, 60, shadow_mult=5.0, shadow_caster_cap=6)
    assert s1_cap.max_total_humanoids_unconstrained == 36
    assert s1_cap.fits_full_spec_caps


def test_shadow_cost_is_one_call_per_casting_mesh_per_cascade() -> None:
    assert ab.shadow_mult_for_passes(0) == 1.0
    assert ab.shadow_mult_for_passes(4) == 5.0
    assert ab.shadow_mult_for_passes(5) == 6.0
    spec = ab.load_json(ab.DEFAULT_SPEC)
    fb = spec["frame_budget"]
    assert fb["shadow_cascades_high"] == 4
    assert fb["shadow_multiplier_default"] == 1 + fb["shadow_passes_default"]
    # One person who casts, nothing else in the scene: 1 main + 4 cascade calls. Never 1.5.
    mode = dict(spec["rig_modes"]["single_draw_g1"], hero_main_calls=0)
    spec["rig_modes"]["one"] = mode
    one = ab.evaluate_scenario(spec, {"id": "one", "label": "one", "hero": 0, "tier_a_humanoids": 1}, "one")
    assert (one.main_calls, one.shadow_calls, one.total_ai_and_hero_calls) == (1, 4, 5)
    worst = ab.evaluate_scenario(spec, {"id": "one", "label": "one", "hero": 0, "tier_a_humanoids": 1}, "one", shadow_passes=5)
    assert worst.total_ai_and_hero_calls == 6
    # Tier B people cast nothing; past the caster cap Tier A people cast nothing either.
    crowd = ab.evaluate_scenario(spec, {"id": "c", "label": "c", "hero": 0, "tier_a_humanoids": 12, "tier_b_humanoids": 24}, "one")
    cap = spec["other_caps"]["shadow_caster_humanoids"]
    assert crowd.main_calls == 36
    assert crowd.shadow_calls == cap * 4
    assert crowd.shadow_calls_if_all_cast == 36 * 4


def test_negative_control_rejects_flat_shadow_multiplier(tmp_path: Path) -> None:
    bad = ab.load_json(ab.DEFAULT_SPEC)
    bad["frame_budget"]["shadow_multiplier_default"] = 1.5
    bad_path = tmp_path / "bad_shadow.json"
    bad_path.write_text(json.dumps(bad), encoding="utf-8")
    findings, summary = ab.run_check(bad_path, REPO_ROOT)
    assert summary["error_count"] >= 1
    assert any(f.severity == "ERROR" and f.code == "B06" for f in findings)


def test_tier_b_multimesh_frees_per_person_budget_for_tier_a() -> None:
    # Under 7-call compaction + Tier B MultiMesh (3 batches) on 80 main-only calls:
    # Fixed batch = 3, remaining = 77 -> floor(77/7) = 11 Tier A + full 24 Tier B
    sol = ab.solve_capacity(7, 80, shadow_mult=1.0, tier_b_multimesh=True, tier_b_multimesh_batches=3)
    assert sol.max_tier_a_alone == 11
    assert sol.max_tier_b_at_spec_cap == 24
    assert sol.fits_d8_fallback_caps
    assert not sol.fits_full_spec_caps  # 3 + 12*7 = 87 > 80

    # With 4 cascades on the 87 hard ceiling and everything casting: (3 + 7n) * 5 <= 87 => 3 + 7n <= 17 => n = 2
    sol_shadow = ab.solve_capacity(7, 87, shadow_mult=5.0, tier_b_multimesh=True, tier_b_multimesh_batches=3)
    assert sol_shadow.max_tier_a_alone == 2
    assert not sol_shadow.fits_d8_fallback_caps


def test_depth_prepass_multiplier_scales_opaque_draws_cleanly() -> None:
    # 1 call/person, 4 cascades (+4 shadow), depth_prepass=2.0 => 6 calls per casting person
    # Inside 60 calls: 10 * 6 = 60 -> 10 people; 11 -> 66 > 60
    sol = ab.solve_capacity(1, 60, shadow_mult=5.0, depth_prepass_mult=2.0)
    assert sol.max_total_humanoids_unconstrained == 10
    assert sol.effective_calls_per_person == pytest.approx(6.0)


def test_scenario_g1_multimesh_fits_saturated_caps_inside_world_reserve() -> None:
    spec = ab.load_json(ab.DEFAULT_SPEC)
    sat = next(s for s in spec["scenarios"] if s["id"] == "spec_caps_saturated")

    res_legacy = ab.evaluate_scenario(spec, sat, "legacy_uncompacted")
    res_compact = ab.evaluate_scenario(spec, sat, "valley_compacted")
    res_g1_mm = ab.evaluate_scenario(spec, sat, "single_draw_g1_multimesh_b")

    assert not res_legacy.within_frame_budget_350
    assert not res_compact.within_frame_budget_350
    # Per-cascade shadows: even 1 call/person + Tier B MultiMesh misses the 60-call reserve at saturated caps
    # (hero + 6 casting people + 1 cart and mule, each drawn again in 4 cascades), though it stays inside 350.
    assert res_g1_mm.shadow_calls == res_g1_mm.shadow_casting_meshes * 4
    assert not res_g1_mm.within_world_reserve_60
    assert res_g1_mm.within_ai_target_80
    assert res_g1_mm.within_frame_budget_350


def test_negative_control_rejects_broken_budget_sum(tmp_path: Path) -> None:
    bad = ab.load_json(ab.DEFAULT_SPEC)
    bad["frame_budget"]["global_headroom"] = 999
    bad_path = tmp_path / "bad_budget.json"
    bad_path.write_text(json.dumps(bad), encoding="utf-8")

    findings, summary = ab.run_check(bad_path, REPO_ROOT)
    assert summary["error_count"] >= 1
    assert any(f.severity == "ERROR" and f.code == "B01" for f in findings)
    assert ab.main(["--spec", str(bad_path), "check"]) == 1


def test_negative_control_rejects_nonzero_tier_c_cost(tmp_path: Path) -> None:
    bad = ab.load_json(ab.DEFAULT_SPEC)
    bad["lod_tiers"]["tier_c"]["draw_calls_per_actor"] = 2
    bad_path = tmp_path / "bad_tierc.json"
    bad_path.write_text(json.dumps(bad), encoding="utf-8")

    findings, summary = ab.run_check(bad_path, REPO_ROOT)
    assert summary["error_count"] >= 1
    assert any(f.severity == "ERROR" and f.code == "B02" for f in findings)


def test_report_generation_is_deterministic_and_matches_committed_docs(tmp_path: Path) -> None:
    rc1 = ab.main(["report", "--out", str(tmp_path / "r1")])
    rc2 = ab.main(["report", "--out", str(tmp_path / "r2")])
    assert rc1 == 0 and rc2 == 0
    assert (tmp_path / "r1" / "BUDGET.md").read_text(encoding="utf-8") == (
        tmp_path / "r2" / "BUDGET.md"
    ).read_text(encoding="utf-8")
    assert (tmp_path / "r1" / "budget.json").read_text(encoding="utf-8") == (
        tmp_path / "r2" / "budget.json"
    ).read_text(encoding="utf-8")

    # Committed docs/ai-budget/ must be current
    assert ab.main(["report", "--out", str(REPO_ROOT / "docs" / "ai-budget"), "--check"]) == 0


def test_solve_cli_json_output(capsys: pytest.CaptureFixture[str]) -> None:
    rc = ab.main(["solve", "--rig-calls", "1", "--budget", "60", "--shadow-passes", "4", "--shadow-casters", "6", "--tier-b-multimesh", "--json"])
    assert rc == 0
    payload = json.loads(capsys.readouterr().out)
    assert payload["rig_calls_per_person"] == 1
    assert payload["fits_full_spec_caps"] is True
    assert payload["max_tier_a_at_spec_cap"] == 12
    assert payload["max_tier_b_at_spec_cap"] == 24
