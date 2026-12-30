# Result 1230_110841_perf-arch-e_gt5 (final, 11:12 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 11:09 UTC
- branch: claude/prod-perf-archdiag-e @ fa67e373; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_live_play_fixes_b | **red** (exit 1) | 104 | 5.9 | 0 | 1 |

### test_live_play_fixes_b: failing lines
```
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
```

**The ARCHPART lines (GT5): 133 surfaces in 125 nodes, the same list on fa67e373 and on 48793d78.** 57 of the 133 hang under ValleySmallDungeon (the barrow), 76 under the valley itself.

| surfaces | nodes | what |
|---|---|---|
| 37 | 37 | ValleySmallDungeon/DungeonVisuals |
| 28 | 28 | ValleyTerrain/VoxelOverworld/VoxelTerrain/Tile_* |
| 20 | 20 | ValleyTerrain/VoxelOverworld/VoxelDressing/Craft_* |
| 12 | 12 | ValleyTerrain/VoxelOverworld/VoxelDressing/Boundary_* |
| 8 | 5 | ValleySmallDungeon/BarrowSecret |
| 7 | 3 | ValleySmallDungeon/BarrowTraps |
| 6 | 6 | ValleyTerrain/VoxelOverworld/VoxelTerrain/Block_* |
| 3 | 3 | ValleySmallDungeon/BarrowEnd |
| 2 | 2 | ValleySmallDungeon/BarrowThings |
| 2 | 1 | ValleyTerrain/CouncilRoom/Drawn |
| 1 | 1 | ValleyTerrain/RegionPager/BelorgardUpperRiver |
| 1 | 1 | ValleyTerrain/VoxelOverworld/MillSluice |
| 1 | 1 | ValleyTerrain/VoxelOverworld/MountainHorizonVista2km |
| 1 | 1 | ValleyTerrain/VoxelOverworld/VoxelWater |
| 1 | 1 | ValleyTerrain/VoxelOverworld/FallsSheet |
| 1 | 1 | ValleyTerrain/VoxelOverworld/VoxelDressing/CraftGlow_all |
| 1 | 1 | ValleyTerrain/VoxelOverworld/VoxelDressing/MillWheel |
| 1 | 1 | ValleyTerrain/VoxelOverworld/VoxelDressing/Yards/Washing |

Every node, by its parent (surfaces in brackets where more than one):
```
ValleySmallDungeon/BarrowEnd/Hero/Shield_heater_shield: Mesh
ValleySmallDungeon/BarrowEnd/Hero: Stone
ValleySmallDungeon/BarrowEnd/Chest: Shut
ValleySmallDungeon/DungeonVisuals: BatchedStaticMesh_36, BatchedStaticMesh_35, BatchedStaticMesh_34, BatchedStaticMesh_33, BatchedStaticMesh_32, BatchedStaticMesh_31, BatchedStaticMesh_30, BatchedStaticMesh_29, BatchedStaticMesh_28, BatchedStaticMesh_27, BatchedStaticMesh_26, BatchedStaticMesh_25, BatchedStaticMesh_24, BatchedStaticMesh_23, BatchedStaticMesh_22, BatchedStaticMesh_21, BatchedStaticMesh_20, BatchedStaticMesh_19, BatchedStaticMesh_18, BatchedStaticMesh_17, BatchedStaticMesh_16, BatchedStaticMesh_15, BatchedStaticMesh_14, BatchedStaticMesh_13, BatchedStaticMesh_12, BatchedStaticMesh_11, BatchedStaticMesh_10, BatchedStaticMesh_9, BatchedStaticMesh_8, BatchedStaticMesh_7, BatchedStaticMesh_6, BatchedStaticMesh_5, BatchedStaticMesh_4, BatchedStaticMesh_3, BatchedStaticMesh_2, BatchedStaticMesh_1, BatchedStaticMesh_0
ValleySmallDungeon/BarrowSecret/TheNinth: Joined (4)
ValleySmallDungeon/BarrowSecret/Scratches: Joined
ValleySmallDungeon/BarrowSecret/Crescents: Joined
ValleySmallDungeon/BarrowSecret/FalseWallRight: @MeshInstance3D
ValleySmallDungeon/BarrowSecret/FalseWallLeft: @MeshInstance3D
ValleySmallDungeon/BarrowTraps/LooseStones: Joined
ValleySmallDungeon/BarrowTraps/@Node3D: Joined (3)
ValleySmallDungeon/BarrowTraps/Thread: Joined (3)
ValleySmallDungeon/BarrowThings/Record: @MeshInstance3D, @MeshInstance3D
ValleyTerrain/CouncilRoom: Drawn (2)
ValleyTerrain/RegionPager: BelorgardUpperRiver
ValleyTerrain/VoxelOverworld: MillSluice, MountainHorizonVista2km, VoxelWater, FallsSheet
ValleyTerrain/VoxelOverworld/VoxelDressing: Boundary_08, Boundary_13, Boundary_09, Boundary_02, Boundary_01, Boundary_05, Boundary_11, Boundary_07, Boundary_06, Boundary_15, Boundary_14, Boundary_10, CraftGlow_all, Craft_32, Craft_33, Craft_43, Craft_04, Craft_19, Craft_31, Craft_30, Craft_45, Craft_44, Craft_34, Craft_12, Craft_54, Craft_29, Craft_38, Craft_51, Craft_37, Craft_35, Craft_28, Craft_36, Craft_64, MillWheel
ValleyTerrain/VoxelOverworld/VoxelDressing/Yards: Washing
ValleyTerrain/VoxelOverworld/VoxelTerrain: Block_2_3, Block_2_2, Block_1_2, Block_0_2, Block_3_1, Block_2_1, Tile_5_7, Tile_4_7, Tile_3_7, Tile_2_7, Tile_1_7, Tile_4_6, Tile_3_6, Tile_2_6, Tile_1_6, Tile_0_6, Tile_1_5, Tile_0_5, Tile_0_4, Tile_0_3, Tile_3_2, Tile_2_2, Tile_1_2, Tile_0_2, Tile_7_1, Tile_4_1, Tile_3_1, Tile_2_1, Tile_1_1, Tile_0_1, Tile_3_0, Tile_2_0, Tile_1_0, Tile_0_0
```
