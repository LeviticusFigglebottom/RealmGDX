# RES 1231_212019_people-menu6b2a-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:40 UTC. claude/prod-people-p4-menu 6b2a4c5ae. **Taken by GT7, 21:24 UTC: test_talk_menu, test_talk_stakes, test_talk_look, test_talk_scenes, test_talk_named, test_look_choices, test_ws3_talk, test_town_givers, test_life_regard, test_flagon_first_minute, test_talk_face_valley, test_talk_face_hamlet, test_valley_errands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 5 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 6 suites.

**test_valley_errands does not exist on 6b2a4c5ae** (no file of that name under game/); the other twelve run.
**test_talk_menu:** MU14 of the run on f7ba0d61a is gone; left is MU12, one greeting of 23 in the country is no sentence ("What?").
**test_talk_look TL1:** only `orin_forge` is not seen from the front (93.1 degrees off, eyes 2.62); the others stand within the rule.
**test_talk_scenes TS6, last row:** after the scene's end her page holds "Goodbye." alone (scene_over true), where the test asks for four rows of the usual menu. If that is this branch's new page rule, the row wants a new wording.
**test_look_choices: every row green, but two SCRIPT ERRORs in the game's code:** `ValleyHouseRoom.in_house` (valley_house_room.gd:76) asks a place without `centre`, from `spot` (line 145), called by the test's bench row (test_look_choices.gd:159).
test_talk_face_hamlet was not begun here: superseded by 1231_224201_people-menu7-p4 (c91375b29).
**test_life_regard against plain fab4e31a8:** RG3b and RG4 are red there too, so old. **RG3, RG12 and RG15 are green there and new on this branch:** RG12 heard 6 greetings of one who knows him on the base (known 6, grammar 6), here none at all (known 0, grammar 0), and RG15 is red with it. It looks like one cause, the greeting no longer comes by the way this test listens to; not followed further. The suite is asked for again on c91375b29 (1231_224201).

## Red
- `test_talk_menu` rc 1, 462 s, 0 SCRIPT ERROR, peak 5706 MB, 1 beside at start
    - [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [23, 22, [["no sentence", "What?"]]]
    - TALK MENU: FAIL (33 checks, 1 failed; 116 talks, 1298 pages, 18 rows at most)
    - base fab4e31a8: still to run
- `test_talk_scenes` rc 1, 135 s, 0 SCRIPT ERROR, peak 6063 MB, 1 beside at start
    - [FAIL] TS6 :: after the end: her last word, and the usual menu -- { "npc": 72057594037927937, "player": 72057594037927955, "speaker": "Marta Quillfeather", "lines": [{ "who": 72057594037927937, "text": "Bless you. Take the path behind the mill.", "kind": "scene" }], "menu": [{ "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene_over": true, "after": [{ "id": "farewell", "label": "Goodbye.
    - TALK SCENES: FAIL (30 checks, 1 failed)
    - base fab4e31a8: still to run
- `test_talk_look` rc 1, 165 s, 0 SCRIPT ERROR, peak 5211 MB, 1 beside at start
    - [FAIL] TL1 :: each of the town, spoken to from the side, is seen from the front -- { "orin_forge": { "on": true, "m": 2.03, "off": 93.1, "seen": true, "eyes": 2.62 }, "torwald_reed": { "on": true, "m": 2.04, "off": 37.4, "seen": true, "eyes": 0.3 }, "rowan_ash": { "on": true, "m": 2.03, "off": 17.4, "seen": true, "eyes": 0.31 }, "odile_vane": { "on": true, "m": 2.03, "off": 20.1, "seen": true, "eyes": 0.29 }, "wendel
    - base fab4e31a8: still to run
- `test_look_choices` rc 0, 131 s, 2 SCRIPT ERROR, peak 4515 MB, 2 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
    - base fab4e31a8: still to run
- `test_life_regard` rc 5, 831 s, 0 SCRIPT ERROR, peak 5017 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: You've joined the realm's own. My sister cried when I did. Did anyone cry? | odile_vane: ]
    - FAIL RG3b the realm's bread is real, one a day  [12 13 13, ]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: The night men drank to you. Then they went and stood where you'd told them to. | { "guard": "I was hoping you\'d pass. It\'s easier to say to a face than to write down.", "trader": "What can I do for you? And it\'s only a question, there\'s nothing under the counter." } | odile_vane: Is something wrong? No
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 0, "repeats": 0, "grammar": 0 }]
    - FAIL RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 0, "repeats": 0, "grammar": 0 }]
    - base fab4e31a8: RED too (rc 2): FAIL RG3b the realm's bread is real, one a day  [12 13 13, ] // FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Warden, now. You'll find your friends count themselves again. Most will still be there. 930 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ws3_talk | 6b2a4c5ae | pass | 36 | 3.2 | yes |
| test_talk_stakes | 6b2a4c5ae | pass | 120 | 4.5 | 0 |
| test_talk_named | 6b2a4c5ae | pass | 319 | 5.7 | yes |
| test_town_givers | 6b2a4c5ae | pass | 229 | 5.0 | 0 |
| test_flagon_first_minute | 6b2a4c5ae | pass | 88 | 5.5 | yes |
| test_talk_face_valley | 6b2a4c5ae | pass | 96 | 4.6 | yes |
