# Result 1231_213452_motion-ride8-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-motion-p4 @ 64508b28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT9, 21:36 UTC: test_every_script_loads, test_horse_gaits, test_horse_ground, test_horse_ride, test_ride_pose, test_road_life_model, test_road_life_journey.** What is not named here is free.

**test_horse_gaits: 15 degrees is mended (0.0 cm up and down), 25 degrees is not: 7.5 cm, just over the bound.** Where it comes from: ffce378f 0.0 cm (GT5), 65d42c3c 6.7 (GT5), 51ebd9dc 6.7, 79712b10 8.7, 813d1425 7.2 (GT5), 64508b28 7.5. The step from 0 to 6.7 is 65d42c3c, "at speed her legs take up what is shorter than her stride"; the ways of asking the ground since then move it by a centimetre or two only.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 64508b28 | pass | 110 | 3.5 | 0 |
| test_horse_gaits | 64508b28 | **FAIL** rc=1 | 44 | 3.4 | 0 |
| test_horse_ground | 64508b28 | pass | 143 | 5.3 | 0 |
| test_horse_ride | 64508b28 | pass | 44 | 3.4 | 0 |
| test_ride_pose | 64508b28 | pass | 38 | 3.5 | 0 |
| test_road_life_model | 64508b28 | pass | 68 | 3.5 | 0 |
| test_road_life_journey | 64508b28 | pass | 566 | 5.2 | 0 |

**test_horse_gaits** @ 64508b28 (rc=1, 44 s)
```
  [FAIL] HILL: 25 degrees, sprint held -- 7.7 m/s, 7.5 cm off the ground at worst
HORSE GAITS: 58 checks, 1 failed
```
