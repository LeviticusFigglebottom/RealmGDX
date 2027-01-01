# RES 0101_014559_people-join7-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:49 UTC. claude/prod-people-p4-join 5dffb4809. **Taken by GT7, 01:59 UTC: test_talk_stays, test_talk_scenes, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

test_w_watch_comes and test_fallen_ruler_told run here too, on this commit: see RES_0101_014231_people-join6-p4_gt7.
**test_talk_stays:** the lens is set in the hall now (on cf9840d26 there was none), and ST5 measures how far it goes: 2.161 m, 0.05 allowed, while Marta stays (0.0 m). **New here, ST1:** in the country, of two who are spoken to, the one at a stall does not hold: ["stall", false, false, false, 0.0]; the one walking does.
What had not begun here at 02:12 UTC is superseded by 0101_020116_people-final-p4 (c21eafd45).

## Red
- `test_talk_stays` rc 1, 273 s, 0 SCRIPT ERROR, peak 5784 MB, 1 beside at start
    - [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, 2.161, ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
    - [FAIL] ST1 :: in the country an hour passes, and who is spoken to stands where he stood -- [["walking", true, true, true, 0.0], ["stall", false, false, false, 0.0]]
    - TALK STAYS: FAIL (6 checks, 2 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
