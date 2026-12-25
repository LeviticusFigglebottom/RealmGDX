# Result 1225_201703_motion-down3_gt3 (part, 1 to come, 20:26 UTC, by GT3)
- branch: claude/prod-motion-getting-down @ f32b58fe7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_mount_saved_e2e.** Whoever takes one of these: name it in your RES file, and it leaves this list.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_getting_down

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_getting_down | **red** | 126 | 4.2 | 1 |
| test_ride_pose | PASS | 48 | 3.1 | 1 |

test_getting_down:
```
  [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m and 0.000 rad before, 0.02 m after
```
