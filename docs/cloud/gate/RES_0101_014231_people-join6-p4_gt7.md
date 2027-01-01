# RES 0101_014231_people-join6-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:09 UTC. claude/prod-people-p4-join cf9840d26. **Taken by GT7, 01:44 UTC: test_talk_menu, test_talk_stays, test_talk_look, test_talk_stakes, test_look_choices, test_talk_named, test_w_watch_comes, test_fallen_ruler_told.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

**test_talk_stays ST5: the talk takes no lens at all in the hall.** The `nan` is `Vector3.INF.distance_to(Vector3.INF)`: `vt.shot` has no "at" one second after the talk opens, and none through ten rows and an hour. Marta herself stays (0.0 m) and the talk stays open. So either the hall's talk never sets its shot, or the hall keeps it elsewhere and the test should ask there. The same on a501e123d and cf9840d26.
**test_talk_menu MU10:** as on a501e123d, only the planted rows: the plant does not reach a scene's page.
test_talk_named, test_w_watch_comes and test_fallen_ruler_told run on the newer 5dffb4809 (0101_014559_people-join7-p4); the table names the commit.
What had not begun here at 02:12 UTC is superseded by 0101_020116_people-final-p4 (c21eafd45).

## Red
- `test_talk_menu` rc 1, 438 s, 0 SCRIPT ERROR, peak 6351 MB, 1 beside at start
    - [FAIL] MU10 :: planted: no rule, and MU1 and MU3 are red -- []
    - [FAIL] MU10 :: planted: a question answered stands there again -- ["scene:row:accept", "scene:row:refuse", "scene:row:why", "farewell"]
    - TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1215 pages, 6 rows at most)
- `test_talk_stays` rc 1, 245 s, 0 SCRIPT ERROR, peak 5692 MB, 1 beside at start
    - [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, nan, ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
    - TALK STAYS: FAIL (6 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_look | cf9840d26 | pass | 171 | 5.2 | yes |
| test_talk_stakes | cf9840d26 | pass | 101 | 4.8 | 0 |
| test_look_choices | cf9840d26 | pass | 139 | 4.9 | 0 |
