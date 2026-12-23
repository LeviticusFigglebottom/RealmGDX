# Result 1223_173444_worldgen (final, 17:59 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 2b0868438; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_biome_looks on 2b086843: 324 of 325, one red row: the new planted fault passes** (`planted: snow that thins above the snowline is caught (1.00)`). The row before it, "a frozen home lies white in field and wood", is green, but until the plant bites it proves little.
**Why:** the plant writes into the image (`lk.pal.set_pixel`), while `snow_at` reads through `_pc()` from `_pal_f`, the copy that `_build_palette` makes at its end (region_biome_look.gd:422). So the plant never reaches what is read.
**Proved with a scratch copy (uncommitted):** with `lk._pal_f[RegionBiomeLook.C_SNOW_HOW] = Color(1.05, 0.7, how.b, how.a)` in place of the `lk.pal.set_pixel(...)` line the plant is caught (0.00) and the suite is green, 325 of 325. The snow of the game itself is right as it is.
**test_home_land_climate PASS.** 1223_175830 (cfd25f60) runs biome_looks again with the mended plant.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land_climate

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 112 | 2.2 | 3 |
| test_home_land_climate | PASS | 353 | 3.6 | 2 |

test_biome_looks:
```
FAIL planted: snow that thins above the snowline is caught (1.00)
FAIL: 324 passed, 1 failed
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
