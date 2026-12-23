# Result 1223_132051_worldgen (part, 2 to come, 13:34 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 730700ce4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Two names are not on 730700ce, nor on the worldgen, look, nature and pc-one branches I looked through: test_voxel_water and test_mat_surface.** For the first I run test_water (game/world/water/tests), the nearest there is. If the two are new, they have not been pushed.

**test_home_land_climate does not parse on 730700ce:** line 111, `var on_ice := hit.get("collider") == ice`, "Cannot infer the type of on_ice". It wants `var on_ice: bool = ...`. The plant=thin run would end the same way and is not started. Rows named REPAIRED_COPY are the same file with only that line changed, a scratch copy of mine that is not committed.

1 pass, 4 not; SCRIPT ERROR 1; leaks at exit: test_home_land_climate_REPAIRED_COPY, test_home_land_climate_REPAIRED_COPY_plant_thin

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 87 | 1.9 | 3 |
| test_home_land_climate | **red** | 2 | 0 | 2 |
| test_home_land_climate_REPAIRED_COPY | **red** | 369 | 3.3 | 2 |
| test_home_land_climate_REPAIRED_COPY_plant_thin | **red** | 371 | 3.3 | 2 |
| test_water | PASS | 83 | 2.6 | 2 |

test_biome_looks:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL border mixed_forest/witchwood: the colour changes over >= 20 m (13 m)
FAIL: 29 passed, 2 failed
```

test_home_land_climate:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "on_ice" variable because the value doesn't have a set type.
```

test_home_land_climate_REPAIRED_COPY:
```
FAIL a frozen journey: the mill's bay is ice (0 boxes)
SUMMARY 1 FAILED
```

test_home_land_climate_REPAIRED_COPY_plant_thin:
```
FAIL a frozen journey: the mill's bay is ice (0 boxes)
SUMMARY 1 FAILED
```

test_home_land_climate, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Cannot infer the type of "on_ice" variable because the value doesn't have a set type.
          at: GDScript::reload (res://tests/saves/test_home_land_climate.gd:111)
ERROR: Failed to load script "res://tests/saves/test_home_land_climate.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

test_home_land_climate_REPAIRED_COPY, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:71)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
FAIL a frozen journey: the mill's bay is ice (0 boxes)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:618)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:697)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_home_land_climate_REPAIRED_COPY_plant_thin, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:71)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
FAIL a frozen journey: the mill's bay is ice (0 boxes)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:618)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:697)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/scratch_home_land_climate_repaired.gd:128)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3288)
         [4] interact_target (res://scenes/valley/living_valley.gd:3351)
         [5] key_use (res://scenes/valley/living_valley.gd:3376)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3365)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
