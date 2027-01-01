# Result 0101_075224_people-p5-b_gt5 (FINAL, 08:50 UTC, by GT5; 5 of 3)
- taken by GT5, 2027-01-01 07:56 UTC
- branch: claude/prod-people-p5 @ a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_one_truth | **red** (exit 1) | 245 | 4.7 | 0 | 1 |
| test_own_past | PASS | 908 | 5.3 | 0 | 0 |
| test_one_truth_probe_what_is_open | **red** (exit 1) | 317 | 4.7 | 0 | 0 |
| test_one_truth_probe_which_card | **red** (exit 1) | 263 | 4.6 | 0 | 1 |
| test_first_half | PASS | 1324 | 5.4 | 0 | 0 |



### test_one_truth: failing lines
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
TEST one_truth FAIL (1)
```

### test_one_truth_probe_what_is_open: 10 lines
```
PROBE end of OT4: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:pip", "kind": "talk", "key": "pip", "name": "Pip Larkspur", "pos": (-22.7, 3.0, -21.95), "reach": 2.8, "fixed": false, "distance_m": 1.37073338031769, "angle_deg": 12.6421110099176, "score": 12.8665112918237 }
PROBE walk: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (35.5, 2.75, 16.0), "reach": 2.8, "fixed": false, "distance_m": 1.39999961853027, "angle_deg": 0.0, "score": 8.39999771118164 }
PROBE walk: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (32.68297, 2.75, 11.00485), "reach": 2.8, "fixed": false, "distance_m": 1.42620635032654, "angle_deg": 0.59182203449212, "score": 9.14906013645135 }
PROBE walk: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (29.58643, 2.900848, 5.514073), "reach": 2.8, "fixed": false, "distance_m": 1.41920435428619, "angle_deg": 0.43611082356329, "score": 8.95133694928046 }
PROBE end of the walk: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (29.50428, 2.905982, 5.368409), "reach": 2.8, "fixed": false, "distance_m": 1.4631427526474, "angle_deg": 1.38522144396275, "score": 2.16407795984714 }
  before OT12: talk false '', modal true, fight false, hold true, road false, hushed true, hour 17370.5
PROBE before close: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (29.50428, 2.905982, 5.368409), "reach": 2.8, "fixed": false, "distance_m": 1.4631427526474, "angle_deg": 1.38522144396275, "score": 2.16407795984714 }
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
PROBE after the card: pages { &"talk panel": false, &"screens": false, &"console": false, &"photo": false, &"codex": false, &"notices": false, &"atlas": false, &"card": true } reasons [&"interaction_card"] | pause false hud false station false road false site false exchange false asking false on_road false anvil false | panel talk key '' npc { "id": "home:cottage_back_se", "site": "cottage_back_se", "bid": 8000000002, "pos": (36.1875, 3.00622, 29.99375), "reach": 2.4, "fixed": true, "kind": "life", "provider": "property", "distance_m": 0.78341114521027, "angle_deg": 89.3181255323464, "score": 86.018592403608 }
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
```

### test_one_truth_probe_what_is_open: failing lines
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
TEST one_truth FAIL (1)
```

### test_one_truth_probe_which_card: 6 lines
```
PROBE card opens, hour 17344.87, owner ArrivalCard:<Node#5121262020173>, he at (-23.0, 3.000195, -15.8125), near {  }, words ["Sigurd of Zanilmund, collector of the Empire of Caeliabrook", "Roll of the Empire of Caeliabrook · Day 3 of Firstthaw, Year 2", "Sigurd of Zanilmund unrolls the roll of the Empire of Caeliabrook before you. \"Traveller: purse 120 coppers and holdings worth 0 coppers. By the Candle Tenth, t", "Realm", "the Empire of Caeliabrook", "Rate", "1.75%", "Assessed on", "purse 120 coppers + holdings 0 coppers (10% of 0 coppers in deeds)", "Tax", "3 coppers", "By law", "The Candle Tenth. Pious: Yvain holds that a share of everything is the gods\' already.", "Owed now", "3 coppers", "Your purse holds 120 coppers", "Relief is for the realm\'s own (Initiate and above)", "On the roll with a surcharge: 3 coppers. The Empire of Caeliabrook thinks 4 worse of you", "Sigurd of Zanilmund will take it as a refusal", "Leave", "1. Pay 3 coppers", "2. Plead for relief", "3. Refuse", "4. Walk off"]
  before OT12: talk false '', modal true, fight false, hold true, road false, hushed true, hour 17370.5
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
  [PASS] OT12 let go in the journal it lies, and nothing gives it back to him
PROBE card closes, hour 17386.08, owner <null>, he at (35.5, 2.750195, 17.9), near { "id": "talk:ser_aldric", "kind": "talk", "key": "ser_aldric", "name": "Ser Aldric", "pos": (35.5, 2.75, 16.0), "reach": 2.8, "fixed": false, "distance_m": 1.89999961853027, "angle_deg": 0.0, "score": 3.39999771118164 }, words []
   at: cleanup (core/object/object.cpp:2609)
```

### test_one_truth_probe_which_card: failing lines
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
TEST one_truth FAIL (1)
```

## Notes
- **test_one_truth, OT12: not this commit's. A tax collector stands in front of the pop-up.** Three runs on a5ad306e, red each time in that one row. Two test copies of mine printed what was open (rows "probe"): from the hours of Ser Aldric's yard on, the card of "Sigurd of Zanilmund, collector of the Empire of Caeliabrook" is open (Owed now 3 coppers: Pay, Plead, Refuse, Walk off). He goes up to the player by himself: realm_arrivals_view.gd `_seek_player` (630), `_stop` (591), `interact` (738). The test does not answer him and moves the player about by hand, so his card stays open through OT4, OT2 and OT12 until ValleyTalk opens at Ser Aldric in the later OT2 rows. While a card is open `card_hold()` is true, and the line's pop-up waits, as it should. `ValleyTalk.close()` before OT12 does not touch it, since it is no talk. This would also explain why the row comes and goes between runs and joins, if it hangs on whether the collector reaches him in time (I did not look at the other joins; on ba75789d GT9 found a talk open instead). Ways out for the test: `v.hud_orchestrator.close_interaction_card()` beside the `ValleyTalk.close()` before OT12, or no arrivals in this suite. For QUESTS and PEOPLE to judge: in the game the collector may stop a newcomer on the green while the guided line is his. test_own_past is green (908 s, slow machine), test_talk_scenes too.
