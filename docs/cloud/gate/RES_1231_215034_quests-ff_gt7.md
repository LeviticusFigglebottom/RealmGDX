# RES 1231_215034_quests-ff_gt7
- **in work, 2 to go**, GT7, 2026-12-31 22:07 UTC. claude/prod-quests-p4 1e4043fb0. **Taken by GT7, 21:51 UTC: test_orientation_live, test_to_the_crag, test_orientation_line, test_guided_road_laws.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_orientation_live OL10, the two rows of the evening after a refusal:** in the first the aim still stands at Aldric 40 frames after he has said it (his word is noted, aldric 1, and the step is not yet the crag, or the talk still counts as running); in the second the aim already is the crag where the test expects Aldric again. That fits a step that comes later than the 40 frames the test waits; not proven. A copy with 240 frames there runs here.

## Red
- `test_orientation_live` rc 1, 251 s, 0 SCRIPT ERROR, peak 5067 MB, 1 beside at start
    - [FAIL] OL10 Ser Aldric has said it: left without an answer, the aim is the crag all the same -- ["aldric", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - [FAIL] OL10 he goes up there without asking anybody: the aim goes with him -- ["crag", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - TEST orientation_live FAIL (2)
- `test_to_the_crag` rc 1, 259 s, 0 SCRIPT ERROR, peak 5371 MB, 1 beside at start
    - FAIL TC3 he is at the edge of their camp, and nobody has seen him yet -- [(15.44871, 3.097651, 41.96806), (-32.20139, 18.7371, 150.5474), (-44.48744, 20.50531, 178.0052), true, "Find Wilkin\'s wagon at the Watchtower Crag.", { "keys": 21, "step": 4, "tp": 0, "code": 0 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_orientation_line | 1e4043fb0 | pass | 40 | 3.4 | 0 |
