# Result 1225_082714_motion-water4_gt4 (final)
- branch: claude/prod-motion-water; run on 41a262ad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1088

**No verdict: this commit does not load.** `CLOAK_HEM` stands twice in game/rig/voxel_rig.gd (GT10's finding, RES_1225_082714_motion-water4_gt10), so VoxelRig, RigActor and the valley fail to parse. The suite prints 28 passed and 0 failed and exits 0 all the same, over 1088 script errors: those greens are worth nothing. By the way, that is a gap in test_n_water_rules itself: it counts no script errors.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_rules | - | exit 0, but 1088 SCRIPT ERROR | 74 | 2.8 | 1088 | - | 41a262ad |

test_n_water_rules, the failing lines:
```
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
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Cannot infer the type of "rig" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```
