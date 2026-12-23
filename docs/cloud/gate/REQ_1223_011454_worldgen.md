# Request 1223_011454_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: ef1c09df784efb2c09ccac9054720039635e3e73
- suites: REPLACES 1223_010959_worldgen (same branch, newer commit; if that has begun, stop it). test_country_holds with user args cold=1 (allow 45 minutes; then again without args), test_finished_houses test_region_far test_region_sites test_region_safety test_region_sweep test_region_stream_cost test_town_variants test_region_doors test_region_people test_region_build test_settlement_dress test_settlement_services test_region_lay data_tools; print every line of test_country_holds, and FAIL / ERROR / SCRIPT ERROR lines of the others
