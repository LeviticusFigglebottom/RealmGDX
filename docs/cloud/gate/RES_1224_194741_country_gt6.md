# Result 1224_194741_country_gt6 (part, 1 to come, by GT6)
- branch: claude/pc-country-ground @ da4f449c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_overhaul_p4_valley_world, test_home_land_climate, test_home_land, test_out_of_the_water, 19:50 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_overhaul_p4_valley_world | da4f449c | **FAIL** rc=1 | 132 | 6.0 | 0 |
| test_home_land_climate | da4f449c | pass | 345 | 4.3 | 0 |
| test_home_land | da4f449c | pass | 1180 | 4.3 | 0 |

**test_overhaul_p4_valley_world** @ da4f449c (rc=1, 132 s)
```
  [FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=186 multimeshes=28 (unranged=1 shadow_sets=0) omnis=105 (unculled=0 shadowed=0) confetti=45 trees=3928 cover=8108 undergrowth=2279 cells50=100 bare=0 least=31
```
