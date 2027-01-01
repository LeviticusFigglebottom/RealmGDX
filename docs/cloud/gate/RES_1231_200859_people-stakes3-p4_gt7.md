# RES 1231_200859_people-stakes3-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:54 UTC. claude/prod-people-p4-menu f7ba0d61a. **Taken by GT7, 20:34 UTC: test_talk_menu, test_talk_stakes, test_ws3_valley_talk_live, test_ws3_hamlet_talk_live, test_ws3_arrest_in_talk, test_talk_face_valley, test_talk_face_hamlet.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 4 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 5 suites.

**test_talk_menu does not load: the test's fault.** Its line 318 names `TownTalk`, but dialogue/town_talk.gd has no class_name and the test does not load it. Mend: `const TownTalk := preload("res://dialogue/town_talk.gd")`. A copy with that line runs here as "mended copy, TownTalk loaded".
**test_ws3_valley_talk_live L3** (CHECK FAIL, "a topic choice answers on the panel") was green on this lane's cfab5336f (1231_184553_people-scenes-p4_gt7), so it came with the menu branch. What stood on the panel: "It isn't a grand sort of errand, but it matters to somebody, friend. ... (4 days to do it in.)": the choice opened the errand, not a topic.
**With TownTalk loaded test_talk_menu runs, and two rows are red:** MU14, one of six lines of a child has no symbol (an empty string among "town.child.plenty"); MU12, one greeting in 23 is no sentence ("What?").

## Red
- `test_talk_menu` rc 1, 2 s, 2 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Identifier "TownTalk" not declared in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "l" variable because the value doesn't have a set type.
- `test_talk_stakes` rc 1, 151 s, 0 SCRIPT ERROR, peak 4552 MB, 2 beside at start
    - [FAIL] TS5 :: won: she hears him -- [["Say it. I\'m not promising to listen."], [{ "id": "farewell", "label": "Goodbye." }]]
    - [FAIL] TS7 :: the witness: a word of the odds, and one try -- ["Pay her to forget what you took from her (56 coppers) [even: it\'s a good deal of money]", ["This very morning you\'ve been greasing palms - mine, for one. We don\'t do that here. We don\'t do that anywhere."]]
    - [FAIL] TS6 :: half the fine, and it is answered -- ["(Persuade) It was stupid. You\'ve seen worse, and you know you have. [even: he is honest]", ["You\'ve a mother somewhere, I suppose. Half. Before I think about it.", "The fine is 31 coppers now."], "Pay the fine (31 coppers)", 46, 31]
    - TALK STAKES: FAIL (19 checks, 3 failed)
- `test_ws3_valley_talk_live` rc 1, 171 s, 0 SCRIPT ERROR, peak 4462 MB, 2 beside at start
    - CHECK FAIL L3 a topic choice answers on the panel ["It isn\'t a grand sort of errand, but it matters to somebody, friend.", "\"There is a child in Matron Edyth\'s care that does not sleep. I have asked for it at the shrine three nights. Go and tell her that the lamp stays lit until it does. She would never ask me, so I am telling her.\" (4 days to do it in.)"]
    - TEST ws3_valley_talk_live FAIL (11 checks, 1 failed)
- `test_talk_menu:mended copy, TownTalk loaded` rc 1, 491 s, 0 SCRIPT ERROR, peak 5807 MB, 2 beside at start
    - [FAIL] MU14 :: a child speaks of the town in a child's words -- [1, ["town.child.plenty", "town.child.plenty", ""]]
    - [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [23, 22, [["no sentence", "What?"]]]
    - TALK MENU: FAIL (30 checks, 2 failed; 116 talks, 1070 pages, 18 rows at most)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ws3_hamlet_talk_live | f7ba0d61a | pass | 198 | 4.6 | yes |
| test_talk_face_valley | f7ba0d61a | pass | 161 | 4.5 | yes |
| test_ws3_arrest_in_talk | f7ba0d61a | pass | 153 | 4.7 | 0 |
| test_talk_face_hamlet | f7ba0d61a | pass | 144 | 4.6 | yes |
