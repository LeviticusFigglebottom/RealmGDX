# RES 1231_195057_slopes-seas10-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:49 UTC. claude/prod-slopes-seas 6ff91099f. **Taken by GT7, 20:07 UTC: test_great_water_dry.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_great_water_dry` rc 1, 1386 s, 0 SCRIPT ERROR, peak 3309 MB, 0 beside at start
    - FAIL seed 4 temperate medium: from every landing's end one walks on [[(2770.0, 3034.0), 15.61669921875], [(2739.0, 3029.0), 15.61669921875]]
    - FAIL seed 6 frozen large: from every landing's end one walks on [[(1854.0, 2974.0), 11.6263122558594], [(1838.0, 2956.0), 11.6263122558594]]
    - FAIL seed 14 hot medium: from every landing's end one walks on [[(-227.0, 3219.0), 10.7917327880859], [(-236.0, 3200.0), 10.7917327880859]]
    - FAIL seed 19 temperate small: from every landing's end one walks on [[(-807.0, 2324.0), 15.1921997070312], [(-837.0, 2324.0), 15.1921997070312], [(-2161.0, 2357.0), 17.5042724609375]]
    - FAIL-LIST seed 20 hot small: the same country without a great water: ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
    - GREAT WATER DRY 4 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
