# Result 1223_003304_dungeons (in parts, by GT3)
- branch: claude/prod-dungeon-ends @ 9c2107a4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside. Running since 00:36 UTC.

**test_home_land PASS, whole (1361 s; 2562 objects leaked at exit):**
```
ok   the old save: its own ground but for the places repaired since: 7 of 7 named squares changed, others changed: []; the stair: 288 cells cut in [P: (-15.5, 136.0), S: (3.0, 6.0)], 0 changed outside it [], 8 of 8 steps
ok   saved again and loaded: (the same)
```
The red of 073d6f85 to d934385a is gone: 0 cells outside the stair's box, 8 of 8 steps, and every other change of an old journey's ground is one of the seven named squares.

## Every run on 9c2107a4 (01:14 UTC, 14 of 16; a plant must be red)
| run | verdict | seconds | what is red |
|---|---|---|---|
| test_barrow_mouth | PASS | 361 |  |
| test_save_released_formats | PASS | 54 |  |
| test_save_behind_play | PASS | 64 |  |
| test_barrow_end | PASS | 214 |  |
| test_valley_save_behind_play | PASS | 185 |  |
| test_home_land, plant=square | caught, then stopped to free the slot | 570 | FAIL the old save: its own ground but for the places repaired since: 7 of 7 named squares changed, others changed: [(80, 32)]; the stair: 288 cells cut in [P: (-15.5, 136.0), S: (3.0, 6.0)], 1 changed outside it [(84.625, 36.125)] |
| test_home_land, plant=cell | caught, then stopped to free the slot | 570 | FAIL the old save: its own ground but for the places repaired since: 7 of 7 named squares changed, others changed: []; the stair: 288 cells cut in [P: (-15.5, 136.0), S: (3.0, 6.0)], 1 changed outside it [(-16.375, 136.125)], 8 of |
| test_home_land | PASS | 1361 |  |
| test_way_back | PASS | 1142 |  |
| test_vault_journey | PASS | 350 |  |
| test_esc_takes_the_top | PASS | 268 |  |
| test_leaving_asks | PASS | 360 |  |
| test_ws8b_valley_barrow | PASS | 181 |  |
| test_items_valley_live | PASS | 183 |  |

SCRIPT ERROR 0
