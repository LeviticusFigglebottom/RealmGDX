# Request 1224_233500_switch-wild
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: 4d04747b0 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_wild_director test_wild_encounters_journey test_wild_evenings_journey test_wild_evenings_journey_2 test_wild_evenings_journey_3 test_toll_takers_strike test_wild_hunt_journey test_wild_places_journey test_wild_places_reach test_wild_places_change test_valley_memory_data test_valley_memory_journey test_wild_scenic_reach test_wild_scenic_stand test_onward_journey test_villain_roll test_villains_journey test_villain_ears test_villains_hear_journey test_onward_villages test_place_troubles_journey test_place_troubles_journey_2
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
