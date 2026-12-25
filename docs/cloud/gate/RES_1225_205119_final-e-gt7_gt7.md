# RES 1225_205119_final-e-gt7_gt7
- **FINAL**, GT7, 2026-12-25 21:49 UTC. claude/cloud-z-final **4efd5919d9** (the last merge), GT7's part of its gate, whole, taken 20:56 UTC, before everything else; the shortest first; a red row once on plain 2671836802 too.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **11 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 9 suites.

- **`test_laws_journey`, five FORBID rows: not the join's.** GT10 has the same five on d2183722, GT6 had them on batch 10 before it (23883a83, 2c7b60bb), four word for word, and names the cause in its file.

## Red
- `test_laws_journey` rc 1, 512 s, 0 SCRIPT ERROR, peak 5019 MB, 1 beside at start
    - FAIL [FORBID] the first one seen is only warned of
    - FAIL [FORBID] it is a deed the town saw  (0 deeds)
    - FAIL [FORBID] the watch's sheet has it at the law's own fine  ([])
    - FAIL [FORBID] F5, F9: still on the sheet
    - FAIL [FORBID] a guard comes for it  (hour -1.0, guards about: ["40 m", "26 m", "63 m", "61 m"], of 13 people; card ; 93 s on the wall, 0 s left)
    - plain 2671836802: RED too (rc 1): FAIL [FORBID] the first one seen is only warned of // FAIL [FORBID] it is a deed the town saw  (0 deeds) // FAIL [FORBID] the watch's sheet has it at the law's own fine  ([]) // FAIL [FORBID] F5, F9: still on the sheet 485 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_story_hours | 4efd5919d | pass | 56 | 3.2 | 0 |
| test_realm_laws | 4efd5919d | pass | 71 | 3.2 | 0 |
| test_law_abroad | 4efd5919d | pass | 224 | 4.9 | yes |
| test_own_story | 4efd5919d | pass | 498 | 5.2 | yes |
| test_town_near_places | 4efd5919d | pass | 1213 | 5.4 | yes |
| test_story_fight | 4efd5919d | pass | 268 | 4.3 | yes |
| test_own_story_dark | 4efd5919d | pass | 522 | 4.9 | yes |
| test_first_descent | 4efd5919d | pass | 50 | 3.2 | 0 |
| test_own_story_provinces | 4efd5919d | pass | 581 | 5.0 | yes |
| test_story_marks | 4efd5919d | pass | 282 | 4.7 | yes |
| test_wide_country_down | 4efd5919d | pass | 613 | 6.4 | yes |
