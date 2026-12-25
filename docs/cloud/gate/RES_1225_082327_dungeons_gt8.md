# Result 1225_082327_dungeons_gt8 (part, 1 to come, 09:26 UTC, by GT8)
- branch: claude/prod-mouths@f4b4cae0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| entrance_1 | PASS | 0 | 977 | 0 | 0 |
| entrance_2 | PASS | 0 | 1013 | 0 | 0 |
| entrance_3 | PASS | 0 | 790 | 0 | 0 |
| entrance_4 | PASS | 0 | 878 | 0 | 0 |
| test_country_kept_seed_1 | no verdict (killed) | 143 | 1975 | 1 | 0 |
| test_country_kept_seed_2 | no verdict (killed) | 143 | 1549 | 1 | 0 |
| test_db_mouths | PASS | 0 | 259 | 0 | 0 |
| test_db_mouths_walk | **FAIL** | 1 | 306 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 145 | 0 | 0 |
| test_region_entrances | PASS | 0 | 592 | 0 | 1 |

**entrance_1** (rc=0, 977 s)
```
SUMMARY: 58 passed, 0 failed (936229 ms)
```

**entrance_2** (rc=0, 1013 s)
```
SUMMARY: 55 passed, 0 failed (966701 ms)
```

**entrance_3** (rc=0, 790 s)
```
SUMMARY: 50 passed, 0 failed (743512 ms)
```

**entrance_4** (rc=0, 878 s)
```
SUMMARY: 50 passed, 0 failed (836050 ms)
```

**test_country_kept_seed_1** (rc=143, 1975 s)
```
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
(tail)
       [0] _run (res://tests/saves/test_country_kept.gd:192)
       [1] close (res://tests/saves/home_land_lib.gd:24)
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
          at: _run (res://tests/saves/test_country_kept.gd:192)
          GDScript backtrace (most recent call first):
              [0] _run (res://tests/saves/test_country_kept.gd:192)
              [1] close (res://tests/saves/home_land_lib.gd:24)
Terminated
```

**test_country_kept_seed_2** (rc=143, 1549 s)
```
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
(tail)
       [0] _run (res://tests/saves/test_country_kept.gd:192)
       [1] close (res://tests/saves/home_land_lib.gd:24)
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
          at: _run (res://tests/saves/test_country_kept.gd:192)
          GDScript backtrace (most recent call first):
              [0] _run (res://tests/saves/test_country_kept.gd:192)
              [1] close (res://tests/saves/home_land_lib.gd:24)
Terminated
```

**test_db_mouths** (rc=0, 259 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
SUMMARY: 13/13 PASS, 0 FAIL
```

**test_db_mouths_walk** (rc=1, 306 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MW altar_ring hold 1: down to its door and out again
  [PASS] MW4 altar_ring hold 1: never held up
  [PASS] MW altar_ring delve 3: down to its door and out again
  [PASS] MW4 altar_ring delve 3: never held up
  [PASS] MW barrow_mound delve 3: down to its door and out again
  [PASS] MW4 barrow_mound delve 3: never held up
  [PASS] MW barrow_mound den 1: down to its door and out again
  [PASS] MW4 barrow_mound den 1: never held up
  [PASS] MW black_tower den 1: down to its door and out again
  [PASS] MW4 black_tower den 1: never held up
  [PASS] MW black_tower deep_delve 6: down to its door and out again
  [PASS] MW4 black_tower deep_delve 6: never held up
  [PASS] MW blight_crater deep_delve 6: down to its door and out again
  [PASS] MW4 blight_crater deep_delve 6: never held up
  [PASS] MW blight_crater hold 1: down to its door and out again
  [PASS] MW4 blight_crater hold 1: never held up
  [PASS] MW bone_chapel hold 1: down to its door and out again
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW bone_chapel delve 3: down to its door and out again
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW buried_street delve 3: down to its door and out again
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW buried_street den 1: down to its door and out again
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW cave_mouth den 1: down to its door and out again
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW cave_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW crypt_stair deep_delve 6: down to its door and out again
  [PASS] MW4 crypt_stair deep_delve 6: never held up
  [PASS] MW crypt_stair hold 1: down to its door and out again
  [PASS] MW4 crypt_stair hold 1: never held up
  [PASS] MW drowned_shaft hold 1: down to its door and out again
  [PASS] MW4 drowned_shaft hold 1: never held up
  [PASS] MW drowned_shaft delve 3: down to its door and out again
  [PASS] MW4 drowned_shaft delve 3: never held up
  [PASS] MW gaol_hatch delve 3: down to its door and out again
  [PASS] MW4 gaol_hatch delve 3: never held up
  [PASS] MW gaol_hatch den 1: down to its door and out again
  [PASS] MW4 gaol_hatch den 1: never held up
  [PASS] MW geode_mouth den 1: down to its door and out again
  [PASS] MW4 geode_mouth den 1: never held up
  [PASS] MW geode_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 geode_mouth deep_delve 6: never held up
  [PASS] MW hive_mound deep_delve 6: down to its door and out again
  [PASS] MW4 hive_mound deep_delve 6: never held up
  [PASS] MW hive_mound hold 1: down to its door and out again
  [PASS] MW4 hive_mound hold 1: never held up
  [PASS] MW hold_gate hold 1: down to its door and out again
  [PASS] MW4 hold_gate hold 1: never held up
  [PASS] MW hold_gate delve 3: down to its door and out again
  [PASS] MW4 hold_gate delve 3: never held up
  [PASS] MW ice_mouth delve 3: down to its door and out again
  [PASS] MW4 ice_mouth delve 3: never held up
  [PASS] MW ice_mouth den 1: down to its door and out again
  [PASS] MW4 ice_mouth den 1: never held up
  [PASS] MW lair_mouth den 1: down to its door and out again
  [PASS] MW4 lair_mouth den 1: never held up
  [PASS] MW lair_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 lair_mouth deep_delve 6: never held up
  [PASS] MW lava_tube_mouth deep_delve 6: down to its door and out again
  [PASS] MW4 lava_tube_mouth deep_delve 6: never held up
  [PASS] MW lava_tube_mouth hold 1: down to its door and out again
  [PASS] MW4 lava_tube_mouth hold 1: never held up
  [PASS] MW library_door hold 1: down to its door and out again
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW library_door delve 3: down to its door and out again
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW manor_steps delve 3: down to its door and out again
  [PASS] MW4 manor_steps delve 3: never held up
  [PASS] MW manor_steps den 1: down to its door and out again
  [PASS] MW4 manor_steps den 1: never held up
  [PASS] MW mausoleum_door den 1: down to its door and out again
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [PASS] MW mine_adit deep_delve 6: down to its door and out again
  [PASS] MW4 mine_adit deep_delve 6: never held up
  [PASS] MW mine_adit hold 1: down to its door and out again
  [PASS] MW4 mine_adit hold 1: never held up
  [PASS] MW nest_hole hold 1: down to its door and out again
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW nest_hole delve 3: down to its door and out again
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW roost_ledge delve 3: down to its door and out again
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW roost_ledge den 1: down to its door and out again
  [PASS] MW4 roost_ledge den 1: never held up
  [PASS] MW root_door den 1: down to its door and out again
  [PASS] MW4 root_door den 1: never held up
  [PASS] MW root_door deep_delve 6: down to its door and out again
  [PASS] MW4 root_door deep_delve 6: never held up
  [PASS] MW ruined_stair deep_delve 6: down to its door and out again
  [PASS] MW4 ruined_stair deep_delve 6: never held up
  [PASS] MW ruined_stair hold 1: down to its door and out again
  [PASS] MW4 ruined_stair hold 1: never held up
  [PASS] MW sap_head hold 1: down to its door and out again
  [PASS] MW4 sap_head hold 1: never held up
  [PASS] MW sap_head delve 3: down to its door and out again
  [PASS] MW4 sap_head delve 3: never held up
  [PASS] MW sea_cave_mouth delve 3: down to its door and out again
  [PASS] MW4 sea_cave_mouth delve 3: never held up
  [PASS] MW sea_cave_mouth den 1: down to its door and out again
  [PASS] MW4 sea_cave_mouth den 1: never held up
  [PASS] MW sewer_grate den 1: down to its door and out again
  [PASS] MW4 sewer_grate den 1: never held up
  [PASS] MW sewer_grate deep_delve 6: down to its door and out again
  [PASS] MW4 sewer_grate deep_delve 6: never held up
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW shrine_porch hold 1: down to its door and out again
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW sink_pit hold 1: down to its door and out again
  [PASS] MW4 sink_pit hold 1: never held up
  [PASS] MW sink_pit delve 3: down to its door and out again
  [PASS] MW4 sink_pit delve 3: never held up
  [PASS] MW smoking_vent delve 3: down to its door and out again
  [PASS] MW4 smoking_vent delve 3: never held up
  [PASS] MW smoking_vent den 1: down to its door and out again
  [PASS] MW4 smoking_vent den 1: never held up
  [PASS] MW temple_steps den 1: down to its door and out again
  [PASS] MW4 temple_steps den 1: never held up
  [PASS] MW temple_steps deep_delve 6: down to its door and out again
  [PASS] MW4 temple_steps deep_delve 6: never held up
  [PASS] MW tower_door deep_delve 6: down to its door and out again
  [PASS] MW4 tower_door deep_delve 6: never held up
  [PASS] MW tower_door hold 1: down to its door and out again
  [PASS] MW4 tower_door hold 1: never held up
  [PASS] MW warren_hole hold 1: down to its door and out again
  [PASS] MW4 warren_hole hold 1: never held up
  [PASS] MW warren_hole delve 3: down to its door and out again
  [PASS] MW4 warren_hole delve 3: never held up
  [PASS] MW ziggurat_door delve 3: down to its door and out again
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
  [FAIL] MW6 every material of every mouth is there -- ["bone_chapel: slate", "buried_street: ochre", "library_door: whitewash", "library_door: rpaint", "mausoleum_door: whitewash", "roost_ledge: ochre", "shrine_porch: slate", "ziggurat_door: rpaint"]
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of altar_ring is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 141/142 PASS, 1 FAIL
```

**test_every_script_loads** (rc=0, 145 s)
```
```

**test_region_entrances** (rc=0, 592 s)
```
REGION ENTRANCES: PASS (104 passed, 0 failed)
```

**Closed 09:27 UTC: everything asked for has an answer.** Taken by GT8 whole, 08:25 UTC, before everything else on this box: test_db_mouths_walk, test_db_mouths, test_every_script_loads, test_site_dungeon_entrance (in parts by --id), test_region_entrances, then test_country_kept seeds 1, 2, 3.**
test_site_dungeon_entrance runs in four parts by --id, all 34 entrances whole (its own seeds and walks).

**test_db_mouths_walk: 141 of 142, red is MW6: seven mouths ask for materials that are not there.** Every mouth is walked into and none is held up (MW4), every step is one he walks up (MW5). The lines asked for, whole:
```
[PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
[FAIL] MW6 every material of every mouth is there -- ["bone_chapel: slate", "buried_street: ochre", "library_door: whitewash", "library_door: rpaint", "mausoleum_door: whitewash", "roost_ledge: ochre", "shrine_porch: slate", "ziggurat_door: rpaint"]
```
So slate, ochre, whitewash and rpaint are the four names without a material. test_db_mouths 13 of 13 and test_every_script_loads are green.

**All 34 entrances are green** (entrance_1 to _4: 213 rows), and test_region_entrances. The red MW6 above is mended on 8d17084f: 142 of 142 there (GT6, RES_1225_090056_dungeons_gt6).

**test_country_kept, seeds 1 and 2: all 27 rows green each, but the suite never ends,** so its table row says no verdict: after them it goes on to the travelled journeys, whose files are not on this branch, runs into a SCRIPT ERROR of its own (test_country_kept.gd:192, a Dictionary from Nil) and hangs. GT8 stopped it. Seed 3 did not begin here. GT10 has the three seeds green on 8d17084f and the travelled ones explained (RES_1225_090056_dungeons_gt10).

