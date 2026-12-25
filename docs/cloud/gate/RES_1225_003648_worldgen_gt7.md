# RES 1225_003648_worldgen_gt7
- **in work, 1 to go**, GT7, 2026-12-25 03:32 UTC. claude/prod-worldgen-country cb488b418. **Taken by GT7, 03:09 UTC: test_n_home_unit, test_every_place_stands_b, test_every_place_stands_c.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_every_place_stands_b` was killed for memory at 99 s, no verdict; it runs again. `_c` green in 334 s.

## Red
- `test_every_place_stands_b` rc -9 (killed, memory?), 99 s, 0 SCRIPT ERROR, peak 3699 MB, 2 beside at start
    - no FAIL line; last lines:
    - ok   home land 2 of ground 3: the travel places and the lord's stand on it within 5 s
    - ok   home land 2 of ground 3: every plot lies on clear ground and on no other plot []
    - ok   home land 2 of ground 3: no finder gives up []
    - ok   home land 2 of ground 3: 23 things of the lists stand, 4 plots and the stable []
    - ok   home land 2 of ground 3: each on the ground, none floats []
    - ok   home land 2 of ground 3: the ferry's landing at (-56.67, -1.0, 27.99), by the jetty and the water

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_n_home_unit | cb488b418 | pass | 46 | 2.8 | 0 |
| test_every_place_stands_c | cb488b418 | pass | 334 | 4.4 | yes |
