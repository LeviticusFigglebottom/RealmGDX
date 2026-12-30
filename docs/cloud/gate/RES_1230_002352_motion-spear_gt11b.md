# Result 1230_002352_motion-spear_gt11b (part, 11 to come, 02:09 UTC, by GT11's second session)
- branch: claude/prod-motion-r29 @ dfa70f57f7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **4 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with the suites of 1229_231236_motion-turn (ad667c3d) and 1229_232547_motion-bow (0b5e16df): both commits are in this one, so every suite runs once, here.

Still to come: test_bow_draw_pose, test_soles, test_spear_stands, test_stairs_walked, test_take_seat_e2e, test_tpose_detector, test_turns_end_where, test_turns_round, test_view_heave, test_viewmodel_coverage, test_walk_smooth

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_anim_events | dfa70f57f7 | pass | 40 | 3.1 | 0 | 0 | 2 |
| test_bow_draw_pose | dfa70f57f7 | RED | 33 | 3.1 | 0 | 0 | 2 |
| test_cover | dfa70f57f7 | pass | 91 | 3.3 | 0 | 0 | 2 |
| test_at_ease | dfa70f57f7 | RED | 172 | 3.2 | 0 | 0 | 2 |
| test_at_ease (run 2, alone) | dfa70f57f7 | RED | 159 | 3.2 | 0 | 0 | 0 |
| test_person_foe | dfa70f57f7 | pass | 50 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | dfa70f57f7 | pass | 100 | 3.2 | 0 | 0 | 2 |

### test_bow_draw_pose, run 1: RED (exit 2)
```
(no FAIL line)
--- last lines
    x held at full draw his bow hand moves 9.7 mm to and fro
    ok out of wind it shakes 27.6 mm
    x planted fault: one who never tires shakes 19.9 mm
BOW DRAW POSE: 14 checks, 2 failed
```

### test_at_ease, run 1: RED (exit 1)
```
[FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
[FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
--- last lines
  [PASS] long skirt, unarmed: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands -- before the belt 69 percent of a minute, 1.0 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
test_at_ease: 1218 of 1220
```

### test_at_ease, run 2: RED (exit 1)
```
[FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
[FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
--- last lines
  [PASS] long skirt, unarmed: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands -- before the belt 69 percent of a minute, 1.0 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
test_at_ease: 1218 of 1220
```
