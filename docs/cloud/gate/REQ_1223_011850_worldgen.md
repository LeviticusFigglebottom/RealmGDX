# Request 1223_011850_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: 06fad1b362a5d2f20ffc7b12dd6abbcdab097149
- suites: REPLACES 1223_011454_worldgen (same branch, newer commit; if that has begun, let test_country_holds finish there and run the rest here). test_country_holds with user args cold=1 (allow 45 minutes; then again without args), test_finished_houses test_region_far test_region_sites test_region_safety test_region_sweep test_region_stream_cost test_town_variants test_region_doors test_region_people test_region_build test_settlement_dress test_settlement_services test_region_lay test_arrival_card test_loading_veil data_tools; print every line of test_country_holds, and FAIL / ERROR / SCRIPT ERROR lines of the others
