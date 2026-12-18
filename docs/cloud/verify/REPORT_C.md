# Cloud C verify lane: full headless gates on Linux

## NOW (session 7, from 09:05 UTC 2026-12-18): read this first

Head under test: integration **`07954815`** (INBOX 09:26) merged into this branch (`9671bb9e`, clean; `abe8c832` before it at `1b766f7f`; this branch adds only the
script-error rule, its gate and cloud I's five CI rows). The box rebooted at 09:04: the shared toolchain cache is being
rebuilt by another lane, so the Godot numbers come after it. Core suites run one at a time through the slot wrapper
(`--extra NAME=SCRIPT` per suite, script-error rule on), results appended to the core table below as they come.

**Known failures per head (for the other C lanes: a core failure listed here is not yours):**

| Head | core | data_tools | overhaul_checks | other | Known failures |
|---|---|---|---|---|---|
| `2b115976` (integration moved at ~10:45, no INBOX entry yet: combat-anim + weapons, perf round eight, scenes' vault test) | after the 07954815 core finishes (delta) | **56/56** (scratch worktree, this branch + 2b115976) | exit 0; pytest 69/69; 4 NEEDS_PC by design | - | pending |
| `07954815` (+ this branch) | **114/119** (Godot core, one suite per slot): F19 test_combat_sys real; F20 test_ws9_census_hamlet, F21 test_talk_face_hamlet real (fail alone too, pass on ef298243); test_ai_round_three (R3-PERF-02 timing) and test_ws5b_granary_mesh (passes alone) environment | **56/56** (378 s); runner PY rows 5/5 | exit 0; pytest 69/69; rig_scale PASS, road_vignettes PASS; 4 NEEDS_PC by design | shipped_cache_check **PASS** on Linux, 14 files / 30,772,094 bytes byte-identical (F13c); script-error self-test **7/7** (F8c) | F19 |
| `abe8c832` (+ this branch) | not run (head moved before the toolchain was ready) | **56/56** (409 s) | exit 0; pytest 69/69; rig_scale PASS, road_vignettes PASS (28 vignettes / 1004 m), ui_layout static clean; 4 NEEDS_PC by design | - | none so far |
| `ef298243` (+ this branch) | not run (toolchain rebuild, then the head moved) | 56/56 | exit 0; pytest 68/68 | - | none |
| `0df08346` (+ this branch) | 54/120 run, 54 pass (stopped when the head moved) | 56/56 | exit 0 | - | none |
| `e5dcbf03` | 101/114 run, 0 failures | 56/56 | exit 0 | - | none |

On integration itself (without this branch) data_tools is N-1 of this branch's count: the script_error_check gate lives here.

**Environment (Linux cloud box) failures seen before, rerun alone before blaming code:** test_valley_matter_perf (F9,
p95 wall-clock under load), test_ws5b_granary_mesh (F10, slice timing), test_ai_round_three R3-PERF-02 (p95 4.0 ms
under load). **Real, intermittent:** test_valley_load_stress script error at exit (F11, prod-perf; not seen since
e5dcbf03).

**Open findings (real unless marked):**
- **F19 (new, real): test_combat_sys 108/120 on 07954815** (combo chains and rhythm, 9 checks; then a SCRIPT ERROR at
  test_combat_sys.gd:342 that the new rule catches). The test pins the old arming-sword numbers; combat-feel's accepted
  timing table changed them. Owner: combat-feel. Details below.
- **F20 (new, real): test_ws9_census_hamlet 15/16 on 07954815**, `min_baked_parts` baked_parts **428** (at least 450),
  twice (core and alone); **455 on ef298243** (passes). Same census otherwise. **abe8c832 also 428** (fails): first bad is the scenes merge `360a1f03` (abe8c832). Still 428 on c8ac3ee2. Details below.
- **F21 (new, real): test_talk_face_hamlet 13/14 on 07954815**, H1 slide 0.237 / 0.248 m (limit 0.15) twice; passes on
  ef298243, fails on abe8c832 (first bad: the scenes merge `360a1f03`) and on c8ac3ee2 (slid 0.269 m). Likely cause the
  hamlet LOD's once-a-second step (`e87de210`, scenes). Details below.
- Environment only (rerun alone): test_ws5b_granary_mesh PASS alone (F10). test_ai_round_three R3-PERF-02 p95 4.38 /
  4.45 ms vs 4 ms twice at load ~7-9 (known, F9 family: wall-clock budget on a shared 4-core box; passes on a quiet box).
- F8b: script-error rule done in both runners; the .ps1 half untested on Windows (no PowerShell here; installing one
  from a downloaded archive was refused by this session's permission policy). Allow-list empty.
- F2/F11: see history.

### Tip deltas on 07954815 (tip merged onto integration in a scratch worktree, never pushed)

| Tip | data_tools | Suites (pass / run) | Failures |
|---|---|---|---|
| combat-feel `fd177ba2` | **53/55**: save_audit tests + mapping, STALE row docs/SAVES.md:420 `game/world/dungeons/tools/roster_sheet.gd` (its write moved; fix the row) | 5/8 | test_overhaul_p6b_live_combat (FAIL), test_combat_sys (FAIL(script-error?)), test_vault_fight (FAIL) |
| first-look `46116173` | 55/55 | 3/3 | none |
| settle `3c972a83` | 55/55 | 12/13 | test_region_valley_build (FAIL) |
| combat-anim `41ec0da3` + weapons `e6a273a0` | 55/55 each | queued | |
| perf `046937c1` | **54/55**: fork_drift doc (47/167/155 vs 48/166/154: regenerate docs/FORK_DRIFT.md on merge, routine) | queued | |

### Core on 07954815 (this session, one suite per slot)

Progress: **119/119 run, 114 pass, 5 fail** (one suite per slot; seconds include the wait for a slot).

| Suite | Result | Seconds (incl. slot wait) |
|---|---|---|
| lint_player_singleton | PASS | 273 |
| test_step0_core | PASS | 103 |
| test_commands | PASS | 0 |
| test_zero_raw_rng_determinism | PASS | 3 |
| test_world_grammar | PASS | 4 |
| test_valley_load_stress | PASS | 74 |
| test_day_clock | PASS | 5 |
| test_valley_ground | PASS | 67 |
| test_load_paths | PASS | 11 |
| test_tavern_interior | PASS | 37 |
| test_landmarks_dry | PASS | 43 |
| test_living_clock | PASS | 19 |
| test_living_clock_valley | PASS | 50 |
| test_config_validator_and_calendar_hud | PASS | 6 |
| test_audio_bank | PASS | 6 |
| test_audio_pack_146 | PASS | 2 |
| test_world_audio_bridge | PASS | 32 |
| test_ui_skin | PASS | 4 |
| test_ui_safe_zone | PASS | 42 |
| test_hud_layout | PASS | 26 |
| test_hub_window_rule | PASS | 7 |
| test_hub_empty_states | PASS | 6 |
| test_pad_pages | PASS | 68 |
| test_pad_creator | PASS | 4 |
| test_windup_pose_face | PASS | 20 |
| test_combat_feedback_vfx | PASS | 0 |
| test_combat_sys | FAIL(script-error?) rc=1 | 2 |
| test_phase_r0_ui_triage | PASS | 30 |
| test_release_readiness | PASS | 229 |
| test_journey_continuity | PASS | 126 |
| test_release_dev_gate | PASS | 79 |
| test_release_flow_probe | PASS | 89 |
| test_freed_arrow_regression | PASS | 11 |
| test_resident_schedules | PASS | 1 |
| test_combat_brains | PASS | 22 |
| test_ai_round_three | FAIL rc=1 | 186 |
| test_rig | PASS | 122 |
| test_swing_contact | PASS | 101 |
| test_village | PASS | 59 |
| test_bow_draw_pose | PASS | 3 |
| test_npc_kits | PASS | 3 |
| test_anim_events | PASS | 4 |
| test_enemy_telegraph | PASS | 1 |
| test_figures | PASS | 4 |
| test_ws8_dungeon_occupants | PASS | 35 |
| test_ws8b_ranged_spells | PASS | 12 |
| test_ws8b_barrow_save | PASS | 47 |
| test_ws8b_species_hooks | PASS | 15 |
| test_ws8c_lurk_lock | PASS | 12 |
| test_ws8c_barrow_fire_save | PASS | 104 |
| test_m4_proof | PASS | 18 |
| test_valley_crime_chain | PASS | 13 |
| test_valley_quest_board | PASS | 27 |
| test_valley_deeds_live | PASS | 64 |
| test_m4_proof_live_clock | PASS | 13 |
| test_crime_chain | PASS | 1 |
| test_next_day | PASS | 1 |
| test_opening | PASS | 1 |
| test_creator_rules | PASS | 2 |
| test_creator_journey | PASS | 12 |
| test_valley_spell_matter | PASS | 28 |
| test_valley_spell_deed | PASS | 16 |
| test_valley_fire_crew | PASS | 26 |
| test_valley_matter_perf | PASS | 96 |
| test_valley_spell_granary | PASS | 17 |
| test_valley_site_draw | PASS | 53 |
| test_valley_spell_hud | PASS | 27 |
| test_matter_watch_moves | PASS | 0 |
| test_valley_spell_barrow | PASS | 27 |
| test_ws7_economy | PASS | 77 |
| test_grounded_props | PASS | 45 |
| test_ws5b_granary_mesh | FAIL rc=1 | 69 |
| test_ws5b_people_save | PASS | 22 |
| test_ws5b_watch_pursuit | PASS | 75 |
| test_ws5b_market_price | PASS | 36 |
| test_ws5c_one_purse | PASS | 61 |
| test_ws5c_granary_lights | PASS | 57 |
| test_horse_ride | PASS | 5 |
| test_ride_pose | PASS | 5 |
| test_valley_mounts | PASS | 131 |
| test_flagon_door | PASS | 87 |
| test_door_parking | PASS | 311 |
| test_shipped_cache | PASS | 30 |
| test_shipped_cache_fresh | PASS | 94 |
| test_first_ten_minutes | PASS | 369 |
| test_first_ten_minutes_stress | PASS | 427 |
| test_core_init_counts | PASS | 33 |
| test_world_furnished_inn | PASS | 38 |
| test_ws3_talk | PASS | 39 |
| test_ws3_dialogue_s09 | PASS | 2 |
| test_ws3_valley_talk_live | PASS | 70 |
| test_ws3_hamlet_talk_live | PASS | 157 |
| test_orientation_line | PASS | 14 |
| test_orientation_live | PASS | 168 |
| test_talk_face_valley | PASS | 76 |
| test_talk_face_hamlet | FAIL rc=1 | 170 |
| test_ws9_prop_baker | PASS | 1 |
| test_ws9_census_dungeon | PASS | 41 |
| test_ws9_census_inn | PASS | 45 |
| test_ws9_census_valley | PASS | 75 |
| test_ws9_census_hamlet | FAIL rc=1 | 174 |
| test_waystone_stones | PASS | 59 |
| test_prop_collision | PASS | 81 |
| test_inn_purse | PASS | 206 |
| test_ws9b_casters | PASS | 1 |
| test_hamlet_resident_lod | PASS | 176 |
| test_hamlet_people_names | PASS | 1 |
| test_vault_hero | PASS | 40 |
| test_review_loot_rebuild | PASS | 24 |
| test_review_spell_refusal_text | PASS | 2 |
| test_review_props_travel | PASS | 125 |
| test_review_spells_rebuild | PASS | 120 |
| test_review_loot_provenance_text | PASS | 1 |
| test_review_empty_state_refresh | PASS | 1 |
| test_wave7_hamlet_stations | PASS | 152 |
| test_swim_and_needs | PASS | 27 |
| test_input_and_prefs_wiring | PASS | 27 |
| test_living_valley_integrated | PASS | 299 |
| test_region_plan | PASS | 46 |

## Summary (session 5, from 17:35 UTC 2026-12-17)

Integration `0df08346` merged into this branch (clean), then `292dada3` (19:45). Every row is this session's own run.
Tip rows test the tip **merged onto integration** (what will land), not the tip alone; data_tools on a tip is N/55
because tips do not carry this lane's script_error_check gate.

| Head / tip | core (N/M) | data_tools | overhaul_checks | delta / other | Notes |
|---|---|---|---|---|---|
| integration `292dada3` + this branch (current head) | pending (toolchain rebuild for RegionKernel) | pending | pending | pending | merge clean except the CI table (both sides added rows at the end of core: kept both) |
| integration `0df08346` + this branch | **stopped at 54/120, 54 passed, 0 failed** (integration moved to 292dada3 before halfway; stopped per the 19:30 policy). No script-error line in any of the 54 logs | **56/56** | exit 0; pytest 68/68; rig_scale PASS, road_vignettes PASS, ui_layout static clean; 3 NEEDS_PC by design | shipped_cache_check PASS (F13b); script-error self-test 7/7 | |
| people `debff8c3` (+ 0df08346) | - | 55/55 | - | delta **6/6**: test_rig, test_village, test_npc_kits, test_figures, test_headgear, test_figure_sculpt | superseded by 32a989b8 |
| creatures `c3c86513` (+ 0df08346; newest non-WIP then) | - | 55/55 | - | delta 8/9: test_audio_bank, test_audio_pack_146, test_world_audio_bridge, test_ai_round_three, test_valley_mounts, test_world_furnished_inn, test_creatures, test_yard_animals PASS; **test_creature_voices 13/14** (F16) | superseded by 6d90f446 |
| scenes `a2516ca7` (+ 0df08346) | - | 55/55 | - | delta **5/5**: test_zero_raw_rng_determinism, test_ws9_census_dungeon/_valley/_hamlet, test_ws9b_casters | merged into 292dada3 (e0f2a7f8) |

Trial merge of the unmerged tips onto `0df08346`: F14; onto `292dada3`: F15.

## Summary (session 4, from 12:27 UTC 2026-12-17; this session's own runs unless marked)

Rows marked *(helper)* came from the older helper of session 3 (commit `da80c78c` and before); all other rows in this
table are this session's runs. The box rebooted at about 12:23 UTC: the shared toolchain cache was rebuilt from scratch
and the session-3 log/baseline files outside git were lost, so session-3 numbers stand only as written below.

| Head / tip | core (N/M) | data_tools | overhaul_checks | full | Notes |
|---|---|---|---|---|---|
| integration `aa8059c2` (prod-scenes round four, arrived 13:25) | delta: 6 hamlet suites queued (toolchain import waiting for a slot) | **55/55** (integration's own runner, no new gate) | - | - | |
| integration `e5dcbf03` (baseline) | running since 12:50 (past halfway, finishing): 101/114 done at 14:15, **0 failures** (test_valley_load_stress passed with no script error this time, F11 is intermittent) | **56/56** (55 + the new script_error_check gate) | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout static clean; 3 NEEDS_PC by design | after steps 1-4 | shipped_cache_check PASS, 13/13 files byte-identical to a Linux bake (F13) |
| integration `5b5e526d` | not run (integration moved to e5dcbf03 before the toolchain rebuild finished) | **56/56** (55 + the new script_error_check gate) | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout static clean; 3 NEEDS_PC by design | after steps 1-4 | runner with the script-error rule (F8) |
| integration `11bc98df` *(helper)* | 84/114 done, 0 exit failures; 1 script-error failure (test_valley_load_stress, F11) | 55/55 | exit 0, pytest 67/67 | - | superseded by 5b5e526d |
| prod-combat-feel `184b168b` | - | 54/55 | - | - | fork_drift doc (1461 -> 1463) |
| prod-creator `e1f296b8` (unchanged since session 2) | - | 54/55 (rerun alone after an overlapping checkout spoiled the first run) | - | - | fork_drift doc (1452 -> 1455), as F3 |
| prod-creatures `9925c8f8` | running: 92 done at 14:15, 3 failures, reruns queued: test_valley_load_stress (script error at exit, F11), test_audio_bank (crash, signal 11 at startup), test_ai_round_three (R3-PERF-02 p95 4.028 ms vs 4 ms: timing) | 54/55 | - | - | fork_drift doc (1468 -> 1484) |
| prod-people `79815131` | - | 52/55 | - | - | fork_drift doc (1469 -> 1491); save_audit tests + mapping: `figure_stage.gd::_run` and `head_stage.gd::_run` binary writes unmapped (F6, still open) |
| prod-weapons `30b0d8c5` | - | 52/55 | - | - | fork_drift doc; save_audit x2: the same two people tools (weapons merged people's work through combat-anim) |
| prod-combat-anim `80fc3e66` | - | 52/55 | - | - | fork_drift doc (1466 -> 1488); save_audit x2: same two people tools |
| prod-weapons `e1b63536` (newer than 30b0d8c5) | - | 52/55 | - | - | fork_drift doc (1468 -> 1489); save_audit x2: same two people tools |
| prod-perf `bc09d726` (now contained in integration via `10e5a20c`) | - | 52/55 | - | - | fork_drift doc; save_audit x2 (`shipped_cache.gd::bake_copy`, `bake_shipped_cache.gd::_run` unmapped); **fixed** by `10e5a20c` "SAVES rows for the shipped caches", integration e5dcbf03 data_tools 56/56 |

Trial merge on `5b5e526d`, rechecked on `e5dcbf03` with the 13:00 tips: see F12 (prod-perf is now contained too; same conflicts).
Data_tools on a tip is "N/55" because the tips do not carry this lane's new script_error_check gate.

## Summary (session 3, 2026-12-17, newest first)

| Time (UTC) | Head / tip | Gate | Result | Failures |
|---|---|---|---|---|
| 12:13 | integration moved to `38342b39` (cloud-E triage + two prod-scenes merges; 9 game files) | data_tools + delta + full additions | queued behind the 11bc98df core run (more than half done, not interrupted) | |
| 11:45- | integration `11bc98df` | core (114 = 5 Py + 109 Godot) | running: 84/114 done at 12:25, 0 failures so far; rule ON (logs re-checked): 1 new failure, test_valley_load_stress (F11) | |
| 12:00 | prod-combat-anim `7eb96ed5` | data_tools | 52/55 | fork_drift doc (1466 -> 1488), save_audit tests + mapping (people's figure_stage/head_stage writes unmapped, F6) |
| 12:10 | prod-weapons `232832e4` | data_tools | 52/55 | same three as combat-anim |
| 11:47 | integration `11bc98df` | data_tools | **55/55** | none |
| 11:50 | integration `11bc98df` | overhaul_checks | exit 0, pytest 67/67; ui_layout static clean (F2 fixed) | none |
| 11:53 | `claude/cloud-c-verify` | script-error rule self-test (real Godot, 7 cases) | **7/7** | none |

Baseline files for the other lanes: `<wt>/baseline/11bc98df/` (`core.txt`, `data_tools.txt`, `overhaul.txt`, `SUMMARY.md`).

## Summary (session 2)

| Commit | What | core | data_tools | overhaul_checks | full | Failures |
|---|---|---|---|---|---|---|
| `d1a0c32f` | integration head (combat-feel r4 + perf third pass); baseline per PC lead 07:25 | running | queued | queued | queued (full additions) | |
| `7470334e` | integration head 07:13 | stopped at 9/112 (all pass) when d1a0c32f arrived | - | - | - | |
| `187b7e51` | previous integration head | stopped at 77/112 (75/77 passed) when 7470334e arrived | not run | not run | not run (moved to 7470334e) | test_valley_matter_perf (load, F9), test_ws5b_granary_mesh (timing under load, F10) |
| `b0765c27` | prod-combat-feel | queued | 54/55 | - | - | fork_drift doc (F6) |
| `e1f296b8` | prod-creator | queued | 54/55 | - | - | fork_drift doc (F6) |
| `79d8806f` | prod-combat-anim | queued | 55/55 | - | - | |
| `cc09169e` | prod-perf | queued | 55/55 | - | - | |
| `baac027c` | prod-scenes | queued | 54/55 | - | - | fork_drift doc (F6) |
| `7e3d35d6` | prod-creatures | queued | 52/55 | - | - | fork_drift doc, save_audit x2 (F6) |
| `c409e0af` | prod-first-look | queued | 54/55 | - | - | fork_drift doc (F6) |
| `9caa1959` | prod-people | queued | 52/55 | - | - | fork_drift doc, save_audit x2 (F6) |
| `e114fad4` | prod-weapons | queued | 54/55 | - | - | fork_drift doc (F6) |

Trial merge: on `187b7e51` 5 conflicting pairs (F7); redone on `7470334e` for the 8 remaining tips (F7b).
Runner change (task 3): `run_godot_headless_ci.sh/.ps1` fail a suite that exits 0 after a script error (F8).


Lane `c-verify` (cloud lead C). Linux container, 4 cores, 15 GB, no swap; Godot 4.8-beta5 official Linux binary,
native extensions built by `tools/ci/cloud_linux_toolchain.sh` (template_debug). Each target runs in its own
worktree with its own `XDG_DATA_HOME`. Gates:

- **core**: `bash tools/ci/run_godot_headless_ci.sh` (core profile: 5 Python + 107 Godot = 112 steps), 900 s per-test guard
- **data_tools**: `bash tools/ci/data_tools_ci.sh`
- **overhaul_checks**: `bash tools/ci/overhaul_checks_ci.sh` (report-only; the Godot probes are not run, so
  gear_clearance / ground_confetti / perf_budget are NEEDS_PC by design)
- **full**: `run_godot_headless_ci.sh --profile full`

A run interrupted by the agent's own job limit was resumed with `--only` for the tests that had no result yet;
results are the union (no test counted twice).

## Session 1 results (history)

| Commit | Branch | core | data_tools | overhaul_checks | full | Date (UTC) |
|---|---|---|---|---|---|---|
| `3dd7b6eb` | claude/overhaul-integration (first baseline) | 111/112 (FAIL test_combat_sys, F1) | 55/55 | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout FAIL (static, F2), 3 NEEDS_PC | dropped (superseded by `aed76ba5`, per lead) | 2026-12-17 |
| `e9a8e1b` | claude/prod-combat-feel (old tip) | stopped at 84/85 (FAIL test_combat_sys); tip was then merged into integration `0e1e62cb` | 55/55 | same as baseline | - | 2026-12-17 |
| `aed76ba5` | claude/overhaul-integration (new baseline; `0e1e62cb` + docs/STYLE_RULES.md only) | running | 55/55 | same as `3dd7b6eb` | queued | 2026-12-17 |
| `601c2ad3` | claude/prod-creator | queued | 54/55 (FAIL fork_drift doc check, F3) | pending | - | 2026-12-17 |
| `e2ccffbd` | claude/prod-ui | queued | pending | pending | - | |
| `de5462f8` | claude/prod-combat-anim | queued | pending | pending | - | |
| `1b4ee7f2` | claude/prod-perf | queued | pending | pending | - | |
| `919f9fc5` | claude/prod-scenes | queued | pending | pending | - | |
| `5dc9e714` | claude/prod-mount-b | queued | pending | pending | - | |

## Findings

### F1. test_combat_sys fails on the integration head `3dd7b6eb` (genuine, not environmental)

- Test: `test_combat_sys` (`res://combat/systems/tests/test_combat_sys.gd`), core list. `COMBAT SYS: 122 checks, 1 failed`.
- Message: `x valley telegraphs = combat_enemies.json x 60 (14 rows) ["bandit_skirmisher.light_slash",
  "bandit_skirmisher.combo_second", "bandit_cleaver.overhead_chop", "bandit_cleaver.sweep", "duelist_ser_aldric.strike"]`
- Why it is not environmental: it is a pure data comparison. A Python recomputation of the same rule
  (`ceil(windup_s*60)` with floor 24, `ceil(active_s*60)`, `ceil(recover_s*60)`) over the two JSON files gives the
  same five rows:

  | attack | data/ai/combat_enemies.json (s -> ticks) | data/combat/combat_systems.json telegraphs |
  |---|---|---|
  | bandit_skirmisher.light_slash | 0.6/0.15/0.5 -> 36/9/30 | 27/9/30 |
  | bandit_skirmisher.combo_second | 0.5/0.15/0.9 -> 30/9/54 | 24/9/45 |
  | bandit_cleaver.overhead_chop | 0.85/0.2/1.3 -> 51/12/78 | 51/12/66 |
  | bandit_cleaver.sweep | 0.75/0.22/0.9 -> 45/14/54 | 39/14/54 |
  | duelist_ser_aldric.strike | 0.75/0.16/0.6 -> 45/10/36 | 33/10/32 |

- Likely cause: two lanes merged into integration tuned the same timings separately. `0cb14bf` (P3 combat-feel,
  "encounter tuning rounds") changed `data/ai/combat_enemies.json`; `422f33a` (b-combat-sys) wrote the telegraph
  table in `data/combat/combat_systems.json` from the older values and added this test to the core list. Each
  passed alone; the merge does not. One of the two tables needs regenerating from the other (owner's call).
- The PC's reported 107/107 on this head does not match; the PC may have run before both were in, or not
  re-run after the merge.
- Also failing identically on `claude/prod-combat-feel` `e9a8e1b`.
- **Status on the new head `aed76ba5` (= `0e1e62cb` + docs): PASS** (test_combat_sys exit 0); combat-feel rounds
  two/three retuned the tables. Handed to lane c-integ-fix by the lead; no bisect done here.

### F2. overhaul_checks ui_layout static FAIL (report-only, genuine)

- `game/ui/loading_veil.gd:70: _ground (ColorRect) anchored full-rect` is outside the full-rect allow list
  (added by `324f9fc7`, P1 perf loading card). Static source scan, so not environmental. The gate is report-only
  (exit 0). Same on `3dd7b6eb` and `e9a8e1b`.

### F3. prod-creator: docs/FORK_DRIFT.md stale (data_tools gate `fork_drift doc check (--no-git)`)

- Message: `fork_drift: docs/FORK_DRIFT.md: summary block is STALE; run --write-doc docs/FORK_DRIFT.md`;
  `-| 1450 | GDScript files scanned` / `+| 1453 | GDScript files scanned` on tip `601c2ad3` (1452 on the older tip `b946984`).
- Not environmental (file count of the tree). Passes on the merge-base `3dd7b6eb` and on `05cadf41^`.
- First bad commit: `05cadf41` "P5 creator round two: save WIP" (adds `game/people/creator/hero_voice.gd`,
  `inn_discipline.gd`, `tools/dump_creator_text.gd` without regenerating the doc). Fix:
  `python3 tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md` on the branch.

### F4. prod-ui: docs/FORK_DRIFT.md stale (data_tools `fork_drift doc check (--no-git)`)

- On tip `e2ccffbd`: `-| 1450 |` / `+| 1452 | GDScript files scanned`. Not environmental.
- First bad commit: `c2a39d6a` "ui: bound keys in prompts, H calls the horse, ..." (adds
  `game/tools/visual_audit/prod_ui_journey.gd`, `game/ui/kit/player_words.gd`); its parent `dd33d78b` passes.
- prod-ui has since been merged into integration (`5b0fd314`); see that row for whether it carried over.

### F5. prod-scenes: docs/FORK_DRIFT.md stale and docs/SAVES.md missing a row (3 data_tools gates)

- Tip `919f9fc5`, data_tools 52/55: `fork_drift doc check` (`1450` -> `1454` GDScript files),
  `save_audit tests` (`test_real_repo_mapping_is_complete`) and `save_audit mapping (--check docs/SAVES.md)`, both
  `UNMAPPED entry point: game/tools/visual_audit/scenes_lane_frames.gd::_run (line 68, write, json-text)`.
- First bad commit for all three: `39a29d5f` "scenes: player HUD for the hamlet and the vault, ..." (adds
  `scenes_lane_frames.gd`, `inn_captions.gd`, `scene_pause_menu.gd`, `scene_player_hud.gd`); parent `83db55f6` passes
  both checks. Fix: regenerate FORK_DRIFT.md and map the tool's log write in docs/SAVES.md as tooling (prod-ui did the
  same for its journey tool in `6b89bf9f`).

### Not run / skipped

- overhaul_checks Godot probes (gear_clearance, ground_confetti, perf_budget runtime parts): NEEDS_PC by design in
  the static run; perf_budget needs a windowed run.

## Trial merge of all tips

### Against `aed76ba5` (= `0e1e62cb` + docs), tips as of 04:00 UTC

Order: creator `601c2ad3`, combat-anim `de5462f8`, ui `e2ccffbd`, perf `1b4ee7f2`, scenes `919f9fc5`, mount-b `5dc9e714`
(combat-feel was already in integration). The first five merge with no conflict (auto-merged files:
`game/scenes/valley/living_valley.gd` (creator, ui, perf), `game/scenes/hamlet/hamlet_demo.gd` (ui, scenes),
`game/scenes/valley/valley_mounts.gd` (ui), `game/ui/loading_veil.gd` (perf), the scenes' dungeon/inn/launcher
files and `tools/ci/run_godot_headless_ci.ps1` (scenes)).

**One conflict: `game/scenes/valley/valley_mounts.gd`, `prod-ui` x `prod-mount-b`** (pairwise check: mount-b merges
cleanly with every other tip alone). One hunk in `prompt_for(slot)`: prod-ui rewrote the prompts to bound-key markers
(`"[@interact] %s"`, the loop over owned horses and the stable-reach test); prod-mount-b replaced the same body with
`match String(interact_target(slot).get("kind", ""))` over `mount` / `card` / `maud` with literal `"[E] %s"`. The
resolution is mount-b's `match` with prod-ui's `[@interact]` marker (and the new `talk_maud` case). prod-ui is now
in integration (`5b0fd314`), so mount-b will meet this conflict when it merges integration.

Trial merges were made in a scratch detached worktree and never pushed.

## Session 2 findings

### F6. Tips: data_tools failures (docs not regenerated on the branches; none environmental)

All bisected with the single gate command on each first-parent commit since the merge-base (Python only).

| Tip | data_tools | Failing gates | First bad commit |
|---|---|---|---|
| combat-feel `b0765c27` | 54/55 | fork_drift doc (1450 -> 1452) | `93dffad3` |
| creator `e1f296b8` | 54/55 | fork_drift doc (1452 -> 1455) | `05cadf41` (F3) |
| combat-anim `79d8806f` | 55/55 | - | - |
| perf `cc09169e` | 55/55 | - | - |
| scenes `baac027c` | 54/55 | fork_drift doc (1455 -> 1460); its F5 save_audit row is fixed since `0b7ce4a7` | `39a29d5f` (F5) |
| creatures `7e3d35d6` | 52/55 | fork_drift doc (1450 -> 1463; already stale on its base, mount-b `7460c522`); save_audit tests + mapping: `UNMAPPED entry point: game/tools/creatures/creature_dump.gd::_initialize (line 6, write, json-text)` | save_audit: `0cf58bd0` |
| first-look `c409e0af` | 54/55 | fork_drift doc (1455 -> 1459) | `01d8afe2` |
| people `9caa1959` | 52/55 | fork_drift doc (1452 -> 1466); save_audit tests + mapping: `UNMAPPED entry point: game/rig/figure/tools/figure_stage.gd::_run (line 13, write, binary)` and `game/rig/figure/tools/head_stage.gd::_run (line 22, write, binary)` | fork_drift: `05cadf41` (from creator); save_audit: `5c476322` |
| weapons `e114fad4` | 54/55 | fork_drift doc (1455 -> 1457) | `6347ce44` |

Fixes: regenerate the doc (`python3 -I -B tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md`,
which the merger has to do anyway since every tip changes the count); map the new tool writes in docs/SAVES.md as
tooling (as prod-ui did in `6b89bf9f` and prod-scenes in `0b7ce4a7`).

### F7. Trial merge (session 2): the 9 unmerged tips onto `187b7e51`

Tips as fetched 06:30 UTC: combat-feel `b0765c27`, creator `e1f296b8`, combat-anim `79d8806f`, perf `cc09169e`,
scenes `baac027c`, creatures `7e3d35d6`, first-look `c409e0af`, people `9caa1959`, weapons `e114fad4`
(prod-ui `07f8be36` and prod-mount-b `7460c522` are already in integration). Sequential merge in that order: the first
six merge cleanly; first-look, people and weapons conflict. Pairwise check (`git merge-tree` on 187b7e51 + A, then B)
over all 36 pairs finds exactly five conflicting pairs; everything else merges cleanly. Made in a scratch detached
worktree, never pushed.

1. **`prod-combat-feel` x `prod-first-look`**
   - `game/travel/cartography/cartography_sim.gd`, `explore_step()`: the three discovery toasts. combat-feel:
     `"New country on your map: %s."` (biome id with `_` replaced), `"You have found %s. It is marked on your map."`,
     `"%s is on your map now. Some %d souls live there."`; first-look: the same biome line plus `.capitalize()`,
     `"On your map: %s."`, `"On your map: %s, %d souls."`. Suggested: one wording per line, owner's call; keep
     first-look's `.capitalize()` whichever text wins (the raw biome id reads lower-case otherwise).
   - `game/ui/notice_toast_bar.gd`, `_category_label()`: combat-feel replaced the capitals headings with the `HEADINGS`
     table in player words ("Word of your deed", "Something learned", ...) plus `_must_wait()` / `set_held()`;
     first-look kept the old capitals and added `"✦ DISCOVERY"` for `event.spelldiscovered` ("every find is filed
     under it"). Suggested: take combat-feel's `HEADINGS` body; carry first-look's point by giving
     `event.spelldiscovered` a heading that fits any find (maps, digs, presses, spells), e.g. "A find", not "Something learned".
2. **`prod-first-look` x `prod-scenes`**: both lanes wrote "inn barks/gestures as prose" independently.
   - `game/scenes/inn/inn_bubble.gd`, `_on_bark()`: scenes floats only `InnCaptionsT.spoken(text)`; first-look floats
     `text` when `float_barks and BarkLabel.spoken(text) != ""`.
   - `game/scenes/inn/inn_evening.gd`, `_build_local_player()` (the `bubble.bark_shown` lambda): scenes uses
     `InnCaptionsT.bark_line(speaker, t)` -> (plain, who) and one caption (pill or log); first-look uses
     `BarkLabel.spoken/told` and sets `bubble.float_barks` so a bark shown as a pill does not also float.
   - `game/scenes/inn/inn_hud.gd`, `add_caption()`: scenes `InnCaptionsT.caption_line(text)`; first-look an inline
     `BarkLabel.told(...)` / `BarkLabel.plain(...)`.
   - Suggested: keep one helper (scenes' `inn_captions.gd`, which is also used by its tests) and port first-look's
     "never floating twice" rule on top: the `float_barks` flag in `inn_bubble.gd`, set from the pill result in the
     `bark_shown` lambda. The first-look hunk in `bubble.caption.connect` (drop `(Pip: sing)` cues) merged cleanly;
     check it against scenes' gesture handling.
3. **`prod-perf` x `prod-people`**: `game/rig/voxel_rig.gd`, `sync_skin()`. perf: sets only bones whose transform
   changed (`_skin_last` cache, `full` on `_skin_dirty`); people: after the loop writes `GONE` for `_hide` bones and the
   parent transform for each shown face/hand set (`FigureOps.bone_index`). Suggested: keep perf's loop and append
   people's block after it, and keep the cache honest: wherever people's block writes a bone index that is inside
   `_bone_list`, store what it wrote in `_skin_last[i]` (or set `_skin_dirty = true` when `_shown`/`_hide` change),
   else perf's skip can leave a stale face/hand transform. Needs a frame check by the PC (rig look).
4. **`prod-weapons` x `prod-perf`** and 5. **`prod-weapons` x `prod-people`**: `game/rig/voxel_rig.gd`, whole file.
   Line endings only: the repo is `* -text`, the file is CRLF on integration (399/399 lines), and prod-weapons
   rewrote it LF (`git diff --stat` 843 lines, with `--ignore-cr-at-eol` 59). With `-Xignore-cr-at-eol` both pairs
   merge with no conflict. Suggested: prod-weapons restores CRLF on `voxel_rig.gd` (no other file on any tip
   has this problem), or the merger uses `-Xignore-cr-at-eol` and keeps CRLF.

### F7b. Trial merge on `7470334e` (tips fetched 07:20 UTC)

Tips: combat-feel `5c6602a3`, creator `e1f296b8`, combat-anim `8f811005` (contains a prod-weapons merge), perf
`42c2b83f`, scenes `825e1c2e`, creatures `122a9830`, people `73580324`, weapons `d36be726`. Each tip alone onto
`7470334e`, and every pair (`git merge-tree`). Never pushed.

- **combat-feel x integration**: the F7.1 conflict, now against integration itself since first-look landed:
  `cartography_sim.gd` `explore_step()` (three discovery toasts) and `notice_toast_bar.gd` `_category_label()`.
  Same suggested resolution as F7.1. combat-feel has to merge integration and settle it on its branch.
- **scenes x integration**: the F7.2 conflict (inn barks as prose, two implementations): `inn_bubble.gd` `_on_bark()`,
  `inn_evening.gd` `_build_local_player()`, `inn_hud.gd` `add_caption()`. Same suggestion: keep scenes' `InnCaptions`
  helper and port first-look's `float_barks` (no bark floating twice) onto it. scenes must merge integration.
- creator, perf, creatures merge cleanly alone and with each other.
- **creatures x weapons** (and so creatures x combat-anim, which carries weapons): `game/mounts/horse_body.gd`.
  `_set_frame()`: creatures only stores the frame name (the creature builder draws the horse); weapons swaps
  `AiVoxelModels.mesh(MODEL + "_" + f)` per frame. `_place_rider()`: creatures takes `seat_world()` as is ("her back
  carries the seat: it rises and pitches with the gait"); weapons reads the rider's hip height from the rig's rest
  pose (`_hip_h`) and adds its own saddle bob `_bob`. Suggested: creatures' `_set_frame` (no mesh swap; keep the early
  return on an unchanged frame), weapons' `_hip_h` measurement, and drop weapons' `_bob` if creatures' seat already
  rises with the gait (else the rider bounces twice). Needs a riding frame check on the PC.
- **weapons / combat-anim / people / perf in `game/rig/voxel_rig.gd`**: weapons (and combat-anim through it) still
  store the file LF while integration, perf, people, creatures keep CRLF (`* -text`), so every pair with weapons or
  combat-anim conflicts on the whole file; with `-Xignore-cr-at-eol` only the real hunks are left. people x perf:
  `sync_skin()`, as F7.3. Per the PC lead these three land together and are being settled on the PC: note only.

### F9. test_valley_matter_perf: load-sensitive, no regression found (task 2)

Gate: `main-thread matter cost per frame through the fire: p95 <= 4 ms` (budgets.json `site_ladder.main_ms_target`),
plus n > 600 frames, >= 300 steps, > 3000 burning cells at peak (all of those always passed). Each run alone
(one test, `--only`), three rounds alternating the commits, 07:00-08:00 UTC. The box was never quiet: other agents
held the other Godot slots and Python gates; 1-min load average 5 to 19 on 4 cores during the runs.

| Commit | p95 ms per run (load avg before run) | Result |
|---|---|---|
| `3dd7b6eb` | 2.173 (11.7), 3.721 (15.1), 1.334 (12.2) | 3/3 pass |
| `73719551` | 2.259 (10.2), 1.933 (19.4), 2.191 (7.9) | 3/3 pass (the earlier failure did not reproduce) |
| `187b7e51` | 1.217 (13.7), **4.974** (15.3), 2.197 (5.1); and **5.574** inside the 187b7e51 core run | 2/4 pass |

Medians 0.08-0.14 ms on every commit; the matter work itself is identical (1501 steps, peak 58.7k-60.1k burning
cells, 16 % of the house lost, same burn hash). The p95 swings 1.2 -> 5.6 ms on the same commit with the load, and
3dd7b6eb reached 3.7 ms under load 15. Verdict: **busy box, not a real slowdown**: the gate measures wall-clock main
thread time per frame, which a 3-4x oversubscribed shared box inflates. A failure here on the cloud box means
"rerun alone"; the PC's number is the one to trust. (If wanted: the cloud runner could rerun a perf-labelled failure
once before calling it, but that is the owner's call; not changed here.)

### F10. test_ws5b_granary_mesh failed once inside the 187b7e51 core run: load, not real

- `[FAIL] RELIEF: no main-thread slice over 33 ms — 37.89 ms` (18/19), in the core run at load ~10; the test's own
  control frame that run was 89.7 ms ("this box's noise").
- Alone on `d1a0c32f`, twice: 19/19, the same slice 15.30 ms and 1.42 ms. Environmental (shared box); no action.

### F11. test_valley_load_stress: a script error at exit after ALL_PASS (real, caught by the new rule, F8)

- Log, after `VALLEY_LOAD_STRESS ALL_PASS passed=6 failed=0`:
  `SCRIPT ERROR: Static variable does not exist anymore. Since the order in which static variables are destructed is
  arbitrary, ...` `at: LoadTrace.wait_group (res://core/load_trace.gd:28)` followed by
  `ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE`.
- Reproduces every time: 187b7e51 core run, d1a0c32f alone twice (3/3). Exit code 0, so today's gate passes.
- Cause (reading, not bisected with Godot): `LoadTrace.wait_group()` reads the static `pump` Callable; it came in
  with `cd4a1ab7` "P1 perf close-out" (not in 3dd7b6eb or 73719551). A worker group (most likely the barrow/prefetch
  worker started during the valley load) is still running when the test quits, and its `wait_group` runs after
  GDScript statics are torn down; the PagedAllocator line says a WorkerThreadPool group was never waited. The checks
  are all done by then, so the test result is right; the same race could bite on a real quit during a load.
  Owner: prod-perf (wait for / cancel the prefetch group on exit, or make the test wait for it before `quit`).

### F8. Runner: a suite that exits 0 after a script error now fails (task 3, PC lead request)

- Change (on this branch, merged with integration 187b7e51 first): `tools/ci/run_godot_headless_ci.sh` greps each Godot
  suite's log for `SCRIPT ERROR|Parse Error|Failed to load script`; any such line not allowed for that suite in the
  new `tools/ci/script_error_allowlist.txt` (rows: suite TAB regex TAB reason; a row without a reason is rejected)
  makes the suite FAIL (`FAIL (script error, exit 0)`), prints the first lines, and lists them under the summary.
  `tools/ci/run_godot_headless_ci.ps1`: the same rule, reading Godot's own log written with `--log-file` (checked on
  Linux that 4.8-beta5 writes the same lines there), case-sensitive match, temp dir removed at the end.
  **The .ps1 part is untested on Windows** (no PowerShell here); it is ~35 lines, the suite tables are untouched
  (the .sh still parses them: `--list` gives 112 core / 129 full).
- Tested on Linux in a scratch worktree with a probe suite that loads a script with a parse error and exits 0:
  before, PASS; with the rule, `FAIL` with `SCRIPT ERROR: Parse Error: Expected parameter name.`; with an allow-list
  row for it, PASS; a row without a reason stops the runner (exit 2).
- The allow-list starts empty: no suite in the runs so far prints such a line on purpose.
- Suites the rule catches today (exit 0 + script error), from the logs of every run in this report:

  | Suite | Commit(s) | Error line |
  |---|---|---|
  | test_valley_load_stress | 187b7e51, d1a0c32f | `SCRIPT ERROR: Static variable does not exist anymore. ...` at `LoadTrace.wait_group (res://core/load_trace.gd:28)` (F11) |

  (Updated as the baseline core and full runs finish.)

## Session 4 findings

### F12. Trial merge of the unmerged PC tips onto integration `5b5e526d` (tips fetched 12:28 UTC)

Already contained in integration (`git merge-base --is-ancestor`): prod-ui `07f8be36`, prod-mount-b `7460c522`,
prod-scenes `e1295387`, prod-first-look `a0727cc2`. Unmerged: combat-feel `184b168b`, creator `e1f296b8`, perf
`bc09d726`, creatures `9925c8f8`, people `7d280d6c`, combat-anim `1abcc06f`, weapons `38514ecc`.
Sequential merge in that order in a throwaway detached worktree (never pushed), a conflicting tip aborted and skipped;
then every pair (`git merge-tree` on integration + A, then B).

- Clean, alone and in sequence: **combat-feel, creator, perf, creatures** (on top of each other too). The F7/F7b
  conflicts (cartography toasts, notice headings, inn barks, the voxel_rig.gd CRLF rewrite) are gone: those tips have
  since merged integration, and voxel_rig.gd no longer conflicts with any tip.
- **creatures x people** (and so creatures x combat-anim and x weapons, which carry the same horse change); detail
  because creatures is not in the land-together group:
  1. `game/mounts/horse_body.gd`, `_set_frame(f)`: creatures only stores `_frame = f` (her body is drawn by the
     creature builder, no mesh per frame); people/weapons return early on an unchanged frame and swap
     `_mesh.mesh = AiVoxelModels.mesh(MODEL + "_" + f)`. Suggested: creatures' body (no mesh swap, `_mesh` is gone on
     creatures) and keep the early return `if f == _frame: return`.
  2. `game/mounts/horse_body.gd`, `_place_rider()`: creatures takes `seat_world()` as is ("her back carries the seat:
     it rises and pitches with the gait") and afterwards eases `_hip_h` toward the *posed* hips' height; people/weapons
     measure `_hip_h` from the rig's *rest* pose before placing ("not the posed hips: the rise of the posting trot ...
     must not be undone") and add their own saddle bounce `_bob` per gait. Suggested: people's rest-pose `_hip_h`
     (creatures' posed-hips lerp would flatten the posting trot the animator draws), creatures' plain `seat_world()`
     and no `_bob` (creatures' seat already moves with the gait; both would bounce the rider twice). Needs a riding
     frame check on the PC (trot and gallop, side view).
  3. `docs/STYLE_RULES.md`, end of file: creatures adds `## 14. Animals`, people adds `## 15. People` at the same
     place. Suggested: keep both, 14 then 15.
- **Land-together group (weapons, people, combat-anim), being settled on the PC; brief:**
  - integration x combat-anim and x weapons: `game/actors/player/player_controller.gd` `_update_vm()`, the
    `vm.set_shown(...)` condition. Integration (`b84273c2`, first-look round two) added
    `(cam.is_current() or not cam.is_inside_tree())` (hands only before the player's own lens, not in a talk lens);
    combat-anim/weapons added the riding case (`actor.is_riding()`, hidden while `actor.anim.mount_active()`).
    Resolution: one condition with both terms.
  - people x combat-anim: `game/rig/rig_animator.gd` (hunks near `_bow_tremble()` and `_mirror()`),
    `game/rig/rig_stances.gd` (`ATTACKS`), `game/rig/styles/brute.tres` and `default.tres` (pose values, e.g.
    `heavy_overhead_wind` hand_r / lower_arm_r). people x weapons: the same minus rig_stances.gd. Pose tables
    are data both sides retuned: take one side's poses and re-check the frames.

### F13. Shipped world caches: a Linux bake gives the same bytes as the shipped (Windows-baked) files (PC lead request)

- Run 12:50-12:54 UTC on integration `e5dcbf03` (this worktree: `e5dcbf03` merged, `game/` identical), under the slot
  limiter: `GODOT=<godot 4.8-beta5 linux> bash tools/ci/shipped_cache_check.sh`. Exit 0:
  `BAKE: 13 files ({ "craft": 11, "dungeon": 1, "field": 1 }), 5817699 bytes, 132.9 s` and
  `shipped_cache_check: PASS (rebaked bytes equal the shipped ones)`.
- The script compares the rebaked manifest's SHA-256 per file with the shipped `game/shipped_cache/manifest.json`.
  To close the loop I also hashed the shipped `.bin` files on disk against that manifest: all 13 match. So
  Linux bake = shipped manifest = shipped files, per file:

  | File | Bytes | Linux bake vs shipped |
  |---|---|---|
  | craft_146553aad6456b2052eeb3c3.bin | 48600 | identical |
  | craft_17fdc30e7dccd14c4275a958.bin | 20088 | identical |
  | craft_1e3fbef9ef523b349e5cdaa6.bin | 90411 | identical |
  | craft_3dc58546ba3541ca8d949cf1.bin | 99853 | identical |
  | craft_4f4574fe59dc61f469a257e8.bin | 90411 | identical |
  | craft_507c2910ce7524c1043875e6.bin | 42966 | identical |
  | craft_7c0410e0d2a1a60d3015f002.bin | 46623 | identical |
  | craft_c082d814a87bae8a504cc16c.bin | 63845 | identical |
  | craft_c6e2fd2099848d4e1d1ee56b.bin | 83492 | identical |
  | craft_f16ad3f2b06f6cf7b7986c3c.bin | 72813 | identical |
  | craft_fdabca8507f362ba6cb195db.bin | 72905 | identical |
  | dungeon_5cb9665501bb8d892383ddd9.bin | 1662042 | identical |
  | field_51731df61bdee8845874e982.bin | 3423650 | identical |

  content_version 1 both sides; no file missing or extra. No mismatch, so no offsets to give. The bake is
  platform-independent here (float formatting, ordering and compression all agree between Windows and Linux).
- Recheck on `e5dcbf03` (13:00 UTC tips: people `79815131`, combat-anim `80fc3e66`, weapons `30b0d8c5`; prod-perf
  `10e5a20c` is now contained): the same files conflict, the same pairs. Nothing new.

## Session 5 findings

### F14. Trial merge of the unmerged PC tips onto integration `0df08346` (tips fetched 17:40 UTC)

Tips ahead of integration (`git rev-list --count`): people `debff8c3` (2), creatures (5; tip `825bf9e8` is WIP, so its
newest non-WIP commit `c3c86513` was used), combat-feel `a0f7740d` (8), weapons `e419ea4a` (8), perf `a6be8e39` (5),
scenes `a2516ca7` (5), first-look `aa2dc8aa` (9), and `project-thread-izc7iu` `4d8c51cd` (1, hamlet ground cover, which
the lead names as heading for integration). combat-anim, creator, ui, mount-b and the other project threads are 0
ahead; `project-thread-vx9ycs-{combat-anim,perf,weapons}` are already contained in weapons / perf. Each tip alone onto
integration, all of them in sequence in a throwaway worktree (never pushed), and every pair (`git merge-tree`).

- Clean alone, in sequence and pairwise: **people, creatures, combat-feel, weapons, perf, scenes, izc7iu**. The F12
  conflicts (horse_body.gd, STYLE_RULES.md, the rig pose tables) are gone: people, weapons and combat-anim landed in
  `38439304` and creatures in `5c7e1292`.
- **One conflict: `prod-first-look` x integration, `game/scenes/inn/inn_hud.gd`, `update_from(a, delta)`** (and so
  first-look x every other tip). Integration (`b9469847`, P5 creator round three, CC33-CC34) still draws the inn's own
  bars (`_set_bar("hp"/"st"/"will")`) and passes the discipline's weapon to the spell line:
  `_set_spell(int(scene.spell), String(a.stance), String(disc.call(&"hud_line")) if disc != null else "")` with
  `disc := a.get_node_or_null(^"InnDiscipline")`. first-look (`2543d461`, "One HUD from the valley into the Flagon")
  replaced the bars with the valley's `HeroPlates` (`_plates.feed(...)`), syncs the weapons every 0.25 s and fades the
  spell panel when magic is not in use (`_magic_s`), calling `_set_spell(int(scene.spell), String(a.stance))`.
  The rest of the file merges by itself: `_set_spell(idx, stance, weapon := "")` keeps integration's third parameter
  and signature key `"%d|%s|%s"`, plus first-look's `_magic_s = MAGIC_SHOW_S` on a change; first-look deleted
  `_set_bar`/`_bars`, so integration's three `_set_bar` lines must go.
  Suggested resolution: first-look's block, with integration's discipline line folded into its `_set_spell` call:
  ```
  var wl := float(w.cur) / maxf(1.0, float(w.max))
  _plates.feed(delta, a.vitals.hp / maxf(1.0, a.vitals.max_hp), a.vitals.stamina / maxf(1.0, a.vitals.max_stamina), wl, false)
  _loadout_t -= delta
  if _loadout_t <= 0.0:
      _loadout_t = 0.25
      _sync_weapons(a)
  var disc := a.get_node_or_null(^"InnDiscipline")   # P5 creator: the discipline's weapon named over the stance
  _set_spell(int(scene.spell), String(a.stance), String(disc.call(&"hud_line")) if disc != null else "")
  _magic_s = MAGIC_SHOW_S if wl < 0.99 else maxf(0.0, _magic_s - delta)
  _spell_panel.modulate.a = move_toward(_spell_panel.modulate.a, 1.0 if _magic_s > 0.0 else 0.0, 3.0 * delta)
  ```
  Design point for the owner of the inn HUD: the discipline's weapon now sits on a panel that fades out when magic
  is not in use, so it is seen only while casting (a sword discipline might want it in the weapons plate instead).
  Gate to rerun after the merge: `test_character_creator` (CC33-CC34) and first-look's `test_flagon_first_minute`.

### F13b. Shipped caches on `0df08346`: Linux bake still byte-identical (PC lead request, INBOX 12:44)

- `game/shipped_cache/` is unchanged since `e5dcbf03`, but 204 game files moved (creatures, bodies, weapons, dungeon
  bestiary, hamlet), so the check was rerun rather than assumed: `GODOT=<slot wrapper> bash tools/ci/shipped_cache_check.sh`
  at 18:05 UTC, exit 0, `BAKE: 13 files ({ "craft": 11, "dungeon": 1, "field": 1 }), 5817699 bytes, 164.4 s`,
  `shipped_cache_check: PASS (rebaked bytes equal the shipped ones)`; the 13 shipped `.bin` files on disk also hash
  to their manifest rows. So nothing merged since e5dcbf03 changed what the field, crafts or dungeon generate, and a
  Linux bake equals the Windows bake. (prod-perf's round five ships a new set of caches, terrain included: checked
  with its delta below.)

### F15. Trial merge of the unmerged PC tips onto integration `292dada3` (tips fetched 19:40 UTC)

Ahead of integration: people `32a989b8` (4), creatures `6d90f446` (11), weapons `27783717` (18), perf `4e13b6f0` (6),
first-look `a0da56c2` (14), combat-anim (5; tip `fcf1b1d5` and `54c3eb86` are WIP, newest non-WIP `23e54e92`, which
weapons already contains), and, although the lead dropped them from the test list as merged, combat-feel `f4c907f6`
(2) and scenes `8c5c8471` (2) have newer commits, so they were put through the (git-only) trial merge too.
izc7iu, creator and the vx9ycs threads are contained. Alone, in sequence and every pair, in a throwaway worktree.

- Clean: **people, creatures, weapons, first-look, combat-anim, combat-feel**, also with each other. first-look has
  merged integration and settled F14's `inn_hud.gd` itself.
- **perf x integration** (and so perf x every tip), two files:
  1. `game/scenes/valley/valley_economy_binding.gd`, `after_world_ready()`: integration (`0cfc9984`, cloud D
     safety2) added `ArrivalCardT.of(host).call(&"watch", host.get("world"))` after `ValleyMounts.of(host).build(...)`;
     perf added `LoadTrace.add("economy.mounts", lt)` at the same line (with its other load-trace spans). Resolution:
     keep both, perf's `LoadTrace.add("economy.mounts", lt)` first (it closes the mounts span), then the arrival card.
  2. `game/world/grammar/voxel_overworld.gd`, end of `_start_far_rows()` / the new `_start_far_quads()`: integration
     (`322c9af9`, cloud D region) ends the rows call with a local `n` (`var n := RING_N`, same value) and changed the
     ring colour to world-position arguments (that line merges by itself); perf splits `_build_far_ring()` into
     `_start_far_rows()` (rows on a worker, stored in `_far`), `_start_far_quads()` and `_finish_far_ring()`.
     Resolution: perf's side of the hunk (`RING_N, -1, true, "voxel far ring")` and the new functions), keeping
     integration's `_ring_colour(...)` line; `n` and `RING_N` are equal there. After the merge run test_shipped_cache,
     test_valley_site_draw and shipped_cache_check (perf ships new cache files, terrain included) on the result.
- **scenes x integration**: `game/tests/wave7_hamlet/test_wave7_hamlet_stations.gd`, `_run()`, where the player stands
  by the notice board. Both repaired the same check: integration carries cloud I's `caff4421` (search 8 spots at
  1.4/1.0/0.7 m for one where the board is nearer than any resident), scenes `8c5c8471` calls its own `_clear_side()`
  helper (auto-merged further down). Resolution: one of them; scenes owns the hamlet, so its `_clear_side()` line,
  dropping cloud I's loop, then run the suite twice (it is a core row on this branch now).

### F8b. Script-error rule: finished, in both runners (task 3, INBOX 05:02)

- One implementation, `tools/script_error_check/script_error_check.py`, called by both runners:
  `tools/ci/run_godot_headless_ci.sh` (greps the suite's captured output) and `tools/ci/run_godot_headless_ci.ps1`
  (passes `--log-file <tmp>` to Godot and checks that file; the .ps1 prints `FAIL (script error)` and fails the run).
  A Godot suite that exits 0 but logged `SCRIPT ERROR` / `Parse Error` / `Failed to load script` / `Compile Error`
  fails unless `tools/ci/script_error_allowlist.txt` has a row for that suite (suite TAB regex TAB reason; no
  wildcard, a row without a reason stops the run). The checker's pytest suite is a data_tools gate (56 gates on this
  branch, 55 on integration).
- Verified on Linux with real Godot: `tools/script_error_check/selftest_godot.sh` **7/7** on `0df08346` (parse error +
  exit 0 fails; runtime error + exit 0 fails; clean passes; exit 1 fails; a row lets its own suite pass; a row does not
  cover another suite; a row without a reason stops the runner). This session gave the self-test a `SELFTEST_TIMEOUT`
  (default 900 s): its fixed 120 s guard expired while the slot wrapper was still waiting for a slot.
- **The .ps1 half is untested on Windows** (no PowerShell here). Note for the PC: the rule needs Python even with
  `-SkipPython` (it runs `python -I -B` per suite; the runner stops at the start if the allow-list check cannot run).
- **Suites that need the allow-list today: none.** No script-error line in any log of this session: the 54 core suites
  on `0df08346`, the people / creatures / scenes tip deltas, and (as they come) the `292dada3` runs. F11
  (`test_valley_load_stress`, a static torn down under a worker at exit) did not recur on e5dcbf03 or 0df08346; it
  was intermittent, so a recurrence will now show as `FAIL (script error, exit 0)`: the owner (prod-perf) should fix
  the exit race rather than allow-list it. The allow-list therefore ships with its header only.

## Session 6 findings

### F17. Trial merge of the unmerged tips onto integration `ef298243` (tips fetched 02:30 UTC 2026-12-18)

`git branch -r --no-merged origin/claude/overhaul-integration`, skipping cloud-c-*, cloud-hub, the old job-*/offload-*
branches (2026-12-10..13, long superseded) and the DEBUG thread (`vx9ycs-debug`, "never merge"). Tips (commits ahead):
scenes `74a6c53d` (22), first-look `e248c1ab` (1), perf `7cee2c1a` (1), creatures `1d340b68` (1), weapons `9840c504`
(49; contains combat-anim `be250d41` and the vx9ycs weapons/combat-anim threads), combat-feel `96de5bd3` (8), people
(tip `b80cf808` is "Work in progress", so its newest non-WIP `b23aaaef`), cloud-f-settlements `29c6de2a` (contains
prod-settle `e3081a21`), cloud-d-sitecost (tip `61e934e4` is WIP, so `c49376f4`), cloud-d-shape `1fe7479c`,
ci-actions-budget `8ec8b98d`, project-thread-4vobnw `594f0362` (STATUS_J doc only). Each alone onto integration
(`git merge-tree`), every pair (integration+A, then B), and all in sequence in a throwaway worktree (never pushed).

Clean alone: everything except scenes. Clean in every pair: first-look, creatures, f-settlements, d-sitecost, d-shape,
ci-actions-budget, 4vobnw. Conflicts:

1. **scenes x integration**, `game/scenes/valley/living_valley.gd`, `action_context_interact()`. Scenes (round seven,
   `87980049` "E / T follow the one rule (InteractPick)") replaced the whole chain of interact tests with
   `if ValleyTalk.of(self).is_open(): return` / `if use_interact_target(interact_target()): return`. Integration
   (cloud F, `c8e034cc`, `854a6f29`, `42f3e42a`) added three region-only lines to the old chain:
   `SettlementServices.interact(self, pos)`, `SettlementTalk.interact(self)`, `SettlementEntrances.interact(self, pos)`.
   Suggested: scenes' side, then keep cloud F's three lines after `use_interact_target(...)` inside `if not _in_dungeon:`
   (they do nothing with the region off); later cloud F can make them InteractPick candidates. Rerun after the merge:
   test_settlement_services, test_settlement_reasons (both call them), scenes' interact suites.
2. **scenes x combat-feel and scenes x weapons**, `living_valley.gd`, `_on_hero_strike()` and `_begin_melee_swing()`
   (and the body of `_land_melee_swing`). Scenes `e455f4a4` moved the hero's swing verbatim into
   `game/combat/dungeon_fight.gd` (DungeonFight: `perform_swing`, `on_strike`, `begin_swing`) and left one-line
   delegations; combat-feel round six/seven (`0b3f6782`, `96de5bd3`) edited the old bodies: the staff's blow
   (`_staff_strikes(fsm)` gate in `_on_hero_strike`, staff `damage_mult` from `family_extras("spell_staff")`,
   `thrust_reach_m` for thrusts); weapons added `weapon_trail_vfx.lens = player_ctrl.cam if in_hand else null`.
   Suggested: scenes' delegations, and port those four changes into DungeonFight's `on_strike` / `begin_swing`
   (`_staff_strikes` / `staff_blow_wanted` stay on LivingValley, called through the host). Not a textual choice: a
   merger who takes "theirs" silently drops combat-feel's staff blow. Rerun test_overhaul_p6b_live_combat,
   test_combat_sys, combat-feel's staff suites.
3. **scenes x combat-feel** (and x perf), `game/world/dungeons/dungeon_occupants.gd` `plan()` and
   `dungeon_bestiary.gd` (`setup()`, the vars, `_build_arenas()`). Both added "a place's own roster": combat-feel
   reads it from the plan (`roster_of(built.plan)`, the site's pack), scenes passes it in (`roster: Array = []`, the
   Sunken Vault's skeletons). After a textual merge `plan()` has both a parameter `roster` and a local `var roster`
   (a parse error). perf (round six) moved the bestiary's planning to a worker (`pre_planned`, `plan_data()`).
   Suggested: in `plan()`, `var lines: Array = roster if not roster.is_empty() else roster_of(bp)` after `bp` is read,
   loops over `lines`; in the bestiary keep perf's `pre_planned` and scenes' `_roster`, give `plan_data()` a
   `roster` argument passed to `DungeonOccupants.plan`, use `pre_planned` only when `_roster` is empty, and in
   `_build_arenas()` `_roster if not _roster.is_empty() else DungeonOccupants.roster_of(built.get("plan", null))`.
   Rerun test_dungeon_roster, test_barrow_halls, test_pack_rules, the vault suites, test_zero_raw_rng_determinism.
4. **perf x combat-feel**, `game/scenes/valley/valley_world.gd`, `_start_dungeon_prefetch()`. combat-feel reads seed,
   theme, biome and pack from `dungeon_spec` and keeps `out := [null, {}, {}]`; perf adds a fourth slot for the
   bestiary plan (`out := [null, {}, {}, {}]`, `out[3] = DungeonBestiary.plan_data(...)`). Suggested: combat-feel's four
   lines with perf's four-slot `out` (the rest auto-merges; the trial did exactly this). Note: perf's `plan_data` then
   ignores combat-feel's pack roster unless point 3's `roster_of(plan)` is inside `DungeonOccupants.plan`, which it is.
5. **weapons x people**, `game/rig/rig_style_defaults.gd` `_default()` `p[&"ride"]` and the generated
   `game/rig/styles/default.tres` / `brute.tres` `ride` rows. Integration has thighs `(-100, -4, -37)`, shins
   `(116, 0, -24)`; combat-anim (in weapons, `74d62bac`) changed to the lead's long leg `(-58, -4, -30)`,
   `(84, 0, -18)`, feet `-30`; people (`ecf539bc`) only spread the knees a little more `(-100, -4, -40)`,
   `(116, 0, -28)`. Suggested: weapons' values (the lead's 12-17 decision), then regenerate the .tres files from
   the defaults rather than hand-merging them; people checks on the PC whether its wider spread is still needed for the
   new body's barrel. Frame check (riding, side and front).

## Session 7 findings

### F18. Trial merge of the unmerged PC tips onto integration `abe8c832` (tips fetched 09:15 UTC 2026-12-18)

Tips with commits not in integration (`git log origin/claude/overhaul-integration..<tip>`): combat-anim `ef0951e5`
(59, already merged abe8c832), weapons `e6a273a0` (53), perf `fdebec89` (7, merged abe8c832), creatures `50e2912d` (7),
settle `7c800e95` (11, carries cloud F `bbaffaa7`), first-look `46116173` (4), scenes `487f31f0` (1), combat-feel
`4f80cbb3` (6), people (tip `cbf7a4e4` is "Work in progress", so newest non-WIP without WIP ancestors `b23aaaef`).
No commits ahead: creator `e1f296b8`, ui `07f8be36`, mount-b `7460c522`. Tips move while this runs (combat-anim and
perf each merged abe8c832 between 09:10 and 09:15); the shas above are the ones tested.

Each alone onto abe8c832: all clean except **combat-feel**. Every pair (integration+A, then B, `git merge-tree`):

| Pair | File | Where | Suggested resolution |
|---|---|---|---|
| combat-feel x integration (and so x every tip) | `game/scenes/valley/living_valley.gd` | `_on_hero_strike()`, `_begin_melee_swing()`, `_land_melee_swing()` | F17 point 2: keep integration's one-line delegations to `DungeonFight` (`game/combat/dungeon_fight.gd`) and port combat-feel's staff blow (`_staff_strikes(fsm)` gate, staff `damage_mult` from `family_extras("spell_staff")`, `thrust_reach_m`) into `DungeonFight.on_strike` / `begin_swing`. Taking "theirs" drops the staff blow; taking "ours" too. Best done by combat-feel merging abe8c832 itself |
| combat-feel x integration | `game/world/dungeons/dungeon_occupants.gd` `plan()`, `dungeon_bestiary.gd` `setup()` / `_build_arenas()` / `plan_data()` | the place's own roster | F17 point 3 (unchanged): one `lines` = passed-in roster, else `roster_of(bp)`; bestiary keeps perf's `pre_planned` and scenes' `_roster` |
| combat-feel x perf | `game/scenes/valley/valley_world.gd` `_start_dungeon_prefetch()` | seed/theme/biome/pack from `dungeon_spec` vs the 4-slot `out` | F17 point 4: combat-feel's four lines with perf's `out := [null, {}, {}, {}]` |
| weapons x combat-anim | `game/combat/dungeon_fight.gd` `begin_swing()` | `trail.lens = ctrl.cam if in_hand else null` | same code on both sides, only the trailing comment differs: take either |
| perf x settle | `game/world/grammar/voxel_craft_job.gd` `_grow()` | the out-of-bounds `keys[i]` for a one-part job from `RegionSites.prefab` | both fix the same bug: perf `6b6514bd` skips the user cache (`{}`), cloud F `bbaffaa7` keys by the part (`key_of(st)`). Region-only either way. Take cloud F's if region prefabs should hit the cache (it is the newer and keeps `pf_hits` honest), else perf's; not both. Rerun test_settlement_build, test_region_valley_build, test_valley_load_stress |
| weapons x people (b23aaaef) | `game/rig/rig_voxel.gdshader` `fragment()` | wood/leather sheen | weapons `82871b59` adds `else if KIND_WOOD: spec = 0.10`, people `ecf539bc` adds `uniform float leather_spec = 0.06` and `else if KIND_WOOD: spec = leather_spec`. A textual merge keeps BOTH branches (the second is dead code). Keep people's uniform and one branch; the lead picks the default (0.06 or 0.10) on frames. Frame check: hands, boots, hafts |
| weapons/combat-anim x people | `game/rig/rig_style_defaults.gd` `_default()` `p[&"ride"]`, `game/rig/styles/default.tres`, `brute.tres` | ride pose legs | F17 point 5 (unchanged): weapons' long leg (the lead's 12-17 decision), regenerate the .tres from the defaults |

Sequential trial (integration, combat-anim, weapons, perf, scenes, first-look, creatures, settle, people, then
combat-feel) in a throwaway worktree, never pushed, resolved as suggested above: everything up to people merges;
combat-feel stops on the four files of its rows.

### F19. test_combat_sys fails on integration `abe8c832` / `07954815`: stale numbers after the accepted timing table (real)

- Result: `COMBAT SYS: 120 checks, 12 failed`, exit 12, plus `SCRIPT ERROR: Out of bounds get index '0' (on base:
  'Array[Dictionary]') at: _combo (res://combat/systems/tests/test_combat_sys.gd:342)` (the `combo_reset` event list is
  empty because the window moved). Failing checks, all in "combo chains and rhythm": first press Right Slash 14
  stamina; on the beat 11.2; off the beat 16.1 finisher; wrap to step 0; combo_step x4; the buffered press; window_missed
  reset; the restart; heavy 30-tick wind-up 30 stamina. Deterministic (tick-based, 1.3 s); rerun alone queued.
- Cause: `data/combat/profiles.json` arming_sword third-person light r 20 -> 22, heavy w 30 -> 32 / r 28 -> 32, stamina
  14/30 -> 17/33, `chain_from_f` 8 -> 12, `cancel.recovery_from` 12 -> 14: commit `f4c907f6` "Swing timing by weight
  ... (the lead's accepted table)" (combat-feel round six). `_combo()` in test_combat_sys.gd hard-codes the old values
  (`14.0`, `16 + 6 + 8`, `30`, `30 + 7 + 28 + 12`). It reached integration inside the scenes merge `360a1f03` (scenes had
  merged combat-feel round six), so first bad integration head is `abe8c832`; it passed on `0df08346` (this lane's
  core run). No tip changes test_combat_sys.gd (checked combat-feel, combat-anim, weapons, scenes).
- Not environment. The game is as the lead wanted; the test is stale. Suggested fix (combat-feel, game/combat/ is a PC
  lane's): read the numbers in `_combo()` from `CombatProfiles.resolve("arming_sword", ...)` (light w/a/r, stamina,
  `chain_from_f`) instead of literals, or set them to 17 / 16+6+12 / 32 / 32+7+32+12 (and the window close 12 after the
  recover if that rule is unchanged), then guard line 342 with a size check so a miss is a failed check, not a script
  error.

### F13c. Shipped caches on `07954815`: a Linux bake is byte-identical (INBOX 12:44)

`tools/ci/shipped_cache_check.sh` on this branch at `9671bb9e` (= integration `07954815` + this lane's CI files):
`14 files, 30772094 bytes shipped ... PASS (rebaked bytes equal the shipped ones)`. The generator does not depend on
the platform (third time: F13 on e5dcbf03, F13b on 0df08346).

### F8c. Script-error rule on `07954815`: proven again

`tools/script_error_check/selftest_godot.sh` through the slot wrapper: **7/7** (parse error + exit 0 fails; runtime
error + exit 0 fails; clean passes; exit 1 fails; a row lets its own suite pass; a row does not cover another suite; a
row without a reason stops the runner). The rule caught a real one in this core run (F19's script error at
test_combat_sys.gd:342, behind a non-zero exit). The .ps1 twin is unchanged and still untested on Windows: no
PowerShell on this box, and fetching one was refused by this session's permission policy. The PC lead should run
`powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1 -SkipPython` once on this branch (needs
Python on PATH even with -SkipPython).

### F20. test_ws9_census_hamlet: 27 fewer baked prop parts in the hamlet (real)

- 07954815: `[FAIL][min_baked_parts] baked_parts = 428 (at least 450)`, in the core run and alone (load_ms 169,961 and
  177,479). ef298243 (scratch worktree, same box): baked_parts 455, 16/16. Every other census number is equal
  (mesh_surfaces, shadow_surfaces, geometry, materials, omni, estimates), so fewer props are baked, not fewer drawn.
- Commits between them that touch the hamlet: scenes `8c5c8471` (Hamlet is Halungard, one field; activity stations,
  hamlet_demo, living events), `bfed5e86` (hamlet stations keep clear of the post), `301c58d2` (residents past 12 m leave
  physics), `664adde0`, `e87de210`, `487f31f0` (tests wait on the scene: the census may now be taken before the last
  bake). All came into integration with the scenes merge `360a1f03` (abe8c832) except `487f31f0` (07954815).
- abe8c832 (= ef298243 + the scenes merge `360a1f03`, before `487f31f0`) gives 428 too, so the scenes round seven/eight
  commits did it, not the test's new wait. Either fewer props by design (scenes lowers
  `min_baked_parts` with the measured number) or props now escape the baker (a draw-call regression). Owner: scenes.

### F21. test_talk_face_hamlet H1: a walking resident slides 0.24 m after the talk opens (real)

- 07954815: `CHECK FAIL H1 a walking resident stops within 20 frames ... under 0.1 m/s on frame 20, slid 0.237 m` (core)
  and `frame 21, slid 0.248 m` (alone); limit slide < 0.15 m. ef298243: PASS (same box, same load).
- Likely cause, `e87de210` (scenes, the lead's round-eight ruling): `HamletShadowCasters` sets `pose_every =
  UNSEEN_EVERY_S` (1.0 s) for residents past 25 m that no player looks at; `HamletNpcActor` sums `_pose_accum` and
  steps with the whole sum. When the talk holds the resident (`held` -> `sim`, `every` 0), the `every > 0.0` guard
  leaves `_pose_accum` as it was, so the first full-rate step moves the resident by up to a second of walking at once.
  The test picks a walker anywhere, then stands the player beside it, so it can catch one on the slow step.
- Suggested fix (scenes, `game/world/hamlet/hamlet_shadow_casters.gd`): when `every` drops to 0 because the resident is
  held (or simulated), clear `_pose_accum` (a held resident stands anyway), or make the catch-up step not move a held
  resident. Not a test change: a player who walks up to a far resident and talks would see the same jump.

### F22. Trial merge of the unmerged PC tips onto integration `c8ac3ee2` (tips fetched 12:35 UTC)

Integration moved twice during this session (2b115976 ~10:45, c8ac3ee2 ~12:30; no INBOX entry yet for either). Tips
ahead of c8ac3ee2: combat-feel `5d9b6caa` (2), perf `e45133b4` (1), scenes `f1910c0c` (6), weapons `4ff9e862` (5),
creatures `cc1038e1` (4), settle `24ada39c` (4), people `9cb7deff` (21; its newest commit is a merge of integration,
not WIP, but 3 of the 21 are "Work in progress"). None ahead: combat-anim, first-look, creator, ui, mount-b.

- Every tip but settle merges alone onto c8ac3ee2, every pair among them merges, and all six in sequence merge with
  no conflict (throwaway worktree, never pushed). F17/F18's swing, roster, prefetch, ride-pose and shader conflicts are
  gone: the lanes merged integration themselves (combat-feel 316adc4e, combat-anim ef0951e5, people 28a14763 merge).
- **settle x integration**, `data/world/settlement_rules.json` `plots`: settle r3 (tighter hamlets) sets
  `jitter_setback_m` 2.5 -> 1.25, `gap_m` 2.0 -> 1.0, adds `retry_step_m` 1.5 and `yard_half_m`; integration (cloud F
  `9ea44d67` via 9109186c) added `water_slack_m`, `water_patience`, `sight_m`, `yard_room_m`, `yard_relief_m`.
  Suggested: the union of keys with settle's values for the four it changed; then rerun test_settlement_planner (its
  rural_spread, water-work and sight gates over seeds 1-8 were tuned with the old gaps), test_settlement_dress,
  test_settlement_build, test_region_places, and shipped_cache_check only if the region is on in a cache (it is not).
- Settle should merge c8ac3ee2 itself; the rest are ready to merge as far as text goes.

### CI rows: cloud I's five suites and which of the 168 others deserve a row (INBOX 17:31)

**The five repaired suites are in the tables** (`tools/ci/run_godot_headless_ci.ps1`, which the .sh parses; on this
branch since session 5): core `test_wave7_hamlet_stations`, `test_swim_and_needs`, `test_input_and_prefs_wiring`,
`test_living_valley_integrated`; full `test_grand_full_game_e2e`. On 07954815 all four core rows pass, no script error
(seconds on this loaded box: 152, 27, 27, 299 incl. slot wait; living_valley_integrated is the slow one, ~4-5 min here).

**The other suites outside CI.** At c8ac3ee2 there are 229 `test_*.gd` suites in no table: 188 that existed when
cloud I swept (5c7e1292; 168 clean + its 20 listed failures) and 41 new since (region, settlement, interact pick,
dungeon roster, rig/figure gates). Ranked on: does it cover code that is changing now and a player reaches (valley,
inn, hamlet, combat, rig, people), is it deterministic, and is it short. 28 of the shortlist ran alone here on
07954815, **28/28 PASS**, seconds measured by the runner (Godot time only):

| Recommend | Suites (seconds) | Why |
|---|---|---|
| **core** (fast, live code, ~6 min together) | test_combat_rules (2), test_combat_profiles (2), test_projectile_aim (3), test_overhaul_p6a_weapons (3), test_combat_impact_feel (2), test_combat_feel_integrated (1), test_creatures (9), test_hero_look (4), test_rng (0.2), test_presenter (1), test_soak_shock (9), test_attribution (7), test_r104_materials (1), test_camera_lock_mouse (2), test_actor_fade_and_stick (2), test_two_players (11), test_overhaul_p5_locomotion (23), test_house_back (42), test_followups (53), test_mouse_capture_modals (52) | combat tuning, which moves every round (F19), player controller and camera, creatures kit, matter attribution; each under a minute |
| **core, slower** (1-2 min each) | test_combat_blow_order (114), test_combat_live_rules (111), test_yard_animals (69), test_traits (68), test_character_creator (102), test_door_burn (86) | live valley combat order and rules, the creator, fire through doors |
| **full** | test_village_fixes (258), test_knobs (332), test_first_look (116 incl. wait), test_strike_window (~380 incl. wait), test_dungeon_roster (~270 incl. wait) | valuable but 4-6 min each here |
| **lane-owned, add when the lane says it is stable** | test_interact_pick, test_valley_interact_pick, test_inn_interact_pick (scenes), test_barrow_halls, test_pack_rules (combat-feel / scenes), test_settlement_* (12, settle / cloud F: 13/13 PASS here on the settle tip), test_region_* (8, the lead runs them on Windows), test_canopy_fade, test_creature_voices (F16 13/14 earlier) | they move every round; a row now would turn other lanes red for work in progress |
| **no row** | test_hand_grip (35/777 open by design, combat-anim README), test_weapon_fit, test_arm_clear (open counts tracked by combat-anim), the ~110 `*_integrated` milestone suites (livelihoods, crafting guilds, travel, politics, world/*: systems the valley does not reach), cloud I's 20 failing ones until their owners decide | red by design or not reached by the game |

Not yet timed here (queued): test_inn_captions_prose, test_launcher, test_valley_grounding, test_ui_strings,
test_l10n_runtime_bridge, test_coverage, test_grammar_fixes, test_ripples_headless, test_interact_pick, test_pack_rules,
test_canopy_fade, test_settlement_planner, test_region_pages. The rows are not added: the lead picks from this table.

### Delta on integration `c8ac3ee2` (this branch at `21460b0b`, suites run alone through the slot wrapper)

data_tools **56/56**; shipped_cache_check **PASS** (14 files, 30,772,094 bytes, Linux bake byte-identical). Godot delta:
63 suites (every suite whose test file changed since 07954815, the rig / combat / matter / census / settlement / region
suites the merges touched, and F19-F21): **54/63 pass**. Failures:

| Suite | Result | Verdict |
|---|---|---|
| test_combat_sys | 108/120 + script error | F19, unchanged |
| test_ws9_census_hamlet | baked_parts 428 < 450 | F20, unchanged |
| test_talk_face_hamlet | H1 slid 0.269 m | F21, unchanged |
| **test_ws9_census_valley** | `WS9BarrowFactionTwin.mesh_surfaces` 7 (budget 6), `.shadow_surfaces` 7 (6), `geometry` 29 (27), `mesh_surfaces` 31 (29) | **F23 new, real**: passed on 07954815 (core). The barrow faction twin gained a surface; c8ac3ee2 brought combat-feel's skeleton_risen mapping (`fd177ba2`, "skeleton_risen mapped behind CreatureLibrary.has") and creatures' skeleton. Owner combat-feel / creatures: raise the census budget with the measured number if the new skeleton is wanted in the valley twin, else keep the twin on one surface. Rerun on the newest head below |
| **test_strike_window** | crash, signal 11, after `ERROR: /root: The caller thread can't call the function propagate_notification() on this node` | **F24 new**: passed on 07954815 + combat-feel tip (10:23). A thread touching the scene tree (perf's threaded work or a worker in the valley load). Rerun alone below; real if it repeats |
| test_overhaul_p6b_live_combat | 8/10 (P6B-08, P6B-09) | known open (INBOX 18:58, integ-fix) |
| test_hand_grip | 777 checks, 35 failed | known open count (combat-anim README: 35) |
| test_arm_clear | 604 checks, 12 failed | known open count (combat-anim README: 12) |
| test_weapon_fit | 786 checks, 10 failed (known count), then killed by the 900 s guard after its last line | known count; the timeout is the loaded box (no row in CI) |

### F25. Trial merge of the unmerged PC tips onto integration `4881c47a` (tips fetched 14:15 UTC)

Integration moved to `4881c47a` (~13:30-14:00: settle r3, perf, creatures, scenes, combat-feel round nine, weapons; no
INBOX entry). Tips ahead: combat-feel `bcaf96c5` (4), combat-anim `32a1c994` (5), perf `c0be7c8b` (2), scenes `e0bc45b3`
(2), first-look `03fe79ac` (4), weapons `dfe22710` (2), creatures `853e7342` (5), people `c5f8fee5` (23; newest commit
a merge of 4881c47a, not WIP). None ahead: settle, creator, ui, mount-b.

**No conflict at all**: each alone, every pair, and all eight in sequence merge cleanly onto 4881c47a (throwaway
worktree, never pushed). F22's settlement_rules.json conflict is gone (settle merged in 31313d58). data_tools on the
all-eight tree (with this branch's gate): **56/56**. Text merges cleanly; the Godot gates of the combined tree are the
tips' own (not run here as one tree).

### F23. test_ws9_census_valley: the barrow faction twin draws more multimeshes (real; draw calls)

Census diff against 07954815 (passes): c8ac3ee2 `WS9BarrowFactionTwin` multimesh 4 -> 6 (instances 218 -> 224),
mesh_surfaces 5 -> 7, shadow_surfaces 5 -> 7, so valley mesh_surfaces 29 -> 31 (budget 29), geometry 27 -> 29 (27).
On 4881c47a: twin multimesh 5 (221 instances), valley mesh_surfaces 30, geometry 28: still over by one. Each new
multimesh holds 3 instances: a new body kind in the barrow's twin (the risen skeleton mapped behind
`CreatureLibrary.has` in combat-feel `fd177ba2`, creatures' skeleton variants). Not load: geometry counts. Owner
combat-feel with creatures: fold the new kind into an existing multimesh (or one per kind, not per variant), or raise the
budget by the lead's word. First bad: c8ac3ee2's merges of combat-feel `53e70a16` / creatures (not bisected further).

### F24. test_strike_window: one crash (signal 11) on c8ac3ee2, passes on 4881c47a

c8ac3ee2: crash after `ERROR: /root: The caller thread can't call the function propagate_notification() on this node`
(a worker thread touching the tree). 4881c47a: PASS (481 s incl. slot wait). Intermittent; the error line means a real
thread-safety slip somewhere in the valley load (perf's threaded mesher or a prefetch). Watch; owner perf if it repeats.


### F26. F25 plus worldgen: nine tips, still no conflict; overlaps and native rebuilds (second helper, 14:10 UTC)

- Python gates on the integration head itself (`4881c47a`, detached worktree): data_tools **55/55**, overhaul_checks
  exit 0 (rig_scale and road_vignettes PASS, gear_clearance / ground_confetti / perf_budget / ui_layout NEEDS_PC).
- The new lane **prod-worldgen** `c95ec0b1` (14 ahead; Chronicle worldgen v2, its bridge to region settlements, a
  `world.generator` knob in `data/config/schema.json`) was not in F25's list. With it the nine tips (combat-anim
  `32a1c994`, combat-feel `bcaf96c5`, creatures `e9063a51` (one README commit newer than F25's `853e7342`),
  first-look `03fe79ac`, perf `c0be7c8b`, scenes `e0bc45b3`, weapons `dfe22710`, worldgen `c95ec0b1`, people
  `c5f8fee5`) merge with **no conflict**: alone, every pair, and all nine in sequence (`git merge-tree`).
- Files two tips change (clean text merges; look at them when the second lands): `game/rig/voxel_rig.gd` (people,
  weapons); `game/world/grammar/voxel_craft.gd` (creatures, worldgen: both can change what the craft bake makes, so
  shipped_cache_check after each); `game/scenes/inn/inn_evening.gd` and `game/scenes/launcher.gd` (first-look, perf);
  `game/world/settlement/settlement_planner.gd` (worldgen; region only).
- Native rebuilds a merge brings: perf (`gdx/src/voxel_volume.*`, new Windows realm_voxel DLLs), people
  (`gdx_figure/src/figure_sculptor.cpp`, realm_figure DLLs), worldgen (`chronicle/src`, `chronicle/gdx/src`, chronicle
  DLLs and 30 regenerated goldens under `chronicle/tests/goldens/`).

### Delta on integration `4881c47a` (this branch at `a13026b9`; suites alone through the slot wrapper)

data_tools **56/56** (this branch; 55/55 on integration itself, F26); shipped_cache_check **PASS** (14 files,
30,772,094 bytes, byte-identical Linux bake). Godot: 48 suites (F19-F24, rig, census, vault, dungeon, flagon, region,
settlement, valley load, first ten minutes, creature voices): **42/48 pass**.

| Suite | Result | Verdict |
|---|---|---|
| test_combat_sys | 108/120 + script error | F19 |
| test_ws9_census_hamlet | baked_parts 428 | F20 |
| test_talk_face_hamlet | H1 slid 0.295 m | F21 |
| test_ws9_census_valley | mesh_surfaces 30 (29), geometry 28 (27) | F23 |
| test_overhaul_p6b_live_combat | 8/10 (P6B-08, P6B-09) | known open |
| **test_flagon_first_minute** | 3/6: `[FF05] coming in: ... near the lens 19 %`, `[FF01] the valley's quiet HUD in the inn -- vitals 0.35 weapons 0.45 words 0 spell bar 0.00`, `[FF02] the spell bar comes with a change of school and goes -- 0.40 then 1.00` | **F27 new**: passed on c8ac3ee2 (13:16). Between them: combat-feel round nine (`5d9b6caa` own view only under 0.8 m, boom shortens first; `68cd5a9c` seated view) for FF05's lens, perf `e45133b4` (the Flagon's tiles upload behind the Continue card) for FF01/FF02's HUD fades. Rerun on 6453f306 below; owners combat-feel (FF05) and first-look / perf (FF01, FF02) |

Passed: test_strike_window (F24 did not repeat), shipped cache x2, rig x9, figures, npc_kits, vault x3, barrow, roster,
valley_load_stress, first_ten_minutes, census dungeon / inn, furnished inn, flagon_door, region pages / places,
settlement x12, living_valley_integrated, creature_voices (14/14 now; F16 closed), camera_lock_mouse.

