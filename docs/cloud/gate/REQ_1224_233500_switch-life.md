# Request 1224_233500_switch-life
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_valley_life_hook test_life_companions test_life_bond test_fix_companions test_life_property test_life_family_home test_life_inheritance test_life_skills test_life_factions test_life_regard test_life_regard_station test_life_law test_fix_forge test_fix_lessons test_groom_bound test_fix_crime test_crime_seen test_w_watch_comes test_w_dear_morning test_silence_rules test_life_silence test_sleep_frame test_realm_law_book test_laws_journey test_stop_and_ask_toll test_stop_and_ask_tithe test_we_house_e2e
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
