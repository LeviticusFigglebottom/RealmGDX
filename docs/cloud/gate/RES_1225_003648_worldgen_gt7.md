# RES 1225_003648_worldgen_gt7
- **FINAL**, GT7, 2026-12-25 19:58 UTC. claude/prod-worldgen-country cb488b418. **Taken by GT7, 03:09 UTC: test_n_home_unit, test_every_place_stands_b, test_every_place_stands_c.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- `test_every_place_stands_b` was killed for memory at 99 s, no verdict; it runs again. `_c` green in 334 s.
- `_b` is green on its second run (370 s): the suite is whole.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_n_home_unit | cb488b418 | pass | 46 | 2.8 | 0 |
| test_every_place_stands_b | cb488b418 | pass | 370 | 4.5 | yes |
| test_every_place_stands_c | cb488b418 | pass | 334 | 4.4 | yes |
