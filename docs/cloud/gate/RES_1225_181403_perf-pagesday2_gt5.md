# Result 1225_181403_perf-pagesday2_gt5 (partial, 19:07 UTC, by GT5; 2 of 6)
- taken by GT5, 2026-12-25 18:18 UTC
- branch: claude/prod-perf-pagesday @ d12f9316; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | exit 0 | 191 | 3.0 | 0 | 0 |
| test_pages_new_day | exit 0 | 227 | 4.1 | 0 | 1 |

Still to come: test_pages_new_day__planted, test_pages_ahead, test_ten_screens_host, test_map_country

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
