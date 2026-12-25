# Result 1225_082714_motion-water4_gt5 (final, 08:54 UTC, by GT5; 8 of 6)
- taken by GT5, 2026-12-25 08:28 UTC
- branch: claude/prod-motion-water @ 41a262ad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_swim_pose | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_climb_out | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_swim_and_needs | PASS | 43 | 2.8 | 320 | 0 |
| test_line_climb | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_shoulder_closed | **red** (exit 1) | 1 | 0.0 | 6 | 0 |
| test_figure_bones | **red** (exit 1) | 1 | 0.0 | 14 | 0 |
| test_coverage | **red** (exit 1) | 53 | 2.7 | 318 | 0 |
| test_leap_out | **red** (exit -15) | 143 | 0.2 | 31 | 0 |

Nothing to come here.

### test_swim_pose: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

### test_climb_out: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

### test_line_climb: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
```

### test_shoulder_closed: failing lines
```
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Cannot infer the type of "a" variable because the value doesn't have a set type.
```

### test_figure_bones: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "a" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "b" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "CrowdRig" from "res://ai/crowd_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "CrowdRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "r" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "apply".
SCRIPT ERROR: Parse Error: Could not resolve external class member "legs_on".
```

### test_coverage: failing lines
```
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
```

### test_leap_out: failing lines
```
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve external class member "fit".
SCRIPT ERROR: Parse Error: Cannot infer the type of "leg" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "inv" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "iron" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "k" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "off" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve external class member "rig".
SCRIPT ERROR: Parse Error: Could not resolve class "RigActor".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not parse global class "VoxelRig" from "res://rig/voxel_rig.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "had" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "had" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "had" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "end" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "VoxelRig", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "base_hips" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'new' in base 'GDScript'.
SCRIPT ERROR: Invalid assignment of property or key 'standalone' with value of type 'bool' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'Nil'.
SCRIPT ERROR: Cannot call method 'is_on_floor' on a null value.
SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'Nil'.
```

## Notes
- test_test_coverage: there is no suite of that name; test_coverage (game/dialogue/tests) is taken for it. If another was meant, name it here.
- Void by the lane's own word: 41a262ad has a parse error in voxel_rig.gd; 268b7460 (1225_083711_motion-water5) takes its place, with GT6, GT9 and GT10 on it. The reds above are that one error and no verdict on any suite, and neither is the PASS of test_swim_and_needs, which ran with 320 SCRIPT ERROR lines.
