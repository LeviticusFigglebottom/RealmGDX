# Result 1229_181704_weapons_gt4 (part, 18:27 UTC, 2 to come)
- branch: claude/prod-weapons-r29; run on e642390a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 122 | 3.2 | 0 | - | e642390a |
| test_saddle_fight | --fixed-fps 60 | PASS | 162 | 3.2 | 0 | - | e642390a |

To come: test_overhaul_p6b_live_combat, test_orientation_live
