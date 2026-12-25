# Result 1225_161306_motion-mounttrace_gt3 (final, 16:22 UTC, by GT3)
- branch: claude/motion-mount-trace @ f17bae55c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_pose | **red** | 41 | 3.0 | 0 |

test_ride_pose:
```
  [FAIL] HELD :: mount: something carries him all the way — 31 ticks at most with nothing under him, his soles 1.19 m up then; 0:floor 32:- 63:hands 69:seat 
```
