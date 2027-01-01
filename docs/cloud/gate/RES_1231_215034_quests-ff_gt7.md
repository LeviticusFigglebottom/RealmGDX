# RES 1231_215034_quests-ff_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:32 UTC. claude/prod-quests-p4 1e4043fb0. **Taken by GT7, 21:51 UTC: test_orientation_live, test_to_the_crag, test_orientation_line, test_guided_road_laws.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_orientation_live OL10, the two rows of the evening after a refusal:** in the first the aim still stands at Aldric 40 frames after he has said it (his word is noted, aldric 1, and the step is not yet the crag, or the talk still counts as running); in the second the aim already is the crag where the test expects Aldric again. **It is not a matter of waiting:** a copy with 240 frames instead of 40 answers the same, word for word. In the first row either the step does not go on to the crag or the talk with him still counts as running; I did not separate the two.
**test_to_the_crag TC3: they have seen him.** The row's values are [from, now, camp, seen, goal, how], and `seen` (is_in_fight) is true; he stands about 30 m from the camp, within the 45 m asked, and the goal is right. He rides ("Dismount" is his prompt) and halts twice at the slope on the way. So the open question is why the camp notices him at 30 m, not the way there; on 7c55e52ce GT4 has it green. GT9's red on a02e8c498 has the same values, `seen` true too.
**test_first_look FL03 and FL04 are red on this commit as well** (1231_214550_quests-cc_gt7), green on plain fab4e31a8.

## Red
- `test_orientation_live` rc 1, 251 s, 0 SCRIPT ERROR, peak 5067 MB, 1 beside at start
    - [FAIL] OL10 Ser Aldric has said it: left without an answer, the aim is the crag all the same -- ["aldric", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - [FAIL] OL10 he goes up there without asking anybody: the aim goes with him -- ["crag", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - TEST orientation_live FAIL (2)
- `test_to_the_crag` rc 1, 259 s, 0 SCRIPT ERROR, peak 5371 MB, 1 beside at start
    - FAIL TC3 he is at the edge of their camp, and nobody has seen him yet -- [(15.44871, 3.097651, 41.96806), (-32.20139, 18.7371, 150.5474), (-44.48744, 20.50531, 178.0052), true, "Find Wilkin\'s wagon at the Watchtower Crag.", { "keys": 21, "step": 4, "tp": 0, "code": 0 }]
- `test_orientation_live:mended copy, 240 frames for 40 in OL10` rc 1, 278 s, 0 SCRIPT ERROR, peak 4884 MB, 2 beside at start
    - [FAIL] OL10 Ser Aldric has said it: left without an answer, the aim is the crag all the same -- ["aldric", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - [FAIL] OL10 he goes up there without asking anybody: the aim goes with him -- ["crag", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - TEST orientation_live FAIL (2)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_orientation_line | 1e4043fb0 | pass | 40 | 3.4 | 0 |
| test_guided_road_laws | 1e4043fb0 | pass | 46 | 3.4 | 0 |
