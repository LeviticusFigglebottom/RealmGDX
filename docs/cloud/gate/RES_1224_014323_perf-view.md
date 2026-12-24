# Result 1224_014323_perf-view (final, 02:41 UTC, by GT5; 7 of 7)
- taken by GT5, 2026-12-24 01:44 UTC
- branch: claude/prod-perf-arrive @ 7481cdd0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 149 | 2.2 | 0 | 0 |
| test_arrival_view | **red** (exit 1) | 328 | 4.7 | 0 | 0 |
| test_region_pages | PASS | 367 | 3.4 | 0 | 1 |
| test_over_the_way | PASS | 82 | 2.2 | 0 | 0 |
| test_arrival_view_again | **red** (exit 1) | 320 | 4.9 | 0 | 0 |
| test_region_line | PASS | 862 | 5.7 | 0 | 0 |
| test_region_far | PASS | 295 | 4.5 | 0 | 0 |



### test_arrival_view: failing lines
```
FAIL V3 he looks where it will be: for 120 frames it does not come (settlement_hamlet_2_g-2_1 346 m off)
FAIL V3 he looks elsewhere, and it is there
ARRIVAL VIEW: FAIL (2) (10 checks)
```

### test_arrival_view_again: failing lines
```
FAIL V3 he looks where it will be: for 120 frames it does not come (settlement_hamlet_2_g-2_1 346 m off)
FAIL V3 he looks elsewhere, and it is there
ARRIVAL VIEW: FAIL (2) (10 checks)
```

## Notes
- test_arrival_view: the same two V3 rows red twice, so it is no matter of load. What stood up in his picture was settlement_hamlet_2_g-2_1 (346 m off), not entrance_site_2, the place the test took away. Both rows also ask for an empty list of such places, so the second may be red only by the first's entry; the lines do not say whether entrance_site_2 itself came. The suite is new on this branch: no base to compare with.
