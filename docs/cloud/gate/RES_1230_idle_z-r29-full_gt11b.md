# Result 1230_idle_z-r29-full_gt11b (whole, 08:10 UTC, by GT11's second session)
- branch: claude/cloud-z-r29 @ 8622dc8d71; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **39 pass, 12 not**; SCRIPT ERROR lines, all runs: 2

Nobody asked for this; any request goes before it. Of what the profile full has beyond core (420 suites): rows 150 to 194 by the alphabet, up to where GT8 begins. Rows 96 to 149 are free, and those after GT10's last (test_ripples_headless) up to GT13's. A red runs once more alone, then on 6cde8006 or 86ae5988.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_land_of | 8622dc8d71 | pass | 40 | 3.1 | 0 | 0 | 2 |
| test_lands_asked | 8622dc8d71 | pass | 33 | 3.1 | 0 | 1 | 2 |
| test_leap_out | 8622dc8d71 | pass | 136 | 3.1 | 0 | 0 | 2 |
| test_libraries_press_integrated | 8622dc8d71 | pass | 45 | 3.2 | 0 | 0 | 2 |
| test_m12_craft_civic_integrated | 8622dc8d71 | pass | 360 | 3.1 | 0 | 0 | 2 |
| test_live_play_fixes_a | 8622dc8d71 | pass | 107 | 4.2 | 0 | 2 | 2 |
| test_lockpick_trap_stealth_integrated | 8622dc8d71 | pass | 31 | 3.1 | 0 | 1 | 2 |
| test_luthiers_pipe_organs_integrated | 8622dc8d71 | pass | 54 | 3.2 | 0 | 0 | 2 |
| test_m11_livelihoods_integrated | 8622dc8d71 | pass | 36 | 3.1 | 0 | 0 | 2 |
| test_m12_hub_world_ripples_e2e | 8622dc8d71 | pass | 45 | 3.2 | 0 | 1 | 2 |
| test_m12_grand_sacred_integrated | 8622dc8d71 | pass | 276 | 3.2 | 0 | 0 | 2 |
| test_m12_landplan_integrated | 8622dc8d71 | pass | 80 | 3.1 | 0 | 0 | 2 |
| test_m13_depth_integrated | 8622dc8d71 | pass | 42 | 3.1 | 0 | 0 | 2 |
| test_m14_ship_quality | 8622dc8d71 | RED | 37 | 3.1 | 0 | 1 | 2 |
| test_m14_ship_quality (run 2, beside 1) | 8622dc8d71 | RED | 40 | 3.1 | 0 | 1 | 1 |
| test_m4_structures_in_game | 8622dc8d71 | pass | 136 | 3.1 | 0 | 0 | 2 |
| test_m4_surfaces_and_dungeon | 8622dc8d71 | pass | 117 | 3.5 | 0 | 0 | 2 |
| test_m5_dungeons_integrated | 8622dc8d71 | pass | 112 | 3.5 | 0 | 0 | 2 |
| test_m5_structures_integrated | 8622dc8d71 | RED | 220 | 3.1 | 0 | 0 | 2 |
| test_m6_integrated | 8622dc8d71 | pass | 37 | 3.1 | 0 | 1 | 2 |
| test_m7_progression_integrated | 8622dc8d71 | pass | 35 | 3.2 | 0 | 0 | 2 |
| test_m7_screens | 8622dc8d71 | pass | 41 | 3.1 | 0 | 0 | 2 |
| test_m9_magic_combat_integrated | 8622dc8d71 | RED | 52 | 3.1 | 1 | 1 | 2 |
| test_m2_ux_and_knobs | 8622dc8d71 | pass | 176 | 5.7 | 0 | 0 | 2 |
| test_m7_craft_crime_integrated | 8622dc8d71 | pass | 35 | 3.2 | 0 | 0 | 2 |
| test_maritime_shipping_integrated | 8622dc8d71 | pass | 70 | 3.1 | 0 | 0 | 2 |
| test_m7_structures_integrated | 8622dc8d71 | RED | 313 | 3.2 | 0 | 0 | 2 |
| test_m8_city_structures_integrated | 8622dc8d71 | pass | 310 | 3.1 | 0 | 0 | 2 |
| test_launcher | 8622dc8d71 | pass | 190 | 6.2 | 0 | 15 | 1 |
| test_live_play_fixes_b | 8622dc8d71 | RED | 91 | 5.9 | 0 | 1 | 1 |
| test_live_play_fixes_b (run 2, beside 1) | 8622dc8d71 | RED | 101 | 6.0 | 0 | 1 | 1 |
| test_living_valley_integrated | 8622dc8d71 | pass | 237 | 4.8 | 0 | 1 | 1 |
| test_m8_integrated | 8622dc8d71 | pass | 34 | 3.1 | 0 | 0 | 2 |
| test_m_battle_live | 8622dc8d71 | pass | 151 | 4.4 | 0 | 0 | 2 |
| test_m_council_save | 8622dc8d71 | pass | 36 | 3.2 | 0 | 0 | 2 |
| test_m8_town_structures_integrated | 8622dc8d71 | pass | 248 | 3.1 | 0 | 0 | 2 |
| test_m_manor_live | 8622dc8d71 | pass | 39 | 3.0 | 0 | 0 | 2 |
| test_map_rim | 8622dc8d71 | pass | 39 | 3.1 | 0 | 0 | 2 |
| test_m_deeds_live | 8622dc8d71 | pass | 118 | 4.3 | 0 | 2 | 2 |
| test_m14_ship_quality~on86ae5988 | 86ae59887d | RED | 41 | 3.1 | 0 | 1 | 2 |
| test_m_economy_live | 8622dc8d71 | pass | 109 | 4.2 | 0 | 0 | 2 |
| test_m_p5_day_slices | 8622dc8d71 | pass | 36 | 3.0 | 0 | 0 | 2 |
| test_m_rank_verbs_live | 8622dc8d71 | pass | 37 | 3.2 | 0 | 0 | 2 |
| test_m5_structures_integrated~on86ae5988 | 86ae59887d | RED | 219 | 3.2 | 0 | 0 | 2 |
| test_m_realm_watch_valley | 8622dc8d71 | pass | 109 | 4.1 | 0 | 1 | 2 |
| test_m_warband_live | 8622dc8d71 | pass | 143 | 4.4 | 0 | 0 | 2 |
| test_manor_estates_integrated | 8622dc8d71 | pass | 46 | 3.2 | 0 | 0 | 2 |
| test_market_auctions_integrated | 8622dc8d71 | pass | 48 | 3.2 | 0 | 0 | 2 |
| test_m7_structures_integrated~on86ae5988 | 86ae59887d | RED | 271 | 3.3 | 0 | 0 | 2 |
| test_m9_magic_combat_integrated~on86ae5988 | 86ae59887d | RED | 49 | 3.2 | 1 | 1 | 2 |
| test_measured_ride | 8622dc8d71 | RED | 1437 | 5.4 | 0 | 1 | 2 |
| test_live_play_fixes_b~on86ae5988 | 86ae59887d | RED | 91 | 5.9 | 0 | 1 | 1 |
| test_measured_ride~on86ae5988 | 86ae59887d | RED | 1389 | 5.5 | 0 | 1 | 1 |

### test_m14_ship_quality, run 1: RED (exit 1)
```
FAIL [a11y.gamepad_menu_13_of_13]
--- last lines
FAIL [a11y.gamepad_menu_13_of_13]
MIN_SPEC_SUMMARY: chron=0.01ms/d vox_mesh=10.62ms vox_col=2.62ms sched1280=0.49ms skins13=45.4ms foley_avg=16.1ms orphans=0 rids=0
M14_SHIP_QUALITY_DIGEST: 376680573778963ea590e2e1509f1811c7abc313fb50eb662a32b5ac18295943
M14_SHIP_QUALITY_TESTS: passed=234 failed=1 master_digest=376680573778963ea590e2e1509f1811c7abc313fb50eb662a32b5ac18295943
```

### test_m14_ship_quality, run 2: RED (exit 1)
```
FAIL [a11y.gamepad_menu_13_of_13]
--- last lines
FAIL [a11y.gamepad_menu_13_of_13]
MIN_SPEC_SUMMARY: chron=0.03ms/d vox_mesh=14.87ms vox_col=3.82ms sched1280=0.83ms skins13=51.5ms foley_avg=17.0ms orphans=0 rids=0
M14_SHIP_QUALITY_DIGEST: 376680573778963ea590e2e1509f1811c7abc313fb50eb662a32b5ac18295943
M14_SHIP_QUALITY_TESTS: passed=234 failed=1 master_digest=376680573778963ea590e2e1509f1811c7abc313fb50eb662a32b5ac18295943
```

### test_m5_structures_integrated, run 1: RED (exit 1)
```
[FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (186816 ms) -> FAIL ===
--- last lines
  [PASS] S6: M4BiomeData static cache isolated from caller mutation — fresh_timber=oak
  [PASS] S6 Static Lint: 0 singletons, 0 unseeded RNG & 0 var_to_bytes across 3 M5 structure scripts — 0 hits
DETERMINISTIC_DIGEST=509122be2ebacf8e40bb18264dfb058491c0e95a2db2ad5006674ee59854fb20
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (186816 ms) -> FAIL ===
```

### test_m9_magic_combat_integrated, run 1: RED (exit 134)
```
SCRIPT ERROR: Attempted to free a locked object (calling or emitting).
at: _gate_g4_directional_combat_commands_audio (res://magic/tests/test_m9_magic_combat_integrated.gd:399)
--- last lines
WARNING: 128 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
corrupted size vs. prev_size
x: line 1: 23566 Aborted                 "$@"
```

### test_m7_structures_integrated, run 1: RED (exit 1)
```
[FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (272424 ms) -> FAIL ===
--- last lines
  [PASS] M6: Adversarial edge cases (null volume, bad JSON fields, extreme seeds, degenerate lot_size) — ok=true
  [PASS] M6 Static Lint: 0 singletons, 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 to_dict/from_dict across 5 M7 scripts — 0 hits
DETERMINISTIC_DIGEST=c5201951c68e99dab7f1b8c8a0976b98094041759fa39aadf7fa2c1bea28a725
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (272424 ms) -> FAIL ===
```

### test_live_play_fixes_b, run 1: RED (exit 1)
```
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
--- last lines
==========================================================================
LIVE_PLAY_FIXES_B_DIGEST=09d90105b585b860fff3afe10d9691351e080cb0e87c7355bc4b48e78f684373
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

### test_live_play_fixes_b, run 2: RED (exit 1)
```
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
--- last lines
==========================================================================
LIVE_PLAY_FIXES_B_DIGEST=09d90105b585b860fff3afe10d9691351e080cb0e87c7355bc4b48e78f684373
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

### test_m14_ship_quality~on86ae5988, run 1: RED (exit 1)
```
FAIL [a11y.gamepad_menu_13_of_13]
--- last lines
FAIL [a11y.gamepad_menu_13_of_13]
MIN_SPEC_SUMMARY: chron=0.01ms/d vox_mesh=10.20ms vox_col=2.74ms sched1280=0.49ms skins13=46.3ms foley_avg=15.7ms orphans=0 rids=0
M14_SHIP_QUALITY_DIGEST: fa1fbc819970f7fff810a3f1df50c0986c3bf31fb5c12b28707fd07325c19b58
M14_SHIP_QUALITY_TESTS: passed=234 failed=1 master_digest=fa1fbc819970f7fff810a3f1df50c0986c3bf31fb5c12b28707fd07325c19b58
```

### test_m5_structures_integrated~on86ae5988, run 1: RED (exit 1)
```
[FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (186308 ms) -> FAIL ===
--- last lines
  [PASS] S6: M4BiomeData static cache isolated from caller mutation — fresh_timber=oak
  [PASS] S6 Static Lint: 0 singletons, 0 unseeded RNG & 0 var_to_bytes across 3 M5 structure scripts — 0 hits
DETERMINISTIC_DIGEST=509122be2ebacf8e40bb18264dfb058491c0e95a2db2ad5006674ee59854fb20
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (186308 ms) -> FAIL ===
```

### test_m7_structures_integrated~on86ae5988, run 1: RED (exit 1)
```
[FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (235446 ms) -> FAIL ===
--- last lines
  [PASS] M6: Adversarial edge cases (null volume, bad JSON fields, extreme seeds, degenerate lot_size) — ok=true
  [PASS] M6 Static Lint: 0 singletons, 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 to_dict/from_dict across 5 M7 scripts — 0 hits
DETERMINISTIC_DIGEST=c5201951c68e99dab7f1b8c8a0976b98094041759fa39aadf7fa2c1bea28a725
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (235446 ms) -> FAIL ===
```

### test_m9_magic_combat_integrated~on86ae5988, run 1: RED (exit 134)
```
SCRIPT ERROR: Attempted to free a locked object (calling or emitting).
at: _gate_g4_directional_combat_commands_audio (res://magic/tests/test_m9_magic_combat_integrated.gd:399)
--- last lines
WARNING: 1537 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
corrupted size vs. prev_size
x: line 1: 12332 Aborted                 "$@"
```

### test_measured_ride, run 1: RED (exit 1)
```
FAIL RR-daggerfall_classic inside the bands wayside 3.4/km < 4.0/km
--- last lines
  PASS RF1 planted fault: a dead road fails the bands met_per_km 3.5 < 12.0 (an empty road); road 0.0/km < 6.0/km; wayside 0.0/km < 4.0/km; road kinds 0 < 6 (the same few walkers); kinds 1 < 8; evenness 0.00 < 0.45 (monotonous); longest empty stretch 1123 m > 250 m
== test_measured_ride: 16 passed, 1 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_live_play_fixes_b~on86ae5988, run 1: RED (exit 1)
```
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
[FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=115, mesh_surfaces=133, multimeshes=17, structures=36, floating=0)
--- last lines
==========================================================================
LIVE_PLAY_FIXES_B_DIGEST=09d90105b585b860fff3afe10d9691351e080cb0e87c7355bc4b48e78f684373
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

### test_measured_ride~on86ae5988, run 1: RED (exit 1)
```
FAIL RR-daggerfall_classic inside the bands wayside 3.4/km < 4.0/km
--- last lines
  PASS RF1 planted fault: a dead road fails the bands met_per_km 3.5 < 12.0 (an empty road); road 0.0/km < 6.0/km; wayside 0.0/km < 4.0/km; road kinds 0 < 6 (the same few walkers); kinds 1 < 8; evenness 0.00 < 0.45 (monotonous); longest empty stretch 1123 m > 250 m
== test_measured_ride: 16 passed, 1 failed
WARNING: 9899 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**No new red: all six are old, letter for letter the same on 86ae59887d, the build the owner has.** They were not repeated alone where the base shows the same row.
- test_m5_structures_integrated S6 and test_m7_structures_integrated M6: the TESTS are behind. They want the numbers 0 to 10 of a culture to give hearthfolk always; M4BiomeData.resolve_culture_id now asks CultureRegistry for the number's own culture. The rest of the row (culture_map, seeds, gore) reads right.
- test_m9_magic_combat_integrated: every check passes; one SCRIPT ERROR in the test's own clearing up (line 399, bank.free() while the bank is still calling).
- test_m14_ship_quality: the row wants "13/13" menu actions with a button of their own, a fixed number.
- test_live_play_fixes_b ARCH: 133 mesh surfaces in Belorgard where 120 are allowed; the owner's build shows the same numbers.
- test_measured_ride: riding by the ways of daggerfall_classic he meets 3.4 wayside things a kilometre, 4.0 are wanted. It measures the world, so it was not repeated alone; 86ae5988 shows the same 3.4.
