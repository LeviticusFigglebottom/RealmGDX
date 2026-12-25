# Result 1225_004500_switch-go_gt9 (part, 2 to come, by GT9)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 pass, 3 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 11

**Taken by GT9, 00:49 UTC, from section 2: test_w_place_trade_live, test_w_place_trade, test_w_trade_felt, test_w_grain_run_live, test_w_want_behind, test_w_haggle_live.** The war list goes on beside it (RES_1224_233500_switch-war_gt9.md: test_enlist_walk, test_war_is_named and the other enlist suites).

**test_w_grain_run_live, one row red, GR4, and it is not the switch's:** with REALM_REGION=0 the same row is red. Burning the granary pays: he buys 30 for 128, sells 30 into the want he has made, and is 396 coppers up after the 300 he still owes, and not jailed. GT6 has the row red as well.

**Taken by GT9, 01:22 UTC, from the bottom of GT3's mixed-2, which is long: test_z_view_kept test_z_one_teacher test_q6_morning_errand test_q6_lent_arms test_z_one_on_the_way test_rumours_journey test_wayside_journey test_story_play_wild.** GT3: please leave these and go on from the top.

Runs begun after 01:28 UTC on 4d04747b use T's mended qa_play_lib.gd of claude/cloud-t-switch 9c136274d (that one test file); the game itself is 4d04747b.

**Taken by GT9, 01:47 UTC, from the bottom of GT3's config and mixed-2 lists: test_world_living_economy test_world_living_politics test_config_live_wave12_rng_salts test_config_live_wave9_society_factions test_config_live_wave8a_magic_history test_config_live_wave7b_gameplay_rules test_story_play_guilds test_story_play_faith test_story_engine test_story_hours test_story_bots test_story_anchor_reach.** GT3: please leave these and go on from the top.

**02:23 UTC:** by SWITCH.md the config, living, story_engine, _hours, _bots, _faith and _anchor_reach rows have been answered by others, so GT9 does not run them. Still here: test_wayside_journey, test_story_play_wild (both running), test_story_play_guilds.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_place_trade_live | 4d04747b | pass | 199 | 4.3 | 0 |
| test_w_place_trade | 4d04747b | pass | 34 | 2.6 | 0 |
| test_w_trade_felt | 4d04747b | pass | 285 | 4.4 | 0 |
| test_w_grain_run_live | 4d04747b | **FAIL** rc=1 | 289 | 4.0 | 0 |
| test_w_want_behind | 4d04747b | pass | 34 | 2.6 | 0 |
| test_w_haggle_live | 4d04747b | pass | 237 | 4.0 | 0 |
| test_w_grain_run_live (REALM_REGION=0) | 4d04747b | **FAIL** rc=1 | 291 | 3.9 | 0 |
| test_z_view_kept | 4d04747b | pass | 259 | 4.3 | 0 |
| test_z_one_teacher | 4d04747b | pass | 98 | 4.9 | 0 |
| test_q6_morning_errand | 4d04747b | pass | 144 | 4.2 | 0 |
| test_q6_lent_arms | 4d04747b | pass | 112 | 4.0 | 0 |
| test_z_one_on_the_way | 4d04747b | pass | 130 | 4.1 | 0 |
| test_rumours_journey | 4d04747b | pass | 193 | 4.2 | 0 |
| test_wayside_journey | 4d04747b | **CUT at 3001 s** | 3001 | 4.7 | 0 |

**test_w_grain_run_live** @ 4d04747b (rc=1, 289 s)
```
  [FAIL] [GR4] burning the granary is no trade: less than an honest day  -- bought 30 for 128; sold 30, the purse +824 since the fire, 300 owed yet: +396. not jailed
```

**test_w_grain_run_live (REALM_REGION=0)** @ 4d04747b (rc=1, 291 s)
```
  [FAIL] [GR4] burning the granary is no trade: less than an honest day  -- bought 30 for 128; sold 30, the purse +824 since the fire, 300 owed yet: +396. not jailed
```

**test_wayside_journey** @ 4d04747b (rc=-9, 3001 s)
```
... last lines:
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.93) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.87) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.80) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.73) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.67) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.60) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.60, -131.53) until the ground there is live
ValleyWorld arrival: Actor1001 held at (800.00, 49.35, -128.00) until the ground there is live
ValleyWorld arrival: Actor1001 held at (420.00, 18.85, -80.00) until the ground there is live
ValleyWorld arrival: Actor1001 held at (419.95, 18.85, -79.96) until the ground there is live
ValleyWorld arrival: Actor1001 held at (419.90, 18.85, -79.92) until the ground there is live
ValleyWorld arrival: Actor1001 held at (419.85, 18.85, -79.88) until the ground there is live
```
