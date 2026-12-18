# c-verify lane (cloud lead C): where it stands

Findings and numbers are in `REPORT_C.md` beside this file. This README says what the current session is doing, so a
new session can take over from the last push.

## Session 8, first agent (from 09:05 UTC 2026-12-18)

Done: core on 07954815 (114/119; F19-F21), deltas on
c8ac3ee2 (54/63; F23, F24) and, running now, on 4881c47a (this branch at a13026b9: F19-F24 suites, rig, census,
settlement, region, vault; 51 suites) plus shipped_cache_check; trial merges F18/F22/F25; CI-row recommendations. The
second helper should not repeat the 4881c47a delta list (see REPORT_C "Delta on integration 4881c47a" when pushed); the
rest of the core list and the Godot tip deltas are its.

## Session 8, second helper (from 14:00 UTC 2026-12-18)

A second c-verify helper pushes to this branch in parallel with the session that wrote F23-F25. To avoid doing the
same work twice it takes: the integration head `4881c47a` itself (detached worktree, not this branch), its
shipped_cache_check and the delta of suites whose inputs changed since c8ac3ee2, then the rest of the core list;
the tip deltas with Godot (integration + tip merged); the 9th tip (worldgen) the F25 trial left out. Findings from
F26 on.

| Item | State |
|---|---|
| Python gates on 4881c47a | data_tools 55/55 (integration), overhaul_checks exit 0 (rig_scale, road_vignettes PASS; four NEEDS_PC) |
| Toolchain | waiting on the lead's build |
| Godot on 4881c47a, tip deltas | pending toolchain |

## Session 5 (from 17:35 UTC 2026-12-17)

Integration merged: `0df08346` (merge commit on this branch, clean, no conflicts).

| Item | State |
|---|---|
| 1. Baseline on 0df08346: data_tools, overhaul_checks, core list | data_tools 56/56, overhaul exit 0; core (120 steps incl. the 4 new rows) running since 17:59, 40/120 at 18:41, 0 failures (box at load 8-13) |
| 2. Cloud I's five suites in the CI tables | rows added to `tools/ci/run_godot_headless_ci.ps1` (4 core, grand_full_game_e2e full); timing and a second pass pending |
| 2b. Which of the other suites outside CI deserve a row | static ranking done; 15 shortlisted suites queued twice each after the core run (chain3, logs in the session folder) |
| 3. Script-error rule in both runners (F8) | code complete in .sh and .ps1 (one checker, `tools/script_error_check/`); Godot self-test running; allow-list list pending the baseline logs |
| 4. shipped_cache_check on Linux | done on 0df08346: PASS, byte-identical (F13b) |
| 5. PC tips + trial merge | trial merge done (F14: first-look x integration, inn_hud.gd); people delta 6/6 + data_tools 55/55; chain of creatures, scenes, izc7iu, weapons, combat-feel, perf running (tip.sh: integration + tip merged, data_tools, delta suites) |
| 6. test_ride_pose on Linux | in the core run and the weapons delta |

Decisions (lane-local):
- Commit trailers follow this session's own instructions (Co-Authored-By Claude Opus 5.5), as earlier sessions did.
- Logs live outside git in the session's own folder; only numbers and findings go into the report.
