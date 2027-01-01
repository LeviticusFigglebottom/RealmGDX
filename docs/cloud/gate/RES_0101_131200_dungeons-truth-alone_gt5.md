# Result 0101_131200_dungeons-truth-alone_gt5 (FINAL, 15:46 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 15:08 UTC
- branch: claude/prod-dungeons-truth @ 282a4b66; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 191 | 3.5 | 0 | 0 |
| test_db_judge | **red** (exit 1) | 222 | 3.5 | 0 | 0 |
| test_site_presets | **red** (exit 1) | 462 | 4.5 | 0 | 0 |
| test_db_judge_live | **red** (exit 1) | 68 | 3.8 | 0 | 0 |



### test_db_judge: failing lines
```
  [FAIL] [J5] of 840 plans none tells of what does not stand there; 192 name a piece of their room -- []
```

### test_site_presets: failing lines
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_1 stands where it does not fit (barrow, tier 1)"]
SUMMARY: 90/91 PASS, 1 FAIL, 402.6 s
```

### test_db_judge_live: failing lines
```
  [FAIL] [W5] what stands in the moment's room is told once, there only, and nothing that does not happen -- ||
```

## Notes
- test_site_made: not run: green on 46bb3ddb1, nothing that reaches it changed. test_site_composer: not run: green on 46bb3ddb1, nothing that reaches it changed. test_site_way_out: not run: green on 46bb3ddb1, nothing that reaches it changed. 
- test_db_judge, 13 of 14: **J5 has found no untrue line** (the list is empty, and its planted fault F6 is caught). It is red on its second half, the count: 192 of 840 plans name a piece of their room, and the row wants more than a third (281). Whether a third is right is DUNGEONS' to say; fewer lines name something since the untrue ones are out. test_every_script_loads is green; test_no_loose_words does not exist on this commit.
- test_site_presets, 90 of 91: P6a (the howe `made_bearers_fire_1` stands at a barrow of tier 3, or 1, where its own sheet says it does not fit, worlds 1 to 4). **Not this branch's:** the base 5c687ddab0 has it too (see RES_0101_131224_dungeons-truth-alone2_gt3.md).
- test_db_judge_live, 5 of 6: W5, all three lines are empty, so in that den nothing is said at all; the same as GT3 found. **The newer 46bb3ddb (0101_131224, GT3) already asks this row, and J5, in another way: read GT3's page rather than this one.** All of it has run now.
