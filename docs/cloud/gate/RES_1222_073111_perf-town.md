# Result 1222_073111_perf-town
- branch: claude/prod-perf-graphics @ 2bc05e3d3a2cdc4cc5d9124a672bdacd4b05893e; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 2-3 jobs on 4 cores
- `direct` = not a row in run_godot_headless_ci.ps1, run as `godot --headless --path game --script <path>` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_town_variants | PASS 17/17 | 11 | direct res://world/region/tests/test_town_variants.gd |
| test_settlement_tiers | PASS 19/19 | 124 | direct res://world/settlement/tests/test_settlement_tiers.gd |
| test_settlement_doors | PASS 30/30 | 93 | direct |
| test_settlement_reasons | PASS 53/53 | 89 | direct |
| test_region_sites | PASS | 103 | direct |
| test_valley_build | NOT FOUND | - | no row in the .ps1 and no test_valley_build.gd anywhere in the tree at this commit |
| test_valley_site_dungeon_mount | **FAIL 17/19** | 65 | see below; base fails too |
| test_graphics_auto | PASS 25/25 | 2 | direct; headless, so GPU tiers are not measured here |
| test_bench_ride | PASS | 22 | direct; timing numbers on llvmpipe-free headless, NOT GPU-verified, no verdict on fps |
| test_m6_integrated | PASS (18974 checks) | 26 | |

test_valley_site_dungeon_mount failing lines:
```
[FAIL] SM8 unmounting every level leaves no site node and no orphan Block_-2_0_2_1 (Node3D),  (Node3D voxel_overworld.gd)
[FAIL] SM8 two planted orphans are both counted (DungeonSlot_1 (Node3D), Flora_9_0 (StaticBody3D), Block_-2_0_2_1 (Node3D),  (Node3D voxel_overworld.gd))
```
Base: merge-base with claude/cloud-u-all, 180d6825, FAILS the same two SM8 checks (16/18; there `Block_-2_0_3_3` and the unnamed voxel_overworld Node3D are left behind). So this branch did not cause it: an unmount leaves a `Block_*` Node3D and an unnamed `voxel_overworld.gd` Node3D alive.

- SCRIPT ERROR: 0 in every log
- orphans: none reported by the engine; the SM8 failure above is the test's own orphan check
