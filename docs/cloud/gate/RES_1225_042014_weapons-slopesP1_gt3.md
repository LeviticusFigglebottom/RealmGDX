# Result 1225_042014_weapons-slopesP1_gt3 (part, 4 to come, 04:24 UTC, by GT3)
- branch: claude/prod-living-waters @ 857a8862b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_old_jetty, test_settlement_dress, test_yard_animals.** Whoever takes one of these: name it in your RES file, and it leaves this list.

1 pass, 1 not; SCRIPT ERROR lines 132; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_post_rail | **red** | 73 | 2.8 | 1 |
| test_river_fall | PASS | 77 | 2.9 | 2 |

test_post_rail:
```
SCRIPT ERROR: Parse Error: Too few arguments for "set_voxel()" call. Expected at least 4 but received 2.
SCRIPT ERROR: Parse Error: Invalid argument for "set_voxel()" function: argument 1 should be "int" but is "Vector3i".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```

test_river_fall:
```
SCRIPT ERROR: Parse Error: Too few arguments for "set_voxel()" call. Expected at least 4 but received 2.
SCRIPT ERROR: Parse Error: Invalid argument for "set_voxel()" function: argument 1 should be "int" but is "Vector3i".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```
