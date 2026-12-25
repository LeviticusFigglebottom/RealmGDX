# Result 1225_004500_switch-go_gt9 (complete, by GT9)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **12 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 12

**Taken by GT9, 00:49 UTC, from section 2: test_w_place_trade_live, test_w_place_trade, test_w_trade_felt, test_w_grain_run_live, test_w_want_behind, test_w_haggle_live.** The war list goes on beside it (RES_1224_233500_switch-war_gt9.md: test_enlist_walk, test_war_is_named and the other enlist suites).

**test_w_grain_run_live, one row red, GR4, and it is not the switch's:** with REALM_REGION=0 the same row is red. Burning the granary pays: he buys 30 for 128, sells 30 into the want he has made, and is 396 coppers up after the 300 he still owes, and not jailed. GT6 has the row red as well.

**Taken by GT9, 01:22 UTC, from the bottom of GT3's mixed-2, which is long: test_z_view_kept test_z_one_teacher test_q6_morning_errand test_q6_lent_arms test_z_one_on_the_way test_rumours_journey test_wayside_journey test_story_play_wild.** GT3: please leave these and go on from the top.

Runs begun after 01:28 UTC on 4d04747b use T's mended qa_play_lib.gd of claude/cloud-t-switch 9c136274d (that one test file); the game itself is 4d04747b.

**Taken by GT9, 01:47 UTC, from the bottom of GT3's config and mixed-2 lists: test_world_living_economy test_world_living_politics test_config_live_wave12_rng_salts test_config_live_wave9_society_factions test_config_live_wave8a_magic_history test_config_live_wave7b_gameplay_rules test_story_play_guilds test_story_play_faith test_story_engine test_story_hours test_story_bots test_story_anchor_reach.** GT3: please leave these and go on from the top.

**02:23 UTC:** by SWITCH.md the config, living, story_engine, _hours, _bots, _faith and _anchor_reach rows have been answered by others, so GT9 does not run them. Still here: test_wayside_journey, test_story_play_wild (both running), test_story_play_guilds.

**test_story_play_wild does not get on with the country on (I stopped it after 36 minutes, the row rc=-15; no crash). The cause is found, by a copy that prints what is before him: he is in a fight, and the bot does not fight.** Every evening he stands 1.4 m from the pin of "the den in the hills" at the standing stones (132, 149); the meeting is there and in reach (`stories:wild`), but `ValleyKeyGate.fight_on` says "foes": something hostile within its fight distance is after him, on the first evening and on each evening looked at. In a fight the key keeps only what belongs to the fight, so the HUD has no word for the meeting, and `story_play_lib` sleeps and comes again the next day, for ever. A player drives them off and then has his key, so this is no wall for him, but the guided spot of a great line has foes about it evening after evening: worth a look by MQ and the wild lane (who stands there; should the stones be kept clear while a meeting is due?). For the test: fight or lead them away when `fight_on` is "foes". Without the country it was green in 1117 s on a95f9e4d. (An earlier text here took it for a wall to the player; that was wrong.)

**test_wayside_journey: no verdict here, cut by my clock at 3001 s** with 14 rows green and none red; GT3 has it green on this sha in 2594 s (500 s without the country). It spends its time waiting for the ground at every step of a walk ("held at ... until the ground there is live", 1117 times).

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
| test_story_play_wild | 4d04747b | **FAIL** rc=-15 | 2157 | 5.3 | 0 |
| test_story_play_guilds | 4d04747b | pass | 661 | 5.7 | 0 |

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

**test_story_play_wild** @ 4d04747b (rc=-15, 2157 s)
```
... last lines:
  STEP 69 [d15 07:00 3207 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 6 -> 6; clock +0 min; The ground is deep in mud. It holds your boots: you go slower until you find made road. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Work at the forge'
  STEP 70 [d15 18:00 3207 MB] (23,14) wait for the hours (the goal line says when: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dea') => wait key: wait_dusk; clock +660 min | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Work at the forge'
  STEP 71 [d15 18:00 3227 MB] (132,148) walk to the den in the hills, at dusk (The Wild) => the goal line names the den in the hills; the map pin 'the den in the hills, at dusk (The Wild)'; 1.8 m short; HUD prompt '' | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt ''
  WALK stuck at (-22.7,3.0,-16.1) on the way to (22,16); HUD ''; 2 snags
  STEP 72 [d15 19:00 3207 MB] (-23,-16) a shift at the forge => HUD said ''; purse 6 -> 6; clock +0 min; The rain hides you. Something near would have caught wind of you on a clear day. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt ''
  STEP 73 [d16 07:00 3207 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') (wait key: wait_dawn) => HUD said '[@interact] Rest at the tavern'; clock +720 min; You wait 11 h 40 min. It is 07:00. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Rest at the tavern'
  STEP 74 [d16 07:00 3209 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 6 -> 6; clock +0 min; You wait 11 h 40 min. It is 07:00. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Work at the forge'
  STEP 75 [d16 18:00 3209 MB] (24,14) wait for the hours (the goal line says when: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dea') => wait key: wait_dusk; clock +660 min | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Work at the forge'
  STEP 76 [d16 18:00 3229 MB] (132,148) walk to the den in the hills, at dusk (The Wild) => the goal line names the den in the hills; the map pin 'the den in the hills, at dusk (The Wild)'; 1.7 m short; HUD prompt '' | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt ''
  WALK stuck at (-22.7,3.0,-16.1) on the way to (22,16); HUD ''; 2 snags
  STEP 77 [d16 19:00 3209 MB] (-23,-16) a shift at the forge => HUD said ''; purse 6 -> 6; clock +0 min; The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt ''
  STEP 78 [d17 07:00 3199 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (waiting: 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the ') (wait key: wait_dawn) => HUD said '[@interact] Rest at the tavern'; clock +720 min; You wait 11 h 46 min. It is 07:01. | goal 'The Wild: the den in the hills, the standing stones, at dusk. At the den in the hills: dead bir…' | prompt '[@interact] Rest at the tavern'
```
