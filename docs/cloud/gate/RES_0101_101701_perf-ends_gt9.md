# Result 0101_101701_perf-ends_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-perf-ends-p4 @ 072f5179; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 10

**Taken by GT9, 10:17 UTC: test_first_page, test_launcher, test_every_script_loads.** What is not named here is free.

**test_first_page F7 is a real fall on Linux, every time (134, an abort without a word): 4 of 4, and the game itself too** (`godot --path game --quit-after 200`, 134 after 43 s). Your page does wait for the reading; the fall comes after it.
- By a bare script: `load_threaded_request` of the launcher, 2.5 s later `load_threaded_get` (comes back after 40 to 47 s with the scene), then at once `quit(0)`: 134. The same without sub threads: 134. Two frames between: 134. **One second of frames between: 0, twice.**
- Under gdb the first signal is a SIGSEGV in "WorkerThread 0", while the main thread waits for it in the engine's way out. So a worker still has something in hand when the scene is already there, and the engine is torn down under it.
- So waiting for the scene is not enough: after it the workers need a moment. **A plain wait without frames does it too:** `OS.delay_msec(1500)` after the scene is there, then `quit(0)`: 0 (test_end_after_wait_gt9, one run, 50 s). So one such line after `load_threaded_get` in `_exit_tree` is the likely cure; I have not tried it in the page itself, nor looked for the shortest time that is enough.

**test_launcher is green** (247 s, 7.4 GB at most).
0101_114605_perf-ends2 (24006903) replaces it, with GT10

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 072f5179 | pass | 100 | 3.7 | 0 |
| test_first_page | 072f5179 | **FAIL** rc=1 | 102 | 3.9 | 0 |
| test_launcher [--fixed-fps 60] | 072f5179 | pass | 247 | 7.4 | 0 |
| test_end_after_wait_gt9 (waits_1.5_s_without_frames) | 072f5179 | pass | 50 | 3.7 | 0 |

**test_first_page** @ 072f5179 (rc=1, 102 s)
```
FAIL F7: told to end while it reads: exit code 134 after 50262 ms
```

test_end_after_wait_gt9 (waits_1.5_s_without_frames) @ 072f5179, lines asked for:
```
got after 43157 ms: (res://scenes/launcher.tscn):<PackedScene#-9223372008736160240>
```
