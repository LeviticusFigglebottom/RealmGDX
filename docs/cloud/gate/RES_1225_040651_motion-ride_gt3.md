# Result 1225_040651_motion-ride_gt3 (part, 3 to come, 04:10 UTC, by GT3)
- branch: claude/prod-motion-ride @ fa1a0af87; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ride_pose.run2_traced, test_we_horse_keys, test_whistle_town.** Whoever takes one of these: name it in your RES file, and it leaves this list.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | PASS | 43 | 2.5 | 1 |
| test_ride_pose | **red** | 39 | 2.5 | 1 |

test_ride_pose:
```
  [FAIL] DISMOUNT :: his hands are on pommel and cantle until his feet are down — 38 ticks, 1.293 m off at the worst
```
