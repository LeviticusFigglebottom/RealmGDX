# Result 0101_012023_slopes-rim24-p4_gt8 (FINAL, 01:34 UTC, by GT8)
- branch: claude/prod-slopes-falls@b4aa535c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_falls_rim | **FAIL** | 1 | 191 | 0 | 0 |

**test_falls_rim** (rc=1, 191 s)
```
FAIL FR9 turf on 3205 of the 5148 cells of the shelf before the pool; planted, as it was: 3133
(tail)
ok   FR4 the still water ends in the air at 0 places []
ok   FR4 planted, the water by the steps of the ground, as it was: 15 places
ok   FR6 at 0 places the world tells another water than is drawn []
ok   FR6 planted, told only so far as the river's line: 6 places; as a metre within it: 359
ok   FR6 planted, told 0.2 m too high: 6062 places
ok   FR5 348 stones: 0.75 of the 5359 cells of the seam have one near, 0 off the ground, 0 under the sheet
ok   FR5 planted: every eighth stone (0.20 of the seam), and all a metre up (348 of 348 off the ground): each is told; as laid 0.75
test_falls_rim: 1 FAILED
```

**Taken by GT8, 01:23 UTC: test_falls_rim.** What is not named here is free.

**test_falls_rim: FR9 alone is red, and by its plant:** turf on 3205 of 5148 cells of the shelf (the game's side is in its bounds, a quarter to nine tenths), but "as it was" gives 3133, and the row wants less than half of 3205. So either the planted old state does not take the new turf away, or it was turf before this commit as well. FR1 to FR8 are green.

