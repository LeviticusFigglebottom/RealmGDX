# Result 1230_141757_dungeons_gt4 (part, 15:01 UTC, 1 to come)
- branch: claude/prod-dungeons-r29; run on b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 14:20 UTC: the barrow road, seeds 11 and 12, BOT_ROW lines whole.** Free: seeds 13, 14, 15, the three suites, preset_check on both commits.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 11 | --seeds=11 --skills=steady,careful,novice | RED (exit 1) | 1055 | 4.3 | 0 | - | b7c48b20 |

test_barrow_road seed 11, the failing lines:
```
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [36, 50, 58, 10, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 7/9 PASS, 2 FAIL
```

To come: test_barrow_road seed 12
