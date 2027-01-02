# Result 0102_idle_2b-checks_gt3 (FINAL, 15:15 UTC, by GT3)
- branch: claude/project-thread-j29d3b @ 8660ad21e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**In short: nothing red comes from Cloud E's two fixes.**
- **data_tools: all 116 checks green on 8660ad21eb**, 114 in the whole run and two by themselves afterwards. The table's red is GT3's own fault, not the branch's: GT3 had laid a trimmed copy of a test into its tree while data_tools ran, and test_list_guard rightly named that file as standing in no list. With the copy taken away both of its checks pass (7 passed; 1726 rows, 0 findings). The whole took 2596 s on this machine, beside another job for most of it.
- GitHub's own four checks on 8660ad21eb are all green too (data_tools came last; seen 15:14 UTC).
- **test_leaving_asks without its row LA9: green, 10 of 10.** With LA9 it is red and hangs, as known (below). At its end it leaves 1 CanvasItem and 3 objects behind; not looked into.
- **test_leaving_early: LE3 and LE6 red, as on 2b before the fixes** (below).

**Not asked for.** The newest preview head: 2b (c8fdc7b2) with Cloud E's two fixes, the typed counter in game/core/workers_end.gd and the counts in DIALOGUE.md. Asked here: data_tools, which was still running on GitHub, and the two suites on leaving the game, which use the changed line.

**test_leaving_early red here is not from Cloud E's fixes:** LE3 (exit code 134, twice) and LE6 (the slowest gone after 10278 ms, limit ten seconds) were already red on 2b itself, c8fdc7b2, and on PERF's own commit 24006903, four runs of GT10 (RES_0101_idle_z-2b_gt10.md, RES_0101_114605_perf-ends2_gt10.md); LE6 was green in one of them, so it is the clock. GT10's reading of LE3, which the test's text bears out: on four cores the pool has one thread for low tasks, and the test's 40 low tasks of 40 to 99 ms need nearly the net's whole three seconds (LONGEST_MS) one after another. For PERF: a count of tasks that follows the count of cores would make the row say the same on every machine. Not run again.

**test_leaving_asks: LA9 red, then it stands still; stopped by GT3 after 19 minutes. Known, older than this head, and the test's:** GT4 (RES_0101_032503_t-player5-whole-p4_gt4.md) and GT5 (RES_0101_idle_sk-after-sweep3_gt5.md) found the same: the row waits for a card that 730889661d took away on purpose, its Escape then opens the pause menu, and its wait for play time has no end. It costs every runner up to 30 minutes until the row asks for a fact that still brings a card, and _play has an end. test_leaving_asks_without_la9 is the same suite with that one row cut out, in GT3's tree only.

1 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_leaving_asks_without_la9

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 2598 | 3.0 | 0 |
| test_leaving_asks | **red** | 1138 | 4.8 | 1 |
| test_leaving_asks_without_la9 | PASS | 307 | 6.0 | 1 |
| test_leaving_early | **red** | 645 | 9.3 | 1 |

data_tools:
```
=================================== FAILURES ===================================
FAILED tools/ci/test_list_guard/tests/test_test_list_guard.py::test_repo_is_clean
-- FAIL: test_list_guard tests (planted faults) (2 s)
-- FAIL: test_list_guard (every listed test can run and end) (0 s)
FAILED: test_list_guard tests (planted faults)
FAILED: test_list_guard (every listed test can run and end)
```

test_leaving_asks:
```
  [FAIL] LA9 :: nothing is told in a fight; after it he is, and Esc puts it away -- [true, true, false]
```

test_leaving_early:
```
FAIL LE3: left with the pool full: exit code 134, 3451 ms after it was told
FAIL LE3: left with the pool full: exit code 134, 3384 ms after it was told
FAIL LE6: the slowest was gone after 10278 ms
```
