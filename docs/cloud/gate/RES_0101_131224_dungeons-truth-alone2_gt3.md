# Result 0101_131224_dungeons-truth-alone2_gt3 (FINAL, 15:19 UTC, by GT3)
- branch: claude/prod-dungeons-truth @ 46bb3ddb1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Run on c7185ae589, where only test_db_judge.gd differs from 46bb3ddb15; **test_db_judge itself stands on RES_0101_131625_dungeons-truth-alone3_gt3.md.**


**test_site_presets RED in P6a alone:** in worlds 1 to 4 `made_bearers_fire_1` stands where it does not fit (a barrow of tier 3, in world 4 of tier 1). The two commits of this branch change only words of that place (its moment line and the way out's prompt), not where it stands, so GT3 runs the suite on their base 5c687ddab0 too (test_site_presets.base_5c687ddab0).

**The base 5c687ddab0 has the same red P6a (90 of 91 there too): this branch does not bring it. FINAL.**

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_judge_live | PASS | 56 | 3.8 | 2 |
| test_every_script_loads | PASS | 158 | 3.5 | 2 |
| test_site_composer | PASS | 278 | 3.9 | 1 |
| test_site_made | PASS | 74 | 3.5 | 2 |
| test_site_presets | **red** | 357 | 4.5 | 2 |
| test_site_presets.base_5c687ddab0 | **red** | 418 | 4.5 | 1 |
| test_site_way_out | PASS | 192 | 3.8 | 1 |

test_site_presets:
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_
SUMMARY: 90/91 PASS, 1 FAIL, 308.5 s
```

test_site_presets.base_5c687ddab0:
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_
SUMMARY: 90/91 PASS, 1 FAIL, 349.5 s
```
