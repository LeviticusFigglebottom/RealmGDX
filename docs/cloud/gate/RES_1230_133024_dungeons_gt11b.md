# Result 1230_133024_dungeons_gt11b (whole, 14:05 UTC, by GT11's second session)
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

## The road, as asked

**seed 11, steady: cleared, falls 0, before the lord True, lord slain True**
- posts: ["rest", "rest"]
- notes: ["brought flanged_mace for the dwellers' weakness"]

**seed 11, careful: gave_up, falls 5, before the lord True, lord slain False**
- at_s 626, room L0R06, by ['Skeleton:40%'], lord True, up_hp 0.85, back_s 28
- at_s 671, room L0R06, by ['Hrodgar the Ring-Giver:53%'], lord True, up_hp 0.85, back_s 28
- at_s 718, room L0R06, by ['Hrodgar the Ring-Giver:59%'], lord True, up_hp 0.85, back_s 28
- at_s 758, room L0R06, by ['Hrodgar the Ring-Giver:53%', 'Skeleton:100%'], lord True, up_hp 0.85, back_s 28
- at_s 800, room L0R06, by ['Hrodgar the Ring-Giver:53%'], lord True, up_hp 0.85, back_s None
- posts: ["rest", "rest", "rest", "rest", "rest", "rest", "rest", "rest"]
- notes: []

**seed 11, novice: gave_up, falls 5, before the lord True, lord slain False**
- at_s 123, room L1R04, by ['Skeleton:8%'], lord False, up_hp 0.85, back_s 36
- at_s 263, room L1R07, by ['Skeleton:87%'], lord False, up_hp 0.85, back_s 50
- at_s 398, room L1R08, by ['Skeleton:50%', 'Skeleton:67%'], lord False, up_hp 0.85, back_s 58
- at_s 761, room L0R06, by ['Hrodgar the Ring-Giver:44%', 'Skeleton:100%'], lord True, up_hp 0.85, back_s 10
- at_s 787, room L0R06, by ['Hrodgar the Ring-Giver:51%'], lord True, up_hp 0.85, back_s None
- posts: ["rest"]
- notes: ["refused: L0 key:lock1 (the_mechanism_holds_it) from L0R05"]

**seed 12, steady: gave_up, falls 5, before the lord True, lord slain False**
- at_s 473, room L0R06, by ['Wigmund the Oath-Keeper:29%', 'Skeleton:100%', 'Skeleton:100%'], lord True, up_hp 0.85, back_s 28
- at_s 536, room L0R06, by ['Wigmund the Oath-Keeper:16%'], lord True, up_hp 0.85, back_s 28
- at_s 592, room L0R06, by ['Wigmund the Oath-Keeper:17%'], lord True, up_hp 0.85, back_s 28
- at_s 662, room L0R06, by ['Wigmund the Oath-Keeper:4%'], lord True, up_hp 0.85, back_s 28
- at_s 725, room L0R06, by ['Wigmund the Oath-Keeper:16%'], lord True, up_hp 0.85, back_s None
- posts: ["rest", "rest", "rest", "rest", "rest", "rest"]
- notes: ["brought flanged_mace for the dwellers' weakness", "refused: L0 key:lock0 (the_mechanism_holds_it) from L0R02"]

**seed 12, careful: gave_up, falls 5, before the lord True, lord slain False**
- at_s 189, room L1R08, by ['Mummy:65%'], lord False, up_hp 0.85, back_s 58
- at_s 301, room L1R08, by ['Skeleton:87%'], lord False, up_hp 0.85, back_s 58
- at_s 892, room L0R06, by ['Skeleton:74%'], lord True, up_hp 0.85, back_s 28
- at_s 942, room L0R06, by ['Wigmund the Oath-Keeper:45%'], lord True, up_hp 0.85, back_s 28
- at_s 997, room L0R06, by ['Wigmund the Oath-Keeper:22%', 'Skeleton:67%'], lord True, up_hp 0.85, back_s None
- posts: ["rest", "rest", "rest", "rest", "rest"]
- notes: ["refused: L0 key:lock0 (the_mechanism_holds_it) from L0R02"]

**seed 12, novice: gave_up, falls 5, before the lord False, lord slain False**
- at_s 156, room L1R03, by ['Skeleton:80%'], lord False, up_hp 0.85, back_s None
- at_s 269, room L1R04, by ['Skeleton:8%'], lord False, up_hp 0.85, back_s 37
- at_s 361, room L1R04, by ['Skeleton:40%'], lord False, up_hp 0.85, back_s 35
- at_s 479, room L1R07, by ['Skeleton:67%'], lord False, up_hp 0.85, back_s 50
- at_s 600, room L1R08, by ['Skeleton:100%'], lord False, up_hp 0.85, back_s None
- posts: []
- notes: ["refused: L0 key:lock0 (the_mechanism_holds_it) from L0R02"]

