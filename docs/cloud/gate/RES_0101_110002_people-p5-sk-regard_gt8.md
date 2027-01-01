# Result 0101_110002_people-p5-sk-regard_gt8 (FINAL, 11:34 UTC, by GT8)
- branch: claude/prod-people-p5-sk@c52c96c1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_life_regard | PASS | 0 | 871 | 0 | 1 |

**test_life_regard** (rc=0, 871 s)
```
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
```

**Taken by GT8, 11:01 UTC: test_life_regard.** What is not named here is free.

**test_life_regard on c52c96c1: all green (871 s), RG10 too.** That row was red on f03ba09a and 51622487 because the notice of the way back still stood in the queue of the toasts when the test read the journal (measured: RES_0101_103911_people-p5-g_gt8). Here it came in time. It can go red again on any sha until the row waits for the notice.

