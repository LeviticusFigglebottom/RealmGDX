# Result 1225_042220_motion-ride_gt9 (complete, by GT9)
- branch: claude/prod-motion-ride @ badc8601; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 04:24 UTC, all three.**

**test_horse_ride, one row red, CALL:** whistled from 60 m she stands 10.50 m off after 20 s, 16 steps refused for the slope. The same row as on fa1a0af8, whose cause another runner has proved: the new search for a way round in horse_comes.gd (with `seeks = false` she is there after 13.5 s). badc8601 has not mended it.

**test_whistle_town, 3 of 5:** of 60 whistles in the town she did not come to 5, though each had a way for a horse (COMES); and one of the places she had given up before is slow, 40.0 s from 17.2 m (ROUND). Both rows whole below. The longest of the whistles she did come to took 32.2 s.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_ride | badc8601 | **FAIL** rc=1 | 44 | 2.6 | 0 |
| test_ride_pose | badc8601 | pass | 40 | 2.6 | 0 |
| test_whistle_town [--fixed-fps 60] | badc8601 | **FAIL** rc=2 | 636 | 3.9 | 0 |

**test_horse_ride** @ badc8601 (rc=1, 44 s)
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
SUMMARY 86/87
```

**test_whistle_town [--fixed-fps 60]** @ badc8601 (rc=2, 636 s)
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 0 without any way for a horse, 5 she did not come to, the longest of the others 32.2 s
  [FAIL] ROUND :: from where she gave up before she comes now -- 17.2 m 6.4 s; 1.1 m 12.6 s; 1.3 m 18.3 s; 17.2 m 40.0 s; 1.1 m 24.8 s; 1.1 m 17.4 s; 
WHISTLE IN THE TOWN: 5 checks, 2 failed
```
