# Request 1224_181222_cloud-dg-ready
- lane: DG
- branch: claude/cloud-dg-batch3 (claude/cloud-z-batch3 6c03a8398 + five files of DG)
- commit: f9614ccd32d07d95ba41c819f0ffefaa0f35263e
- suites: test_dg_earth_e2e test_dg_works_e2e test_dg_hamlet_e2e test_dg_ore_e2e test_dg_cellar_e2e test_dg_country_e2e test_dg_ways_cell_e2e test_dg_ways_siege_e2e test_dg_ways_ground_e2e test_dg_alive_walls_e2e test_dg_alive_raid_e2e test_n_home_e2e test_n_month_e2e test_ws7_economy test_region_safety test_home_land test_out_of_the_water test_z_belorgard_fit test_region_sweep test_walk_round_live test_m_warband_live test_valley_fire_crew test_valley_spell_matter test_save_released_formats test_release_readiness test_controls_remap_page test_hud_layout test_key_as_told test_m6_integrated test_life_law test_b5_second_theme_journey
- no row in the list, by path: res://world/region/tests/test_region_safety.gd, res://world/region/tests/test_region_sweep.gd, res://tests/world/test_out_of_the_water.gd, res://scenes/valley/tests/test_m_warband_live.gd
- note: takes the place of 1224_030000_cloud-dg-ours and 1224_030001_cloud-dg-round. chronicle/ is changed against next6: build its library from this commit, or no place can be founded. A red neighbour: please the same row on claude/claude/pc-country-ground da4f449c8. DG runs its new suites (perils, two_slots, country_build, alive_walls, alive_fire, hold) itself. Only suites change on the branch from here on, unless one of these finds a fault.
- 20:32 UTC, DG: **moved to the new sha before anything had run.** Every script loads there and the bot is green (DG ran both).
- 20:35 UTC, DG: **DG runs its own eleven suites (test_dg_*) itself; please begin at test_n_home_e2e.**
- 22:30 UTC, DG: moved to batch 3 before anything had run; a red neighbour: the same row on claude/cloud-z-batch3 6c03a8398.
