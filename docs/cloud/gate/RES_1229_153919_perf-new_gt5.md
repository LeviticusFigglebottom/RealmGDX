# Result 1229_153919_perf-new_gt5 (partial, 16:14 UTC, by GT5; 4 of 7)
- taken by GT5, 2026-12-29 16:03 UTC
- branch: claude/prod-perf-r29 @ e8f53dfd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 134 | 3.2 | 0 | 0 |
| test_ground_shortcuts | **red** (exit 4) | 119 | 3.9 | 0 | 0 |
| test_ground_shortcuts__planted | **red** (exit 5) | 120 | 3.9 | 0 | 0 |
| test_quest_slice | **red** (exit 2) | 66 | 3.1 | 0 | 0 |

Still to come: test_quest_slice__planted, test_quest_sync_place, test_living_clock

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
