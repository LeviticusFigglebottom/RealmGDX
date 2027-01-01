# RES 0101_091124_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:44 UTC. claude/prod-creatures-doors-p4 be4ab55f0. **Taken by GT7, 09:20 UTC: test_foe_doors, test_foe_climbs, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 3 red.** SCRIPT ERROR lines: 703. Orphan or leak lines: 0 suites.

**The whole commit does not run: valley_combat_encounters.gd:3065, "Expected indented block after 'else' block".** Everything that names ValleyCombatEncounters fails with it (test_every_script_loads, 696 errors); what I first wrote about a type in test_foe_doors was only its echo. **Two merge conflicts were committed unresolved** (markers at lines 3066 and 3071, and 3166 to 3362, 66e29581b against ceff3ae1d); both sides have to be joined by hand there. Looked for elsewhere: none on claude/cloud-z-p4, claude/prod-people-p4-join and claude/prod-quests-p4.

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
- `test_every_script_loads` rc 1, 108 s, 696 SCRIPT ERROR, peak 3361 MB, 2 beside at start
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "foes" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not preload resource script "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not resolve script "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "rows" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "combat_busy" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "rec" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce_res" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "c_res" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "at" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "enc" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "f" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "enc" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "enc" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "enc" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "enc" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not parse global class "ValleyCombatEncounters" from "res://scenes/valley/valley_combat_encounters.gd".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Could not resolve external class member "combat_encounters".
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "ce" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
