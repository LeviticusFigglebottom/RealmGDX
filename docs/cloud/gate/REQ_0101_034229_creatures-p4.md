# Request 0101_034229_creatures-p4
- lane: creatures
- branch: claude/prod-creatures-crag-p4
- commit: 08bfe3f5878e451af68d6b066183cdfd080258d0
- suites: test_foe_climbs test_every_script_loads test_town_nav test_walk_round_live test_rock_bars test_hand_bars test_struck_people test_sk_people_harm test_n_fights_e2e test_wolves_wary test_every_foe_hurts test_crowd_leaves

A cure for the camp at the crag (the lead: it goes into the build only if it is green before the rest is). First test_foe_climbs, then the crowd suites. test_walk_round_live and test_rock_bars walk through what I changed (WalkRound, TownNav.box_index_at).
