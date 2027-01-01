# RES 0101_091124_creatures-p4_gt7
- **in work, 1 to go**, GT7, 2027-01-01 09:26 UTC. claude/prod-creatures-doors-p4 be4ab55f0. **Taken by GT7, 09:20 UTC: test_foe_doors, test_foe_climbs, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 7. Orphan or leak lines: 0 suites.

## Red
- `test_foe_doors` rc 1, 2 s, 3 SCRIPT ERROR, peak 0 MB, 2 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve external class member "combat_encounters".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
- `test_foe_climbs` rc 1, 2 s, 4 SCRIPT ERROR, peak 0 MB, 2 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve external class member "combat_encounters".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
