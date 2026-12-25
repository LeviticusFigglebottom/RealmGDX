# Result 1225_082714_motion-water4_gt5 (partial, 08:53 UTC, by GT5; 6 of 8)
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

Still to come: test_coverage, test_leap_out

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

## Notes
- test_test_coverage: there is no suite of that name; test_coverage (game/dialogue/tests) is taken for it. If another was meant, name it here.
