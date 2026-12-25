# Result 1224_233500_switch-valley_gt5 (final, 01:09 UTC, by GT5; 40 of 40)
- taken by GT5, 2026-12-24 23:28 UTC
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_water_query_wired | PASS | 66 | 2.7 | 0 | 0 |
| test_valley_router_purse_complete | PASS | 62 | 2.5 | 0 | 1 |
| test_overhaul_p4_valley_world | **red** (exit 1) | 274 | 5.6 | 0 | 1 |
| test_valley_causal_ripples | PASS | 65 | 2.7 | 0 | 2 |
| test_m4_proof | PASS | 85 | 2.6 | 0 | 0 |
| test_valley_crime_chain | PASS | 71 | 2.6 | 0 | 0 |
| test_pad_pages | PASS | 309 | 3.7 | 0 | 2 |
| test_valley_quest_board | PASS | 83 | 2.5 | 0 | 0 |
| test_overhaul_p4_valley_world_REGION_0 | PASS | 178 | 5.8 | 0 | 1 |
| test_we_sickness_journey | **red** (exit 1) | 675 | 4.0 | 0 | 1 |
| test_bandit_captain_notice | PASS | 73 | 2.5 | 0 | 0 |
| test_valley_deeds_live | **red** (exit 1) | 286 | 3.8 | 0 | 2 |
| test_m4_proof_live_clock | PASS | 73 | 2.5 | 0 | 0 |
| test_valley_spell_deed | PASS | 82 | 2.8 | 0 | 0 |
| test_we_fire_journey | PASS | 424 | 3.8 | 0 | 1 |
| test_valley_spell_granary | PASS | 402 | 2.8 | 0 | 0 |
| test_valley_deeds_live_REGION_0 | **red** (exit 1) | 128 | 3.6 | 0 | 2 |
| test_we_sickness_journey_REGION_0 | PASS | 383 | 4.1 | 0 | 1 |
| test_walked_siege_journey | **red** (exit 1) | 217 | 3.9 | 0 | 1 |
| test_valley_town_crisis | PASS | 158 | 2.6 | 0 | 0 |
| test_valley_town_voices | PASS | 126 | 2.5 | 0 | 0 |
| test_war_band_journey | **red** (exit 4) | 1252 | 3.9 | 0 | 1 |
| test_walked_siege_journey_REGION_0 | PASS | 261 | 4.1 | 0 | 1 |
| test_grounded_props | PASS | 188 | 3.7 | 0 | 2 |
| test_ws7_economy | PASS | 301 | 3.9 | 0 | 2 |
| test_ws5b_granary_mesh | **red** (exit 1) | 268 | 5.3 | 0 | 0 |
| test_ws5b_watch_pursuit | PASS | 265 | 3.8 | 0 | 2 |
| test_ws5b_market_price | PASS | 80 | 2.7 | 0 | 0 |
| test_ws5c_one_purse | PASS | 270 | 3.8 | 0 | 2 |
| test_sellsword_muster_journey | **red** (exit 7) | 1881 | 4.1 | 1 | 1 |
| test_war_band_journey_REGION_0 | **red** (exit 4) | 1125 | 3.7 | 0 | 1 |
| test_ws5c_granary_lights | **red** (exit 5) | 234 | 5.4 | 0 | 0 |
| test_awareness_eye | PASS | 257 | 3.8 | 0 | 1 |
| test_waystone_stones | PASS | 203 | 3.8 | 0 | 2 |
| test_we_poaching_e2e | **red** (exit 8) | 263 | 3.8 | 4 | 2 |
| test_overhaul_p6b_live_combat | PASS | 292 | 5.8 | 0 | 2 |
| test_we_poaching_e2e_REGION_0 | **red** (exit 8) | 157 | 3.7 | 4 | 2 |
| test_living_valley_integrated | **red** (exit 1) | 641 | 4.5 | 0 | 1 |
| test_ws5b_granary_mesh_alone | PASS | 197 | 5.4 | 0 | 0 |
| test_living_valley_integrated_REGION_0 | PASS | 571 | 4.1 | 0 | 1 |



### test_overhaul_p4_valley_world: failing lines
```
  [FAIL] [P4-01] Playable 512 m x 512 m valley basin has sweeping elevation relief (>= 18.0 m) -- bounds=[P: (-1072.0, -1072.0), S: (2144.0, 2144.0)] min=-5.50m max=35.00m relief=40.50m build=118785ms
```

### test_we_sickness_journey: failing lines
```
FAIL SJ9 the falling snow goes through thin clothes, not through warm ones, and nobody is chilled in bed  [[0.1, 29.1295, 13.708]]
FAIL SJ9 dry under a roof the snow does not chill him; a step out into it does  [[29.1295, 29.1295, 0.0]]
FAIL SJ9 hours in it: told that he is chilled, and hours later the fever  [told in hour -1, sick in hour -1; wears ["legs:mid", "feet:mid", "torso:under", "arms:over", "hands:mid"]; [], [{ "kind": "disease", "text": "Red fever-spots bloom across the wrists (Camp Pox — contagious!).", "tick": 2878980 }, { "kind": "cured", "text": "Silverleaf Draught cleared Camp Pox.", "tick": 2000 }, { "kind": "fatigue", "text": "Heavy sleep debt blurs your sight — find a bed or camp.", "tick": 2882880 }]]
FAIL SJ9 and it does come to a man who stays out in it  []
```

### test_valley_deeds_live: failing lines
```
CHECK FAIL the granary burns (the Chronicle took the deed) { "granary_burned": false, "granary_condition": 100, "granary_resupplied": false, "bandits_cleared": false, "caravan_raided": false, "caravan_escorted": false, "burn_tick": -1 }
CHECK FAIL an Arson deed in Belorgard's store, witnesses from the drawn residents -1
TEST valley_deeds_live FAIL (18 checks, 2 failed)
```

### test_valley_deeds_live_REGION_0: failing lines
```
CHECK FAIL the granary burns (the Chronicle took the deed) { "granary_burned": false, "granary_condition": 100, "granary_resupplied": false, "bandits_cleared": false, "caravan_raided": false, "caravan_escorted": false, "burn_tick": -1 }
CHECK FAIL an Arson deed in Belorgard's store, witnesses from the drawn residents -1
TEST valley_deeds_live FAIL (18 checks, 2 failed)
```

### test_walked_siege_journey: failing lines
```
  [FAIL] SHORTAGE :: three days on the siege still holds the town — severity 0.00
  [FAIL] SHORTAGE :: three days on the siege still holds the town — severity 0.00
```

### test_war_band_journey: failing lines
```
  [FAIL] JOURNEY :: the valley's realm is at war (the Kingdom of Yrorwick) — enemies [], host 0
  [FAIL] JOURNEY :: the valley's realm is at war (the Kingdom of Yrorwick) — enemies [], host 0
  [FAIL] BATTLE :: the muster card offers to march with the realm's host
  [FAIL] BATTLE :: the muster card offers to march with the realm's host
  [FAIL] BATTLE :: the slot marches with the host — {  }
  [FAIL] BATTLE :: the slot marches with the host — {  }
  [FAIL] BATTLE :: a battle of the realm's real hosts is on the field around the player (dev entry fallback)
  [FAIL] BATTLE :: a battle of the realm's real hosts is on the field around the player (dev entry fallback)
```

### test_ws5b_granary_mesh: failing lines
```
  [FAIL] ARSON: no main-thread slice of the patch is over 33 ms — longest slice 34.08 ms
```

### test_sellsword_muster_journey: failing lines
```
  [FAIL] MUSTER :: while the realm's host is out a banner stands on the muster field off the town — host {  }, field (51.75483, 1.0, -67.75484)
  [FAIL] MUSTER :: while the realm's host is out a banner stands on the muster field off the town — host {  }, field (51.75483, 1.0, -67.75484)
  [FAIL] MUSTER :: the interact key at the banner opens the muster field's card — prompt ''
  [FAIL] MUSTER :: the interact key at the banner opens the muster field's card — prompt ''
  [FAIL] MUSTER :: the card offers to march with the levy — {  }
  [FAIL] MUSTER :: the card offers to march with the levy — {  }
  [FAIL] MUSTER :: marching: the slot marches with the host and 4 levy stand dressed in a line behind the banner — line 0, marching {  }
  [FAIL] MUSTER :: marching: the slot marches with the host and 4 levy stand dressed in a line behind the banner — line 0, marching {  }
  [FAIL] MUSTER :: the caption strip says the levy gathers
  [FAIL] MUSTER :: the caption strip says the levy gathers
SCRIPT ERROR: Invalid access to property or key 'choice_selected' on a base object of type 'Nil'.
  [FAIL] MUSTER :: a quick save and load keep the march (saved with the band) and the levy's line — saved 0, marching {  }
  [FAIL] MUSTER :: a quick save and load keep the march (saved with the band) and the levy's line — saved 0, marching {  }
  [FAIL] MUSTER :: when the host meets the enemy the battle opens (dev entry, 720 hours) and the levy's line is taken down
  [FAIL] MUSTER :: when the host meets the enemy the battle opens (dev entry, 720 hours) and the levy's line is taken down
```

### test_war_band_journey_REGION_0: failing lines
```
  [FAIL] JOURNEY :: the valley's realm is at war (the Kingdom of Yrorwick) — enemies [], host 0
  [FAIL] JOURNEY :: the valley's realm is at war (the Kingdom of Yrorwick) — enemies [], host 0
  [FAIL] BATTLE :: the muster card offers to march with the realm's host
  [FAIL] BATTLE :: the muster card offers to march with the realm's host
  [FAIL] BATTLE :: the slot marches with the host — {  }
  [FAIL] BATTLE :: the slot marches with the host — {  }
  [FAIL] BATTLE :: a battle of the realm's real hosts is on the field around the player (dev entry fallback)
  [FAIL] BATTLE :: a battle of the realm's real hosts is on the field around the player (dev entry fallback)
```

### test_ws5c_granary_lights: failing lines
```
  [FAIL] ARSON: the granary is drawn burnt
  [FAIL] ARSON: no light of the granary site is enabled (not drawn, no energy) — [[true, 1.5], [true, 1.5], [true, 1.5]]
  [FAIL] ARSON: the patch switched exactly the granary's lights
  [FAIL] ARSON: no overworld light within 6 m of the granary is lit any more — 3 -> 3
  [FAIL] ARSON: one extra draw (the replacement granary), no light added — lights 78 -> 79 (ValleyLighting's fire glow over the ash: true)
```

### test_we_poaching_e2e: failing lines
```
  [FAIL] KNOW :: the words on the key say whose deer -- [@interact] Read the tracks in Stag Hollow (Ser Aldric of Belorgard's deer)
  [FAIL] KNOW :: before the shot the card says it is poaching -- They lead to the beasts. The rest is up to you and your bow.
  [FAIL] SEEN :: a kill before his eyes is a Poach deed with a witness -- {  }
  [FAIL] SEEN :: it stands on the town's own sheet, by its name -- 0 
  [FAIL] HUSH :: planted: not for coin he has not
  [FAIL] HUSH :: for coin he took him for somebody else -- 200
  [FAIL] FOUND :: with nobody by, no charge -- The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on your head.
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
  [FAIL] HUNGER :: the forester sees it in a hungry month too
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
```

### test_we_poaching_e2e_REGION_0: failing lines
```
  [FAIL] KNOW :: the words on the key say whose deer -- [@interact] Read the tracks in Stag Hollow (Ser Aldric of Belorgard's deer)
  [FAIL] KNOW :: before the shot the card says it is poaching -- They lead to the beasts. The rest is up to you and your bow.
  [FAIL] SEEN :: a kill before his eyes is a Poach deed with a witness -- {  }
  [FAIL] SEEN :: it stands on the town's own sheet, by its name -- 0 
  [FAIL] HUSH :: planted: not for coin he has not
  [FAIL] HUSH :: for coin he took him for somebody else -- 200
  [FAIL] FOUND :: with nobody by, no charge -- The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on your head.
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
  [FAIL] HUNGER :: the forester sees it in a hungry month too
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
```

### test_living_valley_integrated: failing lines
```
[FAIL] V5 :: scene_f1_f6_f5_f9_single_file_rlmsav_smoke — boot=true save=true load=true no_sidecar=true restored=true bad_rej=true kept=true
LIVING_VALLEY_INTEGRATED FAIL passed=28 failed=1 total=29
```

## Notes
- test_overhaul_p4_valley_world: P4-01 asks for a basin of 512 by 512 m and finds the country's bounds, 2144 by 2144 m; the relief itself is 40.5 m (18 asked). It reads like the test's old number, not a fault of the world; it runs with REALM_REGION=0 next.
- test_overhaul_p4_valley_world is green with REALM_REGION=0: **the red is the switch's, and it is the test's number (512 m), not the world.** test_we_sickness_journey: four rows of SJ9 (the cold: snow and chill) are red with the country on; it runs with REALM_REGION=0 next.
- test_valley_deeds_live: 16 of 18; the arson finds no witness (-1) and the Chronicle does not take the deed, so the granary does not burn. With REALM_REGION=0 next.
- From here on these rows run on 4d04747b (claude/pc-country-on, by T's word of 00:04 UTC): test_awareness_eye, test_grounded_props, test_sellsword_muster_journey, test_valley_town_crisis, test_valley_town_voices, test_walked_siege_journey, test_waystone_stones, test_we_poaching_e2e, test_ws5b_granary_mesh, test_ws5b_market_price, test_ws5b_watch_pursuit, test_ws5c_granary_lights, test_ws5c_one_purse, test_ws7_economy.
- **test_valley_deeds_live is not the switch's: red in the same two rows with REALM_REGION=0.** The test looks two frames after 'burn' is pressed and finds no fire and no deed; the rows after it are green, the sergeant asks his fine and grain costs more a day on. So the deed may only come later than the test looks: read from the lines, not tried.
- **test_we_sickness_journey is the switch's: green with REALM_REGION=0.** Set to snow, the open sky chills 42.9 there and 29.1 with the country on, the very number of the roofed place: in the country nothing falls on him (the air is 0.1 C in both). test_walked_siege_journey: one row, SHORTAGE, 'three days on the siege still holds the town' finds severity 0.00; it runs with REALM_REGION=0 next.
- **test_walked_siege_journey is the switch's: green with REALM_REGION=0 on the same 4d04747b.** With the country on, three days on, the siege's shortage in the town is 0.00. test_war_band_journey (d7bfed25): the journey 'A Land at War', seed 7, opens with the valley's realm at peace (enemies none), so no host and no battle; four rows. With REALM_REGION=0 next.
- test_w_craft_live, test_prop_collision, test_drop_words, test_review_loot_rebuild, test_review_spell_refusal_text, test_review_props_travel, test_review_spells_rebuild, test_we_sight_journey, test_m12_hub_world_ripples_e2e, test_valley_polish: GT7 claimed them first.
- test_ws5b_granary_mesh: 19 of 20; the red row is a time, 34.1 ms for the longest slice where 33 are allowed, with two games beside. It runs once more alone at the end. The last twelve suites of the list run on 4d04747b too, so the whole list is GT5's.
- Put right: the ten suites test_w_craft_live to test_valley_polish are GT7's, who claimed them first; test_overhaul_p6b_live_combat and test_living_valley_integrated run here.
- test_sellsword_muster_journey (4d04747b), seven rows and the one SCRIPT ERROR ('choice_selected' on Nil, the card that did not open) from one cause: the realm's host is never out (host {}), so no banner, no card, no march. The same as in test_war_band_journey, whose run with REALM_REGION=0 is under way.
- **test_war_band_journey is not the switch's: the same four rows with REALM_REGION=0 on d7bfed25, the realm finds no war in 240 days (enemies none, host 0).** Then test_sellsword_muster_journey, red for want of the same host, is most likely not the switch's either. test_ws5c_granary_lights: the five ARSON rows are one cause, the granary was not burnt when the test looked; the same as in test_valley_deeds_live, where T has found it (wet thatch only smoulders, by rule), so no second run.
- test_we_poaching_e2e: eight rows (and four SCRIPT ERRORs in the test, for want of the deed): the card at Stag Hollow names the deer Ser Aldric's but does not say it is poaching, and a kill before his forester makes no Poach deed. With REALM_REGION=0 next.
- **test_we_poaching_e2e is not the switch's: the same eight rows with REALM_REGION=0.** test_living_valley_integrated: 28 of 29. In the red row V5 every printed term is true; what it asks and does not print is that the F6 journey ends in another settlement (travelled_sid differs from the saved one) with one player in it. That fits 88c75b1bf, 'in the open country another town is a place, not a world'. With REALM_REGION=0 next.
- test_ws5b_granary_mesh alone on the box: green, the longest slice 2.1 ms. The 34 ms were load.
- **test_living_valley_integrated is the switch's: green with REALM_REGION=0.**  With the country on, the F6 journey of row V5 no longer ends in another world, which looks like the design and not like a fault.
