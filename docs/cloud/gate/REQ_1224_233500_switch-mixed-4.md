# Request 1224_233500_switch-mixed-4
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/cloud-t-switch
- commit: d7bfed25cf53ba922b5fd3f88524492eb4a313f7
- suites: test_valley_load_stress_long
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
