# Result 1225_042014_weapons-slopesP1 (complete, by GT6)
- branch: claude/prod-living-waters @ 857a8862; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 270; leak or orphan lines: 3

Taken by GT6, 25 December 04:21 UTC.

**857a8862 does not compile, so its own rows are no verdict.** `game/world/grammar/voxel_craft.gd:992`, in the new `_post_rail`: `p.vol.set_voxel(Vector3i(...), 0)`, but `set_voxel` takes `x, y, z, value`. With it `voxel_craft.gd` and much that depends on it fails to load ("Failed to compile depended scripts"). Cure: `p.vol.set_voxel(1 + (variant % 2) * 2, p.gy + tall, 1, 0)`.
The two rows with rc -15 I stopped myself. All six run once more with only that call mended in my own checkout (rows "voxel_call_mended"), so the lane sees what else there is; the pushed cure is judged on its own sha.

**With the call mended (rows "voxel_call_mended"):**
- `test_post_rail` 6 of 7, no script error. Red is Y, by number only: it wants more than 20 yards and paddocks (`chains > 20`, line 171) and the plan of its seed has 11 of kind `fence`; those 11 are sound (110 posts, 99 bays, 180 m, 0 faults of any sort, 0 that begin or end beside their cells). It is a new test, so there is no older number to say whether there were ever more.
- `test_old_jetty` 6 of 9: the three J2 rows and their times are those of GT10 on 95cba247, nothing new; the fences do not touch it.
- The mended tree is 9992f37c (P2), with GT3 and GT4; nothing more is run here after `test_yard_animals`.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_post_rail | 857a8862 | **FAIL** rc=1 | 66 | 2.9 | 65 |
| test_river_fall | 857a8862 | **FAIL** rc=-15 | 40 | 2.8 | 67 |
| test_settlement_dress | 857a8862 | **FAIL** rc=-15 | 105 | 2.9 | 138 |
| test_post_rail (voxel_call_mended) | 857a8862 | **FAIL** rc=1 | 40 | 3.4 | 0 |
| test_river_fall (voxel_call_mended) | 857a8862 | pass | 68 | 3.6 | 0 |
| test_old_jetty (voxel_call_mended) [--fixed-fps 60] | 857a8862 | **FAIL** rc=1 | 389 | 4.1 | 0 |
| test_settlement_dress (voxel_call_mended) | 857a8862 | pass | 72 | 2.6 | 0 |
| test_yard_animals (voxel_call_mended) | 857a8862 | pass | 86 | 4.1 | 0 |
| test_every_script_loads (voxel_call_mended) | 857a8862 | pass | 116 | 2.8 | 0 |

**test_post_rail** @ 857a8862 (rc=1, 66 s)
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

**test_river_fall** @ 857a8862 (rc=-15, 40 s)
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

**test_settlement_dress** @ 857a8862 (rc=-15, 105 s)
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

**test_post_rail (voxel_call_mended)** @ 857a8862 (rc=1, 40 s)
```
FAIL Y 11 yards and paddocks: 110 posts, 99 bays, 180 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
SUMMARY test_post_rail: 7 checks, 1 failed
```

**test_old_jetty (voxel_call_mended) [--fixed-fps 60]** @ 857a8862 (rc=1, 389 s)
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, at (-67.4, 27.9) after 7.8, ashore 60.0 s later
  [FAIL] J2 :: 0 kg, under the boards at (-61.9, 29.6), pressed home at (-61.58, -2.19, 29.82): 2.8 m back in three seconds, at (-67.6, 29.0) after 6.0, ashore 60.0 s later
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore 41.8 s later
SUMMARY test_old_jetty: 3 failed
```
