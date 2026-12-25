# Result 1225_015054_perf-ground_gt5 (final, 03:19 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-25 02:31 UTC
- branch: claude/prod-perf-ground @ 2d21b355; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_arrival_card | PASS | 49 | 2.5 | 0 | 0 |
| test_every_script_loads | PASS | 200 | 2.5 | 0 | 0 |
| test_region_places | PASS | 505 | 4.1 | 0 | 1 |
| test_region_safety | **red** (exit 1) | 772 | 4.5 | 0 | 1 |
| test_region_entrances | **red** (exit 1) | 785 | 4.7 | 0 | 1 |
| test_region_safety_alone | **red** (exit 1) | 445 | 4.7 | 0 | 1 |



### test_region_safety: failing lines
```
FAIL R1 the loading card came up 1269 ms into the 58203 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

### test_region_entrances: failing lines
```
FAIL N1 entrance_site_2: the way out names the place, 'the Tangled Bower of Evilmund' (toast 'Your scouting improves: level 5.')
REGION ENTRANCES: FAILED (48 passed, 1 failed)
```

### test_region_safety_alone: failing lines
```
FAIL R1 the loading card came up 778 ms into the 14313 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```

## Notes
- test_region_safety: 89 of 90; the red row is a time, the loading card after 1269 ms (380 to 700 allowed). **More telling is the hold itself, 58 s until he is set down after the teleport; GT5 read 2.9 s for it on 23 Dec.** Two games ran beside on a slow box, so it runs once more alone.
- test_region_entrances: 48 of 49. N1, on the way out of entrance_site_2 the toast he sees is 'Your scouting improves: level 5.' and not the place's name; the row reads one toast only, so another notice in the same moment is enough to turn it red. Not run a second time.
- test_region_safety alone on the box: the card after 778 ms (700 allowed), the hold 14.3 s. So most of the 58 s was load, and the card's row misses by 78 ms on a box about twice as slow as most: a number, no verdict. The 14 s are still far from the 2.9 s of 23 Dec (on batch 5, another box); where the row is green on c41e50f6 its RES has the hold to compare.
