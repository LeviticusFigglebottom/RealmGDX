# Result 1225_161323_perf-load2_gt8 (final, 19:16 UTC, by GT8)
- branch: claude/prod-perf-load-both@cc78263d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| 1.new1 | PASS | 0 | 120 | 0 | 1 |
| 2.both1 | PASS | 0 | 93 | 0 | 1 |
| 3.new2 | PASS | 0 | 129 | 0 | 1 |
| 4.both2 | PASS | 0 | 93 | 0 | 1 |

**1.new1** (rc=0, 120 s)
```
```

**2.both1** (rc=0, 93 s)
```
```

**3.new2** (rc=0, 129 s)
```
```

**4.both2** (rc=0, 93 s)
```
```

**Taken by GT8, 16:21 UTC: the four runs of the note, one after the other with everything else held still.** What is not named here is not mine.

**The room search on batch 9 itself takes the 30 s away: new 71.1 and 78.0 s, both 41.7 and 43.0 s until the valley's scene is there. No voxel_field file was built in any of the four runs** (no .bin at all in the fresh folders), so the shipped caches fit.

| ms | new 1 | new 2 | both 1 | both 2 |
|---|---|---|---|---|
| LN TOTAL | 71051 | 77957 | 41745 | 43025 |
| VALLEY world_build | 49507 | 52870 | 18345 | 18754 |
| STAGES overworld_and_nav_boxes | 41127 | 44180 | 9648 | 9697 |
| STAGES prepare_field | 7657 | 7949 | 7978 | 8301 |
| LN region.sites | 4259 | 4624 | 4227 | 4687 |
| STAGES environment_lighting_dungeon | 528 | 550 | 524 | 568 |

(From 1225_152212 on this same box: old 42.0 and 36.1 s.) Order new both new both, every run alone on the box and in a folder of its own; between the first and the second lay an hour, because the owner's dungeon question went first.

### new1
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 71051 ms, the valley's scene there after 71051 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":528,"ground_table_anchors":33,"hashes":1,"lights_matter_sim":12,"overworld_and_nav_boxes":41127,"ow_dressing_ms":4897,"prepare_field":7657,"terrain_collision":121,"villagers_caravans":1}
LN VALLEY {"atmosphere_rig":7,"audio_stack":83,"autosave_hud_pause":906,"binds_ai_stack":2007,"combat_stack":187,"economy_weather_quality":1930,"hub_stations_encounters_sites":47,"input_prefs_session_boot":9042,"living_clock":203,"player":34,"world_build":49507}
LN     8912 ms  session.boot
LN     4259 ms  region.sites
LN     1785 ms  flora.scan
LN     1589 ms  flora.home_kinds
LN      645 ms  hud.orchestrator_bind
LN      522 ms  world.embedded_dungeon
LN      445 ms  prepare.craft_job_start
LN      415 ms  prepare.terrain_grid
LN      372 ms  prepare.voxel_field
LN      296 ms  dungeon.chunks_merge
LN      245 ms  flora.collision
LN      242 ms  economy.mounts
LN      239 ms  homestead.plot
LN      178 ms  dungeon.bestiary
LN      148 ms  mounts.rails
LN      135 ms  economy.grounded_props
LN      107 ms  hud.orchestrator_built
LN       96 ms  prepare.site_plan
LN       88 ms  mounts.stable
LN       61 ms  mounts.stable_place
LN       53 ms  hud.page_inventory
LN       53 ms  overworld.flora_bank
LN       46 ms  economy.earth
LN       42 ms  dungeon.water_lights
LN       37 ms  hud.page_journal
LN       34 ms  region.river
LN       33 ms  world.ground_table
LN       31 ms  region.roads
LN       28 ms  region.foot
LN       26 ms  mounts.stable_body
LN       21 ms  hud.page_map
LN       20 ms  region.rim
LN       20 ms  prepare.landmarks_voxel
LN       19 ms  hud.valley_hud
LN       17 ms  region.lakes
LN       16 ms  hud.pause_menu
LN        8 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  mounts.master
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

### both1
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 41745 ms, the valley's scene there after 41745 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":524,"ground_table_anchors":43,"hashes":1,"lights_matter_sim":2,"overworld_and_nav_boxes":9648,"ow_dressing_ms":5217,"prepare_field":7978,"terrain_collision":123,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":8,"audio_stack":85,"autosave_hud_pause":1078,"binds_ai_stack":2100,"combat_stack":226,"economy_weather_quality":2226,"hub_stations_encounters_sites":43,"input_prefs_session_boot":9565,"living_clock":217,"player":41,"world_build":18345}
LN     9441 ms  session.boot
LN     4227 ms  region.sites
LN     1799 ms  flora.scan
LN     1742 ms  flora.home_kinds
LN      773 ms  hud.orchestrator_bind
LN      518 ms  world.embedded_dungeon
LN      458 ms  prepare.craft_job_start
LN      401 ms  prepare.terrain_grid
LN      365 ms  prepare.voxel_field
LN      293 ms  dungeon.chunks_merge
LN      280 ms  homestead.plot
LN      270 ms  flora.collision
LN      251 ms  economy.mounts
LN      176 ms  dungeon.bestiary
LN      152 ms  mounts.rails
LN      134 ms  economy.grounded_props
LN      129 ms  hud.orchestrator_built
LN       93 ms  mounts.stable
LN       89 ms  prepare.site_plan
LN       60 ms  mounts.stable_place
LN       60 ms  hud.page_inventory
LN       59 ms  overworld.flora_bank
LN       51 ms  region.river
LN       47 ms  region.roads
LN       46 ms  economy.earth
LN       46 ms  region.foot
LN       43 ms  world.ground_table
LN       42 ms  hud.page_journal
LN       42 ms  dungeon.water_lights
LN       33 ms  region.lakes
LN       28 ms  mounts.stable_body
LN       26 ms  hud.page_map
LN       22 ms  hud.valley_hud
LN       20 ms  region.rim
LN       18 ms  hud.pause_menu
LN       18 ms  prepare.landmarks_voxel
LN        7 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  mounts.master
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

### new2
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 77957 ms, the valley's scene there after 77957 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":550,"ground_table_anchors":33,"hashes":2,"lights_matter_sim":3,"overworld_and_nav_boxes":44180,"ow_dressing_ms":4830,"prepare_field":7949,"terrain_collision":123,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":8,"audio_stack":89,"autosave_hud_pause":1064,"binds_ai_stack":2104,"combat_stack":240,"economy_weather_quality":2279,"hub_stations_encounters_sites":47,"input_prefs_session_boot":11255,"living_clock":207,"player":47,"world_build":52870}
LN    11142 ms  session.boot
LN     4624 ms  region.sites
LN     1704 ms  flora.home_kinds
LN     1480 ms  flora.scan
LN      748 ms  hud.orchestrator_bind
LN      543 ms  world.embedded_dungeon
LN      470 ms  prepare.terrain_grid
LN      348 ms  prepare.voxel_field
LN      302 ms  dungeon.chunks_merge
LN      296 ms  homestead.plot
LN      290 ms  flora.collision
LN      259 ms  prepare.craft_job_start
LN      251 ms  economy.mounts
LN      189 ms  dungeon.bestiary
LN      148 ms  mounts.rails
LN      137 ms  hud.orchestrator_built
LN      133 ms  economy.grounded_props
LN       96 ms  mounts.stable
LN       85 ms  prepare.site_plan
LN       65 ms  mounts.stable_place
LN       55 ms  hud.page_inventory
LN       49 ms  overworld.flora_bank
LN       46 ms  economy.earth
LN       43 ms  dungeon.water_lights
LN       43 ms  hud.page_journal
LN       34 ms  world.ground_table
LN       29 ms  hud.valley_hud
LN       28 ms  region.foot
LN       28 ms  mounts.stable_body
LN       26 ms  hud.page_map
LN       26 ms  region.roads
LN       25 ms  prepare.landmarks_voxel
LN       25 ms  region.river
LN       21 ms  region.rim
LN       18 ms  hud.pause_menu
LN       17 ms  region.lakes
LN        8 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        4 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  site_plans.waited
LN        0 ms  prepare.landmarks_design
LN        0 ms  mounts.master
LN        0 ms  dungeon.prefetch_wait
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
```

### both2
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 26 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 139 buildings, clanfolk, mixed_forest
LN TOTAL 43025 ms, the valley's scene there after 43025 ms
LN PLACES 34
LN STAGES {"environment_lighting_dungeon":568,"ground_table_anchors":35,"hashes":1,"lights_matter_sim":3,"overworld_and_nav_boxes":9697,"ow_dressing_ms":5034,"prepare_field":8301,"terrain_collision":123,"villagers_caravans":0}
LN VALLEY {"atmosphere_rig":8,"audio_stack":79,"autosave_hud_pause":1086,"binds_ai_stack":2056,"combat_stack":219,"economy_weather_quality":2259,"hub_stations_encounters_sites":45,"input_prefs_session_boot":10665,"living_clock":209,"player":39,"world_build":18754}
LN    10560 ms  session.boot
LN     4687 ms  region.sites
LN     1773 ms  flora.home_kinds
LN     1694 ms  flora.scan
LN      799 ms  hud.orchestrator_bind
LN      562 ms  world.embedded_dungeon
LN      475 ms  prepare.terrain_grid
LN      342 ms  prepare.craft_job_start
LN      329 ms  dungeon.chunks_merge
LN      295 ms  homestead.plot
LN      248 ms  economy.mounts
LN      233 ms  prepare.voxel_field
LN      226 ms  flora.collision
LN      180 ms  dungeon.bestiary
LN      154 ms  mounts.rails
LN      134 ms  economy.grounded_props
LN      128 ms  hud.orchestrator_built
LN      123 ms  prepare.site_plan
LN       88 ms  mounts.stable
LN       60 ms  mounts.stable_place
LN       56 ms  hud.page_inventory
LN       49 ms  overworld.flora_bank
LN       48 ms  region.lakes
LN       46 ms  economy.earth
LN       46 ms  dungeon.water_lights
LN       35 ms  world.ground_table
LN       34 ms  region.rim
LN       34 ms  region.foot
LN       33 ms  hud.page_journal
LN       27 ms  mounts.stable_body
LN       26 ms  region.roads
LN       25 ms  region.river
LN       24 ms  hud.page_map
LN       20 ms  hud.valley_hud
LN       18 ms  hud.pause_menu
LN       11 ms  prepare.landmarks_voxel
LN        8 ms  hud.spell_refresh
LN        6 ms  world.environment
LN        3 ms  mounts.horses
LN        1 ms  economy.sync_session
LN        1 ms  prepare.splines
LN        1 ms  world.nav_footprints
LN        0 ms  world.anchors_structures
LN        0 ms  prepare.landmarks_design
LN        0 ms  site_plans.waited
LN        0 ms  mounts.master
LN        0 ms  economy.apply_restored
LN        0 ms  world.lighting
LN        0 ms  dungeon.prefetch_wait
```

