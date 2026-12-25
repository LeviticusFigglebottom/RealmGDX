# Result 1225_115814_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths @ 1c40b864; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 11:59 UTC, whole, before everything else on this box: test_db_mouths, test_region_entrances, test_every_script_loads, test_datalint.**

**test_datalint (tools/datalint, plain Python, on 1c40b864): green.** The data check with its baseline: 903 files, 0 errors, 26 warnings (R104 in ui/out_of_play.json and its like), 22 known errors hidden by the baseline, exit 0. Its own tests: 128 of 128.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_mouths | 1c40b864 | pass | 211 | 3.3 | 0 |
| test_region_entrances | 1c40b864 | pass | 703 | 5.9 | 0 |
| test_every_script_loads | 1c40b864 | pass | 155 | 3.0 | 0 |

