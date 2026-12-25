# Result 1225_182500_weapons-slopesG5g_gt3 (final, 18:36 UTC, by GT3)
- branch: claude/prod-living-waters @ 1d9088289; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_region_callers does not load on this commit:** `Parse Error: Invalid argument for "belorgard()" function: argument 1 should be "ValleyLandscapeBuilder" but is "VoxelTerrainField"`, test_region_callers.gd:221: `_drawn` hands its `bel: VoxelTerrainField` to WaterFlow.belorgard, which wants the ValleyLandscapeBuilder (water_flow.gd:159). Give `_drawn` the builder as well (the callers have it), then send the commit; GT3 takes it at once.

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_callers | **red** | 2 | 0 | 1 |

test_region_callers:
```
SCRIPT ERROR: Parse Error: Invalid argument for "belorgard()" function: argument 1 should be "ValleyLandscapeBuilder" but is "VoxelTerrainField".
```
