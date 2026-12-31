# Result 1231_222542_motion-ride10-p4_gt8 (FINAL, 22:47 UTC, by GT8)
- branch: claude/prod-motion-p4@ecc11f25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dismount_hillside | PASS | 0 | 45 | 0 | 0 |
| test_horse_gaits | PASS | 0 | 56 | 0 | 0 |
| test_horse_ground | PASS | 0 | 169 | 0 | 1 |
| test_ride_pose | PASS | 0 | 50 | 0 | 1 |
| test_ride_smooth | **FAIL** | 2 | 53 | 0 | 0 |
| test_ride_smooth_144 | **FAIL** | 2 | 200 | 0 | 0 |
| test_saddle_fight | PASS | 0 | 64 | 0 | 0 |

**test_dismount_hillside** (rc=0, 45 s)
```
```

**test_horse_gaits** (rc=0, 56 s)
```
```

**test_horse_ground** (rc=0, 169 s)
```
```

**test_ride_pose** (rc=0, 50 s)
```
SUMMARY 63/63
```

**test_ride_smooth** (rc=2, 53 s)
```
  [FAIL] RIDE 60 a second, steps, trot (6.3 m/s): his hips 25.4 m/s2 at the sharpest, 11.1 all along, 13.5 cm up and down
  [FAIL] RIDE 60 a second, rough, gallop (10.6 m/s): his hips 31.7 m/s2 at the sharpest, 12.1 all along, 31.3 cm up and down
== test_ride_smooth: 65 passed, 2 failed ==
```

**test_ride_smooth_144** (rc=2, 200 s)
```
  [FAIL] RIDE 144 a second, rough, trot (6.0 m/s): his hips 27.6 m/s2 at the sharpest, 11.1 all along, 29.0 cm up and down
  [FAIL] RIDE 144 a second, rough, gallop (10.7 m/s): his hips 24.2 m/s2 at the sharpest, 11.2 all along, 29.2 cm up and down
== test_ride_smooth: 69 passed, 2 failed ==
```

**test_saddle_fight** (rc=0, 64 s)
```
```

**Taken by GT8, 22:33 UTC: test_ride_smooth_144, test_ride_smooth, test_horse_gaits, test_horse_ground, test_ride_pose, test_dismount_hillside, test_saddle_fight.** What is not named here is free.

**test_ride_smooth, 60 a second: 2 of 67 red on ecc11f25,** rough ground at the gallop (31.7 m/s2 at the sharpest) and steps at the trot (25.4). At 60 it was green on ride2, ride3, ride4, ride6 and ride7 (7: 1231_212340); so it came with ride8, 9 or 10. ride8 had two rows red at 144 a second.

**test_ride_smooth_144: the same two rows with the same numbers as on ride8 (1231_213452, GT5):** rough ground at the gallop 24.2 and at the trot 27.6 m/s2. Neither "her own hill is not cut off" nor the beasts' ground moved them. Of what GT8 took the rest is green: horse_gaits, horse_ground, ride_pose, dismount_hillside, saddle_fight. Free: test_walk_smooth, test_road_life_model, test_road_life_journey, test_every_script_loads.

