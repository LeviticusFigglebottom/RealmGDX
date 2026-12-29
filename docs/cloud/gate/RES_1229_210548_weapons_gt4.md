# Result 1229_210548_weapons_gt4 (part, 21:18 UTC, 1 to come)
- branch: claude/prod-weapons-r29; run on 1d38ea0a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 217 | 3.2 | 0 | - | 1d38ea0a |
| test_companion_pose | - | PASS | 75 | 3.1 | 0 | - | 1d38ea0a |
| test_swing_cost | --fixed-fps 60 | PASS | 174 | 3.2 | 0 | - | 1d38ea0a |
| test_wind_mercy_lock | --fixed-fps 60 | PASS | 102 | 3.2 | 0 | - | 1d38ea0a |
| test_swing_contact | --fixed-fps 60 | PASS | 86 | 3.2 | 0 | - | 1d38ea0a |
| test_weapon_fit, asked on a9ff027a | --fixed-fps 60 | PASS | 92 | 3.2 | 0 | - | 1d38ea0a |

To come: test_sk_finesse, asked on a9ff027a
