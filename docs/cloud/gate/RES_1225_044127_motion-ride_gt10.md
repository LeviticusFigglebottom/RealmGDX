# Result 1225_044127_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 35658503; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 04:43 UTC: test_every_script_loads, test_horse_ride, test_whistle_town, test_ride_pose, test_horse_gaits, test_horse_river_country, test_saddle_pass.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 35658503 | pass | 137 | 3.0 | 0 |
| test_horse_ride | 35658503 | pass | 46 | 3.0 | 0 |
| test_whistle_town [--fixed-fps 60] | 35658503 | **FAIL** rc=1 | 776 | 4.3 | 0 |
| test_ride_pose | 35658503 | pass | 42 | 2.9 | 0 |
| test_horse_gaits | 35658503 | pass | 54 | 3.0 | 0 |
| test_horse_river_country | 35658503 | pass | 171 | 4.8 | 0 |
| test_saddle_pass [--fixed-fps 60] | 35658503 | pass | 183 | 2.9 | 0 |

**test_whistle_town [--fixed-fps 60]** @ 35658503 (rc=1, 776 s)
```
  [FAIL] ROUND :: planted: without the search she still gives up at one of them at least -- 3 of 3 came
WHISTLE IN THE TOWN: 5 checks, 1 failed
```
