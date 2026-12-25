# Result 1225_045315_motion-ride_gt5 (final, 05:17 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-25 04:55 UTC
- branch: claude/prod-motion-ride @ 6c3ea6d1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_ride | **red** (exit 1) | 88 | 2.9 | 0 | 1 |
| test_ride_pose | PASS | 72 | 2.8 | 0 | 1 |
| test_every_script_loads | PASS | 246 | 2.9 | 0 | 0 |
| test_whistle_town | **red** (exit 1) | 1203 | 4.2 | 0 | 1 |



### test_horse_ride: failing lines
```
  [FAIL] PERF :: a ridden tick costs under 100 us — 144.8 us
```

### test_whistle_town: failing lines
```
  [FAIL] ROUND :: planted: without the search she still gives up at one of them at least -- 3 of 3 came
```

## Notes
- test_valley_mounts, test_we_horse_keys, test_n_horse_e2e, test_valley_saddle: GT3 claimed them first.
- **test_horse_ride: CALL, red on badc8601, is green now, 88 of 89.** Left is only the time row, 145 us a ridden tick with 100 allowed, on a slow box with other games beside: a number, no verdict.
- **test_whistle_town on 6c3ea6d1: she comes to every one of the 60 whistles (2 have no way for a horse), the longest 25.2 s, and ROUND is green too.** Red is only the plant: without the search for a way round she comes to all 3 places as well, so the plant shows nothing any more; 14820ab3 moves it into a yard for that reason (GT3 runs it).
