# Result 1225_082714_motion-water4_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ 41a262ad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 648; leak or orphan lines: 0

**Taken by GT10, 08:29 UTC: test_every_script_loads, test_out_of_the_water, test_at_ease.** What is not named here is free.
Not on this commit under these names: test_test_coverage.

**41a262ad does not load: nothing with a figure in it can be run on it.** `CLOAK_HEM` is declared twice in game/rig/voxel_rig.gd:
```
SCRIPT ERROR: Parse Error: Constant "CLOAK_HEM" has the same name as a previously declared variable.
          at: GDScript::reload (res://rig/voxel_rig.gd:1124)
```
The new one is `static var CLOAK_HEM := FigureOps.bone_index(&"cloak_hem")`; the constant of line 1124 was there before (0534d195) and is another thing under the same name. With it VoxelRig, RigActor and everything that names them fail to load; test_at_ease ends after 2 s for that alone. test_out_of_the_water was stopped after 45 s, it can say nothing here. test_every_script_loads is red for the same line and what hangs on it. **The other runners on this list can save their time until the next commit.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 41a262ad | **FAIL** rc=1 | 122 | 2.7 | 641 |
| test_at_ease [--fixed-fps 60] | 41a262ad | **FAIL** rc=1 | 2 | 0.0 | 7 |

**test_every_script_loads** @ 41a262ad (rc=1, 122 s)
```
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve external class member "legs_on".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Cannot infer the type of "rig" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "fit".
SCRIPT ERROR: Parse Error: Cannot infer the type of "item" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "fit".
SCRIPT ERROR: Parse Error: Cannot infer the type of "leg" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "inv" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "iron" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "k" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "RigActor".
SCRIPT ERROR: Parse Error: Could not resolve external class member "legs_on".
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "rig" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve external class member "hang".
SCRIPT ERROR: Parse Error: Could not resolve external class member "dress".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve external class member "against".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ResidentTalk".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ResidentTalk".
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

**test_at_ease [--fixed-fps 60]** @ 41a262ad (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Cannot infer the type of "seen" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "hang".
SCRIPT ERROR: Parse Error: Cannot infer the type of "lift" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "sh" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "sh" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "board" variable because the value doesn't have a set type.
```
