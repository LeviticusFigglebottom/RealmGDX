# Result 1225_094840_perf-quick4_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-perf-quicksave @ 1e8e659c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 09:56 UTC: test_every_script_loads, test_failed_quick_load_keeps_band, test_leaving_asks, test_quick_save_behind_play, test_valley_save_behind_play.** What is not named here is free.


**test_quick_save_behind_play, 9 of 10, Q10, and it is luck, not a fault of saving:** the test waits 0.1 s after the way back for the session's book, which is handed over by a poll every 0.25 s (another runner's finding on the same code: red once, right the second time). It peaks at 8.5 GB here, so it wants a box to itself. test_valley_save_behind_play is not run here: 1225_105101_perf-quick5 (GT3) has both on the newer commit. The other three are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 1e8e659c | pass | 134 | 3.0 | 0 |
| test_failed_quick_load_keeps_band | 1e8e659c | pass | 304 | 4.5 | 0 |
| test_leaving_asks | 1e8e659c | pass | 418 | 5.6 | 0 |
| test_quick_save_behind_play | 1e8e659c | **FAIL** rc=1 | 552 | 8.5 | 0 |

**test_quick_save_behind_play** @ 1e8e659c (rc=1, 552 s)
```
FAIL Q10 the people's part (129304 bytes) goes without the skill book their talk asks, which is the session's own again after the way back; planted, the book in it is 48076 bytes more
QUICK SAVE BEHIND PLAY: FAIL (9/10)
RESULT quick_save_behind_play 1 FAILED
```
