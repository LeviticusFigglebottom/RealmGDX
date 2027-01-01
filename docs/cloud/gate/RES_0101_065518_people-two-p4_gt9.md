# Result 0101_065518_people-two-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-join @ ba75789d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 06:56 UTC: test_sk_house_burns, test_talk_stays, test_one_truth.** What is not named here is free.
test_sk_teachers_live is GT4's (named in the same minute).

**test_one_truth OT12 is a wish that has never been green, not something this join broke.** The row came with QUESTS' 44d2a6c8 and is red on every sha that has it (44d2a6c8 twice, b89db85b, 9c5667d7, 16c88905, here). In play: whoever said no to Marta and then reads the tally all the same has the task again, with the right aim in the journal and on the compass; only the pop-up that should tell him so does not come. A probe here prints what holds the card back. GT6 is on the same.

**07:12 UTC, the cause of OT12, printed: a talk still stands open when the test looks, and the card waits behind it, as it should.** The card is there, whole and right, as the one thing waiting: "Wilkin's Wagon / Wilkin is not here. They sent him down Hollowbone Barrow on a rope ... / Find Wilkin in Hollowbone Barrow." What holds it: `_task_card_waits` is true because the HUD is suppressed by [&"dialogue"], a page is open (modal true, card_hold true) and the hero's input is off; `ValleyTalk.talking` is still somebody (72057594037927946). Not a fight, not the road, no gap. The pop-up queue of ValleyOrientation itself is empty, so the card was handed on.
**So nothing of the game is missing for the build. The test's own cure: say goodbye before the row, then wait for the card.**

**07:19 UTC, proved: with the talk closed first test_one_truth is green, whole, on this very sha** (the row "talk closed first"). It is Ser Aldric's own talk ("Marta sent you? Good. I'd begun to think nobody would ask.") that has opened by itself while the test walks beside him on the green. Two lines before `var was := ...`, for QUESTS to take over:
```
	ValleyTalk.of(v).close()
	await _frames(30)
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_house_burns | ba75789d | pass | 233 | 5.4 | 0 |
| test_talk_stays | ba75789d | pass | 331 | 6.0 | 0 |
| test_one_truth | ba75789d | **FAIL** rc=1 | 171 | 4.8 | 0 |
| test_one_truth_gt9 (what_holds_the_card) | ba75789d | **FAIL** rc=1 | 169 | 4.8 | 0 |
| test_one_truth_gt9b (talk_closed_first) | ba75789d | pass | 152 | 4.8 | 0 |

**test_one_truth** @ ba75789d (rc=1, 171 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

**test_one_truth_gt9 (what_holds_the_card)** @ ba75789d (rc=1, 169 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

test_one_truth_gt9 (what_holds_the_card) @ ba75789d, lines asked for:
```
PROBE held valid true says true; obj LivingValley:<Node3D#1289698149937> method _task_card_waits; gap 0.0 now {  } waiting [{ "title": "Wilkin\'s Wagon", "paragraph": "Wilkin is not here. They sent him down Hollowbone Barrow on a rope, two nights ago. I told Marta that it is not my business, but nobody else knows where he is.", "aim": "Find Wilkin in Hollowbone Barrow.", "kind": &"moved" }] visible false in tree false processing true can_process true paused false
PROBE host: modal true arriving false asking false pops [] pop_s 4.98530001587304 choice <null> talk 72057594037927946
PROBE one by one: in_fight false modal true card_hold true on_the_road false downed -1.0 suppressed true [&"dialogue"] arriving false input_enabled false
PROBE told signal: 2 ; orientation processing false can true
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
```

test_one_truth_gt9b (talk_closed_first) @ ba75789d, lines asked for:
```
PROBE before the row: modal true, talking 72057594037927946, speaker ser_aldric, page { "npc": 72057594037927946, "player": 72057594037927959, "speaker": "Ser Aldric of Belorgard", "lines": [{ "who": 72057594037927946, "text": "Marta sent you? Good. I\'d begun to think nobody would ask.", "kind": "scene" }, { "who": 72057594037927946, "text": "
PROBE closed: modal false, talking 0
  [PASS] OT12 the line is his again, and a pop-up says what, why and for whom
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
```
