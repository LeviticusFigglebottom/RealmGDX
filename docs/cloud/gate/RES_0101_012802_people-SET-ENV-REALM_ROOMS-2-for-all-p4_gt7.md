# RES 0101_012802_people-SET-ENV-REALM_ROOMS-2-for-all-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:06 UTC. claude/prod-people-p4-join a501e123d. **Taken by GT7, 01:31 UTC: test_talk_menu, test_talk_stays, test_talk_stakes, test_talk_look, test_look_choices, test_life_regard, test_kin_greets, test_ws3_talk.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

**test_talk_menu MU10, the planted rows only:** taken without the rule, MU1 and MU3 do not turn red, because what stands on the page in the hall is a scene's own rows (accept, refuse, why, Goodbye). The plant does not reach a scene's page; no row of the rule itself is red.
**test_talk_stays ST5: the talk takes no lens at all in the hall.** The `nan` is `Vector3.INF.distance_to(Vector3.INF)`: `vt.shot` has no "at" one second after the talk opens, and none through ten rows and an hour. Marta herself stays (0.0 m) and the talk stays open. So either the hall's talk never sets its shot, or the hall keeps it elsewhere and the test should ask there. The same on a501e123d and cf9840d26.
test_look_choices was not begun: superseded by 0101_014231_people-join6-p4 (cf9840d26). test_life_regard, test_kin_greets and test_ws3_talk run on that newer commits, with REALM_ROOMS=2; the table names it.
What had not begun here at 02:12 UTC is superseded by 0101_020116_people-final-p4 (c21eafd45).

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
| test_talk_look -- REALM_ROOMS=2 | a501e123d | pass | 177 | 5.2 | yes |
