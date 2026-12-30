# Result 1230_133024_dungeons_gt11b (whole, 13:55 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 9f2ddb4d19; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:33 UTC: the barrow road, seeds 11 12.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_barrow_road~seed11 | 9f2ddb4d19 | RED | 474 | 4.3 | 0 | 0 | 2 |
| test_barrow_road~seed12 | 9f2ddb4d19 | RED | 570 | 4.4 | 0 | 0 | 2 |

### test_barrow_road~seed11, run 1: RED (exit 1)
```
[FAIL] BR4 novice, seed 11: seconds back to where he fell [36, 50, 58, 10, -1]
[FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 7/9 PASS, 2 FAIL
--- last lines
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 7/9 PASS, 2 FAIL
```

### test_barrow_road~seed12, run 1: RED (exit 1)
```
[FAIL] BR4 novice, seed 12: comes before the lord (gave_up), falls ["L1R03", "L1R04", "L1R04", "L1R07", "L1R08"]
[FAIL] BR4 novice, seed 12: seconds back to where he fell [-1, 37, 35, 50, -1]
[FAIL] BR2 careful: 5 falls in 1 journeys
[FAIL] BR2 steady: 5 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
--- last lines
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 5 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

### test_barrow_road~seed11, run 1: the lines asked for (10)
```
  [PASS] BR4 novice, seed 11: comes before the lord (gave_up), falls ["L1R04", "L1R07", "L1R08", "L0R06", "L0R06"]
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [36, 50, 58, 10, -1]
  [PASS] BR4 novice, seed 11: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["cleared"])
  [PASS] BR2 steady: 0 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 7/9 PASS, 2 FAIL
```

### test_barrow_road~seed12, run 1: the lines asked for (10)
```
  [FAIL] BR4 novice, seed 12: comes before the lord (gave_up), falls ["L1R03", "L1R04", "L1R04", "L1R07", "L1R08"]
  [FAIL] BR4 novice, seed 12: seconds back to where he fell [-1, 37, 35, 50, -1]
  [PASS] BR4 novice, seed 12: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 5 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```
