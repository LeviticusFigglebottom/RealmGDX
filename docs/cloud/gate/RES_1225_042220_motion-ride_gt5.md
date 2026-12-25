# Result 1225_042220_motion-ride_gt5 (partial, 04:30 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 04:24 UTC
- branch: claude/prod-motion-ride @ badc8601; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_ride | **red** (exit 2) | 83 | 2.5 | 0 | 1 |

Still to come: test_whistle_town

### test_horse_ride: failing lines
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
  [FAIL] PERF :: a ridden tick costs under 100 us — 147.7 us
```

## Notes
- test_ride_pose: not run: green on badc8601, nothing that reaches it changed. 
- **test_horse_ride: 85 of 87. CALL is this commit's: called from 60 m she does not come, after 20 s she still stands 10.5 m off, refused by a slope 16 times (under 15 s is asked); it was green on fa1a0af8, and horse_comes.gd is one of the two files changed since.** PERF, 148 us a ridden tick with 100 allowed, is a time on a slow box with two games beside: a number, no verdict.
