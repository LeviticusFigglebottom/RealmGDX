# Result 1225_181403_perf-pagesday2_gt5 (final, 19:44 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-25 18:18 UTC
- branch: claude/prod-perf-pagesday @ d12f9316; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | exit 0 | 191 | 3.0 | 0 | 0 |
| test_pages_new_day | exit 0 | 227 | 4.1 | 0 | 1 |
| test_pages_new_day__planted | **red** (exit 1) | 226 | 4.1 | 0 | 1 |
| test_ten_screens_host | exit 0 | 93 | 3.0 | 0 | 0 |
| test_pages_ahead | exit 0 | 340 | 4.1 | 0 | 1 |
| test_map_country | **red** (exit -15) | 2098 | 4.7 | 0 | 0 |



### test_every_script_loads: 0 lines
```

```

### test_pages_new_day: 8 lines
```
      a refill with the dressing, as a door does it: 527.1 ms
      map opens in 498.4 ms
      chronicle opens in 965.0 ms
      market opens in 194.7 ms
      the new day's part of the frame: 54.0 ms, filled on the spot 1377.9 ms
      map opens in 71.8 ms
      chronicle opens in 874.6 ms
      market opens in 80.8 ms
```

### test_pages_new_day__planted: 8 lines
```
      a refill with the dressing, as a door does it: 628.4 ms
      map opens in 341.3 ms
      chronicle opens in 1046.1 ms
      market opens in 198.4 ms
      the new day's part of the frame: 2112.3 ms, filled on the spot 2873.4 ms
      map opens in 39.2 ms
      chronicle opens in 1360.7 ms
      market opens in 79.3 ms
```

### test_pages_new_day__planted: failing lines
```
CHECK FAIL PN1: closed, the three wait to be filled [&"map", &"chronicle", &"market"]
TEST pages_new_day FAIL (11 checks, 1 failed)
```

### test_ten_screens_host: 0 lines
```

```

### test_pages_ahead: 0 lines
```

```

### test_map_country: 1 lines
```
CM7: the page opens in 34.6 ms, is read again in 5.5 ms, with new ground seen in 10.7 ms; the whole country was read in 31923 ms on a worker, a fine sheet in [10722, 11066, 7658, 9669, 9203, 0] ms
```

### test_map_country: failing lines
```
CHECK ok   CM14: the quick load gives him another valley (valley) 
region settlement hamlet_1 "Gwyniford" at (-120, -640): timber, street round timber_yard, 60 buildings, fenfolk, pine_upland
region settlement hamlet_2 "Yrumund" at (-520, -240): grain, ring round green, 68 buildings, fenfolk, steppe
region settlement hamlet_3 "Torunholt" at (500, 20): cloth, strand round fold, 27 buildings, imperial, chalk_downs
CHECK ok   CM14: the quick load gives him another valley (country) 
region settlement hamlet_1 "Gwyniford" at (-120, -640): timber, street round timber_yard, 60 buildings, fenfolk, pine_upland
region settlement hamlet_2 "Yrumund" at (-520, -240): grain, ring round green, 68 buildings, fenfolk, steppe
region settlement hamlet_3 "Torunholt" at (500, 20): cloth, strand round fold, 27 buildings, imperial, chalk_downs
CHECK ok   CM14: the quick load gives him another valley (land:768:600:600) 
CHECK ok   CM14: loaded while the map is drawn, the sheets of the valley he left stop, and none of them counts as drawn [[true, true, true], [["valley", false, true], ["country", false, true], ["land:768:600:600", false, true]]]
CHECK ok   CM14: the journey he went back to draws its own 
CHECK ok   CM14: a sheet nobody holds any more takes its picture out of the world [0, 1, 0]
CHECK ok   CM14: and nothing cried out on the way []
CHECK ok   CM14 planted: a script's error is heard 
TEST map_country PASS (42 checks, 0 failed)
```

## Notes
- the --planted run is the planted fault: see its rows; red is what it should give.
- test_map_country: all 42 rows green, 'TEST map_country PASS (42 checks, 0 failed)' at 19:20, 0 script errors, and then the game does not close; I ended it by hand after 24 silent minutes, so the red in the table is only my kill. Main thread in a condition wait with no time limit, all four pool workers asleep: the same as GT9 twice on d4e02e4d and GT4's cause in RES_1225_063239_country-map9_gt4 (work still queued in WorkerThreadPool at the quit). The --planted run is red exactly in PN1, as its header demands. So: 6 of 6 as they should be, apart from that hang.
