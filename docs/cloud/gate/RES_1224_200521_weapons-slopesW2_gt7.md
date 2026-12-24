# RES 1224_200521_weapons-slopesW2_gt7
- **in work, 2 to go**, GT7, 2026-12-24 20:43 UTC. claude/prod-slopes-water2 34bdca2a5. **Taken by GT7, 20:13 UTC: test_every_script_loads, test_every_place_stands, test_home_land.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_home_land` rc -9 (killed, memory?), 927 s, 0 SCRIPT ERROR, peak 3712 MB, 2 beside at start
    - no FAIL line; last lines:
    - ok   and can be taken up again
    - ok   a horse left in the passage stands before the arch (3.50 m out)
    - ok   an old journey saved inside the barrow (true, true) comes up at the arch, 0.10 m from its sill
    - ok   the watering place, dug down 2.75 m, saved 2.75 m over today's ground: all stand on it; the hero 0.50 m aside, 0.40 m over the river, walks 12 m from there; the horse 0.01 m aside, 2.60 m over the river, walks 12 m from there
    - ok   the path to it, saved -1.00 m over today's ground: all stand on it; the hero 0.00 m aside, 3.36 m over the river, walks 12 m from there; the horse 0.00 m aside, 3.35 m over the river, walks 12 m from there
    - ok   the path to it, saved 1.25 m over today's ground: all stand on it; the hero 0.00 m aside, 3.36 m over the river, walks 12 m from there; the horse 0.00 m aside, 3.35 m over the river, walks 12 m from there

## Green (seconds)
test_every_script_loads 147
