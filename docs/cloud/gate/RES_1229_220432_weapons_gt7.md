# RES 1229_220432_weapons_gt7
- **FINAL**, GT7, 2026-12-30 14:44 UTC. claude/prod-weapons-r29 4ea5a3793. **Taken by GT7, 22:07 UTC: test_blood, test_swing_contact, test_first_rules, test_journey_clash, test_m6_integrated, test_weapon_fit, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- `test_m6_integrated`: the two reds are a stale number in the test, not this branch's: it wants 122 input actions, the table has 136, as it had on fed5ee5cde.
- `test_weapon_fit` never exits on Linux; GT7 ends it after its verdict line, so its exit code says nothing: read the count.

## Red
- `test_m6_integrated` rc 1, 44 s, 0 SCRIPT ERROR, peak 3218 MB, 1 beside at start
    - FAIL [input_122_actions]: got 136
    - FAIL [input_register_all_122]: { "ok": true, "error": "", "registered": 136, "events_added": 196 }
    - PASSED=21348 FAILED=2

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_blood | 4ea5a3793 | pass | 42 | 3.2 | 0 |
| test_swing_contact | 4ea5a3793 | pass | 56 | 3.2 | 0 |
| test_first_rules | 4ea5a3793 | pass | 44 | 3.3 | yes |
| test_journey_clash | 4ea5a3793 | pass | 176 | 4.8 | yes |
| test_weapon_fit | 4ea5a3793 | pass | 60 | 3.2 | 0 |
| test_every_script_loads | 4ea5a3793 | pass | 132 | 3.2 | 0 |
