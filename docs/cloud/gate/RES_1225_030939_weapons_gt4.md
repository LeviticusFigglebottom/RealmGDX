# Result 1225_030939_weapons_gt4 (final)
- branch: claude/prod-weapons-near; run on 88aa8819; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_near_miss | --fixed-fps 60 | PASS | 155 | 3.9 | 0 | 1414 | 88aa8819 |
| test_every_script_loads | - | PASS | 130 | 2.5 | 0 | - | 88aa8819 |
