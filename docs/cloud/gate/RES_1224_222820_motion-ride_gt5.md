# Result 1224_222820_motion-ride_gt5 (final, 23:00 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-24 22:29 UTC
- branch: claude/prod-motion-ride @ 67e29b01; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_river_country | **red** (exit 1) | 478 | 3.7 | 0 | 1 |
| test_n_water_e2e | PASS | 731 | 3.8 | 0 | 2 |
| test_valley_saddle | PASS | 705 | 3.8 | 0 | 2 |
| test_ride_beats_running | **red** (exit 1) | 1019 | 3.7 | 0 | 1 |



### test_horse_river_country: failing lines
```
FAIL CR1 and mostly riding straight on finds it  [4 of 13 not: ["(-88.0, -296.0) 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 5m+0.0wa~ 1m+0.5wa~ 1m+0.3wa~ 0m+0.0sl~ 0m+0.0wa~ 5m+1.1wa", "(56.0, -880.0) 0m+0.0wa~ 0m-0.0wa~ 4m+1.0wa 1m+1.0wa 0m+0.0wa~ 0m+0.0wa~ 1m+0.7wa 3m+1.6sl 2m-0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~", "(-816.0, -264.0) 6m+1.2wa 7m+1.0wa 4m-0.0wa~ 6m+0.5sl~ 5m+1.2wa 1m+0.5wa~ 1m+0.5wa~ 0m+0.0wa~ 0m+0.0wa~ 1m+0.5wa~ 1m+0.5wa~ 8m+1.1wa", "(104.0, -808.0) 0m+0.0sl~ 9m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 1m+0.0wa~ 2m+1.5wa 0m+0.0sl~ 0m+0.0sl~ 0m+0.0sl~"]]
HORSE RIVER COUNTRY: FAIL
```

### test_ride_beats_running: failing lines
```
  [FAIL] ROAD :: she keeps to the road -- 6.2 m at (487, 282), 5.7 m/s
```

## Notes
- test_horse_ride: green at GT3 on the same sha (RES_1224_222450_motion-ride_gt3). test_horse_river_country is red here as at GT10, the same row and the same four places, 4 of 13 where three are allowed: it does not depend on the box.
- test_ride_beats_running: one row red, ROAD, she leaves the road by 6.2 m at (487, 282) at 5.7 m/s; the same bend as before, where it was 10.9 m on 303d042e and 10.5 m on the commit GT8 ran. So 67e29b01 made it better, not yet good. Everything else is green, and so are test_n_water_e2e and test_valley_saddle.
