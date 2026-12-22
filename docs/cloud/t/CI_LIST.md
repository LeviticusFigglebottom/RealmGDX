# The headless CI list on Linux (cloud T, 2026-12-21/22)

Linux, Godot 4.8-beta5 headless, 4 vCPU shared with up to four other headless jobs. `run_godot_headless_ci.sh --profile
full` (210 suites parsed from the .ps1, 189 min of test time on a loaded machine), plus `data_tools_ci.sh`,
`overhaul_checks_ci.sh`, `chronicle_ci.sh`.

## Baseline run on `origin/claude/trial-stage3` `c416fbbc`: 193/210, 17 red

| Suite | Cause | Fix (branch `claude/cloud-t-ci` unless named) |
| --- | --- | --- |
| `test_living_clock_valley` V3 | **Game bug:** `ValleySession.advance_world_days` passed the Chronicle to `M13Session.advance_ticks`, which ran it a second time: every in-scene midnight skipped a whole Chronicle day; a 3-day deed or journey took 6 (with an M13 slot joined, i.e. always in the valley). | `valley_session.gd` one line; new `test_world_days_follow` (planted fault WD4). |
| `test_panel_models`, `test_all_31_models_multi_theme_and_l10n`, `test_full_production_slice_skeleton_e2e` | **Game bug (C21):** war decree cards showed `[missing:directive.kind.declare_war:<id>]`: string keys built from ids with the town in them. | Parametrised keys `directive.kind.declare_war(_on)`; desk rows carry realm and town (`civic_cards_model.gd` `directive_cards()`, PC lane). |
| `test_l10n_locale_pack_override` L04 | Stale pin: 5 decree cards (before C21). | Counts the 6 kinds. |
| `test_combat_sys` (12 + SCRIPT ERROR) | Stale pins: sword costs/timings before the 2026-12-17 combat-feel retune of `profiles.json`. | Reads costs, timings and rhythm from data; every rule kept (123/123). |
| `test_ws8c_barrow_fire_save` F6 | Stale premise: site dungeons share the `DUNG` chunk since aa6f820a (12-19). | The "old save" leaves out both subsystems. |
| `test_ws5b_people_save` Crime page | Stale baseline: "before" taken without the purse reconcile the save itself runs. | Reconcile first, as the save does. |
| `test_prop_collision` | **Placement bug:** the hand cart (46116173, 12-17) blocked the walk to the guild waystone. | Cart moved 1.5 m (`valley_site_plan.gd`), `claude/cloud-t-ci2`. |
| `test_waystone_stones` OPEN | Test pressed interact facing away; a shut stall (46e4ab76) is now the facing candidate. | Test faces the stone (game unchanged), ci2. |
| `test_ws9_census_valley` | Budget: two skeleton looks (68cd5a9c) need two crowd meshes (+1 geometry, +1 surface). | Budget 27->28 / 29->30 with reason, ci2. **PC perf lane to confirm.** |
| `test_ws9_census_hamlet` | Floor: activity stations 4 m from the post (bfed5e86) shortened the bunting (428 parts, still one mesh). | Floor 450->420 with reason, ci2. **PC to judge the bunting.** |
| `test_valley_load_stress_long` hammer | Test signature counted vertices from `pf["mesh"]`, which a prefab read whole from `craftpf_*.bin` does not carry (0 vertices); when those files went (round ~20) the rounds fell back to the volume cache and the signature changed. Fresh, volume-cached and prefab-cached buildings were checked identical per key (tangents dropped by the cache; no shader reads them). | Path-independent `VoxelCraftJob.prefab_digest`; new `test_craft_cache_roundtrip` 19/19 with planted faults; long stress 6/6 (`claude/cloud-t-ci3`). |
| `test_crime_chain` (4) | Inn layout: the carter at the bar hears the theft; the rumour reaches only Rusk. Already on PC_HANDOFF's known list. | Left to the PC (inn scene lane). |
| `test_first_ten_minutes` TM04 | Gallows line of sight from the door. Already known. | Left to the PC (world look lane). |
| `test_ai_round_three` R3-PERF-02 | p95 5.4-5.7 ms vs the 4 ms budget, also on a quiet machine (load ~1): the budget was set on the PC; this cloud vCPU is slower. **Platform limit**, not loosened. | Judge on the PC. |
| `test_door_parking` DP04 | Deterministic (same numbers twice): the clock terms hold (1083 - 1 elapsed = 1082); the failing term is the player 0.49 m from the threshold spawn (gate 0.3 m) on re-entering a parked inn. | Inn scene spawn: PC lane. |

## Merge gate run (`claude/cloud-t-merge`, parts 1-5 together)

209 of 210 suites ran before the session's worker restarted (the last two re-run by hand). New reds against the
baseline: `test_config_chronicle_reach` (modkit called `String()` on a list domain; fixed `784d7ac1`) and
`test_valley_site_dungeon_mount` SM8, a **flaky** check: it gated the valley-wide orphan monitor across one frame of
the live valley (its baseline swung 28..390 between runs; the same branch passed and failed). SM8 now follows every
node of the mounted site levels and requires each to be freed or in the tree (planted leak caught: "1 left out of the
tree"). Everything else matched the baseline classification above.

## Hidden faults the list did not show

- `chronicle/tests/world_sites.sh` had been an **empty file** since 44465a7c (12-18): it ran nothing and "passed".
  Restored (18/18 classic + v2). `chronicle_ci.sh` section (5c) now runs every standalone C++ test runner and fails a
  missing or empty one (`tools/ci/chronicle_standalone.sh`).
- `test_config_live_people` passed with **13 SCRIPT ERRORs** (C22 `update_town_pressure` on a stand-in Chronicle).
  Fixed; and the Linux runner now fails any Godot suite that exits 0 but printed `SCRIPT ERROR`
  (`--allow-script-errors` to opt out). The Windows `.ps1` runner does not have this rule yet.
- New `tools/ci/test_list_guard` (data_tools_ci): every listed suite exists, is non-empty, can `quit()`; unique names;
  every chronicle `*_test.cpp` has a runner. Planted faults in its pytest.

## Slow suites (loaded machine; seconds)

`test_config_region_reach` 423, `test_first_ten_minutes` 414, `test_first_ten_minutes_stress` 372,
`test_door_parking` 330, `test_valley_load_stress_long` 314, `test_journey_continuity` 307,
`test_hamlet_integration` 246, `test_release_readiness` 221, `test_valley_town_crisis` 198,
`test_hamlet_resident_lod` 195, `test_draw_call_count` 191, `test_ai_round_three` 191, `test_release_flow_probe` 182.
Most of the time is valley/hamlet boots (15-45 s each). Sharding the list across processes (each with its own
`XDG_DATA_HOME`) would cut wall time on a 4-core box; not done yet.

## Lesson for anyone running the list

Do not edit `tools/ci/run_godot_headless_ci.sh` while a run is using it: bash reads scripts lazily, and the baseline
run died at its summary with a syntax error after an edit (the per-suite logs were kept).

## READY gate: `claude/cloud-t-merge` `e7475dd9` (parts 1-5 + `claude/overhaul-integration` `49025eae`), 2026-12-22

Full profile, Linux headless, with the 0-SCRIPT-ERROR rule: **221/227**. Every red is outside cloud T's changes:

| Suite | Owner | Note |
| --- | --- | --- |
| `test_ai_round_three` R3-PERF-02 | PC (perf) | p95 5.7 ms vs 4 ms; platform speed on a cloud vCPU, also on a quiet machine. |
| `test_crime_chain` (4) | PC (inn) | Known (PC_HANDOFF). |
| `test_first_ten_minutes` TM04 | PC (world look) | Known (PC_HANDOFF). |
| `test_door_parking` DP04 | PC (inn) | Player 0.49 m from the threshold spawn on re-entering a parked inn (gate 0.3 m). |
| `test_ride_pose` WHISTLE | PC (rig/weapons) | Left hand 0.125 m from the mouth (gate 0.12 m). New with integration `49025eae`; reproduced on integration + theme only (no T rig change). |

Also green on the merge: `data_tools_ci` 75/75, `chronicle_ci` ALL PASS (goldens 6/6, 18/18; standalone battle, cadence,
world_sites), `overhaul_checks_ci` 69/69, `theme_lint` check 0/0 at 12970 and `branches` 0, `l10n_lint --strict` 0/0
(3051 keys), `input_lint --strict-raw` 0 (130 actions), `save_audit` 475 OK, `config_reach` 0 errors, `raw_rng_lint` 0,
`fork_drift` fresh. **chronicle/ changed (B9, `save.cpp`): the PC rebuilds the Windows chronicle DLLs.**
