# Result 1225_155059_weapons_gt9 (complete, by GT9)
- branch: claude/prod-weapons-mark @ 5daf6d5c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 15:51 UTC: test_aim_clear, test_every_script_loads, test_shot_as_drawn, test_throwing.** What is not named here is free.

**All four are green; test_shot_as_drawn whole,** the 16 rows that were red on e736eda8 (1225_114016) with it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_aim_clear [--fixed-fps 60] | 5daf6d5c | pass | 265 | 4.7 | 0 |
| test_every_script_loads | 5daf6d5c | pass | 122 | 3.3 | 0 |
| test_shot_as_drawn [--fixed-fps 60] | 5daf6d5c | pass | 311 | 4.7 | 0 |
| test_throwing [--fixed-fps 60] | 5daf6d5c | pass | 165 | 4.6 | 0 |

