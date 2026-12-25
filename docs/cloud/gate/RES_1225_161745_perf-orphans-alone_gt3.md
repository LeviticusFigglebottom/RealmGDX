# Result 1225_161745_perf-orphans-alone_gt3 (final, 16:43 UTC, by GT3)
- branch: claude/prod-perf-orphans @ 712f36ba4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The same single red as in the planted run on 968301049, and it is the test, not the leak:** `LB2 a step did wait with a node in its hand: something was tested`: on this machine no closing found a node in the hands of a waiting step (0 every time), so the rows "nothing is left behind" are green without having been tried. The newer 200a665c7 (1225_163004_perf-orphans-lb3) is with GT5.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_left_behind | **red** | 376 | 5.8 | 1 |

test_region_left_behind:
```
FAIL LB2 a step did wait with a node in its hand: something was tested  []
REGION LEFT BEHIND: FAIL (1)
```
