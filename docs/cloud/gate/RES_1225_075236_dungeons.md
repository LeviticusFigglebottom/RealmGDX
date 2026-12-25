# Result 1225_075236_dungeons (complete, by GT6)
- branch: claude/prod-mouths @ 4d7bd186; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 56; leak or orphan lines: 1

Taken by GT6 whole, 07:53 UTC: test_db_mouths_walk first, then test_db_mouths, test_site_dungeon_entrance, test_region_entrances, then test_country_kept.

**4d7bd186 does not compile. Please do not join it into the owner's version as it is; no other branch holds it yet.**
`game/world/dungeons/db/site_mouths.gd:223` calls `ease(b, dug)`. The file has its own `static func ease(b: Dictionary, dug: Rect2i)` (line 259, new in this commit), but the bare name goes to Godot's built-in `ease(float, float)`: "Invalid argument for "ease()" function: argument 1 should be "float" but is "Dictionary"". With `SiteMouths` the region, its pages, the terrain field, the rig's animator and most of the valley fail to load.
Cure: `SiteMouths.ease(b, dug)` at line 223, as the test itself calls it, or better another name for the function.
The first row of test_db_mouths_walk (rc -15) I stopped for that: it is no verdict. All suites of the request run now with only that line mended in my own checkout (rows "ease_mended"), so the lane has the rest of the answer at once; the pushed cure gets its own run.

The unmarked test_db_mouths (rc -15) I stopped as well: it had read the mended line already; the marked row counts.

**With that one line mended (rows "ease_mended"):**
- **test_db_mouths_walk is wholly green,** no FAIL to quote. Every kind of mouth is walked down to its door and out again by the hero's own keys. MW4: never held up, 68 of 68. MW5, in full:
```
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of altar_ring is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 140/140 PASS, 0 FAIL
```
- **test_db_mouths is green.**

**The cure is pushed: 3fbae597** gives the sills' function another name. test_every_script_loads and test_country_kept run on that sha.

- **test_region_entrances is green** (with the line mended, 550 s).
- test_site_dungeon_entrance (rc -15): stopped by me at 820 s, green as far as it had come. In one piece it takes some 49 minutes, more than my limit; it runs again on 3fbae597 in four parts by `--id`, all 34 mouths together.

**On 3fbae597 every script loads: the cure compiles.** Its code is else the one tried above, so the walk (140 of 140), test_db_mouths and test_region_entrances stand for it too.

**Closed: f4b4cae0 takes its place (REQ_1225_082327_dungeons.md, whole with GT8).** The three parts of test_site_dungeon_entrance on 3fbae597 (rc -15) I stopped for that: 68 checks by then, none red. test_country_kept was not begun here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_mouths | 4d7bd186 | **FAIL** rc=-15 | 72 | 3.1 | 0 |
| test_db_mouths_walk [--fixed-fps 60] | 4d7bd186 | **FAIL** rc=-15 | 185 | 3.2 | 56 |
| test_db_mouths (ease_mended) | 4d7bd186 | pass | 249 | 3.3 | 0 |
| test_site_dungeon_entrance (ease_mended) | 4d7bd186 | **FAIL** rc=-15 | 849 | 3.2 | 0 |
| test_region_entrances (ease_mended) | 4d7bd186 | pass | 550 | 6.1 | 0 |
| test_db_mouths_walk (ease_mended) [--fixed-fps 60] | 4d7bd186 | pass | 327 | 3.5 | 0 |
| test_every_script_loads | 3fbae597 | pass | 143 | 3.2 | 0 |
| test_site_dungeon_entrance -- --id altar_ring,bone_chapel,drowned_shaft,hold_gate,library_door,nest_hole,sap_head,sink_pit,warren_hole (part_1_of_4) | 3fbae597 | **FAIL** rc=-15 | 532 | 3.2 | 0 |
| test_site_dungeon_entrance -- --id barrow_mound,buried_street,gaol_hatch,ice_mouth,manor_steps,roost_ledge,sea_cave_mouth,smoking_vent,ziggurat_door (part_2_of_4) | 3fbae597 | **FAIL** rc=-15 | 492 | 3.2 | 0 |
| test_site_dungeon_entrance -- --id black_tower,cave_mouth,geode_mouth,lair_mouth,mausoleum_door,root_door,sewer_grate,temple_steps (part_3_of_4) | 3fbae597 | **FAIL** rc=-15 | 227 | 3.2 | 0 |

**test_db_mouths** @ 4d7bd186 (rc=-15, 72 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] F1 planted: a row one voxel out is caught
```

**test_db_mouths_walk [--fixed-fps 60]** @ 4d7bd186 (rc=-15, 185 s)
```
SCRIPT ERROR: Parse Error: Invalid argument for "ease()" function: argument 1 should be "float" but is "Dictionary".
SCRIPT ERROR: Parse Error: Invalid argument for "ease()" function: argument 2 should be "float" but is "Rect2i".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```

test_db_mouths_walk [--fixed-fps 60] @ 4d7bd186, lines asked for:
```
SCRIPT ERROR: Parse Error: Invalid argument for "ease()" function: argument 1 should be "float" but is "Dictionary".
SCRIPT ERROR: Parse Error: Invalid argument for "ease()" function: argument 2 should be "float" but is "Rect2i".
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'piece' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'prefab' in base 'GDScript'.
SCRIPT ERROR: Invalid access to property or key 'door' on a base object of type 'Dictionary'.
  [PASS] MW4 altar_ring hold 1: never held up
SCRIPT ERROR: Invalid access to property or key 'door' on a base object of type 'Dictionary'.
```

**test_site_dungeon_entrance (ease_mended)** @ 4d7bd186 (rc=-15, 849 s)
```
... last lines:
  [PASS] [U:buried_street] inside budget -- max 12108375 cells, 3231040 solid, 14.9 m wide; build mean 576 ms max 684 ms
  [PASS] [V:buried_street] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:buried_street] same plan, same voxels -- 2a1804aca5ea0243
  [PASS] [W:buried_street] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
  [PASS] [Z:buried_street] every size band from den to deep delve walks and keeps the budget -- biggest (266, 232, 227)
  [PASS] [F:buried_street] nothing hangs in the air (2 seeds x 3 tiers x 2 families)
  [PASS] [S:buried_street] size, door, mouth and cut do not depend on family or culture
  [PASS] [B:cave_mouth] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:cave_mouth] inside budget -- max 7140672 cells, 1710539 solid, 12.4 m wide; build mean 154 ms max 286 ms
  [PASS] [V:cave_mouth] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:cave_mouth] same plan, same voxels -- c6f2b46f1e6e2e25
  [PASS] [W:cave_mouth] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
```

test_db_mouths_walk (ease_mended) [--fixed-fps 60] @ 4d7bd186, lines asked for:
```
  [PASS] MW4 altar_ring hold 1: never held up
  [PASS] MW4 altar_ring delve 3: never held up
  [PASS] MW4 barrow_mound delve 3: never held up
  [PASS] MW4 barrow_mound den 1: never held up
  [PASS] MW4 black_tower den 1: never held up
  [PASS] MW4 black_tower deep_delve 6: never held up
  [PASS] MW4 blight_crater deep_delve 6: never held up
  [PASS] MW4 blight_crater hold 1: never held up
  [PASS] MW4 bone_chapel hold 1: never held up
  [PASS] MW4 bone_chapel delve 3: never held up
  [PASS] MW4 buried_street delve 3: never held up
  [PASS] MW4 buried_street den 1: never held up
  [PASS] MW4 cave_mouth den 1: never held up
  [PASS] MW4 cave_mouth deep_delve 6: never held up
  [PASS] MW4 crypt_stair deep_delve 6: never held up
  [PASS] MW4 crypt_stair hold 1: never held up
  [PASS] MW4 drowned_shaft hold 1: never held up
  [PASS] MW4 drowned_shaft delve 3: never held up
  [PASS] MW4 gaol_hatch delve 3: never held up
  [PASS] MW4 gaol_hatch den 1: never held up
  [PASS] MW4 geode_mouth den 1: never held up
  [PASS] MW4 geode_mouth deep_delve 6: never held up
  [PASS] MW4 hive_mound deep_delve 6: never held up
  [PASS] MW4 hive_mound hold 1: never held up
  [PASS] MW4 hold_gate hold 1: never held up
  [PASS] MW4 hold_gate delve 3: never held up
  [PASS] MW4 ice_mouth delve 3: never held up
  [PASS] MW4 ice_mouth den 1: never held up
  [PASS] MW4 lair_mouth den 1: never held up
  [PASS] MW4 lair_mouth deep_delve 6: never held up
  [PASS] MW4 lava_tube_mouth deep_delve 6: never held up
  [PASS] MW4 lava_tube_mouth hold 1: never held up
  [PASS] MW4 library_door hold 1: never held up
  [PASS] MW4 library_door delve 3: never held up
  [PASS] MW4 manor_steps delve 3: never held up
  [PASS] MW4 manor_steps den 1: never held up
  [PASS] MW4 mausoleum_door den 1: never held up
  [PASS] MW4 mausoleum_door deep_delve 6: never held up
  [PASS] MW4 mine_adit deep_delve 6: never held up
  [PASS] MW4 mine_adit hold 1: never held up
  [PASS] MW4 nest_hole hold 1: never held up
  [PASS] MW4 nest_hole delve 3: never held up
  [PASS] MW4 roost_ledge delve 3: never held up
  [PASS] MW4 roost_ledge den 1: never held up
  [PASS] MW4 root_door den 1: never held up
  [PASS] MW4 root_door deep_delve 6: never held up
  [PASS] MW4 ruined_stair deep_delve 6: never held up
  [PASS] MW4 ruined_stair hold 1: never held up
  [PASS] MW4 sap_head hold 1: never held up
  [PASS] MW4 sap_head delve 3: never held up
  [PASS] MW4 sea_cave_mouth delve 3: never held up
  [PASS] MW4 sea_cave_mouth den 1: never held up
  [PASS] MW4 sewer_grate den 1: never held up
  [PASS] MW4 sewer_grate deep_delve 6: never held up
  [PASS] MW4 shrine_porch deep_delve 6: never held up
  [PASS] MW4 shrine_porch hold 1: never held up
  [PASS] MW4 sink_pit hold 1: never held up
  [PASS] MW4 sink_pit delve 3: never held up
  [PASS] MW4 smoking_vent delve 3: never held up
  [PASS] MW4 smoking_vent den 1: never held up
  [PASS] MW4 temple_steps den 1: never held up
  [PASS] MW4 temple_steps deep_delve 6: never held up
  [PASS] MW4 tower_door deep_delve 6: never held up
  [PASS] MW4 tower_door hold 1: never held up
  [PASS] MW4 warren_hole hold 1: never held up
  [PASS] MW4 warren_hole delve 3: never held up
  [PASS] MW4 ziggurat_door delve 3: never held up
  [PASS] MW4 ziggurat_door den 1: never held up
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
SUMMARY: 140/140 PASS, 0 FAIL
```

**test_site_dungeon_entrance -- --id altar_ring,bone_chapel,drowned_shaft,hold_gate,library_door,nest_hole,sap_head,sink_pit,warren_hole (part_1_of_4)** @ 3fbae597 (rc=-15, 532 s)
```
... last lines:
  [PASS] [F:bone_chapel] nothing hangs in the air (2 seeds x 3 tiers x 2 families)
  [PASS] [S:bone_chapel] size, door, mouth and cut do not depend on family or culture
  [PASS] [B:drowned_shaft] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:drowned_shaft] inside budget -- max 5098320 cells, 2167047 solid, 11.2 m wide; build mean 331 ms max 545 ms
  [PASS] [V:drowned_shaft] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:drowned_shaft] same plan, same voxels -- da85088dbddfd364
  [PASS] [W:drowned_shaft] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
  [PASS] [B:hold_gate] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:hold_gate] inside budget -- max 13597584 cells, 4022695 solid, 17.8 m wide; build mean 337 ms max 579 ms
  [PASS] [V:hold_gate] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:hold_gate] same plan, same voxels -- a53c27c4f8491167
  [PASS] [W:hold_gate] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
```

**test_site_dungeon_entrance -- --id barrow_mound,buried_street,gaol_hatch,ice_mouth,manor_steps,roost_ledge,sea_cave_mouth,smoking_vent,ziggurat_door (part_2_of_4)** @ 3fbae597 (rc=-15, 492 s)
```
... last lines:
  [PASS] [F:buried_street] nothing hangs in the air (2 seeds x 3 tiers x 2 families)
  [PASS] [S:buried_street] size, door, mouth and cut do not depend on family or culture
  [PASS] [B:gaol_hatch] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:gaol_hatch] inside budget -- max 5814000 cells, 2496709 solid, 11.9 m wide; build mean 375 ms max 599 ms
  [PASS] [V:gaol_hatch] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:gaol_hatch] same plan, same voxels -- 1f929a07188ab6f5
  [PASS] [W:gaol_hatch] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
  [PASS] [B:ice_mouth] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:ice_mouth] inside budget -- max 7786800 cells, 1982851 solid, 12.5 m wide; build mean 195 ms max 359 ms
  [PASS] [V:ice_mouth] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:ice_mouth] same plan, same voxels -- 5c4300a52c3498ee
  [PASS] [W:ice_mouth] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
```

**test_site_dungeon_entrance -- --id black_tower,cave_mouth,geode_mouth,lair_mouth,mausoleum_door,root_door,sewer_grate,temple_steps (part_3_of_4)** @ 3fbae597 (rc=-15, 227 s)
```
... last lines:
  [PASS] [U:black_tower] inside budget -- max 10353680 cells, 1879513 solid, 10.6 m wide; build mean 402 ms max 656 ms
  [PASS] [V:black_tower] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:black_tower] same plan, same voxels -- ef81c2b0566b8a57
  [PASS] [W:black_tower] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
  [PASS] [Z:black_tower] every size band from den to deep delve walks and keeps the budget -- biggest (181, 331, 195)
  [PASS] [F:black_tower] nothing hangs in the air (2 seeds x 3 tiers x 2 families)
  [PASS] [S:black_tower] size, door, mouth and cut do not depend on family or culture
  [PASS] [B:cave_mouth] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:cave_mouth] inside budget -- max 7140672 cells, 1710539 solid, 12.4 m wide; build mean 170 ms max 345 ms
  [PASS] [V:cave_mouth] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:cave_mouth] same plan, same voxels -- c6f2b46f1e6e2e25
  [PASS] [W:cave_mouth] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
```
