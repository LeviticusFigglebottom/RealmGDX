# Result 1224_233500_switch-mixed-1_gt5 (final, 02:49 UTC, by GT5; 53 of 53)
- taken by GT5, 2026-12-25 00:42 UTC
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_we_roads_unit | PASS | 59 | 2.7 | 0 | 0 |
| test_shots_fly_through | PASS | 111 | 3.3 | 0 | 0 |
| test_snow_rule | PASS | 182 | 3.3 | 0 | 0 |
| test_data_packs | **red** (exit 1) | 256 | 2.9 | 0 | 0 |
| test_b5_second_theme_journey | PASS | 272 | 3.5 | 0 | 1 |
| test_data_packs_REGION_0 | PASS | 248 | 2.9 | 0 | 0 |
| test_pack_preset_e2e | PASS | 409 | 4.2 | 0 | 2 |
| test_pack_refs | **red** (exit 1) | 83 | 2.6 | 0 | 0 |
| test_m10_prehistoric_session_e2e | PASS | 85 | 2.5 | 0 | 1 |
| test_pack_preset_off_e2e | PASS | 329 | 4.1 | 0 | 1 |
| test_pack_refs_REGION_0 | **red** (exit 1) | 82 | 2.6 | 0 | 0 |
| test_tavern_interior | PASS | 197 | 3.4 | 0 | 0 |
| test_valley_load_stress | PASS | 212 | 3.9 | 0 | 2 |
| test_living_clock | **red** (exit 1) | 87 | 2.8 | 0 | 1 |
| test_landmarks_dry | PASS | 192 | 3.5 | 0 | 0 |
| test_living_clock_valley | PASS | 174 | 3.6 | 0 | 2 |
| test_settings_dead_no_more | PASS | 70 | 2.5 | 0 | 0 |
| test_town_world | PASS | 105 | 2.6 | 0 | 0 |
| test_three_difficulties | PASS | 96 | 2.5 | 0 | 0 |
| test_living_clock_REGION_0 | **red** (exit 1) | 85 | 2.8 | 0 | 1 |
| test_merchant_shop | PASS | 389 | 4.0 | 0 | 1 |
| test_town_feast | PASS | 417 | 4.1 | 0 | 1 |
| test_watch_and_century | PASS | 155 | 2.6 | 0 | 0 |
| test_household_service | PASS | 558 | 4.1 | 0 | 1 |
| test_world_sound | PASS | 67 | 2.7 | 0 | 0 |
| test_deed_sounds | PASS | 64 | 2.7 | 0 | 0 |
| test_living_den | **red** (exit 1) | 482 | 4.0 | 0 | 1 |
| test_heard_gauge | PASS | 64 | 2.7 | 0 | 0 |
| test_fallen_ruler_told | PASS | 397 | 4.2 | 0 | 1 |
| test_places_voice | **red** (exit 1) | 88 | 2.8 | 0 | 1 |
| test_score_voice | PASS | 70 | 2.8 | 0 | 0 |
| test_modkit_pack_e2e | **red** (exit 1) | 126 | 2.5 | 0 | 0 |
| test_living_den_REGION_0 | **red** (exit 1) | 225 | 3.9 | 0 | 1 |
| test_places_voice_REGION_0 | PASS | 82 | 2.8 | 0 | 1 |
| test_pack_story_play | PASS | 484 | 5.5 | 1 | 1 |
| test_release_readiness | PASS | 380 | 5.1 | 0 | 8 |
| test_we_start_season | PASS | 65 | 2.7 | 0 | 0 |
| test_journey_continuity | **red** (exit 1) | 386 | 4.9 | 0 | 1 |
| test_we_ice_e2e | PASS | 304 | 4.0 | 0 | 1 |
| test_world_audio_bridge | 85 of 85 passed in its first minute, then it did not exit; ended by GT5 after 19 min | 1198 | 2.8 | 0 | 0 |
| test_release_dev_gate | PASS | 264 | 4.0 | 0 | 1 |
| test_release_flow_probe | PASS | 272 | 3.9 | 0 | 2 |
| test_journey_continuity_REGION_0 | **red** (exit 1) | 243 | 5.1 | 0 | 1 |
| test_ws8b_ranged_spells | PASS | 92 | 3.0 | 0 | 1 |
| test_ws8c_lurk_lock | PASS | 81 | 2.9 | 0 | 1 |
| test_ws8b_species_hooks | PASS | 114 | 2.9 | 0 | 1 |
| test_ai_round_three | **red** (exit 1) | 350 | 3.8 | 0 | 2 |
| test_directive_desk_live | PASS | 167 | 3.6 | 0 | 1 |
| test_creator_journey | PASS | 51 | 2.5 | 0 | 0 |
| test_db_own | PASS | 252 | 4.0 | 0 | 0 |
| test_failed_quick_load_keeps_band | PASS | 258 | 3.9 | 0 | 1 |
| test_ai_round_three_alone | **red** (exit 1) | 342 | 3.7 | 0 | 2 |
| test_ai_round_three_REGION_0 | **red** (exit 1) | 259 | 3.7 | 0 | 2 |





### test_data_packs: failing lines
```
FAIL [nopack.list_json_matches_folders]: 81 of 82
FAIL [parity.no_packs.list.biomes]
FAIL [parity.example.list.biomes]
FAIL [parity.two_packs.list.biomes]
FAIL [parity.broken_rows.list.biomes]
FAIL [parity.hostile_script.list.biomes]
FAIL [parity.hostile_traversal.list.biomes]
FAIL [parity.hostile_malformed.list.biomes]
FAIL [parity.hostile_resource.list.biomes]
FAIL [parity.wrong_manifest.list.biomes]
FAIL [parity.bad_folder_name.list.biomes]
FAIL [parity.other_theme.list.biomes]
FAIL [parity.hostile_strings.list.biomes]
FAIL [parity.append_only.list.biomes]
FAIL [parity.everything.list.biomes]
FAIL [parity.hostile_shape.list.biomes]
FAIL [parity.hostile_report.list.biomes]
FAIL [parity.hostile_dupkeys.list.biomes]
FAIL [parity.hostile_manifest.list.biomes]
FAIL [parity.hostile_siblings.list.biomes]
FAIL [parity.remove_then_add.list.biomes]
FAIL [identity.nopack.dataroot_equals_raw_bytes]: 27540c8ec318dcd1a4dca7e925290079523151c7adb7534affb8ef3c0ab52bce
FAIL [identity.blank_pack.dataroot_equals_raw_bytes]
FAIL [identity.untouched_files_equal_raw_bytes]
FAIL [identity.core_again_without_pack]
```

### test_pack_refs: failing lines
```
CHECK FAIL R1: of three errands the one that names only what is there is on offer ["wood", "guild_timber", "guild_measure", "guild_cloth", "temple_fever", "temple_bread", "temple_quarrel", "lord_watch", "lord_iron", "lord_debt"]
CHECK FAIL planted: with the rule off the unicorn is asked for 
CHECK FAIL R4: and which rows wait for the wide country 
TEST pack_refs FAIL (14 checks, 3 failed)
```

### test_pack_refs_REGION_0: failing lines
```
CHECK FAIL R1: of three errands the one that names only what is there is on offer ["wood", "guild_timber", "guild_measure", "guild_cloth", "temple_fever", "temple_bread", "temple_quarrel", "lord_watch", "lord_iron", "lord_debt"]
CHECK FAIL planted: with the rule off the unicorn is asked for 
TEST pack_refs FAIL (14 checks, 2 failed)
```

### test_living_clock: failing lines
```
  [FAIL][G2] the market's buy/sell multipliers follow the new board after the rollover refresh (y  2 m01)
  [FAIL][G2] the market's buy/sell multipliers follow the new board after the rollover refresh (y  2 m01)
```

### test_living_clock_REGION_0: failing lines
```
  [FAIL][G2] the market's buy/sell multipliers follow the new board after the rollover refresh (y  2 m01)
  [FAIL][G2] the market's buy/sell multipliers follow the new board after the rollover refresh (y  2 m01)
```

### test_living_den: failing lines
```
CHECK FAIL LD06 with no dens in the Chronicle the wolves live as before { "n": 17.3807, "cleared_day": 10, "resettle_day": -1, "paused_until": -1, "hunted": 0, "day": 400 }
CHECK FAIL LD10 no dead shock is offered ["plague", "drought", "ore_strike"]
TEST living_den FAIL (13 checks, 2 failed)
```

### test_places_voice: failing lines
```
FAIL every place has its recipe and every cue its file: ["biomes/olive_terraces", "biomes/laurel_forest", "biomes/cactus_scrub"]
```

### test_modkit_pack_e2e: failing lines
```
CHECK FAIL M9 turned off in the Mod Manager, after a restart none of the six is there 
TEST modkit_pack_e2e FAIL (33 checks, 1 failed)
```

### test_living_den_REGION_0: failing lines
```
CHECK FAIL LD06 with no dens in the Chronicle the wolves live as before { "n": 17.3807, "cleared_day": 10, "resettle_day": -1, "paused_until": -1, "hunted": 0, "day": 400 }
CHECK FAIL LD10 no dead shock is offered ["plague", "drought", "ore_strike"]
TEST living_den FAIL (13 checks, 2 failed)
```

### test_journey_continuity: failing lines
```
  [FAIL] [JC15] F7 back to the valley keeps the Chronicle hash -- 0xa38321b9b5a048 -> 0x7b55d857ac053b
```


### test_journey_continuity_REGION_0: failing lines
```
  [FAIL] [JC15] F7 back to the valley keeps the Chronicle hash -- 0xa38321b9b5a048 -> 0x7b55d857ac053b
```

### test_ai_round_three: failing lines
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21119, "mean": 6.148, "p50": 5.743, "p95": 9.554, "p99": 13.339, "max": 70.003 } with_build={ "n": 31, "mean": 17.317, "p50": 16.11, "p95": 23.058, "p99": 29.712, "max": 29.712 } residents={ "n": 21150, "mean": 2.636, "p50": 2.384, "p95": 4.317, "p99": 6.333, "max": 62.587 } traffic={ "n": 21150, "mean": 1.925, "p50": 1.855, "p95": 3.334, "p99": 4.487, "max": 26.169 } wildlife={ "n": 21150, "mean": 1.258, "p50": 1.174, "p95": 1.819, "p99": 2.35, "max": 25.846 }
```

### test_ai_round_three_alone: failing lines
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21118, "mean": 6.819, "p50": 6.106, "p95": 11.307, "p99": 13.139, "max": 77.162 } with_build={ "n": 32, "mean": 20.84, "p50": 18.198, "p95": 31.994, "p99": 34.275, "max": 34.275 } residents={ "n": 21150, "mean": 2.996, "p50": 2.533, "p95": 5.356, "p99": 6.46, "max": 42.542 } traffic={ "n": 21150, "mean": 2.041, "p50": 1.934, "p95": 3.683, "p99": 4.511, "max": 29.298 } wildlife={ "n": 21150, "mean": 1.42, "p50": 1.219, "p95": 2.121, "p99": 2.414, "max": 42.858 }
```

### test_ai_round_three_REGION_0: failing lines
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21119, "mean": 4.994, "p50": 4.905, "p95": 6.931, "p99": 8.391, "max": 33.333 } with_build={ "n": 31, "mean": 18.188, "p50": 16.47, "p95": 35.307, "p99": 36.5, "max": 36.5 } residents={ "n": 21150, "mean": 1.801, "p50": 1.684, "p95": 2.874, "p99": 3.598, "max": 30.36 } traffic={ "n": 21150, "mean": 1.803, "p50": 1.791, "p95": 2.754, "p99": 4.113, "max": 33.371 } wildlife={ "n": 21150, "mean": 1.081, "p50": 1.05, "p95": 1.364, "p99": 1.814, "max": 10.683 }
```

## Notes
- **test_data_packs, 25 rows, one cause and the test's: DataPacks.list_json('biomes') adds the country's own biomes when the country is on (data_packs.gd:552, on purpose), and the test holds every listing and digest against the plain folder.** So the switch's, no fault in play as far as the code reads. One run with REALM_REGION=0 to confirm it.
- test_data_packs with REALM_REGION=0: green, so it is the switch's and the test's, as read above. test_pack_refs, three rows: R4 (rows that wait for the wide country: none waits when it is on), R1 and its plant (the three errands of the test's mod are not on offer). With REALM_REGION=0 next.
- test_pack_refs with REALM_REGION=0: **only R4 is the switch's, and that is the test asking for rows that wait for the country while it is on. R1 and its plant are red both ways, so the tree's own:** the mod's errand that names only what is there is not among the ten on offer.
- **test_living_clock is not the switch's: the same row with REALM_REGION=0, the same digest 8862a6c2.** The price board moves over two days (8 of 8 goods) and the market's buy and sell multipliers do not follow it at the rollover; the suite was green in earlier runs, so something in this tree brought it.
- test_living_den: two rows, LD06 (with no dens in the Chronicle the wolves do not live as before: paused_until -1 on day 400) and LD10 ('no dead shock is offered' finds plague, drought, ore_strike). With REALM_REGION=0 next.
- **test_places_voice: a real gap the switch opens: three lands of the country have no sound recipe of their own, olive_terraces, laurel_forest and cactus_scrub.** With REALM_REGION=0 next, to confirm that it is the country's biomes the test now sees.
- test_modkit_pack_e2e: 32 of 33; M9, after the mod is turned off and the game restarted one of its six things is still there. With REALM_REGION=0 next.
- **Put right for test_pack_refs R1 and test_modkit_pack_e2e M9: one cause, and it is the tests', not the switch's.** ValleyErrands.rows() now also returns the nine errands one person gives in talk (guild, temple, lord; valley_errands.gd:52, givers). R1 asks for exactly ['wood'], and wood is there beside them; M9 asks for an empty list once the mod is off. The mod's own errand is offered and refused as it should be.
- test_modkit_pack_e2e needs no run with REALM_REGION=0: its cause is read above.
- **test_living_den is not the switch's: the same two rows, the same numbers, with REALM_REGION=0.**
- test_places_voice is green with REALM_REGION=0: the gap of the three lands is the switch's. test_world_audio_bridge: all 85 rows passed, then the game stood 19 minutes at its end, after some 560 lines 'Resource file not found:' with an empty name, and did not exit; it passes and exits on other trees in half a minute. The 1 under SCRIPT ERROR at test_pack_story_play is its own row 'P7 0 SCRIPT ERROR'. test_journey_continuity: JC15, F7 back to the valley does not keep the Chronicle's hash; with REALM_REGION=0 next.
- **test_journey_continuity is not the switch's: JC15 red with REALM_REGION=0 too, with the same two hashes.**
- test_ai_round_three: only the time row is red (the director's tick p95 9.6 ms, 4 allowed, two games beside on a slow box). It runs once more alone.
- test_ai_round_three alone on the box is red too: the tick p95 11.3 ms, mean 6.8 (4 allowed), so on this box it is no matter of neighbours. The same alone with REALM_REGION=0 follows: only the difference between the two says anything about the switch.
- **test_ai_round_three, both alone on this box: country off mean 5.0, p95 6.9, p99 8.4 ms; country on mean 6.8, p95 11.3, p99 13.1 ms.** The budget (4 and 8) is missed either way here, other boxes read p95 3.4 to 4.5 on older trees, so that is the box. What the switch adds is about a third on the mean and two thirds on the p95 of the AI director's tick; the residents' share grows most (mean 1.8 to 3.0). One run each.
