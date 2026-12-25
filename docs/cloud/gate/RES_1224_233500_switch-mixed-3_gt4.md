# Result 1224_233500_switch-mixed-3_gt4 (final)
- branch: claude/cloud-t-switch; run on 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 41 pass, 14 not green; SCRIPT ERROR 3

**Taken by GT4: test_ws3_talk, test_ws3_valley_talk_live, test_martas_room, test_health_and_minute, test_talk_face_valley, test_ws9_census_valley, test_ws9_census_hamlet, test_walk_round_live, test_vault_hero, test_vault_fight, test_vault_journey, test_arrival_view, test_no_unseen_wall, test_border_walk_1, test_border_walk_2, test_border_walk_3, test_border_walk_4, test_hub_bridge_ridden, test_m_collectors_live, test_m_caravan_road, test_m_realm_watch, test_l10n_runtime_leak_audit, test_settlement_start, test_db_boss_bodies, test_db_first_room, test_db_secret_search, test_db_loot_ten, test_db_trophy, test_db_bots, test_l10n_locale_pack_override, test_m13_sdk_scaffold_roundtrip, test_institutional_realm_hub, test_realm_enterprise_hub, test_realm_civic_martial_hub, test_realm_artisans_hub, test_realm_agrarian_hub, test_realm_court_spectacle_hub, test_pages_after_load, test_overhaul_p1_ui_detox, test_live_play_fixes_a, test_live_play_fixes_b, test_measured_ride, test_valley_life, test_valley_soak, test_gauge_depth.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

**test_ws3_talk, 17 of 19: not the switch's; the same two rows with REALM_REGION=0.** T3: the clerk now has an errand of his own to give first (the carters' guild's timber); his request line tells that one, and "I'll take it on" takes `errand_guild_timber`, while the row still looks for the board's work ("The Empty Sacks of Selomar"). It was green on c6f5dee3 (23 Dec). By the log nothing is broken for a player; the row wants the newer order. (An earlier line here said that nothing came into the journal: that was wrong.)

**test_ws9_census_valley: not the switch's, known before it:** the four counts are the same with REALM_REGION=0 (start view 66 of 35, worst heading 81 of 48, geometry 72 of 49, mesh surfaces 73 of 50).
**test_ws9_census_hamlet:** one material too many (10 of 9), as on the playtest build of 23 December (core row 365); the same with REALM_REGION=0.

**test_db_boss_bodies: no verdict on the bodies; the test's own rig is out of date, not the switch.** It lays a prepared level into `_pending` by hand (line 79: `{level, task, out, slain, steps, ctx, ready}`), and `ValleySiteDungeons.prefetch` line 299 now also asks `jobs[lv].plan` ("dropped when the place has another plan by then", cc177d311, joined with the puzzles in d5591a604). No such key: the error ends the mount, no boss stands, and the test waits for its watchdog (900 s). Cure: `plan = plan` in that dictionary (by the code, not tried). Its row with REALM_REGION=0 was left out, it would only show the same.

**test_valley_life LIFE-13 and LIFE-17: these two ARE the switch's** (red with the country, green with REALM_REGION=0; a second pair of runs follows as valley_life_run2). With the country: 3 crows, 2 animals ambling, no deer on its walk frames, no deer to start with an arrow or a cart; without: 13 crows, 15 ambling, all well. LIFE-10 is green in both (13 deer and 11 rabbits against 22 and 27). By the code it is the way the animals are laid, not that they are gone: `WildlifeHerds` places every cell of the old valley at once, but with a streamed country only the cells round the players as they go (`_stream_cells`, the `return` before the loop), and the test's player stands at (900, 900) for the 600 steps of LIFE-13. So the test wants its player near the animals, out of their sight; that a player at Belorgard meets as many as before is not shown by it (13 deer against 22 round him at the start).
**test_live_play_fixes_b ARCH: not the switch's (139 surfaces with REALM_REGION=0, 132 with the country, 120 allowed), and by the count not the scene's: the test's.** A local copy that names each mesh (row fixes_b_copy...) finds 37 `BatchedStaticMesh` under `ValleySmallDungeon/DungeonVisuals`. test_overhaul_p4_valley_world, which holds the same budget and passes over whatever stands under a hidden node, did not count them on da4f449c; this test looks only at a mesh's own `visible` (line 459). Without them 95 are left. The same `continue` for a hidden Node3D would mend the row.

**test_measured_ride: RR-dark_age IS the switch's, and it is more than a rounding: Belorgard's own roads are emptier with the country on.** The same ride, dark age, 20 km, once each way (rows measured_ride_dark_age):

| met in 20 km | with the country | REALM_REGION=0 |
|---|---|---|
| wayside, per km | 4.00 (row wants 4.0) | 5.45 |
| of these "trace" | 0 | 35 |
| deer | 11 | 34 |
| encounters of the wild | 0 | 1 |
| everything, per km | 28.6 | 30.4 |

In all six worlds of the full run the encounters stand at 0.0 a km with the country, and four of the six have less than 4.4 wayside sights a km. The traces (`WaysideModel`, kind "trace") hang on dungeon sites near the road; by the code, not tried: with the country the sites are the region's, and none is near the home roads. Camps, field work and children are more than before (27, 18, 5 against 16, 10, 1), so the roads are not dead; what is missing are the signs of something near by, and the deer (see test_valley_life above). The other five worlds are inside their bands.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ws3_talk | - | RED (exit 1) | 39 | 2.6 | 0 | - | 4d04747b |
| test_ws3_talk.REALM_REGION=0 | - | RED (exit 1) | 43 | 2.6 | 0 | - | 4d04747b |
| test_ws3_valley_talk_live | - | PASS | 103 | 3.6 | 0 | 1415 | 4d04747b |
| test_martas_room | - | PASS | 106 | 5.2 | 0 | 1414 | 4d04747b |
| test_health_and_minute | - | PASS | 267 | 4.1 | 0 | 2828 | 4d04747b |
| test_talk_face_valley | - | PASS | 82 | 3.8 | 0 | 1414 | 4d04747b |
| test_ws9_census_valley | - | RED (exit 1) | 85 | 3.7 | 0 | 1414 | 4d04747b |
| test_ws9_census_hamlet | - | RED (exit 1) | 152 | 5.6 | 0 | 1414 | 4d04747b |
| test_ws9_census_valley.REALM_REGION=0 | - | RED (exit 1) | 67 | 3.6 | 0 | 1414 | 4d04747b |
| test_ws9_census_hamlet.REALM_REGION=0 | - | RED (exit 1) | 155 | 5.7 | 0 | 1414 | 4d04747b |
| test_walk_round_live | - | PASS | 142 | 3.7 | 0 | 1424 | 4d04747b |
| test_vault_hero | - | PASS | 48 | 4.1 | 0 | - | 4d04747b |
| test_vault_fight | - | PASS | 55 | 4.1 | 0 | - | 4d04747b |
| test_vault_journey | - | PASS | 258 | 5.3 | 0 | 5412 | 4d04747b |
| test_arrival_view | - | PASS | 293 | 5.2 | 0 | - | 4d04747b |
| test_no_unseen_wall | - | PASS | 568 | 4.1 | 0 | - | 4d04747b |
| test_border_walk_1 | - | PASS | 245 | 4.0 | 0 | 1415 | 4d04747b |
| test_border_walk_2 | - | PASS | 306 | 4.0 | 0 | 1415 | 4d04747b |
| test_hub_bridge_ridden | - | PASS | 52 | 3.3 | 0 | - | 4d04747b |
| test_border_walk_4 | - | PASS | 248 | 4.0 | 0 | 1415 | 4d04747b |
| test_border_walk_3 | - | PASS | 251 | 4.0 | 0 | 1415 | 4d04747b |
| test_m_caravan_road | - | PASS | 45 | 2.7 | 0 | - | 4d04747b |
| test_m_realm_watch | - | PASS | 53 | 2.5 | 0 | - | 4d04747b |
| test_m_collectors_live | - | PASS | 134 | 3.7 | 0 | 1425 | 4d04747b |
| test_l10n_runtime_leak_audit | - | PASS | 51 | 2.5 | 0 | - | 4d04747b |
| test_l10n_locale_pack_override | - | PASS | 42 | 2.4 | 0 | - | 4d04747b |
| test_db_loot_ten | - | PASS | 73 | 2.7 | 0 | - | 4d04747b |
| test_settlement_start | - | PASS | 94 | 2.7 | 0 | - | 4d04747b |
| test_m13_sdk_scaffold_roundtrip | - | PASS | 40 | 2.5 | 0 | - | 4d04747b |
| test_institutional_realm_hub | - | PASS | 39 | 2.7 | 0 | - | 4d04747b |
| test_realm_enterprise_hub | - | PASS | 39 | 2.7 | 0 | - | 4d04747b |
| test_realm_civic_martial_hub | - | PASS | 39 | 2.7 | 0 | - | 4d04747b |
| test_realm_artisans_hub | - | PASS | 36 | 2.7 | 0 | - | 4d04747b |
| test_realm_agrarian_hub | - | PASS | 36 | 2.7 | 0 | - | 4d04747b |
| test_realm_court_spectacle_hub | - | PASS | 36 | 2.7 | 0 | - | 4d04747b |
| test_overhaul_p1_ui_detox | - | PASS | 40 | 2.6 | 0 | - | 4d04747b |
| test_db_secret_search | - | PASS | 71 | 2.9 | 0 | - | 4d04747b |
| test_db_trophy | - | PASS | 200 | 3.4 | 0 | - | 4d04747b |
| test_db_first_room | - | PASS | 805 | 3.8 | 0 | - | 4d04747b |
| test_db_boss_bodies | - | RED (exit 2) | 957 | 2.5 | 3 | - | 4d04747b |
| test_live_play_fixes_a | --fixed-fps 60 | PASS | 103 | 3.7 | 0 | 1414 | 4d04747b |
| test_pages_after_load | - | PASS | 194 | 4.1 | 0 | 1415 | 4d04747b |
| test_db_bots | - | PASS | 1109 | 3.7 | 0 | - | 4d04747b |
| test_live_play_fixes_b | - | RED (exit 1) | 110 | 5.4 | 0 | - | 4d04747b |
| test_valley_soak | - | PASS | 204 | 3.9 | 0 | 1427 | 4d04747b |
| test_valley_life | - | RED (exit 1) | 210 | 3.7 | 0 | 1426 | 4d04747b |
| test_valley_life.REALM_REGION=0 | - | PASS | 161 | 3.6 | 0 | 1414 | 4d04747b |
| test_gauge_depth | --fixed-fps 60 | PASS | 352 | 3.9 | 0 | 1414 | 4d04747b |
| valley_life_run2.REALM_REGION=0 | - | PASS | 167 | 3.6 | 0 | 1414 | 4d04747b |
| valley_life_run2 | - | RED (exit 1) | 222 | 3.7 | 0 | 1426 | 4d04747b |
| test_measured_ride | - | RED (exit 1) | 1930 | 4.5 | 0 | 9899 | 4d04747b |
| test_live_play_fixes_b.REALM_REGION=0 | - | RED (exit 1) | 64 | 5.7 | 0 | - | 4d04747b |
| measured_ride_dark_age.REALM_REGION=0 | presets=dark_age | PASS | 314 | 4.0 | 0 | 2828 | 4d04747b |
| measured_ride_dark_age | presets=dark_age | RED (exit 1) | 388 | 4.1 | 0 | 2829 | 4d04747b |
| fixes_b_copy_that_names_the_meshes | - | RED (exit 1) | 110 | 5.5 | 0 | - | 4d04747b |

test_ws3_talk, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it The Empty Sacks of Selomar
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

test_ws3_talk.REALM_REGION=0, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it The Empty Sacks of Selomar
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

test_ws9_census_valley, the failing lines:
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

test_ws9_census_hamlet, the failing lines:
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

test_ws9_census_valley.REALM_REGION=0, the failing lines:
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

test_ws9_census_hamlet.REALM_REGION=0, the failing lines:
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

test_db_boss_bodies, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid call. Nonexistent function 'boss_rec' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'boss_rec' in base 'Nil'.
FAIL watchdog
```

test_live_play_fixes_b, the failing lines:
```
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=114, mesh_surfaces=132, multimeshes=17, structures=36, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=114, mesh_surfaces=132, multimeshes=17, structures=36, floating=0)
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
```

test_valley_life, the failing lines:
```
  [FAIL] [LIFE-13] Animals amble on their walk frames between mouthfuls, birds peck, a wary rabbit sits up, and there are crows -- crows=3 ambling_now=2 frames_seen=17 missing=deer_walk_a, deer_walk_b rabbit_alert=false
  [FAIL] [LIFE-17] An arrow landing 3 m from a grazing deer sends it running; a cart passing 7 m off makes a deer look up, and it grazes again once the cart is gone; seats and tables carry world colliders -- arrow_bolts=false cart_wary=false calm_after=false colliders=16
AI_VALLEY_LIFE_SUMMARY: passed=15 failed=2 total=17
```

valley_life_run2, the failing lines:
```
  [FAIL] [LIFE-13] Animals amble on their walk frames between mouthfuls, birds peck, a wary rabbit sits up, and there are crows -- crows=3 ambling_now=2 frames_seen=17 missing=deer_walk_a, deer_walk_b rabbit_alert=false
  [FAIL] [LIFE-17] An arrow landing 3 m from a grazing deer sends it running; a cart passing 7 m off makes a deer look up, and it grazes again once the cart is gone; seats and tables carry world colliders -- arrow_bolts=false cart_wary=false calm_after=false colliders=16
AI_VALLEY_LIFE_SUMMARY: passed=15 failed=2 total=17
```

test_measured_ride, the failing lines:
```
  FAIL RR-dark_age inside the bands wayside 4.0/km < 4.0/km
```

test_live_play_fixes_b.REALM_REGION=0, the failing lines:
```
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=132, mesh_surfaces=139, multimeshes=28, structures=35, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=132, mesh_surfaces=139, multimeshes=28, structures=35, floating=0)
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
```

measured_ride_dark_age, the failing lines:
```
  FAIL RR-dark_age inside the bands wayside 4.0/km < 4.0/km
```

fixes_b_copy_that_names_the_meshes, the failing lines:
```
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=114, mesh_surfaces=132, multimeshes=17, structures=36, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=114, mesh_surfaces=132, multimeshes=17, structures=36, floating=0)
LIVE_PLAY_FIXES_B_SUMMARY: passed=9 failed=1 total=10
```
