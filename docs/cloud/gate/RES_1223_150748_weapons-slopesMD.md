# RES 1223_150748_weapons-slopesMD
- **FINAL**, GT7, 2026-12-23 18:57 UTC. claude/prod-slopes-keep dc2e9abb1, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 6 suites.

- **`test_every_place_stands`: the first part is green (land 1075298205's stone too, red on 348afa4fe); in _b and _c one land each still lacks a place, on today's ground:** land 1515112798 has no clear ground for the wandering minstrel near (-36, 9.5), and he is not there; land 987654321 has none for the stable near (13, 38), and it is set down at the wanted spot all the same (so it may stand in or on something: worth a look there). Their other rows are green.

## Red
- `test_every_place_stands_b` rc 1, 1181 s, 0 SCRIPT ERROR, peak 3694 MB, 2 beside at start
    - FAIL home land 1515112798 of ground 2: no finder gives up ["ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)"]
    - FAIL home land 1515112798 of ground 2: 20 things of the lists stand, 4 plots and the stable ["wandering_minstrel"]
    - SUMMARY 2 FAILED
- `test_every_place_stands_c` rc 1, 1469 s, 0 SCRIPT ERROR, peak 3722 MB, 2 beside at start
    - FAIL home land 987654321 of ground 2: no finder gives up ["ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway"]
    - SUMMARY 1 FAILED

## Green (seconds)
test_every_place_stands 1112 (orphans/leak lines), test_n_home_e2e 197 (orphans/leak lines), test_n_home_unit 30, test_m_council_save 38, test_save_released_formats 56, test_w_ledger_land 230 (orphans/leak lines), test_valley_mounts 251 (orphans/leak lines)
