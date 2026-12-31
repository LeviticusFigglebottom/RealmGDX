# RES 1231_224201_people-menu7-p4_gt7
- **in work, 8 to go**, GT7, 2026-12-31 23:04 UTC. claude/prod-people-p4-menu c91375b29. **Taken by GT7, 22:50 UTC: test_talk_menu, test_talk_look, test_talk_scenes, test_talk_stakes, test_look_choices, test_first_evening_keys, test_orientation_live, test_kin_greets, test_flagon_first_minute, test_talk_face_hamlet, test_z_one_teacher, test_ws3_talk.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 1 suites.

test_valley_errands: no file of that name (as on 6b2a4c5ae).

## Red
- `test_talk_menu` rc 0, 434 s, 2 SCRIPT ERROR, peak 5702 MB, 1 beside at start
    - SCRIPT ERROR: Invalid access to property or key '0' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'npc' on a base object of type 'Dictionary'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_look | c91375b29 | pass | 157 | 5.1 | yes |
| test_talk_scenes | c91375b29 | pass | 129 | 5.8 | 0 |
| test_talk_stakes | c91375b29 | pass | 100 | 4.6 | 0 |
