# RES 0101_012802_people-SET-ENV-REALM_ROOMS-2-for-all-p4_gt7
- **in work, 5 to go**, GT7, 2027-01-01 01:44 UTC. claude/prod-people-p4-join a501e123d. **Taken by GT7, 01:31 UTC: test_talk_menu, test_talk_stays, test_talk_stakes, test_talk_look, test_look_choices, test_life_regard, test_kin_greets, test_ws3_talk.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

## Red
- `test_talk_menu:REALM_ROOMS=2` rc 1, 458 s, 0 SCRIPT ERROR, peak 6113 MB, 1 beside at start
    - [FAIL] MU10 :: planted: no rule, and MU1 and MU3 are red -- []
    - [FAIL] MU10 :: planted: a question answered stands there again -- ["scene:row:accept", "scene:row:refuse", "scene:row:why", "farewell"]
    - TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1217 pages, 6 rows at most)
- `test_talk_stays:REALM_ROOMS=2` rc 1, 227 s, 0 SCRIPT ERROR, peak 5695 MB, 1 beside at start
    - [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, nan, ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
    - TALK STAYS: FAIL (6 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_stakes -- REALM_ROOMS=2 | a501e123d | pass | 100 | 5.0 | 0 |
