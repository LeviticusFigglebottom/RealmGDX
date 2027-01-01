# Result 0101_062853_people-later2-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-people-p4-join @ ba75789d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6 after all: test_stories_journey, on the one sha ba75789d, 07:10 UTC (no people-one or people-two list has it). The rest went to people-one.

**test_stories_journey on ba75789d: 14 red, one cause, and by the sources it is the new rule, not a fault.** SJ1, "one lead waits at the Flagon", finds no meeting, and everything after it has nothing to play. While his first line is open no great story may call him (`OrientationLine.holds_others`, asked in one_voice.gd and story_engine.gd:115); test_valley_matters was told so in 35c46a9dd0 (VM2a, "he says no to it"), this suite was not. A copy in which he says no first runs now, for the proof.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stories_journey | ba75789d | **FAIL** rc=14 | 233 | 5.3 | 0 |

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
