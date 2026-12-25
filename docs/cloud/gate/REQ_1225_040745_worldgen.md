# Request
- lane: worldgen
- branch: claude/prod-worldgen-country
- commit: 8f9e60bab
- suites: test_every_script_loads, test_region_switch, test_region_switch_released, test_wild_country_places, test_wild_country_nests, test_save_released_formats, test_owned_places, test_pages_after_load, test_home_land
- note: a journey writes its country's wild places and dens into its record. Reach is saves and wild places only. test_country_kept is NOT to be run yet: its saves are not in the tree. A red row: that suite alone again, not the list.
