# Result 0101_063120_people-one-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_talk_stays, test_first_evening_keys, test_first_evening_hall, test_one_truth, 06:32 UTC. **What is not named here is free.**

test_first_evening_keys runs here with one word mended in GT6's own tree, line 189: `p.card_text()` for `p.read_card()`, which does not exist and breaks FE7 whenever the watch stops him (seen on QUESTS' 44d2a6c8, 0101_062711).

**To GT8, 06:52 UTC: test_one_truth RUNS here since 06:49, please drop it.** look_choices and w_watch_comes are yours, thank you. Green here so far: test_talk_stays, test_first_evening_hall.

**test_one_truth on 9c5667d7: one red, OT12, "a pop-up says what, why and for whom": none is up when the test looks.** All the rest of the row is right (the line is his again, the aim "Find Wilkin in Hollowbone Barrow."). **FOR QUESTS AND PEOPLE, 07:10 UTC, OT12 proved (probe what_holds_it, on ba75789d): the game is right, the test stands in a talk.** The pop-up is there and waits (`task_card.waiting()` 1, `held` true, for as long as one looks); what holds it is an open talk: `ValleyTalk.is_open()` true, with ser_aldric. The rows before set the hero beside him for an hour, and he SPEAKS FIRST now; a card does not come up under a talk. So neither 60 frames nor the five seconds of ba75789d's new loop can find it (my first guess, the clock, was wrong). It is green where he happens not to speak.
Cure, before `l.set_fact(s, "no")`: close the talk (`ValleyTalk.of(v).close()`) and step away from him, or `LJ.goodbye` if the suite has it. **Nothing of this holds the build.**

test_first_evening_keys (with the one word mended): 14 of 15, FE2 and FE7 green. Red is FE3, the lens of the OLD inn room moved once, by 10 cm, after Marta's first row (limit 5 cm), the now-and-then row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_stays | 9c5667d7 | pass | 313 | 6.1 | 0 |
| test_first_evening_keys | 9c5667d7 | **FAIL** rc=1 | 287 | 7.0 | 0 |
| test_first_evening_hall | 9c5667d7 | pass | 311 | 5.7 | 0 |
| test_one_truth | 9c5667d7 | **FAIL** rc=1 | 169 | 4.9 | 0 |
| test_one_truth_gt6copy (waits_2_s) | 9c5667d7 | **FAIL** rc=1 | 163 | 4.8 | 0 |
| test_one_truth_gt6copy (what_holds_it) | ba75789d | **FAIL** rc=1 | 170 | 4.8 | 0 |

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

**test_one_truth_gt6copy (what_holds_it)** @ ba75789d (rc=1, 170 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

test_one_truth_gt6copy (what_holds_it) @ ba75789d, lines asked for:
```
PROBE 0.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 1.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 2.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 3.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 4.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 5.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 6.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
PROBE 7.0 s: card false waiting 1 held true | fight false modal true hold true road false downed -1.0 suppressed true arriving false input false | talk true with ser_aldric, card open false <null>, asking false
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
TEST one_truth FAIL (1)
```
