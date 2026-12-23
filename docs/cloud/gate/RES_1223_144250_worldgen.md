# Result 1223_144250_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ e98dd7428; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_town_duties is not on e98dd742 either;** the duty branch 3a37f108 has it. The run on a local merge of the two (home e40c79f5 and duty 3a37f108) is PASS, 40 villages and towns: RES_1223_143951_worldgen.md.

**test_settlement_actors: the hamlets are at work again, 37 and 8 walking samples between 07:00 and 08:00 (0 before e40c79f5).** Left is the one row about its own plant, red on the lead's batches 3 and 4 too: without the links nobody is found astray, because no walk in these two places needs one. The game's rows are all green; the plant wants a place where a link is needed.
**test_region_lands, medium, 40 seeds: the one row left is the tundra of seed 22, as on e40c79f5** (three lands fit that world).
**test_settlement_people PASS.**

**test_region_plan: only the three RGN-D3 digests differ, and they are those of 6c4a625e to the digit: the plan has stood still for three commits** (not blessed here):
```
seed1_default 6f5ebe1bda2909479b9ddce1dd3ef402dff7f00824e124002b233b63decf8b40
seed7_default b8821ecd7f58bb3c1ee67de65849d53391282c832162f8dd30707c9096d86d24
seed424242_tiny_cold 443ed622e825753ebc30599a8ae994c667de4a56815b19a7459c51871b6887a2
```

The suites not in the table when 1223_150029 came are run on that request's newer ab13c99e (their names say so).

**test_biome_looks on ab13c99e, 30 of 31:** fen / deepwood is green, the test now passes over borders where a third land colours the line (more than 0.2 of it). Left is mixed_forest / witchwood at 13 m (20 wanted).

**test_home_land_climate plant=thin on ab13c99e is caught now** ("wrong in 1878"); its one red row is the plant.

**test_biome_flora on ab13c99e, four red rows (4 on 6c4a625e, others among them):** the border row D is green, deepwood stays green. A2 now tells apart why a plant stands otherwise: savanna has 10 plants and steppe 12 that stand neither where the temperate ones do nor where a tree made way. The two pins are unchanged (43b1a745af026ff2/11263 and 829c40999256fe37/6244): steady since the merge d3e67d8d, see RES_1223_140704_worldgen.md; to be renewed if Belorgard looks right.

**test_z_belorgard_fit on ab13c99e: FIT7 only, the known one.** test_home_land has the old journey's known rows (mended on prod-slopes-keep bd0264cb).

1 pass, 8 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land.on_ab13c99e, test_home_land_climate_plant_thin.on_ab13c99e, test_z_belorgard_fit.on_ab13c99e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora.on_ab13c99e | **red** | 385 | 2.8 | 3 |
| test_biome_looks.on_ab13c99e | **red** | 97 | 1.9 | 3 |
| test_home_land.on_ab13c99e | **red** | 1334 | 3.8 | 1 |
| test_home_land_climate_plant_thin.on_ab13c99e | **red** | 419 | 3.2 | 2 |
| test_region_lands_seeds_40_sizes_medium | **red** | 125 | 1.9 | 2 |
| test_region_plan | **red** | 75 | 1.9 | 3 |
| test_settlement_actors | **red** | 100 | 1.9 | 3 |
| test_settlement_people | PASS | 89 | 2.0 | 3 |
| test_z_belorgard_fit.on_ab13c99e | **red** | 678 | 3.0 | 2 |

test_biome_flora.on_ab13c99e:
```
FAIL A Belorgard's flora scatter and shared variants unchanged (43b1a745af026ff2/11263, expected 7f492a19a507ede5/11085)
FAIL A the woods the game plants in Belorgard unchanged (829c40999256fe37/6244, expected 95c874e9e4693f04/6060)
FAIL A2 savanna: every plant stands where the temperate one does (4412 of 6244), or where a tree made way (35; 10 elsewhere)
FAIL A2 steppe: every plant stands where the temperate one does (3817 of 6244), or where a tree made way (43; 12 elsewhere)
FAILS 4
```

test_biome_looks.on_ab13c99e:
```
FAIL border mixed_forest/witchwood: the colour changes over >= 20 m (13 m)
FAIL: 30 passed, 1 failed
```

test_home_land.on_ab13c99e:
```
FAIL the old save: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -192), (-32, 
FAIL the old save: its own 35 houses
FAIL saved again and loaded: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -19
FAIL saved again and loaded: its own 35 houses
FAIL a journey looks only at what moved after it
FAIL who stands on the ground of today is left there (1678 of 1792 places)
SUMMARY 6 FAILED
```

test_home_land_climate_plant_thin.on_ab13c99e:
```
FAIL it bears where the water stands still (857 places) and nowhere on the river (9246); wrong in 1878
SUMMARY 1 FAILED
```

test_region_lands_seeds_40_sizes_medium:
```
FAIL no land takes half a country of five lands and more: 0.56 (tundra in medium frozen seed 22) ["crystal_barrens", "glacier", "skyshard_reach", "taiga", "tundra"] [0.09375, 0.1181640625, 0.0263671875, 0.1982421875, 0.564453125] { "lands_fit": 3, "overlays": 1 }
SUMMARY 1 FAILED (200 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 6f5ebe1bda2909479b9ddce1dd3ef402dff7f00824e124002b233b63decf8b40
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got b8821ecd7f58bb3c1ee67de65849d53391282c832162f8dd30707c9096d86d24
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 443ed622e825753ebc30599a8ae994c667de4a56815b19a7459c51871b6887a2
```

test_settlement_actors:
```
FAIL planted: a net without links leaves walkers off the streets ()
FAILED (1)
```

test_z_belorgard_fit.on_ab13c99e:
```
FAIL FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{  }]
```

test_region_lands_seeds_40_sizes_medium, all L, T, W, Q and S lines:
```
L medium  frozen    lands 3 to 6, mean 4.0; 6 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (334 ms a world)
L         { "crystal_barrens": 26, "glacier": 40, "taiga": 40, "tundra": 40, "alpine": 13, "skyshard_reach": 3 }; ground for 3.3 usual ones on the mean
L         most often: ["15 x [\"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]", "10 x [\"glacier\", \"taiga\", \"tundra\"]", "8 x [\"alpine\", \"crystal_barrens\", \"glacier\", \"taiga\", \"tundra\"]"]
L medium  cold      lands 5 to 9, mean 7.6; 23 different sets in 40; smallest whole piece 0.13 km2; in every one: ["glacier", "taiga", "tundra"] (468 ms a world)
L         { "birch_hills": 37, "crystal_barrens": 26, "fen": 10, "glacier": 40, "highland_moor": 28, "taiga": 40, "tundra": 40, "lakeland": 7, "pine_upland": 34, "alpine": 31, "necropolis_plain": 8, "skyshard_reach": 3 }; ground for 7.4 usual ones on the mean
L         most often: ["3 x [\"birch_hills\", \"glacier\", \"highland_moor\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"necropolis_plain\", \"pine_upland\", \"taiga\", \"tundra\"]", "3 x [\"alpine\", \"birch_hills\", \"crystal_barrens\", \"glacier\", \"highland_moor\", \"lakeland\", \"pine_upland\", \"taiga\", \"tundra\"]"]
L medium  temperate lands 7 to 10, mean 8.6; 38 different sets in 40; smallest whole piece 0.12 km2; in every one: ["temperate_meadow"] (542 ms a world)
L         { "alpine": 15, "deepwood": 13, "fen": 11, "fungal_forest": 11, "highland_moor": 35, "karst": 28, "mixed_forest": 24, "temperate_meadow": 40, "witchwood": 9, "pine_upland": 35, "birch_hills": 30, "steppe": 22, "blossom_vale": 13, "chalk_downs": 11, "crystal_barrens": 4, "necropolis_plain": 12, "lakeland": 7, "ashlands": 9, "taiga": 8, "badlands": 4, "skyshard_reach": 3 }; ground for 13.8 usual ones on the mean
L         most often: ["2 x [\"alpine\", \"birch_hills\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"steppe\", \"temperate_meadow\"]", "2 x [\"birch_hills\", \"deepwood\", \"fen\", \"fungal_forest\", \"highland_moor\", \"karst\", \"mixed_forest\", \"pine_upland\", \"temperate_meadow\"]", "1 x [\"alpine\", \"ashlands\", \"birch_hills\", \"highland_moor\", \"karst\", \"pine_upland\", \"skyshard_reach\", \"steppe\", \"taiga\", \"temperate_meadow\"]"]
L medium  warm      lands 7 to 11, mean 8.5; 38 different sets in 40; smallest whole piece 0.11 km2; in every one: ["karst", "olive_terraces"] (481 ms a world)
L         { "ashlands": 19, "blossom_vale": 18, "deepwood": 7, "fungal_forest": 23, "jungle": 4, "karst": 40, "laurel_forest": 35, "olive_terraces": 40, "badlands": 18, "cactus_scrub": 10, "chalk_downs": 15, "savanna": 34, "steppe": 33, "crystal_barrens": 6, "necropolis_plain": 6, "obsidian_fields": 4, "redrock_canyon": 18, "mixed_forest": 3, "oasis": 4, "skyshard_reach": 3, "birch_hills": 1 }; ground for 9.3 usual ones on the mean
L         most often: ["2 x [\"blossom_vale\", \"chalk_downs\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"steppe\"]", "2 x [\"badlands\", \"chalk_downs\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"redrock_canyon\", \"savanna\", \"steppe\"]", "1 x [\"ashlands\", \"badlands\", \"cactus_scrub\", \"fungal_forest\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\", \"skyshard_reach\", \"steppe\"]"]
L medium  hot       lands 4 to 10, mean 7.8; 37 different sets in 40; smallest whole piece 0.12 km2; in every one: ["savanna"] (507 ms a world)
L         { "ashlands": 13, "cactus_scrub": 35, "jungle": 20, "karst": 36, "laurel_forest": 20, "olive_terraces": 35, "savanna": 40, "obsidian_fields": 15, "badlands": 22, "desert_dunes": 23, "redrock_canyon": 30, "oasis": 13, "crystal_barrens": 7, "skyshard_reach": 3 }; ground for 6.9 usual ones on the mean
L         most often: ["2 x [\"cactus_scrub\", \"jungle\", \"karst\", \"laurel_forest\", \"olive_terraces\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"obsidian_fields\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]", "2 x [\"badlands\", \"cactus_scrub\", \"desert_dunes\", \"karst\", \"oasis\", \"olive_terraces\", \"redrock_canyon\", \"savanna\"]"]
T alpine             frozen 13  cold 31  temperate 15  warm 0  hot 0
T ashlands           frozen 0  cold 0  temperate 9  warm 19  hot 13
T badlands           frozen 0  cold 0  temperate 4  warm 18  hot 22
T birch_hills        frozen 0  cold 37  temperate 30  warm 1  hot 0
T blossom_vale       frozen 0  cold 0  temperate 13  warm 18  hot 0
T cactus_scrub       frozen 0  cold 0  temperate 0  warm 10  hot 35
T chalk_downs        frozen 0  cold 0  temperate 11  warm 15  hot 0
T crystal_barrens    frozen 26  cold 26  temperate 4  warm 6  hot 7
T deepwood           frozen 0  cold 0  temperate 13  warm 7  hot 0
T desert_dunes       frozen 0  cold 0  temperate 0  warm 0  hot 23
T fen                frozen 0  cold 10  temperate 11  warm 0  hot 0
T fungal_forest      frozen 0  cold 0  temperate 11  warm 23  hot 0
T glacier            frozen 40  cold 40  temperate 0  warm 0  hot 0
T highland_moor      frozen 0  cold 28  temperate 35  warm 0  hot 0
T jungle             frozen 0  cold 0  temperate 0  warm 4  hot 20
T karst              frozen 0  cold 0  temperate 28  warm 40  hot 36
T lakeland           frozen 0  cold 7  temperate 7  warm 0  hot 0
T laurel_forest      frozen 0  cold 0  temperate 0  warm 35  hot 20
T mixed_forest       frozen 0  cold 0  temperate 24  warm 3  hot 0
T necropolis_plain   frozen 0  cold 8  temperate 12  warm 6  hot 0
T obsidian_fields    frozen 0  cold 0  temperate 0  warm 4  hot 15
T olive_terraces     frozen 0  cold 0  temperate 0  warm 40  hot 35
T pine_upland        frozen 0  cold 34  temperate 35  warm 0  hot 0
T redrock_canyon     frozen 0  cold 0  temperate 0  warm 18  hot 30
T savanna            frozen 0  cold 0  temperate 0  warm 34  hot 40
T steppe             frozen 0  cold 0  temperate 22  warm 33  hot 0
T taiga              frozen 40  cold 40  temperate 8  warm 0  hot 0
T temperate_meadow   frozen 0  cold 0  temperate 40  warm 0  hot 0
T tundra             frozen 40  cold 40  temperate 0  warm 0  hot 0
T witchwood          frozen 0  cold 0  temperate 9  warm 0  hot 0
W worlds with a wet side [all, fen, lakeland]: { "frozen": [12, 0, 0], "cold": [16, 8, 5], "temperate": [24, 10, 6], "warm": [16, 0, 0], "hot": [7, 0, 0] }
```

test_home_land_climate_plant_thin.on_ab13c99e, whole output:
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
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:71)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:78)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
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
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:91)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a frozen journey: the mill's bay is ice (585 boxes)
FAIL it bears where the water stands still (857 places) and nowhere on the river (9246); wrong in 1878
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:120)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:619)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:128)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:698)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:128)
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
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3289)
         [4] interact_target (res://scenes/valley/living_valley.gd:3352)
         [5] key_use (res://scenes/valley/living_valley.gd:3377)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3366)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
