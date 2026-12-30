# Result 1230_idle_z-r29-full_gt10 (complete, by GT10)
- branch: claude/cloud-z-r29 @ 29fac0fe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **37 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 14

1 name(s) not on the commit asked, not run.

**Nobody asked for this; any request goes before it.** What the profile `full` has beyond `core` (420 suites), on the newest claude/cloud-z-r29 of 05:50 UTC: GT14 goes from the front, GT13 from the end, GT8 has the middle, GT10 goes on after GT8's from row 235. A red runs once more, then on 86ae59887d.

**Taken by GT10, 05:49 UTC:** test_player_words, test_polder_dykes_integrated, test_post_m14_world_systems, test_post_roads_integrated, test_presenter, test_press_every_button, test_projectile_aim, test_quest_slice, test_quest_sync_place, test_quests_integrated, test_quick_save_behind_play, test_quickload_lets_go, test_r104_materials, test_realm_agrarian_hub, test_realm_artisans_hub, test_realm_civic_martial_hub, test_realm_court_spectacle_hub, test_realm_enterprise_hub, test_region_callers, test_region_close, test_region_entrances, test_region_far, test_region_landforms, test_region_lands, test_region_lay, test_region_line, test_region_places, test_region_readers, test_region_ride, test_region_safety, test_region_sites, test_region_stream_cost, test_region_sweep, test_region_switch, test_region_switch_released, test_region_valley_build, test_register_ops_order, test_relaxed_no_cost, test_riding_growers, test_ripples_headless.
- **test_quest_sync_place: OLD.** The same 2 red line(s) on 86ae59887d: `FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])`
- **test_region_places: OLD.** The same 2 red line(s) on 86ae59887d: `FAIL P4 the map page holds them to draw`
- **test_riding_growers RG1, RG2: no verdict, by chance on a box of 4 cores.** The suite is not on 86ae59887d. GT8 found RG2 to come and go here and its planted fault not to bite (RES_1229_153950_perf-horse_gt8). RG1 "1 at once of 4 kinds, all there after 0.4 s": the four were made so fast that they were never at work together.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_player_words | 29fac0fe | pass | 118 | 4.7 | 0 |
| test_polder_dykes_integrated | 29fac0fe | pass | 56 | 3.2 | 0 |
| test_post_m14_world_systems | 29fac0fe | pass | 40 | 3.3 | 0 |
| test_post_roads_integrated | 29fac0fe | pass | 54 | 3.4 | 0 |
| test_presenter | 29fac0fe | pass | 36 | 3.2 | 0 |
| test_press_every_button | 29fac0fe | pass | 261 | 5.4 | 0 |
| test_projectile_aim | 29fac0fe | pass | 38 | 3.2 | 0 |
| test_quest_slice | 29fac0fe | pass | 50 | 3.1 | 0 |
| test_quest_sync_place | 29fac0fe | **FAIL** rc=1 | 36 | 3.1 | 0 |
| test_quests_integrated | 29fac0fe | pass | 58 | 3.2 | 0 |
| test_quick_save_behind_play | 29fac0fe | pass | 461 | 8.9 | 0 |
| test_quickload_lets_go | 29fac0fe | pass | 235 | 4.9 | 0 |
| test_r104_materials | 29fac0fe | pass | 34 | 3.2 | 0 |
| test_realm_agrarian_hub | 29fac0fe | pass | 32 | 3.3 | 0 |
| test_realm_artisans_hub | 29fac0fe | pass | 36 | 3.3 | 0 |
| test_realm_civic_martial_hub | 29fac0fe | pass | 36 | 3.3 | 0 |
| test_realm_court_spectacle_hub | 29fac0fe | pass | 34 | 3.3 | 0 |
| test_realm_enterprise_hub | 29fac0fe | pass | 36 | 3.3 | 0 |
| test_region_callers | 29fac0fe | pass | 112 | 4.1 | 0 |
| test_region_close | 29fac0fe | pass | 491 | 6.3 | 0 |
| test_region_entrances | 29fac0fe | pass | 509 | 6.3 | 0 |
| test_region_far | 29fac0fe | pass | 269 | 6.0 | 0 |
| test_region_landforms | 29fac0fe | pass | 90 | 4.0 | 0 |
| test_region_lands | 29fac0fe | pass | 126 | 3.2 | 0 |
| test_region_lay | 29fac0fe | pass | 80 | 3.2 | 0 |
| test_region_line | 29fac0fe | pass | 848 | 8.9 | 0 |
| test_region_places | 29fac0fe | **FAIL** rc=1 | 176 | 5.3 | 0 |
| test_region_readers | 29fac0fe | pass | 108 | 4.2 | 0 |
| test_region_ride | 29fac0fe | pass | 185 | 5.0 | 0 |
| test_region_safety | 29fac0fe | pass | 303 | 5.0 | 0 |
| test_region_sites | 29fac0fe | pass | 140 | 4.4 | 0 |
| test_region_stream_cost | 29fac0fe | pass | 285 | 6.6 | 0 |
| test_region_sweep | 29fac0fe | pass | 692 | 4.5 | 0 |
| test_region_switch | 29fac0fe | pass | 172 | 4.9 | 0 |
| test_region_switch_released | 29fac0fe | pass | 243 | 4.9 | 0 |
| test_region_valley_build | 29fac0fe | pass | 168 | 6.4 | 0 |
| test_register_ops_order | 29fac0fe | pass | 38 | 3.2 | 0 |
| test_relaxed_no_cost | 29fac0fe | pass | 42 | 3.4 | 0 |
| test_riding_growers | 29fac0fe | **FAIL** rc=1 | 118 | 4.6 | 0 |
| test_ripples_headless | 29fac0fe | pass | 2 | 0.0 | 0 |
| test_quest_sync_place (once more) | 29fac0fe | **FAIL** rc=1 | 36 | 3.1 | 0 |
| test_quest_sync_place (base) | 86ae5988 | **FAIL** rc=1 | 36 | 3.3 | 0 |
| test_region_places (once more) | 29fac0fe | **FAIL** rc=1 | 185 | 5.3 | 0 |
| test_region_places (base) | 86ae5988 | **FAIL** rc=1 | 146 | 4.9 | 0 |
| test_riding_growers (once more) | 29fac0fe | **FAIL** rc=1 | 122 | 4.5 | 0 |
| test_riding_growers (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |

**test_quest_sync_place** @ 29fac0fe (rc=1, 36 s)
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

**test_region_places** @ 29fac0fe (rc=1, 176 s)
```
FAIL P4 the map page holds them to draw
REGION PLACES: FAILED (30 passed, 1 failed)
```

**test_riding_growers** @ 29fac0fe (rc=1, 118 s)
```
FAIL RG1 near him, while he rides  [1 at once of 4 kinds, all there after 0.4 s: true]
FAIL RG2 what lies ahead, while he rides  [at most 4 at once, 10 kinds in 12 s]
SUMMARY 2 FAILED
```

**test_quest_sync_place (once more)** @ 29fac0fe (rc=1, 36 s)
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

**test_quest_sync_place (base)** @ 86ae5988 (rc=1, 36 s)
```
FAIL Q4 and so is the journal: 12 quests taken in 12 places, 0 of them over while he was gone ([])
QUEST SYNC PLACE: 1 FAILED
```

**test_region_places (once more)** @ 29fac0fe (rc=1, 185 s)
```
FAIL P4 the map page holds them to draw
REGION PLACES: FAILED (30 passed, 1 failed)
```

**test_region_places (base)** @ 86ae5988 (rc=1, 146 s)
```
FAIL P4 the map page holds them to draw
REGION PLACES: FAILED (30 passed, 1 failed)
```

**test_riding_growers (once more)** @ 29fac0fe (rc=1, 122 s)
```
FAIL RG1 near him, while he rides  [1 at once of 4 kinds, all there after 0.4 s: true]
FAIL RG2 what lies ahead, while he rides  [at most 4 at once, 3 kinds in 12 s]
SUMMARY 2 FAILED
```

**test_riding_growers (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```
