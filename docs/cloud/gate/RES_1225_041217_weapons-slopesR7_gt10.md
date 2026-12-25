# Result 1225_041217_weapons-slopesR7_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-living-waters @ 95cba247; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 04:13 UTC: test_river_fall, test_old_jetty.** What is not named here is free.

**test_river_fall is green, 15 of 15, for the first time:** no low face in the river (13 on R1 to R3), and the height a swimmer is told is the drawn one everywhere (58 places off on dea499f4).
test_region_callers was not asked for; it runs here as well (80 s), because the rapid has changed three times since its green on f1009be8.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 95cba247 | pass | 82 | 3.5 | 0 |
| test_region_callers | 95cba247 | pass | 52 | 3.8 | 0 |

