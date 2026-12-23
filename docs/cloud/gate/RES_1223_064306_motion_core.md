# Result 1223_064306_motion_core (part, 07:17 UTC, by GT3; 8 of 387)
- branch: claude/prod-motion-swim @ 382f325d, the core list; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_foes_come | killed for memory by this box | 209 | 2.9 |
| test_bout_and_guard | PASS | 261 | 2.9 |
| test_yard_lessons_near | PASS | 256 | 3.1 |
| test_every_foe_hurts | PASS | 109 | 3.1 |
| test_bare_foes_aim | PASS | 103 | 2.8 |
| test_shots_and_shrubs | PASS | 69 | 2.8 |
| lint_player_singleton | PASS | 2 | 0.0 |
| test_overhaul_p4_valley_world | PASS | 92 | 5.1 |

test_foes_come:
```
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 11 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 21 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 21 buildings, clanfolk, mixed_forest
    slot 2 is site_2 of kind mine
  [PASS] [FC1] slot 0: a way from the door to each of 6 foes, but 0 behind a locked door (10080 places) []
```
