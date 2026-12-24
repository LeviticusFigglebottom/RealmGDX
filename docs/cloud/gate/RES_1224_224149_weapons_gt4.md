# Result 1224_224149_weapons_gt4 (part, 22:50 UTC, 4 to come)
- branch: claude/prod-weapons-throw; run on ae00c249; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_at_ease | --fixed-fps 60 | PASS | 212 | 2.5 | 0 | - | ae00c249 |
| test_throw_clear | --fixed-fps 60 | PASS | 87 | 2.4 | 0 | - | ae00c249 |

To come: test_yard_lessons_near, test_overhaul_p6b_live_combat, test_throwing, test_every_script_loads
