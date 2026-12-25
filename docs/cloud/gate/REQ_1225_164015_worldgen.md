# Request
- lane: worldgen
- branch: claude/prod-worldgen-horse
- commit: bad9e4fc6cb93fb5ef7bb3bdd430a84c9c2b18a8
- suites: test_every_script_loads, test_kept_ground, test_home_land, test_kept_ground_newer, test_country_kept, test_horse_comes_back, test_horse_ride, test_horse_river, test_horse_river_country, test_valley_mounts, test_whistle_town, test_home_roads_ridden, test_we_water_unit, test_dg_hold_e2e
- note: FIRST IN LINE, the door of batch 10 (18:30 UTC) waits for it: ground 4 (6b612c12f) merged onto batch 10 303b539ce7, six conflicts settled, and the horse comes up again a ledge she went down. Please send test_home_land, test_kept_ground and test_horse_comes_back as soon as each is in (the last takes about 10 minutes: give it 30). Whole output of any red row. This request replaces 1225_161918_worldgen: nothing of that one is needed any more.
