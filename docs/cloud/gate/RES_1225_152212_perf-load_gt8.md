# Result 1225_152212_perf-load_gt8 (final, 15:53 UTC, by GT8)
- branch: claude/prod-perf-load-old@62de8ffc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| 1.old1 | PASS | 0 | 87 | 0 | 1 |
| 2.new1 | PASS | 0 | 121 | 0 | 1 |
| 3.room1 | PASS | 0 | 121 | 0 | 1 |
| 4.old2 | PASS | 0 | 79 | 0 | 1 |
| 5.new2 | PASS | 0 | 121 | 0 | 1 |
| 6.room2 | PASS | 0 | 118 | 0 | 1 |

**1.old1** (rc=0, 87 s)
```
```

**2.new1** (rc=0, 121 s)
```
```

**3.room1** (rc=0, 121 s)
```
```

**4.old2** (rc=0, 79 s)
```
```

**5.new2** (rc=0, 121 s)
```
```

**6.room2** (rc=0, 118 s)
```
```

**Taken by GT8, 15:24 UTC: the six runs of the note, one after the other with everything else held still.** What is not named here is not mine.

**In short: old 42.0 and 36.1 s, new 73.8 and 72.6 s, room 73.2 and 71.2 s until the valley's scene is there. The 32 to 35 s lie in one stage of `new`, `overworld_and_nav_boxes`; in `room` they lie in `prepare_field` instead.**

| ms | old 1 | old 2 | new 1 | new 2 | room 1 | room 2 |
|---|---|---|---|---|---|---|
| LN TOTAL | 41955 | 36076 | 73755 | 72561 | 73216 | 71196 |
| VALLEY world_build | 21327 | 15388 | 50024 | 50289 | 50159 | 49036 |
| STAGES overworld_and_nav_boxes | 6714 | 6647 | 41939 | 41800 | 8362 | 8099 |
| STAGES prepare_field | 6156 | 6777 | 7403 | 7852 | 41062 | 40239 |
| STAGES environment_lighting_dungeon | 8276 | 1799 | 498 | 461 | 532 | 514 |
| LN dungeon.prefetch_wait | 7778 | 1206 | 0 | 0 | 0 | 0 |
| LN region.sites | - | - | 4324 | 3910 | 4232 | 4199 |

Caches: only the two `room` runs left built files in their fresh folder (`voxel_field_77efe620….bin` and at least 17 `craft_….bin`, 4.5 MB); after old and new it held no .bin at all (28 kB). Why the times lie where they lie I have not looked into.

**All six runs whole, one after the other on one box, nothing beside them, every run with a folder of its own.** One heading each; all lines that begin with LN, LOADING_CARD, INN_TILES_CARD and region settlement. SCRIPT ERROR lines: 0.

### old1 (rc=0 secs=87)
```
region settlement hamlet_1 "Belabrook" at (-20, 680): timber, green round timber_yard, 71 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Evebrook" at (-180, -600): fish, street round well_square, 121 buildings, fjordfolk, witchwood
region settlement hamlet_3 "Beloias" at (-480, -220): grain, cross round green, 13 buildings, fjordfolk, mixed_forest
LN TOTAL 41955 ms, the valley's scene there after 41955 ms
LN PLACES 19
LN STAGES {"environment_lighting_dungeon":8276,"ground_table_anchors":36,"hashes":1,"lights_matter_sim":2,"overworld_and_nav_boxes":6714,"ow_dressing_ms":4571,"prepare_field":6156,"terrain_collision":115,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":8,"audio_stack":363,"autosave_hud_pause":863,"binds_ai_stack":1940,"combat_stack":209,"economy_weather_quality":2400,"hub_stations_encounters_sites":40,"input_prefs_session_boot":9888,"living_clock":210,"player":34,"world_build":21327}
LN     9770 ms  session.boot
LN     8270 ms  world.embedded_dungeon
LN     7778 ms  dungeon.prefetch_wait
LN     1630 ms  flora.scan
LN     1406 ms  flora.home_kinds
LN      719 ms  hud.orchestrator_bind
LN      419 ms  prepare.terrain_grid
LN      310 ms  homestead.plot
LN      297 ms  prepare.voxel_field
LN      271 ms  dungeon.chunks_merge
LN      254 ms  economy.mounts
LN      222 ms  prepare.craft_job_start
LN      196 ms  flora.collision
LN      178 ms  dungeon.bestiary
LN      155 ms  mounts.rails
LN      111 ms  economy.grounded_props
LN      102 ms  hud.orchestrator_built
LN       88 ms  prepare.site_plan
LN       86 ms  mounts.stable
LN       53 ms  mounts.stable_place
LN       44 ms  overworld.flora_bank
LN       38 ms  dungeon.water_lights
LN       36 ms  world.ground_table
LN       32 ms  mounts.stable_body
LN       18 ms  hud.valley_hud
LN       16 ms  hud.pause_menu
LN       12 ms  prepare.landmarks_voxel
LN        7 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        0 ms  world.nav_footprints
LN        0 ms  prepare.landmarks_design
LN        0 ms  world.anchors_structures
LN        0 ms  mounts.master
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  site_plans.waited
```

### new1 (rc=0 secs=121)
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 73755 ms, the valley's scene there after 73755 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":498,"ground_table_anchors":34,"hashes":1,"lights_matter_sim":2,"overworld_and_nav_boxes":41939,"ow_dressing_ms":4485,"prepare_field":7403,"terrain_collision":120,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":7,"audio_stack":286,"autosave_hud_pause":843,"binds_ai_stack":1977,"combat_stack":257,"economy_weather_quality":2446,"hub_stations_encounters_sites":43,"input_prefs_session_boot":10308,"living_clock":217,"player":35,"world_build":50024}
LN    10194 ms  session.boot
LN     4324 ms  region.sites
LN     1494 ms  flora.scan
LN     1492 ms  flora.home_kinds
LN      601 ms  hud.orchestrator_bind
LN      493 ms  world.embedded_dungeon
LN      432 ms  prepare.terrain_grid
LN      360 ms  homestead.plot
LN      301 ms  economy.mounts
LN      282 ms  dungeon.chunks_merge
LN      249 ms  prepare.craft_job_start
LN      209 ms  flora.collision
LN      202 ms  prepare.voxel_field
LN      184 ms  mounts.rails
LN      162 ms  dungeon.bestiary
LN      141 ms  economy.grounded_props
LN      110 ms  mounts.stable
LN      100 ms  hud.orchestrator_built
LN       90 ms  prepare.site_plan
LN       77 ms  mounts.stable_place
LN       53 ms  region.river
LN       47 ms  hud.page_inventory
LN       46 ms  overworld.flora_bank
LN       45 ms  region.roads
LN       43 ms  economy.earth
LN       42 ms  dungeon.water_lights
LN       34 ms  world.ground_table
LN       33 ms  hud.page_journal
LN       32 ms  mounts.stable_body
LN       30 ms  region.lakes
LN       28 ms  region.foot
LN       20 ms  hud.page_map
LN       20 ms  region.rim
LN       18 ms  hud.valley_hud
LN       15 ms  hud.pause_menu
LN       14 ms  prepare.landmarks_voxel
LN        7 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        2 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  mounts.master
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  economy.apply_restored
LN        0 ms  dungeon.prefetch_wait
LN        0 ms  world.lighting
```

### room1 (rc=0 secs=121)
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 73216 ms, the valley's scene there after 73216 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":532,"ground_table_anchors":34,"hashes":2,"lights_matter_sim":2,"overworld_and_nav_boxes":8362,"ow_dressing_ms":4027,"prepare_field":41062,"terrain_collision":138,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":7,"audio_stack":80,"autosave_hud_pause":1094,"binds_ai_stack":2151,"combat_stack":214,"economy_weather_quality":2206,"hub_stations_encounters_sites":41,"input_prefs_session_boot":9849,"living_clock":205,"player":33,"world_build":50159}
LN    34326 ms  prepare.voxel_field
LN     9724 ms  session.boot
LN     4232 ms  region.sites
LN     1466 ms  flora.home_kinds
LN     1253 ms  flora.scan
LN      801 ms  hud.orchestrator_bind
LN      526 ms  world.embedded_dungeon
LN      434 ms  prepare.terrain_grid
LN      296 ms  dungeon.chunks_merge
LN      282 ms  economy.mounts
LN      280 ms  prepare.craft_job_start
LN      270 ms  homestead.plot
LN      203 ms  flora.collision
LN      183 ms  dungeon.bestiary
LN      178 ms  mounts.rails
LN      154 ms  economy.grounded_props
LN      148 ms  hud.orchestrator_built
LN       97 ms  mounts.stable
LN       86 ms  prepare.site_plan
LN       69 ms  mounts.stable_place
LN       61 ms  economy.earth
LN       48 ms  hud.page_inventory
LN       45 ms  overworld.flora_bank
LN       42 ms  dungeon.water_lights
LN       34 ms  world.ground_table
LN       33 ms  hud.page_journal
LN       27 ms  mounts.stable_body
LN       24 ms  region.foot
LN       21 ms  region.river
LN       21 ms  hud.page_map
LN       20 ms  region.roads
LN       20 ms  region.rim
LN       19 ms  hud.valley_hud
LN       16 ms  hud.pause_menu
LN       14 ms  region.lakes
LN       10 ms  prepare.landmarks_voxel
LN        7 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  mounts.master
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

### old2 (rc=0 secs=79)
```
region settlement hamlet_1 "Belabrook" at (-20, 680): timber, green round timber_yard, 71 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Evebrook" at (-180, -600): fish, street round well_square, 121 buildings, fjordfolk, witchwood
region settlement hamlet_3 "Beloias" at (-480, -220): grain, cross round green, 13 buildings, fjordfolk, mixed_forest
LN TOTAL 36076 ms, the valley's scene there after 36076 ms
LN PLACES 19
LN STAGES {"environment_lighting_dungeon":1799,"ground_table_anchors":31,"hashes":2,"lights_matter_sim":2,"overworld_and_nav_boxes":6647,"ow_dressing_ms":4432,"prepare_field":6777,"terrain_collision":105,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":7,"audio_stack":78,"autosave_hud_pause":705,"binds_ai_stack":2098,"combat_stack":202,"economy_weather_quality":2498,"hub_stations_encounters_sites":45,"input_prefs_session_boot":9920,"living_clock":206,"player":31,"world_build":15388}
LN     9819 ms  session.boot
LN     1792 ms  world.embedded_dungeon
LN     1433 ms  flora.scan
LN     1400 ms  flora.home_kinds
LN     1206 ms  dungeon.prefetch_wait
LN      576 ms  hud.orchestrator_bind
LN      470 ms  prepare.terrain_grid
LN      322 ms  dungeon.chunks_merge
LN      308 ms  prepare.voxel_field
LN      278 ms  homestead.plot
LN      244 ms  economy.mounts
LN      218 ms  flora.collision
LN      214 ms  dungeon.bestiary
LN      213 ms  prepare.craft_job_start
LN      158 ms  economy.grounded_props
LN      141 ms  mounts.rails
LN       92 ms  hud.orchestrator_built
LN       91 ms  mounts.stable
LN       83 ms  prepare.site_plan
LN       59 ms  mounts.stable_place
LN       46 ms  overworld.flora_bank
LN       44 ms  dungeon.water_lights
LN       31 ms  world.ground_table
LN       31 ms  mounts.stable_body
LN       25 ms  prepare.landmarks_voxel
LN       16 ms  hud.valley_hud
LN       14 ms  hud.pause_menu
LN        7 ms  world.environment
LN        6 ms  hud.spell_refresh
LN        4 ms  mounts.horses
LN        2 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        0 ms  world.nav_footprints
LN        0 ms  prepare.landmarks_design
LN        0 ms  mounts.master
LN        0 ms  world.anchors_structures
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  site_plans.waited
```

### new2 (rc=0 secs=121)
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 72561 ms, the valley's scene there after 72561 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":461,"ground_table_anchors":34,"hashes":1,"lights_matter_sim":2,"overworld_and_nav_boxes":41800,"ow_dressing_ms":5275,"prepare_field":7852,"terrain_collision":113,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":7,"audio_stack":66,"autosave_hud_pause":899,"binds_ai_stack":1857,"combat_stack":183,"economy_weather_quality":2075,"hub_stations_encounters_sites":35,"input_prefs_session_boot":9839,"living_clock":195,"player":40,"world_build":50289}
LN     9736 ms  session.boot
LN     3910 ms  region.sites
LN     1892 ms  flora.scan
LN     1762 ms  flora.home_kinds
LN      659 ms  hud.orchestrator_bind
LN      455 ms  world.embedded_dungeon
LN      410 ms  prepare.terrain_grid
LN      288 ms  prepare.voxel_field
LN      285 ms  homestead.plot
LN      278 ms  flora.collision
LN      255 ms  dungeon.chunks_merge
LN      237 ms  prepare.craft_job_start
LN      236 ms  economy.mounts
LN      159 ms  dungeon.bestiary
LN      144 ms  mounts.rails
LN      132 ms  economy.grounded_props
LN      102 ms  hud.orchestrator_built
LN       87 ms  mounts.stable
LN       81 ms  prepare.site_plan
LN       60 ms  overworld.flora_bank
LN       59 ms  mounts.stable_place
LN       48 ms  hud.page_inventory
LN       45 ms  economy.earth
LN       35 ms  dungeon.water_lights
LN       34 ms  world.ground_table
LN       30 ms  hud.page_journal
LN       27 ms  mounts.stable_body
LN       27 ms  region.foot
LN       24 ms  region.river
LN       23 ms  region.roads
LN       21 ms  hud.page_map
LN       20 ms  region.rim
LN       18 ms  prepare.landmarks_voxel
LN       18 ms  hud.valley_hud
LN       17 ms  region.lakes
LN       15 ms  hud.pause_menu
LN        7 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        3 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  mounts.master
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

### room2 (rc=0 secs=118)
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 71196 ms, the valley's scene there after 71196 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":514,"ground_table_anchors":36,"hashes":1,"lights_matter_sim":2,"overworld_and_nav_boxes":8099,"ow_dressing_ms":3981,"prepare_field":40239,"terrain_collision":120,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":7,"audio_stack":73,"autosave_hud_pause":952,"binds_ai_stack":1861,"combat_stack":198,"economy_weather_quality":2126,"hub_stations_encounters_sites":40,"input_prefs_session_boot":9721,"living_clock":183,"player":45,"world_build":49036}
LN    33647 ms  prepare.voxel_field
LN     9620 ms  session.boot
LN     4199 ms  region.sites
LN     1365 ms  flora.home_kinds
LN     1290 ms  flora.scan
LN      693 ms  hud.orchestrator_bind
LN      508 ms  world.embedded_dungeon
LN      415 ms  prepare.terrain_grid
LN      289 ms  dungeon.chunks_merge
LN      284 ms  homestead.plot
LN      268 ms  prepare.craft_job_start
LN      222 ms  economy.mounts
LN      185 ms  flora.collision
LN      172 ms  dungeon.bestiary
LN      137 ms  mounts.rails
LN      119 ms  economy.grounded_props
LN      113 ms  hud.orchestrator_built
LN       85 ms  prepare.site_plan
LN       80 ms  mounts.stable
LN       55 ms  mounts.stable_place
LN       51 ms  hud.page_inventory
LN       46 ms  overworld.flora_bank
LN       42 ms  economy.earth
LN       42 ms  dungeon.water_lights
LN       36 ms  world.ground_table
LN       31 ms  hud.page_journal
LN       28 ms  region.foot
LN       25 ms  region.river
LN       24 ms  mounts.stable_body
LN       24 ms  region.roads
LN       22 ms  hud.page_map
LN       20 ms  region.rim
LN       19 ms  hud.valley_hud
LN       16 ms  region.lakes
LN       16 ms  hud.pause_menu
LN       12 ms  prepare.landmarks_voxel
LN        6 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        3 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  mounts.master
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

