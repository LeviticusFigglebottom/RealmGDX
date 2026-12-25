# Request 1224_233500_switch-towns
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_town_home_journey test_town_trade_rooms test_town_council_hall test_town_council_session test_town_brew_live test_town_election_session test_town_life_journey test_cards_keep_their_word test_town_givers test_town_own_week test_town_blessing_live test_town_crisis_matters test_town_crisis_unrest test_town_crisis_over
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
