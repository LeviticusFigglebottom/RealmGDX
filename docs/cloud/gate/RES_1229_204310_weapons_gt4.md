# Result 1229_204310_weapons_gt4 (part, 20:50 UTC, 2 to come)
- branch: claude/prod-weapons-r29; run on a95d2953; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 4 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_combat_rules | - | PASS | 75 | 3.2 | 0 | - | a95d2953 |
| test_combat_profiles | - | PASS | 82 | 3.2 | 0 | - | a95d2953 |
| test_bow_draw_pose | - | PASS | 81 | 3.1 | 0 | - | a95d2953 |
| test_projectile_aim | - | PASS | 91 | 3.2 | 0 | - | a95d2953 |

To come: test_combat_sys, test_every_script_loads
