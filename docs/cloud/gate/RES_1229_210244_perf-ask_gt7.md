# RES 1229_210244_perf-ask_gt7
- **FINAL**, GT7, 2026-12-30 11:11 UTC. claude/prod-perf-r29 4e7fda670. **Taken by GT7, 21:04 UTC: test_input_prompt_words, test_z_one_on_the_way, test_we_horse_keys, test_life_lock_purse, test_doll_rests, test_z_first_hour.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- **Both reds are the tests', not the words'.**
- `test_z_one_on_the_way` OW6b is red twice here and green on fed5ee5cde (`:base_gem`: rest 9, enter 3); a copy that waits 40 frames at each spot in place of 4 is green on this branch (`zz_wait_one_on_the_way`: rest 8, enter 3). `ask_step`, new here, gathers the words over some five frames, so the prompt comes a little later than the test looks. A player sees the right words. The test's `_verbs()` should wait longer.
- `test_we_horse_keys` PLANTED does not bite any more, with patience neither (`zz_wait_we_horse_keys`): the plant takes "horses" out of `ValleyLife._order`, but the candidates are read from `_cand_list`, which the ten commits up to fed5ee5cde brought in (not in 86ae59887d). The plant must take her out of `_cand_list` and `_cand_names`. Every other row, the key and the ride, is green.

## Red
- `test_z_one_on_the_way` rc 1, 183 s, 0 SCRIPT ERROR, peak 4425 MB, 1 beside at start
    - FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 11 }
- `test_we_horse_keys` rc 1, 362 s, 0 SCRIPT ERROR, peak 4577 MB, 1 beside at start
    - [FAIL] PLANTED :: pulled out of the key's list, she has no words -- [@interact] Crumb, Caravaner Tessa Merrow's horse
- `test_z_one_on_the_way:again` rc 1, 183 s, 0 SCRIPT ERROR, peak 4686 MB, 1 beside at start
    - FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 11 }
- `zz_wait_we_horse_keys` rc 1, 313 s, 0 SCRIPT ERROR, peak 4517 MB, 1 beside at start
    - [FAIL] PLANTED :: pulled out of the key's list, she has no words -- [@interact] Crumb, Caravaner Tessa Merrow's horse

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_input_prompt_words | 4e7fda670 | pass | 108 | 4.4 | 0 |
| test_life_lock_purse | 4e7fda670 | pass | 317 | 4.7 | yes |
| test_z_one_on_the_way -- base_gem | fed5ee5cd | pass | 175 | 4.6 | 0 |
| zz_wait_one_on_the_way | 4e7fda670 | pass | 170 | 4.7 | 0 |
| test_doll_rests | 4e7fda670 | pass | 44 | 3.3 | 0 |
| test_z_first_hour | 4e7fda670 | pass | 175 | 4.8 | 0 |
