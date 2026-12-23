# Result 1223_003304_dungeons (in parts, by GT3)
- branch: claude/prod-dungeon-ends @ 9c2107a4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside. Running since 00:36 UTC.

**test_home_land, first half green (00:48 UTC; the saves in the barrow's mouth are still running):**
```
ok   the old save: its own ground but for the places repaired since: 7 of 7 named squares changed, others changed: []; the stair: 288 cells cut in [P: (-15.5, 136.0), S: (3.0, 6.0)], 0 changed outside it [], 8 of 8 steps
ok   saved again and loaded: (the same)
```
The red of 073d6f85 to d934385a is gone: 0 cells outside the stair's box, 8 of 8 steps, and every other change of an old journey's ground is one of the seven named squares.

## Every run on 9c2107a4 (00:59 UTC, 5 of 16; a plant must be red)
| run | verdict | seconds | what is red |
|---|---|---|---|
| test_barrow_mouth | PASS | 361 |  |
| test_save_released_formats | PASS | 54 |  |
| test_save_behind_play | PASS | 64 |  |
| test_barrow_end | PASS | 214 |  |
| test_valley_save_behind_play | PASS | 185 |  |

SCRIPT ERROR 0
