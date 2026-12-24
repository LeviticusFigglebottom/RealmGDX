# Result 1224_023119_weapons_gt4 (part, 02:45 UTC, 1 to come)
- branch: claude/prod-weapons-aim @ 7c73c530; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 7 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 4 | 0.3 | 0 | - | 7c73c530 |
| test_throwing | --fixed-fps 60 | PASS | 167 | 3.1 | 0 | 122 | 7c73c530 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | PASS | 200 | 5.3 | 0 | 122 | 7c73c530 |
| test_life_companions | - | PASS | 382 | 3.4 | 0 | 122 | 7c73c530 |
| test_saddle_fight | --fixed-fps 60 | PASS | 41 | 0.3 | 0 | - | 7c73c530 |
| test_story_claim | - | PASS | 49 | 2.1 | 0 | - | 7c73c530 |
| test_bout_and_guard | - | PASS | 287 | 3.3 | 0 | 122 | 7c73c530 |

To come: test_fix_companions
