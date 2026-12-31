# Result 1231_184401_slopes-foot15-p4_gt8 (part, 4 to come, 19:05 UTC, by GT8)
- branch: claude/prod-slopes-falls@749c6436; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_falls_rim | **FAIL** | 1 | 133 | 0 | 0 |

**test_falls_rim** (rc=1, 133 s)
```
FAIL FR6 planted, told only so far as the river's line: 6 places (half a metre on: 1)
(tail)
ok   FR4 the still water ends in the air at 0 places []
ok   FR4 planted, the water by the steps of the ground, as it was: 15 places
ok   FR6 at 0 places the world tells another water than is drawn []
FAIL FR6 planted, told only so far as the river's line: 6 places (half a metre on: 1)
ok   FR6 planted, told 0.2 m too high: 6062 places
ok   FR5 349 stones: 0.75 of the 5360 cells of the seam have one near, 0 off the ground, 0 under the sheet
ok   FR5 planted: every eighth stone (0.20 of the seam), and all a metre up (349 of 349 off the ground): each is told; as laid 0.75
test_falls_rim: 1 FAILED
```

**Taken by GT8, 18:57 UTC: test_falls_footing, test_falls_rim, test_work_free_notch, test_step_slopes, test_work_free.** What is not named here is free.

