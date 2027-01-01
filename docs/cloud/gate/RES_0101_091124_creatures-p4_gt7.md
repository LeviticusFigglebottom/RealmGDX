# RES 0101_091124_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:29 UTC. claude/prod-creatures-doors-p4 be4ab55f0. **Taken by GT7, 09:20 UTC: test_foe_doors, test_foe_climbs, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 3 red.** SCRIPT ERROR lines: 703. Orphan or leak lines: 0 suites.

**test_foe_doors does not load:** lines 47 and 131 take `var ce := ...combat_encounters`, and its type cannot be worked out when this script is the first to be read. Write the type out, or take it as `var ce: Node = v.get(&"combat_encounters")`.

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
