# Result 1225_201616_weapons_gt9 (complete, by GT9)
- branch: claude/prod-weapons-ride @ 9f9b7866; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 756; leak or orphan lines: 0

**Taken by GT9, 20:16 UTC: test_cloak_falls, test_every_script_loads, test_ride_pose.** What is not named here is free.

**9f9b7866 does not compile: "There is already a variable named "plumb" declared in this scope", game/rig/voxel_rig.gd:1254.** VoxelRig cannot be parsed, and with it nothing that has a figure; all the other parse errors below follow from it. test_cloak_rides, test_getting_on and test_getting_down were therefore not begun; send the list again with the mended commit and it goes first here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | 9f9b7866 | **FAIL** rc=1 | 2 | 0.0 | 30 |
| test_every_script_loads | 9f9b7866 | **FAIL** rc=1 | 134 | 2.9 | 721 |
| test_ride_pose | 9f9b7866 | **FAIL** rc=1 | 2 | 0.0 | 5 |

**test_cloak_falls [--fixed-fps 60]** @ 9f9b7866 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "trunk" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "ar" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "inv" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hips" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "up" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "ahead" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hem" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "foot" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "by" variable because the value doesn't have a set type.
```

**test_every_script_loads** @ 9f9b7866 (rc=1, 134 s)
```
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "fit".
SCRIPT ERROR: Parse Error: Cannot infer the type of "leg" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "inv" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "iron" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "lay".
SCRIPT ERROR: Parse Error: Cannot infer the type of "k" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "RigActor".
SCRIPT ERROR: Parse Error: Could not resolve class "RigActor".
SCRIPT ERROR: Parse Error: Could not resolve external class member "legs_on".
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "rig" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve external class member "hang".
SCRIPT ERROR: Parse Error: Could not resolve class "ResidentTalk".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ResidentTalk".
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Cannot infer the type of "rig" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
```

**test_ride_pose** @ 9f9b7866 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Cannot infer the type of "rest" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "ankle" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "shield" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rest".
```
