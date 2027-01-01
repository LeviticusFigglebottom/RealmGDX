# Result 0101_075224_people-p5-b_gt5 (partial, 08:34 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 07:56 UTC
- branch: claude/prod-people-p5 @ a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_one_truth | **red** (exit 1) | 245 | 4.7 | 0 | 1 |
| test_own_past | PASS | 908 | 5.3 | 0 | 0 |
| test_one_truth_probe_what_is_open | **red** (exit 1) | 317 | 4.7 | 0 | 0 |

Still to come: test_first_half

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
