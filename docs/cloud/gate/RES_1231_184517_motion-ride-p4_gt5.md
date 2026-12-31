# Result 1231_184517_motion-ride-p4_gt5 (final, 19:15 UTC, by GT5; 7 of 7)
- taken by GT5, 2026-12-31 18:52 UTC
- branch: claude/prod-motion-p4 @ ffce378f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_smooth | **red** (exit 14) | 368 | 6.5 | 0 | 0 |
| test_ride_pose | PASS | 58 | 3.3 | 0 | 1 |
| test_horse_ride | PASS | 67 | 3.2 | 0 | 1 |
| test_horse_gaits | PASS | 76 | 3.2 | 0 | 0 |
| test_road_life_model | PASS | 117 | 3.3 | 0 | 0 |
| test_getting_on | PASS | 283 | 4.6 | 0 | 1 |
| test_getting_down | PASS | 240 | 4.4 | 0 | 0 |

Nothing to come here.

### test_ride_smooth: failing lines
```
  [FAIL] LENS 60 a second, bridge, canter: the lens 6.9 m/s2, 3.2, 29.2 cm
  [FAIL] LENS 60 a second, bridge, gallop: the lens 9.0 m/s2, 4.4, 39.8 cm
  [FAIL] LENS 60 a second, rough, trot: the lens 10.3 m/s2, 4.9, 25.2 cm
  [FAIL] RIDE 60 a second, rough, canter (8.1 m/s): his hips 26.5 m/s2 at the sharpest, 13.5 all along, 42.0 cm up and down
  [FAIL] LENS 60 a second, rough, canter: the lens 12.3 m/s2, 6.6, 32.6 cm
  [FAIL] RIDE 60 a second, rough, gallop (10.6 m/s): his hips 40.8 m/s2 at the sharpest, 16.9 all along, 48.3 cm up and down
  [FAIL] LENS 60 a second, rough, gallop: the lens 18.0 m/s2, 9.0, 36.7 cm
  [FAIL] LENS 144 a second, bridge, gallop: the lens 9.6 m/s2, 4.4, 38.9 cm
  [FAIL] RIDE 144 a second, rough, trot (6.0 m/s): his hips 28.0 m/s2 at the sharpest, 12.3 all along, 38.9 cm up and down
  [FAIL] LENS 144 a second, rough, trot: the lens 9.6 m/s2, 4.8, 25.0 cm
  [FAIL] LENS 144 a second, rough, canter: the lens 11.4 m/s2, 6.6, 33.8 cm
  [FAIL] RIDE 144 a second, rough, gallop (10.7 m/s): his hips 38.0 m/s2 at the sharpest, 17.2 all along, 47.1 cm up and down
  [FAIL] LENS 144 a second, rough, gallop: the lens 18.2 m/s2, 8.9, 36.4 cm
  [FAIL] PLANT as it was (back): his hips are over the limit at { "flat walk": "32", "flat trot": "50", "steps walk": "35", "steps trot": "56", "steps canter": "35" }
```

## Notes
- test_ride_smooth: 123 rows green, 14 red, 368 s, 6.5 GB at its peak. Red are the rough ground (trot, canter, gallop: his hips and the lens), the lens on the bridge at the canter and gallop, and the row PLANT as it was (back), whose planted fault is not over the limit at every gait. 60 and 144 frames a second agree. The suite is new on this branch, so the base has no row.
- test_horse_ground: killed once for memory, no verdict here; it runs on the newer 65d42c3c (1231_190251_motion-ride2-p4).
