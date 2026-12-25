# Result 1225_181403_perf-pagesday2_gt5 (partial, 19:13 UTC, by GT5; 5 of 6)
- taken by GT5, 2026-12-25 18:18 UTC
- branch: claude/prod-perf-pagesday @ d12f9316; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | exit 0 | 191 | 3.0 | 0 | 0 |
| test_pages_new_day | exit 0 | 227 | 4.1 | 0 | 1 |
| test_pages_new_day__planted | **red** (exit 1) | 226 | 4.1 | 0 | 1 |
| test_ten_screens_host | exit 0 | 93 | 3.0 | 0 | 0 |
| test_pages_ahead | exit 0 | 340 | 4.1 | 0 | 1 |

Still to come: test_map_country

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

## Notes
- the --planted run is the planted fault: see its rows; red is what it should give.
