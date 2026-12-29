# Result 1229_153932_weapons_gt3 (final, 19:38 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ d1a65edf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_blood and test_every_script_loads: on the newer commit, RES_1229_165336_weapons_gt3. test_config_live_combat too runs on 84ea5c1b7; test_combat_impact_feel and test_combat_feedback_vfx ran on d1a65edf1.
test_save_released_formats runs on 3e13fad31, the newest commit.

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_combat_feedback_vfx | PASS | 2 | 0 | 3 |
| test_combat_impact_feel | PASS | 52 | 3.1 | 3 |
| test_config_live_combat | PASS | 39 | 3.2 | 2 |
| test_save_released_formats | PASS | 51 | 3.1 | 0 |
