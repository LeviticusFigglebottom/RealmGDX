# Result 1230_133514_perf-wake8_gt3 (part, 2 to come, 13:46 UTC, by GT3)
- branch: claude/prod-perf-wake @ 4e2cfed9b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_key_as_told.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | **red** | 356 | 4.8 | 1 |

test_defeat_frame:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 112 ms, clock 168 ms, an hour's step 0.1 ms]
```
