# Result 1224_194741_country_gt6 (complete, by GT6)
- branch: claude/pc-country-ground @ da4f449c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

taken by GT6: suites test_overhaul_p4_valley_world, test_home_land_climate, test_home_land, test_out_of_the_water, 19:50 UTC. **What is not named here is free.**

**test_overhaul_p4_valley_world P4-06:** the same numbers as at GT4 (186 mesh surfaces, 120 allowed; 45 small boxes, one MultiMesh without a range). GT4 has the cause in RES_1224_194741_country_gt4: the small barrow under the ground, which came with next6's first batch c1294f9b. Green on 02115305 with 91.
**test_home_land and test_home_land_climate are green:** old saves keep their ground on the country's tree.

**test_out_of_the_water:** only OW7, the known place 7 of the prod-worldgen-home ground, the same spot; still open on da4f449c. Every other row green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_overhaul_p4_valley_world | da4f449c | **FAIL** rc=1 | 132 | 6.0 | 0 |
| test_home_land_climate | da4f449c | pass | 345 | 4.3 | 0 |
| test_home_land | da4f449c | pass | 1180 | 4.3 | 0 |
| test_out_of_the_water | da4f449c | **FAIL** rc=1 | 1042 | 3.8 | 0 |

**test_overhaul_p4_valley_world** @ da4f449c (rc=1, 132 s)
```
  [FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=186 multimeshes=28 (unranged=1 shadow_sets=0) omnis=105 (unculled=0 shadowed=0) confetti=45 trees=3928 cover=8108 undergrowth=2279 cells50=100 bare=0 least=31
```

**test_out_of_the_water** @ da4f449c (rc=1, 1042 s)
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
OUT OF THE WATER: 1 FAILED
```
