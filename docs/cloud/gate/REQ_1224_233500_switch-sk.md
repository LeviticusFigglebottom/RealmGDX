# Request 1224_233500_switch-sk
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_sk_trees_live test_sk_reach_player test_sk_presence test_sk_grit test_sk_might_keys test_sk_might test_sk_acts_keys test_sk_acts_rules test_sk_acts test_sk_lore_keys test_sk_lore test_sk_magic_core test_sk_magic_bodies_keys test_sk_magic_bodies test_sk_magic_law test_sk_magic_places test_sk_magic_foes_keys test_sk_magic_foes test_sk_points test_sk_magic_marks test_sk_magic_town test_sk_magic_seat test_sk_magic_rain test_sk_river_keys test_sk_river test_sk_bars test_sk_balance test_sk_finesse test_sk_wits
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
