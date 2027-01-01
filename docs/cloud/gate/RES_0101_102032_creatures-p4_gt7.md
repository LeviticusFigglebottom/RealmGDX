# RES 0101_102032_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:25 UTC. claude/prod-creatures-doors-p4 9e44547a9. **Taken by GT7, 10:22 UTC: test_foe_doors, test_foe_climbs.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 378321. Orphan or leak lines: 0 suites.

**This commit does not run either: scenes/valley/valley_house_room.gd:378, "There is already a variable named 'boards' declared in this scope"** (two different things bear one name since the join: line 366 the door's boards, `_solid(...)`, line 378 the rooms' `InteriorHost.new(vol, pal)`; rename one). ValleyHomesLife, house_floor.gd and with them the valley fail to compile after it. test_foe_doors wrote 196202 errors, test_foe_climbs was ended. Quick test before asking: `godot --headless --path game --check-only --script res://scenes/valley/valley_combat_encounters.gd`.

## Red
- `test_foe_doors` rc 1, 208 s, 196202 SCRIPT ERROR, peak 4792 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "room" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "f" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "f" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "s" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "bare" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
- `test_foe_climbs` rc 1, 196 s, 182119 SCRIPT ERROR, peak 4663 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "room" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "f" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "f" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "s" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHouseRoom", because of a parser error.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "bare" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
