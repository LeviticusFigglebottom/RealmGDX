# Result 1231_204511_motion-ride6-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-motion-p4 @ 79712b10; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 20:57 UTC: test_every_script_loads, test_ride_smooth_144, test_ride_smooth, test_horse_ground, test_horse_gaits, test_ride_pose, test_horse_ride.** What is not named here is free.

**test_horse_gaits HILL is new:** down/up 25 degrees at a held sprint she is 8.7 cm off the ground at worst. The suite was green on 65d42c3c (1231_190251_motion-ride2-p4_gt5), its file is the same. The newest commit asks only three of the six places under her in a tick; the row "commit before" is the suite on 51ebd9dc and says whether it is that.

**Answer: it is the newest commit.** On 51ebd9dc the suite is green (15 degrees: 0.0 cm off the ground, 25 degrees: 6.7 cm); with 79712b10, three of six places a tick, it is 2.0 to 2.4 cm at 15 degrees and 8.7 cm at 25.

test_horse_ground and test_horse_ride were not run here: superseded by 1231_212340_motion-ride7-p4 (813d1425).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 79712b10 | pass | 122 | 3.5 | 0 |
| test_ride_smooth_144 | 79712b10 | pass | 154 | 3.6 | 0 |
| test_ride_smooth | 79712b10 | pass | 42 | 3.6 | 0 |
| test_horse_gaits | 79712b10 | **FAIL** rc=1 | 48 | 3.4 | 0 |
| test_ride_pose | 79712b10 | pass | 47 | 3.4 | 0 |
| test_horse_gaits (commit_before) | 51ebd9dc | pass | 42 | 3.4 | 0 |

**test_horse_gaits** @ 79712b10 (rc=1, 48 s)
```
  [FAIL] HILL: 25 degrees, sprint held -- 7.7 m/s, 8.7 cm off the ground at worst
HORSE GAITS: 58 checks, 1 failed
```
