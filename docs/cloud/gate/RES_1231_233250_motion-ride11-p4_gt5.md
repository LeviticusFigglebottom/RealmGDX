# Result 1231_233250_motion-ride11-p4_gt5 (FINAL, 00:11 UTC, by GT5; 12 of 12)
- taken by GT5, 2026-12-31 23:33 UTC
- branch: claude/prod-motion-p4 @ 5ce86cf6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_smooth_144 | PASS | 241 | 3.4 | 0 | 0 |
| test_ride_smooth | PASS | 57 | 3.4 | 0 | 0 |
| test_horse_gaits | PASS | 60 | 3.2 | 0 | 0 |
| test_horse_ground | PASS | 218 | 5.1 | 0 | 1 |
| test_ride_pose | PASS | 59 | 3.3 | 0 | 1 |
| test_dismount_hillside | PASS | 53 | 3.2 | 0 | 0 |
| test_saddle_fight | PASS | 80 | 3.3 | 0 | 0 |
| test_horse_ride | PASS | 66 | 3.2 | 0 | 1 |
| test_road_life_model | PASS | 103 | 3.3 | 0 | 0 |
| test_every_script_loads | PASS | 182 | 3.3 | 0 | 0 |
| test_walk_smooth_only_roads_horse | PASS | 394 | 6.5 | 0 | 0 |
| test_road_life_journey | PASS | 636 | 5.2 | 0 | 1 |





## Notes
- test_horse_gaits HILL, 25 degrees at a held sprint: 0.0 cm off the ground at worst on 5ce86cf6 (7.2 cm on 813d1425, bound 7.0). Mended.
