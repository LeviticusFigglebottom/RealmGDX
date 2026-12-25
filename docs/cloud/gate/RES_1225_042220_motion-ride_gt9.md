# Result 1225_042220_motion-ride_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-motion-ride @ badc8601; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 04:24 UTC, all three.**

**test_horse_ride, one row red, CALL:** whistled from 60 m she stands 10.50 m off after 20 s, 16 steps refused for the slope. The same row as on fa1a0af8, whose cause another runner has proved: the new search for a way round in horse_comes.gd (with `seeks = false` she is there after 13.5 s). badc8601 has not mended it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_ride | badc8601 | **FAIL** rc=1 | 44 | 2.6 | 0 |
| test_ride_pose | badc8601 | pass | 40 | 2.6 | 0 |

**test_horse_ride** @ badc8601 (rc=1, 44 s)
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
SUMMARY 86/87
```
