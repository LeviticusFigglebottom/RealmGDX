# Result 1223_124437_perf-keep (final, 14:58 UTC, by GT5; 21 of 21)
- taken by GT5, 2026-12-23 12:46 UTC
- branch: claude/prod-perf-keep @ c2b24555; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_sweep | **red** (exit 1) | 345 | 3.0 | 0 | 0 |
| test_region_stream_cost | PASS | 335 | 4.4 | 0 | 0 |
| test_way_floor | PASS | 67 | 2.8 | 0 | 0 |
| test_town_variants | PASS | 68 | 2.2 | 0 | 0 |
| test_valley_ground | **red** (exit 1) | 138 | 2.0 | 0 | 0 |
| test_region_sites | PASS | 173 | 2.9 | 0 | 0 |
| test_settlement_actors | **red** (exit 1) | 43 | 2.0 | 0 | 0 |
| test_settlement_doors | PASS | 331 | 4.4 | 0 | 0 |
| test_region_pages | PASS | 478 | 3.2 | 0 | 1 |
| test_valley_ground_on_batch4_cef96a0f | **red** (exit 1) | 130 | 2.0 | 0 | 0 |
| test_settlement_actors_on_batch4_cef96a0f | **red** (exit 1) | 60 | 1.9 | 0 | 0 |
| test_ways_ridden | **no end** (cut at 2400 s) | 2400 | 5.4 | 0 | 0 |
| test_ways_ridden_set_2 | PASS | 681 | 3.7 | 0 | 0 |
| test_ways_ridden_set_3 | PASS | 382 | 3.7 | 0 | 0 |
| test_region_safety | **red** (exit 1) | 462 | 4.2 | 0 | 1 |
| test_ways_ridden_set_4 | PASS | 381 | 3.3 | 0 | 0 |
| test_ways_ridden_set_5 | PASS | 387 | 3.5 | 0 | 0 |
| test_ways_ridden_set_6 | PASS | 225 | 3.0 | 0 | 0 |
| test_ways_ridden_set_1_on_batch4 | no verdict: killed for memory by an import GT5 ran beside it | 318 | 5.6 | 0 | 0 |
| test_ways_ridden_set_1_again | PASS | 450 | 3.7 | 0 | 0 |
| test_region_safety_again | PASS | 513 | 4.0 | 0 | 1 |



### test_region_sweep: 4 lines
```
ok   east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (0 misses) and so was the ground 250 m ahead (0 misses)
ok   corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 453 looks (0 misses) and so was the ground 250 m ahead (0 misses)
FAIL static memory is back where it began: 1220 MB before, 1809 MB at the peak of the sweep, 1282 MB after
     block job on a worker: median 364 ms, slowest 2156 ms
```

### test_region_sweep: failing lines
```
FAIL static memory is back where it began: 1220 MB before, 1809 MB at the peak of the sweep, 1282 MB after
REGION SWEEP: 1 FAILED
```

### test_valley_ground: failing lines
```
  [FAIL] no 0.25 m stair drawn across a road bed (road_ledges=1)
```

### test_settlement_actors: failing lines
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
```

### test_valley_ground_on_batch4_cef96a0f: failing lines
```
  [FAIL] no 0.25 m stair drawn across a road bed (road_ledges=1)
```

### test_settlement_actors_on_batch4_cef96a0f: failing lines
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
```

### test_ways_ridden: failing lines
```
FAIL the ground was there under every step (1 places it was not)
FAIL gate: 6 places a cart would stop at
FAIL gate: 2 places a cart would stop at
```

### test_region_safety: failing lines
```
FAIL R1 the loading card came up 930 ms into the 15326 ms hold and is gone once he is set down
REGION SAFETY: FAILED (82 passed, 1 failed)
```

### test_ways_ridden_set_1_on_batch4: failing lines
```

region settlement hamlet_1 "" at (-540, -40): cloth, green round market, 77 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "" at (-320, 500): grain, street round market, 147 buildings, imperial, temperate_meadow
region settlement hamlet_3 "" at (-400, -500): timber, scatter round market, 43 buildings, hedgefolk, deepwood
ok   set 1: a country opened, seed 2
ok   its seed is the one asked for, 3 towns
ok   no mouth and no farmstead stands in a road
ok   entrance_site_1 put back on its road is caught
ok   entrance_site_2 put back on its road is caught
ok   entrance_site_3 put back on its road is caught
       ["town:fenfolk", "city:imperial", "village:hedgefolk"]; 9 gates, 0 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
```

## Notes
- **test_region_sweep: the natural slopes' two faults are mended here: 1220 / 1809 / 1282 MB (batch 2: 2130 at the start) and no look without ground, neither under the focus nor 250 m ahead.** Slowest block job 2.2 s (batch 1: under 0.8). What is still red is batch 1's own row, +62 MB left where 48 are allowed; two commits of batch 1 are being measured for it (RES 114906).
- **Both reds are the base's: batch 4 (cef96a0f) fails test_valley_ground (road_ledges=1, one 0.25 m stair across a road bed) and test_settlement_actors in the same rows with the same numbers.** In test_settlement_actors the game's row holds (0 legs astray); what fails is its planted fault on seed 4: with the links taken out it finds 0 astray too, so it proves nothing there any more. It was green on 6b9b2aab, part of batch 2; batch 2 itself follows in 1223_105754_look-batch2b.
- test_ways_ridden: cut at 2400 s after sets 0 to 3 (the seven sets take over an hour here); set 0 and 2 green, set 3 its 2 gate places, red on claude/one too (GT7), set 1 ground not there in time in three gates: set 1 runs again and on batch 4; sets 2 to 6 have rows of their own.
- set 3 by itself is green (0 gate places); its 2 places came only after sets 0 to 2 in one process, with memory at 5.4 GB. So the gate rows depend on how soon the ground comes, not on the gates.
- test_region_safety's red is a time: the loading card came after 930 ms, 380 to 700 are allowed (two jobs beside); on f00b14e8 it was 575 ms here. **More telling is the hold: 15.3 s until he is set down after a teleport into the country, 3.5 s on f00b14e8.** It runs once more.
- **All seven sets of test_ways_ridden are green one by one, set 1 too**: its red (ground late in three gates) came only in the long run of all sets in one process, probably late loading under load. test_region_safety's loading card is in time on the second run (455 ms). **What stays is the hold after a teleport into the country: 14.0 and 15.3 s here, 3.5 s on f00b14e8, which has no natural slopes yet. No row asks for it, but a player waits it out.**
