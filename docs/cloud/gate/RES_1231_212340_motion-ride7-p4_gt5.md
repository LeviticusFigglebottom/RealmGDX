# Result 1231_212340_motion-ride7-p4_gt5 (FINAL, 21:37 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-31 21:25 UTC
- branch: claude/prod-motion-p4 @ 813d1425; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_gaits | **red** (exit 1) | 68 | 3.2 | 0 | 0 |
| test_horse_ground | PASS | 203 | 5.0 | 0 | 1 |
| test_ride_smooth_144 | PASS | 250 | 3.4 | 0 | 0 |
| test_ride_smooth | PASS | 63 | 3.4 | 0 | 0 |
| test_ride_pose | PASS | 67 | 3.3 | 0 | 1 |
| test_horse_ride | PASS | 63 | 3.2 | 0 | 1 |



### test_horse_gaits: failing lines
```
  [FAIL] HILL: 25 degrees, sprint held -- 7.7 m/s, 7.2 cm off the ground at worst
```

## Notes
- **test_horse_gaits HILL, 25 degrees at a held sprint, is not mended yet: 7.2 cm off the ground at worst (57 of 58).** The row over the day, the same suite: ffce378f 0.0 cm, 65d42c3c 6.7 cm (green, just under the bound), 79712b10 8.7 cm (GT's red on ride6), 813d1425 7.2 cm. So most of it came between ffce378f and 65d42c3c, before the change of the six places; the two later commits only move it over the bound and part of the way back. The 15 degree rows are 0.0 throughout.
