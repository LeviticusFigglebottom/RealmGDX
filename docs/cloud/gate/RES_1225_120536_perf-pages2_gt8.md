# Result 1225_120536_perf-pages2_gt8 (final, 15:26 UTC, by GT8)
- branch: claude/prod-perf-pages@8d2b5c56; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_pages_ahead | **FAIL** | 1 | 188 | 0 | 1 |

**test_pages_ahead** (rc=1, 188 s)
```
CHECK FAIL PA1: journal, pack and map stand before the first key [&"journal"]
CHECK FAIL PA5: a frame of the card's wait builds one piece, never two [0, 0]
CHECK FAIL PA2: one piece a frame, never two 0
CHECK FAIL PA2: in the end all ten stand 3
CHECK FAIL PA4: the chronicle tab finds its book ready [0, 1]
CHECK FAIL PA4: a new day, and the book is read anew [0, 2]
TEST pages_ahead FAIL (9 checks, 6 failed)
```

**Taken by GT8, 12:17 UTC: test_pages_ahead.** What is not named here is not mine.

**The plant is caught: red at PA1, PA2 (both rows) and PA5, as it must be; PA4 (both rows) goes red with it.** Rows that failed:
```
CHECK FAIL PA1: journal, pack and map stand before the first key [&"journal"]
CHECK FAIL PA5: a frame of the card's wait builds one piece, never two [0, 0]
CHECK FAIL PA2: one piece a frame, never two 0
CHECK FAIL PA2: in the end all ten stand 3
CHECK FAIL PA4: the chronicle tab finds its book ready [0, 1]
CHECK FAIL PA4: a new day, and the book is read anew [0, 2]
TEST pages_ahead FAIL (9 checks, 6 failed)
```

