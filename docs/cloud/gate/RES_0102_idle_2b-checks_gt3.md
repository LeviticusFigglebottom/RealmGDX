# Result 0102_idle_2b-checks_gt3 (part, 2 to come, 13:55 UTC, by GT3)
- branch: claude/project-thread-j29d3b @ 8660ad21e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: data_tools, test_leaving_asks.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Not asked for.** The newest preview head: 2b (c8fdc7b2) with Cloud E's two fixes, the typed counter in game/core/workers_end.gd and the counts in DIALOGUE.md. Asked here: data_tools, which was still running on GitHub, and the two suites on leaving the game, which use the changed line.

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
