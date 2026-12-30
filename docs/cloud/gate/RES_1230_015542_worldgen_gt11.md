# Result 1230_015542_worldgen_gt11 (final, 11:10 UTC, by GT11)
- branch: claude/prod-worldgen-number4 @ 580f8a80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **26 pass, 25 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 02:07 UTC: the whole request, the six that decide first.

**In short (reds here against the base 62c9a3d8; the reasons are below):**
1. *Safe:* old journeys (test_country_kept, all green), test_two_countries, test_region_switch, test_country_holds, test_first_evening.
2. *The country itself must be mended:* quarters whose streets cross their edge where no way in is (quarter_edge_places, settlement_dress, dress_countries, hamlets_whole); hillforts, and one tor, on ground not raised for them (place_ground, place_room); fields under 2 m wide, "Rect2 size is negative" at settlement_dress.gd:1301; hamlet pads off their level, 19 wet cells, the rise at the bounds, the highroads out (region_pages); the ground round site pads (region_sites); no way to many places off the road (place_signs PS2); biome borders of 6 to 13 m (biome_looks); one matter for two hamlets (hamlet_book); few people out by day in seed 4 (we_settlement_sky); two milestones (roadside); the gallop through a settlement (walk_smooth); the look map built in 29 s of 20 allowed (biome_looks); the density knob (poi_setpieces); the map's rim (map_rim RI5).
3. *The test must be mended, not the game:* wide_country (names no number for the old country), db_mouths MO8 (counts exactly one), we_water_unit (its planted faults no longer bite), post_rail Y (wants more yards than it finds).
4. *Not a fault after all:* **wide_journey WJ4** (red once beside other games, green alone; corrected 11:12 UTC).
5. *Red on the base too:* we_hamlet_sky HS5, biome_flora, modkit_pack_e2e M5, puzzles PH1 (plates; not run on this base, known from the near country), we_roof_every_km (but 10 times worse here).

**test_first_evening_hall is not on 580f8a80** (nor on 62c9a3d8): it came with the hall's rooms (rooms_rev, d270f6f789) on the people branches. Not run. In its place I run test_first_evening of game/tests/pr, which this branch has. The hall's evening with country number 4 can only be proved on the join: ask it there.

**What the switch does.** The base is 62c9a3d8, same box; its rows are here or in RES_1229_232111_worldgen_gt11.
- **test_wide_journey: corrected.** The first run, beside other games, had 6 of 562 people out of doors at noon in Fenarfell (WJ4 red); alone it is 58 or 59 and green, as on the base. The row hangs on how far a loaded box gets, not on the switch.
- test_biome_looks, green on the base (83 s): "every border changes colour over >= 20 m" now fails, with borders of 6, 10 and 13 m (base: the narrowest is 21 m). This is not the clock's doing. The other row is time: the look's map is built in 29.7 s of 20 allowed, beside other games (base 7.0 s); the repeat alone will tell how much of that is the box.
- **Pure plans, red with number 4, green on the base** (nothing in them hangs on the clock, so I do not repeat them alone): test_settlement_dress, test_hamlets_whole, test_quarter_edge_places, test_map_rim RI5, test_place_signs PS2 ("no way to ... 999 m": many places have no way found at all). test_hamlet_book HB3: the same matter given to two hamlets of a country; its base run is under way.
- test_we_settlement_sky SS1, SS2, seed 4: 3 of 12 people out at 11:00; green on the base. Red again alone, the same numbers, so it is not the box.
- test_country_holds: green on both, but 1527 s here against 468 s on the base (each beside other games).
- test_hamlet_book HB3: green on the base (214 s): the switch's.
- test_we_water_unit: green on the base. Here its two planted faults of part H are no longer caught (0 places): with number 4 the test finds no bank and no unasked cell where it looks. The good rows pass, but they prove nothing for the wide country until the plants bite again.
- test_we_hamlet_sky HS5 seed 1: red on the base as well (0 of 7 in, 4 of 7 in the storm): not the switch's.
- test_db_mouths MO8: green on the base. **The test's count, not a fault of the country:** the wide country has two cliff_dwellings, and test_db_mouths.gd:395 wants exactly as many stood bodies as there are kinds (1). Its list of faults is empty. The row wants every kind at least once.
- test_biome_flora: its two red rows (Belorgard's plants, digests 59bccb21 and e7d27af0) are red on the base with the very same digests: old, known since 25 December, not the switch's. The base run was killed for memory after these two rows; since nothing else is red here, I do not repeat it.
- test_poi_setpieces: green on the base in 292 s; here cut at 1801 s, in its part "landforms", still at work. One row was red by then: "world.poi_density 2: more places (60 vs 60)" (base 24 against 20): the wide country already holds 60 at density 1, so the knob's upper half does nothing. It runs again at the end with more time.
- test_place_ground: green on the base; 3 of 779 places on the wrong ground here:
```
seed 1 : place_tor_424_-568 stands only 0.8 m over its land
seed 1 : place_hillfort_-3056_-56 stands only 0.6 m over its land
seed 2 : place_hillfort_-264_-808 stands only 0.3 m over its land
```
- test_region_pages: six rows red here (hamlet pads 13,037 of 236,732 cells off their height; 19 wet cells over a dry neighbour; the rise at the bounds; the two highroads out). Its base run follows; old handoffs name reds in this suite too.
- **test_place_room: an engine error out of the game's own code, only with number 4:** 93 times "Rect2 size is negative" at world/settlement/dress/settlement_dress.gd:1301 (`_outskirts`: `(so[0] as Rect2).grow(-1.0).has_point(p)`): the wide country lays fields narrower than 2 m, and grow(-1) turns them inside out. 0 times on the base. The suite was cut at 1800 s (base: green in 444 s); its 40 seeds run again in four parts.
- test_region_pages on the base: 2 of the 6 rows are red there too (Belorgard's shipped field cache; the rise as a slope in seeds 2 to 8). **The switch's are four:** hamlet pads off their height, 19 wet cells over a dry neighbour, the rise at the bounds (9.2 m in 2 m at (-304, 3698)), the two highroads out.
- test_region_sites: two rows red (a second design takes 31.8 s, a time; the ground round a site's pad 1.264 m off, CALLERS.md allows 0.78). test_roadside: 36 of 38 milestones stand. Base runs follow.
- **test_wide_country, "a journey begun before keeps the near country": the test's fault, no old journey is touched.** test_wide_country.gd:293 builds the old country with `Inputs.build(1, rows, 0, {})` and names no number, so it now gets the new default. It must name the old number there. The planted row below it is red for the same reason. test_country_kept (journeys begun before, opened) is green here.
- test_dress_countries: 14 countries with 1 to 8 breaches each, the same kinds as in test_quarter_edge_places and test_settlement_dress: streets that cross a quarter's edge where no way in is, open edges, trees on the spoil_heap or the hide_frames.
- test_region_sites on the base: its row of time is red there as well ("the same seed and plan give the same sites", 1.9 s; here 31.8 s). The pad's ground (1.264 m of 0.78 allowed) is the switch's. test_roadside: green on the base, the switch's (two milestones missing).
- test_post_rail Y 2: red here; only 47 m of yard rails found, no fault among them, so the row wants more yards than its place now has. Base run below.
- test_walk_smooth: two rows of the gallop in a settlement (the standing foot moves at 0.54 and 0.56 of the body's speed); it took 9.1 GB. Base run follows.
- test_dress_countries on the base: red too, with 2 breaches in 108 settlements (an inn without a hitching rail, seeds 6 and 9). Every breach named above is the switch's. test_post_rail: green on the base. test_modkit_pack_e2e M5: red on the base as well, not the switch's.
- test_place_room in parts, faults by name: seed 7 place_oracle_cave_2940_1512, a slope goes through its wall at (2950.5, 1523.0); seed 9 place_hillfort_-2824_-800 only 0.9 m over its land; seed 11 frozen place_hillfort_-1592_240, 0.1 m; seed 13 place_hillfort_2192_-1344, 0.5 m. **It is always the hillfort** (test_place_ground names two more, and a tor): its ground is not raised as its kind asks. 839 places in ten countries take 678 s.
- test_site_puzzles_by_hand runs in parts: everything but the play by keys once whole, then PH6 (each place played by keys) seed by seed, 1 to 12, with REALM_PZ_QUICK=1. The six places laid out by hand are not laid by a country and are left out.
- test_place_room, seeds 21 to 40, faults by name:
```
seed 23 : place_hillfort_2728_-544 stands only 0.8 m over its land
seed 25 : place_hillfort_2584_-2160 stands only 0.5 m over its land
seed 25 : place_hillfort_2888_824 stands only 0.6 m over its land
seed 32 : place_hillfort_-2072_128 stands only 0.7 m over its land
```
- test_we_roof_every_km RK1: in all ten countries looked at, long roads have no roof within a kilometre (4.4 to 12.1 km bare in all): the wide country has longer roads and no more shelters. Base run follows.
- test_we_roof_every_km RK1: red on the base as well, in all ten countries, but by far less: 29 to 1668 m bare there, 4382 to 12080 m here. Old, and made much worse by the switch.
- test_site_puzzles_by_hand, all rows but PH6: 25 of 26. PH1: six pressure plates refuse a step (s1_site_31, s2_site_30, s3_site_3, _7, _12, _23): the same fault as the known one on the near country (s3_site_12 plate4), only met more often.
- test_site_puzzles_by_hand PH6, seeds 1 and 2: **80 of 80 places are played to their end with keys only.** The one red row in each is PH1, the plates.
- PH6, seed 3: s3_site_28 (cult_shrine, 28 rooms) is not finished: its bell_chime pz1 on L2, room L2R06, stays unsolved. That place runs once more by itself.
- **PH6, s3_site_28 fails every time (2 of 2):** the bell_chime pz1 in room L2R06 stays unsolved for the bot with keys. Seeds 4 and 5: 80 of 80. The places of seeds 6 and 8 are named below.
- **PH6, s6_site_31 (warren, 8 rooms) cannot be finished by the bot:** many_way_lock pz0 in L0R06, "not to be got at: L0 pz0/key0 (0 places near it)", "no way to it". The key seems to lie where nobody can stand near it, so a player may be held up as well. A place to look at by eye.
- **The same fault in three places: s6_site_31, s6_site_38 (barrow, L0R08) and s8_site_10 (haunted_manor, L1R07).** Each time the many_way_lock, each time its key0 with "0 places near it". This is a fault of how the lock is laid in a room, not of the country; the wide one has more dungeons, so it is met more often. For the dungeons lane.
- **PH6, all twelve seeds: 458 of 462 places are finished by keys alone.** The four that are not: s3_site_28 (bell_chime), s6_site_31, s6_site_38 and s8_site_10 (the key0 of the many_way_lock, out of reach).
- test_poi_setpieces with time enough: **it ends after 2947 s (base: 292 s), 175 of 176**; the one red row is the density knob (60 against 60).
- test_biome_looks once more alone: both rows red again, the look map built in 29.2 s with nothing beside it (base 7.0 s, 20 allowed): **not the box, the wide country.** The borders are the same to the metre.
- test_walk_smooth: **green on the base (953 s, alone), red twice here, the same two rows:** the gallop through a settlement at 18 to 33 m, the standing foot at 0.54 and 0.56 of the body's speed. The switch's: it rides through another settlement now.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_region_switch | 580f8a80 | pass | 392 | 4.7 | 0 | 1 | 2 |
| test_two_countries | 580f8a80 | pass | 569 | 4.9 | 0 | 1 | 2 |
| test_country_kept | 580f8a80 | pass | 456 | 4.8 | 0 | 1 | 1 |
| test_wide_journey | 580f8a80 | **FAIL** rc=1 | 424 | 5.3 | 0 | 1 | 1 |
| test_first_evening | 580f8a80 | pass | 466 | 4.8 | 0 | 1 | 1 |
| test_wide_journey (base 62c9a3d8) | 62c9a3d8 | pass | 362 | 5.2 | 0 | 1 | 1 |
| test_region_plan | 580f8a80 | pass | 61 | 3.1 | 0 | 1 | 1 |
| test_biome_looks | 580f8a80 | **FAIL** rc=1 | 193 | 3.1 | 0 | 0 | 1 |
| test_country_holds | 580f8a80 | pass | 1527 | 6.6 | 0 | 1 | 1 |
| test_settlement_dress | 580f8a80 | **FAIL** rc=1 | 551 | 3.2 | 0 | 0 | 1 |
| test_hamlets_whole | 580f8a80 | **FAIL** rc=1 | 563 | 3.2 | 0 | 0 | 1 |
| test_lands_asked | 580f8a80 | pass | 41 | 3.1 | 0 | 2 | 2 |
| test_quarter_edge_places | 580f8a80 | **FAIL** rc=1 | 606 | 3.3 | 0 | 0 | 2 |
| test_map_rim | 580f8a80 | **FAIL** rc=1 | 64 | 3.0 | 0 | 0 | 2 |
| test_place_signs | 580f8a80 | **FAIL** rc=1 | 186 | 3.2 | 0 | 0 | 2 |
| test_map_rim (base 62c9a3d8) | 62c9a3d8 | pass | 45 | 2.9 | 0 | 0 | 2 |
| test_we_settlement_sky | 580f8a80 | **FAIL** rc=1 | 138 | 3.2 | 0 | 1 | 2 |
| test_hamlet_book | 580f8a80 | **FAIL** rc=1 | 355 | 3.3 | 0 | 0 | 2 |
| test_we_settlement_sky (base 62c9a3d8) | 62c9a3d8 | pass | 69 | 3.2 | 0 | 1 | 2 |
| test_roadside_clear | 580f8a80 | pass | 180 | 3.1 | 0 | 0 | 2 |
| test_we_hamlet_sky | 580f8a80 | **FAIL** rc=1 | 138 | 3.2 | 0 | 1 | 2 |
| test_hamlet_book (base 62c9a3d8) | 62c9a3d8 | pass | 214 | 3.2 | 0 | 0 | 2 |
| test_we_hamlet_sky (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 69 | 3.2 | 0 | 1 | 2 |
| test_we_water_unit | 580f8a80 | **FAIL** rc=1 | 136 | 3.9 | 0 | 0 | 2 |
| test_place_asks | 580f8a80 | pass | 133 | 3.1 | 0 | 0 | 2 |
| test_n_roles_count | 580f8a80 | pass | 848 | 3.3 | 0 | 0 | 2 |
| test_places_apart | 580f8a80 | pass | 216 | 3.2 | 0 | 0 | 2 |
| test_we_water_unit (base 62c9a3d8) | 62c9a3d8 | pass | 100 | 3.9 | 0 | 0 | 2 |
| test_wild_country_data | 580f8a80 | pass | 184 | 3.2 | 0 | 0 | 2 |
| test_over_the_way | 580f8a80 | pass | 219 | 3.2 | 0 | 0 | 2 |
| test_wild_scenic_lands | 580f8a80 | pass | 389 | 3.2 | 0 | 0 | 2 |
| test_site_dungeon_story | 580f8a80 | pass | 141 | 3.1 | 0 | 0 | 2 |
| test_dungeon_roster | 580f8a80 | pass | 408 | 3.5 | 0 | 0 | 2 |
| test_site_presets | 580f8a80 | pass | 307 | 4.3 | 0 | 0 | 2 |
| test_snow_rule | 580f8a80 | pass | 257 | 3.8 | 0 | 0 | 2 |
| test_db_mouths | 580f8a80 | **FAIL** rc=1 | 824 | 3.2 | 0 | 0 | 2 |
| test_biome_fauna | 580f8a80 | pass | 277 | 4.0 | 0 | 1 | 2 |
| test_biome_flora | 580f8a80 | **FAIL** rc=1 | 406 | 4.1 | 0 | 0 | 2 |
| test_db_mouths (base 62c9a3d8) | 62c9a3d8 | pass | 239 | 3.2 | 0 | 0 | 2 |
| test_country_ahead | 580f8a80 | pass | 145 | 3.2 | 0 | 0 | 2 |
| test_biome_flora (base 62c9a3d8) | 62c9a3d8 | **killed, probably for memory: no verdict** | 424 | 4.1 | 0 | 0 | 2 |
| test_far_water | 580f8a80 | pass | 766 | 3.2 | 0 | 0 | 2 |
| test_poi_setpieces | 580f8a80 | **no end, cut at 1801 s** | 1802 | 4.1 | 0 | 0 | 2 |
| test_poi_setpieces (base 62c9a3d8) | 62c9a3d8 | pass | 292 | 3.9 | 0 | 0 | 1 |
| test_gate_roads_clear | 580f8a80 | pass | 324 | 3.3 | 0 | 0 | 2 |
| test_region_lay | 580f8a80 | pass | 164 | 3.2 | 0 | 0 | 2 |
| test_place_ground | 580f8a80 | **FAIL** rc=1 | 440 | 3.3 | 0 | 0 | 2 |
| test_region_pages | 580f8a80 | **FAIL** rc=1 | 898 | 4.8 | 0 | 1 | 2 |
| test_place_ground (base 62c9a3d8) | 62c9a3d8 | pass | 208 | 3.2 | 0 | 0 | 2 |
| test_place_room | 580f8a80 | **no end, cut at 1800 s** | 1801 | 3.8 | 0 | 0 | 2 |
| test_place_room (base 62c9a3d8) | 62c9a3d8 | pass | 444 | 3.8 | 0 | 0 | 1 |
| test_region_sites | 580f8a80 | **FAIL** rc=1 | 262 | 4.1 | 0 | 0 | 2 |
| test_region_pages (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 314 | 4.4 | 0 | 1 | 1 |
| test_roadside | 580f8a80 | **FAIL** rc=1 | 166 | 3.8 | 0 | 0 | 1 |
| test_wide_country | 580f8a80 | **FAIL** rc=1 | 145 | 3.2 | 0 | 0 | 2 |
| test_region_sites (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 161 | 4.1 | 0 | 0 | 1 |
| test_roadside (base 62c9a3d8) | 62c9a3d8 | pass | 92 | 3.8 | 0 | 0 | 2 |
| test_post_rail | 580f8a80 | **FAIL** rc=1 | 116 | 3.8 | 0 | 0 | 2 |
| test_wide_country (base 62c9a3d8) | 62c9a3d8 | pass | 132 | 3.2 | 0 | 0 | 2 |
| test_dress_countries | 580f8a80 | **FAIL** rc=1 | 823 | 3.2 | 0 | 0 | 2 |
| test_walk_smooth | 580f8a80 | **FAIL** rc=2 | 947 | 9.1 | 0 | 0 | 2 |
| test_post_rail (base 62c9a3d8) | 62c9a3d8 | pass | 86 | 3.8 | 0 | 0 | 1 |
| test_dress_countries (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 139 | 3.2 | 0 | 0 | 0 |
| test_we_road_ahead | 580f8a80 | pass | 206 | 4.7 | 0 | 0 | 2 |
| test_wild_monsters | 580f8a80 | pass | 88 | 3.2 | 0 | 0 | 2 |
| test_n_angling_e2e [--fixed-fps 60] | 580f8a80 | pass | 248 | 4.8 | 0 | 1 | 2 |
| test_modkit_pack_e2e | 580f8a80 | **FAIL** rc=1 | 119 | 3.1 | 0 | 0 | 2 |
| test_place_room (seeds 1 to 10) | 580f8a80 | **FAIL** rc=1 | 795 | 3.8 | 0 | 0 | 2 |
| test_modkit_pack_e2e (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 65 | 3.1 | 0 | 0 | 2 |
| test_place_room (seeds 11 to 20) | 580f8a80 | **FAIL** rc=1 | 778 | 3.7 | 0 | 0 | 2 |
| test_place_room (seeds 21 to 30) | 580f8a80 | **FAIL** rc=1 | 748 | 3.8 | 0 | 0 | 2 |
| test_place_room (seeds 31 to 40) | 580f8a80 | **FAIL** rc=1 | 730 | 3.8 | 0 | 0 | 2 |
| test_we_roof_every_km | 580f8a80 | **FAIL** rc=1 | 722 | 3.2 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (all rows but PH6) | 580f8a80 | **FAIL** rc=1 | 949 | 4.1 | 0 | 0 | 2 |
| test_we_roof_every_km (base 62c9a3d8) | 62c9a3d8 | **FAIL** rc=1 | 320 | 3.2 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 1) | 580f8a80 | **FAIL** rc=1 | 2510 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 2) | 580f8a80 | **FAIL** rc=1 | 2495 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 3) | 580f8a80 | **FAIL** rc=1 | 2182 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 4) | 580f8a80 | **FAIL** rc=1 | 2437 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 5) | 580f8a80 | **FAIL** rc=1 | 2575 | 4.6 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, s3_site_28 again) | 580f8a80 | **FAIL** rc=1 | 546 | 4.3 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 6) | 580f8a80 | **FAIL** rc=1 | 2482 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 7) | 580f8a80 | **FAIL** rc=1 | 2143 | 4.6 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 8) | 580f8a80 | **FAIL** rc=1 | 2324 | 4.6 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 9) | 580f8a80 | **FAIL** rc=1 | 2322 | 4.6 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 10) | 580f8a80 | **FAIL** rc=1 | 2414 | 4.6 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 11) | 580f8a80 | **FAIL** rc=1 | 2476 | 4.5 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 12) | 580f8a80 | **FAIL** rc=1 | 2552 | 4.6 | 0 | 0 | 2 |
| test_poi_setpieces (again, 5400 s) | 580f8a80 | **FAIL** rc=1 | 2947 | 4.1 | 0 | 0 | 1 |
| test_biome_looks (again, alone) | 580f8a80 | **FAIL** rc=1 | 215 | 3.1 | 0 | 0 | 0 |
| test_walk_smooth (again, alone) | 580f8a80 | **FAIL** rc=2 | 1115 | 9.1 | 0 | 0 | 0 |
| test_walk_smooth (base 62c9a3d8) | 62c9a3d8 | pass | 953 | 9.2 | 0 | 0 | 0 |
| test_we_settlement_sky (again, alone) | 580f8a80 | **FAIL** rc=1 | 113 | 3.2 | 0 | 1 | 0 |
| test_wide_journey (again, alone) | 580f8a80 | pass | 370 | 5.1 | 0 | 1 | 0 |

**test_wide_journey** @ 580f8a80 (rc=1, 424 s)
```
FAIL WJ4 he is in the city, and it is awake  [Fenarfell; 562 people, 6 of them out of doors at 12:00]
```

**test_biome_looks** @ 580f8a80 (rc=1, 193 s)
```
FAIL the map builds on workers in 29719 ms
FAIL every border changes colour over >= 20 m ([6, 10, 13, 23, 25, 33, 34, 36, 37, 41, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 51, 52, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

**test_settlement_dress** @ 580f8a80 (rc=1, 551 s)
```
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
FAIL seed 3: the rule holds on 5 settlements (5 breaches)
FAIL the planner's streets and door paths keep their level and ground under the dressing (985 points, 17 changed)
SETTLEMENT DRESS: 3 FAILED
```

**test_hamlets_whole** @ 580f8a80 (rc=1, 563 s)
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.05 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
SUMMARY 1 FAILED
```

**test_quarter_edge_places** @ 580f8a80 (rc=1, 606 s)
```
FAIL QP1 50 quarters, 33 with a line, 4788 m of it, 76 ways in, 27 open on a side; 19 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in; seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in; seed 3 q0: open at (-41.5, 603.3); seed 3 settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in; seed 3 q0: open at (326.2, 1671.1); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in; seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in; seed 7 settlement_hamle
```

**test_map_rim** @ 580f8a80 (rc=1, 64 s)
```
CHECK FAIL RI5: batch 9's rim is laid into the one grid [{ "ok": true, "error": "" }, 21, 17]
TEST map_rim FAIL (11 checks, 1 failed)
```

**test_place_signs** @ 580f8a80 (rc=1, 186 s)
```
FAIL PS2 a way leads from the road to the spot of what lies a little off it  [254 ways, 89 of them far ones, ["wc:peat_cuttings:793_49: wet", "wc:peat_cuttings:793_49: wet", "wc:peat_cuttings:793_49: wet", "wc:peat_cuttings:793_49: wet"]; no way to ["waterfall_grotto 999 m", "giant_grave 999 m", "wishing_well 999 m", "wayshrine 999 m", "hillfort 999 m", "wayshrine 999 m", "gallows_hill 999 m", "hillfort 999 m", "wayshrine 999 m", "wayshrine 999 m", "waterfall_grotto 999 m", "tor 999 m", "hillfort 999 m", "waterfall_grotto 999 m", "giant_tree 999 m", "giant_grave 999 m", "windmill 999 m", "kurgan 999 m", "waterfall_grotto 999 m", "windmill 999 m", "kurgan 999 m", "hermit_cottage 999 m", "kurgan 999 m", "hermit_cottage 999 m", "waterfall_grotto 999 m", "wayshrine 999 m", "waterfall_grotto 999 m"]]
```

**test_we_settlement_sky** @ 580f8a80 (rc=1, 138 s)
```
FAIL SS1 seed 4: fair: everybody by their own day  [12 people, 3 out at 11:00]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
```

**test_hamlet_book** @ 580f8a80 (rc=1, 355 s)
```
FAIL HB3 54 hamlets of 5 seeds have their matter, each its own; every end by word is reached, every step has a goal  [["seed 2: black_rye twice", "seed 2: hung_saw twice", "seed 2: night_hammer twice", "seed 2: eleven_sheep twice", "seed 2: night_hammer twice", "seed 3: no_driver twice", "seed 3: night_hammer twice", "seed 3: black_rye twice", "seed 3: black_rye twice", "seed 3: eleven_sheep twice", "seed 5: eleven_sheep twice", "seed 5: no_driver twice", "seed 5: black_rye twice", "seed 7: no_driver twice", "seed 7: no_driver twice", "seed 7: eleven_sheep twice", "seed 7: night_hammer twice", "seed 11: no_driver twice", "seed 11: night_hammer twice", "seed 11: eleven_sheep twice"]]
HAMLET BOOK: 1 FAILED
```

**test_we_hamlet_sky** @ 580f8a80 (rc=1, 138 s)
```
FAIL HS5 seed 1: they go in under it on their own feet, and come out  [[0, 6], in the storm [4, 6], after [0, 6], fastest 0.90 m/s]
```

**test_we_hamlet_sky (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 69 s)
```
FAIL HS5 seed 1: they go in under it on their own feet, and come out  [[0, 7], in the storm [4, 7], after [0, 7], fastest 0.90 m/s]
```

**test_we_water_unit** @ 580f8a80 (rc=1, 136 s)
```
FAIL H (fault) with a cell before her that she never asked about she slipped through at 0
FAIL H (fault) a horse that does not scramble up a bank is caught in the river at 0 places
```

**test_db_mouths** @ 580f8a80 (rc=1, 824 s)
```
  [FAIL] MO8 2 of 1 stand in a country, no piece in them, the way out leads out -- []
SUMMARY: 21/22 PASS, 1 FAIL
```

**test_biome_flora** @ 580f8a80 (rc=1, 406 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (59bccb21f39f632e/11055, expected e49e11a9e773e9be/11126)
FAIL A the woods the game plants in Belorgard unchanged (e7d27af0738d2c44/6147, expected 958a15b216946b3b/6196)
```

**test_biome_flora (base 62c9a3d8)** @ 62c9a3d8 (rc=-9, 424 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (59bccb21f39f632e/11055, expected e49e11a9e773e9be/11126)
FAIL A the woods the game plants in Belorgard unchanged (e7d27af0738d2c44/6147, expected 958a15b216946b3b/6196)
```

**test_poi_setpieces** @ 580f8a80 (rc=-9, 1802 s)
```
  FAIL world.poi_density 2: more places (60 vs 60)
```

**test_place_ground** @ 580f8a80 (rc=1, 440 s)
```
FAIL 779 places in 12 countries stand on the ground their kind asks for: 3 faults
SUMMARY 1 FAILED
```

**test_region_pages** @ 580f8a80 (rc=1, 898 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_7da6d344248838adeb507f45.bin and user:voxel_field_7da6d344248838adeb507f45.bin)
FAIL hamlet pads are level (13037 of 236732 cells off their pad's height)
FAIL water lies in its bed: 829168 wet cells, 0 with no ground under the water, 19 standing more than 0.5 m over a dry neighbour; along the river's middle the water is 0.95 m deep at least (0 of 4508 places dry or under 0.5 m)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [5.0, 12.3, 6.9, 11.1, 5.7, 4.7] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 1726 places round them (134 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 31 m inside the bounds on average and up to 90 m; mean climb from the foot to the wall 73 m; steepest 2 m climbs 9.2 m at (-304.0, 3698.0) in laurel_forest (a slope, not a wall of blocks)
FAIL each of the 2 highroads that leave the valley runs up a pass: the bed climbs at least -0.3 m in its first 120 m past the bounds, never steeper than 8%
REGION PAGES: 6 FAILED
```

**test_place_room** @ 580f8a80 (rc=-9, 1801 s)
```
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _run (res://world/region/tests/test_place_room.gd:54)
ERROR: Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size.
   at: has_point (./core/math/rect2.h:189)
   GDScript backtrace (most recent call first):
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _run (res://world/region/tests/test_place_room.gd:54)

```

**test_region_sites** @ 580f8a80 (rc=1, 262 s)
```
FAIL the same seed and plan give the same sites (digest 394e7047fdbe4d0b; a second design 31807 ms, its site plan 23010.2 ms)
FAIL off a built page the design levels the site's pads: on the yard 0.000 m off at worst, everywhere round it 1.264 m (CALLERS.md's 0.78 m), mean 0.062 m (was 0.226); the yard's material 374 of 374 points
REGION SITES: 2 FAILED
```

**test_region_pages (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 314 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_7da6d344248838adeb507f45.bin and user:voxel_field_7da6d344248838adeb507f45.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [7.1, 4.8, 14.3, 18.4, 5.4, 18.0] m; shoulders that end sheer are found (9.6 m)
REGION PAGES: 2 FAILED
```

**test_roadside** @ 580f8a80 (rc=1, 166 s)
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
ROADSIDE: 1 FAILED
```

**test_wide_country** @ 580f8a80 (rc=1, 145 s)
```
  [FAIL] a journey begun before keeps the near country
  [FAIL] planted: a country chosen by nearness alone is caught
```

**test_region_sites (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 161 s)
```
FAIL the same seed and plan give the same sites (digest b9ee823826c68a2c; a second design 1945 ms, its site plan 1472.0 ms)
REGION SITES: 1 FAILED
```

**test_post_rail** @ 580f8a80 (rc=1, 116 s)
```
FAIL Y 2 yards and paddocks: 29 posts, 27 bays, 47 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```

**test_dress_countries** @ 580f8a80 (rc=1, 823 s)
```
FAIL seed 1 hot: 1 breaches in 5 settlements ["settlement_hamlet_2: pine_a at (-581.25, 44.5) stands on the spoil_heap"]
FAIL seed 2 : 3 breaches in 5 settlements ["q0: open at (-500.7, 440.2)", "settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in", "q0: open at (-627.7, -766.7)"]
FAIL seed 2 frozen: 2 breaches in 5 settlements ["q0: open at (-500.7, 440.0)", "settlement_hamlet_5: thicket at (-2879.0, -1792.5) stands on the spoil_heap"]
FAIL seed 3 : 5 breaches in 5 settlements ["settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in", "settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in", "q0: open at (-41.5, 603.3)", "settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in", "q0: open at (326.2, 1671.1)"]
FAIL seed 4 : 1 breaches in 5 settlements ["q0: nobody comes from its middle to the way in at (532.0, 60.1)"]
FAIL seed 4 frozen: 1 breaches in 5 settlements ["settlement_hamlet_4: birch_a at (920.25, 1503.75) stands on the hide_frames"]
FAIL seed 5 frozen: 4 breaches in 5 settlements ["settlement_hamlet_2: birch_a at (734.75, -242.0) stands on the spoil_heap", "settlement_hamlet_5: q0: street 1 crosses its edge at (3222.6, -389.5) and is no way in", "settlement_hamlet_5: q0: street 1 crosses its edge at (3257.8, -376.8) and is no way in", "q0: open at (3223.2, -398.3)"]
FAIL seed 6 : 2 breaches in 5 settlements ["settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in", "settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in"]
FAIL seed 6 hot: 1 breaches in 5 settlements ["settlement_hamlet_3: thicket at (201.75, -637.25) stands on the spoil_heap"]
FAIL seed 7 : 8 breaches in 5 settlements ["settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in", "settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in", "q0: nobody comes from its middle to the way in at (650.0, -193.6)", "q0: nobody comes from its middle to the way in at (642.5, -199.3)", "q0: nobody comes from its middle to the way in at (641.1, -201.4)"]
FAIL seed 8 frozen: 1 breaches in 5 settlements ["q0: open at (941.0, 3221.3)"]
FAIL seed 8 hot: 2 breaches in 5 settlements ["settlement_hamlet_5: q0: street 2 crosses its edge at (948.0, 3234.4) and is no way in", "q0: open at (940.8, 3217.3)"]
FAIL seed 11 : 2 breaches in 5 settlements ["settlement_hamlet_1: bench at (-348.75, 548.25) stands in what the plot of settlement_hamlet_1_b0 keeps free", "settlement_hamlet_4: pine_a at (1087.75, -1316.25) stands on the spoil_heap"]
FAIL seed 11 hot: 2 breaches in 5 settlements ["settlement_hamlet_3: q0: street 0 crosses its edge at (231.8, 602.8) and is no way in", "q0: open at (226.4, 608.1)"]
FAIL seed 12 hot: 1 breaches in 5 settlements ["q0: open at (1201.9, 1260.0)"]
SUMMARY FAILED (36 breaches in 180 settlements of 36 countries)
```

**test_walk_smooth** @ 580f8a80 (rc=2, 947 s)
```
  [FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```

**test_dress_countries (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 139 s)
```
FAIL seed 6 : 1 breaches in 3 settlements ["settlement_hamlet_2: the inn settlement_hamlet_2_b0 has no hitching rail"]
FAIL seed 9 : 1 breaches in 3 settlements ["settlement_hamlet_2: the inn settlement_hamlet_2_b2 has no hitching rail"]
SUMMARY FAILED (2 breaches in 108 settlements of 36 countries)
```

**test_modkit_pack_e2e** @ 580f8a80 (rc=1, 119 s)
```
CHECK FAIL M5 the settlement planner places the building in the heath's settlements, raised as its model 0
TEST modkit_pack_e2e FAIL (33 checks, 1 failed)
```

**test_place_room (seeds 1 to 10)** @ 580f8a80 (rc=1, 795 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 2 faults
SUMMARY 1 FAILED
```

**test_modkit_pack_e2e (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 65 s)
```
CHECK FAIL M5 the settlement planner places the building in the heath's settlements, raised as its model 0
TEST modkit_pack_e2e FAIL (33 checks, 1 failed)
```

**test_place_room (seeds 11 to 20)** @ 580f8a80 (rc=1, 778 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 2 faults
SUMMARY 1 FAILED
```

**test_place_room (seeds 21 to 30)** @ 580f8a80 (rc=1, 748 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 3 faults
SUMMARY 1 FAILED
```

**test_place_room (seeds 31 to 40)** @ 580f8a80 (rc=1, 730 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 1 faults
SUMMARY 1 FAILED
```

**test_we_roof_every_km** @ 580f8a80 (rc=1, 722 s)
```
FAIL RK1 seed 1: no kilometre of road without a roof  [12080 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [7122 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [4382 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [8907 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [6613 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [9851 m bare]
FAIL RK1 seed 15: no kilometre of road without a roof  [5274 m bare]
FAIL RK1 seed 23: no kilometre of road without a roof  [10970 m bare]
FAIL RK1 seed 31: no kilometre of road without a roof  [9588 m bare]
FAIL RK1 seed 42: no kilometre of road without a roof  [7859 m bare]
```

**test_site_puzzles_by_hand (all rows but PH6)** @ 580f8a80 (rc=1, 949 s)
```
  [FAIL] PH1 30001 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s2_site_30 pz3 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s3_site_3 pz1 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_7 pz2 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in ", "s3_site_23 pz1 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 25/26 PASS, 1 FAIL
```

**test_we_roof_every_km (base 62c9a3d8)** @ 62c9a3d8 (rc=1, 320 s)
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

**test_site_puzzles_by_hand (PH6, seed 1)** @ 580f8a80 (rc=1, 2510 s)
```
  [FAIL] PH1 2721 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 65/66 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 2)** @ 580f8a80 (rc=1, 2495 s)
```
  [FAIL] PH1 5417 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s2_site_30 pz3 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 65/66 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 3)** @ 580f8a80 (rc=1, 2182 s)
```
  [FAIL] PH1 4814 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s3_site_3 pz1 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_7 pz2 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in ", "s3_site_23 pz1 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s3_site_28 cult_shrine: 3 puzzles, 28 rooms, 10 min -- ["pz1 bell_chime L2 L2R06"] [] (94125 ms)
SUMMARY: 59/61 PASS, 2 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 4)** @ 580f8a80 (rc=1, 2437 s)
```
  [FAIL] PH1 5130 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s4_site_30 pz1 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 65/66 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 5)** @ 580f8a80 (rc=1, 2575 s)
```
  [FAIL] PH1 5236 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s5_site_19 pz2 pressure_plates: [\"plate2\", (0.0, 0.0)] refused in "]
SUMMARY: 65/66 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, s3_site_28 again)** @ 580f8a80 (rc=1, 546 s)
```
  [FAIL] PH1 4814 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s3_site_3 pz1 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_7 pz2 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in ", "s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in ", "s3_site_23 pz1 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s3_site_28 cult_shrine: 3 puzzles, 28 rooms, 10 min -- ["pz1 bell_chime L2 L2R06"] [] (90081 ms)
SUMMARY: 25/27 PASS, 2 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 6)** @ 580f8a80 (rc=1, 2482 s)
```
  [FAIL] PH1 5263 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s6_site_15 pz3 pressure_plates: [\"plate2\", (0.0, 0.0)] refused in ", "s6_site_19 pz2 pressure_plates: [\"plate0\", (0.0, 0.0)] refused in ", "s6_site_29 pz1 pressure_plates: [\"plate0\", (0.0, 0.0)] refused in ", "s6_site_33 pz1 pressure_plates: [\"plate0\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s6_site_31 warren: 1 puzzles, 8 rooms, 3 min -- ["pz0 many_way_lock L0 L0R06"] ["not to be got at: L0 pz0/key0 (0 places near it)", "puzzle stopped: L0 pz0 many_way_lock at key0 (no way to it)"] (20791 ms)
  [FAIL] PH6 s6_site_38 barrow: 4 puzzles, 23 rooms, 10 min -- ["pz0 many_way_lock L0 L0R08"] ["not to be got at: L0 pz0/key0 (0 places near it)", "puzzle stopped: L0 pz0 many_way_lock at key0 (no way to it)"] (81957 ms)
SUMMARY: 63/66 PASS, 3 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 7)** @ 580f8a80 (rc=1, 2143 s)
```
  [FAIL] PH1 5145 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 61/62 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 8)** @ 580f8a80 (rc=1, 2324 s)
```
  [FAIL] PH1 5105 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s8_site_33 pz1 pressure_plates: [\"plate3\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s8_site_10 haunted_manor: 2 puzzles, 17 rooms, 7 min -- ["pz1 many_way_lock L1 L1R07"] ["not to be got at: L1 pz1/key0 (0 places near it)", "puzzle stopped: L1 pz1 many_way_lock at key0 (no way to it)"] (48259 ms)
SUMMARY: 64/66 PASS, 2 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 9)** @ 580f8a80 (rc=1, 2322 s)
```
  [FAIL] PH1 5193 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 62/63 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 10)** @ 580f8a80 (rc=1, 2414 s)
```
  [FAIL] PH1 5193 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 62/63 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 11)** @ 580f8a80 (rc=1, 2476 s)
```
  [FAIL] PH1 5162 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in ", "s11_site_36 pz1 pressure_plates: [\"plate2\", (0.0, 0.0)] refused in "]
SUMMARY: 65/66 PASS, 1 FAIL
```

**test_site_puzzles_by_hand (PH6, seed 12)** @ 580f8a80 (rc=1, 2552 s)
```
  [FAIL] PH1 5217 tangles, every one has a way on -- ["s1_site_31 pz2 pressure_plates: [\"plate1\", (0.0, 0.0)] refused in "]
SUMMARY: 62/63 PASS, 1 FAIL
```

**test_poi_setpieces (again, 5400 s)** @ 580f8a80 (rc=1, 2947 s)
```
  FAIL world.poi_density 2: more places (60 vs 60)
RESULT: FAIL
```

**test_biome_looks (again, alone)** @ 580f8a80 (rc=1, 215 s)
```
FAIL the map builds on workers in 38413 ms
FAIL every border changes colour over >= 20 m ([6, 10, 13, 23, 25, 33, 34, 36, 37, 41, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 51, 52, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

**test_walk_smooth (again, alone)** @ 580f8a80 (rc=2, 1115 s)
```
  [FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```

**test_we_settlement_sky (again, alone)** @ 580f8a80 (rc=1, 113 s)
```
FAIL SS1 seed 4: fair: everybody by their own day  [12 people, 3 out at 11:00]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
```
