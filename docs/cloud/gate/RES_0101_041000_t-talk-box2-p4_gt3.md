# Result 0101_041000_t-talk-box2-p4_gt3 (part, 1 to come, 04:23 UTC, by GT3)
- branch: claude/cloud-t-talk-box-p4 @ 227f754bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_pages_after_load.again.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_pages_after_load is GT3's, on 227f754bfa: red in one row of six, PG2.** The character page read "Health: 100 of 100" on its first opening and "You are soaked." when bound anew, so he got wet between the two readings; of the ten pages only that line differs. That looks like the weather of this run and not like the cards, which is a reading and not shown. Once more follows.

**test_pages_after_load: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
```

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_pages_after_load

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_pages_after_load | **red** | 220 | 5.5 | 1 |

test_pages_after_load:
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
```
