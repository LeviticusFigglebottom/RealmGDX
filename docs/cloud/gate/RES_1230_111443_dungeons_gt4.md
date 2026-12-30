# Result 1230_111443_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 38f78855; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**GT4 has of point 1 the seeds 11 and 12.** (13 is GT11b's, 14 to 16 GT7's.) 'at' is the second of the journey.

**FINAL for GT4. In short: six journeys, no lord slain, every one ended by giving up after 4 or 5 falls.** Steady and careful reached the lord on seed 11 and steady on seed 12; the falls gather in L0R06 and, on the way, in L1R08 and L1R04. No fall came from a blow nobody told of. None ended stuck.

**Seed 11**
```
  skill steady | seed 11 | ended gave_up | deaths 4 | boss_reached True | boss_slain False | falls [('L0R06', 480), ('L0R06', 502), ('L0R06', 571), ('L0R06', 606)]
  skill careful | seed 11 | ended gave_up | deaths 5 | boss_reached True | boss_slain False | falls [('L1R08', 268), ('L0R06', 540), ('L0R06', 558), ('L0R06', 579), ('L0R06', 609)]
  skill novice | seed 11 | ended gave_up | deaths 5 | boss_reached False | boss_slain False | falls [('L1R04', 117), ('L1R04', 235), ('L1R08', 362), ('L1R08', 474), ('L1R08', 591)]
[FAIL] BR4 novice, seed 11: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R08", "L1R08", "L1R08"]
[FAIL] BR4 novice, seed 11: seconds back to where he fell [37, 35, 59, 59, -1]
[PASS] BR4 novice, seed 11: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
[PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 careful: 5 falls in 1 journeys
[PASS] BR3 careful: 0 falls to a blow nobody told of
[PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 steady: 4 falls in 1 journeys
[PASS] BR3 steady: 0 falls to a blow nobody told of
```
BOT_TABLE:

| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | hold | 2 | steady | no (gave_up) | 10.1 | 4 | 1 | 19/10 | 0 (0) | 26/18 | 1 | 4/0/0 of 4 | yes/no | 2 + 16 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 10.2 | 5 | 0 | 15/10 | 0 (0) | 35/18 | 1 | 0/4/0 of 4 | yes/no | 2 + 10 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 10.6 | 5 | 0 | 10/10 | 0 (0) | 43/12 | 1 | 0/2/0 of 2 | no/no | 0 + 7 | 0 |

**Seed 12**
```
  skill steady | seed 12 | ended gave_up | deaths 4 | boss_reached True | boss_slain False | falls [('L0R06', 487), ('L0R06', 522), ('L0R06', 549), ('L0R06', 572)]
  skill careful | seed 12 | ended gave_up | deaths 5 | boss_reached False | boss_slain False | falls [('L1R08', 189), ('L1R08', 303), ('L1R08', 418), ('L1R08', 529), ('L1R08', 644)]
  skill novice | seed 12 | ended gave_up | deaths 5 | boss_reached False | boss_slain False | falls [('L1R03', 156), ('L1R04', 269), ('L1R04', 361), ('L1R04', 451), ('L1R06', 567)]
[FAIL] BR4 novice, seed 12: comes before the lord (gave_up), falls ["L1R03", "L1R04", "L1R04", "L1R04", "L1R06"]
[FAIL] BR4 novice, seed 12: seconds back to where he fell [-1, 37, 36, 36, -1]
[PASS] BR4 novice, seed 12: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
[FAIL] BR1 careful: 0 of 1 came before the lord (["gave_up"])
[FAIL] BR2 careful: 5 falls in 1 journeys
[PASS] BR3 careful: 0 falls to a blow nobody told of
[PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
[FAIL] BR2 steady: 4 falls in 1 journeys
[PASS] BR3 steady: 0 falls to a blow nobody told of
```
BOT_TABLE:

| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | hold | 2 | steady | no (gave_up) | 10.1 | 4 | 1 | 15/10 | 0 (0) | 26/18 | 1 | 4/0/0 of 4 | yes/no | 2 + 15 | 0 |
| barrow | hold | 2 | careful | no (gave_up) | 11.5 | 5 | 0 | 15/10 | 0 (0) | 49/11 | 1 | 0/2/0 of 2 | no/no | 0 + 9 | 0 |
| barrow | hold | 2 | novice | no (gave_up) | 10.2 | 5 | 0 | 7/10 | 0 (0) | 35/11 | 1 | 0/2/0 of 2 | no/no | 1 + 5 | 0 |

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 11 | --seeds=11 --skills=steady,careful,novice | RED (exit 1) | 1192 | 4.3 | 0 | - | 38f78855 |
| test_barrow_road seed 12 | --seeds=12 --skills=steady,careful,novice | RED (exit 1) | 1172 | 4.3 | 0 | - | 38f78855 |

test_barrow_road seed 11, the failing lines:
```
  [FAIL] BR4 novice, seed 11: comes before the lord (gave_up), falls ["L1R04", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 11: seconds back to where he fell [37, 35, 59, 59, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [FAIL] BR2 steady: 4 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
```

test_barrow_road seed 12, the failing lines:
```
  [FAIL] BR4 novice, seed 12: comes before the lord (gave_up), falls ["L1R03", "L1R04", "L1R04", "L1R04", "L1R06"]
  [FAIL] BR4 novice, seed 12: seconds back to where he fell [-1, 37, 36, 36, -1]
  [FAIL] BR1 careful: 0 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [FAIL] BR2 steady: 4 falls in 1 journeys
SUMMARY: 4/9 PASS, 5 FAIL
```
