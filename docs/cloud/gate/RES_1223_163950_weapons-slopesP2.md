# Result 1223_163950_weapons-slopesP2 (final)
- branch: claude/prod-slopes-keep @ 486f8fb4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 0 red; SCRIPT ERROR 0

**All six green on 486f8fb4, no script error: test_home_land, test_kept_ground, test_another_ground (the old saves), test_valley_ground, test_grounded_props, and test_valley_mounts with STABLE too.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_grounded_props | - | PASS | 130 | 3.3 | 0 | 122 | 486f8fb4 |
| test_another_ground | - | PASS | 322 | 3.9 | 0 | 610 | 486f8fb4 |
| test_kept_ground | - | PASS | 222 | 3.7 | 0 | 366 | 486f8fb4 |
| test_valley_ground | - | PASS | 142 | 2.3 | 0 | - | 486f8fb4 |
| test_valley_mounts | - | PASS | 232 | 3.6 | 0 | 244 | 486f8fb4 |
| test_home_land | - | PASS | 978 | 4.0 | 0 | 2562 | 486f8fb4 |
