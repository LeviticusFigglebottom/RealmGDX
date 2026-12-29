# RES 1229_210244_perf-ask_gt7
- **in work, 1 to go**, GT7, 2026-12-29 21:23 UTC. claude/prod-perf-r29 4e7fda670. **Taken by GT7, 21:04 UTC: test_input_prompt_words, test_z_one_on_the_way, test_we_horse_keys, test_life_lock_purse, test_doll_rests, test_z_first_hour.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- `test_z_one_on_the_way` OW6b is red: once Marta has welcomed him the words at the Flagon's step are "rest" at 11 of 12 spots and "enter" at none (before the welcome: "enter" at 12; from dusk: both). Every earlier run of this suite on the hub is green. It runs again here (`:again`) and on fed5ee5cde (`:base_gem`).
- `test_we_horse_keys` PLANTED ("pulled out of the key's list, she has no words") is red: four frames after the horses are taken from the list her words still stand there.
- **Perhaps one cause for both, being tried: `ask_step` (new here) gathers the words over some five frames and the HUD asks at its own pace, while both tests read the prompt four frames after the change.** Copies that wait 40 frames in place of 4 run now (`zz_wait_...`): green there means the tests' patience, red means the words.

## Red
- `test_z_one_on_the_way` rc 1, 183 s, 0 SCRIPT ERROR, peak 4425 MB, 1 beside at start
    - FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 11 }
- `test_we_horse_keys` rc 1, 362 s, 0 SCRIPT ERROR, peak 4577 MB, 1 beside at start
    - [FAIL] PLANTED :: pulled out of the key's list, she has no words -- [@interact] Crumb, Caravaner Tessa Merrow's horse
- `test_z_one_on_the_way:again` rc 1, 183 s, 0 SCRIPT ERROR, peak 4686 MB, 1 beside at start
    - FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 11 }

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_input_prompt_words | 4e7fda670 | pass | 108 | 4.4 | 0 |
| test_life_lock_purse | 4e7fda670 | pass | 317 | 4.7 | yes |
| test_z_one_on_the_way -- base_gem | fed5ee5cd | pass | 175 | 4.6 | 0 |
| zz_wait_one_on_the_way | 4e7fda670 | pass | 170 | 4.7 | 0 |
| test_doll_rests | 4e7fda670 | pass | 44 | 3.3 | 0 |
| test_z_first_hour | 4e7fda670 | pass | 175 | 4.8 | 0 |
