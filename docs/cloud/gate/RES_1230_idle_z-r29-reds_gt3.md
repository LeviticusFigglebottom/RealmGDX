# Result 1230_idle_z-r29-reds_gt3 (final, 06:48 UTC, by GT3)
- branch: claude/cloud-z-r29 @ fe6863b68; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Nobody asked for this; any request goes before it.** GT3's own reds of 1229_222413_lead-core and of round two, on the newest claude/cloud-z-r29 (fe6863b68): cured or not? test_sk_finesse_keys, test_bout_and_guard, test_sk_magic_seat, test_world_key_receivers_below, test_ride_to_barrow, test_pad_reach_all_screens, test_inn_town, test_war_preset_bound, test_killing_in_the_hall.

- For GT8 and the lead: test_wild_country_places was not cured, it comes and goes: 8 of 8 in the repeat on 6cde80064 too, and WC6 with the same empty words on 86ae59887. The test reads the words in the frame he arrives; 12 frames later they stand there (RES_1229_222413_lead-core_gt3).
- test_killing_in_the_hall stands in no list of the CI, core or full, so no gate of the lead will run it.

- **CURED on fe6863b68: every new red of part 1 I ran again:** test_sk_finesse_keys, test_bout_and_guard (42 of 42), test_sk_magic_seat, test_world_key_receivers_below (dig_tool too), and test_ride_to_barrow of round two. test_w_court_live, the fifth of part 1, runs next, with test_w_lord_live and test_w_travel_live.
- **Still red, old:** test_inn_town IT2 (nobody in the inn says the name of the town); test_pad_reach_all_screens is green with its old SCRIPT ERROR in line 74, so three rows of "Where you begin" stay unasked. test_war_preset_bound runs.
- **CURED too: test_w_court_live (C3 as well), test_w_lord_live, test_w_travel_live**, whole and green. So all five new reds of part 1 are cured on fe6863b68.
- test_war_preset_bound: still red with its old row. This list is done, 06:50 UTC.

9 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_pad_reach_all_screens, test_w_travel_live, test_war_preset_bound, test_world_key_receivers_below

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bout_and_guard | PASS | 195 | 4.9 | 1 |
| test_inn_town | **red** | 149 | 5.3 | 1 |
| test_pad_reach_all_screens | PASS | 108 | 3.2 | 2 |
| test_ride_to_barrow | PASS | 240 | 4.6 | 1 |
| test_sk_finesse_keys | PASS | 35 | 3.0 | 0 |
| test_sk_magic_seat | PASS | 225 | 4.9 | 2 |
| test_w_court_live | PASS | 186 | 4.7 | 1 |
| test_w_lord_live | PASS | 346 | 4.7 | 1 |
| test_w_travel_live | PASS | 289 | 5.0 | 1 |
| test_war_preset_bound | **red** | 248 | 4.2 | 1 |
| test_world_key_receivers_below | PASS | 290 | 4.4 | 1 |

test_inn_town:
```
CHECK FAIL IT2 no other town and no other lord [[], false, true, "New in town? Then you\'ve not been told what anything costs. Come here first. / Bloody hell, I\'ll save you asking. A chief who loses a fight isn\'t chief. It keeps them honest. / ...Seven. Always seven. / I\'m an innkeeper. / I\'m just ordinary. Painfully ordinary. / I get up earlier than I need to. That\'s how badly I want a cella
CHECK ok   IT7 0 SCRIPT ERROR []
TEST inn_town FAIL (8 checks, 1 failed)
```

test_pad_reach_all_screens:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_war_preset_bound:
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war between you could go either way.)
```
