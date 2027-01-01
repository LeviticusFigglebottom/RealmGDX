# RES 0101_014231_people-join6-p4_gt7
- **in work, 7 to go**, GT7, 2027-01-01 01:56 UTC. claude/prod-people-p4-join cf9840d26. **Taken by GT7, 01:44 UTC: test_talk_menu, test_talk_stays, test_talk_look, test_talk_stakes, test_look_choices, test_talk_named, test_w_watch_comes, test_fallen_ruler_told.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
- `test_talk_menu` rc 1, 438 s, 0 SCRIPT ERROR, peak 6351 MB, 1 beside at start
    - [FAIL] MU10 :: planted: no rule, and MU1 and MU3 are red -- []
    - [FAIL] MU10 :: planted: a question answered stands there again -- ["scene:row:accept", "scene:row:refuse", "scene:row:why", "farewell"]
    - TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1215 pages, 6 rows at most)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
