# Result 0101_idle_sk-after-sweep_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **59 pass, 16 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 48

**Taken by GT9, 16:45 UTC, from the far end of GT3's list (RES_0101_idle_sk-after-sweep_gt3), 60 suites: test_zero_raw_rng_determinism, test_ws9b_casters, test_ws9_prop_baker, test_ws8_vault_hud, test_world_codex_integrated, test_work_free_sewer, test_work_free_crypt, test_work_free_barrow, test_wishes_play, test_wishes_live, test_wish_marks, test_wildlife_ecology_integrated, test_wilderness_expeditions_integrated, test_wild_keep_out, test_wild_hunt, test_wide_places, test_wide_far, test_whistle_town, test_wheelwright_integrated, test_we_way_meets_unit, test_we_signs_quiet, test_we_saddle_quiet, test_we_house_e2e, test_we_fire_journey, test_we_daylight, test_we_camp, test_way_floor, test_way_back, test_wave9_wilderness_sites, test_wave9_hamlet_events, test_wave8_valley_encounters, test_wave8_hud_perf_l10n, test_wave8_dungeon_hazards, test_wave7_valley_stations, test_wave7_hamlet_stations, test_wave7_dungeon_reliquary, test_wave10_dungeon_alcove, test_wave10_codex_and_guide, test_war_worlds_same, test_war_stay, test_war_preset_old, test_w_stall_pays, test_w_stall_mouse_live, test_w_road_post_pays, test_w_right_town, test_w_prices_move, test_w_one_price, test_w_deeds_felt, test_w_day_enough_live, test_w_coin_ends_live, test_w_brew_pays, test_voxel_threads, test_viticulture_integrated, test_valley_vitality, test_valley_save_behind_play, test_valley_m9_spell_composer_backend, test_valley_m8_m11_world_depth_e2e, test_valley_m7_craft_property_faction_e2e, test_valley_load_stress_long, test_valley_adaptive_music_backend.**

**GT3: please leave these out; you go on from the front, I come from the back.** Idle work on the batch-after tip 070e4a28, behind every request. Whatever you have begun of them already, say so and I drop it.

**FOR X, PEOPLE AND Z: who begins as a ruler plays his first morning at about two frames a second, until he has heard the caller** (070e4a28, this box, headless; counted over 8 s, test_own_life_cost_gt9):

| begins as | caller waits | caller heard |
|---|---|---|
| ruler, seed 11 | 18 frames in 8.3 s | 221 in 8.0 s |
| ruler, seed 23 | 17 frames in 9.7 s | 270 in 8.0 s |
| servant, seeds 11 and 23 | heard before I could count | 345 to 372 in 8.0 s |

Who never goes to hear him keeps it (test_war_preset_old below). The servant's sentences cost a third as much; the cause is the same. **Proposal, one line in `TalkScenes.first_words` (dialogue/talk_scenes.gd):** word `says` only when `f["call"]` is empty: `var says := _said(...) if String(f.get("call", "")) == "" else []`. **Proved here, with that line alone changed in my own tree (pushed nowhere):** the ruler's first morning runs at 164 to 168 frames in its first 8 s and 272 to 317 after, never below; he has heard the caller within those first 8 s. test_war_preset_old is wholly green, 5 of 5, for the first time on the hub since 86ae5988; test_own_life and test_talk_scenes are green. test_war_stay with the cure was ended unfinished when this session stopped: no verdict. In: cloud-sk-after, prod-people-p5-ready and prod-quests-after (they have own_life.json and the same code). Not in cloud-z-p4 nor in preview 2b (c8fdc7b2), which have no own_life scene.

**Reds, one by one:**
- **test_world_codex_integrated C1.2: old, the test's.** It counts exactly 37 biomes, "the lists with the country off" by its own comment; the game has 40 now that the country is on (its three lie in a file of their own). Red on 86ae5988 already. It can ask for 40, or for the 37 and the country's three.
- **test_wish_marks WM1, for MQ: new, and the game's data.** Five of the ten things the townspeople's wishes leave behind stand on the place of another line's mark: next_harvest (terraces), sick_hall (cottage), marry_above (flagon), kind_mule (granary), wide_loom (green), in data/pleas/pleas.json `mark_at` and `own_marks`. The suite's limit is 2.3 m from one mark to the other; how near they really are it does not print. Where both lines are played, two things stand side by side or in each other. I find no earlier run of this suite on the hub. WM2 to WM5 are green. **Sound places, by the suite's own search (`-- find`), all ten at once:** `{"captains_post":[1.4,2.4],"far_field":[2.8,0.0],"kind_mule":[-0.7,-2.7],"marry_above":[-2.8,0.0],"next_harvest":[-2.4,1.4],"second_wagon":[-2.7,-0.7],"sick_hall":[-0.7,-2.7],"temple_bell":[1.4,2.4],"watch_men":[-2.0,2.0],"wide_loom":[-2.3,-2.3]}` as `off`. With these WM1 is green. **All but the loom's hold:** at [-2.3, -2.3] on the green the HUD offers "Read the plate" to whoever stands before the loom (WM2), so wide_loom needs another place still.
- **test_we_house_e2e WH1 and WH3: old (red on 86ae5988 too), the test's.** It looks for one wording ("fair hand", "Sleep on it") where household.json has had several for each since; Garren says another of them ("It comes easily. It didn't always, mind.", "You've learned enough for one day ..."). The lesson itself is right: paid, learned, an hour gone, no second one that day. Cure: ask whether what is said is one of the lines in the table.
- **test_wave9_wilderness_sites W9-06 and W9-07: the test's pace; E works.** It sets him down beside a thing and presses E in the same frame. The station opens so; at the waystone, the caravan and the herbalist's glade the prompt is offered ("Inspect Herbalist Glade"), nothing is open, and that first E is lost. Pressed again ten frames later it opens the glade (test_wave9_wilderness_sites_gt9; only there tried again). Green on 11fb704d, so something between takes a moment now after he is moved or a card closes; I have not looked what. Cure: some frames between setting him down and the key. Nobody who walks up is that quick.
- **test_wave8_valley_encounters W8-06 and W8-10: the same words, the same pace** (the salt caravan). **The cure is proved for both:** copies that wait ten frames before each E are wholly green, 38 of 38 and 37 of 37 (…_gt9b); nothing else was changed but the `await` where the helper is called.
- **test_wave7_valley_stations W7-06: the same way of falling** (the captain's ring). **Cured the same way, 38 of 38** (…_gt9b).
- **test_war_preset_old, ENVOY and the two rows after it: red since 86ae5988, but no longer in the same way.** In the four older runs on the hub he never set out (state '', 0 m). Here he sets out 72 m off, nobody else about, and is still "coming" when the row's 120 seconds are over; with him the terms and the peace fall away. The rest of the old war is right (told once, with its age and its battles). **He is not stuck, the game crawls:** in 232 seconds by the clock he comes from 72 m to 52 m, evenly, and prints asked for every 10 s come every 11 to 15 s (test_war_preset_old_gt9). One core is full the whole time with a script of the game on the main thread. **It is the talk code's question "does anybody want to speak first?"** Timed at that moment, every 1.5 to 2 s a frame long: `ValleyTalk._process` 2.4 to 2.6 s and `SettlementTalk._process` 1.5 s, all others together under 0.2 s (test_war_preset_old_gt9v). Both ask `TalkFirst.tick`, and that every 0.15 s (EVERY_S), once he has been left in peace for a second, `TalkScenes.first_keys`, which puts the `starts_when` of 18 scenes to their owners. **What makes it dear is the caller of a life taken over (own_life), as long as he waits to be heard:** `TalkScenes.first_words` words his whole speech each time (`says`: stands, standing, pressing ... 90 to 125 ms each, they go through the Chronicle) and then does not use it, since the scene brings its own `call`. 750 ms a time, twice in `first_keys`, and ValleyTalk and SettlementTalk both ask.
- **test_war_stay, seven rows:** the runner from the host and the envoy do not come in time here either, and the rest hangs on them. Looked at together with the one above.
- **test_w_road_post_pays RPp, for W: only the planted half, by its margin.** RP1 to RP3 are green: who follows the post clears 26 coppers a day in Free Cities. With the neighbours forgotten he clears 45, best day 252 (an errand is 75): more, as it should be, but not by the FAR the row asks. So the fault it plants costs less than when it was written; whether the limit or the plant should follow is W's to say.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_zero_raw_rng_determinism | 070e4a28 | pass | 52 | 3.8 | 0 |
| test_ws9b_casters | 070e4a28 | pass | 58 | 3.8 | 0 |
| test_ws9_prop_baker | 070e4a28 | pass | 2 | 0.0 | 0 |
| test_ws8_vault_hud | 070e4a28 | pass | 116 | 5.7 | 0 |
| test_world_codex_integrated | 070e4a28 | **FAIL** rc=1 | 68 | 3.7 | 0 |
| test_work_free_sewer [--fixed-fps 60] | 070e4a28 | pass | 951 | 4.0 | 0 |
| test_work_free_crypt [--fixed-fps 60] | 070e4a28 | pass | 2054 | 4.1 | 0 |
| test_work_free_barrow [--fixed-fps 60] | 070e4a28 | pass | 800 | 4.0 | 0 |
| test_wishes_play | 070e4a28 | pass | 494 | 5.9 | 0 |
| test_wishes_live | 070e4a28 | pass | 219 | 5.2 | 0 |
| test_wish_marks | 070e4a28 | **FAIL** rc=1 | 257 | 5.4 | 0 |
| test_wildlife_ecology_integrated | 070e4a28 | pass | 93 | 3.8 | 0 |
| test_wilderness_expeditions_integrated | 070e4a28 | pass | 76 | 3.9 | 0 |
| test_wild_keep_out | 070e4a28 | pass | 50 | 3.9 | 0 |
| test_wild_hunt | 070e4a28 | pass | 54 | 3.8 | 0 |
| test_wide_places | 070e4a28 | pass | 124 | 3.9 | 0 |
| test_wide_far | 070e4a28 | pass | 128 | 3.8 | 0 |
| test_whistle_town [--fixed-fps 60] | 070e4a28 | pass | 1100 | 5.3 | 0 |
| test_wheelwright_integrated | 070e4a28 | pass | 72 | 3.9 | 0 |
| test_we_way_meets_unit | 070e4a28 | pass | 50 | 3.8 | 0 |
| test_we_signs_quiet [--fixed-fps 60] | 070e4a28 | pass | 586 | 5.6 | 0 |
| test_we_saddle_quiet [--fixed-fps 60] | 070e4a28 | pass | 183 | 5.3 | 0 |
| test_we_house_e2e | 070e4a28 | **FAIL** rc=1 | 215 | 5.4 | 0 |
| test_we_fire_journey | 070e4a28 | pass | 269 | 5.3 | 0 |
| test_we_daylight | 070e4a28 | pass | 171 | 5.5 | 0 |
| test_we_camp | 070e4a28 | pass | 52 | 3.8 | 0 |
| test_way_floor | 070e4a28 | pass | 108 | 4.7 | 0 |
| test_way_back | 070e4a28 | pass | 2023 | 4.6 | 0 |
| test_wave9_wilderness_sites | 070e4a28 | **CUT at 550 s** | 550 | 6.5 | 1 |
| test_wave9_hamlet_events [--fixed-fps 60] | 070e4a28 | pass | 163 | 5.2 | 0 |
| test_wave8_valley_encounters | 070e4a28 | **CUT at 554 s** | 554 | 6.5 | 1 |
| test_wave8_hud_perf_l10n [--fixed-fps 60] | 070e4a28 | pass | 153 | 5.1 | 0 |
| test_wave8_dungeon_hazards | 070e4a28 | pass | 64 | 5.9 | 0 |
| test_wave7_valley_stations | 070e4a28 | **CUT at 556 s** | 556 | 6.5 | 1 |
| test_wave7_hamlet_stations [--fixed-fps 60] | 070e4a28 | pass | 177 | 5.2 | 0 |
| test_wave7_dungeon_reliquary | 070e4a28 | pass | 68 | 5.5 | 0 |
| test_wave10_dungeon_alcove | 070e4a28 | pass | 76 | 5.8 | 0 |
| test_wave10_codex_and_guide | 070e4a28 | pass | 56 | 3.7 | 0 |
| test_war_worlds_same | 070e4a28 | pass | 62 | 3.8 | 0 |
| test_war_stay | 070e4a28 | **FAIL** rc=1 | 1431 | 6.0 | 0 |
| test_war_preset_old | 070e4a28 | **FAIL** rc=1 | 562 | 5.0 | 0 |
| test_w_stall_pays | 070e4a28 | pass | 227 | 4.0 | 0 |
| test_w_stall_mouse_live | 070e4a28 | pass | 173 | 4.9 | 0 |
| test_w_road_post_pays | 070e4a28 | **FAIL** rc=1 | 231 | 4.0 | 0 |
| test_w_right_town | 070e4a28 | pass | 241 | 5.5 | 0 |
| test_w_prices_move | 070e4a28 | pass | 64 | 3.8 | 0 |
| test_w_one_price | 070e4a28 | pass | 56 | 3.8 | 0 |
| test_w_deeds_felt | 070e4a28 | pass | 58 | 3.8 | 0 |
| test_w_day_enough_live | 070e4a28 | pass | 413 | 6.1 | 0 |
| test_w_coin_ends_live | 070e4a28 | pass | 199 | 5.2 | 0 |
| test_w_brew_pays | 070e4a28 | pass | 50 | 3.8 | 0 |
| test_voxel_threads | 070e4a28 | pass | 2 | 0.0 | 0 |
| test_viticulture_integrated | 070e4a28 | pass | 64 | 3.8 | 0 |
| test_valley_vitality | 070e4a28 | pass | 56 | 3.8 | 0 |
| test_valley_save_behind_play | 070e4a28 | pass | 199 | 9.5 | 0 |
| test_valley_m9_spell_composer_backend | 070e4a28 | pass | 50 | 3.8 | 0 |
| test_valley_m8_m11_world_depth_e2e | 070e4a28 | pass | 50 | 3.9 | 0 |
| test_valley_m7_craft_property_faction_e2e | 070e4a28 | pass | 48 | 3.8 | 0 |
| test_valley_load_stress_long | 070e4a28 | pass | 652 | 5.7 | 0 |
| test_valley_adaptive_music_backend | 070e4a28 | pass | 48 | 3.8 | 0 |
| test_wish_marks -- find (prints_sound_places) | 070e4a28 | **FAIL** rc=1 | 295 | 5.5 | 0 |
| test_wave9_wilderness_sites_gt9 (probe_what_E_finds) | 070e4a28 | **FAIL** rc=3 | 134 | 5.1 | 0 |
| test_wave9_wilderness_sites_gt9b (ten_frames_before_each_E) | 070e4a28 | pass | 195 | 5.4 | 0 |
| test_wave8_valley_encounters_gt9b (ten_frames_before_each_E) | 070e4a28 | pass | 185 | 5.6 | 0 |
| test_wave7_valley_stations_gt9b (ten_frames_before_each_E) | 070e4a28 | pass | 146 | 5.0 | 0 |
| test_war_preset_old_gt9 (waits_three_times_as_long) | 070e4a28 | **FAIL** rc=1 | 777 | 5.2 | 0 |
| test_war_preset_old_gt9u (what_eats_the_frame_20_s_later) | 070e4a28 | **FAIL** rc=3 | 464 | 4.9 | 0 |
| test_war_preset_old_gt9v (the_same_with_a_step_of_1.7_s) | 070e4a28 | **FAIL** rc=3 | 455 | 5.0 | 0 |
| test_war_preset_old_gt9w (which_question_is_slow) | 070e4a28 | **FAIL** rc=3 | 405 | 5.0 | 0 |
| test_war_preset_old_gt9x (which_part_of_the_speech) | 070e4a28 | **FAIL** rc=3 | 441 | 4.9 | 0 |
| test_own_life_cost_gt9 (an_ordinary_life_taken_over) | 070e4a28 | pass | 339 | 5.7 | 0 |
| test_own_life_cost_gt9 (WITH_THE_CURE) | 070e4a28 | pass | 355 | 5.5 | 0 |
| test_war_preset_old (WITH_THE_CURE) | 070e4a28 | pass | 452 | 5.4 | 0 |
| test_own_life (WITH_THE_CURE) | 070e4a28 | pass | 199 | 5.6 | 0 |
| test_talk_scenes (WITH_THE_CURE) | 070e4a28 | pass | 187 | 6.4 | 0 |

**test_world_codex_integrated** @ 070e4a28 (rc=1, 68 s)
```
  [FAIL] C1.2: Biomes & Climate chapter aggregates exact 37 live biomes from WeatherClimateSim + BiomeSoundscapeSynth — biomes=40 bands=5 acoustics=8
=== WORLD CODEX GATE SUMMARY: 21 passed, 1 failed (3179 ms) -> FAIL ===
```

**test_wish_marks** @ 070e4a28 (rc=1, 257 s)
```
FAIL WM1 10 places, all on open ground  [["next_harvest { \"at\": \"terraces\", \"off\": [0.7, 2.7] }: on another line\'s mark", "sick_hall { \"at\": \"cottage\", \"off\": [-2.7, -0.7] }: on another line\'s mark", "marry_above { \"at\": \"flagon\", \"off\": [1.4, 2.4] }: on another line\'s mark", "kind_mule { \"at\": \"granary\", \"off\": [-2.7, -0.7], \"prop\": \"mule_stand\", \"prompt\": \"Look at the mule\", \"title\": \"It Likes {a}\", \"look\": \"{a}\\\'s own mule. It looks you over as if you owed it money. There is one carrot by its feet, half eaten. The other half is in the shape of {a}
PASS WM5 0 SCRIPT ERROR  [[]]
WISH MARKS: 5 checks, 1 failed
```

**test_we_house_e2e** @ 070e4a28 (rc=1, 215 s)
```
FAIL WH1 his house, and how good he is  [Fisher folk. I had blisters from the oar before I had teeth to complain with. Put me in a boat and I'll row you there yet. It comes easily. It didn't always, mind.]
FAIL WH3 one lesson a day  ["You've learned enough for one day. I never thought I'd say that to anybody."]
```

**test_wave9_wilderness_sites** @ 070e4a28 (rc=-9, 550 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```

**test_wave8_valley_encounters** @ 070e4a28 (rc=-9, 554 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```

**test_wave7_valley_stations** @ 070e4a28 (rc=-9, 556 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```

**test_war_stay** @ 070e4a28 (rc=1, 1431 s)
```
FAIL [STAY] MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle  (prompt '', from (inf, inf, inf), state '', The Sunken Flagon /  / Leave /  / The rooms are made up for the night and let from 18:00. It is 10:12. You can sit in the common room, or wait anywhere with the rest key. / Time / 10:12 / Your purse / 3997 /  /  / 1. Sit an hour in the common room / 2. Sit in  | told ["declared@391", "envoys@480", "pledge@480", "answered@480", "marched@480", "warning@480", "battle@600"], word { "text": "News of the battle: the host of the Empire of Caelenwyn beat the Re
FAIL [STAY] MESSENGER: heard once; then the board has it  ([])
FAIL [STAY] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state 'here', pending ["terms"])
FAIL [STAY] ONE AT A TIME: the envoy waits until the runner is heard and gone, and brings the terms  (card '')
FAIL [STAY] Fight on: the war goes on
FAIL [STAY] the map table's decrees page offers the terms too  (["wait_hour", "wait_beds", "wait_dusk", "house", "leave"])
FAIL [STAY] peace made at the table; the treasury moved by its terms  (treasury 54300 -> 54300 (-))
```

**test_war_preset_old** @ 070e4a28 (rc=1, 562 s)
```
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 72 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
FAIL [OLD] the terms it has earned are on a card  ( ["chest_put_money", "chest_take_money", "chest_back"])
FAIL [OLD] a click ends the war at the price the count gives  ( treasury 1666 -> 1666)
```

**test_w_road_post_pays** @ 070e4a28 (rc=1, 231 s)
```
  [FAIL] [RPp] planted: the home knows nothing of its neighbours  -- [{ "clear": 44.7, "best": 252, "days": [252, 29, 112, 38, 32, 0, 106, 99, -8, -23] }, "cured", { "clear": 26.4, "best": 109, "days": [79, 109, 10, 53, 30, 20, 52, 56, 24, 21] }]
```

**test_wish_marks -- find (prints_sound_places)** @ 070e4a28 (rc=1, 295 s)
```
FAIL WM2 24 things, each named by the HUD and read with E  [["wide_loom.own: HUD \'[@interact] Read the plate\' card \'\' row { \"line\": \"wish_own_wide_loom\", \"ending\": \"own\", \"at\": \"green\", \"off\": [-2.3, -2.3], \"prop\": \"loom\", \"of\": \"Vela\", \"prompt\": \"Look at the loom\", \"title\": \"Wide Enough for a Sail\", \"look\": \"Vela\\\'s new loom, out here for the light, and because it won\\\'t go through the door. You could weave a sail on it. So far it is a very wide scarf.\", \"pos\": (-5.3, 0.0, -5.3) }"]]
PASS WM5 0 SCRIPT ERROR  [[]]
WISH MARKS: 5 checks, 1 failed
```

test_wish_marks -- find (prints_sound_places) @ 070e4a28, lines asked for:
```
OFF {"captains_post":[1.4,2.4],"far_field":[2.8,0.0],"kind_mule":[-0.7,-2.7],"marry_above":[-2.8,0.0],"next_harvest":[-2.4,1.4],"second_wagon":[-2.7,-0.7],"sick_hall":[-0.7,-2.7],"temple_bell":[1.4,2.4],"watch_men":[-2.0,2.0],"wide_loom":[-2.3,-2.3]}
PASS WM1 10 places, all on open ground  [[]]
```

**test_wave9_wilderness_sites_gt9 (probe_what_E_finds)** @ 070e4a28 (rc=3, 134 s)
```
  [FAIL] W9-06 Existing Wave 5 Waystones, Wave 7 Stations & Wave 8A Road Encounters `[E]` interact 100% intact
```

test_wave9_wilderness_sites_gt9 (probe_what_E_finds) @ 070e4a28, lines asked for:
```
GT9 after E, station: modal true prompt '[@interact] Use Sparring Ring' card false station true road false site false ctrl false talk false hour 15.0 at (-7.46875, 3.250195, -1.96875)
GT9 after E, waystone: modal false prompt '[@interact] Inspect Guild Hall Post' card false station false road false site false ctrl true talk false hour 15.0 at (-2.96875, 3.250195, -1.84375)
GT9 after E, caravan: modal false prompt '[@interact] Speak with Salt Caravan' card false station false road false site false ctrl true talk false hour 15.0 at (16.78125, 3.250195, -0.64375)
  [FAIL] W9-06 Existing Wave 5 Waystones, Wave 7 Stations & Wave 8A Road Encounters `[E]` interact 100% intact
GT9 after E, glade: modal false prompt '[@interact] Inspect Herbalist Glade' card false station false road false site false ctrl true talk false hour 15.0 at (-0.21875, 3.35, -18.56875)
GT9 again E, glade: modal true prompt '[@interact] Inspect Herbalist Glade' card false station false road false site true ctrl false talk false hour 15.0 at (-0.21875, 3.250195, -18.56875)
GT9 again E, glade: modal true prompt '[@interact] Inspect Herbalist Glade' card false station false road false site true ctrl false talk false hour 15.0 at (-0.21875, 3.250195, -18.56875)
GT9 again E, glade: modal true prompt '[@interact] Inspect Herbalist Glade' card false station false road false site true ctrl false talk false hour 15.0 at (-0.21875, 3.250195, -18.56875)
GT9 again E, glade: modal true prompt '[@interact] Inspect Herbalist Glade' card false station false road false site true ctrl false talk false hour 15.0 at (-0.21875, 3.250195, -18.56875)
```

**test_war_preset_old_gt9 (waits_three_times_as_long)** @ 070e4a28 (rc=1, 777 s)
```
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 72 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
FAIL [OLD] the terms it has earned are on a card  ( ["chest_put_money", "chest_take_money", "chest_back"])
FAIL [OLD] a click ends the war at the price the count gives  ( treasury 1666 -> 1666)
```

test_war_preset_old_gt9 (waits_three_times_as_long) @ 070e4a28, lines asked for:
```
-- OLD
PASS [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Toruford, under Frey of Galiaric / 18 towns, 6,620 people, 907 in the treasury. / 2 neighbours outweigh you. The strongest, the Kingdom of Caelunias, can call out 415 men to your 130. If war comes, be ready to pay or give up land. / It is at war with the Duchy of Rosarfell.)
GT9 terms 0 s: terms at (-35.07218, 2.122728, 24.56261), 72.1 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 12 s: terms at (-30.43972, 2.377132, 25.29181), 67.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 26 s: terms at (-29.64945, 2.423348, 25.4162), 66.6 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 39 s: terms at (-28.49945, 2.475652, 25.59723), 65.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 54 s: terms at (-27.73084, 2.503117, 25.71822), 64.6 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 68 s: terms at (-26.75442, 2.510684, 25.87192), 63.6 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 83 s: terms at (-25.78062, 2.526912, 26.02521), 62.7 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 94 s: terms at (-24.84199, 2.585733, 26.17296), 61.7 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 107 s: terms at (-23.83709, 2.640364, 26.33114), 60.7 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 121 s: terms at (-22.80046, 2.691061, 26.49431), 59.6 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 136 s: terms at (-21.96564, 2.73388, 26.62572), 58.8 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 147 s: terms at (-21.24913, 2.738105, 26.73851), 58.1 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 159 s: terms at (-20.52844, 2.744265, 26.85195), 57.3 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 170 s: terms at (-19.83696, 2.75, 26.9608), 56.6 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 181 s: terms at (-19.11255, 2.75, 27.07483), 55.9 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 192 s: terms at (-18.19059, 2.75, 27.21995), 55.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 206 s: terms at (-17.17255, 2.75, 27.3802), 53.9 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 219 s: terms at (-16.27839, 2.75, 27.52096), 53.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 232 s: terms at (-15.0723, 2.75, 27.71081), 51.8 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 246 s: terms at (-14.23923, 3.0, 27.84194), 51.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 261 s: terms at (-13.22959, 3.0, 28.00087), 50.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 271 s: terms at (-12.4969, 3.0, 28.1162), 49.2 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 283 s: terms at (-11.37451, 3.0, 28.29288), 48.1 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 296 s: terms at (-10.28789, 3.0, 28.46393), 47.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 309 s: terms at (-9.267121, 3.0, 28.62461), 46.0 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 321 s: terms at (-8.471767, 2.974549, 28.74981), 45.2 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 333 s: terms at (-7.456089, 3.0, 28.90969), 44.1 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 346 s: terms at (-6.422602, 2.955256, 29.07237), 43.1 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 357 s: terms at (-5.763616, 2.946597, 29.1761), 42.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 72 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
PASS [OLD] the war is told once with its age and its battles, and no battle is told as news  ([{ "t": 52122600, "slot": 0, "kind": "war_old", "text": "The war of the Duchy of Toruford with the Duchy of Rosarfell is 256 days old: 8 battles won, 0 lost. Our host in the field is 44 men strong, theirs 0." }] | [])
FAIL [OLD] the terms it has earned are on a card  ( ["chest_put_money", "chest_take_money", "chest_back"])
FAIL [OLD] a click ends the war at the price the count gives  ( treasury 1666 -> 1666)
```

**test_war_preset_old_gt9u (what_eats_the_frame_20_s_later)** @ 070e4a28 (rc=3, 464 s)
```
... last lines:
GT9 0.9 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.9 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 0.4 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 0.3 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 0.2 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/ValleyFamily (res://scenes/valley/n/valley_family.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyMounts (res://scenes/valley/valley_mounts.gd)
GT9 0.1 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlaceBodies (res://world/pois/bodies/poi_body_stand.gd)
GT9 0.1 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/FlagonDoor (res://scenes/valley/flagon_door.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/TaskCard (res://ui/hud/task_card.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/PerfTelemetryHud (res://polish/perf_telemetry_hud.gd)
GT9 timed 146 functions
```

test_war_preset_old_gt9u (what_eats_the_frame_20_s_later) @ 070e4a28, lines asked for:
```
GT9 terms 0 s: terms at (-34.2644, 2.189863, 24.63168), 71.2 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 10 s: terms at (-30.45337, 2.37738, 25.23547), 67.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 6 frames and 19 physics ticks in 10.17 s; monitors process 4.862 physics 0.006 nav 0.000 nodes 7967
GT9 6 frames and 21 physics ticks in 10.00 s; monitors process 4.753 physics 0.004 nav 0.000 nodes 7986
GT9 11.2 ms _process /root/RealmLauncher/WorldHost/LivingValley (res://scenes/valley/living_valley.gd)
GT9 3.9 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyHUD (res://scenes/valley/valley_hud.gd)
GT9 1.3 ms _process mLauncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/RegionPager (res://world/region/region_pager.gd)
GT9 1.1 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 0.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.6 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.4 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 0.2 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/ValleyFamily (res://scenes/valley/n/valley_family.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyMounts (res://scenes/valley/valley_mounts.gd)
GT9 0.1 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/FlagonDoor (res://scenes/valley/flagon_door.gd)
GT9 0.1 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlaceBodies (res://world/pois/bodies/poi_body_stand.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/TaskCard (res://ui/hud/task_card.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/PerfTelemetryHud (res://polish/perf_telemetry_hud.gd)
GT9 timed 146 functions
GT9 6 frames and 20 physics ticks in 10.65 s; monitors process 6.079 physics 0.004 nav 0.000 nodes 8005
GT9 6 frames and 17 physics ticks in 4.20 s; monitors process 4.014 physics 0.003 nav 0.000 nodes 8030
GT9 10.3 ms _process /root/RealmLauncher/WorldHost/LivingValley (res://scenes/valley/living_valley.gd)
GT9 2.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyHUD (res://scenes/valley/valley_hud.gd)
GT9 2.1 ms _process mLauncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/RegionPager (res://world/region/region_pager.gd)
GT9 0.9 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.9 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 0.4 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 0.3 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 0.2 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/ValleyFamily (res://scenes/valley/n/valley_family.gd)
GT9 0.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyMounts (res://scenes/valley/valley_mounts.gd)
GT9 0.1 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlaceBodies (res://world/pois/bodies/poi_body_stand.gd)
GT9 0.1 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/FlagonDoor (res://scenes/valley/flagon_door.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/TaskCard (res://ui/hud/task_card.gd)
GT9 0.1 ms _process mLauncher/WorldHost/LivingValley/WorldHudOrchestrator/PerfTelemetryHud (res://polish/perf_telemetry_hud.gd)
GT9 timed 146 functions
```

**test_war_preset_old_gt9v (the_same_with_a_step_of_1.7_s)** @ 070e4a28 (rc=3, 455 s)
```
... last lines:
GT9 4.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 2.6 ms _process mLauncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/RegionPager (res://world/region/region_pager.gd)
GT9 1.6 ms _process Host/LivingValley/@Node3D@752/ValleyTerrain/VoxelOverworld/BuiltWaters (res://world/water/built_waters.gd)
GT9 1.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLordWorks (res://scenes/valley/valley_lord_works.gd)
GT9 1.0 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 0.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyWeRoads (res://scenes/valley/we/valley_we_roads.gd)
GT9 0.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.6 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLand (res://scenes/valley/n/valley_land.gd)
GT9 0.4 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 timed 145 functions
GT9 tweens 0
```

test_war_preset_old_gt9v (the_same_with_a_step_of_1.7_s) @ 070e4a28, lines asked for:
```
GT9 terms 0 s: terms at (-35.38453, 2.096945, 24.46834), 72.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 11 s: terms at (-30.61056, 2.365773, 25.22353), 67.5 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 delta 0.07 physics delta 0.017 time scale 1.00
GT9 6 frames and 14 physics ticks in 4.02 s; monitors process 3.873 physics 0.003 nav 0.000 nodes 8089
GT9 6 frames and 22 physics ticks in 8.10 s; monitors process 3.948 physics 0.003 nav 0.000 nodes 8105
GT9 2562.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyTalk (res://scenes/valley/valley_talk.gd)
GT9 1536.3 ms _process /root/RealmLauncher/WorldHost/LivingValley/SettlementTalk (res://world/settlement/settlement_talk.gd)
GT9 74.5 ms _process /root/RealmLauncher/WorldHost/LivingValley (res://scenes/valley/living_valley.gd)
GT9 5.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyHUD (res://scenes/valley/valley_hud.gd)
GT9 3.3 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 1.9 ms _process mLauncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/RegionPager (res://world/region/region_pager.gd)
GT9 1.1 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 1.0 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLordWorks (res://scenes/valley/valley_lord_works.gd)
GT9 1.0 ms _process Host/LivingValley/@Node3D@752/ValleyTerrain/VoxelOverworld/BuiltWaters (res://world/water/built_waters.gd)
GT9 0.9 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.7 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyWeRoads (res://scenes/valley/we/valley_we_roads.gd)
GT9 0.6 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 0.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLand (res://scenes/valley/n/valley_land.gd)
GT9 0.4 ms _process uncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/VoxelOverworld (res://world/grammar/voxel_overworld.gd)
GT9 timed 146 functions
GT9 tweens 0
GT9 delta 0.05 physics delta 0.017 time scale 1.00
GT9 6 frames and 23 physics ticks in 8.39 s; monitors process 4.090 physics 0.003 nav 0.000 nodes 8148
GT9 6 frames and 16 physics ticks in 4.11 s; monitors process 3.955 physics 0.003 nav 0.000 nodes 8207
GT9 2359.3 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyTalk (res://scenes/valley/valley_talk.gd)
GT9 1550.9 ms _process /root/RealmLauncher/WorldHost/LivingValley/SettlementTalk (res://world/settlement/settlement_talk.gd)
GT9 124.0 ms _process /root/RealmLauncher/WorldHost/LivingValley (res://scenes/valley/living_valley.gd)
GT9 5.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyHUD (res://scenes/valley/valley_hud.gd)
GT9 4.2 ms _process /root/RealmLauncher/WorldHost/LivingValley/RealmArrivals (res://world/realm/realm_arrivals_view.gd)
GT9 2.6 ms _process mLauncher/WorldHost/LivingValley/@Node3D@752/ValleyTerrain/RegionPager (res://world/region/region_pager.gd)
GT9 1.6 ms _process Host/LivingValley/@Node3D@752/ValleyTerrain/VoxelOverworld/BuiltWaters (res://world/water/built_waters.gd)
GT9 1.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLordWorks (res://scenes/valley/valley_lord_works.gd)
GT9 1.0 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/@Node3D@752/Actor1001 (res://actors/player/rig_actor.gd)
GT9 0.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyWeRoads (res://scenes/valley/we/valley_we_roads.gd)
GT9 0.8 ms _process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.6 ms _physics_process /root/RealmLauncher/WorldHost/LivingValley/PlayerController0 (res://actors/player/player_controller.gd)
GT9 0.5 ms _process /root/RealmLauncher/WorldHost/LivingValley/ValleyLand (res://scenes/valley/n/valley_land.gd)
GT9 0.4 ms _process her/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar (res://ui/notice_toast_bar.gd)
GT9 timed 145 functions
GT9 tweens 0
```

**test_war_preset_old_gt9w (which_question_is_slow)** @ 070e4a28 (rc=3, 405 s)
```
... last lines:
   villains:patrol:v1                           life         at (46,-5)  [@interact] Face the ruler's patrol
   ways_down:lamp                               life         at (-19,4)  [@interact] Speak with Ede Vorrel
   ways_down:map                                life         at (19,-12)  [@interact] Speak with Halka Brume
   wayside:o:east_caravan_highroad:90:trace     life         at (90,1)  [@interact] Look at the burned camp
   wayside:v:deepwood_glade_trail#0:camp        life         at (37,92)  [@interact] Rest at the camp
PASS [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Toruford, under Frey of Galiaric / 18 towns, 6,620 people, 907 in the treasury. / 2 neighbours outweigh you. The strongest, the Kingdom of Caelunias, can call out 415 men to your 130. If war comes, be ready to pay or give up land. / It is at war with the Duchy of Rosarfell.)
GT9 terms 0 s: terms at (-35.27283, 2.106225, 24.47908), 72.3 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 12 s: terms at (-30.51939, 2.372482, 25.23159), 67.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 res://scenes/valley/valley_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1559.5 ms
GT9 res://world/settlement/settlement_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1536.3 ms
GT9 res://scenes/valley/valley_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1647.1 ms
GT9 res://world/settlement/settlement_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1541.7 ms
```

test_war_preset_old_gt9w (which_question_is_slow) @ 070e4a28, lines asked for:
```
GT9 terms 0 s: terms at (-35.27283, 2.106225, 24.47908), 72.3 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 12 s: terms at (-30.51939, 2.372482, 25.23159), 67.4 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 res://scenes/valley/valley_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1559.5 ms
GT9 res://world/settlement/settlement_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1536.3 ms
GT9 res://scenes/valley/valley_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1647.1 ms
GT9 res://world/settlement/settlement_talk.gd: scenes <RefCounted#-9223370172201425517>, first_keys ["own_life_caller", "wilkin"] in 1541.7 ms
```

**test_war_preset_old_gt9x (which_part_of_the_speech)** @ 070e4a28 (rc=3, 441 s)
```
... last lines:
GT9   first_words of own_life_caller 794.1 ms
GT9   first_words of wilkin 0.5 ms
GT9   4.9 ms talk_fact matter_open = true
GT9   4.7 ms talk_fact no_matter = false
GT9   124.7 ms talk_fact stands = The treasury of the Duchy of Toruford stands at 1666, and your own purse at 4000 coppers. 
GT9   117.9 ms talk_fact standing = Nobody's spoken against you.
GT9   120.0 ms talk_fact pressing = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   120.6 ms talk_fact said_1 = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   5.7 ms talk_fact matter = Carts are missing, my liege, and it's your road they're missing from. Two wagons of grain,
GT9   122.1 ms talk_fact money = The treasury of the Duchy of Toruford stands at 1666. Nobody who says more has counted. Th
GT9   121.0 ms talk_fact home = Orchard End stands, and is yours. 18 coppers a week, and worth it while the roof holds. Br
GT9   128.9 ms talk_fact people = Ansel was up before you. Brana of Fenaemund will follow Frey of Galiaric, they say. It doe
```

test_war_preset_old_gt9x (which_part_of_the_speech) @ 070e4a28, lines asked for:
```
GT9 terms 0 s: terms at (-34.93863, 2.13393, 24.53452), 71.9 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 terms 11 s: terms at (-30.85761, 2.347982, 25.1804), 67.8 m off, state coming, prompt '', he at (36.45162, 2.442071, 33.25267)
GT9 old war first_keys ["own_life_caller", "wilkin"] in 1704.2 ms
GT9 old war first_keys ["own_life_caller", "wilkin"] in 1554.1 ms
GT9   first_words of own_life_caller 747.0 ms
GT9   first_words of wilkin 0.6 ms
GT9   4.7 ms talk_fact matter_open = true
GT9   4.7 ms talk_fact no_matter = false
GT9   124.8 ms talk_fact stands = The treasury of the Duchy of Toruford stands at 1666, and your own purse at 4000 coppers. 
GT9   113.8 ms talk_fact standing = Nobody's spoken against you.
GT9   118.7 ms talk_fact pressing = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   115.4 ms talk_fact said_1 = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   5.3 ms talk_fact matter = Carts are missing, my liege, and it's your road they're missing from. Two wagons of grain,
GT9   113.1 ms talk_fact money = The treasury of the Duchy of Toruford stands at 1666. Nobody who says more has counted. Th
GT9   118.0 ms talk_fact home = Orchard End stands, and is yours. 18 coppers a week, and worth it while the roof holds. Br
GT9   121.4 ms talk_fact people = Ansel was up before you. Brana of Fenaemund will follow Frey of Galiaric, they say. It doe
GT9 old war first_keys ["own_life_caller", "wilkin"] in 1689.5 ms
GT9 old war first_keys ["own_life_caller", "wilkin"] in 1592.6 ms
GT9   first_words of own_life_caller 794.1 ms
GT9   first_words of wilkin 0.5 ms
GT9   4.9 ms talk_fact matter_open = true
GT9   4.7 ms talk_fact no_matter = false
GT9   124.7 ms talk_fact stands = The treasury of the Duchy of Toruford stands at 1666, and your own purse at 4000 coppers. 
GT9   117.9 ms talk_fact standing = Nobody's spoken against you.
GT9   120.0 ms talk_fact pressing = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   120.6 ms talk_fact said_1 = the Duchy of Rosarfell hasn't tired of the war overnight, and neither have we. 256 days.
GT9   5.7 ms talk_fact matter = Carts are missing, my liege, and it's your road they're missing from. Two wagons of grain,
GT9   122.1 ms talk_fact money = The treasury of the Duchy of Toruford stands at 1666. Nobody who says more has counted. Th
GT9   121.0 ms talk_fact home = Orchard End stands, and is yours. 18 coppers a week, and worth it while the roof holds. Br
GT9   128.9 ms talk_fact people = Ansel was up before you. Brana of Fenaemund will follow Frey of Galiaric, they say. It doe
```

test_own_life_cost_gt9 (an_ordinary_life_taken_over) @ 070e4a28, lines asked for:
```
GT9 servant 11: 185 frames in 8.0 s, life told
GT9 servant 11: 347 frames in 8.0 s, life told
GT9 servant 11: 372 frames in 8.0 s, life told
GT9 servant seed 11 first_keys ["wilkin"] in 15.2 ms
GT9 servant seed 11 first_keys ["wilkin"] in 15.2 ms
GT9   first_words of wilkin 0.6 ms
GT9   2.0 ms talk_fact matter_open = true
GT9   35.2 ms talk_fact stands = You've 400 coppers put by, and an iron halberd, a linen gambeson and an iron helm. The res
GT9   35.5 ms talk_fact standing = Nobody's complained.
GT9   35.3 ms talk_fact pressing = 
GT9   39.3 ms talk_fact said_1 = They still talk of it at the well. A caravan of Pellaemund bound for Belunford is held up 
GT9   34.8 ms talk_fact money = You've 400 coppers put by. I'd not say that loudly in here. You owe nobody. Keep it so, th
GT9   35.7 ms talk_fact home = You've an iron halberd, a linen gambeson and an iron helm to your name, and all of it soun
GT9   30.8 ms talk_fact people = Odo was up before you. Nobody's complained. From here that's praise.
GT9 servant 23: 201 frames in 8.0 s, life told
GT9 servant 23: 345 frames in 8.0 s, life told
GT9 servant 23: 364 frames in 8.0 s, life told
GT9 servant seed 23 first_keys ["wilkin"] in 7.6 ms
GT9 servant seed 23 first_keys ["wilkin"] in 7.1 ms
GT9   first_words of wilkin 0.3 ms
GT9   25.4 ms talk_fact stands = You've 400 coppers put by, and an iron spear, a yew crossbow and a linen gambeson. The res
GT9   20.9 ms talk_fact standing = Nobody's complained.
GT9   23.7 ms talk_fact pressing = 
GT9   24.0 ms talk_fact said_1 = They still talk of it at the well. A caravan of Belarmere bound for Belarmere is held up n
GT9   24.6 ms talk_fact money = You've 400 coppers put by. I'd not say that loudly in here. You owe nobody. Keep it so, th
GT9   23.2 ms talk_fact home = You've an iron spear, a yew crossbow and a linen gambeson to your name, and all of it soun
GT9   22.8 ms talk_fact people = Nobody's complained. From here that's praise.
GT9 ruler 11: 121 frames in 8.0 s, life due
GT9 ruler 11: 18 frames in 8.3 s, life due
GT9 ruler 11: 221 frames in 8.0 s, life told
GT9 ruler seed 11 first_keys ["wilkin"] in 15.3 ms
GT9 ruler seed 11 first_keys ["wilkin"] in 14.9 ms
GT9   first_words of wilkin 0.2 ms
GT9   94.6 ms talk_fact stands = The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. 
GT9   115.8 ms talk_fact standing = The sworn of the Empire of Osuric speak well of you, when they think nobody carries it.
GT9   87.5 ms talk_fact pressing = 
GT9   91.0 ms talk_fact said_1 = Here is how it stands. Fire breaks out in Pellaemund. Don't ask me for a reason. I've look
GT9   2.9 ms talk_fact matter = The square has one thing in its mouth this morning, my liege. It is nailed over the plate 
GT9   91.0 ms talk_fact money = The treasury of the Empire of Osuric stands at 52476. Nobody who says more has counted. Th
GT9   86.4 ms talk_fact home = Orchard End is yours and it's dry. It eats 18 coppers a week. Bramble is at Harrow's Stabl
GT9   87.3 ms talk_fact people = The sworn of the Empire of Osuric speak well of you, when they think nobody carries it. Pe
GT9 ruler 23: 113 frames in 8.4 s, life due
GT9 ruler 23: 17 frames in 9.7 s, life due
GT9 ruler 23: 270 frames in 8.0 s, life told
GT9 ruler seed 23 first_keys ["wilkin"] in 20.7 ms
GT9 ruler seed 23 first_keys ["wilkin"] in 14.6 ms
GT9   first_words of wilkin 0.3 ms
GT9   2.4 ms talk_fact matter_open = true
GT9   2.4 ms talk_fact no_matter = false
GT9   120.5 ms talk_fact stands = The treasury of the Duchy of Ithuric stands at 3191, and your own purse at 4000 coppers. O
GT9   121.5 ms talk_fact standing = The sworn of the Duchy of Ithuric speak well of you, when they think nobody carries it.
GT9   115.3 ms talk_fact pressing = 
GT9   115.6 ms talk_fact said_1 = A caravan of Bramifell bound for Bramifell is held up near Bramifell by the weather: 2 day
GT9   3.8 ms talk_fact matter = The square has one thing in its mouth this morning, my liege. The town's file wants a nint
GT9   109.9 ms talk_fact money = The treasury of the Duchy of Ithuric stands at 3191. Nobody who says more has counted. The
GT9   100.7 ms talk_fact home = Orchard End is yours and it's dry. It eats 18 coppers a week. Bramble is at Harrow's Stabl
GT9   97.2 ms talk_fact people = Katla was up before you. The sworn of the Duchy of Ithuric speak well of you, when they th
```

test_own_life_cost_gt9 (WITH_THE_CURE) @ 070e4a28, lines asked for:
```
GT9 servant 11: 140 frames in 8.0 s, life told
GT9 servant 11: 157 frames in 8.0 s, life told
GT9 servant 11: 164 frames in 8.0 s, life told
GT9 servant seed 11 first_keys ["wilkin"] in 7.1 ms
GT9 servant seed 11 first_keys ["wilkin"] in 6.5 ms
GT9   first_words of wilkin 0.3 ms
GT9   23.6 ms talk_fact stands = You've 400 coppers put by, and an iron halberd, a linen gambeson and an iron helm. The res
GT9   20.7 ms talk_fact standing = Nobody's complained.
GT9   21.2 ms talk_fact pressing = 
GT9   21.1 ms talk_fact said_1 = They still talk of it at the well. A caravan of Pellaemund bound for Belunford is held up 
GT9   22.3 ms talk_fact money = You've 400 coppers put by. I'd not say that loudly in here. You owe nobody. Keep it so, th
GT9   21.7 ms talk_fact home = You've an iron halberd, a linen gambeson and an iron helm to your name, and all of it soun
GT9   23.0 ms talk_fact people = Odo was up before you. Nobody's complained. From here that's praise.
GT9 servant 23: 222 frames in 8.0 s, life told
GT9 servant 23: 335 frames in 8.0 s, life told
GT9 servant 23: 354 frames in 8.0 s, life told
GT9 servant seed 23 first_keys ["wilkin"] in 8.2 ms
GT9 servant seed 23 first_keys ["wilkin"] in 7.3 ms
GT9   first_words of wilkin 0.2 ms
GT9   21.6 ms talk_fact stands = You've 400 coppers put by, and an iron spear, a yew crossbow and a linen gambeson. The res
GT9   23.6 ms talk_fact standing = Nobody's complained.
GT9   24.9 ms talk_fact pressing = 
GT9   25.6 ms talk_fact said_1 = They still talk of it at the well. A caravan of Belarmere bound for Belarmere is held up n
GT9   24.4 ms talk_fact money = You've 400 coppers put by. I'd not say that loudly in here. You owe nobody. Keep it so, th
GT9   24.9 ms talk_fact home = You've an iron spear, a yew crossbow and a linen gambeson to your name, and all of it soun
GT9   24.9 ms talk_fact people = Nobody's complained. From here that's praise.
GT9 ruler 11: 168 frames in 8.0 s, life told
GT9 ruler 11: 283 frames in 8.0 s, life told
GT9 ruler 11: 317 frames in 8.0 s, life told
GT9 ruler seed 11 first_keys ["wilkin"] in 13.1 ms
GT9 ruler seed 11 first_keys ["wilkin"] in 12.4 ms
GT9   first_words of wilkin 0.2 ms
GT9   2.0 ms talk_fact matter_open = true
GT9   105.9 ms talk_fact stands = The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. 
GT9   102.4 ms talk_fact standing = The sworn of the Empire of Osuric speak well of you, when they think nobody carries it.
GT9   106.8 ms talk_fact pressing = 
GT9   102.6 ms talk_fact said_1 = Here is how it stands. Fire breaks out in Pellaemund. Don't ask me for a reason. I've look
GT9   3.0 ms talk_fact matter = The square has one thing in its mouth this morning, my liege. It is nailed over the plate 
GT9   102.3 ms talk_fact money = The treasury of the Empire of Osuric stands at 52476. Nobody who says more has counted. Th
GT9   113.7 ms talk_fact home = Orchard End is yours and it's dry. It eats 18 coppers a week. Bramble is at Harrow's Stabl
GT9   88.8 ms talk_fact people = The sworn of the Empire of Osuric speak well of you, when they think nobody carries it. Pe
GT9 ruler 23: 164 frames in 8.0 s, life told
GT9 ruler 23: 272 frames in 8.0 s, life told
GT9 ruler 23: 293 frames in 8.0 s, life told
GT9 ruler seed 23 first_keys ["wilkin"] in 20.1 ms
GT9 ruler seed 23 first_keys ["wilkin"] in 18.3 ms
GT9   first_words of wilkin 0.4 ms
GT9   3.2 ms talk_fact matter_open = true
GT9   3.0 ms talk_fact no_matter = false
GT9   111.8 ms talk_fact stands = The treasury of the Duchy of Ithuric stands at 3191, and your own purse at 4000 coppers. O
GT9   111.9 ms talk_fact standing = The sworn of the Duchy of Ithuric speak well of you, when they think nobody carries it.
GT9   114.7 ms talk_fact pressing = 
GT9   112.0 ms talk_fact said_1 = A caravan of Bramifell bound for Bramifell is held up near Bramifell by the weather: 2 day
GT9   3.4 ms talk_fact matter = The square has one thing in its mouth this morning, my liege. The town's file wants a nint
GT9   94.8 ms talk_fact money = The treasury of the Duchy of Ithuric stands at 3191. Nobody who says more has counted. The
GT9   94.0 ms talk_fact home = Orchard End is yours and it's dry. It eats 18 coppers a week. Bramble is at Harrow's Stabl
GT9   94.4 ms talk_fact people = Katla was up before you. The sworn of the Duchy of Ithuric speak well of you, when they th
```

test_war_preset_old (WITH_THE_CURE) @ 070e4a28, lines asked for:
```
-- OLD
PASS [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Toruford, under Frey of Galiaric / 18 towns, 6,620 people, 907 in the treasury. / 2 neighbours outweigh you. The strongest, the Kingdom of Caelunias, can call out 415 men to your 130. If war comes, be ready to pay or give up land. / It is at war with the Duchy of Rosarfell.)
PASS [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '[@interact] Hear the envoy', set out 71 m off, alone true, opened by itself false, card 'terms', state 'here', pending [])
PASS [OLD] the war is told once with its age and its battles, and no battle is told as news  ([{ "t": 52122600, "slot": 0, "kind": "war_old", "text": "The war of the Duchy of Toruford with the Duchy of Rosarfell is 256 days old: 8 battles won, 0 lost. Our host in the field is 44 men strong, theirs 0." }] | [])
PASS [OLD] the terms it has earned are on a card  (terms ["terms_white:216172782113783856", "fight_on"])
PASS [OLD] a click ends the war at the price the count gives  (terms_white: treasury 1666 -> 1666)
```
