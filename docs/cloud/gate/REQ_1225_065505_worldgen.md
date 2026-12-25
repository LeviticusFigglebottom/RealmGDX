# Request
- lane: worldgen
- branch: claude/prod-worldgen-kept-nine
- commit: e45374def0
- suites: test_every_script_loads, test_wild_country_nests, test_wild_country_places, test_region_switch_released, test_save_released_formats, test_owned_places, test_home_land, test_site_kept, test_places_apart, test_place_bodies_stand
- note: batch 9 as it stood at 8f74893d3 with the owner's kept journey in it; it decides whether the join is sound. Not test_country_kept yet: three more saves for it are being made here.
