# RES 1231_200859_people-stakes3-p4_gt7
- **in work, 5 to go**, GT7, 2026-12-31 20:45 UTC. claude/prod-people-p4-menu f7ba0d61a. **Taken by GT7, 20:34 UTC: test_talk_menu, test_talk_stakes, test_ws3_valley_talk_live, test_ws3_hamlet_talk_live, test_ws3_arrest_in_talk, test_talk_face_valley, test_talk_face_hamlet.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

## Red
- `test_talk_menu` rc 1, 2 s, 2 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Identifier "TownTalk" not declared in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "l" variable because the value doesn't have a set type.
- `test_talk_stakes` rc 1, 151 s, 0 SCRIPT ERROR, peak 4552 MB, 2 beside at start
    - [FAIL] TS5 :: won: she hears him -- [["Say it. I\'m not promising to listen."], [{ "id": "farewell", "label": "Goodbye." }]]
    - [FAIL] TS7 :: the witness: a word of the odds, and one try -- ["Pay her to forget what you took from her (56 coppers) [even: it\'s a good deal of money]", ["This very morning you\'ve been greasing palms - mine, for one. We don\'t do that here. We don\'t do that anywhere."]]
    - [FAIL] TS6 :: half the fine, and it is answered -- ["(Persuade) It was stupid. You\'ve seen worse, and you know you have. [even: he is honest]", ["You\'ve a mother somewhere, I suppose. Half. Before I think about it.", "The fine is 31 coppers now."], "Pay the fine (31 coppers)", 46, 31]
    - TALK STAKES: FAIL (19 checks, 3 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
