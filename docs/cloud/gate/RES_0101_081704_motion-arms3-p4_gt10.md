# Result 0101_081704_motion-arms3-p4_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-motion-arms-p4 @ 8484f8f7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 suites green, 0 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:18 UTC: test_run_arms, test_arm_clear, test_at_ease, test_figures, test_hand_grip, test_shoulder_closed, test_weapon_fit, test_bow_draw_pose, test_windup_pose_face, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_run_arms [--fixed-fps 60] | 8484f8f7 | pass | 46 | 3.7 | 0 |
| test_arm_clear | 8484f8f7 | pass | 64 | 3.7 | 0 |
| test_figures | 8484f8f7 | pass | 46 | 3.6 | 0 |
| test_hand_grip [--fixed-fps 60] | 8484f8f7 | pass | 64 | 3.8 | 0 |
| test_weapon_fit [--fixed-fps 60] | 8484f8f7 | pass | 60 | 3.8 | 0 |
| test_windup_pose_face | 8484f8f7 | pass | 64 | 3.7 | 0 |

