# Result 1225_194736_perf-pagesmap_gt9 (complete, by GT9)
- branch: claude/prod-perf-pagesday @ aa2fe497; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 19:52 UTC: test_every_script_loads, test_map_country.** What is not named here is free.

The suite is closed by itself this time (exit 0, 281 s). On d4e02e4d (ui-batch10) it hung after its PASS twice of twice today, so the hang is not there on this commit, or was not met.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | aa2fe497 | pass | 135 | 3.2 | 0 |
| test_map_country | aa2fe497 | pass | 281 | 4.9 | 0 |

