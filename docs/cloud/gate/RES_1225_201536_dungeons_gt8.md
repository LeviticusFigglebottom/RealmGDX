# Result 1225_201536_dungeons_gt8 (final, 20:37 UTC, by GT8)
- branch: claude/prod-mouths-ten@81b27633; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| bake | PASS | 0 | 636 | 0 | 0 |
| test_db_mouths | PASS | 0 | 234 | 0 | 0 |
| test_db_mouths_walk | **FAIL** | 1 | 327 | 0 | 0 |

**bake** (rc=0, 636 s)
```
```

**test_db_mouths** (rc=0, 234 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] MO1 27 pieces in their later look stand on the ground of their row
  [PASS] F1 planted: a later look a metre and a half wider than its row is caught
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] F5 planted: a mouth said to be at its forecourt only leaves him without a key at the foot of 12 stairs
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
SUMMARY: 16/16 PASS, 0 FAIL
```

**test_db_mouths_walk** (rc=1, 327 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MW altar_ring hold 1: down to its door and out again, the later look
  [PASS] MW4 altar_ring hold 1: never held up
  [PASS] MW7 altar_ring hold 1: over its hill, and under it at the door
  [FAIL] MW3 planted: a hill that knows of no passage under it is told
  [PASS] MW altar_ring delve 3: down to its door and out again, the later look
  [PASS] MW4 altar_ring delve 3: never held up
  [PASS] MW7 altar_ring delve 3: over its hill, and under it at the door
  [PASS] MW barrow_mound delve 3: down to its door and out again, the later look
  [PASS] MW4 barrow_mound delve 3: never held up
  [PASS] MW7 barrow_mound delve 3: over its hill, and under it at the door
  [PASS] MW barrow_mound den 1: down to its door and out again, the later look
  [PASS] MW4 barrow_mound den 1: never held up
  [PASS] MW7 barrow_mound den 1: over its hill, and under it at the door
  [PASS] MW black_tower den 1: down to its door and out again, the later look
  [PASS] MW4 black_tower den 1: never held up
  [PASS] MW7 black_tower den 1: over its hill, and under it at the door
  [PASS] MW black_tower deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 black_tower deep_delve 6: never held up
  [PASS] MW7 black_tower deep_delve 6: over its hill, and under it at the door
  [PASS] MW blight_crater deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 blight_crater deep_delve 6: never held up
  [FAIL] MW7 blight_crater deep_delve 6: over its hill, and under it at the door -- 4.56 m short of above the door, at (-0.12, 0.01, -8.05)
  [PASS] MW blight_crater hold 1: down to its door and out again, the later look
  [PASS] MW4 blight_crater hold 1: never held up
  [PASS] MW7 blight_crater hold 1: over its hill, and under it at the door
  [PASS] MW bone_chapel hold 1: down to its door and out again, the later look
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW7 bone_chapel hold 1: over its hill, and under it at the door
  [PASS] MW bone_chapel delve 3: down to its door and out again, the later look
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW7 bone_chapel delve 3: over its hill, and under it at the door
  [PASS] MW buried_street delve 3: down to its door and out again, the later look
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW7 buried_street delve 3: over its hill, and under it at the door
  [PASS] MW buried_street den 1: down to its door and out again, the later look
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW7 buried_street den 1: over its hill, and under it at the door
  [PASS] MW cave_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW7 cave_mouth den 1: over its hill, and under it at the door
  [PASS] MW cave_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW7 cave_mouth deep_delve 6: over its hill, and under it at the door
  [PASS] MW crypt_stair deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 crypt_stair deep_delve 6: never held up
  [FAIL] MW7 crypt_stair deep_delve 6: over its hill, and under it at the door -- 1.42 m short of above the door, at (0.0, 0.24, -4.54)
  [PASS] MW crypt_stair hold 1: down to its door and out again, the later look
  [PASS] MW4 crypt_stair hold 1: never held up
  [PASS] MW7 crypt_stair hold 1: over its hill, and under it at the door
  [PASS] MW drowned_shaft hold 1: down to its door and out again, the later look
  [PASS] MW4 drowned_shaft hold 1: never held up
  [FAIL] MW7 drowned_shaft hold 1: over its hill, and under it at the door -- 0.91 m short of above the door, at (0.0, 0.02, -4.92)
  [PASS] MW drowned_shaft delve 3: down to its door and out again, the later look
  [PASS] MW4 drowned_shaft delve 3: never held up
  [FAIL] MW7 drowned_shaft delve 3: over its hill, and under it at the door -- 0.92 m short of above the door, at (0.0, 0.02, -5.35)
  [PASS] MW gaol_hatch delve 3: down to its door and out again, the later look
  [PASS] MW4 gaol_hatch delve 3: never held up
  [FAIL] MW7 gaol_hatch delve 3: over its hill, and under it at the door -- 0.92 m short of above the door, at (0.0, 0.02, -5.67)
  [PASS] MW gaol_hatch den 1: down to its door and out again, the later look
  [PASS] MW4 gaol_hatch den 1: never held up
  [FAIL] MW7 gaol_hatch den 1: over its hill, and under it at the door -- 0.91 m short of above the door, at (0.0, 0.02, -4.91)
  [PASS] MW geode_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 geode_mouth den 1: never held up
  [PASS] MW7 geode_mouth den 1: over its hill, and under it at the door
  [PASS] MW geode_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 geode_mouth deep_delve 6: never held up
  [PASS] MW7 geode_mouth deep_delve 6: over its hill, and under it at the door
  [PASS] MW hive_mound deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 hive_mound deep_delve 6: never held up
  [FAIL] MW7 hive_mound deep_delve 6: over its hill, and under it at the door -- 2.93 m short of above the door, at (-0.33, 0.63, -5.54)
  [PASS] MW hive_mound hold 1: down to its door and out again, the later look
  [PASS] MW4 hive_mound hold 1: never held up
  [PASS] MW7 hive_mound hold 1: over its hill, and under it at the door
  [PASS] MW ice_mouth delve 3: down to its door and out again, the later look
  [PASS] MW4 ice_mouth delve 3: never held up
  [FAIL] MW7 ice_mouth delve 3: over its hill, and under it at the door -- 1.79 m short of above the door, at (0.0, 0.07, -4.79)
  [PASS] MW ice_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 ice_mouth den 1: never held up
  [FAIL] MW7 ice_mouth den 1: over its hill, and under it at the door -- 1.53 m short of above the door, at (-0.1, 0.03, -4.4)
  [PASS] MW lair_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 lair_mouth den 1: never held up
  [FAIL] MW7 lair_mouth den 1: over its hill, and under it at the door -- 1.03 m short of above the door, at (0.0, 0.0, -5.85)
  [PASS] MW lair_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 lair_mouth deep_delve 6: never held up
  [PASS] MW7 lair_mouth deep_delve 6: over its hill, and under it at the door
  [PASS] MW lava_tube_mouth deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 lava_tube_mouth deep_delve 6: never held up
  [PASS] MW7 lava_tube_mouth deep_delve 6: over its hill, and under it at the door
  [PASS] MW lava_tube_mouth hold 1: down to its door and out again, the later look
  [PASS] MW4 lava_tube_mouth hold 1: never held up
  [PASS] MW7 lava_tube_mouth hold 1: over its hill, and under it at the door
  [PASS] MW library_door hold 1: down to its door and out again, the later look
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW7 library_door hold 1: over its hill, and under it at the door
  [PASS] MW library_door delve 3: down to its door and out again, the later look
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW7 library_door delve 3: over its hill, and under it at the door
  [PASS] MW manor_steps delve 3: down to its door and out again, the later look
  [PASS] MW4 manor_steps delve 3: never held up
  [FAIL] MW7 manor_steps delve 3: over its hill, and under it at the door -- 2.29 m short of above the door, at (0.0, 0.0, -4.91)
  [PASS] MW manor_steps den 1: down to its door and out again, the later look
  [PASS] MW4 manor_steps den 1: never held up
  [FAIL] MW7 manor_steps den 1: over its hill, and under it at the door -- 1.35 m short of above the door, at (0.0, 0.07, -4.48)
  [PASS] MW mausoleum_door den 1: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW7 mausoleum_door den 1: over its hill, and under it at the door
  [PASS] MW mausoleum_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [FAIL] MW7 mausoleum_door deep_delve 6: over its hill, and under it at the door -- 1.86 m short of above the door, at (-0.01, 0.24, -4.92)
  [PASS] MW mine_adit deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 mine_adit deep_delve 6: never held up
  [PASS] MW7 mine_adit deep_delve 6: over its hill, and under it at the door
  [PASS] MW mine_adit hold 1: down to its door and out again, the later look
  [PASS] MW4 mine_adit hold 1: never held up
  [PASS] MW7 mine_adit hold 1: over its hill, and under it at the door
  [PASS] MW nest_hole hold 1: down to its door and out again, the later look
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW7 nest_hole hold 1: over its hill, and under it at the door
  [PASS] MW nest_hole delve 3: down to its door and out again, the later look
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW7 nest_hole delve 3: over its hill, and under it at the door
  [PASS] MW roost_ledge delve 3: down to its door and out again, the later look
  [PASS] MW4 roost_ledge delve 3: never held up
  [FAIL] MW7 roost_ledge delve 3: over its hill, and under it at the door -- 1.16 m short of above the door, at (0.08, 0.05, -6.17)
  [PASS] MW roost_ledge den 1: down to its door and out again, the later look
  [PASS] MW4 roost_ledge den 1: never held up
  [FAIL] MW7 roost_ledge den 1: over its hill, and under it at the door -- 1.12 m short of above the door, at (0.21, 0.07, -6.04)
  [PASS] MW root_door den 1: down to its door and out again, the later look
  [PASS] MW4 root_door den 1: never held up
  [PASS] MW7 root_door den 1: over its hill, and under it at the door
  [PASS] MW root_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 root_door deep_delve 6: never held up
  [PASS] MW7 root_door deep_delve 6: over its hill, and under it at the door
  [PASS] MW ruined_stair deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 ruined_stair deep_delve 6: never held up
  [FAIL] MW7 ruined_stair deep_delve 6: over its hill, and under it at the door -- 2.85 m short of above the door, at (0.0, 0.01, -5.22)
  [PASS] MW ruined_stair hold 1: down to its door and out again, the later look
  [PASS] MW4 ruined_stair hold 1: never held up
  [FAIL] MW7 ruined_stair hold 1: over its hill, and under it at the door -- 1.47 m short of above the door, at (0.0, 0.07, -4.54)
  [PASS] MW sap_head hold 1: down to its door and out again, the later look
  [PASS] MW4 sap_head hold 1: never held up
  [PASS] MW7 sap_head hold 1: over its hill, and under it at the door
  [PASS] MW sap_head delve 3: down to its door and out again, the later look
  [PASS] MW4 sap_head delve 3: never held up
  [PASS] MW7 sap_head delve 3: over its hill, and under it at the door
  [PASS] MW sea_cave_mouth delve 3: down to its door and out again, the later look
  [PASS] MW4 sea_cave_mouth delve 3: never held up
  [FAIL] MW7 sea_cave_mouth delve 3: over its hill, and under it at the door -- 1.78 m short of above the door, at (0.0, 0.01, -5.04)
  [PASS] MW sea_cave_mouth den 1: down to its door and out again, the later look
  [PASS] MW4 sea_cave_mouth den 1: never held up
  [FAIL] MW7 sea_cave_mouth den 1: over its hill, and under it at the door -- 1.85 m short of above the door, at (0.0, 0.0, -4.79)
  [PASS] MW sewer_grate den 1: down to its door and out again, the later look
  [PASS] MW4 sewer_grate den 1: never held up
  [FAIL] MW7 sewer_grate den 1: over its hill, and under it at the door -- at the door, (0.0, -2.94, -1.81), he is taken for one buried in the hill
  [PASS] MW sewer_grate deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 sewer_grate deep_delve 6: never held up
  [FAIL] MW7 sewer_grate deep_delve 6: over its hill, and under it at the door -- at the door, (0.0, -2.94, -0.75), he is taken for one buried in the hill
  [PASS] MW shrine_porch deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW7 shrine_porch deep_delve 6: over its hill, and under it at the door
  [PASS] MW shrine_porch hold 1: down to its door and out again, the later look
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW7 shrine_porch hold 1: over its hill, and under it at the door
  [PASS] MW sink_pit hold 1: down to its door and out again, the later look
  [PASS] MW4 sink_pit hold 1: never held up
  [PASS] MW7 sink_pit hold 1: over its hill, and under it at the door
  [PASS] MW sink_pit delve 3: down to its door and out again, the later look
  [PASS] MW4 sink_pit delve 3: never held up
  [PASS] MW7 sink_pit delve 3: over its hill, and under it at the door
  [PASS] MW smoking_vent delve 3: down to its door and out again, the later look
  [PASS] MW4 smoking_vent delve 3: never held up
  [FAIL] MW7 smoking_vent delve 3: over its hill, and under it at the door -- 2.10 m short of above the door, at (0.0, 0.0, -5.23)
  [PASS] MW smoking_vent den 1: down to its door and out again, the later look
  [PASS] MW4 smoking_vent den 1: never held up
  [PASS] MW7 smoking_vent den 1: over its hill, and under it at the door
  [PASS] MW temple_steps den 1: down to its door and out again, the later look
  [PASS] MW4 temple_steps den 1: never held up
  [FAIL] MW7 temple_steps den 1: over its hill, and under it at the door -- 3.42 m short of above the door, at (-0.04, 1.36, -6.61)
  [PASS] MW temple_steps deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 temple_steps deep_delve 6: never held up
  [PASS] MW7 temple_steps deep_delve 6: over its hill, and under it at the door
  [PASS] MW tower_door deep_delve 6: down to its door and out again, the later look
  [PASS] MW4 tower_door deep_delve 6: never held up
  [PASS] MW7 tower_door deep_delve 6: over its hill, and under it at the door
  [PASS] MW tower_door hold 1: down to its door and out again, the later look
  [PASS] MW4 tower_door hold 1: never held up
  [FAIL] MW7 tower_door hold 1: over its hill, and under it at the door -- 1.01 m short of above the door, at (0.13, 0.1, -4.7)
  [PASS] MW warren_hole hold 1: down to its door and out again, the later look
  [PASS] MW4 warren_hole hold 1: never held up
  [PASS] MW7 warren_hole hold 1: over its hill, and under it at the door
  [PASS] MW warren_hole delve 3: down to its door and out again, the later look
  [PASS] MW4 warren_hole delve 3: never held up
  [PASS] MW7 warren_hole delve 3: over its hill, and under it at the door
  [PASS] MW ziggurat_door delve 3: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW ziggurat_door den 1: down to its door and out again, the later look
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (12 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of altar_ring is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 178/203 PASS, 25 FAIL
```

**Taken by GT8, 20:16 UTC: test_db_mouths_walk, test_db_mouths.** What is not named here is not mine.

**(1) bake_mouths.gd ran once (636 s): `BAKED 1428 pieces in 588 s`. The file is on branch `claude/cloud-gt8-mouth-pieces`, commit 34177d4cf6 (81b27633 and this one file: data/themes/fantasy/dungeons/mouth_pieces.json, 94299 bytes, 156 lines more).** It is not under docs/cloud/gate/files, because GT8 may push only its RES and STATUS files to the hub. Take it with `git checkout 34177d4cf6 -- data/themes/fantasy/dungeons/mouth_pieces.json`.

**(2) with the baked file in place: test_db_mouths 16/16. test_db_mouths_walk (look=2) 178 of 203: every MW row is green (66 ways down to the door and out again; 13 of those rows were red on 1d8729a2). The 25 red ones are 24 of MW7 (over the hill) and the plant MW3 'a hill that knows of no passage under it'.** Whole:
```
  [FAIL] MW3 planted: a hill that knows of no passage under it is told
  [FAIL] MW7 blight_crater deep_delve 6: over its hill, and under it at the door -- 4.56 m short of above the door, at (-0.12, 0.01, -8.05)
  [FAIL] MW7 crypt_stair deep_delve 6: over its hill, and under it at the door -- 1.42 m short of above the door, at (0.0, 0.24, -4.54)
  [FAIL] MW7 drowned_shaft hold 1: over its hill, and under it at the door -- 0.91 m short of above the door, at (0.0, 0.02, -4.92)
  [FAIL] MW7 drowned_shaft delve 3: over its hill, and under it at the door -- 0.92 m short of above the door, at (0.0, 0.02, -5.35)
  [FAIL] MW7 gaol_hatch delve 3: over its hill, and under it at the door -- 0.92 m short of above the door, at (0.0, 0.02, -5.67)
  [FAIL] MW7 gaol_hatch den 1: over its hill, and under it at the door -- 0.91 m short of above the door, at (0.0, 0.02, -4.91)
  [FAIL] MW7 hive_mound deep_delve 6: over its hill, and under it at the door -- 2.93 m short of above the door, at (-0.33, 0.63, -5.54)
  [FAIL] MW7 ice_mouth delve 3: over its hill, and under it at the door -- 1.79 m short of above the door, at (0.0, 0.07, -4.79)
  [FAIL] MW7 ice_mouth den 1: over its hill, and under it at the door -- 1.53 m short of above the door, at (-0.1, 0.03, -4.4)
  [FAIL] MW7 lair_mouth den 1: over its hill, and under it at the door -- 1.03 m short of above the door, at (0.0, 0.0, -5.85)
  [FAIL] MW7 manor_steps delve 3: over its hill, and under it at the door -- 2.29 m short of above the door, at (0.0, 0.0, -4.91)
  [FAIL] MW7 manor_steps den 1: over its hill, and under it at the door -- 1.35 m short of above the door, at (0.0, 0.07, -4.48)
  [FAIL] MW7 mausoleum_door deep_delve 6: over its hill, and under it at the door -- 1.86 m short of above the door, at (-0.01, 0.24, -4.92)
  [FAIL] MW7 roost_ledge delve 3: over its hill, and under it at the door -- 1.16 m short of above the door, at (0.08, 0.05, -6.17)
  [FAIL] MW7 roost_ledge den 1: over its hill, and under it at the door -- 1.12 m short of above the door, at (0.21, 0.07, -6.04)
  [FAIL] MW7 ruined_stair deep_delve 6: over its hill, and under it at the door -- 2.85 m short of above the door, at (0.0, 0.01, -5.22)
  [FAIL] MW7 ruined_stair hold 1: over its hill, and under it at the door -- 1.47 m short of above the door, at (0.0, 0.07, -4.54)
  [FAIL] MW7 sea_cave_mouth delve 3: over its hill, and under it at the door -- 1.78 m short of above the door, at (0.0, 0.01, -5.04)
  [FAIL] MW7 sea_cave_mouth den 1: over its hill, and under it at the door -- 1.85 m short of above the door, at (0.0, 0.0, -4.79)
  [FAIL] MW7 sewer_grate den 1: over its hill, and under it at the door -- at the door, (0.0, -2.94, -1.81), he is taken for one buried in the hill
  [FAIL] MW7 sewer_grate deep_delve 6: over its hill, and under it at the door -- at the door, (0.0, -2.94, -0.75), he is taken for one buried in the hill
  [FAIL] MW7 smoking_vent delve 3: over its hill, and under it at the door -- 2.10 m short of above the door, at (0.0, 0.0, -5.23)
  [FAIL] MW7 temple_steps den 1: over its hill, and under it at the door -- 3.42 m short of above the door, at (-0.04, 1.36, -6.61)
  [FAIL] MW7 tower_door hold 1: over its hill, and under it at the door -- 1.01 m short of above the door, at (0.13, 0.1, -4.7)
SUMMARY: 178/203 PASS, 25 FAIL
```

