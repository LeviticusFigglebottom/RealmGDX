# Result 1231_213452_motion-ride8-p4_gt9 (part, 5 to come, by GT9)
- branch: claude/prod-motion-p4 @ 64508b28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:36 UTC: test_every_script_loads, test_horse_gaits, test_horse_ground, test_horse_ride, test_ride_pose, test_road_life_model, test_road_life_journey.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 64508b28 | pass | 110 | 3.5 | 0 |
| test_horse_gaits | 64508b28 | **FAIL** rc=1 | 44 | 3.4 | 0 |

**test_horse_gaits** @ 64508b28 (rc=1, 44 s)
```
  [FAIL] HILL: 25 degrees, sprint held -- 7.7 m/s, 7.5 cm off the ground at worst
HORSE GAITS: 58 checks, 1 failed
```
