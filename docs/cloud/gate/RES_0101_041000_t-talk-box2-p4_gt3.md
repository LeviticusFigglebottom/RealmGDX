# Result 0101_041000_t-talk-box2-p4_gt3 (FINAL, 04:58 UTC, by GT3)
- branch: claude/cloud-t-talk-box-p4 @ 227f754bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL: test_pages_after_load on 227f754bfa swings: red once (PG2), then green, 6 of 6.** In the red run the character page read "Health: 100 of 100" first and "You are soaked." when bound anew: he got wet between the two readings. Nothing else differed in ten pages, so it goes with the weather of the moment and not with the cards; the test might compare without the weather's line.

**test_pages_after_load: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_pages_after_load, test_pages_after_load.again

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_pages_after_load | **red** | 220 | 5.5 | 1 |
| test_pages_after_load.again | PASS | 221 | 5.4 | 1 |

test_pages_after_load:
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
```
