# Request 1223_010959_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: 32cfeeaf7f4fe1e6c9317d9e5d42e0269674f54d
- suites: test_country_holds with user args cold=1 (allow 45 minutes; then again without args), test_region_far test_region_sites test_region_sweep test_region_stream_cost test_town_variants test_finished_houses test_region_doors test_region_people test_settlement_services test_region_lay data_tools; print every line of test_country_holds, and FAIL / ERROR / SCRIPT ERROR lines of the others
