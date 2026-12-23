# Result 1223_115723_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5f10b7bcc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**5f10b7bc: test_home_land_climate PASS (328 s). With plant=word it FAILS as it must: the one red row is the planted one, "every world's word is a land the basin can wear", no_such_land in all six presets.** Both leak 488 objects at exit (122 is one world's SoundBank.warm(), known since f24d5a31; 488 is four worlds).

**test_ways_ridden set=0: PASS, 0 places, 458 s, one or two jobs beside it; the longest wait for ground 48.7 s, road_1 at (60.0, -680.0); 6.0 GB.** That makes four commits green today (with a7d32472, c81b5789, daa9bd47 alone on the box: RES_1223_112252_worldgen.md).

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land_climate, test_home_land_climate_plant_word

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_home_land_climate | PASS | 328 | 3.2 | 3 |
| test_home_land_climate_plant_word | **red** | 310 | 3.2 | 2 |
| test_ways_ridden_set_0 | PASS | 458 | 6.0 | 1 |

test_home_land_climate_plant_word:
```
FAIL every world's word is a land the basin can wear: { "daggerfall_classic": "no_such_land", "dark_age": "no_such_land", "free_cities": "no_such_land", "frontier_colonies": "no_such_land", "old_empire": "no_such_land", "shattered_provinces": "no_such_land" }; NOT KNOWN in ["daggerfall_classic", "dark_age", "free_cities", "frontier_colonies", "old_empire", "shattered_provinces"]
SUMMARY 1 FAILED
```

test_home_land_climate, whole output:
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
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [6] _run (res://tests/saves/test_home_land_climate.gd:94)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:697)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:94)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
WARNING: 488 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_home_land_climate_plant_word, whole output:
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
FAIL every world's word is a land the basin can wear: { "daggerfall_classic": "no_such_land", "dark_age": "no_such_land", "free_cities": "no_such_land", "frontier_colonies": "no_such_land", "old_empire": "no_such_land", "shattered_provinces": "no_such_land" }; NOT KNOWN in ["daggerfall_classic", "dark_age", "free_cities", "frontier_colonies", "old_empire", "shattered_provinces"]
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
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
         [6] _run (res://tests/saves/test_home_land_climate.gd:94)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:697)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:697)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:94)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3278)
         [4] interact_target (res://scenes/valley/living_valley.gd:3341)
         [5] key_use (res://scenes/valley/living_valley.gd:3366)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3355)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1108)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1067)
         [9] _process (res://scenes/valley/valley_hud.gd:961)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY 1 FAILED
WARNING: 488 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_ways_ridden_set_0, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "" at (60, -680): grain, green round market, 79 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round market, 94 buildings, fjordfolk, mixed_forest
region settlement hamlet_3 "" at (-180, 560): fish, scatter round market, 39 buildings, clanfolk, karst
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
ok   no mouth and no farmstead stands in a road
ok   entrance_site_1 put back on its road is caught
ok   entrance_site_2 put back on its road is caught
ok   entrance_site_3 put back on its road is caught
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
       (60.0, -680.0), road_1, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 24 m off, prefabs owed 11 of 32; steps in line 0, prefabs growing 1; after 20 s and 2872 frames for: field ready, block state 3; a site in state 0, its block 3, 24 m off, prefabs owed 4 of 32; steps in line 0, prefabs growing 1
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
ok   a rail at a horse's chest across a gate stops them going in and going out
ok   a beam at the rider's head across a gate stops them going in and going out
ok   a gate stood clear for the planted beams (8 gates gone through)
       4452 m of way felt, three tracks
ok   every track felt was judged (133551 heights)
ok   a clear place was found for the planted sills
       cost, steps: _want_sites 50121 x, 13956 ms; _want_blocks 50121 x, 9291 ms; _want_pages 50121 x, 4348 ms; _step_flora_shapes 28904 x, 3449 ms; _step_free_body 28652 x, 1959 ms; _step_site_set_down 20840 x, 1759 ms; _step_site_shape 9537 x, 1115 ms; _step_add_body 28919 x, 1054 ms; _step_ground_quarter 1971 x, 292 ms
       cost, prefabs: 293 grown in 184006 ms; the longest structure|shop_house|12764|hearthfolk|mixed_forest|3|ochre/t 7807, structure|longhouse|31 7525, structure|townhouse|118246|hearthfolk|mixed_forest|3|plast/s 6965, structure|shop_house|100774|hearthfolk|mixed_forest|2|rosewa 6914, structure|townhouse|5523|hearthfolk|mixed_forest|3|plast/shi 6655, structure|townhouse|9839|hearthfolk|mixed_forest|2|rosewash/ 6419
       cost, block_job_ms: 247, in all 252856, the longest 2528
       cost, site_ms: 161, in all 2440, the longest 139
       cost, site_shape_us: 8222, in all 1050485, the longest 8262
       cost, site_step_us: 161, in all 42901, the longest 9014
       (5000.0, 0.0), planted: outside the country, after 3 s it waited for: no block there; after 20 s and 2900 frames for: no block there
       never came, 22 s, (5000.0, 0.0), planted: outside the country: no block there
ok   ground that never comes is told from ground that comes late
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS (the longest wait for ground 48.7 s: road_1 at (60.0, -680.0), 7020 frames, after 3 s it waited for: field ready, block state 1; a site in state 0, its block 1, 24 m off, prefabs owed 11 of 32; steps in line 0, prefabs growing 1; after 20 s and 2872 frames for: field ready, block state 3; a site in state 0, its block 3, 24 m off, prefabs owed 4 of 32; steps in line 0, prefabs growing 1)
```
