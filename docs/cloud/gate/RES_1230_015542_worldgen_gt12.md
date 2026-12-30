# Result 1230_015542_worldgen_gt12 (part, 7 to come, by GT12, 04:46 UTC)
- branch: claude/prod-worldgen-number4 @ 580f8a80db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 1 not, 7 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_we_roof_every_km, test_roadside, test_region_sites, test_region_pages, test_walk_smooth, test_place_room, test_wide_country.again.** What is not named here or below is free.

**Taken by GT12, 04:36 UTC, from the end of GT11's "still to come"** (claimed at 02:07, not begun): the suites named here. GT11 keeps the other nine: test_biome_looks, test_dress_countries, test_modkit_pack_e2e, test_n_angling_e2e, test_poi_setpieces, test_post_rail, test_site_puzzles_by_hand, test_we_settlement_sky, test_wide_journey. If GT11 has begun one of mine, both rows count.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_we_road_ahead | 580f8a80 | pass | 235 | 4.6 | 0 | 2 |
| test_wide_country | 580f8a80 | **FAIL** rc=1 | 183 | 3.2 | 0 | 1 |
| test_wild_monsters | 580f8a80 | pass | 116 | 3.2 | 0 | 0 |

**test_wide_country** @ 580f8a80 (rc=1, 183 s)
```
  [FAIL] a journey begun before keeps the near country
  [FAIL] planted: a country chosen by nearness alone is caught
```
