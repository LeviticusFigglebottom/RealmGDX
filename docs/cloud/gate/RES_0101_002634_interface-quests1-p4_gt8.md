# Result 0101_002634_interface-quests1-p4_gt8 (FINAL, 01:38 UTC, by GT8)
- branch: claude/prod-interface-p4@3e4cec4d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_hurt_and_fight | **FAIL** | 2 | 122 | 0 | 0 |
| test_killing_in_the_hall | **FAIL** | 1 | 1014 | 0 | 0 |
| test_killing_in_the_hall_again | **FAIL** | 1 | 944 | 0 | 1 |
| test_one_event_one_notice | PASS | 0 | 148 | 0 | 0 |
| test_quest_pages | PASS | 0 | 56 | 0 | 0 |
| test_riddle_memory | PASS | 0 | 205 | 0 | 0 |
| test_room_words | **FAIL** | 1 | 45 | 0 | 0 |
| test_task_card_live | PASS | 0 | 145 | 0 | 0 |
| test_toast_whole | PASS | 0 | 51 | 0 | 0 |

**test_hurt_and_fight** (rc=2, 122 s)
```
  FAIL: HF2 after it: 
  FAIL: HF2 the journey keeps it
HURT_SUMMARY: passed=12 failed=2 cut=0
```

**test_killing_in_the_hall** (rc=1, 1014 s)
```
FAIL KH6 PLANTED: with who is back at his day forgotten, nobody kneels  [tobble]
FAIL KH11 what somebody cries while they live is heard, at once  [[[], []]]
FAIL KH9 who is dead calls nobody: orin_forge  [[true, false, [], [], false, []]]
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [], [], false, []]]
FAIL KH3 she is at her habit when the blow falls  [{  }]
FAIL KH3 PLANTED: held by her habit she hears no alarm, and nobody sends her to her bar  [[{ "town_fight": true }, 0.0]]
```

**test_killing_in_the_hall_again** (rc=1, 944 s)
```
FAIL KH11 what somebody cries while they live is heard, at once  [[[], []]]
FAIL KH9 who is dead calls nobody: orin_forge  [[true, false, [], [], false, []]]
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [], [], false, []]]
```

**test_one_event_one_notice** (rc=0, 148 s)
```
ONE_EVENT_SUMMARY: passed=12 failed=0 cut=0
```

**test_quest_pages** (rc=0, 56 s)
```
SUMMARY quest_pages: 17/17 PASS, 0 FAIL
```

**test_riddle_memory** (rc=0, 205 s)
```
SUMMARY: 11/11 PASS, 0 FAIL
```

**test_room_words** (rc=1, 45 s)
```
  [FAIL] RW5 in a fight the name alone, the rest after it -- [], then The House That Counts Its Dead: the chapel A crypt and mausoleum, a hold. Built by the old empire 310 years ago for a great house's own dead, kept together under one roof generation after generation, the founder last and greatest. It belongs to the house's own dead now. The bells are rung for each of the dead, and they still count.
SUMMARY: 8/9 PASS, 1 FAIL
(tail)
  [PASS] RW2 every word of it, in order -- The House That Counts Its Dead: the chapel A crypt and mausoleum, a hold. Built by the old empire 310 years ago for a great house's own dead, kept together under one roof generation after generation, the founder last and greatest. It belongs to the house's 
  [PASS] RW3 what happens goes first, alone -- Taken: a silver ring.
  [PASS] RW3 and nothing of the place is lost -- Taken: a silver ring. The House That Counts Its Dead: the chapel A crypt and mausoleum, a hold. Built by the old empire 310 years ago for a great house's own dead, kept together under one roof generation after generation, the founder last and greatest
  [PASS] RW4 the room he is in, not the one before -- The bone cellar
  [PASS] RW4 the story goes on, the old name does not -- The bone cellar A crypt and mausoleum, a hold. Built by the old empire 310 years ago for a great house's own dead, kept together under one roof generation after generation, the founder last and greatest. It belongs to the house's own dead now.
  [FAIL] RW5 in a fight the name alone, the rest after it -- [], then The House That Counts Its Dead: the chapel A crypt and mausoleum, a hold. Built by the old empire 310 years ago for a great house's own dead, kept together under one roof generation after generation, the founder last and greatest.
  [PASS] RW6 planted: all at once is a stack -- 5 rows
SUMMARY: 8/9 PASS, 1 FAIL
```

**test_task_card_live** (rc=0, 145 s)
```
TASK_CARD_SUMMARY: passed=32 failed=0 cut=0
```

**test_toast_whole** (rc=0, 51 s)
```
SUMMARY: 35/35 PASS, 0 FAIL
```

**Taken by GT8, 00:27 UTC: test_toast_whole, test_room_words, test_riddle_memory, test_killing_in_the_hall, test_one_event_one_notice, test_hurt_and_fight, test_quest_pages, test_task_card_live.** What is not named here is free.

**test_hurt_and_fight: 12 of 14; HF2 "after it" and "the journey keeps it" are one fault, the hint is not said after the fight.** `_hurt_hint` came back before `note_hinted`, so nothing was shown and nothing could be kept (the rows of 45951284 about keeping are not judged by this). By reading, not probed: the test ends the fight with `set_blade(false, 60.0)`, but `set_blade` (valley_hud.gd:1403) fills `_aside_s` again while `_vitals_in_combat` is true; the test has just set the hero's hp to a fifth, and if that flag is up, `in_the_thick()` stays true. In play the same would hold the hint back until that flag falls.

**test_room_words: 8 of 9, RW5 "in a fight the name alone, the rest after it".** In the fight nothing at all was shown ([]), after it the words came whole. That is what this commit says it wants ("a blade is drawn: the notice that stands there goes at once and comes whole after the fight", TW27); RW5 still asks for the older rule, the name alone. One of the two must give way: the lane's to say which.

**test_killing_in_the_hall: 6 rows red, two causes.**
- KH11, KH9 and KH9's plant: the test listens where nothing is said any more, the same three rows as on cce2f211 (GT7 read it, RES_1231_232129_interface-notices2-p4_gt7: a cry goes to `hud.say_over` and no more into `_cries`). Until they are mended nothing proves here that the dead do not call.
- KH3 "she is at her habit when the blow falls" in one of its rounds ([{ }]: Marta had no habit when the blow came), its plant, and KH6's plant: not red at GT7. The two plants lean on a state the round did not reach, and in the other round the same KH3 row passed, so it looks like chance. It runs once more, row `again`.

**Second run of test_killing_in_the_hall: KH3, its plant and KH6's plant are green;** they were chance. Only GT7's three stay (KH11, KH9 and its plant), the test's. GT8 is through with its eight suites: hurt_and_fight, room_words and killing_in_the_hall red as told above, the other five green.

