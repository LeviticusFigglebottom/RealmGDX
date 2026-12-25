# Result 1225_030042_motion-ride_gt4 (part, 03:11 UTC, 5 to come)
- branch: claude/prod-motion-ride; run on 8822956c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | PASS | 273 | 4.2 | 0 | 4242 | 8822956c |
| test_valley_saddle | - | PASS | 242 | 4.2 | 0 | 4242 | 8822956c |

To come: test_valley_mounts, test_dismount_hillside, test_n_horse_e2e, test_we_water_unit, test_ride_pose
