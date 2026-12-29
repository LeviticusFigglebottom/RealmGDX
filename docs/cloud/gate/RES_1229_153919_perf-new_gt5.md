# Result 1229_153919_perf-new_gt5 (final, 16:24 UTC, by GT5; 9 of 9)
- taken by GT5, 2026-12-29 16:03 UTC
- branch: claude/prod-perf-r29 @ e8f53dfd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 134 | 3.2 | 0 | 0 |
| test_ground_shortcuts | **red** (exit 4) | 119 | 3.9 | 0 | 0 |
| test_ground_shortcuts__planted | **red** (exit 5) | 120 | 3.9 | 0 | 0 |
| test_quest_slice | **red** (exit 2) | 66 | 3.1 | 0 | 0 |
| test_quest_slice__planted | **red** (exit 2) | 63 | 3.1 | 0 | 0 |
| test_quest_sync_place | **red** (exit 1) | 63 | 3.1 | 0 | 0 |
| test_living_clock | PASS | 72 | 3.1 | 0 | 1 |
| test_quest_sync_place_on_fed5ee5c | **red** (exit 1) | 55 | 3.1 | 0 | 0 |
| test_quest_sync_place_on_base | **red** (exit 1) | 53 | 3.1 | 0 | 0 |





### test_ground_shortcuts: failing lines
```
FAIL GS2 the ground, and where one stands: 733 of 189382 points differ ([[(-79.5, 3.0), 1.75, 1.75701383328697], [(-78.0, 3.0), 1.75, 1.79294284714972], [(-76.5, 3.0), 0.0, 1.85578411456545]])
FAIL GS3 the same within a horse's step: 733 of 189382 points differ ([[(-79.5, 3.0), 1.75, 1.75701383328697], [(-78.0, 3.0), 1.75, 1.79294284714972], [(-76.5, 3.0), 0.0, 1.85578411456545]])
FAIL GS4 13506 steps on ground held for clear, 5 points in it that are not ([[(-117.3, 30.0), (-101.7981, 38.95)], [(-116.6, 30.0), (-98.7, 30.0)]])
FAIL GS5 the world has no earth to dig
GROUND SHORTCUTS: 4 FAILED
```

### test_ground_shortcuts__planted: failing lines
```
FAIL GS2 the ground, and where one stands: 733 of 189382 points differ ([[(-79.5, 3.0), 1.75, 1.75701383328697], [(-78.0, 3.0), 1.75, 1.79294284714972], [(-76.5, 3.0), 0.0, 1.85578411456545]])
FAIL GS3 the water (42576 points wet): 12870 of 42576 points differ ([[(-94.5, -166.5), -inf, -1.6], [(-70.5, -166.5), -inf, -1.6], [(-94.5, -165.0), -inf, -1.6]])
FAIL GS3 the same within a horse's step: 7168 of 189382 points differ ([[(-79.5, 3.0), 1.75, 1.75701383328697], [(-78.0, 3.0), 1.75, 1.79294284714972], [(-76.5, 3.0), 0.0, 1.85578411456545]])
FAIL GS4 13698 steps on ground held for clear, 152 points in it that are not ([[(-106.8, -130.0), (-88.9, -130.0)], [(-106.1, -130.0), (-88.2, -130.0)]])
FAIL GS5 the world has no earth to dig
GROUND SHORTCUTS: 5 FAILED
```

### test_quest_slice: failing lines
```
FAIL QS5 undisturbed: 2 shares, then nothing wrong ([])
FAIL QS3 an affair ended in the middle of a round (after 400 hours) and was synced: 0 quests wrong ([])
QUEST SLICE: 2 FAILED
```

### test_quest_slice__planted: failing lines
```
FAIL QS5 undisturbed: 3 shares, then nothing wrong ([])
FAIL QS3 an affair ended in the middle of a round (after 400 hours) and was synced: 0 quests wrong ([])
QUEST SLICE: 2 FAILED
```

### test_quest_sync_place: failing lines
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

### test_quest_sync_place_on_fed5ee5c: failing lines
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

### test_quest_sync_place_on_base: failing lines
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

## Notes
- test_ground_shortcuts GS2 and GS3 (733 points each): a fault of the GAME, not of the test. game/mounts/horse_terrain.gd (lines 131, 163, 169, 218, 229 at e8f53dfd) and game/scenes/valley/valley_mounts.gd:557 skip the bridge by a fixed box z -29.5 to -22.5, but the bridge stands at BRIDGE_CENTER (-66, 6), half width 3.1: z 2.9 to 9.1. So HorseTerrain.ground_y gives the river bed under the deck: at (-76.5, 3.0) 0.0 where the deck is 1.856. Came with f014707baf, so it is in fed5ee5c too (read in the code, the test was not run there); 86ae5988 has no such box. Still in the lane's newest head 2aa7ad6bae. Cure: take the box from BRIDGE_CENTER, BRIDGE_HALF_LEN, BRIDGE_HALF_W. No playthrough on horseback was run. GS4 (5 points, by (-101.8, 39) and (-98.7, 30)): cause not traced. GS5: this test's world has no earth (vw.earth is null), so GS5 and GS6 have proved nothing. The planted run is red as it should be, in GS3 water and GS4 beyond the plain run; GS1 and the two GS rows above do not depend on the plant.
- test_quest_slice: the two reds are the test's own conditions, no quest was found wrong in any row. QS5 wants more than 3 shares and got 2 (3 in the planted run on the same seed, so the number probably follows the machine's time, not the work). QS3 found no affair that ended in 400 hours. The PLANTED run is red only in those same two rows: QS1, QS2 and QS4 stay green with planted_old_lists on, so the planted fault is NOT caught. With 2 or 3 shares to a whole round, _shares(c, 2) or (c, 3) may already be its end, so the middle of a round is perhaps never met. As it stands this suite proves nothing here about the sliced sync; a fixed number of quests a share in the test would settle it.
- test_quest_sync_place Q4 (the journal): red on the last build 86ae5988 and on fed5ee5c with the same row, so this branch did not bring it. No entry differs; the row also wants an affair that ends while he is gone, and none did (shut > 0 fails). It is the test's condition, not a wrong journal.
