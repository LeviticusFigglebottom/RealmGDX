# Result 0101_012412_slopes-pools1-p4_gt5 (FINAL, 17:22 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 17:09 UTC
- branch: claude/prod-slopes-pools @ 803a49ee; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_pools | **red** (exit 5) | 205 | 3.2 | 0 | 0 |
| test_region_landforms | PASS | 186 | 3.9 | 0 | 0 |



### test_region_pools: failing lines
```
FAIL RP2 fen: 159 pools, the steepest bank rises 5.6 m within two metres [[5.62798844019035, (-785.0, -333.0)], [2.07660224030181, (857.0, -736.0)], [1.95105039306316, (-573.0, -700.0)]]
FAIL RP2 highland_moor: 151 pools, the steepest bank rises 1.9 m within two metres [[1.9499189784428, (-136.0, -746.0)], [1.9499189784428, (-136.0, -746.0)], [1.9499189784428, (-136.0, -746.0)]]
FAIL RP2 tundra: 161 pools, the steepest bank rises 5.5 m within two metres [[5.45071911313998, (347.0, -545.0)], [1.69729459719567, (-620.0, -497.0)], [1.69729459719567, (-620.0, -497.0)]]
FAIL RP2 taiga planted, the older rule: 162 pools, the steepest 1.6 m [[1.57017322618562, (-147.0, -826.0)], [1.57017322618562, (-147.0, -826.0)], [1.41326657424625, (-778.0, -61.0)]]
FAIL RP3 by the great water: 871 of 6000 pool cells lie by it, 72 pools, the steepest bank 2.8 m, within 100 m of the sea []
RESULT: FAIL (5)
```

## Notes
- test_region_pools, first run anywhere, 5 red. **A bank may rise 1.7 m within two metres. Three lands and the coast are over it, and mostly at single places:** fen 5.6 m at (-785, -333), then 2.1 at (857, -736) and 2.0; tundra 5.5 m at (347, -545), the next exactly 1.70; highland moor 1.9 m at (-136, -746); by the great water 2.8 m (none within 100 m of the sea, as wanted). So the rule works, but one pool each in fen and tundra still lies under a wall. The fifth is the plant: on the taiga's ground the OLDER rule gives only 1.6 m, so there is nothing to catch there (over 2.0 is wanted); another seed or land would do. The libraries were built from this commit.
- **The two worst pools are untouched by the new rule:** fen (-785, -333) has 5.62798844 m under the new rule and the same under the older; tundra (347, -545) has 5.45071911 under both. Elsewhere the rule bites (fen (857, -736): 5.36 to 2.08; tundra (-620, -497): 3.25 to 1.70). So look for what exempts those two (a road, a place, a pool set by hand?), rather than at the measure. Kernel and GDScript agree at all 600 points of every land (RP1).
