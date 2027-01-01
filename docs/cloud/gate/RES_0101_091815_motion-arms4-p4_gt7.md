# RES 0101_091815_motion-arms4-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:38 UTC. claude/prod-motion-arms-p4 9470444e8. **Taken by GT7, 09:20 UTC: test_at_ease, test_run_arms, test_arm_clear, test_figures, test_hand_grip, test_shoulder_closed, test_weapon_fit, test_bow_draw_pose, test_windup_pose_face.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **8 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_at_ease, four rows, one thing:** running, he puts the recurve bow away and the right hand jumps 15 to 19 cm in one tick (tick 2), in every body but the average.

## Red
- `test_at_ease` rc 1, 175 s, 0 SCRIPT ERROR, peak 3716 MB, 1 beside at start
    - [FAIL] small, recurve_bow : run, he puts away: the right hand does not jump -- 15.4 cm in a tick (tick 2, reach -1.00)
    - [FAIL] tall, recurve_bow : run, he puts away: the right hand does not jump -- 18.7 cm in a tick (tick 2, reach -1.00)
    - [FAIL] plate, recurve_bow : run, he puts away: the right hand does not jump -- 18.7 cm in a tick (tick 2, reach -1.00)
    - [FAIL] robe, recurve_bow : run, he puts away: the right hand does not jump -- 16.3 cm in a tick (tick 2, reach -1.00)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_arm_clear | 9470444e8 | pass | 50 | 3.6 | 0 |
| test_figures | 9470444e8 | pass | 36 | 3.5 | 0 |
| test_run_arms | 9470444e8 | pass | 36 | 3.6 | 0 |
| test_bow_draw_pose | 9470444e8 | pass | 54 | 3.6 | 0 |
| test_windup_pose_face | 9470444e8 | pass | 52 | 3.6 | 0 |
| test_shoulder_closed | 9470444e8 | pass | 360 | 3.8 | 0 |
| test_hand_grip | 9470444e8 | pass | 48 | 3.7 | 0 |
| test_weapon_fit | 9470444e8 | pass | 46 | 3.7 | 0 |
