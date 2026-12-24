# Result 1224_200521_weapons-slopesW2_gt4 (part, 20:26 UTC, 3 to come)
- branch: claude/prod-slopes-water2; run on 34bdca2a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_dry_after_water | - | PASS | 135 | 3.2 | 0 | 122 | 34bdca2a |
| test_landmarks_dry | - | PASS | 83 | 2.8 | 0 | - | 34bdca2a |

To come: test_water, test_home_roads_ridden, test_out_of_the_water
