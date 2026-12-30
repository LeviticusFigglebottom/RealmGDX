# Result 1230_130329_dungeons_gt11b (whole, 13:21 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ 7cbf20d4de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:07 UTC: the barrow road, seeds 13 and 14, and both preset_check runs. Seeds 11 and 12 are free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| preset_check~all | 7cbf20d4de | pass | 234 | 4.0 | 0 | 0 | 2 |
| preset_check~bearers | 7cbf20d4de | RED | 83 | 3.7 | 0 | 0 | 2 |
| test_barrow_road~seed13 | 7cbf20d4de | RED | 536 | 4.3 | 0 | 0 | 2 |
| test_barrow_road~seed14 | 7cbf20d4de | RED | 510 | 4.4 | 0 | 0 | 2 |

### preset_check~bearers, run 1: RED (exit 1)
```
(no FAIL line)
--- last lines
  space: ok
  view: ok
  play: ok
PRESET CHECK faults=1
```

### test_barrow_road~seed13, run 1: RED (exit 1)
```
[FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R02", "L1R04", "L1R08", "L1R08", "L1R08"]
[FAIL] BR4 novice, seed 13: seconds back to where he fell [93, 35, 58, 58, -1]
[FAIL] BR2 careful: 5 falls in 1 journeys
[FAIL] BR2 steady: 4 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
--- last lines
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 4 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

### test_barrow_road~seed14, run 1: RED (exit 1)
```
[FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
[FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
[FAIL] BR2 careful: 4 falls in 1 journeys
[FAIL] BR2 steady: 4 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
--- last lines
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 4 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

### preset_check~all, run 1: the lines asked for (7)
```
== borrowed_supper (seed 4242, mixed_forest): The Borrowed Supper, 7 rooms, 1 levels, digest acd6125bc320
== widows_light (seed 4242, mixed_forest): The Widow's Light, 14 rooms, 2 levels, digest 95a4fdcd2c17
== house_that_counts (seed 4242, mixed_forest): The House That Counts Its Dead, 14 rooms, 2 levels, digest 454273854d13
== last_shift (seed 4242, mixed_forest): Last Shift at Karrow Deep, 22 rooms, 3 levels, digest 2f228c7d629b
== tower_downward (seed 4242, mixed_forest): The Tower Built Downward, 29 rooms, 4 levels, digest 88b5850b5331
== drowned_choir (seed 4242, mixed_forest): The Drowned Choir, 37 rooms, 5 levels, digest 220dee045531
PRESET CHECK faults=0
```

### preset_check~bearers, run 1: the lines asked for (18)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest ed51b1130e9d
  plan: ok
  built in 6634 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest acf62d28f4a7
  plan: ok
  built in 8281 ms, the end seen from 0 places in the first room
  walk: ["L0 UNREACHABLE_LINK:W00@(145, 104, 644)"]
  shortcut: ok
  space: ok
  view: ok
  play: ok
PRESET CHECK faults=1
```

### test_barrow_road~seed13, run 1: the lines asked for (10)
```
  [FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R02", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [93, 35, 58, 58, -1]
  [PASS] BR4 novice, seed 13: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 4 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```

### test_barrow_road~seed14, run 1: the lines asked for (10)
```
  [FAIL] BR4 novice, seed 14: comes before the lord (gave_up), falls ["L1R07", "L1R08", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 14: seconds back to where he fell [50, 58, 58, 58, -1]
  [PASS] BR4 novice, seed 14: health when he goes in again [0.85, 0.85, 0.85, 0.85, 0.85]
  [PASS] BR1 careful: 1 of 1 came before the lord (["cleared"])
  [FAIL] BR2 careful: 4 falls in 1 journeys
  [PASS] BR3 careful: 0 falls to a blow nobody told of
  [PASS] BR1 steady: 1 of 1 came before the lord (["gave_up"])
  [FAIL] BR2 steady: 4 falls in 1 journeys
  [PASS] BR3 steady: 0 falls to a blow nobody told of
SUMMARY: 5/9 PASS, 4 FAIL
```
