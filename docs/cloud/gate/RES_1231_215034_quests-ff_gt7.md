# RES 1231_215034_quests-ff_gt7
- **in work, 3 to go**, GT7, 2026-12-31 22:01 UTC. claude/prod-quests-p4 1e4043fb0. **Taken by GT7, 21:51 UTC: test_orientation_live, test_to_the_crag, test_orientation_line, test_guided_road_laws.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_orientation_live` rc 1, 251 s, 0 SCRIPT ERROR, peak 5067 MB, 1 beside at start
    - [FAIL] OL10 Ser Aldric has said it: left without an answer, the aim is the crag all the same -- ["aldric", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - [FAIL] OL10 he goes up there without asking anybody: the aim goes with him -- ["crag", { "heard": 1, "spoke": 1, "yes": 1, "aldric": 1 }]
    - TEST orientation_live FAIL (2)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
