# Result 1223_191516_perf-arrive (final, 01:47 UTC, by GT5; 24 of 24)
- taken by GT5, 2026-12-23 19:17 UTC
- branch: claude/prod-perf-arrive @ b5327e20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 120 | 2.2 | 0 | 0 |
| test_finished_houses | PASS | 82 | 2.5 | 0 | 0 |
| test_no_read_back | PASS | 109 | 3.5 | 0 | 3 |
| test_roadside | PASS | 50 | 2.9 | 0 | 0 |
| test_settlement_dress | PASS | 59 | 2.2 | 0 | 0 |
| test_town_variants | PASS | 57 | 2.4 | 0 | 0 |
| test_region_sites | PASS | 117 | 3.1 | 0 | 0 |
| test_poi_setpieces | **red** (exit 1) | 251 | 2.9 | 0 | 0 |
| test_way_floor | PASS | 55 | 2.7 | 0 | 0 |
| test_over_the_way | PASS | 101 | 2.2 | 0 | 0 |
| test_region_pages | PASS | 333 | 3.5 | 0 | 1 |
| test_region_sweep | **red** (exit 1) | 706 | 3.3 | 0 | 0 |
| test_region_line | PASS | 892 | 5.8 | 0 | 0 |
| test_region_far | PASS | 283 | 4.6 | 0 | 0 |
| test_ways_ridden_set_0 | PASS | 340 | 3.9 | 0 | 0 |
| test_ways_ridden_set_1 | PASS | 290 | 4.0 | 0 | 0 |
| test_region_sweep_again | **red** (exit 1) | 682 | 3.5 | 0 | 0 |
| test_ways_ridden_set_2 | PASS | 343 | 3.8 | 0 | 0 |
| test_ways_ridden_set_3 | PASS | 294 | 4.0 | 0 | 0 |
| test_country_holds | PASS | 450 | 6.8 | 0 | 0 |
| test_ways_ridden_set_4 | PASS | 255 | 3.5 | 0 | 0 |
| test_ways_ridden_set_5 | PASS | 254 | 3.6 | 0 | 0 |
| test_ways_ridden_set_6 | PASS | 164 | 3.3 | 0 | 0 |
| test_region_sweep_on_5db69a54 | PASS | 708 | 3.4 | 0 | 0 |



### test_poi_setpieces: failing lines
```
  FAIL landforms: grown set pieces on the page ground (seeds 1-2): 53696 columns at 0.5 m, 5 floating, 0 buried ["badlands 1 poi_border_post_-418_60: 5 floating (gap 0.42 m), 0 buried (0.00 m)"]
RESULT: FAIL
```

### test_region_sweep: failing lines
```
FAIL static memory is back where it began: 1329 MB before, 1919 MB at the peak of the sweep, 1388 MB after; without what is made once +49 MB
REGION SWEEP: 1 FAILED
```

### test_region_sweep_again: failing lines
```
FAIL static memory is back where it began: 1329 MB before, 1915 MB at the peak of the sweep, 1388 MB after; without what is made once +49 MB
REGION SWEEP: 1 FAILED
```

## Notes
- test_poi_setpieces: the one red row (badlands 1, poi_border_post_-418_60, 5 floating, gap 0.42 m) is not this branch's: word for word the same on batch 1, 5bd352fb (RES_1223_132605_weapons-slopes-base2).
- test_region_sweep: one row red, by 1 MB: 1329 MB before / 1919 at the peak / 1388 after, +49 without what is made once (48 allowed). No ground missed, slowest block job 1.2 s, and three rides on end leave 1387.7 / 1388.0 / 1388.3 MB, so it does not grow. It runs once more, and on this branch's trunk base 5db69a54, before GT5 names whose it is.
- test_region_sweep a second time: the same to the MB (1329 / 1915 / 1388, +49, 48 allowed), so it is steady and not load. 78d49c98 read 1302 / 1896 / 1365, +42. The run on 5db69a54 is still to come.
- **test_region_sweep is this branch's, by a little: the trunk base 5db69a54 reads 1302 / 1906 / 1366 MB, +43 without what is made once (green); b5327e20 reads 1329 / 1915 to 1919 / 1388, +49, twice. So the branch brings about 27 MB more at the start and 6 MB more that stay; the limit is 48.** Three rides on end add nothing (+0.27 MB the third), so it is kept once, not a leak that grows.
