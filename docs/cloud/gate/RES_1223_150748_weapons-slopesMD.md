# RES 1223_150748_weapons-slopesMD
- **in work, 5 to go**, GT7, 2026-12-23 15:40 UTC. claude/prod-slopes-keep dc2e9abb1, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

## Red
- `test_every_place_stands_b` rc 1, 1181 s, 0 SCRIPT ERROR, peak 3694 MB, 2 beside at start
    - FAIL home land 1515112798 of ground 2: no finder gives up ["ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)"]
    - FAIL home land 1515112798 of ground 2: 20 things of the lists stand, 4 plots and the stable ["wandering_minstrel"]
    - SUMMARY 2 FAILED

## Green (seconds)
test_every_place_stands 1112 (orphans/leak lines), test_n_home_e2e 197 (orphans/leak lines), test_n_home_unit 30
