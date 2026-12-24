# Result 1224_194741_country_gt4 (final)
- branch: claude/pc-country-ground; run on 3144d7e6, 8945d9a0, da4f449c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 3 not green; SCRIPT ERROR 0

**test_out_of_the_water OW7 (45 kg, from (-76, 22) toward (-97, 2)) is the known deep spot, red on cd8bfaac and look's 02115305 as well; green on slopes' water 3894df29, whose newer 34bdca2a (1224_200521_weapons-slopesW2) is being run now.**

**test_overhaul_p4_valley_world P4-06 came with next6's first batch (c1294f9b): green on 8945d9a0 just before the join (85 mesh surfaces, 0 confetti, every MultiMesh ranged), here 186 surfaces (limit 120), 45 boxes under 15 cm drawn one by one, and one MultiMesh without a range.** Green on look-ground 3144d7e6 too. **All of the added ones belong to the small barrow under the ground** (`ValleySmallDungeon`, counted while he stands in the valley, by a local copy of the test that names each mesh, row gt4_p4_names): BarrowSecret/Crescents 36 boxes, Scratches 24, TheNinth 7, its two false walls; BarrowTraps/Thread 12, 12 more, LooseStones 6, and Web, the MultiMesh of 704 without a range; BarrowEnd's hero, shield and chest; BarrowThings/Record 2. So the cure is DB's: hide those four nodes until he is at the barrow (the test does not count what is hidden) or give them a range, and lay the crescents and scratches as one mesh each.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p4_valley_world | --fixed-fps 60 | RED (exit 1) | 129 | 5.7 | 0 | - | da4f449c |
| test_home_land_climate | - | PASS | 373 | 4.1 | 0 | 1855 | da4f449c |
| p4_valley_world_on_8945d9a0 | --fixed-fps 60 | PASS | 160 | 5.4 | 0 | - | 8945d9a0 |
| test_out_of_the_water | - | RED (exit 1) | 1111 | 3.6 | 0 | 371 | da4f449c |
| p4_valley_world_on_look-ground | --fixed-fps 60 | PASS | 120 | 5.2 | 0 | - | 3144d7e6 |
| gt4_p4_names | --fixed-fps 60 | RED (exit 1) | 144 | 5.4 | 0 | - | da4f449c |
| test_home_land | - | PASS | 932 | 4.3 | 0 | 7791 | da4f449c |

test_overhaul_p4_valley_world, the failing lines:
```
  [FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=186 multimeshes=28 (unranged=1 shadow_sets=0) omnis=105 (unculled=0 shadowed=0) confetti=45 trees=3928 cover=8108 undergrowth=2279 cells50=100 bare=0 least=31
PHASE4_VALLEY_SUMMARY: passed=11 failed=1 total=12
```

test_out_of_the_water, the failing lines:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
```

gt4_p4_names, the failing lines:
```
  [FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=186 multimeshes=28 (unranged=1 shadow_sets=0) omnis=105 (unculled=0 shadowed=0) confetti=45 trees=3928 cover=8108 undergrowth=2279 cells50=100 bare=0 least=31
PHASE4_VALLEY_SUMMARY: passed=11 failed=1 total=12
```
