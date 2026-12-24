# Result 1224_195612_worldgen_gt3 (final, 23:00 UTC, by GT3)
- branch: claude/prod-worldgen-water @ 3ff09c795; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_far_water: not the great water's.** Worlds 1 and 2 miss 340 of 12154 and 187 of 10674 samples, the very figures of claude/prod-worldgen-country 86450d4b (GT6), which came in with the merge 7d92894b. The ground with look's branch in it is green (look 3144d7e6, GT5; pc-country-ground cd8bfaac, GT6): the cure is look's, and comes with the join. No second run made.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_great_water_word

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_far_water | **red** | 205 | 2.1 | 3 |
| test_great_water | PASS | 351 | 2.2 | 2 |
| test_great_water_word | PASS | 471 | 3.6 | 3 |
| test_region_sites | PASS | 236 | 3.2 | 2 |

test_far_water:
```
FAIL world 1: water of the near ground with no far water within 4 m of it: 340 of 12154 samples
FAIL world 2: water of the near ground with no far water within 4 m of it: 187 of 10674 samples
FAR WATER: 2 FAILED (12 checks)
```
