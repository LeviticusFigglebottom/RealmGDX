# Result 1230_165409_dungeons_gt4 (part, 17:32 UTC, 2 to come)
- branch: claude/prod-dungeons-r29; run on 696a8a6a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 16:57 UTC: test_barrow_road seeds 11, 12 and 13.** What is not named here is not mine.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 12 | --seeds=12 --skills=steady,careful,novice | RED (exit 1) | 771 | 4.3 | 0 | - | 696a8a6a |

test_barrow_road seed 12, the failing lines:
```
  [FAIL] BR4 novice, seed 12: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R07", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 12: seconds back to where he fell [36, 36, 46, 55, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 6/9 PASS, 3 FAIL
```

To come: test_barrow_road seed 11, test_barrow_road seed 13
