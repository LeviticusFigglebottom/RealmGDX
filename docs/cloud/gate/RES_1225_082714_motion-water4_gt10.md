# Result 1225_082714_motion-water4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-motion-water @ 41a262ad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 7; leak or orphan lines: 0

**Taken by GT10, 08:29 UTC: test_every_script_loads, test_out_of_the_water, test_at_ease.** What is not named here is free.
Not on this commit under these names: test_test_coverage.

**41a262ad does not load: nothing with a figure in it can be run on it.** `CLOAK_HEM` is declared twice in game/rig/voxel_rig.gd:
```
SCRIPT ERROR: Parse Error: Constant "CLOAK_HEM" has the same name as a previously declared variable.
          at: GDScript::reload (res://rig/voxel_rig.gd:1124)
```
The new one is `static var CLOAK_HEM := FigureOps.bone_index(&"cloak_hem")`; the constant of line 1124 was there before (0534d195) and is another thing under the same name. With it VoxelRig, RigActor and everything that names them fail to load; test_at_ease ends after 2 s for that alone. test_out_of_the_water is not begun, it would say the same. **The other runners on this list can save their time until the next commit.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_at_ease [--fixed-fps 60] | 41a262ad | **FAIL** rc=1 | 2 | 0.0 | 7 |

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
