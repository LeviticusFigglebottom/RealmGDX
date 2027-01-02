# Result 0101_idle_sk-after-sweep3_gt5 (FINAL, 06:08 UTC, by GT5; 49 of 49)
- taken by GT5, 2027-01-02 04:23 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hero_voice_place | PASS | 62 | 3.4 | 0 | 0 |
| test_hoard_wakes | PASS | 196 | 5.2 | 0 | 0 |
| test_home_town | PASS | 195 | 3.6 | 0 | 0 |
| test_horse_gaits | PASS | 60 | 3.5 | 0 | 0 |
| test_horse_ground | PASS | 211 | 5.2 | 0 | 1 |
| test_house_back | PASS | 57 | 3.6 | 0 | 0 |
| test_home_land | PASS | 849 | 5.7 | 0 | 0 |
| test_howe_keeper | PASS | 158 | 4.4 | 0 | 0 |
| test_inn_awareness_eye | PASS | 88 | 5.5 | 0 | 0 |
| test_inn_collision_audit | PASS | 79 | 5.2 | 0 | 1 |
| test_inn_gone_guest | PASS | 99 | 5.3 | 0 | 0 |
| test_inn_hour | PASS | 77 | 5.5 | 0 | 0 |
| test_input_and_prefs_wiring | PASS | 51 | 3.6 | 0 | 0 |
| test_known_land | PASS | 3 | 0.2 | 0 | 0 |
| test_interact_pick | PASS | 53 | 3.6 | 0 | 0 |
| test_kept_news_and_fairs | PASS | 56 | 3.6 | 0 | 0 |
| test_l10n_runtime_bridge | PASS | 55 | 3.6 | 0 | 1 |
| test_land_of | PASS | 55 | 3.6 | 0 | 0 |
| test_land_words_once | PASS | 56 | 3.6 | 0 | 0 |
| test_lands_asked | PASS | 55 | 3.6 | 0 | 2 |
| test_lay_work | PASS | 105 | 3.6 | 0 | 0 |
| test_ledge | PASS | 102 | 3.7 | 0 | 0 |
| test_light_temper | PASS | 94 | 4.0 | 0 | 0 |
| test_load_paths | PASS | 55 | 3.7 | 0 | 0 |
| test_made_ahead | PASS | 62 | 3.8 | 0 | 1 |
| test_map_wide | PASS | 4 | 0.2 | 0 | 0 |
| test_m10_second_theme_gate | PASS | 83 | 3.6 | 0 | 0 |
| test_map_rim | PASS | 57 | 3.5 | 0 | 0 |
| test_journey_countries | **red** (exit 1) | 268 | 3.7 | 0 | 0 |
| test_kept_ground | PASS | 248 | 5.3 | 0 | 0 |
| test_keys_owner | PASS | 250 | 6.2 | 0 | 0 |
| test_kept_ground_newer | PASS | 352 | 5.5 | 0 | 0 |
| test_journey_countries_seed2_on_a3292b54 | PASS | 93 | 3.5 | 0 | 0 |
| test_keys_owner_valley | PASS | 162 | 4.9 | 0 | 0 |
| test_l10n_pseudo_screens | **red** (exit 4) | 159 | 4.8 | 0 | 2 |
| test_last_procession_live | PASS | 440 | 5.6 | 0 | 13 |
| test_laws_journey | PASS | 413 | 5.6 | 0 | 1 |
| test_journey_countries_seed2_alone | **red** (exit 1) | 73 | 3.6 | 0 | 0 |
| test_l10n_pseudo_screens_on_a3292b54 | **red** (exit 3) | 118 | 4.7 | 0 | 2 |
| test_life_betrayal | **red** (exit 1) | 447 | 5.1 | 0 | 2 |
| test_life_captive | PASS | 329 | 5.2 | 0 | 2 |
| test_life_dungeon_defeat | PASS | 396 | 6.5 | 0 | 2 |
| test_life_sentence | PASS | 351 | 5.0 | 0 | 2 |
| test_living_clock | **red** (exit 1) | 47 | 3.6 | 0 | 1 |
| test_living_clock_valley | PASS | 99 | 4.8 | 0 | 1 |
| test_leaving_asks | **no end** (cut at 1800 s) | 1800 | 4.8 | 0 | 0 |
| test_m4_proof_live_clock | PASS | 45 | 3.6 | 0 | 0 |
| test_leaving_asks_on_a3292b54 | **no end** (cut at 700 s) | 700 | 4.8 | 0 | 0 |
| test_m_deeds_live | PASS | 111 | 4.8 | 0 | 1 |



### test_journey_countries: failing lines
```
FAIL JC1 seed 2, country 3: 3 places, 1 faults ["settlement_hamlet_2 hamlet_2 square: the stalls stand in no row"]
JOURNEY_COUNTRIES: 1 FAILED
```

### test_l10n_pseudo_screens: failing lines
```
  FAIL: PS4 the table says of every action, way to begin, subject and kind of folk what its file says (["new_game.way.guided.line"])
  FAIL: PS4 planted: a row that says something else than its file is named (["controls.action.jump", "new_game.way.guided.line"])
  FAIL: new journey, your realm: 31 lines out of the tables, 35 plain (allowed 34)
  FAIL: new journey, where you begin: 29 lines out of the tables, 31 plain (allowed 26)
```

### test_journey_countries_seed2_alone: failing lines
```
FAIL JC1 seed 2, country 3: 3 places, 1 faults ["settlement_hamlet_2 hamlet_2 square: the stalls stand in no row"]
JOURNEY_COUNTRIES: 1 FAILED
```

### test_l10n_pseudo_screens_on_a3292b54: failing lines
```
  FAIL: PS4 the table says of every action, way to begin, subject and kind of folk what its file says (["new_game.way.guided.line"])
  FAIL: PS4 planted: a row that says something else than its file is named (["controls.action.jump", "new_game.way.guided.line"])
  FAIL: new journey, your realm: 31 lines out of the tables, 35 plain (allowed 34)
```

### test_life_betrayal: failing lines
```
FAIL BT8 she turns again; sorry is not said twice; the next day Bram names her  [gifts 2, sign true, shut false, second true 'Bram Ironheel: "Vespera asked me last night how heavy your purse was. I said I hadn't looked."' | [{ "kind": "sign", "n": 1, "cid": "comp_maren", "day": 1997, "how": "watch" }, { "kind": "sign", "n": 2, "cid": "comp_maren", "day": 1998, "how": "watch" }, { "kind": "turned", "cid": "comp_maren", "how": "watch", "coin": 0, "what": "theft" }, { "kind": "met_forgive", "cid": "comp_maren" }, { "kind": "sign", "n": 1, "cid": "comp_vespera", "day": 2003, "how": "purse" }, { "kind": "mended", "cid": "comp_vespera", "by": "grudge_talk" }, { "kind": "sign", "n": 1, "cid": "comp_vespera", "day": 2005, "how": "purse" }, { "kind": "sign", "n": 2, "cid": "comp_vespera", "day": 2006, "how": "purse" }]]
```

### test_living_clock: failing lines
```
  [FAIL][Q4] the sky clock starts at the snapshot's own hour: 18.000 (Blue Dusk), running
  [FAIL][Q4] the sky clock starts at the snapshot's own hour: 18.000 (Blue Dusk), running
```

### test_leaving_asks: failing lines
```
  [FAIL] LA9 :: nothing is told in a fight; after it he is, and Esc puts it away -- [true, true, false]
```

### test_leaving_asks_on_a3292b54: failing lines
```
  [FAIL] LA9 :: nothing is told in a fight; after it he is, and Esc puts it away -- [true, true, false]
```

## Notes
- Nobody asked for these. GT3: the last 45 free names of your list as it stood at 04:26 UTC; please leave them out.
- test_journey_countries: seed 2, settlement_hamlet_2: a market stall of the row stands out of line or is turned (more than 0.3 m off, or not the same way; the log does not say which stall). The same words came in other countries on 31 December for WORLDGEN (RES_1231_180017, RES_1231_190846), so it is a known kind of fault, WORLDGEN's. Seed 2 was green on the branches of 30 December. Seeds 1, 5, 6 are right. Seed 2 alone is running on a3292b54da to see if it is older than this join.
- test_l10n_pseudo_screens: three of the four reds are one cause, QUESTS's: ea5f3dfbf1 (the first line, "Wilkin's Wagon") rewrote the guided beginning's sentence in data/config/experiences.json (You come to Belorgard on foot ...), and game/ui/strings/en_ui.json `new_game.way.guided.line` still says the old one (Arrive as a newcomer ...). The player reads the new sentence, but it can no longer be translated. Cure: the same sentence in the table. That commit is in a3292b54da, so the red is older than this join. The fourth (where you begin: 31 plain lines, 26 allowed) is compared with a3292b54da now.
- test_l10n_pseudo_screens on a3292b54da: the same three rows red, so the guided sentence is older than this join. The fourth (where you begin, 31 for 26) hangs on time, not on the join: the list of places is planned in the background (JourneyPlaces, `wait` false) and the page is read as it stands; here the plan was done in time and three hamlets were listed, there it was not and only Belorgard was. The five lines more are three names of places and the kinds "Village" and "City", which come from data/world/journey_starts.json and do not go through the string table: a small gap for INTERFACE. The suite should wait for `arrived`.
- test_life_betrayal BT8: the test's, by what the code says (not tried). Both signs came and Bram names her; only `shut` is false. Since PEOPLE's menu (TalkMenu.card, 7aeca29141; it is in a3292b54da, so older than this join) a companion's card shows few rows, and what cannot be done now stands behind "Something else". Having it out a second time cannot be done, so `grudge_talk` is on the second page, and the row asks for it among the ids of the first. Cure: the suite presses `card:more` before it looks for the greyed row. The other 13 of 14 green.
- test_journey_countries, the cause looked up: seed 2 alone is green on a3292b54da and red on 070e4a28. Nothing that lays out a place has changed between them (git diff of game/world/settlement: only people, talk and days), but the Chronicle's rules have, and a country is laid from its history. So seed 2 has another country now (read by a probe on both): hamlet_1 Keluthas is a hamlet of 13 houses and was a village of 30; hamlet_2 Yrorwick has 30 houses and had 28, and its square lies elsewhere. There its two stalls stand at (42.25, 586.0) and (45.375, 589.0) and both face (-0.89, 0.45): they look the same way, but the second is 1.4 m behind the line of the first, so the row runs askew to its fronts. That is an old fault of the market's layout (the kind WORLDGEN had on 31 December in dark_age 2 and 3), which the new history only brought to light; the join broke nothing here. For WORLDGEN: MarketPlace, seed 2, country 3, old_empire.
- test_leaving_asks: LA9 red, and then the suite hangs (it will be cut at 1800 s; no verdict on LA1 to LA8). By the code, not tried: LA9 sets the facts heard and yes and waits for ValleyOrientation.is_asking, the old pop-up. What the first line has to tell goes to the journal's task card on the HUD now (_tick_pop), and a yes said to somebody's face gets no card at all (SAID_TO_HIM, 730889661d, in a3292b54da), so nothing comes up. The suite's Escape then opens the pause menu, and its _play waits for play time that stands still. The test's, as it seems; who cures it: set a fact that does tell (not one of SAID_TO_HIM), ask told_text instead, and give _play an end. It runs on a3292b54da now as well.
- test_living_clock Q4: the test follows an older rule, the clock is right (18.000, running). The words for the hour go by the light since WE's day length (time_of_day_label_for_hour asks DayLight.sun_hour; c62c1a01e7, in this join and not in a3292b54da), so on a short day 18:00 is Blue Dusk, as test_we_daylight DL7 wants it in winter. The row still asks for Amber Dusk. Cure: ask AtmosphereRig.time_of_day_label_for_hour(18.0), or no word at all. 25 of 26 green. For WE or N.
- test_leaving_asks, what the hang had cut off: a copy of the suite without LA9 is green on 070e4a28, 10 of 10 (LA0 to LA8 and LA10). So leaving the game asks, saves and goes as it should, and only LA9 and its wait without an end are to be mended. On a3292b54da LA9 is red and hangs just the same: older than this join.
