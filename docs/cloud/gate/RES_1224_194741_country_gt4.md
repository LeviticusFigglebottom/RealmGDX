# Result 1224_194741_country_gt4 (part, 20:11 UTC, 2 to come)
- branch: claude/pc-country-ground; run on 8945d9a0, da4f449c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p4_valley_world | --fixed-fps 60 | RED (exit 1) | 129 | 5.7 | 0 | - | da4f449c |
| test_home_land_climate | - | PASS | 373 | 4.1 | 0 | 1855 | da4f449c |
| p4_valley_world_on_8945d9a0 | --fixed-fps 60 | PASS | 160 | 5.4 | 0 | - | 8945d9a0 |
| test_out_of_the_water | - | RED (exit 1) | 1111 | 3.6 | 0 | 371 | da4f449c |

test_overhaul_p4_valley_world, the failing lines:
```
  [FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=186 multimeshes=28 (unranged=1 shadow_sets=0) omnis=105 (unculled=0 shadowed=0) confetti=45 trees=3928 cover=8108 undergrowth=2279 cells50=100 bare=0 least=31
PHASE4_VALLEY_SUMMARY: passed=11 failed=1 total=12
```

test_out_of_the_water, the failing lines:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
```

To come: test_home_land, p4_valley_world_on_look-ground
