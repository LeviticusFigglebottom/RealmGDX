# RES 1224_200521_weapons-slopesW2_gt7
- **FINAL**, GT7, 2026-12-24 23:24 UTC. claude/prod-slopes-water2 34bdca2a5. **Taken by GT7, 20:13 UTC: test_every_script_loads, test_every_place_stands, test_home_land.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- `test_every_place_stands`: home land 7 (the stable) and home land 55120011 (plot 2 of the homestead), both on ground 3. The suite is also red with the same kind of row on claude/look-ground 3144d7e6 (RES_1224_192911_look_gt6.md), where home land 7 stands too, so it is not the slopes' water alone.
- `test_home_land` was killed for memory after 927 s with two beside, every row it had printed ok; the second run is green (1167 s).

## Red
- `test_every_place_stands` rc 1, 1716 s, 0 SCRIPT ERROR, peak 3856 MB, 2 beside at start
    - FAIL home land 7 of ground 3: no finder gives up ["ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway"]
    - FAIL home land 55120011 of ground 3: no finder gives up ["ValleyHomestead: no clear ground for plot 2 near (-38.0, 26.0); standing it there anyway"]
    - SUMMARY 2 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 34bdca2a5 | pass | 147 | 2.1 | 0 |
| test_home_land | 34bdca2a5 | pass | 1167 | 3.8 | yes |
