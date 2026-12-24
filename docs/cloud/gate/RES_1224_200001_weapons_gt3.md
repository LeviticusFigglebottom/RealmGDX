# Result 1224_200001_weapons_gt3 (final, 20:23 UTC, by GT3)
- branch: claude/prod-weapons-aim @ 31225babf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All 22 of GT3's suites of the playtest's gate are green on 31225bab** (= claude/pc-playtest3): the 19 first of the list, and overhaul_p6a_weapons, soles, anim_events. The rest is with GT10 (_gt10) and GT5 (_gt5).

22 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn, test_throwing, test_z_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_anim_events | PASS | 6 | 0.3 | 3 |
| test_arm_clear | PASS | 32 | 0.3 | 3 |
| test_arms_worn | PASS | 5 | 0.3 | 3 |
| test_at_ease | PASS | 325 | 2.2 | 3 |
| test_bow_draw_pose | PASS | 5 | 0.3 | 3 |
| test_every_script_loads | PASS | 173 | 2.2 | 3 |
| test_figure_bones | PASS | 64 | 2.2 | 3 |
| test_hand_grip | PASS | 31 | 0.3 | 3 |
| test_overhaul_p6a_weapons | PASS | 4 | 0.3 | 3 |
| test_projectile_aim | PASS | 5 | 0.3 | 3 |
| test_ride_pose | PASS | 9 | 0.3 | 3 |
| test_saddle_fight | PASS | 51 | 0.3 | 3 |
| test_shot_as_drawn | PASS | 465 | 3.3 | 3 |
| test_shoulder_attach | PASS | 17 | 0.3 | 3 |
| test_shoulder_closed | PASS | 612 | 2.2 | 3 |
| test_skirts | PASS | 84 | 0.3 | 3 |
| test_soles | PASS | 11 | 0.3 | 3 |
| test_throw_clear | PASS | 143 | 2.1 | 3 |
| test_throwing | PASS | 180 | 3.2 | 3 |
| test_weapon_fit | PASS | 44 | 0.3 | 2 |
| test_windup_pose_face | PASS | 21 | 0.3 | 3 |
| test_z_first_hour | PASS | 299 | 3.1 | 3 |
