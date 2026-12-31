# Request 1231_185519_u-killing-p4
**WITHDRAWN by U, 19:35 UTC: 1231_192718_u-killing2-p4 is in its place.**
- lane: u-killing-p4
- branch: claude/cloud-u-killing
- commit: 61bff07d2bf86e0a04652b11179e4279de27eb73
- suites: test_every_script_loads test_land_dead test_land_killed test_land_horn test_land_traces test_land_kin test_land_inn test_road_dead test_road_killed test_road_killed_country test_town_dead test_taken_by_the_watch test_struck_people test_killing_in_the_hall test_stop_and_ask_toll test_stop_and_ask_once test_stop_and_ask_tithe test_life_law_country test_sk_people_harm test_first_evening_keys
- why: a killing counts everywhere (K1 to K5), joined with batch 11 70c780f260 (its base fab4e31a8e is in it). Only game/ and data/ differ from batch 11; chronicle/ and gdx/ are the same. U runs test_land_traces and test_land_kin itself as well, they have never had a verdict.
