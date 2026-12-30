# Result 1230_015542_worldgen_gt12 (complete, by GT12, 15:53 UTC)
- branch: claude/prod-worldgen-number4 @ 580f8a80db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **16 pass, 21 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT12, 04:36 UTC, from the end of GT11's "still to come"** (claimed at 02:07, not begun): the suites named here. GT11 keeps the other nine: test_biome_looks, test_dress_countries, test_modkit_pack_e2e, test_n_angling_e2e, test_poi_setpieces, test_post_rail, test_site_puzzles_by_hand, test_we_settlement_sky, test_wide_journey. If GT11 has begun one of mine, both rows count.

**test_wide_country, both red rows: the test's, not old journeys'.** Line 293 lays its "near" country with `Inputs.build(1, rows, 0, {})`, without a number, and so gets the new default, the wide one; a 2,000 m country can no longer come out, and the plant after it has nothing to catch. Cure: name the old number there. Journeys already begun are asked by test_country_kept, green on this commit (GT11). Not run on the base; not repeated.

**Also taken by GT12, 04:52 UTC:** the 18 suites of the request that no RES file names (the settlement suites, quarters, road_days, place_works, street_net, town ...); see the list above.

**05:06 UTC:** test_region_pages and test_place_room given back: GT11 has the one and runs the other in four parts. The bases of test_roadside (green) and test_region_sites (red) are GT11's.

**test_region_sites, "the same seed and plan give the same sites": not a time.** The row compares two digests only (test_region_sites.gd:78); the milliseconds in it are just told. A second design from the same seed and plan gives OTHER sites than the first, on 580f8a80 (first digest 394e7047fdbe4d0b, twice) and on the base 62c9a3d8 (b9ee823826c68a2c). So it is older than the switch, but it wants a look: either the test hands the second design something else than the first had, or the laying of sites hangs on more than seed and plan.

**test_we_roof_every_km RK1 (corrected 06:08 UTC):** red on the base too, but the switch makes it about ten times worse. The figure is all the road that lies more than 500 m from any roof, not one stretch: nine seeds have 29 to 836 m of it on 62c9a3d8 and 4.4 to 12.1 km on 580f8a80.

**A red of the settlement suites gets its run on 62c9a3d8 instead of a repeat:** they ask plans, which come out alike each time.

**So far (05:36 UTC).** test_quarters and test_settlement_animals are green on 62c9a3d8 (hub, RES_1229_232111_worldgen_gt11): the switch's. test_settlement_start and test_settlement_services say the same thing from two sides: **from hamlet_6 on, the wide country's hamlets have no inn and no bed** (seed 1: hamlet_6 to hamlet_11; seed 2 likewise), so a journey cannot begin there; either these hamlets are meant to be without, and the two tests must ask only those near home, or their inns are missing. test_walk_smooth: two rows of the settlement at a gallop (crowds@30, load@60), the standing foot moves at 0.54 and 0.56 of the body's speed; its base run follows.

**Bases run (06:08 UTC).** Green on 62c9a3d8, so the switch's: test_settlement_looks, _services, _start, _tiers, _voice, test_town_duties, test_town_pride (and test_quarters, _animals, above). Red there too: test_settlement_placement (2 faults and one plant not caught on the base; 16 faults and two plants with the switch).
test_settlement_doors was killed for memory at about 10 GB beside one other game: no verdict, though two rows of seed 1 were red by then. It runs again alone, on both.

**test_settlement_planner:** green on 62c9a3d8 in 286 s (RES_1229_232111_worldgen_gt11); here red, and 2148 s beside one to two other games. One row is a time (547.5 ms a settlement, gate 400). Several rows ask for what the older villages are made of (their shapes: every one is "" here; the string along the road; landmark; density): villages made of quarters do not have these words, so the lane must say for each whether the row or the country is to change. The first two do not hang on that: 1 of 40 dungeon entrances does not face its trail on an allowed pad, and 40 faults in footprints, roads, doors, pads and reach.

**Last rows (06:36 UTC).** test_walk_smooth is green on 62c9a3d8 (961 s): the two gallop rows are the switch's, or the load's: on 580f8a80 other suites ran beside it one after another (05:03 to 05:23), on the base only the end of one. GT11 has it on its list once more alone on 580f8a80; that decides. test_settlement_doors alone, 580f8a80: two rows of seed 1, 2 of 199 doors do not face their street and one has no clear way before its step; these are green on the base. The base's own red (seed 2, 30 of 39 doorways walked) is the known one that HeroWay's cure d487f9c61 mends. GT12 has nothing more to run of this request.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_place_works | 580f8a80 | pass | 143 | 3.2 | 0 | 1 |
| test_quarters | 580f8a80 | **FAIL** rc=1 | 297 | 3.3 | 0 | 2 |
| test_region_sites | 580f8a80 | **FAIL** rc=1 | 337 | 4.1 | 0 | 2 |
| test_road_days | 580f8a80 | pass | 161 | 3.3 | 0 | 2 |
| test_roadside | 580f8a80 | **FAIL** rc=1 | 227 | 3.8 | 0 | 1 |
| test_settlement_actors | 580f8a80 | pass | 173 | 3.2 | 0 | 2 |
| test_settlement_animals | 580f8a80 | **FAIL** rc=1 | 142 | 3.2 | 0 | 2 |
| test_settlement_doors.alone | 580f8a80 | **FAIL** rc=1 | 298 | 10.2 | 0 | 0 |
| test_settlement_doors | 580f8a80 | **killed (memory?)** rc=-9 | 321 | 9.9 | 0 | 1 |
| test_settlement_doors.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 190 | 6.4 | 0 | 0 |
| test_settlement_looks | 580f8a80 | **FAIL** rc=1 | 307 | 3.2 | 0 | 1 |
| test_settlement_looks.on_base_62c9a3d8 | 44d8c16e | pass | 92 | 3.2 | 0 | 2 |
| test_settlement_people | 580f8a80 | pass | 157 | 3.2 | 0 | 2 |
| test_settlement_placement | 580f8a80 | **FAIL** rc=1 | 379 | 3.3 | 0 | 1 |
| test_settlement_placement.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 163 | 3.2 | 0 | 2 |
| test_settlement_places | 580f8a80 | pass | 92 | 3.2 | 0 | 2 |
| test_settlement_planner | 580f8a80 | **FAIL** rc=1 | 2148 | 3.3 | 0 | 2 |
| test_settlement_services | 580f8a80 | **FAIL** rc=1 | 138 | 3.2 | 0 | 1 |
| test_settlement_services.on_base_62c9a3d8 | 44d8c16e | pass | 104 | 3.2 | 0 | 2 |
| test_settlement_start | 580f8a80 | **FAIL** rc=1 | 134 | 3.2 | 0 | 1 |
| test_settlement_start.on_base_62c9a3d8 | 44d8c16e | pass | 102 | 3.2 | 0 | 2 |
| test_settlement_tiers | 580f8a80 | **FAIL** rc=1 | 827 | 3.3 | 0 | 1 |
| test_settlement_tiers.on_base_62c9a3d8 | 44d8c16e | pass | 331 | 3.3 | 0 | 2 |
| test_settlement_voice | 580f8a80 | **FAIL** rc=1 | 165 | 3.2 | 0 | 2 |
| test_settlement_voice.on_base_62c9a3d8 | 44d8c16e | pass | 82 | 3.2 | 0 | 2 |
| test_street_net | 580f8a80 | pass | 142 | 3.2 | 0 | 2 |
| test_town_duties | 580f8a80 | **FAIL** rc=1 | 498 | 3.2 | 0 | 2 |
| test_town_duties.on_base_62c9a3d8 | 44d8c16e | pass | 130 | 3.2 | 0 | 2 |
| test_town_pride | 580f8a80 | **FAIL** rc=1 | 421 | 3.2 | 0 | 2 |
| test_town_pride.on_base_62c9a3d8 | 44d8c16e | pass | 102 | 3.2 | 0 | 2 |
| test_walk_smooth | 580f8a80 | **FAIL** rc=2 | 1195 | 9.2 | 0 | 0 |
| test_walk_smooth.on_base_62c9a3d8 | 44d8c16e | pass | 961 | 9.2 | 0 | 0 |
| test_we_road_ahead | 580f8a80 | pass | 235 | 4.6 | 0 | 2 |
| test_we_roof_every_km | 580f8a80 | **FAIL** rc=1 | 939 | 3.2 | 0 | 2 |
| test_we_roof_every_km.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 307 | 3.2 | 0 | 2 |
| test_wide_country | 580f8a80 | **FAIL** rc=1 | 183 | 3.2 | 0 | 1 |
| test_wild_monsters | 580f8a80 | pass | 116 | 3.2 | 0 | 0 |

**test_quarters** @ 580f8a80 (rc=1, 297 s)
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_8: no fault ["hamlet_8 quarter: the common ground lies 1.94 m off its land at (472.8492, -646.4995)"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5 is one quarter: []
FAIL seed 4 hamlet_5 is one quarter: []
QUARTERS: 5 FAILED
```

**test_region_sites** @ 580f8a80 (rc=1, 337 s)
```
     farmstead farmstead_484_-35 at (484.0, -35.5), level 33.00 m, facing -x, road road_26, try 6; 13 pads; design setup 31060 ms
       farmstead_484_-35_house cottage seed 22 at (489.00, -41.00) turn 3
       farmstead_484_-35_byre longhouse seed 32 at (489.50, -29.50) turn 3
       farmstead_484_-35_woodpile woodpile seed 81 at (488.50, -45.75) turn 0
       farmstead_484_-35_trough water_trough seed 1 at (483.50, -26.50) turn 3
       farmstead_484_-35_hay hay_rick_and_wain seed 51 at (478.00, -29.00) turn 3
       door (485.50, -41.00), gateway (474.00, -35.50), track ends on the road at (462.50, -35.50), yard [P: (474.0, -48.5), S: (20.0, 26.0)]
FAIL the same seed and plan give the same sites (digest 394e7047fdbe4d0b; a second design 40761 ms, its site plan 29898.4 ms)
     farmstead farmstead_484_-35 at (484.0, -35.5), level 33.00 m, facing -x, road road_26, try 6; 13 pads; design setup 31060 ms
       farmstead_484_-35_house cottage seed 22 at (489.00, -41.00) turn 3
       farmstead_484_-35_byre longhouse seed 32 at (489.50, -29.50) turn 3
       farmstead_484_-35_woodpile woodpile seed 81 at (488.50, -45.75) turn 0
       farmstead_484_-35_trough water_trough seed 1 at (483.50, -26.50) turn 3
       farmstead_484_-35_hay hay_rick_and_wain seed 51 at (478.00, -29.00) turn 3
       door (485.50, -41.00), gateway (474.00, -35.50), track ends on the road at (462.50, -35.50), yard [P: (474.0, -48.5), S: (20.0, 26.0)]
     seed 3: a farmstead at (498.5, 13.0) after 2 ms of search { "candidates": 121, "relief": 3, "again": 1 }
     design against the built field, yard (374 points): before mean 0.558 m, worst 1.202 m; after mean 0.000 m, worst 0.000 m
     design against the built field, apron (314 points): before mean 0.309 m, worst 1.165 m; after mean 0.067 m, worst 0.239 m
     design against the built field, track (60 points): before mean 0.105 m, worst 0.173 m; after mean 0.022 m, worst 0.173 m
     design against the built field, ring (1028 points): before mean 0.087 m, worst 1.264 m; after mean 0.086 m, worst 1.264 m
FAIL off a built page the design levels the site's pads: on the yard 0.000 m off at worst, everywhere round it 1.264 m (CALLERS.md's 0.78 m), mean 0.062 m (was 0.226); the yard's material 374 of 374 points
     costs: site built on the worker in [9.746, 10.658, 6.547] ms (prefabs grown or read: { "prop|water_trough|1": 432.153, "prop|woodpile|81": 428.341, "prop|hay_rick_and_wain|51": 613.011, "mouth|lair_mouth/hold/1/highland//v6|306679234": 1204.055, "poi|watchtower|1238454309": 507.977, "mouth|barrow_mound/hold/1/highland/hearthfolk/v6|410785617": 741.16, "poi|standing_stones|1583960432": 263.124, "mouth|barrow_mound/hold/1/highland/steppe_riders/v6|410785617": 901.395, "structure|cottage|22": 6292.16, "mouth|ice_mouth/delve/3/highland//v6|742355734": 1202.088, "structure|longhouse|32": 11017.861 }; raw surfaces decoded: {  }); main-thread steps for it: 3, [224, 91, 84] us (node, body: [[3, 210], [2, 79], [3, 61]]); its collision in 1547 steps of 128 triangles, 12143 us at most, 326151 us in all; worst step of the whole run 29656 us (_want_sites)
     slowed prefabs (+6000 ms each): held off the site 2181 ms, its block live at 2168 ms, the site live at 31430 ms, held on the site 31451 ms; the first hold (nothing slowed) was 6903 ms; prefabs { "prop|hay_rick_and_wain|51": 6338.665, "prop|water_trough|1": 6010.636, "prop|woodpile|81": 6029.209, "structure|cottage|22": 6452.298, "structure|longhouse|32": 6289.055 }
REGION SITES: 2 FAILED
```

**test_roadside** @ 580f8a80 (rc=1, 227 s)
```
       fingerpost junction_29 at (-359.4, 226.1) hearthfolk: Belorgard 2½ mi | Ashwick 9 mi | Flintcombe Down 1 mi | Wrenfold 1½ mi | Nettlebeck 4 mi
       fingerpost junction_3 at (-936.6, -2856.6) hearthfolk: The Snowpine Reaches 8 mi | Wayshrine 4½ mi | Belorgard 45 mi | Wrenfold 46 mi | Wolfwinter Wood 6 mi
       fingerpost junction_30 at (-307.2, 500.7) hearthfolk: Belorgard 4 mi | Ashwick 10½ mi | Wrenfold near | Nettlebeck 2½ mi
       fingerpost junction_31 at (-246.8, 526.8) hearthfolk: Belorgard 4½ mi | Ashwick 10½ mi | Nettlebeck 2½ mi | Wrenfold near
       fingerpost junction_32 at (135.5, 574.7) hearthfolk: Wrenfold 2½ mi | Belorgard 6½ mi | Nettlebeck near | Hollowroot Deeps 15½ mi
       fingerpost junction_33 at (1561.1, 1495.4) hearthfolk: Hollowroot Deeps 6½ mi | Nettlebeck 9½ mi | Wrenfold 11½ mi | Sporelight Wood 10 mi | Old Waystation 1 mi
       fingerpost junction_34 at (-2915.6, 1761.7) hearthfolk: Belorgard 30 mi | Wrenfold 31 mi | The Glimmer Barrens 5½ mi | The Singing Stones 20½ mi | Waystation 5 mi
       fingerpost junction_35 at (2817.5, 2273.4) hearthfolk: Nettlebeck 18 mi | Wrenfold 20½ mi | Old Waystation 8 mi | Sporelight Wood 1½ mi | The Needle Spires 7 mi
       fingerpost junction_36 at (-1256.7, 2959.7) hearthfolk: The Singing Stones 6½ mi | Belorgard 44½ mi | Wrenfold 45½ mi | Wayshrine 4 mi | The Sinkhole Downs 9 mi
       fingerpost junction_4 at (1824.8, -1682.4) clanfolk: Eagle's Throne 8 miles | Lantern Cross 7 miles | Ashwick 10 miles | Belorgard 14½ miles
       fingerpost junction_5 at (1652.8, -1500.3) clanfolk: Lantern Cross 8½ miles | Eagle's Throne 1 mile | Ashwick 9 miles | Belorgard 13 miles
       fingerpost junction_6 at (1096.2, -1469.8) clanfolk: The Barren Crown 1½ miles | Mistwold ½ mile | Ashwick 7½ miles | Belorgard 11½ miles
       fingerpost junction_7 at (2389.6, -1383.4) clanfolk: Lantern Cross 4 miles | Border Post 1½ miles | Owlpen 6 miles | Ashwick 13 miles | The Lonely Moor 1 mile
       fingerpost junction_8 at (1203.6, -1286.2) clanfolk: Lantern Cross 11 miles | Mistwold 1½ miles | Ashwick 6½ miles | Belorgard 10½ miles
       fingerpost junction_9 at (3368.9, -1251.8) clanfolk: Lantern Cross 2 miles | Owlpen 12 miles | The Frostcrowns 9½ miles | Ravenhowe Slopes
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
       fingerpost junction_9 at (3368.9, -1251.8) clanfolk: Lantern Cross 2 miles | Owlpen 12 miles | The Frostcrowns 9½ miles | Ravenhowe Slopes
ROADSIDE: 1 FAILED
```

**test_settlement_animals** @ 580f8a80 (rc=1, 142 s)
```
FAIL seed 1: the trade and buildings call for their animals (settlement_hamlet_1 inn: horse/mule; settlement_hamlet_2 inn: horse/mule; settlement_hamlet_3 inn: horse/mule; settlement_hamlet_3 grain: oxen; settlement_hamlet_4 inn: horse/mule; settlement_hamlet_5: sheep; settlement_hamlet_5 inn: horse/mule; settlement_hamlet_5 grain: oxen)
FAIL seed 1: settlement_hamlet_4: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
FAILED (2)
```

**test_settlement_doors.alone** @ 580f8a80 (rc=1, 298 s)
```
     grew 821 parts (346 unique) in 46217 ms
       settlement_hamlet_2_b12 faces (-0.137589, 0.0, -0.99049), street at (18.31839, -12.10593)
       settlement_hamlet_2_b13 faces (0.28984, 0.0, 0.957075), street at (23.23895, 4.218506)
       settlement_hamlet_11_b5: the way to the street is blocked at (2140.64, 38.6, 2464.512) (0.8 m out of 3.7; door (2139.019, 38.4375, 2463.365), outside (2140.059, 38.0, 2463.989), sill 0.44 m over the ground)
           straight out 2.5 m, then to the street: blocked too
           what stands there: nothing of the dressing within 1.5 m; the collider: prop bench at (2141.125, 2464.25)
FAIL seed 1: 197 of 199 doors face their street
     grew 821 parts (346 unique) in 46217 ms
       settlement_hamlet_2_b12 faces (-0.137589, 0.0, -0.99049), street at (18.31839, -12.10593)
       settlement_hamlet_2_b13 faces (0.28984, 0.0, 0.957075), street at (23.23895, 4.218506)
       settlement_hamlet_11_b5: the way to the street is blocked at (2140.64, 38.6, 2464.512) (0.8 m out of 3.7; door (2139.019, 38.4375, 2463.365), outside (2140.059, 38.0, 2463.989), sill 0.44 m over the ground)
           straight out 2.5 m, then to the street: blocked too
           what stands there: nothing of the dressing within 1.5 m; the collider: prop bench at (2141.125, 2464.25)
FAIL seed 1: 198 of 199 have a clear way at knee height from the step before the door to the street
     grew 722 parts (363 unique) in 66404 ms
SETTLEMENT DOORS: 2 FAILED
```

**test_settlement_doors** @ 580f8a80 (rc=-9, 321 s)
```
     grew 821 parts (346 unique) in 60788 ms
       settlement_hamlet_2_b12 faces (-0.137589, 0.0, -0.99049), street at (18.31839, -12.10593)
       settlement_hamlet_2_b13 faces (0.28984, 0.0, 0.957075), street at (23.23895, 4.218506)
       settlement_hamlet_11_b5: the way to the street is blocked at (2140.64, 38.6, 2464.512) (0.8 m out of 3.7; door (2139.019, 38.4375, 2463.365), outside (2140.059, 38.0, 2463.989), sill 0.44 m over the ground)
           straight out 2.5 m, then to the street: blocked too
           what stands there: nothing of the dressing within 1.5 m; the collider: prop bench at (2141.125, 2464.25)
FAIL seed 1: 197 of 199 doors face their street
     grew 821 parts (346 unique) in 60788 ms
       settlement_hamlet_2_b12 faces (-0.137589, 0.0, -0.99049), street at (18.31839, -12.10593)
       settlement_hamlet_2_b13 faces (0.28984, 0.0, 0.957075), street at (23.23895, 4.218506)
       settlement_hamlet_11_b5: the way to the street is blocked at (2140.64, 38.6, 2464.512) (0.8 m out of 3.7; door (2139.019, 38.4375, 2463.365), outside (2140.059, 38.0, 2463.989), sill 0.44 m over the ground)
           straight out 2.5 m, then to the street: blocked too
           what stands there: nothing of the dressing within 1.5 m; the collider: prop bench at (2141.125, 2464.25)
FAIL seed 1: 198 of 199 have a clear way at knee height from the step before the door to the street
```

**test_settlement_doors.on_base_62c9a3d8** @ 44d8c16e (rc=1, 190 s)
```
     grew 121 parts (91 unique) in 42845 ms
       settlement_hamlet_2_b1 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.18656539916992, "depth": -1.15983617305756, "at": (-544.4804, 27.75093, -491.1434) }; door (-544.9462, 28.9375, -492.4677) outside (-542.0562, 27.75, -490.342) inside (-545.792, 28.9375, -493.0898)
       settlement_hamlet_2_b13 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.18776893615723, "depth": -1.15960454940796, "at": (-544.2838, 29.99973, -508.6414) }; door (-543.7105, 31.1875, -507.3603) outside (-546.766, 30.0, -509.2403) inside (-542.8162, 31.1875, -506.8101)
       settlement_hamlet_2_b15 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17993927001953, "depth": -1.1657567024231, "at": (-527.745, 29.00756, -522.6579) }; door (-526.4139, 30.1875, -522.1966) outside (-529.8785, 29.0, -521.2657) inside (-525.3999, 30.1875, -522.4691)
       settlement_hamlet_2_b16 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17910766601562, "depth": -1.16003453731537, "at": (-538.559, 28.00839, -442.8656) }; door (-539.463, 29.1875, -443.9397) outside (-536.0082, 28.0, -442.9728) inside (-540.4741, 29.1875, -444.2227)
       settlement_hamlet_2_b20 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.1877498626709, "depth": -1.15947365760803, "at": (-563.7192, 30.74975, -467.6139) }; door (-564.9398, 31.9375, -468.3066) outside (-561.3645, 30.75, -468.602) inside (-565.9863, 31.9375, -468.2202)
       settlement_hamlet_2_b21 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17977523803711, "depth": -1.1599805355072, "at": (-560.2781, 30.75772, -503.5068) }; door (-561.1029, 31.9375, -504.6428) outside (-557.7262, 30.75, -503.4312) inside (-562.0912, 31.9375, -504.9974)
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
     grew 121 parts (91 unique) in 42845 ms
       settlement_hamlet_2_b1 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.18656539916992, "depth": -1.15983617305756, "at": (-544.4804, 27.75093, -491.1434) }; door (-544.9462, 28.9375, -492.4677) outside (-542.0562, 27.75, -490.342) inside (-545.792, 28.9375, -493.0898)
       settlement_hamlet_2_b13 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.18776893615723, "depth": -1.15960454940796, "at": (-544.2838, 29.99973, -508.6414) }; door (-543.7105, 31.1875, -507.3603) outside (-546.766, 30.0, -509.2403) inside (-542.8162, 31.1875, -506.8101)
       settlement_hamlet_2_b15 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17993927001953, "depth": -1.1657567024231, "at": (-527.745, 29.00756, -522.6579) }; door (-526.4139, 30.1875, -522.1966) outside (-529.8785, 29.0, -521.2657) inside (-525.3999, 30.1875, -522.4691)
       settlement_hamlet_2_b16 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17910766601562, "depth": -1.16003453731537, "at": (-538.559, 28.00839, -442.8656) }; door (-539.463, 29.1875, -443.9397) outside (-536.0082, 28.0, -442.9728) inside (-540.4741, 29.1875, -444.2227)
       settlement_hamlet_2_b20 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.1877498626709, "depth": -1.15947365760803, "at": (-563.7192, 30.74975, -467.6139) }; door (-564.9398, 31.9375, -468.3066) outside (-561.3645, 30.75, -468.602) inside (-565.9863, 31.9375, -468.2202)
       settlement_hamlet_2_b21 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17977523803711, "depth": -1.1599805355072, "at": (-560.2781, 30.75772, -503.5068) }; door (-561.1029, 31.9375, -504.6428) outside (-557.7262, 30.75, -503.4312) inside (-562.0912, 31.9375, -504.9974)
SETTLEMENT DOORS: 1 FAILED
```

**test_settlement_looks** @ 580f8a80 (rc=1, 307 s)
```
       seed 1 settlement_hamlet_1: inn grows roundhouse, variant coaching_inn
       seed 1 settlement_hamlet_2: inn grows roundhouse, variant wayside_inn
       seed 1 settlement_hamlet_3: inn grows villa, variant inn_house
       seed 1 settlement_hamlet_4: inn grows burrow, variant alehouse
       seed 1 settlement_hamlet_5: inn grows burrow, variant alehouse
       seed 2 settlement_hamlet_1: inn grows burrow, variant inn_house
       seed 2 settlement_hamlet_3: inn grows roundhouse, variant alehouse
       seed 2 settlement_hamlet_4: inn grows roundhouse, variant wayside_inn
       seed 2 settlement_hamlet_5: inn grows roundhouse, variant wayside_inn
       seed 3 settlement_hamlet_1: inn grows villa, variant inn_house
       seed 3 settlement_hamlet_2: inn grows vent_house, variant wayside_inn
       seed 3 settlement_hamlet_3: inn grows roundhouse, variant alehouse
FAIL plots_of: 234 plots, every one sound (33 faults)
```

**test_settlement_placement** @ 580f8a80 (rc=1, 379 s)
```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 72, "taken": 7335, "relief": 146, "acre": 87 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.1327, 58.47937)
       seed 1 hamlet_3 hedgefolk town: 96 buildings, misses { "compound_castle": 1, "street": 443, "taken": 3316, "outline": 104, "wet": 1, "row": 1 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116, "square_well": 1 }, 2 faults
         hamlet_1 square: no well
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 fenfolk town: 98 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 2378, "street": 367, "outline": 46, "relief": 11, "row": 12, "wet": 5 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 99 buildings, misses { "compound_castle": 1, "street": 423, "taken": 2486, "row": 4, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 21 buildings, misses { "taken": 11309, "street": 480, "relief": 36, "quarter_home": 1 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 592, "taken": 3239, "relief": 36, "outline": 152, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
FAIL nothing loose, nothing askew: 16 faults { "hamlet_3": 12, "hamlet_2": 1, "hamlet_1": 3 }
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116, "square_well": 1 }, 2 faults
         hamlet_1 square: no well
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 fenfolk town: 98 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 2378, "street": 367, "outline": 46, "relief": 11, "row": 12, "wet": 5 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 99 buildings, misses { "compound_castle": 1, "street": 423, "taken": 2486, "row": 4, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 21 buildings, misses { "taken": 11309, "street": 480, "relief": 36, "quarter_home": 1 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 592, "taken": 3239, "relief": 36, "outline": 152, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
FAIL a well in the middle of the way is caught
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 21 buildings, misses { "taken": 11309, "street": 480, "relief": 36, "quarter_home": 1 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 592, "taken": 3239, "relief": 36, "outline": 152, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
FAIL a missing run is caught
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 21 buildings, misses { "taken": 11309, "street": 480, "relief": 36, "quarter_home": 1 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 592, "taken": 3239, "relief": 36, "outline": 152, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
SUMMARY 3 FAILED
```

**test_settlement_placement.on_base_62c9a3d8** @ 44d8c16e (rc=1, 163 s)
```
       seed 1 hamlet_1 hearthfolk town: 77 buildings, misses { "compound_castle": 1, "taken": 2159, "street": 314, "outline": 75, "row": 1 }, 0 faults
       seed 1 hamlet_2 imperial city: 157 buildings, misses { "compound_temple_close": 1, "door": 6, "taken": 4470, "street": 939, "relief": 34, "outline": 31, "row": 13 }, 0 faults
       seed 1 hamlet_3 fjordfolk village: 44 buildings, misses { "taken": 4225, "street": 8, "sight": 271, "outline": 102 }, 0 faults
       seed 1 hamlet_1 hearthfolk city: 146 buildings, misses { "taken": 3845, "street": 875, "outline": 129, "wet": 47, "row": 10, "wall_road": 3 }, 1 faults
         way hamlet_1: the gate's floor lies 0.12 m off its road at (-59, -700)
       seed 1 hamlet_2 steppe_riders town: 82 buildings, misses { "street": 222, "taken": 2521, "outline": 46 }, 0 faults
       seed 1 hamlet_3 hedgefolk village: 45 buildings, misses { "taken": 3381, "street": 37, "sight": 346, "outline": 118 }, 0 faults
       seed 1 hamlet_1 fjordfolk town: 89 buildings, misses { "taken": 3150, "street": 312, "outline": 69 }, 0 faults
       seed 1 hamlet_2 hearthfolk capital: 241 buildings, misses { "compound_castle": 1, "taken": 4685, "street": 1260, "outline": 148, "row": 10, "relief": 1 }, 0 faults
       seed 1 hamlet_3 clanfolk village: 42 buildings, misses { "taken": 3154, "street": 38, "sight": 689, "outline": 78 }, 0 faults
       seed 1 hamlet_1 fenfolk city: 154 buildings, misses { "taken": 5378, "street": 1092, "row": 32, "outline": 114 }, 0 faults
       seed 1 hamlet_2 hearthfolk village: 45 buildings, misses { "taken": 2471, "street": 6, "sight": 379, "outline": 86 }, 0 faults
       seed 1 hamlet_3 hedgefolk town: 92 buildings, misses { "compound_castle": 1, "taken": 3053, "street": 488, "outline": 49, "row": 2 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 80 buildings, misses { "street": 344, "taken": 3071, "outline": 78, "wet": 1 }, 0 faults
       seed 2 hamlet_2 fenfolk town: 83 buildings, misses { "compound_castle": 1, "taken": 2786, "street": 360, "outline": 97, "row": 5, "relief": 4 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 95 buildings, misses { "street": 249, "taken": 2285, "door": 1, "row": 2, "relief": 34, "outline": 3 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 96 buildings, misses { "taken": 2733, "street": 280, "outline": 26, "row": 1 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 78 buildings, misses { "compound_castle": 1, "taken": 2443, "street": 316, "outline": 82 }, 0 faults
       seed 2 hamlet_3 imperial village: 44 buildings, misses { "taken": 3354, "sight": 536, "street": 34, "outline": 204, "relief": 140 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 20 buildings, misses { "sight": 146, "taken": 85, "street": 6, "outline": 2 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 21 buildings, misses { "taken": 630, "sight": 161, "street": 24, "outline": 12 }, 0 faults
       seed 2 hamlet_3 imperial town: 90 buildings, misses { "taken": 2112, "street": 361, "row": 11, "relief": 34, "outline": 187 }, 0 faults
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
       seed 1 hamlet_1 hearthfolk city: 146 buildings, misses { "taken": 3845, "street": 875, "outline": 129, "wet": 47, "row": 10, "wall_road": 3 }, 1 faults
         way hamlet_1: the gate's floor lies 0.12 m off its road at (-59, -700)
       seed 1 hamlet_2 steppe_riders town: 82 buildings, misses { "street": 222, "taken": 2521, "outline": 46 }, 0 faults
       seed 1 hamlet_3 hedgefolk village: 45 buildings, misses { "taken": 3381, "street": 37, "sight": 346, "outline": 118 }, 0 faults
       seed 1 hamlet_1 fjordfolk town: 89 buildings, misses { "taken": 3150, "street": 312, "outline": 69 }, 0 faults
       seed 1 hamlet_2 hearthfolk capital: 241 buildings, misses { "compound_castle": 1, "taken": 4685, "street": 1260, "outline": 148, "row": 10, "relief": 1 }, 0 faults
       seed 1 hamlet_3 clanfolk village: 42 buildings, misses { "taken": 3154, "street": 38, "sight": 689, "outline": 78 }, 0 faults
       seed 1 hamlet_1 fenfolk city: 154 buildings, misses { "taken": 5378, "street": 1092, "row": 32, "outline": 114 }, 0 faults
       seed 1 hamlet_2 hearthfolk village: 45 buildings, misses { "taken": 2471, "street": 6, "sight": 379, "outline": 86 }, 0 faults
       seed 1 hamlet_3 hedgefolk town: 92 buildings, misses { "compound_castle": 1, "taken": 3053, "street": 488, "outline": 49, "row": 2 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 80 buildings, misses { "street": 344, "taken": 3071, "outline": 78, "wet": 1 }, 0 faults
       seed 2 hamlet_2 fenfolk town: 83 buildings, misses { "compound_castle": 1, "taken": 2786, "street": 360, "outline": 97, "row": 5, "relief": 4 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 95 buildings, misses { "street": 249, "taken": 2285, "door": 1, "row": 2, "relief": 34, "outline": 3 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 96 buildings, misses { "taken": 2733, "street": 280, "outline": 26, "row": 1 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 78 buildings, misses { "compound_castle": 1, "taken": 2443, "street": 316, "outline": 82 }, 0 faults
       seed 2 hamlet_3 imperial village: 44 buildings, misses { "taken": 3354, "sight": 536, "street": 34, "outline": 204, "relief": 140 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 20 buildings, misses { "sight": 146, "taken": 85, "street": 6, "outline": 2 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 21 buildings, misses { "taken": 630, "sight": 161, "street": 24, "outline": 12 }, 0 faults
       seed 2 hamlet_3 imperial town: 90 buildings, misses { "taken": 2112, "street": 361, "row": 11, "relief": 34, "outline": 187 }, 0 faults
FAIL a well in the middle of the way is caught
       seed 1 hamlet_2 hearthfolk village: 45 buildings, misses { "taken": 2471, "street": 6, "sight": 379, "outline": 86 }, 0 faults
       seed 1 hamlet_3 hedgefolk town: 92 buildings, misses { "compound_castle": 1, "taken": 3053, "street": 488, "outline": 49, "row": 2 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 80 buildings, misses { "street": 344, "taken": 3071, "outline": 78, "wet": 1 }, 0 faults
       seed 2 hamlet_2 fenfolk town: 83 buildings, misses { "compound_castle": 1, "taken": 2786, "street": 360, "outline": 97, "row": 5, "relief": 4 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 95 buildings, misses { "street": 249, "taken": 2285, "door": 1, "row": 2, "relief": 34, "outline": 3 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 96 buildings, misses { "taken": 2733, "street": 280, "outline": 26, "row": 1 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 78 buildings, misses { "compound_castle": 1, "taken": 2443, "street": 316, "outline": 82 }, 0 faults
       seed 2 hamlet_3 imperial village: 44 buildings, misses { "taken": 3354, "sight": 536, "street": 34, "outline": 204, "relief": 140 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 20 buildings, misses { "sight": 146, "taken": 85, "street": 6, "outline": 2 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 21 buildings, misses { "taken": 630, "sight": 161, "street": 24, "outline": 12 }, 0 faults
       seed 2 hamlet_3 imperial town: 90 buildings, misses { "taken": 2112, "street": 361, "row": 11, "relief": 34, "outline": 187 }, 0 faults
SUMMARY 2 FAILED
```

**test_settlement_planner** @ 580f8a80 (rc=1, 2148 s)
```
FAIL 40 of 40 dungeon sites have an entrance, 39 facing their trail on allowed pads
       seed 3: settlement_hamlet_5_b3 stands on a lane
       seed 4: settlement_hamlet_1_b3 stands on a lane
       seed 4: settlement_hamlet_5_b4 stands on a lane
       seed 5: settlement_hamlet_1_b0 stands on a road at (-123.6, -627.4)
       seed 5: settlement_hamlet_1_b3 stands on a lane
       seed 5: settlement_hamlet_1_b4 stands on a road at (-97.3, -599.8)
       seed 5: settlement_hamlet_3_b1 stands on a road at (601.0, 797.1)
       seed 5: settlement_hamlet_3_b2 stands on a lane
       seed 5: settlement_hamlet_4_b0 stands on a road at (394.6, -1682.7)
       seed 5: settlement_hamlet_4_b1 stands on a road at (418.2, -1681.2)
       seed 5: settlement_hamlet_4_b2 stands on a lane
       seed 5: settlement_hamlet_4_b3 stands on a road at (401.3, -1685.1)
       seed 5: settlement_hamlet_5_b0 stands on a road at (3231.3, -417.6)
       seed 6: settlement_hamlet_1_b2 stands on a lane
       seed 6: settlement_hamlet_1_b3 stands on a lane
       seed 6: settlement_hamlet_3_b0 stands on a lane
       seed 7: settlement_hamlet_2_b0 stands on a road at (635.6, -204.0)
       seed 7: settlement_hamlet_3_b3 stands on a lane
       seed 7: settlement_hamlet_4_b0 stands on a road at (-683.4, 1556.2)
       seed 7: settlement_hamlet_5_b4 stands on a lane
       seed 7: settlement_hamlet_5_b5 stands on a road at (2120.6, 2536.5)
       seed 8: settlement_hamlet_2_b1 stands on a road at (27.2, -600.2)
       seed 8: settlement_hamlet_4_b0 stands on a road at (-1716.4, -274.5)
       seed 8: settlement_hamlet_5_b3 stands on a lane
       seed 8: settlement_hamlet_5_b4 stands on a lane
FAIL 40 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 40 faults in footprints, roads, doors, pads and reach
       seed 5: settlement_hamlet_1_b0 stands on a road at (-123.6, -627.4)
       seed 5: settlement_hamlet_1_b3 stands on a lane
       seed 5: settlement_hamlet_1_b4 stands on a road at (-97.3, -599.8)
       seed 5: settlement_hamlet_3_b1 stands on a road at (601.0, 797.1)
       seed 5: settlement_hamlet_3_b2 stands on a lane
       seed 5: settlement_hamlet_4_b0 stands on a road at (394.6, -1682.7)
       seed 5: settlement_hamlet_4_b1 stands on a road at (418.2, -1681.2)
       seed 5: settlement_hamlet_4_b2 stands on a lane
       seed 5: settlement_hamlet_4_b3 stands on a road at (401.3, -1685.1)
       seed 5: settlement_hamlet_5_b0 stands on a road at (3231.3, -417.6)
       seed 6: settlement_hamlet_1_b2 stands on a lane
       seed 6: settlement_hamlet_1_b3 stands on a lane
       seed 6: settlement_hamlet_3_b0 stands on a lane
       seed 7: settlement_hamlet_2_b0 stands on a road at (635.6, -204.0)
       seed 7: settlement_hamlet_3_b3 stands on a lane
       seed 7: settlement_hamlet_4_b0 stands on a road at (-683.4, 1556.2)
       seed 7: settlement_hamlet_5_b4 stands on a lane
       seed 7: settlement_hamlet_5_b5 stands on a road at (2120.6, 2536.5)
       seed 8: settlement_hamlet_2_b1 stands on a road at (27.2, -600.2)
       seed 8: settlement_hamlet_4_b0 stands on a road at (-1716.4, -274.5)
       seed 8: settlement_hamlet_5_b3 stands on a lane
       seed 8: settlement_hamlet_5_b4 stands on a lane
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 1 settlement_hamlet_1", "seed 1 settlement_hamlet_2", "seed 1 settlement_hamlet_3", "seed 1 settlement_hamlet_4", "seed 1 settlement_hamlet_5", "seed 2 settlement_hamlet_1", "seed 2 settlement_hamlet_2", "seed 2 settlement_hamlet_5", "seed 3 settlement_hamlet_1", "seed 3 settlement_hamlet_2", "seed 3 settlement_hamlet_3", "seed 3 settlement_hamlet_5", "seed 4 settlement_hamlet_2", "seed 4 settlement_hamlet_3", "seed 4 settlement_hamlet_5", "seed 5 settlement_hamlet_1", "seed 5 settlement_hamlet_2", "seed 5 settlement_hamlet_3", "seed 5 settlement_hamlet_4", "seed 5 settlement_hamlet_5", "seed 6 settlement_hamlet_2", "seed 6 settlement_hamlet_3", "seed 6 settlement_hamlet_4", "seed 6 settlement_hamlet_5", "seed 7 settlement_hamlet_1", "seed 7 settlement_hamlet_2", "seed 7 settlement_hamlet_4", "seed 7 settlement_hamlet_5", "seed 8 settlement_hamlet_1", "seed 8 settlement_hamlet_2", "seed 8 settlement_hamlet_4", "seed 8 settlement_hamlet_5"])
       seed 5: settlement_hamlet_4_b0 stands on a road at (394.6, -1682.7)
       seed 5: settlement_hamlet_4_b1 stands on a road at (418.2, -1681.2)
       seed 5: settlement_hamlet_4_b2 stands on a lane
       seed 5: settlement_hamlet_4_b3 stands on a road at (401.3, -1685.1)
       seed 5: settlement_hamlet_5_b0 stands on a road at (3231.3, -417.6)
       seed 6: settlement_hamlet_1_b2 stands on a lane
       seed 6: settlement_hamlet_1_b3 stands on a lane
       seed 6: settlement_hamlet_3_b0 stands on a lane
       seed 7: settlement_hamlet_2_b0 stands on a road at (635.6, -204.0)
       seed 7: settlement_hamlet_3_b3 stands on a lane
       seed 7: settlement_hamlet_4_b0 stands on a road at (-683.4, 1556.2)
       seed 7: settlement_hamlet_5_b4 stands on a lane
       seed 7: settlement_hamlet_5_b5 stands on a road at (2120.6, 2536.5)
       seed 8: settlement_hamlet_2_b1 stands on a road at (27.2, -600.2)
       seed 8: settlement_hamlet_4_b0 stands on a road at (-1716.4, -274.5)
       seed 8: settlement_hamlet_5_b3 stands on a lane
       seed 8: settlement_hamlet_5_b4 stands on a lane
FAIL planted: hamlets that string out along the road are found (0)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
FAIL every shape a village may have is met (villages of each: { "": 30 }), and none spills down the road []
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
FAIL settlement.density 3: 6 settlements (default 5)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
FAIL rural_spread 2 spreads the plots over 20 settlements of seeds 1 to 4: mean distance from the centre 26.2 m (default 25.9 m), mean nearest neighbour 16.2 m (default 16.1 m)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       calm: settlement_hamlet_1_b3 stands on a lane
       calm: settlement_hamlet_2_b0 stands on a road at (-438.2, 98.5)
       calm: settlement_hamlet_2_b1 stands on a road at (-481.8, 78.0)
       calm: settlement_hamlet_2_b4 stands on a lane
       calm: settlement_hamlet_4_b1 stands on a road at (-1043.7, 1399.2)
       calm: settlement_hamlet_4_b2 stands on a lane
FAIL identity_strength 0: valid and repeatable
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       calm: settlement_hamlet_1_b3 stands on a lane
       calm: settlement_hamlet_2_b0 stands on a road at (-438.2, 98.5)
       calm: settlement_hamlet_2_b1 stands on a road at (-481.8, 78.0)
       calm: settlement_hamlet_2_b4 stands on a lane
       calm: settlement_hamlet_4_b1 stands on a road at (-1043.7, 1399.2)
       calm: settlement_hamlet_4_b2 stands on a lane
     design setup with settlements 43126 ms; planner at most 547.5 ms a settlement
FAIL the planner costs 547.5 ms a settlement at load (gate 400 ms)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
       calm: settlement_hamlet_1_b3 stands on a lane
       calm: settlement_hamlet_2_b0 stands on a road at (-438.2, 98.5)
       calm: settlement_hamlet_2_b1 stands on a road at (-481.8, 78.0)
       calm: settlement_hamlet_2_b4 stands on a lane
       calm: settlement_hamlet_4_b1 stands on a road at (-1043.7, 1399.2)
       calm: settlement_hamlet_4_b2 stands on a lane
     design setup with settlements 43126 ms; planner at most 547.5 ms a settlement
SETTLEMENT PLANNER: 9 FAILED
```

**test_settlement_services** @ 580f8a80 (rc=1, 138 s)
```
FAIL settlement_hamlet_10: stall settlement_hamlet_10_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL settlement_hamlet_6 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_7 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_8 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_9 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_10 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_11 has an inn of its own (plots.inn_roads 1)
     camera stall settlement_hamlet_1_s0 at settlement_hamlet_1: x 340.5 z -546.7 y 25.2 yaw -124 (looks at x 346.4 z -542.8)
     camera bed settlement_hamlet_1_b0 at settlement_hamlet_1: x 339.4 z -543.4 y 24.9 yaw 124 (looks at x 333.5 z -539.5)
     same prices: settlement_hamlet_9 settlement_hamlet_11
FAIL seed 1: no two settlements have the same price table
FAIL settlement_hamlet_12: stall settlement_hamlet_12_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL settlement_hamlet_6 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_7 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_8 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_9 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_10 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_11 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_12 has an inn of its own (plots.inn_roads 1)
     same prices: settlement_hamlet_6 settlement_hamlet_10
FAIL seed 2: no two settlements have the same price table
     same prices: settlement_hamlet_6 settlement_hamlet_10
SETTLEMENT SERVICES: 17 FAILED
```

**test_settlement_start** @ 580f8a80 (rc=1, 134 s)
```
FAIL seed 1: hamlet_5 has an inn bed 121 m from the arrival, and the knob takes "hamlet_5"
FAIL seed 1: hamlet_6 has an inn bed inf m from the arrival, and the knob takes "hamlet_6"
FAIL seed 1: hamlet_7 has an inn bed inf m from the arrival, and the knob takes "hamlet_7"
FAIL seed 1: hamlet_8 has an inn bed inf m from the arrival, and the knob takes "hamlet_8"
FAIL seed 1: hamlet_9 has an inn bed inf m from the arrival, and the knob takes "hamlet_9"
FAIL seed 1: hamlet_10 has an inn bed inf m from the arrival, and the knob takes "hamlet_10"
FAIL seed 1: hamlet_11 has an inn bed inf m from the arrival, and the knob takes "hamlet_11"
FAIL seed 2: hamlet_6 has an inn bed inf m from the arrival, and the knob takes "hamlet_6"
FAIL seed 2: hamlet_7 has an inn bed inf m from the arrival, and the knob takes "hamlet_7"
FAIL seed 2: hamlet_8 has an inn bed inf m from the arrival, and the knob takes "hamlet_8"
FAIL seed 2: hamlet_9 has an inn bed inf m from the arrival, and the knob takes "hamlet_9"
FAIL seed 2: hamlet_10 has an inn bed inf m from the arrival, and the knob takes "hamlet_10"
FAIL seed 2: hamlet_11 has an inn bed inf m from the arrival, and the knob takes "hamlet_11"
FAIL seed 2: hamlet_12 has an inn bed inf m from the arrival, and the knob takes "hamlet_12"
SETTLEMENT START: 14 FAILED
```

**test_settlement_tiers** @ 580f8a80 (rc=1, 827 s)
```
       hamlet_1: hamlet, 6 buildings, 3 homes, centre market, misses { "street": 17, "taken": 772 }
       hamlet_2: hamlet, 6 buildings, 3 homes, centre forge_yard, misses { "street": 3, "taken": 456, "relief": 2 }
       hamlet_3: hamlet, 6 buildings, 3 homes, centre green, misses { "acre": 66, "acre_road": 4, "taken": 889, "street": 39, "wet": 31 }
       hamlet_4: hamlet, 5 buildings, 3 homes, centre timber_yard, misses { "street": 60, "taken": 505 }
       hamlet_5: hamlet, 5 buildings, 2 homes, centre fold, misses { "taken": 303, "street": 1 }
FAIL a hamlet has its homes, no wall and no ward (0 of 5)
       seed 2 hamlet_4 (hamlet): 3 homes, the tier's least is 6
       seed 2 hamlet_4: 0.77 buildings a 1000 m2 within half its reach, 1.29 beyond
       seed 2 hamlet_4: hamlet scattered/scattered, 7 buildings (3 homes), 3 streets, walls 0, districts []
       seed 2 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 2 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_1: the ring faces 24 ways, 100 percent closed
       seed 3 hamlet_1: town grid/grid, 59 buildings (33 homes), 17 streets, walls 81, districts ["market", "craft", "temple"]
       seed 3 hamlet_2: the ring faces 31 ways, 100 percent closed
       seed 3 hamlet_2: city radial/radial, 118 buildings (75 homes), 23 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_3: the ring faces 28 ways, 100 percent closed
       seed 3 hamlet_3: metropolis linear/linear, 207 buildings (156 homes), 66 streets, walls 176, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_4 (hamlet): 4 homes, the tier's least is 6
       seed 3 hamlet_4: hamlet organic/organic, 7 buildings (4 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 3 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_1: the ring faces 23 ways, 100 percent closed
       seed 4 hamlet_1: town linear/linear, 75 buildings (49 homes), 17 streets, walls 80, districts ["market", "craft", "temple"]
       seed 4 hamlet_2: the ring faces 30 ways, 100 percent closed
       seed 4 hamlet_2: city radial/radial, 128 buildings (91 homes), 24 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_3: the ring faces 22 ways, 60 percent closed
       seed 4 hamlet_3: metropolis organic/organic, 200 buildings (150 homes), 52 streets, walls 90, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_4 (hamlet): 3 homes, the tier's least is 6
       seed 4 hamlet_4: hamlet scattered/scattered, 5 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_5 (hamlet): 4 homes, the tier's least is 6
       seed 4 hamlet_5: hamlet organic/organic, 7 buildings (4 homes), 6 streets, walls 0, districts []
FAIL every raised place takes the town layer (20 of 12)
       seed 2 hamlet_4: 0.77 buildings a 1000 m2 within half its reach, 1.29 beyond
       seed 2 hamlet_4: hamlet scattered/scattered, 7 buildings (3 homes), 3 streets, walls 0, districts []
       seed 2 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 2 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_1: the ring faces 24 ways, 100 percent closed
       seed 3 hamlet_1: town grid/grid, 59 buildings (33 homes), 17 streets, walls 81, districts ["market", "craft", "temple"]
       seed 3 hamlet_2: the ring faces 31 ways, 100 percent closed
       seed 3 hamlet_2: city radial/radial, 118 buildings (75 homes), 23 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_3: the ring faces 28 ways, 100 percent closed
       seed 3 hamlet_3: metropolis linear/linear, 207 buildings (156 homes), 66 streets, walls 176, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_4 (hamlet): 4 homes, the tier's least is 6
       seed 3 hamlet_4: hamlet organic/organic, 7 buildings (4 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 3 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_1: the ring faces 23 ways, 100 percent closed
       seed 4 hamlet_1: town linear/linear, 75 buildings (49 homes), 17 streets, walls 80, districts ["market", "craft", "temple"]
       seed 4 hamlet_2: the ring faces 30 ways, 100 percent closed
       seed 4 hamlet_2: city radial/radial, 128 buildings (91 homes), 24 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_3: the ring faces 22 ways, 60 percent closed
       seed 4 hamlet_3: metropolis organic/organic, 200 buildings (150 homes), 52 streets, walls 90, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_4 (hamlet): 3 homes, the tier's least is 6
       seed 4 hamlet_4: hamlet scattered/scattered, 5 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_5 (hamlet): 4 homes, the tier's least is 6
       seed 4 hamlet_5: hamlet organic/organic, 7 buildings (4 homes), 6 streets, walls 0, districts []
FAIL every town, city and metropolis of seeds 1 to 4 is sound (1 faults)
       seed 2 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 2 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_1: the ring faces 24 ways, 100 percent closed
       seed 3 hamlet_1: town grid/grid, 59 buildings (33 homes), 17 streets, walls 81, districts ["market", "craft", "temple"]
       seed 3 hamlet_2: the ring faces 31 ways, 100 percent closed
       seed 3 hamlet_2: city radial/radial, 118 buildings (75 homes), 23 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_3: the ring faces 28 ways, 100 percent closed
       seed 3 hamlet_3: metropolis linear/linear, 207 buildings (156 homes), 66 streets, walls 176, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_4 (hamlet): 4 homes, the tier's least is 6
       seed 3 hamlet_4: hamlet organic/organic, 7 buildings (4 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 3 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_1: the ring faces 23 ways, 100 percent closed
       seed 4 hamlet_1: town linear/linear, 75 buildings (49 homes), 17 streets, walls 80, districts ["market", "craft", "temple"]
       seed 4 hamlet_2: the ring faces 30 ways, 100 percent closed
       seed 4 hamlet_2: city radial/radial, 128 buildings (91 homes), 24 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_3: the ring faces 22 ways, 60 percent closed
       seed 4 hamlet_3: metropolis organic/organic, 200 buildings (150 homes), 52 streets, walls 90, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_4 (hamlet): 3 homes, the tier's least is 6
       seed 4 hamlet_4: hamlet scattered/scattered, 5 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_5 (hamlet): 4 homes, the tier's least is 6
       seed 4 hamlet_5: hamlet organic/organic, 7 buildings (4 homes), 6 streets, walls 0, districts []
FAIL they hold their homes: 8 of 20 below three quarters of their tier's least
       seed 3 hamlet_2: the ring faces 31 ways, 100 percent closed
       seed 3 hamlet_2: city radial/radial, 118 buildings (75 homes), 23 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_3: the ring faces 28 ways, 100 percent closed
       seed 3 hamlet_3: metropolis linear/linear, 207 buildings (156 homes), 66 streets, walls 176, districts ["market", "craft", "noble", "temple", "slum"]
       seed 3 hamlet_4 (hamlet): 4 homes, the tier's least is 6
       seed 3 hamlet_4: hamlet organic/organic, 7 buildings (4 homes), 4 streets, walls 0, districts []
       seed 3 hamlet_5 (hamlet): 3 homes, the tier's least is 6
       seed 3 hamlet_5: hamlet scattered/scattered, 6 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_1: the ring faces 23 ways, 100 percent closed
       seed 4 hamlet_1: town linear/linear, 75 buildings (49 homes), 17 streets, walls 80, districts ["market", "craft", "temple"]
       seed 4 hamlet_2: the ring faces 30 ways, 100 percent closed
       seed 4 hamlet_2: city radial/radial, 128 buildings (91 homes), 24 streets, walls 101, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_3: the ring faces 22 ways, 60 percent closed
       seed 4 hamlet_3: metropolis organic/organic, 200 buildings (150 homes), 52 streets, walls 90, districts ["market", "craft", "noble", "temple", "slum"]
       seed 4 hamlet_4 (hamlet): 3 homes, the tier's least is 6
       seed 4 hamlet_4: hamlet scattered/scattered, 5 buildings (3 homes), 4 streets, walls 0, districts []
       seed 4 hamlet_5 (hamlet): 4 homes, the tier's least is 6
       seed 4 hamlet_5: hamlet organic/organic, 7 buildings (4 homes), 6 streets, walls 0, districts []
       heart denser than the edge (strict) in 19 of 20
FAIL walled: 12 of 20, every road leaves by a gate or a gap (0 not)
```

**test_settlement_voice** @ 580f8a80 (rc=1, 165 s)
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
```

**test_town_duties** @ 580f8a80 (rc=1, 498 s)
```
FAIL each has all its duties; lacking 10: ["hearthfolk village of seed 1: stable", "fjordfolk village of seed 1: guard_tower", "imperial village of seed 1: stable", "clanfolk village of seed 1: guard_tower", "fenfolk village of seed 1: stable", "wellfolk village of seed 1: guard_tower", "steppe_riders village of seed 1: stable", "canopy_kin village of seed 1: guard_tower", "hedgefolk village of seed 1: stable", "forgefolk village of seed 1: guard_tower"]
FAIL a smithy, a watch and a stable are built in each; not in 10: ["hearthfolk village of seed 1: no stable", "fjordfolk village of seed 1: no watch", "imperial village of seed 1: no stable", "clanfolk village of seed 1: no watch", "fenfolk village of seed 1: no stable", "wellfolk village of seed 1: no watch", "steppe_riders village of seed 1: no stable", "canopy_kin village of seed 1: no watch", "hedgefolk village of seed 1: no stable", "forgefolk village of seed 1: no watch"]
SUMMARY 2 FAILED
```

**test_town_pride** @ 580f8a80 (rc=1, 421 s)
```
FAIL PR2 three places, three sorts, in 0 of 12 countries
FAIL PR7 its people say it, its neighbours say it otherwise, nobody twice  [["Testhamford: first \'With. There\'s nothing to discuss.\', own 1, near 1 of 6"]]
RESULT town_pride 2 FAILED
```

**test_walk_smooth** @ 580f8a80 (rc=2, 1195 s)
```
    NOTE settlement settlement_hamlet_1, 12 residents, most on the street at 7.33 h (3 walking)
    settlement on foot 6-18 m  walkers  1  walk    1.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.07
    settlement on foot 18-33 m walkers  3  walk   14.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.05  slide 0.14
    settlement at a gallop 6-18 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    settlement at a gallop 18-33 m walkers  1  walk    0.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.97  jitter 0.11  slide 0.54
  [FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
    levy, 7 people             walkers  7  walk   45.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
    NOTE roads at 144 fps done, engine physics 60/s, the tree's own interpolation off
    NOTE settlement settlement_hamlet_1, 12 residents, most on the street at 7.33 h (3 walking)
    settlement on foot 6-18 m  walkers  1  walk    1.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.05
    settlement on foot 18-33 m walkers  3  walk   14.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.05  slide 0.13
    settlement at a gallop 6-18 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    settlement at a gallop 18-33 m walkers  1  walk    0.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.96  jitter 0.11  slide 0.56
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```

**test_we_roof_every_km** @ 580f8a80 (rc=1, 939 s)
```
FAIL RK1 seed 1: no kilometre of road without a roof  [12080 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [7122 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [4382 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [8907 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [6613 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [9851 m bare]
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
FAIL RK1 seed 15: no kilometre of road without a roof  [5274 m bare]
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
FAIL RK1 seed 23: no kilometre of road without a roof  [10970 m bare]
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
FAIL RK1 seed 31: no kilometre of road without a roof  [9588 m bare]
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _country (res://tests/we/test_we_roof_every_km.gd:51)
       [6] _run (res://tests/we/test_we_roof_every_km.gd:42)
FAIL RK1 seed 42: no kilometre of road without a roof  [7859 m bare]
```

**test_we_roof_every_km.on_base_62c9a3d8** @ 44d8c16e (rc=1, 307 s)
```
FAIL RK1 seed 1: no kilometre of road without a roof  [836 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [595 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [50 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [331 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [650 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [49 m bare]
FAIL RK1 seed 15: no kilometre of road without a roof  [721 m bare]
FAIL RK1 seed 23: no kilometre of road without a roof  [29 m bare]
FAIL RK1 seed 31: no kilometre of road without a roof  [145 m bare]
FAIL RK1 seed 42: no kilometre of road without a roof  [1668 m bare]
```

**test_wide_country** @ 580f8a80 (rc=1, 183 s)
```
    memory 1239 MB
    lands: 12 of them in 19 pieces, the middle one 2.15 km2; 0.6% of their borders between lands of another climate; ["alpine", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "mixed_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"]
    6.9 km, single way 0.09, 11101 ms { "ground": 509, "lands.scores": 1440, "lands.choose": 193, "lands.give": 3, "lands.pieces": 151, "lands.wear": 3, "lands.whole": 90, "lands.blend": 410, "lands": 5022, "places": 107, "roads": 2270, "dungeons": 3029 }, 32308dc8 | home:Draidor t1 0m/road 0 home:Ulorford t1 680m/road 1226 home:Draiastead t0 563m/road 1103 home:Wilaemere t1 588m/road 652 town:Fenothas t2 1740m/road 1888 city:Selomar t2 3363m/road 4250 village:Belildor t0 1980m/road 2642 village:Halorford t0 2765m/road 3683 village:Caelunmund t0 3533m/road 4561 village:Corarmere t0 3583m/road 4661 | { "far_stands_in": { "city": 216172782113783832 }, "lands_fit": 13, "scraps": 28, "lands_grown": 1, "lands_at_odds": 11, "wild_sites": 14, "hamlets": 10, "roads": 96, "bridges": 3, "sites": 38, "biomes": 12 }
    memory 1236 MB
    lands: 12 of them in 22 pieces, the middle one 0.95 km2; 1.0% of their borders between lands of another climate; ["alpine", "birch_hills", "crystal_barrens", "deepwood", "fen", "fungal_forest", "highland_moor", "karst", "lakeland", "mixed_forest", "pine_upland", "temperate_meadow"]
    5.8 km, single way 0.00, 7378 ms { "ground": 376, "lands.scores": 1046, "lands.choose": 213, "lands.give": 2, "lands.pieces": 159, "lands.wear": 2, "lands.whole": 80, "lands.blend": 291, "lands": 3316, "places": 92, "roads": 1612, "dungeons": 1863 }, 42e4a4ad | home:Draegard t0 0m/road 0 home:Halilmere t1 581m/road 1247 home:Wiloven t0 600m/road 761 home:Galunwyn t0 668m/road 1015 city:Ulaemund t1 1680m/road 1838 town:Elorthas t1 3381m/road 4436 village:Toraeven t0 1965m/road 3239 village:Eviric t1 2028m/road 3111 village:Zanenric t0 2138m/road 2719 | { "far_stands_in": { "city": 216172782113783826, "town": 216172782113783818 }, "lands_fit": 13, "biomes_patched": 2, "scraps": 33, "lands_grown": 4, "lands_at_odds": 13, "wild_sites": 11, "hamlets": 9, "roads": 95, "bridges": 3, "sites": 35, "biomes": 12 }
    memory 1236 MB
    lands: 12 of them in 14 pieces, the middle one 1.38 km2; 0.0% of their borders between lands of another climate; ["alpine", "badlands", "birch_hills", "chalk_downs", "fungal_forest", "highland_moor", "karst", "olive_terraces", "pine_upland", "steppe", "taiga", "temperate_meadow"]
    5.8 km, single way 0.00, 7531 ms { "ground": 387, "lands.scores": 1069, "lands.choose": 229, "lands.give": 2, "lands.pieces": 106, "lands.wear": 2, "lands.whole": 81, "lands.blend": 293, "lands": 2485, "places": 146, "roads": 2629, "dungeons": 1744 }, a6582971 | home:Yrestead t1 0m/road 0 home:Varenford t0 621m/road 1463 home:Fenunford t0 544m/road 598 home:Ulobrook t1 563m/road 590 town:Moraedor t2 1772m/road 2248 city:Eluwyn t2 3397m/road 4121 village:Draomere t0 1321m/road 1679 village:Gwynendor t1 1351m/road 1979 village:Wilenbrook t0 1398m/road 1945 village:Toromund t0 1481m/road 2807 village:Fenilven t0 1479m/road 1863 village:Quenuven t0 1467m/road 2304 village:Aliwick t1 2169m/road 2618 village:Zanodor t1 2288m/road 3557 village:Draenmere t1 2415m/road 3276 | { "far_stands_in": { "city": 216172782113783834 }, "lands_fit": 17, "scraps": 17, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 12, "hamlets": 15, "roads": 108, "bridges": 5, "sites": 36, "biomes": 12 }
  [FAIL] a journey begun before keeps the near country
    lands: 12 of them in 19 pieces, the middle one 2.15 km2; 0.6% of their borders between lands of another climate; ["alpine", "blossom_vale", "deepwood", "fungal_forest", "highland_moor", "karst", "laurel_forest", "mixed_forest", "necropolis_plain", "pine_upland", "taiga", "temperate_meadow"]
    6.9 km, single way 0.09, 11101 ms { "ground": 509, "lands.scores": 1440, "lands.choose": 193, "lands.give": 3, "lands.pieces": 151, "lands.wear": 3, "lands.whole": 90, "lands.blend": 410, "lands": 5022, "places": 107, "roads": 2270, "dungeons": 3029 }, 32308dc8 | home:Draidor t1 0m/road 0 home:Ulorford t1 680m/road 1226 home:Draiastead t0 563m/road 1103 home:Wilaemere t1 588m/road 652 town:Fenothas t2 1740m/road 1888 city:Selomar t2 3363m/road 4250 village:Belildor t0 1980m/road 2642 village:Halorford t0 2765m/road 3683 village:Caelunmund t0 3533m/road 4561 village:Corarmere t0 3583m/road 4661 | { "far_stands_in": { "city": 216172782113783832 }, "lands_fit": 13, "scraps": 28, "lands_grown": 1, "lands_at_odds": 11, "wild_sites": 14, "hamlets": 10, "roads": 96, "bridges": 3, "sites": 38, "biomes": 12 }
    memory 1236 MB
    lands: 12 of them in 22 pieces, the middle one 0.95 km2; 1.0% of their borders between lands of another climate; ["alpine", "birch_hills", "crystal_barrens", "deepwood", "fen", "fungal_forest", "highland_moor", "karst", "lakeland", "mixed_forest", "pine_upland", "temperate_meadow"]
    5.8 km, single way 0.00, 7378 ms { "ground": 376, "lands.scores": 1046, "lands.choose": 213, "lands.give": 2, "lands.pieces": 159, "lands.wear": 2, "lands.whole": 80, "lands.blend": 291, "lands": 3316, "places": 92, "roads": 1612, "dungeons": 1863 }, 42e4a4ad | home:Draegard t0 0m/road 0 home:Halilmere t1 581m/road 1247 home:Wiloven t0 600m/road 761 home:Galunwyn t0 668m/road 1015 city:Ulaemund t1 1680m/road 1838 town:Elorthas t1 3381m/road 4436 village:Toraeven t0 1965m/road 3239 village:Eviric t1 2028m/road 3111 village:Zanenric t0 2138m/road 2719 | { "far_stands_in": { "city": 216172782113783826, "town": 216172782113783818 }, "lands_fit": 13, "biomes_patched": 2, "scraps": 33, "lands_grown": 4, "lands_at_odds": 13, "wild_sites": 11, "hamlets": 9, "roads": 95, "bridges": 3, "sites": 35, "biomes": 12 }
    memory 1236 MB
    lands: 12 of them in 14 pieces, the middle one 1.38 km2; 0.0% of their borders between lands of another climate; ["alpine", "badlands", "birch_hills", "chalk_downs", "fungal_forest", "highland_moor", "karst", "olive_terraces", "pine_upland", "steppe", "taiga", "temperate_meadow"]
    5.8 km, single way 0.00, 7531 ms { "ground": 387, "lands.scores": 1069, "lands.choose": 229, "lands.give": 2, "lands.pieces": 106, "lands.wear": 2, "lands.whole": 81, "lands.blend": 293, "lands": 2485, "places": 146, "roads": 2629, "dungeons": 1744 }, a6582971 | home:Yrestead t1 0m/road 0 home:Varenford t0 621m/road 1463 home:Fenunford t0 544m/road 598 home:Ulobrook t1 563m/road 590 town:Moraedor t2 1772m/road 2248 city:Eluwyn t2 3397m/road 4121 village:Draomere t0 1321m/road 1679 village:Gwynendor t1 1351m/road 1979 village:Wilenbrook t0 1398m/road 1945 village:Toromund t0 1481m/road 2807 village:Fenilven t0 1479m/road 1863 village:Quenuven t0 1467m/road 2304 village:Aliwick t1 2169m/road 2618 village:Zanodor t1 2288m/road 3557 village:Draenmere t1 2415m/road 3276 | { "far_stands_in": { "city": 216172782113783834 }, "lands_fit": 17, "scraps": 17, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 12, "hamlets": 15, "roads": 108, "bridges": 5, "sites": 36, "biomes": 12 }
  [FAIL] planted: a country chosen by nearness alone is caught
```
