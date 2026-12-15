#!/usr/bin/env python3
"""AI draw-call and LOD tier budget calculator for RealmGDX.

Implements the AI_BEHAVIOR_AUDIT_SPEC §6 capacity calculator across:
  - 15 draw calls / person  (legacy VoxelRig rigid parts, voxel_rig.gd:59)
  -  7 draw calls / person  (valley material compaction, AI §6.2 fallback #1)
  -  1 draw call  / person  (Gear G-1 single-draw rigid-skinned rig)

Cross-checked against:
  - docs/VOXEL_WORLD_OVERHAUL_SPEC.md §3.6 (350 total = 263 world + 60 character reserve + 27 headroom)
  - docs/AI_BEHAVIOR_AUDIT_SPEC.md §6.1-§6.2 (Tier A <= 12 [D-8: 8], Tier B <= 24, Tier C unlimited; <= 80 AI calls)
  - data/ai/{belorgard_residents,road_traffic,combat_enemies,wildlife}.json and docs/ai-schedules/golden.json

Python 3.11+ standard library only.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

TOOL_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOL_DIR.parents[1]
DEFAULT_SPEC = TOOL_DIR / "budget_spec.json"

RIG_COMPARE_CALLS: tuple[int, ...] = (15, 7, 1)


@dataclass(frozen=True)
class Finding:
    severity: str  # "ERROR" | "WARNING" | "INFO"
    code: str
    message: str


@dataclass(frozen=True)
class CapacitySolution:
    rig_calls_per_person: int
    budget_limit: int
    shadow_mult: float
    shadow_caster_cap: int | None
    depth_prepass_mult: float
    fixed_main_calls: int
    tier_b_multimesh: bool
    tier_b_multimesh_batches: int
    effective_calls_per_person: float
    fixed_effective_calls: int
    remaining_for_humanoids: int
    max_total_humanoids_unconstrained: int
    max_tier_a_alone: int
    max_tier_b_with_full_tier_a: int
    max_tier_a_at_spec_cap: int
    max_tier_b_at_spec_cap: int
    tier_c_capacity: str
    fits_full_spec_caps: bool
    fits_d8_fallback_caps: bool


@dataclass(frozen=True)
class ScenarioResult:
    scenario_id: str
    scenario_label: str
    rig_mode: str
    rig_label: str
    main_calls: int
    shadow_calls: int
    shadow_calls_if_all_cast: int
    shadow_passes: int
    shadow_casting_meshes: int
    total_ai_and_hero_calls: int
    total_frame_calls: int
    world_non_character_calls: int
    within_world_reserve_60: bool
    within_ai_target_80: bool
    within_frame_budget_350: bool
    headroom_vs_350: int
    tier_a_humanoids: int
    tier_b_humanoids: int
    tier_c_humanoids: int


def load_json(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def shadow_mult_for_passes(shadow_passes: int) -> float:
    """Total-over-main multiplier for a mesh that casts a shadow: its main-pass call plus one call per shadow pass.

    A shadow-casting mesh is drawn again in every directional-shadow cascade whose volume it touches (and once more
    for each shadowed local light that reaches it). At 1080p High the sun uses 4 cascades, so a caster next to the
    camera costs up to 1 + 4 = 5 calls, and 1 + 5 = 6 beside a shadowed lantern. The first version of this tool used a
    flat 1.5x (World 3.6: 40 main + 20 shadow), which under-counts a casting mesh by a factor of three or more.
    """
    if shadow_passes < 0:
        raise ValueError("shadow_passes must be >= 0")
    return 1.0 + float(shadow_passes)


def _effective_total(main_calls: int, shadow_mult: float, depth_prepass_mult: float = 1.0) -> int:
    """Convert main-pass draw calls of shadow-casting meshes into total draw calls.

    shadow_mult = 1 + shadow passes per casting mesh (see shadow_mult_for_passes): 1.0 for meshes that cast nothing,
    5.0 for a caster inside all four sun cascades. When depth_prepass_mult > 1.0 the opaque main draws scale by it
    while the shadow draws stay at (shadow_mult - 1.0) * main_calls.
    """
    if main_calls <= 0:
        return 0
    shadow_fraction = max(0.0, shadow_mult - 1.0)
    return int(math.ceil(main_calls * (depth_prepass_mult + shadow_fraction) - 1e-9))


def _people_total(
    n: int,
    rig_calls: int,
    fixed_main: int,
    shadow_mult: float,
    depth_prepass_mult: float,
    shadow_caster_cap: int | None,
) -> int:
    """Total draw calls of `fixed_main` fixed casting calls plus n humanoids, of whom at most the cap cast shadows."""
    shadow_fraction = max(0.0, shadow_mult - 1.0)
    casters = n if shadow_caster_cap is None else min(n, shadow_caster_cap)
    total = (
        fixed_main * (depth_prepass_mult + shadow_fraction)
        + n * rig_calls * depth_prepass_mult
        + casters * rig_calls * shadow_fraction
    )
    return int(math.ceil(total - 1e-9))


def solve_capacity(
    rig_calls: int,
    budget_limit: int,
    *,
    shadow_mult: float = 5.0,
    shadow_caster_cap: int | None = None,
    depth_prepass_mult: float = 1.0,
    fixed_main_calls: int = 0,
    tier_b_multimesh: bool = False,
    tier_b_multimesh_batches: int = 3,
    tier_a_cap: int = 12,
    tier_b_cap: int = 24,
    d8_tier_a_cap: int = 8,
) -> CapacitySolution:
    """Compute exact Tier A / B / C humanoid capacities inside a draw-call budget.

    shadow_mult is 1 + shadow passes per casting mesh (default 5.0: four sun cascades). shadow_caster_cap is the
    number of humanoids allowed to cast a shadow at all (None: every one of them casts).
    """
    if rig_calls <= 0:
        raise ValueError("rig_calls must be >= 1")
    if budget_limit < 0:
        raise ValueError("budget_limit must be >= 0")
    if shadow_mult < 1.0:
        raise ValueError("shadow_mult must be >= 1.0")
    if depth_prepass_mult < 1.0:
        raise ValueError("depth_prepass_mult must be >= 1.0")
    if shadow_caster_cap is not None and shadow_caster_cap < 0:
        raise ValueError("shadow_caster_cap must be >= 0")

    shadow_fraction = max(0.0, shadow_mult - 1.0)
    eff_per_person = rig_calls * (depth_prepass_mult + shadow_fraction)

    # Fixed overhead includes non-AI-humanoid actors (hero, wildlife batches, carts, lanterns)
    # plus Tier B MultiMesh batches when Tier B uses baked-pose MultiMesh instancing.
    batch_main = tier_b_multimesh_batches if tier_b_multimesh else 0
    fixed_all = fixed_main_calls + batch_main
    fixed_eff = _effective_total(fixed_all, shadow_mult, depth_prepass_mult)
    remaining = max(0, budget_limit - fixed_eff)

    def _total(n: int) -> int:
        return _people_total(n, rig_calls, fixed_all, shadow_mult, depth_prepass_mult, shadow_caster_cap)

    # Largest n >= 0 with _total(n) <= budget (the total is monotonic in n).
    lo, hi = 0, max(0, budget_limit // rig_calls + 1)
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if _total(mid) <= budget_limit:
            lo = mid
        else:
            hi = mid - 1
    max_unconstrained = lo if _total(0) <= budget_limit else 0

    if tier_b_multimesh:
        # Tier B rides the fixed MultiMesh batches, so the per-person budget all goes to Tier A.
        max_tier_a_alone = max_unconstrained
        max_tier_a_capped = min(tier_a_cap, max_tier_a_alone)
        max_tier_b_with_full_a = tier_b_cap if fixed_eff <= budget_limit else 0
        max_tier_b_capped = tier_b_cap if fixed_eff <= budget_limit else 0
        fits_full = _total(tier_a_cap) <= budget_limit
        fits_d8 = _total(d8_tier_a_cap) <= budget_limit
    else:
        max_tier_a_alone = max_unconstrained
        max_tier_a_capped = min(tier_a_cap, max_unconstrained)
        max_tier_b_with_full_a = max(0, max_unconstrained - tier_a_cap)
        max_tier_b_capped = min(tier_b_cap, max(0, max_unconstrained - max_tier_a_capped))
        fits_full = max_unconstrained >= (tier_a_cap + tier_b_cap)
        fits_d8 = max_unconstrained >= (d8_tier_a_cap + tier_b_cap)

    return CapacitySolution(
        rig_calls_per_person=rig_calls,
        budget_limit=budget_limit,
        shadow_mult=shadow_mult,
        shadow_caster_cap=shadow_caster_cap,
        depth_prepass_mult=depth_prepass_mult,
        fixed_main_calls=fixed_main_calls,
        tier_b_multimesh=tier_b_multimesh,
        tier_b_multimesh_batches=batch_main,
        effective_calls_per_person=round(eff_per_person, 3),
        fixed_effective_calls=fixed_eff,
        remaining_for_humanoids=remaining,
        max_total_humanoids_unconstrained=max_unconstrained,
        max_tier_a_alone=max_tier_a_alone,
        max_tier_b_with_full_tier_a=max_tier_b_with_full_a,
        max_tier_a_at_spec_cap=max_tier_a_capped,
        max_tier_b_at_spec_cap=max_tier_b_capped,
        tier_c_capacity="unlimited (0 draw calls)",
        fits_full_spec_caps=fits_full,
        fits_d8_fallback_caps=fits_d8,
    )


def evaluate_scenario(
    spec: dict[str, Any],
    scenario: dict[str, Any],
    rig_mode_key: str,
    *,
    shadow_passes: int | None = None,
    depth_prepass_mult: float = 1.0,
) -> ScenarioResult:
    """Compute draw-call usage for one valley scenario under a given rig mode.

    Shadows are counted per casting mesh and per shadow pass. Who casts follows other_caps: the hero, the nearest
    `shadow_caster_humanoids` Tier A people, every wolf, and one cart with its mule. Tier B people, wildlife batches
    and lantern glow cast nothing. `shadow_calls_if_all_cast` shows the cost without that policy.
    """
    fb = spec["frame_budget"]
    other = spec.get("other_caps", {})
    mode = spec["rig_modes"][rig_mode_key]
    passes = int(fb["shadow_passes_default"]) if shadow_passes is None else int(shadow_passes)
    caster_cap = int(other.get("shadow_caster_humanoids", 6))
    cart_casters = int(other.get("shadow_caster_carts", 1))

    hero_main = int(scenario.get("hero", 1)) * int(mode["hero_main_calls"])
    tier_a_n = int(scenario.get("tier_a_humanoids", 0))
    tier_b_n = int(scenario.get("tier_b_humanoids", 0))
    tier_c_n = int(scenario.get("tier_c_humanoids", 0))
    wolves_n = int(scenario.get("wolves", 0))
    carts_n = int(scenario.get("carts", 0))
    wildlife_n = int(scenario.get("wildlife", 0))
    lanterns_n = int(scenario.get("lanterns", 0))

    per_person = int(mode["humanoid_main_calls"])
    tier_a_main = tier_a_n * per_person
    if mode.get("tier_b_multimesh", False):
        tier_b_main = int(mode.get("tier_b_multimesh_batches", 3)) if tier_b_n > 0 else 0
    else:
        tier_b_main = tier_b_n * int(mode["humanoid_tier_b_main_calls"])

    wolves_main = wolves_n * int(mode["wolf_main_calls"])
    per_cart = int(mode["cart_plus_mule_main_calls"])
    if mode.get("carts_batched", False):
        # Every cart shares one MultiMesh and every mule another: the cost does not grow with the number of carts.
        carts_main = per_cart if carts_n > 0 else 0
        carts_cast_main = per_cart if (carts_n > 0 and cart_casters > 0) else 0
    else:
        carts_main = carts_n * per_cart
        carts_cast_main = min(carts_n, cart_casters) * per_cart
    # Wildlife uses MultiMesh batches (capped by wildlife_batched_main_calls when wildlife > 0)
    wildlife_main = int(mode["wildlife_batched_main_calls"]) if wildlife_n > 0 else 0
    lanterns_main = lanterns_n * int(mode["lantern_glow_main_calls"])

    main_calls = hero_main + tier_a_main + tier_b_main + wolves_main + carts_main + wildlife_main + lanterns_main
    casting_main = hero_main + min(tier_a_n, caster_cap) * per_person + wolves_main + carts_cast_main
    all_cast_main = hero_main + tier_a_main + tier_b_main + wolves_main + carts_main
    shadow_calls = casting_main * passes
    main_with_prepass = int(math.ceil(main_calls * depth_prepass_mult - 1e-9))
    total_ai_hero = main_with_prepass + shadow_calls

    world_non_char = int(fb["world_non_character_total"])
    total_frame = world_non_char + total_ai_hero
    frame_limit = int(fb["total_draw_calls"])

    return ScenarioResult(
        scenario_id=str(scenario["id"]),
        scenario_label=str(scenario["label"]),
        rig_mode=rig_mode_key,
        rig_label=str(mode["label"]),
        main_calls=main_with_prepass,
        shadow_calls=shadow_calls,
        shadow_calls_if_all_cast=all_cast_main * passes,
        shadow_passes=passes,
        shadow_casting_meshes=casting_main,
        total_ai_and_hero_calls=total_ai_hero,
        total_frame_calls=total_frame,
        world_non_character_calls=world_non_char,
        within_world_reserve_60=total_ai_hero <= int(fb["world_character_reserve_total"]),
        within_ai_target_80=total_ai_hero <= int(fb["ai_spec_target_total"]),
        within_frame_budget_350=total_frame <= frame_limit,
        headroom_vs_350=frame_limit - total_frame,
        tier_a_humanoids=tier_a_n,
        tier_b_humanoids=tier_b_n,
        tier_c_humanoids=tier_c_n,
    )


def _count_golden_schedule_peaks(repo_root: Path) -> dict[str, dict[str, int]]:
    """Summarize awake/indoor/asleep resident counts from docs/ai-schedules/golden.json if present."""
    golden_path = repo_root / "docs" / "ai-schedules" / "golden.json"
    if not golden_path.is_file():
        return {}
    g = load_json(golden_path)
    out: dict[str, dict[str, int]] = {}
    for hhmm in ("06:00", "12:00", "18:00", "20:00", "00:00"):
        outdoor = 0
        inn = 0
        homes_asleep = 0
        for _rid, days in g.get("residents", {}).items():
            rows = days.get("ordinary", [])
            match = next((r for r in rows if r[0] == hhmm), None)
            if not match:
                continue
            zone, act = match[1], match[2]
            if act == "asleep" or zone == "homes":
                homes_asleep += 1
            elif zone in ("inn_bar", "inn_tables"):
                inn += 1
            else:
                outdoor += 1
        out[hhmm] = {
            "outdoor": outdoor,
            "inn": inn,
            "homes_asleep": homes_asleep,
            "total": outdoor + inn + homes_asleep,
        }
    return out


def run_check(spec_path: Path = DEFAULT_SPEC, repo_root: Path = REPO_ROOT) -> tuple[list[Finding], dict[str, Any]]:
    """Validate budget_spec.json against specs and data/ai/*.json; return findings & computed summary."""
    findings: list[Finding] = []
    if not spec_path.is_file():
        findings.append(Finding("ERROR", "B00", f"budget spec missing: {spec_path}"))
        return findings, {}

    spec = load_json(spec_path)
    fb = spec.get("frame_budget", {})
    tiers = spec.get("lod_tiers", {})
    other = spec.get("other_caps", {})
    modes = spec.get("rig_modes", {})

    # 1. Structural World §3.6 arithmetic checks
    total = int(fb.get("total_draw_calls", 0))
    world_non_char = int(fb.get("world_non_character_total", 0))
    world_non_char_main = int(fb.get("world_non_character_main", 0))
    world_non_char_shadow = int(fb.get("world_non_character_shadow", 0))
    char_reserve = int(fb.get("world_character_reserve_total", 0))
    char_reserve_main = int(fb.get("world_character_reserve_main", 0))
    char_reserve_shadow = int(fb.get("world_character_reserve_shadow", 0))
    headroom = int(fb.get("global_headroom", 0))
    ai_target = int(fb.get("ai_spec_target_total", 0))

    if world_non_char_main + world_non_char_shadow != world_non_char:
        findings.append(Finding(
            "ERROR", "B01",
            f"world_non_character main ({world_non_char_main}) + shadow ({world_non_char_shadow}) != total ({world_non_char})",
        ))
    if char_reserve_main + char_reserve_shadow != char_reserve:
        findings.append(Finding(
            "ERROR", "B01",
            f"world_character_reserve main ({char_reserve_main}) + shadow ({char_reserve_shadow}) != total ({char_reserve})",
        ))
    if world_non_char + char_reserve + headroom != total:
        findings.append(Finding(
            "ERROR", "B01",
            f"World §3.6 sum mismatch: {world_non_char} + {char_reserve} + {headroom} != {total}",
        ))
    # Shadow model: one draw call per casting mesh per shadow pass (never a flat fraction of the main pass).
    cascades = int(fb.get("shadow_cascades_high", 0))
    passes_default = int(fb.get("shadow_passes_default", -1))
    passes_max = int(fb.get("shadow_passes_max", -1))
    if cascades < 1 or passes_default < 1 or passes_default > cascades or passes_max < cascades:
        findings.append(Finding(
            "ERROR", "B06",
            f"shadow model invalid: cascades={cascades}, passes_default={passes_default}, passes_max={passes_max} "
            f"(need 1 <= passes_default <= cascades <= passes_max)",
        ))
        passes_default = max(1, passes_default)
        passes_max = max(passes_default, passes_max)
    if abs(float(fb.get("shadow_multiplier_default", 0.0)) - shadow_mult_for_passes(passes_default)) > 1e-9:
        findings.append(Finding(
            "ERROR", "B06",
            f"shadow_multiplier_default ({fb.get('shadow_multiplier_default')}) must equal 1 + shadow_passes_default "
            f"({shadow_mult_for_passes(passes_default)}): a casting mesh costs one call per shadow pass",
        ))
    if int(other.get("shadow_caster_humanoids", -1)) < 0 or int(other.get("shadow_caster_carts", -1)) < 0:
        findings.append(Finding("ERROR", "B06", "other_caps.shadow_caster_humanoids / shadow_caster_carts missing"))
    if tiers.get("tier_c", {}).get("draw_calls_per_actor") != 0:
        findings.append(Finding("ERROR", "B02", "Tier C must cost 0 draw calls (sim-only)"))

    # Verify required rig modes exist and match AI §6.2 numbers (15, 7, 1)
    expected_calls = {
        "legacy_uncompacted": 15,
        "valley_compacted": 7,
        "valley_compacted_d8": 7,
        "single_draw_g1": 1,
        "crowd_rig_built": 1,
    }
    for key, want_calls in expected_calls.items():
        if key not in modes:
            findings.append(Finding("ERROR", "B03", f"missing required rig_mode '{key}'"))
        elif int(modes[key].get("humanoid_main_calls", -1)) != want_calls:
            findings.append(Finding(
                "ERROR", "B03",
                f"rig_mode '{key}' humanoid_main_calls={modes[key].get('humanoid_main_calls')}, want {want_calls}",
            ))

    # 2. Cross-check real repo data/ai/*.json files (if present under repo_root)
    ai_dir = repo_root / "data" / "ai"
    data_stats: dict[str, Any] = {}
    if ai_dir.is_dir():
        res_file = ai_dir / "belorgard_residents.json"
        if res_file.is_file():
            res_data = load_json(res_file)
            n_res = len(res_data.get("residents", []))
            data_stats["belorgard_residents"] = n_res
            if n_res <= 0:
                findings.append(Finding("ERROR", "B04", "data/ai/belorgard_residents.json has 0 residents"))
        tr_file = ai_dir / "road_traffic.json"
        if tr_file.is_file():
            tr_data = load_json(tr_file)
            spawn = tr_data.get("spawn", {})
            data_stats["road_max_carts"] = spawn.get("max_carts")
            data_stats["road_max_people"] = spawn.get("max_road_people")
            if int(spawn.get("max_carts", -1)) != int(other.get("carts_drawn", -2)):
                findings.append(Finding(
                    "ERROR", "B05",
                    f"carts_drawn ({other.get('carts_drawn')}) != road_traffic.json spawn.max_carts ({spawn.get('max_carts')})",
                ))
            if int(spawn.get("max_road_people", -1)) != int(other.get("road_people_max", -2)):
                findings.append(Finding(
                    "ERROR", "B05",
                    f"road_people_max ({other.get('road_people_max')}) != road_traffic.json spawn.max_road_people ({spawn.get('max_road_people')})",
                ))
        en_file = ai_dir / "combat_enemies.json"
        if en_file.is_file():
            en_data = load_json(en_file)
            enemies = en_data.get("enemies", [])
            data_stats["bandit_types"] = sum(1 for e in enemies if e.get("group") == "bandit" or str(e.get("id", "")).startswith("bandit_"))
            data_stats["wolf_types"] = sum(1 for e in enemies if e.get("group") == "wolf" or str(e.get("id", "")).startswith("wolf_"))

    golden_peaks = _count_golden_schedule_peaks(repo_root)
    if golden_peaks:
        data_stats["golden_schedule_peaks"] = golden_peaks
        inn_20 = golden_peaks.get("20:00", {}).get("inn", 0)
        tier_a_cap = int(tiers["tier_a"]["cap"])
        if inn_20 > tier_a_cap:
            findings.append(Finding(
                "WARNING", "W04",
                f"Sunken Flagon at 20:00 has {inn_20} residents inside (golden.json), exceeding Tier A cap {tier_a_cap} by {inn_20 - tier_a_cap}",
            ))

    # 3. Cross-spec budget findings (warnings/info — the real engineering insights!)
    hard_ceiling = total - world_non_char  # 350 - 263 = 87
    if ai_target > char_reserve:
        findings.append(Finding(
            "WARNING", "W01",
            f"AI spec 6.2 target ({ai_target} calls) exceeds World spec 3.6 character reserve ({char_reserve} calls) by {ai_target - char_reserve}, "
            f"consuming {ai_target - char_reserve}/{headroom} of global headroom (hard ceiling before 350 is {hard_ceiling})",
        ))

    # Check exact AI §6.2 arithmetic claims (12 * 15 = 180, 12 * 7 = 84)
    tier_a_cap = int(tiers["tier_a"]["cap"])
    tier_b_cap = int(tiers["tier_b"]["cap"])
    d8_cap = int(tiers["tier_a"]["fallback_cap_d8"])
    legacy_12 = tier_a_cap * 15
    compact_12 = tier_a_cap * 7
    g1_12 = tier_a_cap * 1
    findings.append(Finding(
        "INFO", "I01",
        f"Tier A alone (main pass, {tier_a_cap} humanoids): 15-call={legacy_12}, 7-call={compact_12}, 1-call G-1={g1_12}",
    ))

    # Capacity matrix for 15, 7, 1 draw calls/person under three pass models:
    #   main only; every humanoid casts through all default passes; only the capped nearest ones cast.
    caster_cap = int(other.get("shadow_caster_humanoids", 6))
    sm_default = shadow_mult_for_passes(passes_default)
    capacity_rows: list[dict[str, Any]] = []
    for rig_calls in RIG_COMPARE_CALLS:
        for pass_model, shadow_mult, cap in (
            ("main_only", 1.0, None),
            ("all_cast", sm_default, None),
            ("capped_casters", sm_default, caster_cap),
        ):
            for tier_b_mm in (False, True):
                for budget_name, limit in (
                    ("world_reserve_60", char_reserve),
                    ("ai_target_80", ai_target),
                    ("hard_ceiling_87", hard_ceiling),
                ):
                    sol = solve_capacity(
                        rig_calls,
                        limit,
                        shadow_mult=shadow_mult,
                        shadow_caster_cap=cap,
                        fixed_main_calls=0,
                        tier_b_multimesh=tier_b_mm,
                        tier_b_multimesh_batches=3 if rig_calls >= 7 else 2,
                        tier_a_cap=tier_a_cap,
                        tier_b_cap=tier_b_cap,
                        d8_tier_a_cap=d8_cap,
                    )
                    row = asdict(sol)
                    row["budget_name"] = budget_name
                    row["pass_model"] = pass_model
                    capacity_rows.append(row)

    # Check saturated scenario under each rig mode
    scenario_results: list[ScenarioResult] = []
    for sc in spec.get("scenarios", []):
        for mode_key in modes:
            scenario_results.append(evaluate_scenario(spec, sc, mode_key))

    # Highlight key engineering findings on the 3 rig modes
    sat_legacy = next(r for r in scenario_results if r.scenario_id == "spec_caps_saturated" and r.rig_mode == "legacy_uncompacted")
    sat_compact = next(r for r in scenario_results if r.scenario_id == "spec_caps_saturated" and r.rig_mode == "valley_compacted")
    sat_d8 = next(r for r in scenario_results if r.scenario_id == "fallback_d8_saturated" and r.rig_mode == "valley_compacted_d8")
    sat_g1 = next(r for r in scenario_results if r.scenario_id == "spec_caps_saturated" and r.rig_mode == "single_draw_g1")
    sat_g1_mm = next(r for r in scenario_results if r.scenario_id == "spec_caps_saturated" and r.rig_mode == "single_draw_g1_multimesh_b")

    if not sat_legacy.within_frame_budget_350:
        findings.append(Finding(
            "WARNING", "W02",
            f"Legacy 15-call rig blows the 350 budget at saturated caps: AI+hero={sat_legacy.total_ai_and_hero_calls} "
            f"(frame={sat_legacy.total_frame_calls}, over by {-sat_legacy.headroom_vs_350})",
        ))
    if not sat_compact.within_frame_budget_350:
        findings.append(Finding(
            "WARNING", "W03",
            f"Valley 7-call compaction without Tier B MultiMesh still exceeds 350 at saturated caps: "
            f"AI+hero={sat_compact.total_ai_and_hero_calls} (frame={sat_compact.total_frame_calls}, over by {-sat_compact.headroom_vs_350})",
        ))
    if not sat_d8.within_frame_budget_350:
        findings.append(Finding(
            "WARNING", "W05",
            f"Fallback D-8 (7-call Tier A=8 + Tier B MultiMesh) with all 4 carts + 30 wildlife + 2 lanterns + hero = "
            f"{sat_d8.total_ai_and_hero_calls} calls (frame={sat_d8.total_frame_calls}, exceeds 350 by {-sat_d8.headroom_vs_350} with {passes_default} shadow passes on {sat_d8.shadow_casting_meshes} casting meshes)",
        ))
    findings.append(Finding(
        "INFO", "I02",
        f"Gear G-1 (1 call/person) saturated caps: AI+hero={sat_g1.total_ai_and_hero_calls} "
        f"(frame={sat_g1.total_frame_calls}/350, headroom={sat_g1.headroom_vs_350}); "
        f"G-1 + Tier B MultiMesh: AI+hero={sat_g1_mm.total_ai_and_hero_calls} "
        f"(frame={sat_g1_mm.total_frame_calls}/350, headroom={sat_g1_mm.headroom_vs_350}, fits World spec 3.6 60-call reserve: {sat_g1_mm.within_world_reserve_60})",
    ))

    # The shadow pass is where the first model was wrong: say so with numbers.
    sat_built = next(r for r in scenario_results if r.scenario_id == "spec_caps_saturated" and r.rig_mode == "crowd_rig_built")
    noon_built = next(r for r in scenario_results if r.scenario_id == "belorgard_noon" and r.rig_mode == "crowd_rig_built")
    old_flat = int(math.ceil((sat_g1.main_calls) * 1.5 - 1e-9))
    hero_built = int(modes["crowd_rig_built"]["hero_main_calls"])
    findings.append(Finding(
        "WARNING", "W06",
        f"Shadow cost is per cascade: at 1 call/person the saturated caps cost {sat_g1.main_calls} main + "
        f"{sat_g1.shadow_calls_if_all_cast} shadow = {sat_g1.main_calls + sat_g1.shadow_calls_if_all_cast} if every mesh casts through "
        f"{passes_default} passes (the flat 1.5x model said {old_flat}); the 60-call reserve only holds with a caster cap "
        f"({caster_cap} humanoids + hero + 1 cart: {sat_g1.shadow_calls} shadow calls, total {sat_g1.total_ai_and_hero_calls})",
    ))
    if not sat_built.within_world_reserve_60:
        findings.append(Finding(
            "WARNING", "W07",
            f"As built (CrowdRig people, {modes['crowd_rig_built']['hero_main_calls']}-call hero rig), saturated caps cost "
            f"{sat_built.total_ai_and_hero_calls} (main {sat_built.main_calls} + shadow {sat_built.shadow_calls}): over the 60-call reserve by "
            f"{sat_built.total_ai_and_hero_calls - 60}; the hero's own rig is {int(modes['crowd_rig_built']['hero_main_calls']) * (1 + passes_default)} of it",
        ))
    findings.append(Finding(
        "INFO", "I03",
        f"As built, Belorgard market peak (12:00): main {noon_built.main_calls} + shadow {noon_built.shadow_calls} = "
        f"{noon_built.total_ai_and_hero_calls} AI+hero calls ({noon_built.shadow_casting_meshes} casting meshes x {noon_built.shadow_passes} passes); "
        f"worst case with {passes_max} passes: {noon_built.main_calls + noon_built.shadow_casting_meshes * passes_max}. "
        f"The hero's rig alone is {hero_built * (1 + passes_default)} of that; AI characters alone: "
        f"{noon_built.total_ai_and_hero_calls - hero_built * (1 + passes_default)}",
    ))
    measured = spec.get("measured", {})
    if measured:
        findings.append(Finding(
            "INFO", "I04",
            f"Measured in the real valley ({measured.get('where', '?')}): {measured.get('summary', '?')}",
        ))

    summary = {
        "schema": "realm-ai-budget-report/1",
        "frame_budget": fb,
        "lod_tiers": tiers,
        "other_caps": other,
        "data_stats": data_stats,
        "measured": spec.get("measured", {}),
        "rig_mode_labels": {k: v.get("label", k) for k, v in modes.items()},
        "capacity_matrix": capacity_rows,
        "scenarios": [asdict(r) for r in scenario_results],
        "findings": [asdict(f) for f in findings],
        "error_count": sum(1 for f in findings if f.severity == "ERROR"),
        "warning_count": sum(1 for f in findings if f.severity == "WARNING"),
        "info_count": sum(1 for f in findings if f.severity == "INFO"),
    }
    return findings, summary


def render_markdown(summary: dict[str, Any]) -> str:
    """Render deterministic Markdown report for docs/ai-budget/BUDGET.md."""
    fb = summary["frame_budget"]
    total = fb["total_draw_calls"]
    world_non = fb["world_non_character_total"]
    reserve = fb["world_character_reserve_total"]
    headroom = fb["global_headroom"]
    ai_target = fb["ai_spec_target_total"]
    hard_ceil = total - world_non
    sm = fb["shadow_multiplier_default"]
    passes = int(fb["shadow_passes_default"])
    passes_max = int(fb["shadow_passes_max"])
    caster_cap = int(summary["other_caps"]["shadow_caster_humanoids"])

    lines: list[str] = [
        "# AI Draw-Call & LOD Tier Budget Calculator",
        "",
        "Generated by `python3 -I -B tools/ai_budget/ai_budget.py report --out docs/ai-budget`.",
        "Sources: `docs/AI_BEHAVIOR_AUDIT_SPEC.md` §6, `docs/VOXEL_WORLD_OVERHAUL_SPEC.md` §3.6, "
        "`docs/OVERHAUL_PREWORK.md`, and `data/ai/*.json`.",
        "",
        "## 1. Frame Budget Envelopes (1080p High, 350 Total Draw Calls)",
        "",
        "| Budget Envelope | Limit (calls) | Notes |",
        "|---|---:|---|",
        f"| Total frame target (`OVERHAUL_PREWORK.md`) | {total} | 60 FPS 1% lows at 1080p High |",
        f"| Non-character world subtotal (`World §3.6`) | {world_non} | {fb['world_non_character_main']} main + {fb['world_non_character_shadow']} shadow (terrain, town, foliage, vignettes, UI, FX) |",
        f"| **World §3.6 character/mount/cart reserve** | **{reserve}** | {fb['world_character_reserve_main']} main + {fb['world_character_reserve_shadow']} shadow as written in World §3.6 (a 0.5 shadow call per main call, which no real caster costs: see §1a); preserves full {headroom}-call global headroom |",
        f"| **AI §6.2 target budget** | **{ai_target}** | Consumes {ai_target - reserve} of the {headroom}-call global headroom ({hard_ceil - ai_target} left) |",
        f"| **Hard ceiling before 350** | **{hard_ceil}** | {total} − {world_non}; zero global headroom remaining |",
        "",
        "## 1a. Shadow Model: One Call per Casting Mesh per Cascade",
        "",
        f"A mesh that casts a shadow is drawn once in the main pass and once more in every shadow pass that covers it. At 1080p High the sun has "
        f"**{fb['shadow_cascades_high']} cascades**, so a caster costs up to **1 + {passes} = {1 + passes} calls**, and **{1 + passes_max}** beside a shadowed local light. "
        "The first version of this tool multiplied the main pass by a flat 1.5; that under-counts every casting mesh by three calls or more. "
        "A mesh with shadow casting off costs exactly 1.",
        "",
        "| Mesh | Main | Shadow passes | Total |",
        "|---|---:|---:|---:|",
        "| Casts no shadow (Tier B person, rabbit and bird batches, props, lantern glow) | 1 | 0 | 1 |",
        f"| Casts, default ({passes} sun cascades) | 1 | {passes} | {1 + passes} |",
        f"| Casts, worst case ({passes_max} passes) | 1 | {passes_max} | {1 + passes_max} |",
        "| Old flat model (wrong) | 1 | 0.5 | 1.5 |",
        "",
        f"The budget therefore limits **who casts**: the hero, the nearest **{caster_cap}** Tier A people, combat enemies, and "
        f"**{summary['other_caps']['shadow_caster_carts']}** cart with its mule. Everything else is drawn without a shadow.",
        "",
        "## 2. Humanoid Headcount Capacity by Rig Mode (Tiers A, B, and C)",
        "",
        "Tier C (beyond 120 m, indoors, or asleep) costs **0 draw calls** and is always **unlimited** (sim-only).",
        "The table below shows pure humanoid capacity (`fixed_main_calls = 0`, before subtracting the player hero, carts, wildlife batches, and night lanterns).",
        "",
        "| Rig (calls/person) | Pass Model | Tier B Mode | World Reserve (60) | AI Target (80) | Hard Ceiling (87) | Spec Caps (12A + 24B) |",
        "|---:|---|---|---:|---:|---:|---|",
    ]

    cap_by_key: dict[tuple[int, str, bool, str], dict[str, Any]] = {}
    for row in summary["capacity_matrix"]:
        key = (row["rig_calls_per_person"], row["pass_model"], row["tier_b_multimesh"], row["budget_name"])
        cap_by_key[key] = row

    for rig_calls in RIG_COMPARE_CALLS:
        for pass_model, pass_label in (
            ("main_only", "Main only (nobody casts)"),
            ("all_cast", f"Everyone casts ({sm:.0f}× = 1 + {passes} cascades)"),
            ("capped_casters", f"Nearest {caster_cap} cast ({passes} cascades)"),
        ):
            for mm_flag, tb_label in ((False, "Individual rigs"), (True, "Baked MultiMesh")):
                r60 = cap_by_key[(rig_calls, pass_model, mm_flag, "world_reserve_60")]
                r80 = cap_by_key[(rig_calls, pass_model, mm_flag, "ai_target_80")]
                r87 = cap_by_key[(rig_calls, pass_model, mm_flag, "hard_ceiling_87")]

                def _fmt(r: dict[str, Any]) -> str:
                    if mm_flag:
                        return f"{r['max_tier_a_alone']} A + 24 B"
                    return f"{r['max_total_humanoids_unconstrained']} ({r['max_tier_a_at_spec_cap']}A + {r['max_tier_b_at_spec_cap']}B)"

                fits_str = (
                    "Fits 60" if r60["fits_full_spec_caps"]
                    else "Fits 80" if r80["fits_full_spec_caps"]
                    else "Fits 87" if r87["fits_full_spec_caps"]
                    else "OVER"
                )
                lines.append(
                    f"| {rig_calls} | {pass_label} | {tb_label} | {_fmt(r60)} | {_fmt(r80)} | {_fmt(r87)} | {fits_str} |"
                )

    sat_g1_mm_row = next(
        r for r in summary["scenarios"]
        if r["scenario_id"] == "spec_caps_saturated" and r["rig_mode"] == "single_draw_g1_multimesh_b"
    )
    def _sat(mode_key: str) -> dict[str, Any]:
        return next(
            r for r in summary["scenarios"] if r["scenario_id"] == "spec_caps_saturated" and r["rig_mode"] == mode_key
        )

    sat15, sat7, sat1, sat_built = _sat("legacy_uncompacted"), _sat("valley_compacted"), _sat("single_draw_g1"), _sat("crowd_rig_built")
    lines.extend([
        "",
        "### Key Takeaway on the Rig Modes",
        f"- **15 calls/person (legacy `VoxelRig`):** 12 Tier A people cost **180 main calls** before any shadow; each one that casts adds **{15 * passes}** more. Saturated caps: **{sat15['total_ai_and_hero_calls']}** calls.",
        f"- **7 calls/person (valley compaction):** 12 Tier A people cost **84 main calls**; each caster adds **{7 * passes}**. Saturated caps: **{sat7['total_ai_and_hero_calls']}** calls.",
        f"- **1 call/person (single skinned mesh):** 12 Tier A + 24 Tier B = **36 main calls**. If all 36 cast through {passes} cascades that is **{36 * (1 + passes)}** calls, three times the 60-call reserve; the flat 1.5× model claimed 54. "
        f"With the caster cap the saturated scene costs **{sat1['total_ai_and_hero_calls']}** (main {sat1['main_calls']} + shadow {sat1['shadow_calls']}); with Tier B as MultiMesh **{sat_g1_mm_row['total_ai_and_hero_calls']}**.",
        f"- **As built (`CrowdRig` people, the hero still on the Gear rig):** saturated caps cost **{sat_built['total_ai_and_hero_calls']}** (main {sat_built['main_calls']} + shadow {sat_built['shadow_calls']}). "
        "The hero's own rig is the largest single item; a single-draw hero rig is a Gear request.",
        "",
        f"## 3. Valley Scenarios (Main + {passes} Shadow Passes on the Casting Meshes, Plus 263 Non-Character World Calls)",
        "",
        "| Scenario | Legacy (15) | Compact (7) | Fallback D-8 (7 + B MM) | Gear G-1 (1) | G-1 + B MM | As built (CrowdRig) |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ])

    by_sc: dict[str, dict[str, dict[str, Any]]] = {}
    sc_order: list[tuple[str, str]] = []
    for row in summary["scenarios"]:
        sid = row["scenario_id"]
        if sid not in by_sc:
            by_sc[sid] = {}
            sc_order.append((sid, row["scenario_label"]))
        by_sc[sid][row["rig_mode"]] = row

    def _cell(r: dict[str, Any]) -> str:
        badge = "OK(60)" if r["within_world_reserve_60"] else (
            "OK(80)" if r["within_ai_target_80"] else (
                "TIGHT" if r["within_frame_budget_350"] else "OVER"
            )
        )
        return f"{r['total_ai_and_hero_calls']} / {r['total_frame_calls']} ({badge})"

    mode_cols = (
        "legacy_uncompacted",
        "valley_compacted",
        "valley_compacted_d8",
        "single_draw_g1",
        "single_draw_g1_multimesh_b",
        "crowd_rig_built",
    )
    for sid, label in sc_order:
        cells = [_cell(by_sc[sid][m]) for m in mode_cols]
        lines.append(f"| {label} | " + " | ".join(cells) + " |")

    lines.append("")
    lines.append("*(Cell format: `AI+hero calls / total frame calls (status)` where `OK(60)` <= World reserve 60, `OK(80)` <= AI cap 80, `TIGHT` <= 350, `OVER` > 350.)*")
    lines.append("")
    lines.extend([
        "### As Built: Main and Shadow Split per Scenario",
        "",
        "| Scenario | Main | Casting meshes | Shadow calls | Total | Shadow if every mesh cast |",
        "|---|---:|---:|---:|---:|---:|",
    ])
    for sid, label in sc_order:
        r = by_sc[sid]["crowd_rig_built"]
        lines.append(
            f"| {label} | {r['main_calls']} | {r['shadow_casting_meshes']} | {r['shadow_calls']} | "
            f"{r['total_ai_and_hero_calls']} | {r['shadow_calls_if_all_cast']} |"
        )
    lines.append("")
    measured = summary.get("measured", {})
    if measured:
        lines.extend([
            "### Measured in the Real Game",
            "",
            f"{measured.get('where', '')}",
            "",
            "| Measurement | Draw calls |",
            "|---|---:|",
        ])
        for row in measured.get("rows", []):
            lines.append(f"| {row[0]} | {row[1]} |")
        lines.extend(["", str(measured.get("summary", "")), ""])

    # Golden schedule cross-check table
    peaks = summary.get("data_stats", {}).get("golden_schedule_peaks", {})
    if peaks:
        lines.extend([
            "## 4. Belorgard Schedule Population Cross-Check (`docs/ai-schedules/golden.json`)",
            "",
            "| Time | Outdoors (Tier A/B) | Sunken Flagon Inn | Homes / Asleep (Tier C) | Total |",
            "|---|---:|---:|---:|---:|",
        ])
        for hhmm in ("06:00", "12:00", "18:00", "20:00", "00:00"):
            if hhmm in peaks:
                p = peaks[hhmm]
                lines.append(f"| {hhmm} | {p['outdoor']} | {p['inn']} | {p['homes_asleep']} | {p['total']} |")
        lines.append("")

    lines.extend([
        "## 5. Findings & Live-Play Calibration Notes",
        "",
    ])
    for f in summary["findings"]:
        lines.append(f"- **{f['severity']} {f['code']}:** {f['message']}")
    lines.extend([
        "",
        "### Live-Play Counter Calibration (`OVERHAUL_PREWORK.md`)",
        "1. Measure `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` in F3 with 0 NPCs vs 10 NPCs to confirm the actual per-rig delta and whether Forward+ depth prepass doubles opaque counts (`--depth-prepass-mult 2.0`).",
        "2. If depth prepass doubles opaque calls in F3, re-run `solve --rig-calls 1 --budget 60 --shadow-passes 4 --shadow-casters 6 --depth-prepass-mult 2.0 --tier-b-multimesh` and adjust World §3.6's 350 ceiling or Tier A cap accordingly.",
        "",
    ])
    return "\n".join(lines)


def _cmd_check(args: argparse.Namespace) -> int:
    findings, summary = run_check(Path(args.spec), Path(args.root))
    for f in findings:
        print(f"{f.severity:<7} {f.code} {f.message}")
    print(
        f"ai_budget: {summary.get('error_count', 0)} errors, "
        f"{summary.get('warning_count', 0)} warnings, "
        f"{summary.get('info_count', 0)} info"
    )
    if args.strict_warnings and summary.get("warning_count", 0) > 0:
        return 1
    return 1 if summary.get("error_count", 0) > 0 else 0


def _cmd_report(args: argparse.Namespace) -> int:
    findings, summary = run_check(Path(args.spec), Path(args.root))
    if summary.get("error_count", 0) > 0:
        for f in findings:
            if f.severity == "ERROR":
                print(f"ERROR {f.code}: {f.message}", file=sys.stderr)
        return 1

    out_dir = Path(args.out)
    md_text = render_markdown(summary)
    json_text = json.dumps(summary, indent=2, sort_keys=False) + "\n"

    if args.check:
        md_path = out_dir / "BUDGET.md"
        js_path = out_dir / "budget.json"
        stale = []
        if not md_path.is_file() or md_path.read_text(encoding="utf-8") != md_text:
            stale.append(str(md_path))
        if not js_path.is_file() or js_path.read_text(encoding="utf-8") != json_text:
            stale.append(str(js_path))
        if stale:
            print(f"STALE: {', '.join(stale)} (regenerate with report --out {out_dir})", file=sys.stderr)
            return 1
        print(f"OK: {md_path} and {js_path} are current")
        return 0

    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "BUDGET.md").write_text(md_text, encoding="utf-8", newline="\n")
    (out_dir / "budget.json").write_text(json_text, encoding="utf-8", newline="\n")
    print(f"wrote {out_dir / 'BUDGET.md'} and {out_dir / 'budget.json'}")
    return 0


def _cmd_solve(args: argparse.Namespace) -> int:
    shadow_mult = args.shadow_mult if args.shadow_mult is not None else shadow_mult_for_passes(args.shadow_passes)
    sol = solve_capacity(
        rig_calls=args.rig_calls,
        budget_limit=args.budget,
        shadow_mult=shadow_mult,
        shadow_caster_cap=args.shadow_casters,
        depth_prepass_mult=args.depth_prepass_mult,
        fixed_main_calls=args.fixed_calls,
        tier_b_multimesh=args.tier_b_multimesh,
        tier_b_multimesh_batches=args.tier_b_batches,
        tier_a_cap=args.tier_a_cap,
        tier_b_cap=args.tier_b_cap,
    )
    if args.json:
        print(json.dumps(asdict(sol), indent=2))
        return 0

    print(
        f"rig={sol.rig_calls_per_person} calls/person | budget={sol.budget_limit} | "
        f"shadow_mult={sol.shadow_mult} | shadow_casters={sol.shadow_caster_cap} | prepass_mult={sol.depth_prepass_mult} | "
        f"fixed_main={sol.fixed_main_calls} | tier_b_multimesh={sol.tier_b_multimesh}"
    )
    print(
        f"  effective/person = {sol.effective_calls_per_person:.2f} | "
        f"fixed_effective = {sol.fixed_effective_calls} | "
        f"remaining = {sol.remaining_for_humanoids}"
    )
    print(
        f"  max Tier A alone = {sol.max_tier_a_alone} (capped {sol.max_tier_a_at_spec_cap}/{args.tier_a_cap}) | "
        f"Tier B at cap = {sol.max_tier_b_at_spec_cap}/{args.tier_b_cap} | "
        f"Tier C = {sol.tier_c_capacity}"
    )
    print(
        f"  fits full spec (12A+24B) = {sol.fits_full_spec_caps} | "
        f"fits D-8 fallback (8A+24B) = {sol.fits_d8_fallback_caps}"
    )
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="RealmGDX AI draw-call and LOD tier budget calculator")
    p.add_argument("--spec", default=str(DEFAULT_SPEC), help="Path to budget_spec.json")
    p.add_argument("--root", default=str(REPO_ROOT), help="Path to repository root")
    sub = p.add_subparsers(dest="cmd", required=True)

    p_check = sub.add_parser("check", help="Validate budget spec and cross-check data/ai/*.json")
    p_check.add_argument("--strict-warnings", action="store_true", help="Exit 1 on warnings too")
    p_check.set_defaults(func=_cmd_check)

    p_rep = sub.add_parser("report", help="Generate (or --check) BUDGET.md and budget.json")
    p_rep.add_argument("--out", default=str(REPO_ROOT / "docs" / "ai-budget"), help="Output directory")
    p_rep.add_argument("--check", action="store_true", help="Verify committed report files match without writing")
    p_rep.set_defaults(func=_cmd_report)

    p_solve = sub.add_parser("solve", help="Solve max Tier A / B / C headcounts for a rig and budget")
    p_solve.add_argument("--rig-calls", type=int, required=True, help="Main-pass draw calls per humanoid (15, 7, or 1)")
    p_solve.add_argument("--budget", type=int, default=60, help="Draw-call budget envelope (60, 80, or 87)")
    p_solve.add_argument("--shadow-passes", type=int, default=4, help="Shadow passes per casting mesh (0 none, 4 sun cascades on High, 5 beside a shadowed light)")
    p_solve.add_argument("--shadow-casters", type=int, default=None, help="How many humanoids may cast a shadow (default: all of them)")
    p_solve.add_argument("--shadow-mult", type=float, default=None, help="Override: total-over-main multiplier for a casting mesh (1 + shadow passes)")
    p_solve.add_argument("--depth-prepass-mult", type=float, default=1.0, help="Opaque depth-prepass multiplier (1.0 or 2.0)")
    p_solve.add_argument("--fixed-calls", type=int, default=0, help="Fixed main-pass calls (hero, carts, wildlife, lanterns)")
    p_solve.add_argument("--tier-b-multimesh", action="store_true", help="Model Tier B humanoids as baked-pose MultiMesh")
    p_solve.add_argument("--tier-b-batches", type=int, default=3, help="MultiMesh draw batches for Tier B when enabled")
    p_solve.add_argument("--tier-a-cap", type=int, default=12, help="Tier A humanoid cap (spec default 12)")
    p_solve.add_argument("--tier-b-cap", type=int, default=24, help="Tier B humanoid cap (spec default 24)")
    p_solve.add_argument("--json", action="store_true", help="Emit JSON solution")
    p_solve.set_defaults(func=_cmd_solve)

    return p


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    raise SystemExit(main())
