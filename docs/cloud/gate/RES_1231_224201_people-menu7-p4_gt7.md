# RES 1231_224201_people-menu7-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:28 UTC. claude/prod-people-p4-menu c91375b29. **Taken by GT7, 22:50 UTC: test_talk_menu, test_talk_look, test_talk_scenes, test_talk_stakes, test_look_choices, test_first_evening_keys, test_orientation_live, test_kin_greets, test_flagon_first_minute, test_talk_face_hamlet, test_z_one_teacher, test_ws3_talk.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 1 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 2 suites.

test_valley_errands: no file of that name (as on 6b2a4c5ae).
**test_talk_menu: every row green, but two SCRIPT ERRORs in the game's code that 6b2a4c5ae did not have:** `DialogueService._open` (dialogue_service.gd:285) reads key '0' of a Dictionary that lacks it, and right after it `DialoguePanel.show_response` (dialogue_panel.gd:593) gets an answer without `npc`. The way there: a choice in the inn (inn_bubble.gd:923, the command bus).
Line 285 is `store.persons[npc]` with npc = 0: a talk was opened with nobody. dialogue_service.gd itself is unchanged since 6b2a4c5ae, so it is the caller that passes 0 now.
test_talk_face_hamlet and test_ws3_talk were not begun: superseded by 1231_234431_people-menu8-p4 (7aeca2914), where GT7 runs them. test_flagon_first_minute and test_z_one_teacher run on that newer commit too; the table names it.
test_flagon_first_minute: superseded by 0101_001328_people-menu10-p4 (GT9).
test_z_one_teacher was not begun and is free; the lane works on its joined branch now.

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
| test_look_choices | c91375b29 | pass | 115 | 4.6 | 0 |
| test_kin_greets | c91375b29 | pass | 209 | 4.6 | 0 |
| test_first_evening_keys | c91375b29 | pass | 271 | 6.4 | 0 |
| test_orientation_live | c91375b29 | pass | 196 | 5.9 | yes |
