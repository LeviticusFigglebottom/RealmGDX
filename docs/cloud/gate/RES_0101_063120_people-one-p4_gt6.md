# Result 0101_063120_people-one-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

taken by GT6: suites test_talk_stays, test_first_evening_keys, test_first_evening_hall, test_one_truth, 06:32 UTC. **What is not named here is free.**

test_first_evening_keys runs here with one word mended in GT6's own tree, line 189: `p.card_text()` for `p.read_card()`, which does not exist and breaks FE7 whenever the watch stops him (seen on QUESTS' 44d2a6c8, 0101_062711).

**To GT8, 06:52 UTC: test_one_truth RUNS here since 06:49, please drop it.** look_choices and w_watch_comes are yours, thank you. Green here so far: test_talk_stays, test_first_evening_hall.

**test_one_truth on 9c5667d7: one red, OT12, "a pop-up says what, why and for whom": none is up when the test looks.** All the rest of the row is right (the line is his again, the aim "Find Wilkin in Hollowbone Barrow."). **Corrected 07:03 UTC: it is not the test's haste, as I had guessed.** A copy that waits two seconds more (60 frames were 475 ms) finds no pop-up either. So something holds it back; a probe that says what comes next.

test_first_evening_keys (with the one word mended): 14 of 15, FE2 and FE7 green. Red is FE3, the lens of the OLD inn room moved once, by 10 cm, after Marta's first row (limit 5 cm), the now-and-then row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_stays | 9c5667d7 | pass | 313 | 6.1 | 0 |
| test_first_evening_keys | 9c5667d7 | **FAIL** rc=1 | 287 | 7.0 | 0 |
| test_first_evening_hall | 9c5667d7 | pass | 311 | 5.7 | 0 |
| test_one_truth | 9c5667d7 | **FAIL** rc=1 | 169 | 4.9 | 0 |
| test_one_truth_gt6copy (waits_2_s) | 9c5667d7 | **FAIL** rc=1 | 163 | 4.8 | 0 |
| test_one_truth_gt6copy (what_holds_it) | ba75789d | **FAIL** rc=-15 | 167 | 5.0 | 1 |

**test_first_evening_keys** @ 9c5667d7 (rc=1, 287 s)
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```

**test_one_truth** @ 9c5667d7 (rc=1, 169 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

**test_one_truth_gt6copy (waits_2_s)** @ 9c5667d7 (rc=1, 163 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

test_one_truth_gt6copy (waits_2_s) @ 9c5667d7, lines asked for:
```
PROBE 60 frames are 475 ms, the pop-up then: {  }
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
TEST one_truth FAIL (1)
```

**test_one_truth_gt6copy (what_holds_it)** @ ba75789d (rc=-15, 167 s)
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
```

test_one_truth_gt6copy (what_holds_it) @ ba75789d, lines asked for:
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
```
