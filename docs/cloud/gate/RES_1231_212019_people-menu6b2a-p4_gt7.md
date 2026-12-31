# RES 1231_212019_people-menu6b2a-p4_gt7
- **in work, 9 to go**, GT7, 2026-12-31 22:21 UTC. claude/prod-people-p4-menu 6b2a4c5ae. **Taken by GT7, 21:24 UTC: test_talk_menu, test_talk_stakes, test_talk_look, test_talk_scenes, test_talk_named, test_look_choices, test_ws3_talk, test_town_givers, test_life_regard, test_flagon_first_minute, test_talk_face_valley, test_talk_face_hamlet, test_valley_errands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_valley_errands does not exist on 6b2a4c5ae** (no file of that name under game/); the other twelve run.

## Red
- `test_talk_menu` rc 1, 462 s, 0 SCRIPT ERROR, peak 5706 MB, 1 beside at start
    - [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [23, 22, [["no sentence", "What?"]]]
    - TALK MENU: FAIL (33 checks, 1 failed; 116 talks, 1298 pages, 18 rows at most)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ws3_talk | 6b2a4c5ae | pass | 36 | 3.2 | yes |
| test_talk_stakes | 6b2a4c5ae | pass | 120 | 4.5 | 0 |
