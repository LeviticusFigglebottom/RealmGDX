# Request
- lane: worldgen
- branch: claude/prod-worldgen-kept
- commit: 7b17fec7da
- suites: test_country_kept, test_every_script_loads, test_region_switch, test_region_switch_released, test_region_plan, test_region_lay, test_region_entrances, test_wide_country, test_wide_journey, test_wild_country_places, test_wild_country_nests, test_places_apart, test_place_bodies_stand, test_save_released_formats, test_owned_places, test_db_mouths
- note: batch 8 (1c814e3ba) with the first country kept. It holds the owner's next version, so test_country_kept (three journeys, about 6 minutes) first, please, then the rest by any runner. A red row: that suite alone again, not the list.
