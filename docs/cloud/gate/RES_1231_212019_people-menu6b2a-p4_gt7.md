# RES 1231_212019_people-menu6b2a-p4_gt7
- **in work, 1 to go**, GT7, 2026-12-31 22:58 UTC. claude/prod-people-p4-menu 6b2a4c5ae. **Taken by GT7, 21:24 UTC: test_talk_menu, test_talk_stakes, test_talk_look, test_talk_scenes, test_talk_named, test_look_choices, test_ws3_talk, test_town_givers, test_life_regard, test_flagon_first_minute, test_talk_face_valley, test_talk_face_hamlet, test_valley_errands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 4 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 5 suites.

**test_valley_errands does not exist on 6b2a4c5ae** (no file of that name under game/); the other twelve run.
**test_talk_menu:** MU14 of the run on f7ba0d61a is gone; left is MU12, one greeting of 23 in the country is no sentence ("What?").
**test_talk_look TL1:** only `orin_forge` is not seen from the front (93.1 degrees off, eyes 2.62); the others stand within the rule.
**test_talk_scenes TS6, last row:** after the scene's end her page holds "Goodbye." alone (scene_over true), where the test asks for four rows of the usual menu. If that is this branch's new page rule, the row wants a new wording.
**test_look_choices: every row green, but two SCRIPT ERRORs in the game's code:** `ValleyHouseRoom.in_house` (valley_house_room.gd:76) asks a place without `centre`, from `spot` (line 145), called by the test's bench row (test_look_choices.gd:159).
test_talk_face_hamlet was not begun here: superseded by 1231_224201_people-menu7-p4 (c91375b29).

## Red
- `test_talk_menu` rc 1, 462 s, 0 SCRIPT ERROR, peak 5706 MB, 1 beside at start
    - [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [23, 22, [["no sentence", "What?"]]]
    - TALK MENU: FAIL (33 checks, 1 failed; 116 talks, 1298 pages, 18 rows at most)
- `test_talk_scenes` rc 1, 135 s, 0 SCRIPT ERROR, peak 6063 MB, 1 beside at start
    - [FAIL] TS6 :: after the end: her last word, and the usual menu -- { "npc": 72057594037927937, "player": 72057594037927955, "speaker": "Marta Quillfeather", "lines": [{ "who": 72057594037927937, "text": "Bless you. Take the path behind the mill.", "kind": "scene" }], "menu": [{ "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene_over": true, "after": [{ "id": "farewell", "label": "Goodbye.
    - TALK SCENES: FAIL (30 checks, 1 failed)
- `test_talk_look` rc 1, 165 s, 0 SCRIPT ERROR, peak 5211 MB, 1 beside at start
    - [FAIL] TL1 :: each of the town, spoken to from the side, is seen from the front -- { "orin_forge": { "on": true, "m": 2.03, "off": 93.1, "seen": true, "eyes": 2.62 }, "torwald_reed": { "on": true, "m": 2.04, "off": 37.4, "seen": true, "eyes": 0.3 }, "rowan_ash": { "on": true, "m": 2.03, "off": 17.4, "seen": true, "eyes": 0.31 }, "odile_vane": { "on": true, "m": 2.03, "off": 20.1, "seen": true, "eyes": 0.29 }, "wendel
- `test_look_choices` rc 0, 131 s, 2 SCRIPT ERROR, peak 4515 MB, 2 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ws3_talk | 6b2a4c5ae | pass | 36 | 3.2 | yes |
| test_talk_stakes | 6b2a4c5ae | pass | 120 | 4.5 | 0 |
| test_talk_named | 6b2a4c5ae | pass | 319 | 5.7 | yes |
| test_town_givers | 6b2a4c5ae | pass | 229 | 5.0 | 0 |
| test_flagon_first_minute | 6b2a4c5ae | pass | 88 | 5.5 | yes |
| test_talk_face_valley | 6b2a4c5ae | pass | 96 | 4.6 | yes |
