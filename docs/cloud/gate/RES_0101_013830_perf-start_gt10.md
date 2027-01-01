# Result 0101_013830_perf-start_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-perf-start-p4 @ da5cc68a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 0 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT10, 01:45 UTC: test_first_page, test_release_readiness, test_unified_playable_audit, test_grand_full_game_e2e, test_launcher, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_page | da5cc68a | pass | 44 | 3.4 | 0 |
| test_release_readiness | da5cc68a | pass | 261 | 5.8 | 0 |

