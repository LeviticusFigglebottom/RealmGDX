# RES 1231_184553_people-scenes-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:15 UTC. claude/prod-people-p4 cfab5336f. **Taken by GT7, 18:54 UTC: test_martas_room, test_inn_key_as_told, test_first_evening_keys, test_step0_core, test_ws3_valley_talk_live, test_ws3_hamlet_talk_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

Run on the branch's newest commit, cfab5336f (1231_185149 asks for it), not on 8de3d94bc; test_talk_scenes stands in 1231_185149_people-key-p4_gt7.

## Red
- `test_first_evening_keys` rc 1, 255 s, 0 SCRIPT ERROR, peak 6149 MB, 1 beside at start
    - FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_martas_room | cfab5336f | pass | 123 | 5.9 | 0 |
| test_step0_core | cfab5336f | pass | 40 | 3.2 | 0 |
| test_inn_key_as_told | cfab5336f | pass | 301 | 6.3 | 0 |
| test_ws3_valley_talk_live | cfab5336f | pass | 109 | 4.5 | yes |
| test_ws3_hamlet_talk_live | cfab5336f | pass | 135 | 4.6 | yes |
