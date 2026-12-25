# Result 1225_041804_motion-ride_gt4 (part, 04:22 UTC, 1 to come)
- branch: claude/prod-motion-ride; run on badc8601; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ride_pose | - | PASS | 33 | 2.5 | 0 | - | badc8601 |
| test_horse_ride | - | RED (exit 1) | 39 | 2.5 | 0 | - | badc8601 |

test_horse_ride, the failing lines:
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
SUMMARY 86/87
```

To come: test_whistle_town
