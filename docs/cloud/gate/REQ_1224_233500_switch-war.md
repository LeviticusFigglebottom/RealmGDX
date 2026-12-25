# Request 1224_233500_switch-war
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_war_march test_war_stay test_war_recall test_war_lose test_war_walls test_small_crown test_war_brought test_envoys test_war_preset_dark test_war_preset_cities test_war_preset_frontier test_war_preset_wide test_war_preset_bound test_war_preset_old test_siege_host test_siege_town test_three_crowns test_enlist_serve test_enlist_field test_enlist_miss test_enlist_fell test_enlist_peace test_enlist_walk test_enlist_frontier test_enlist_absent test_war_is_named
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
