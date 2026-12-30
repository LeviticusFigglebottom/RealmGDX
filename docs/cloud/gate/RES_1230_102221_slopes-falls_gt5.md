# Result 1230_102221_slopes-falls_gt5 (final, 11:23 UTC, by GT5; 18 of 18)
- taken by GT5, 2026-12-30 10:23 UTC
- **RED twice each: test_another_ground and test_home_plants. Neither is from the falls:** both are red the same way on ba0d5da3 (before the falls) and green on 86ae5988. This branch left the main line on 24 December and lacks what mended them on the 25th; joining the last build should bring both (the join itself has not been run).
- branch: claude/prod-slopes-falls @ 556e67ea; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 160 | 2.9 | 0 | 0 |
| test_falls_rim | PASS | 114 | 4.0 | 0 | 1 |
| test_falls_footing | PASS | 290 | 4.0 | 0 | 1 |
| test_swim_and_needs | PASS | 37 | 2.9 | 0 | 0 |
| test_leap_out | PASS | 135 | 2.9 | 0 | 0 |
| test_another_ground | **red** (exit 1) | 303 | 4.5 | 0 | 1 |
| test_home_plants | **red** (exit 1) | 437 | 4.7 | 0 | 1 |
| test_another_ground_again | **red** (exit 1) | 291 | 4.5 | 0 | 1 |
| test_home_plants_again | **red** (exit 1) | 438 | 4.8 | 0 | 1 |
| test_another_ground_before_the_falls | **red** (exit 1) | 259 | 4.5 | 0 | 1 |
| test_home_plants_before_the_falls | **red** (exit 1) | 398 | 4.6 | 0 | 1 |
| test_another_ground_on_base | PASS | 215 | 4.8 | 0 | 1 |
| test_another_ground_all_1_list | **red** (exit 1) | 250 | 4.6 | 0 | 1 |
| test_home_plants_on_base | PASS | 341 | 4.9 | 0 | 1 |
| test_another_ground_all_but_the_earth | **red** (exit 1) | 253 | 4.6 | 0 | 1 |
| test_home_plants_as_on_the_last_build | PASS | 387 | 4.9 | 0 | 1 |
| test_another_ground_on_the_join_91fdc23b | **red** (exit 1) | 267 | 4.8 | 0 | 0 |
| test_another_ground_on_the_join_again | PASS | 264 | 4.9 | 0 | 0 |









### test_another_ground: failing lines
```
FAIL and the same when it is opened inside another journey: 878 differ
SUMMARY 1 FAILED
```

### test_home_plants: failing lines
```
FAIL playtest-2026-12-23_slopes_f3, the thing in the tree: none in the way of anything (6007 looked at)
```

### test_another_ground_again: failing lines
```
FAIL and the same when it is opened inside another journey: 808 differ
SUMMARY 1 FAILED
```

### test_home_plants_again: failing lines
```
FAIL playtest-2026-12-23_slopes_f3: none in the way of anything (6008 looked at)
FAIL playtest-2026-12-23_slopes_f3, the thing in the tree: none in the way of anything (6007 looked at)
```

### test_another_ground_before_the_falls: failing lines
```
FAIL and the same when it is opened inside another journey: 1279 differ
SUMMARY 1 FAILED
```

### test_home_plants_before_the_falls: failing lines
```
FAIL playtest-2026-12-23_slopes_f3: none in the way of anything (6008 looked at)
FAIL playtest-2026-12-23_slopes_f3, the thing in the tree: none in the way of anything (6007 looked at)
```

### test_another_ground_all_1_list: failing lines
```
FAIL and the same when it is opened inside another journey: 13520 differ
SUMMARY 1 FAILED
```

### test_another_ground_all_but_the_earth: failing lines
```
FAIL and the same when it is opened inside another journey: 1209 differ
SUMMARY 1 FAILED
```

### test_another_ground_on_the_join_91fdc23b: failing lines
```
FAIL and the same when it is opened inside another journey: 6 differ
SUMMARY 1 FAILED
```

## Notes
- **The two reds, looked into (GT5, 11:15 UTC).**
- **test_home_plants: the test is old, the plants are right.** It counts the valley's opened ground (EarthPlot) as a thing in the way of the plants that stand on it. 634ebd9d45 and 76721d5e33 mended the test. Run here as it is on 86ae5988 against the game of 556e67ea (row _as_on_the_last_build): green, with 6 pieces of opened ground and 6 plants on them in the case that was red.
- **test_another_ground: a fault of the game and an old test, both mended by cef2595ee9, which this branch lacks.** When a journey is opened inside a running one, the places in the wild (PlaceBodies, MemoryPlaces) stay on the ground of the journey that was left: 1,174 of 1,209 differences in the last run, for example a memory place at (-24, 96) instead of (108, 36). The other 35 there are the opened earth, whose number swings from run to run (808 to 13,520 differences in all) with how far the worker had got. The first 40 lines the test prints are all earth and hide the rest.
- On 86ae5988 test_another_ground is green here, but GT14 has a red of it on that build (RES_1230_idle_z-r29-full), so it may not be steady there.
- Rows _all_1_list and _all_but_the_earth are the same red test with a longer or a filtered list, not further faults.
- test_another_ground on the join 91fdc23b: the 1,209 differences are down to 6. GT14 found the same number on the last build and calls it old and by chance (red and green on one commit): the windmill's row in PlaceBodies is not there at that moment, and rows 0 and 1 of MemoryPlaces already stand at the right place (their 'at' agrees) with the 'mid' of the journey that was left. It runs once more.
- test_another_ground on the join 91fdc23b, second run: green, 0 differ. Red once and green once on one commit, as GT14 saw on the last build: by chance, and not of the falls. The join mends both reds of this request (test_home_plants on the join is with GT6).
