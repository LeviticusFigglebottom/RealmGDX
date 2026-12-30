# Result 1230_002352_motion-spear_gt11b (part, 14 to come, 02:05 UTC, by GT11's second session)
- branch: claude/prod-motion-r29 @ dfa70f57f7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with the suites of 1229_231236_motion-turn (ad667c3d) and 1229_232547_motion-bow (0b5e16df): both commits are in this one, so every suite runs once, here.

Still to come: test_at_ease, test_bow_draw_pose, test_every_script_loads, test_person_foe, test_soles, test_spear_stands, test_stairs_walked, test_take_seat_e2e, test_tpose_detector, test_turns_end_where, test_turns_round, test_view_heave, test_viewmodel_coverage, test_walk_smooth

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_anim_events | dfa70f57f7 | pass | 40 | 3.1 | 0 | 0 | 2 |
| test_bow_draw_pose | dfa70f57f7 | RED | 33 | 3.1 | 0 | 0 | 2 |
| test_cover | dfa70f57f7 | pass | 91 | 3.3 | 0 | 0 | 2 |

### test_bow_draw_pose, run 1: RED (exit 2)
```
(no FAIL line)
--- last lines
    x held at full draw his bow hand moves 9.7 mm to and fro
    ok out of wind it shakes 27.6 mm
    x planted fault: one who never tires shakes 19.9 mm
BOW DRAW POSE: 14 checks, 2 failed
```
