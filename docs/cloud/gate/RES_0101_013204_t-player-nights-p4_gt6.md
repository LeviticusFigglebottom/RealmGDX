# Result 0101_013204_t-player-nights-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_n_evening_e2e, test_sit_in_inns, test_n_tavern_e2e, test_n_family_e2e, 02:05 UTC. **What is not named here is free.**

test_n_evening_e2e, test_n_family_e2e: superseded by 0101_022200_t-player2-nights-p4, where GT6 has them.

test_sit_in_inns, test_n_tavern_e2e: on T's newer eb1142ca.

test_sit_in_inns: green on eb1142ca.

**test_n_tavern_e2e: 9 of 13 on eb1142ca, the same four red with REALM_TEST_AS_BEFORE=1: not the hall.** The second evening's song ("mock") is not sung, so the crowd, the guard and the remembered songs are red with it; the table is also still shut five nights later. A copy that prints why, and the suite on fab4e31a (base), run now.

**02:57 UTC, the cause: a card of the new first line stands open and nobody answers it.** On the second evening (19:00) "Wilkin's Wagon: Marta has been watching the door since I came. She has not said for whom." with the one plaque "Go on" comes up by itself (`ValleyOrientation.is_asking` true); `_is_any_modal_open` is then true, so the hero is not let near the stage and nothing else goes on. Base fab4e31a, from before that line: 13 of 13. **So not the hall, not the songs: the test has to answer the card, and every shared journey that plays on for more than one evening can meet it.** One helper would do for all: in LifeJourney (or in the n suites' `_at`), while `ValleyOrientation.is_asking(v)` press the plaque `told`.
For QUESTS to look at: the words fit his first evening in the hall; here they come a day later and out in the yard, beside the barrel.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sit_in_inns | eb1142ca | pass | 325 | 5.5 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 157 | 5.1 | 0 |
| test_n_tavern_e2e (as_before) [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 161 | 4.9 | 0 |
| test_n_tavern_e2e_gt6copy (probe) [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 167 | 5.1 | 0 |
| test_n_tavern_e2e (base) [--fixed-fps 60] | fab4e31a | pass | 239 | 5.1 | 0 |
| test_n_tavern_e2e_gt6copy (probe2) [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 165 | 5.0 | 0 |

**test_n_tavern_e2e [--fixed-fps 60]** @ eb1142ca (rc=4, 157 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```

**test_n_tavern_e2e (as_before) [--fixed-fps 60]** @ eb1142ca (rc=4, 161 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```

**test_n_tavern_e2e_gt6copy (probe) [--fixed-fps 60]** @ eb1142ca (rc=4, 167 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```

test_n_tavern_e2e_gt6copy (probe) [--fixed-fps 60] @ eb1142ca, lines asked for:
```
PROBE sing praise: act:ballad true, hour 19.00, rows [{ "id": "song:old", "text": "Sing \"The Miller\'s Three Daughters\"", "hint": "An old one. Nobody minds it.", "enabled": true }, { "id": "song:praise", "text": "Sing \"Long Live Cedric of Selibrook\"", "hint": "The guard will like it", "enabled": true }, { "id": "song:town", "text": "Sing \"The Good Harvest\"", "hint": "It is their own trouble you sing", "enabled": true }, { "id": "songs_back", "text": "Something else", "hint": "", "enabled": true }], toast A hand comes down on your wrist. The 5 copper are gone, and the table is shut to you for 4 days.
PROBE sing praise: playing false, hour 20.07, last_set { "lines": ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."], "result": { "ok": true, "performance": { "day": 36196, "act_kind": "ballad", "act_name": "Chronicle Ballad", "venue_kind": "tavern", "quality": 0.78, "tips_cp": 8, "renown_gain": 5, "sound_cue": "ui_level_unlock", "coin_after_cp": 1656, "renown_after": 15 }, "crowd": 15, "line": "An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.", "band": "perform_poor" } }
PROBE sing mock: not at the stage; hour 19.00 modal true
PROBE sing own: act:ballad true, hour 18.50, rows [{ "id": "song:old", "text": "Sing \"The Miller\'s Three Daughters\"", "hint": "An old one. Nobody minds it.", "enabled": true }, { "id": "song:praise", "text": "Sing \"Long Live Cedric of Selibrook\"", "hint": "The guard will like it", "enabled": true }, { "id": "song:own", "text": "Sing \"The Fall of Gorm Ironhand\"", "hint": "Word of it will go round. Who dislikes you will like you less.", "enabled": true }, { "id": "songs_back", "text": "Something else", "hint": "", "enabled": true }], toast An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.
PROBE sing own: playing false, hour 19.57, last_set { "lines": ["You clear your throat; 14 folk drift over to hear.", "You strike up \"The Fall of Gorm Ironhand\", and everybody goes quiet for the first verse.", "You come to the part where it might have gone ill, and let them wait for it.", "You end on a merry one, and the hat goes round."], "result": { "ok": true, "performance": { "day": 36200, "act_kind": "ballad", "act_name": "Chronicle Ballad", "venue_kind": "tavern", "quality": 0.86, "tips_cp": 8, "renown_gain": 6, "sound_cue": "ui_level_unlock", "coin_after_cp": 1616, "renown_after": 21 }, "crowd": 14, "line": "An hour on the barrel: 8 copper in tips from a crowd of 14. There is some clapping, and more muttering.", "band": "perform_fair" } }
```

**test_n_tavern_e2e_gt6copy (probe2) [--fixed-fps 60]** @ eb1142ca (rc=4, 165 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```

test_n_tavern_e2e_gt6copy (probe2) [--fixed-fps 60] @ eb1142ca, lines asked for:
```
PROBE sing praise: act:ballad true, hour 19.00, rows [{ "id": "song:old", "text": "Sing \"The Miller\'s Three Daughters\"", "hint": "An old one. Nobody minds it.", "enabled": true }, { "id": "song:praise", "text": "Sing \"Long Live Cedric of Selibrook\"", "hint": "The guard will like it", "enabled": true }, { "id": "song:town", "text": "Sing \"The Good Harvest\"", "hint": "It is their own trouble you sing", "enabled": true }, { "id": "songs_back", "text": "Something else", "hint": "", "enabled": true }], toast A hand comes down on your wrist. The 5 copper are gone, and the table is shut to you for 4 days.
PROBE sing praise: playing false, hour 20.07, last_set { "lines": ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."], "result": { "ok": true, "performance": { "day": 36196, "act_kind": "ballad", "act_name": "Chronicle Ballad", "venue_kind": "tavern", "quality": 0.78, "tips_cp": 8, "renown_gain": 5, "sound_cue": "ui_level_unlock", "coin_after_cp": 1656, "renown_after": 15 }, "crowd": 15, "line": "An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.", "band": "perform_poor" } }
PROBE sing mock: not at the stage; hour 19.00 modal true
PROBE open: asking true offer { "title": "Wilkin\'s Wagon", "body": "Marta has been watching the door since I came. She has not said for whom.", "told": "Go on", "told_hint": "Ask Marta what is wrong." } | hud modal false | card open false: { "title": "The performer\'s barrel", "subtitle": "Outside the Flagon", "body": "A crowd of 14 would hear you now.", "facts": [{ "k": "Purse", "v": "1644 coppers" }], "notice": {  }, "choices": [{ "id": "act:lute", "text": "Play a set of tunes (an hour)", "hint": "", "enabled": true }, { "id": "act:ballad", "text": "Sing a ballad (an hour): choose which", "hint": "", "enabled": true }, { "id": "act:storytelling", "text": "Tell tales (an hour)", "hint": "", "enabled": true }, { "id": "leave", "te | encounter false | site false | exchange false | hud overlay false | talk false
PROBE sing own: act:ballad true, hour 18.50, rows [{ "id": "song:old", "text": "Sing \"The Miller\'s Three Daughters\"", "hint": "An old one. Nobody minds it.", "enabled": true }, { "id": "song:praise", "text": "Sing \"Long Live Cedric of Selibrook\"", "hint": "The guard will like it", "enabled": true }, { "id": "song:own", "text": "Sing \"The Fall of Gorm Ironhand\"", "hint": "Word of it will go round. Who dislikes you will like you less.", "enabled": true }, { "id": "songs_back", "text": "Something else", "hint": "", "enabled": true }], toast An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.
PROBE sing own: playing false, hour 19.57, last_set { "lines": ["You clear your throat; 14 folk drift over to hear.", "You strike up \"The Fall of Gorm Ironhand\", and everybody goes quiet for the first verse.", "You come to the part where it might have gone ill, and let them wait for it.", "You end on a merry one, and the hat goes round."], "result": { "ok": true, "performance": { "day": 36200, "act_kind": "ballad", "act_name": "Chronicle Ballad", "venue_kind": "tavern", "quality": 0.86, "tips_cp": 8, "renown_gain": 6, "sound_cue": "ui_level_unlock", "coin_after_cp": 1616, "renown_after": 21 }, "crowd": 14, "line": "An hour on the barrel: 8 copper in tips from a crowd of 14. There is some clapping, and more muttering.", "band": "perform_fair" } }
```
