# Result 1223_015353_worldgen, all but test_finished_houses (in parts, 02:54 UTC, by GT3; that one is GT4's)
- branch: claude/prod-worldgen-near @ cbc5deff; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside; SCRIPT ERROR 4
- It compiles: region_pager.gd and the 427 other scripts of game/world, scenes, ui, ai and combat (without tests and tools) load and can be instantiated, 47 s in one process.
- test_loading_veil is not on this branch. test_region_sweep runs on 5a25641f instead (020322).

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_finished_houses | **red** | 28 | 0.8 |
| test_region_far | **red** | 201 | 4.0 |
| test_region_sites | PASS | 145 | 2.1 |
| test_country_holds, cold | **red** | 465 | 4.9 |
| test_town_variants | PASS | 12 | 0.6 |
| test_settlement_people | PASS | 16 | 0.6 |
| test_region_stream_cost | killed for memory here | 194 | 3.8 |
| test_settlement_build | PASS | 118 | 4.0 |
| test_settlement_dress | PASS | 31 | 0.6 |
| test_arrival_card | PASS | 2 | 0.0 |
| test_settlement_services | PASS | 64 | 1.2 |
| test_region_safety | PASS | 355 | 3.4 |
| test_settlement_doors | PASS | 303 | 3.3 |
| test_country_holds | **red** | 387 | 5.1 |
| memory_walks~2 | PASS | 667 | 0.0 |
| test_region_stream_cost~2 | PASS | 215 | 5.1 |

test_finished_houses, every line:
```
ok   F1 a grown house goes to disk (2709 KB)
ok   F1 it comes back in 243 ms (grown: 3616) and asks nothing of the card
ok   F1 the same house: surfaces, collision, lights, door and far mesh
ok   F1 its surfaces are held once, where they can be put away
ok   F1 what came from disk is not written again
ok   F2 planted, a file cut short: grown anew, the same house
ok   F2 planted, a file one byte changed: grown anew, the same house
ok   F2 planted, a file empty: grown anew, the same house
ok   F2 planted, a file another version: grown anew, the same house
ok   F4 kept without a far mesh: a town grows it again with one
ok   F5 another build does not find it
ok   F6 two places of one kind and seed told differently are two files
ok   F7 a prop's surfaces are its mesh's, and no mesh stays
ok   F7 planted, not on disk: it stays
ok   F7 it is named once for the disk, and goes there
ok   F7 planted, asked for just now: it stays
ok   F7 idle and on disk: it goes
FAIL F7 asked for again it comes from disk, the same
ok   F3 under its size nothing goes, however many files
ok   F3 over it the longest unused go; the oldest of all stays, this journey uses it
ok   F3 planted, not marked as used: it goes
FINISHED HOUSES: FAIL (20/21)
```

test_region_far:
```
FAIL the farmstead live (merge_sites true): 10 draw calls if merged per material (8 meshes; 5 of them cast shadows, a draw per cascade each), 10 each part its own mesh (8 meshes, 5 casting); built in 85.1 ms on the worker merged, 83.9 ms per part
REGION FAR: 1 FAILED (26 checks)
```

test_country_holds, cold, every line:
```
ERROR: Couldn't open directory at path "user://cache".
   at: get_files_at (core/io/dir_access.cpp:574)
   GDScript backtrace (most recent call first):
       [0] _run (res://world/region/tests/test_country_holds.gd:107)
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 116.4 s; at most 36 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 22 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
FAIL C3 house by house it is the one made in plan order (15412 corners; no colour further off than 0.6953)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
FAIL C5 every site whole or a silhouette, never neither or both, in every frame of the ride (8 frames bad; first: settlement_hamlet_3_g-1_-2 both at 583 m)
     turned whole at (m): { "poi_shipwreck_319_-477": 496.499959723716, "settlement_hamlet_1_g0_2": 457.460694806322, "poi_waystation_-155_-564": 413.47530761949, "settlement_hamlet_2_c": 477.77106194243, "settlement_hamlet_2_g-1_-1": 533.456922951912, "settlement_hamlet_1_g1_0": 380.92220138113, "settlement_hamlet_1_g-1_0": 388.51416015625, "settlement_hamlet_1_c": 345.138384684789, "settlement_hamlet_1_g0_0": 362.849051661931, "poi_outlying_farm_-159_-647": 343.116567596742, "settlement_hamlet_1_g0_-1": 376.012306853073, "settlement_hamlet_1_g1_-1": 377.737685491005, "settlement_hamlet_1_g-1_-1": 390.954742431641, "settlement_hamlet_1_g2_-1": 404.792965787918, "settlement_hamlet_1_g-1_-2":
ok   C5 settlement_hamlet_1_c turned whole 345 m before the rider
FAIL C6 the second visit holds 27 houses at most, the first 36
ok   C6 home again, 19 and 18 houses are held (near home: 38); static memory 3567 and 3563 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@11993 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@11993 set down at (60.00, 26.75, -700.00) after 26.8 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 kinds of building have their timbers up. / What stands close by is being raised: 7 of 12 kinds of bu
ok   C7 the card says what is being built, in 14 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 26.9 s, and it stands whole
FAIL C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: FAIL (14/18)
```

test_country_holds, every line:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 77.4 s; at most 37 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 22 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
FAIL C3 house by house it is the one made in plan order (15412 corners; no colour further off than 0.6953)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
FAIL C5 every site whole or a silhouette, never neither or both, in every frame of the ride (9 frames bad; first: settlement_hamlet_3_g-1_-2 both at 583 m)
     turned whole at (m): { "poi_shipwreck_319_-477": 501.460060764884, "settlement_hamlet_1_g0_2": 478.363831607109, "poi_waystation_-155_-564": 427.450806277259, "settlement_hamlet_2_c": 479.828815426195, "settlement_hamlet_2_g-1_-1": 537.864136422838, "settlement_hamlet_1_g1_0": 432.771755425189, "settlement_hamlet_1_g-1_0": 442.407605822069, "settlement_hamlet_1_c": 423.574377425625, "settlement_hamlet_1_g0_0": 441.226238386061, "settlement_hamlet_1_g0_-1": 454.996042412183, "settlement_hamlet_1_g1_-1": 456.655304985413, "settlement_hamlet_1_g-1_-1": 469.899978637695, "settlement_hamlet_1_g-1_-2": 494.549865722656, "poi_hermit_hut_-84_-762": 506.872670652951, "settlement_hamlet_1_g2_-1":
ok   C5 settlement_hamlet_1_c turned whole 424 m before the rider
FAIL C6 the second visit holds 27 houses at most, the first 35
ok   C6 home again, 18 and 19 houses are held (near home: 38); static memory 3562 and 3545 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@12198 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12198 set down at (60.00, 26.75, -700.00) after 13.2 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 kinds of building have their timbers up. / What stands close by is being raised: 7 of 12 kinds of bu
ok   C7 the card says what is being built, in 14 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 13.2 s, and it stands whole
FAIL C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: FAIL (14/18)
```

memory_walk, the M lines without "card buffers":
```
=== place=home 02:23
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 1901 (peak so far 1953) video 0 (peak 0) buffers 0 textures 0 | nodes 6856 objects 24567
M    pager keeps (MB): [[278, "pages"], [278, "_all_blocks"], [278, "_near_blocks"], [278, "_quads"], [219, "site_runs"], [219, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[138, "_surfs"], [52, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [38, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 158 in the country's plan, 105 within 600 m of the player, 98 grown; growth or cache read median 406 ms, one in ten over 831, worst 1393; packed away 0 MB
M    houses held whole now: 98 of 98 known
M    prefabs 98, with their own mesh still 9; live blocks 34
rc 137
=== place=village:hearthfolk 02:25
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 1904 (peak so far 1955) video 0 (peak 0) buffers 0 textures 0 | nodes 6856 objects 24584
M    pager keeps (MB): [[279, "pages"], [279, "_all_blocks"], [279, "_near_blocks"], [279, "_quads"], [220, "site_runs"], [220, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[138, "_surfs"], [53, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 106 within 600 m of the player, 109 grown; growth or cache read median 161 ms, one in ten over 325, worst 1026; packed away 0 MB
M    houses held whole now: 109 of 109 known
M    prefabs 109, with their own mesh still 8; live blocks 34
M place village:hearthfolk hearthfolk village, 34 buildings, 652 m from home
M whole: true
M in the place |  | static 2148 (peak so far 2167) video 0 (peak 0) buffers 0 textures 0 | nodes 7394 objects 28614
M    pager keeps (MB): [[308, "pages"], [308, "_all_blocks"], [308, "_quads"], [217, "_near_blocks"], [190, "site_runs"], [190, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[220, "_surfs"], [66, "_prefabs"], [38, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 54 within 600 m of the player, 156 grown; growth or cache read median 166 ms, one in ten over 1081, worst 6497; packed away 0 MB
M    houses held whole now: 156 of 156 known
M    prefabs 156, with their own mesh still 12; live blocks 46
M after leaving |  | static 2102 (peak so far 2167) video 0 (peak 0) buffers 0 textures 0 | nodes 7108 objects 27446
M    pager keeps (MB): [[279, "pages"], [279, "_all_blocks"], [279, "_near_blocks"], [279, "_quads"], [220, "site_runs"], [220, "_by_need"], [40, "look"], [39, "places"], [39, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[220, "_surfs"], [66, "_prefabs"], [38, "_shapes"]]
M    overworld keeps (MB): [[87, "bank"], [40, "ring_look"], [39, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 171 in the country's plan, 106 within 600 m of the player, 156 grown; growth or cache read median 166 ms, one in ten over 1081, worst 6497; packed away 0 MB
M    houses held whole now: 156 of 156 known
M    prefabs 156, with their own mesh still 12; live blocks 37
rc 137
=== place=town:fjordfolk 02:28
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 2018 (peak so far 2165) video 0 (peak 0) buffers 0 textures 0 | nodes 6856 objects 24639
M    pager keeps (MB): [[281, "pages"], [281, "_all_blocks"], [281, "_near_blocks"], [281, "_quads"], [222, "site_runs"], [222, "_by_need"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[228, "_surfs"], [63, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 200 in the country's plan, 128 within 600 m of the player, 133 grown; growth or cache read median 131 ms, one in ten over 568, worst 2114; packed away 0 MB
M    houses held whole now: 133 of 133 known
M    prefabs 133, with their own mesh still 8; live blocks 34
M place town:fjordfolk fjordfolk town, 92 buildings, 652 m from home
M whole: true
M in the place |  | static 2281 (peak so far 2303) video 0 (peak 0) buffers 0 textures 0 | nodes 7334 objects 32609
M    pager keeps (MB): [[310, "pages"], [310, "_all_blocks"], [310, "_quads"], [219, "_near_blocks"], [192, "site_runs"], [192, "_by_need"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[254, "_surfs"], [81, "_prefabs"], [52, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 200 in the country's plan, 97 within 600 m of the player, 191 grown; growth or cache read median 131 ms, one in ten over 664, worst 2114; packed away 0 MB
M    houses held whole now: 191 of 191 known
M    prefabs 191, with their own mesh still 18; live blocks 46
M after leaving |  | static 2222 (peak so far 2303) video 0 (peak 0) buffers 0 textures 0 | nodes 7089 objects 30551
M    pager keeps (MB): [[281, "pages"], [281, "_all_blocks"], [281, "_near_blocks"], [281, "_quads"], [222, "site_runs"], [222, "_by_need"], [41, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[254, "_surfs"], [81, "_prefabs"], [52, "_shapes"]]
M    overworld keeps (MB): [[88, "bank"], [41, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 200 in the country's plan, 128 within 600 m of the player, 191 grown; growth or cache read median 131 ms, one in ten over 664, worst 2114; packed away 0 MB
M    houses held whole now: 191 of 191 known
M    prefabs 191, with their own mesh still 18; live blocks 37
rc 137
=== place=city:imperial 02:30
M menu |  | static 709 (peak so far 709) video 0 (peak 0) buffers 0 textures 0 | nodes 1463 objects 6525
M before (home) |  | static 2091 (peak so far 2141) video 0 (peak 0) buffers 0 textures 0 | nodes 6852 objects 24835
M    pager keeps (MB): [[282, "pages"], [282, "_all_blocks"], [282, "_near_blocks"], [282, "_quads"], [223, "site_runs"], [223, "_by_need"], [42, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[311, "_surfs"], [57, "_prefabs"], [27, "_shapes"]]
M    overworld keeps (MB): [[89, "bank"], [42, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 230 in the country's plan, 138 within 600 m of the player, 145 grown; growth or cache read median 114 ms, one in ten over 1114, worst 1566; packed away 0 MB
M    houses held whole now: 145 of 145 known
M    prefabs 145, with their own mesh still 8; live blocks 34
M place city:imperial imperial city, 169 buildings, 652 m from home
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array[int]'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array[int]'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array[int]'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array[int]'.
M whole: true
M in the place |  | static 2378 (peak so far 2412) video 0 (peak 0) buffers 0 textures 0 | nodes 7283 objects 32300
M    pager keeps (MB): [[311, "pages"], [311, "_all_blocks"], [311, "_quads"], [220, "_near_blocks"], [193, "site_runs"], [193, "_by_need"], [42, "look"], [40, "places"], [40, "roadside"], [33, "bel"]]
M    sites_kit keeps (MB): [[391, "_surfs"], [69, "_prefabs"], [38, "_shapes"]]
M    overworld keeps (MB): [[89, "bank"], [42, "ring_look"], [40, "home_flora"], [33, "landscape"], [31, "field"], [8, "dress"]]
M    design keeps (MB): [[33, "bel"]]
M    kinds: 230 in the country's plan, 126 within 600 m of the player, 230 grown; growth or cache read median 118 ms, one in ten over 1184, worst 1699; packed away 0 MB
M    houses held whole now: 230 of 230 known
M    prefabs 230, with their own mesh still 26; live blocks 46
M after leaving |  | static 2286 (peak so far 2412) video 0 (peak 0) buffers 0 textures 0 | nodes 7083 objects 28087
M    pager keeps (MB): [[282, "pages"], [282, "_all_blocks"], [282, "_near_blocks"], [282, "_quads"], [223, "site_runs"], [223, "_by_need"], [42, "look"], [40, "places"], [
```

- The memory walks print 4 SCRIPT ERROR (one a place):
```
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array[int]'.
          at: _M4CottageShell._wall (res://world/structures/m4_structure_builder.gd:837)
          GDScript backtrace (most recent call first):
              [0] _wall (res://world/structures/m4_structure_builder.gd:837)
              [1] build (res://world/structures/m4_structure_builder.gd:674)
```
- That is the game's own code, not the tool's: a cottage's wall asks for index 1 of a list with one entry, once for each journey begun in these runs.
