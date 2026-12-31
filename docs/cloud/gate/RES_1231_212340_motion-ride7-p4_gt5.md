# Result 1231_212340_motion-ride7-p4_gt5 (partial, 21:29 UTC, by GT5; 1 of 6)
- taken by GT5, 2026-12-31 21:25 UTC
- branch: claude/prod-motion-p4 @ 813d1425; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_gaits | **red** (exit 1) | 68 | 3.2 | 0 | 0 |

Still to come: test_horse_ground, test_ride_smooth_144, test_ride_smooth, test_ride_pose, test_horse_ride

### test_horse_gaits: failing lines
```
  [FAIL] HILL: 25 degrees, sprint held -- 7.7 m/s, 7.2 cm off the ground at worst
```
