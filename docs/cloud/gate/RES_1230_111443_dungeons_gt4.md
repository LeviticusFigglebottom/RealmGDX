# Result 1230_111443_dungeons_gt4 (part, 11:50 UTC, 1 to come)
- branch: claude/prod-dungeons-r29; run on 38f78855; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 11:16 UTC, of point 1: seeds 11 and 12.** Seeds 13 to 16, point 2 and point 3 are free.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 11 | --seeds=11 --skills=steady,careful,novice | RED (exit 1) | 1192 | 4.3 | 0 | - | 38f78855 |

test_barrow_road seed 11, the failing lines:
```
  [FAIL] BR4 novice, seed 11: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [37, 35, 59, 59, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [FAIL] BR2 steady: 4 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
```

To come: test_barrow_road seed 12
