# Result 1223_172411_worldgen (final, 18:07 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 03c938348; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

03c93834 differs from f115f6dc in three tests and one number of biome_looks.json only.

**test_biome_looks PASS, 323 of 323** (four red on f115f6dc): 101 borders judged for "near monotone". Both the looks (clump_gain 0.45 to 0.36) and the test changed: a border whose two ends are not at least 0.8 of their own land is no longer measured, so I cannot say from this run which of the two mended which row.
**test_region_plan PASS:** the three RGN-D3 pins are now the digests I measured on 0569b1cf and 5e8b9611 (bca86000, 62c6e637, be1ebb4b); the reason stands in the test.

**test_biome_flora: two red rows, both of the pins renewed in this very commit: flora scatter 646e12a82cf9529d/11263 (pin 43b1a745af026ff2/11263), woods f01f36db5515c65d/6244 (pin 829c40999256fe37/6244).** Everything else in it is green, the steppe and the savanna too. The pins are the values of ab13c99e (RES 144250) and before; since then the digest has moved again with the **same number of plants**, so some stand a little otherwise (place, turn, size or height), none came or went. With digest_only=1:

| commit | flora scatter |
|---|---|
| cf221e33 (before the slopes join; the test file of 5e8b9611, its own does not parse) | 43b1a745af026ff2/11263, your new pin |
| 5e8b9611 (the commit after the join 0569b1cf) | 646e12a82cf9529d/11263 |
| 03c93834 | 646e12a82cf9529d/11263 |

So it came with the join of prod-slopes-keep dc2e9abb (0569b1cf), or with 5e8b9611 itself, which only touches the planner of the lands: the ground was cured in a few places and the plants on it stand a little otherwise. If that is wanted, the pins are **646e12a82cf9529d/11263 and f01f36db5515c65d/6244**; the present ones were read before the join.

(The first run of test_home_land was killed for memory by a check of mine beside it, no verdict; it runs again.)

test_home_land, test_home_land_climate, test_region_landforms and test_every_script_loads PASS: of the seven suites only the two pins above are red, and cfd25f60 renews them.

8 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land, test_home_land_climate

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora | **red** | 423 | 3.0 | 3 |
| test_biome_flora_digest_only_1.digest_on_5e8b9611 | PASS | 95 | 2.8 | 2 |
| test_biome_flora_digest_only_1.digest_on_cf221e33 | PASS | 120 | 2.6 | 2 |
| test_biome_looks | PASS | 115 | 2.2 | 3 |
| test_every_script_loads | PASS | 130 | 2.2 | 2 |
| test_home_land | PASS | 1171 | 3.9 | 2 |
| test_home_land_climate | PASS | 322 | 3.6 | 2 |
| test_region_landforms | PASS | 140 | 2.9 | 2 |
| test_region_plan | PASS | 81 | 2.1 | 3 |

test_biome_flora:
```
FAIL A Belorgard's flora scatter and shared variants unchanged (646e12a82cf9529d/11263, expected 43b1a745af026ff2/11263)
FAIL A the woods the game plants in Belorgard unchanged (f01f36db5515c65d/6244, expected 829c40999256fe37/6244)
FAILS 2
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
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
ok   a temperate journey: no other land
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
ok   a frozen journey: the mill's bay is ice (585 boxes)
ok   it bears where the water stands still (1259 places) and nowhere on the river (9154); wrong in 0
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1914)
         [3] build_valley (res://scenes/valley/valley_world.gd:473)
         [4] _ready (res://scenes/valley/living_valley.gd:624)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:128)
         [7] close (res://tests/saves/home_land_lib.gd:24)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
