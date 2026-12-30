# Result 1230_015542_worldgen_gt11 (part, 45 to come, 02:48 UTC, by GT11)
- branch: claude/prod-worldgen-number4 @ 580f8a80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **5 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 02:07 UTC: the whole request, the six that decide first.

**test_first_evening_hall is not on 580f8a80** (nor on 62c9a3d8): it came with the hall's rooms (rooms_rev, d270f6f789) on the people branches. Not run. In its place I run test_first_evening of game/tests/pr, which this branch has. The hall's evening with country number 4 can only be proved on the join: ask it there.

Still to come: test_biome_fauna, test_biome_flora, test_country_ahead, test_country_holds, test_db_mouths, test_dress_countries, test_dungeon_roster, test_far_water, test_gate_roads_clear, test_hamlet_book, test_hamlets_whole, test_lands_asked, test_map_rim, test_modkit_pack_e2e, test_n_angling_e2e, test_n_roles_count, test_over_the_way, test_place_asks, test_place_ground, test_place_room, test_place_signs, test_places_apart, test_poi_setpieces, test_post_rail, test_quarter_edge_places, test_region_lay, test_region_pages, test_region_sites, test_roadside, test_roadside_clear, test_settlement_dress, test_site_dungeon_story, test_site_presets, test_site_puzzles_by_hand, test_snow_rule, test_walk_smooth, test_we_hamlet_sky, test_we_road_ahead, test_we_roof_every_km, test_we_settlement_sky, test_we_water_unit, test_wide_country, test_wild_country_data, test_wild_monsters, test_wild_scenic_lands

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
