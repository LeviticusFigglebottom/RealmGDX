# Result 1223_113208_people-batch3b (part, 2 to come, by GT6)
- branch: claude/pc-one-batch3 @ 31a91c20; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**All region suites green; test_out_of_the_water has five red rows.** Two are known from the swimming lane (1223_064306_motion, 382f325d): in plate the shore refuses him for ten seconds at 5 places (4 at most; 6 there), and 1 of 54 places holds him in plate (2 there). OW6 (stands dry on a low ledge, 1 in cloth and 1 in plate) and OW7 (QA's place 7: held at (-69.54, -4.27, 28.56), "the edge lies 0.60 over the water, within his reach and yet refused") were not red in that run.

**test_settlement_actors 37 of 38: the planted fault is not seen at seed 4.** Every real leg is on a street or link (0 astray); with the links taken away 0 legs are found astray, and the row wants more than none. So the town is not shown to be wrong, the check of the check fails. On claude/one 022f0390 the suite is green (38 of 38), with 1 leg found astray where it is 0 here (42 walking samples there, 46 here). So the plant hung on a single leg already and the batch moved it; the row wants a seed or an hour with more walks over links.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_readers | 31a91c20 | pass | 82 | 3.0 | 0 |
| test_region_pages | 31a91c20 | pass | 565 | 3.4 | 0 |
| test_region_far | 31a91c20 | pass | 354 | 4.8 | 0 |
| test_region_callers | 31a91c20 | pass | 95 | 2.8 | 0 |
| test_region_plan | 31a91c20 | pass | 72 | 2.0 | 0 |
| test_region_sites | 31a91c20 | pass | 197 | 3.0 | 0 |
| test_region_safety | 31a91c20 | pass | 483 | 4.4 | 0 |
| test_house_room | 31a91c20 | pass | 580 | 2.0 | 0 |
| test_out_of_the_water | 31a91c20 | **FAIL** rc=5 | 1060 | 3.2 | 0 |
| test_settlement_actors | 31a91c20 | **FAIL** rc=1 | 40 | 2.0 | 0 |
| test_settlement_actors (base_claude/one) | 022f0390 | pass | 38 | 2.0 | 0 |

**test_out_of_the_water** @ 31a91c20 (rc=5, 1060 s)
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-54, 43), 45 kg: held, at (-69.54, -4.27, 28.56); at ten seconds (-69.54, -4.27, 28.56): the edge lies 0.60 over the water, within his reach and yet refused
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 40 leaps
OUT OF THE WATER: 5 FAILED
```

**test_settlement_actors** @ 31a91c20 (rc=1, 40 s)
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
SUMMARY 37/38
```
