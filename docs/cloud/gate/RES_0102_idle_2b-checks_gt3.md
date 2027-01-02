# Result 0102_idle_2b-checks_gt3 (part, 2 to come, 13:56 UTC, by GT3)
- branch: claude/project-thread-j29d3b @ 8660ad21e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: data_tools, test_leaving_asks.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Not asked for.** The newest preview head: 2b (c8fdc7b2) with Cloud E's two fixes, the typed counter in game/core/workers_end.gd and the counts in DIALOGUE.md. Asked here: data_tools, which was still running on GitHub, and the two suites on leaving the game, which use the changed line.

**test_leaving_early red here is not from Cloud E's fixes:** LE3 (exit code 134, twice) and LE6 (the slowest gone after 10278 ms, limit ten seconds) were already red on 2b itself, c8fdc7b2, and on PERF's own commit 24006903, four runs of GT10 (RES_0101_idle_z-2b_gt10.md, RES_0101_114605_perf-ends2_gt10.md); LE6 was green in one of them, so it is the clock. GT10's reading of LE3, which the test's text bears out: on four cores the pool has one thread for low tasks, and the test's 40 low tasks of 40 to 99 ms need nearly the net's whole three seconds (LONGEST_MS) one after another. For PERF: a count of tasks that follows the count of cores would make the row say the same on every machine. Not run again.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_leaving_early | **red** | 645 | 9.3 | 1 |

test_leaving_early:
```
FAIL LE3: left with the pool full: exit code 134, 3451 ms after it was told
FAIL LE3: left with the pool full: exit code 134, 3384 ms after it was told
FAIL LE6: the slowest was gone after 10278 ms
```
