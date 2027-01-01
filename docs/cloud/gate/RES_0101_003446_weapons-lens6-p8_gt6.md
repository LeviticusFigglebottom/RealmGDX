# Result 0101_003446_weapons-lens6-p8_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 0faa0538; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_tight_camera, test_whole_or_gone, test_room_lens, test_actor_fade_and_stick, 00:36 UTC. **What is not named here is free.**

**test_room_lens_places: 20 of 20, for the first time (17 of 20 on a0fb322f and on b4e7b856).** RP4 is 0 ticks in all four places, the cottage's stair too: the last ones were the test's own way of asking, not a wall in the picture. The hero is cut above the hips in 3 of 3625 ticks in the delve, in none elsewhere.

test_tight_camera, test_whole_or_gone, test_room_lens: superseded by 0101_004600_weapons-lens7-p8, run there by GT6.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 0faa0538 | pass | 237 | 5.0 | 0 |

