# Result 0101_062853_people-later2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ ba75789d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6 after all: test_stories_journey, on the one sha ba75789d, 07:10 UTC (no people-one or people-two list has it). The rest went to people-one.

**test_stories_journey on ba75789d: 14 red, one cause, and by the sources it is the new rule, not a fault.** SJ1, "one lead waits at the Flagon", finds no meeting, and everything after it has nothing to play. While his first line is open no great story may call him (`OrientationLine.holds_others`, asked in one_voice.gd and story_engine.gd:115); test_valley_matters was told so in 35c46a9dd0 (VM2a, "he says no to it"), this suite was not. A copy in which he says no first runs now, for the proof.

**07:38 UTC, proved: the 14 reds are the new rule, not a fault.** With one line more at the beginning (`OrientationLine.of(v.session).set_fact(0, "no", 1)`: he says no to Marta) the lead waits at the Flagon again and the journey plays to its end: 17 green, 1 red. What stays is SJ3b: its planted half wants the guided road's own errand in the goal line, and the road is just what he has declined. For MQ: the suite wants that line, and SJ3b another way to ask; until then I expect test_stories_journey red on every tree with the first line (run only on ba75789d).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stories_journey | ba75789d | **FAIL** rc=14 | 233 | 5.3 | 0 |
| test_stories_journey_gt6copy (he_says_no_first) | ba75789d | **FAIL** rc=1 | 255 | 5.4 | 0 |

**test_stories_journey** @ ba75789d (rc=14, 233 s)
```
FAIL SJ1 one lead waits at the Flagon (Captain Joss Varrow); nothing in the journal yet; the tie is the creator's tie  [meetings=[] partner=0 tie={ "kind": "figure", "ref": 0, "name": "Captain Joss Varrow", "rule": "past", "past": "market_craft" } past={ "past": "sellsword", "tie": "debt_owed", "family": "market_craft" }]
FAIL SJ2a the interact key names Captain Joss Varrow  [ | ]
FAIL SJ2b the card offers a way in, not now, a refusal, and the sellsword's own question  [[]]
FAIL SJ3 the line is in the journal: who, where, why
FAIL SJ3b the goal line names the meeting that is due, before the guided road's errand; planted: without it the road's stands  [["Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon."]]
FAIL SJ4 paying the collector takes 60 from the purse  [[] 130 -> 130 ]
FAIL SJ5 each meeting is where the journal says and moves the line on  [["flagon:false->s1", "hall:false->s1", "cottage:false->s1", "flagon:false->s1"]]
FAIL SJ6 save and load in the middle of the line keep it exactly  [ ]
FAIL SJ7m nights slept through count: the town's market day comes, the same for its people, its stalls and the story  [[false, 1996, 1996]]
FAIL SJ7a the oath and both names: the journal is settled, the board proclaims, the world is marked  [[] status= marks={  }]
FAIL SJ7b the singer on the Flagon's porch sings it  [comp:ask:comp_hilda true]
FAIL SJ8 planted: a forged choice is refused and changes nothing  [{ "ok": false, "why": "bad_choice" }]
FAIL SJ11 he falls in with the column: three days on he stands before the sergeant, and nobody went by the Flagon  [[["leave", "join"], 1996, 1996, "[@interact] Speak with Big Harl", "The War: spend the day in camp with Big Harl, at the training yard, by day.", "{ \"player_slot\": 0, \"hunger\": 0.0, \"thirst\": 0.0, \"fatigue\": 0.0, \"warmth\": 100.0, \"cleanliness\": 100.0, \"wetness\": 0.0, \"cold\": 0.0, \"stamina_regen_mult\": 1.0, \"will_regen_mult\": 1.0, \"vision_blur\": 0.0, \"exhausted_downed\": false, \"cooked_buffs\": [], \"diseases\": {  }, \"immunities\": {  }, \"warnings\""]]
FAIL SJ11p planted: the same words without the card pass no time  [{ "ok": false, "why": "no_card" }]
SUMMARY 4/18
```

**test_stories_journey_gt6copy (he_says_no_first)** @ ba75789d (rc=1, 255 s)
```
FAIL SJ3b the goal line names the meeting that is due, before the guided road's errand; planted: without it the road's stands  [["What You Left Behind: find out what Knuckles Darrow wants from you, on the green, by day.", "What You Left Behind: find out what Knuckles Darrow wants from you, on the green, by day."]]
SUMMARY 17/18
```

test_stories_journey_gt6copy (he_says_no_first) @ ba75789d, lines asked for:
```
PASS SJ0 New Journey boots the valley with the stories provider
PROBE his first line holds the others: true; he says no: true, then false
PASS SJ1 one lead waits at the Flagon (Captain Joss Varrow); nothing in the journal yet; the tie is the creator's tie  [meetings=[{ "line": "past", "stage": "s1", "at": "flagon", "who": { "kind": "figure", "ref": 0, "name": "Captain Joss Varrow", "rule": "past", "past": "market_craft" }, "role": "tie", "lead": true }] partner=0 tie={ "kind": "figure", "ref": 0, "name": "Captain Joss Varrow", "rule": "past", "past": "market_craft" } past={ "past": "sellsword", "tie": "debt_owed", "family": "market_craft" }]
PASS SJ2a the interact key names Captain Joss Varrow  [stories:past | [@interact] Speak with Captain Joss Varrow]
PASS SJ2b the card offers a way in, not now, a refusal, and the sellsword's own question  [["listen", "sellsword", "wait", "refuse", "close"]]
PASS SJ3 the line is in the journal: who, where, why  [What You Left Behind: find out what Knuckles Darrow wants from you, on the green, by day, tomorrow. Captain Joss Varrow says that the stranger will talk to nobody but you: on the green, by daylight, about something from before you came here.]
FAIL SJ3b the goal line names the meeting that is due, before the guided road's errand; planted: without it the road's stands  [["What You Left Behind: find out what Knuckles Darrow wants from you, on the green, by day.", "What You Left Behind: find out what Knuckles Darrow wants from you, on the green, by day."]]
PASS SJ4 paying the collector takes 60 from the purse  [["pay", "time", "know", "story:leave", "close"] 130 -> 70 ]
PASS SJ5 each meeting is where the journal says and moves the line on  [["flagon:true->s3", "hall:true->s4", "cottage:true->s5", "flagon:true->s6"]]
PASS SJ6 save and load in the middle of the line keep it exactly  [ ]
PASS SJ7m nights slept through count: the town's market day comes, the same for its people, its stalls and the story  [[true, 2001, 2001]]
PASS SJ7a the oath and both names: the journal is settled, the board proclaims, the world is marked  [["pay_full", "talk", "fight", "comrade", "wait", "story:leave", "close"] status=completed marks={ "petition.writer": "taken", "petition.ending": "alone", "past.name": "spoken", "past.ending": "named" }]
PASS SJ7b the singer on the Flagon's porch sings it  [stories:singer true]
PASS SJ8 planted: a forged choice is refused and changes nothing  [{ "ok": false, "why": "not_ready" }]
PASS SJ9 a meeting he waited for is told when its day comes, once  [["w1", 0, 0, 1]]
PASS SJ10 the card says why he is to go there, then to whom, where and when; planted: only whom and where  [["The den was empty, and {who} says that you had better hear why.\n\nNext: Hab Stonecutter, on the quarry road, tomorrow. It is in your journal and marked on your map.", "Next: Hab Stonecutter, on the quarry road, tomorrow. It is in your journal and marked on your map."]]
PASS SJ11 he falls in with the column: three days on he stands before the sergeant, and nobody went by the Flagon  [[["story:along", "close"], 2001, 2004, "[@interact] Speak with Cedric of Belorwick", "The War: hear today\'s order from Cedric of Belorwick, by Belunford, day or night.", "{ \"player_slot\": 0, \"hunger\": 0.0, \"thirst\": 0.0, \"fatigue\": 0.0, \"warmth\": 100.0, \"cleanliness\": 100.0, \"wetness\": 0.0, \"cold\": 0.0, \"stamina_regen_mult\": 1.0, \"will_regen_mult\": 1.0, \"vision_blur\": 0.0, \"exhausted_downed\": false, \"cooked_buffs\": [], \"diseases\": {  }, \"immunities\": {  }, \"warnings\""]]
PASS SJ11p planted: the same words without the card pass no time  [{ "ok": false, "why": "no_card" }]
PASS SJ12 the wait card offers to wait until the one he is to meet is there  [[["Wait until it has gone by (12:38)", "Wait an hour", "Wait until midday (12:00)", "Wait until dusk (18:00)", "Wait until Delia of Corilwyn is there (21:38)", "Not now"], { "ok": true, "from_tick": 2886300, "to_tick": 2887020, "target_tick": 2887058, "advanced_min": 725, "id": "wait" }, 21.0]]
```
