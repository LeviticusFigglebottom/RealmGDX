# Result 1225_093906_z-b9-country_gt5 (final, 11:29 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 10:08 UTC
- branch: claude/cloud-z-batch9 @ c9cbc260; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_place_bodies | **red** (exit 1) | 1716 | 3.5 | 0 | 0 |
| test_region_safety | **red** (exit 1) | 616 | 4.6 | 0 | 1 |



### test_place_bodies: failing lines
```
FAIL PB2 cliff_dwellings: grows within its bounds  [seed 0: near 84840, far 13024, walls 7462, 2575 ms, seed 1: near 87456, far 13912, walls 7466, 2590 ms]
FAIL PB2 shipwreck: grows within its bounds  [seed 1: near 131950, far 12013, walls 23666, 2532 ms]
FAIL PB2 drowned_village: grows within its bounds  [seed 0: near 108972, far 11319, walls 10518, 3445 ms, seed 1: near 108274, far 12846, walls 9032, 3378 ms, seed 2: near 107894, far 12086, walls 9308, 3407 ms]
FAIL PB2 bandit_camp: grows within its bounds  [seed 0: near 120756, far 9670, walls 16412, 3081 ms]
FAIL PB2 smugglers_cove: grows within its bounds  [seed 0: near 117294, far 10534, walls 16010, 3464 ms, seed 1: near 128438, far 11424, walls 18352, 3350 ms, seed 2: near 99340, far 9178, walls 13732, 3142 ms]
FAIL PB2 fossil_bed: grows within its bounds  [seed 0: near 17420, far 8942, walls 3463, 3113 ms, seed 1: near 18283, far 9455, walls 3923, 3524 ms]
```

### test_region_safety: failing lines
```
FAIL R1 the loading card came up 882 ms into the 23892 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

## Notes
- test_place_bodies, 837 of 843: the six red rows of PB2 are the clock alone (bandit_camp, cliff_dwellings, drowned_village, fossil_bed, shipwreck, smugglers_cove: 2.5 to 3.5 s to grow, 2.5 allowed); every count of triangles in them is within its bounds. This box is about twice as slow as the others: a number, no verdict, and not run again for it.
- test_region_safety alone on the box: 89 of 90, R1 is the clock (the card after 882 ms, 700 allowed). **The hold after the teleport into the country is 23.9 s; alone on this same box it was 14.3 s on 2d21b355 (claude/prod-perf-ground) this morning.** One run each, on a box whose speed wavers, so a hint for perf and no verdict.
