# RES z-next5_core
- **FINAL**, GT7, 2026-12-24 23:31 UTC. **Closed 19:47 UTC, 472 rows not run: next5 is inside claude/cloud-z-next6 c1294f9b5 (Z, INBOX 19:50 UTC); the rest runs there, RES_z-next6_core.md.** claude/cloud-z-next5 **c51d725a4** (its newest; 51f024dd1 before), the core profile, carried on by the session of 24 December (counts below are of this session; the earlier 31 green and 8 red stand in the notes). **Left out, Z runs or ran them:** region_sweep, out_of_the_water, shut_leaf, home_land, we_ice_e2e, we_roads_e2e, fix_companions, foes_come, every_foe_hurts, w_travel_live, z_first_hour, first_evening, rumours_journey, crime_seen, fix_crime, z_audit2, war_campaign_journey. Known: test_data_packs is red until the lead's bake.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **49 green, 11 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 25 suites.

**Notes**
- `test_z_audit2`, red on 09fcc1d0a, is mended on 51f024dd1 and green at Z's.
- `test_war_campaign_journey` (Z runs it now): on 09fcc1d0a it was cut at 1800 s. From night 20 on **a dialogue stands open that four cancels do not close** (`is_dialogue_open`, no card), "Hear the messenger" stays on the HUD, the traveller never gets a bed and the test turns in a circle; it began while a battle was on at the inn's door. The trunk 5db69a54a, same suite, is **green in 825 s without one such line: new on next5** (a fault of the test or the game; Z has it).
- `test_first_ten_minutes` and `test_siege_host` were killed for memory the first time and are green alone.
- `test_war_preset_bound` (new, not on the trunk): the search for a seed whose card says "no war can be declared" with one neighbour gives a realm whose card offers the war all the same (The Chiefdom of Norothas; "The wars here are yours to begin"). The other BOUND checks pass, the decrees page shuts every bound neighbour with its reason: so card and decrees disagree, or no seed fits any more. `test_war_presets` whole follows, with its trunk run.
- `test_war_preset_frontier` and `test_war_preset_wide` (new, not on the trunk either), each red twice, alone in its own run and in `test_war_presets`: FRONTIER "the battle is fought and the ruler, who stayed, hears of it" ([]: no word came), CALL "the league was called by the click". `test_war_presets` has these three (with BOUND) and no other.
- `test_save_long_war` LW1: red on the trunk too; next5 is better (3.6 MB, the trunk 5.8 MB).

### Red, session of 23 December
- `test_valley_mounts` [e8bf19df] rc 1, 243 s, 0 SCRIPT ERROR, peak 3956 MB, 2 beside at start
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 104.3 us, idle 5.1 us, live average 135.2 us
- `test_valley_mounts` [51f024dd] rc 0, 212 s, 0 SCRIPT ERROR, peak 3966 MB, alone **green this time**
- `test_valley_mounts` [51f024dd] rc 0, 216 s, 0 SCRIPT ERROR, peak 4159 MB, alone **green this time**
- `test_valley_mounts` [51f024dd] rc 0, 210 s, 0 SCRIPT ERROR, peak 3927 MB, alone **green this time**
    - claude/one 5db69a54a (the trunk it stands on): green 209 s; RED too (rc 1): [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 146.3 us, idle 8.1 us, live average 140.1 us 178 s; green 180 s; green 174 s; green 180 s
- `test_z_audit2` [09fcc1d0] rc 1, 451 s, 0 SCRIPT ERROR, peak 4804 MB, 0 beside at start
    - FAIL ZA1 the journey begins at 15:00, the stalls kept, the court sitting  [15:00, 2 of 5 stalls, court '']
    - FAIL ZB1 the waystone offers no trip and says why  [{ "title": "Bridge-warden Edwin", "body": "\"Hold there.\" Bridge-warden Edwin stands in your way. \"By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?\"", "notice": ": ", "choices": [{ "id": "pay", "text": "Pay 4 copper", "on": true, "hint": "Your purse holds 225 copper" }, { "id": "refuse", "text": "Re
    - FAIL ZB1 reading it gives one short line, no list of names  ['' | '"Hold there." Bridge-warden Edwin stands in your way. "By the Bridge Penny of the Empire of Osuric, 4 copper to cross. Hard: Fulk says a road is not a gift. Do you pay?"']
    - claude/one 5db69a54a (the trunk it stands on): green 233 s
- `test_war_campaign_journey` [09fcc1d0] rc 124 (guard: cut for time), 1801 s, 0 SCRIPT ERROR, peak 3924 MB, 1 beside at start
    - no FAIL line; last lines:
    -   the inn did not ask: player (-23.0, 3.000195, -16.8125), door (-23.0, 3.0625, -18.8125), open: is_dialogue_open, battle false
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    -   STILL OPEN after four cancels: is_dialogue_open; card [] 
    - claude/one 5db69a54a (the trunk it stands on): green 825 s
- `test_war_preset_bound` [09fcc1d0] rc 1, 233 s, 0 SCRIPT ERROR, peak 3512 MB, 2 beside at start
    - FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Chiefdom of Norothas, under Katla of Lorarbrook / 12 towns, 8,518 people, 278,819 in the treasury. / Your strongest neighbour, the Kingdom of Varenmar, can call out 120 men to your 212. The wars here are yours to begin, and yours to pay for.)
    - claude/one 5db69a54a (the trunk it stands on): does not exist there 0 s
- `test_war_preset_frontier` [51f024dd] rc 1, 205 s, 0 SCRIPT ERROR, peak 3587 MB, 2 beside at start
    - FAIL [FRONTIER] the battle is fought and the ruler, who stayed, hears of it  ([])
    - claude/one 5db69a54a (the trunk it stands on): does not exist there 0 s
- `test_war_presets` [09fcc1d0] rc 1, 1306 s, 0 SCRIPT ERROR, peak 4291 MB, 2 beside at start
    - FAIL [FRONTIER] the battle is fought and the ruler, who stayed, hears of it  ([])
    - FAIL [CALL] the league was called by the click
    - FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Chiefdom of Norothas, under Katla of Lorarbrook / 12 towns, 8,518 people, 278,819 in the treasury. / Your strongest neighbour, the Kingdom of Varenmar, can call out 120 men to your 212. The wars here are yours to begin, and yours to pay for.)
    - claude/one 5db69a54a (the trunk it stands on): does not exist there 0 s
- `test_save_long_war` [51f024dd] rc 1, 157 s, 0 SCRIPT ERROR, peak 3807 MB, 2 beside at start
    - FAIL LW1 thirty days and six nights into a war: the save is 3.6 MB
    - SAVE LONG WAR: FAIL (4/5)
    - claude/one 5db69a54a (the trunk it stands on): RED too (rc 1): FAIL LW1 thirty days and six nights into a war: the save is 5.8 MB // SAVE LONG WAR: FAIL (4/5) 118 s
- `test_war_preset_wide` [51f024dd] rc 1, 484 s, 0 SCRIPT ERROR, peak 4008 MB, 2 beside at start
    - FAIL [CALL] the league was called by the click
    - claude/one 5db69a54a (the trunk it stands on): does not exist there 0 s




### Notes, session of 24 December
- `test_site_puzzles` T1 is a timing (90.9 s of 90 with jobs beside); it runs again alone.
- `test_wild_places_journey` WJ11 and `test_wild_places_reach` WR4 are red on the trunk too; Y names both as faults of the tests, mended on claude/cloud-y-join6.
- `test_sk_magic_wilds` MW3 (new, not on the trunk) runs a second time.
- `test_story_play_wild` was killed for memory (5.2 GB with two beside), no verdict; it runs again alone.
- `test_wild_places_change` and `test_wild_road_party` RP4 are red on the trunk too.
- **`test_onward_villages`: red on next5, green on the trunk (553 s).** The way out of town (VW1.a) never happens, VW8 shows Bridge-warden Edwin's card: the warden's toll stops the traveller and the test does not answer him, as in z_audit2 and w_travel_live before their mend. The log shows it: 'no waystone prompt', panel 'card:Bridge-warden Edwin' at d1 15:20 and again d4 08:06. MQ's `LJ.answer_official` (cloud-mq-next6) may serve. The SCRIPT ERROR is the test's own (line 445 reads the answer that never came).
- **`test_wayside_journey` WJ7: red on next5, green on the trunk:** resting at the camp gives 0 minutes and mends nothing. It runs a second time.

### Green, session of 23 December
| suite | commit | verdict | s |
|---|---|---|---|
| test_every_script_loads | e8bf19df0 | pass | 106 |
| test_z_opening_hour | e8bf19df0 | pass | 32 |
| test_w_feared_roads | e8bf19df0 | pass | 32 |
| test_war_march | e8bf19df0 | pass | 327 |
| test_life_law | e8bf19df0 | pass | 476 |
| test_z_belorgard_fit | e8bf19df0 | pass | 890 |
| test_first_ten_minutes | e8bf19df0 | pass | 398 |
| test_first_evening | e8bf19df0 | pass | 263 |
| test_orientation_live | e8bf19df0 | pass | 271 |
| test_siege_host | 09fcc1d0 | pass | 332 |
| test_siege_town | 09fcc1d0 | pass | 684 |
| test_siege_journey | 09fcc1d0 | pass | 954 |
| test_war_people | 09fcc1d0 | pass | 28 |
| test_war_prices | 09fcc1d0 | pass | 4 |
| test_war_lose | 09fcc1d0 | pass | 283 |
| test_war_recall | 09fcc1d0 | pass | 221 |
| test_war_stay | 09fcc1d0 | pass | 353 |
| test_war_walls | 09fcc1d0 | pass | 472 |
| test_war_preset_cities | 51f024dd | pass | 199 |
| test_war_preset_dark | 51f024dd | pass | 279 |
| test_war_preset_old | 51f024dd | pass | 247 |
| test_rumours_model | 51f024dd | pass | 2 |
| test_valley_matters | 51f024dd | pass | 187 |
| test_valley_matters_2 | 51f024dd | pass | 148 |
| test_laws_journey | 51f024dd | pass | 351 |
| test_sk_magic_law_rules | 51f024dd | pass | 32 |
| test_sk_magic_law | 51f024dd | pass | 293 |
| test_n_needs_unit | 51f024dd | pass | 28 |
| test_story_play_war | 51f024dd | pass | 921 |
| test_town_life_journey | 51f024dd | pass | 189 |
| test_n_needs_e2e | 51f024dd | pass | 178 |

## Red
- `test_site_puzzles` [c51d725a] rc 1, 135 s, 0 SCRIPT ERROR, peak 2281 MB, 2 beside at start
    - [FAIL] [T1] runtime under 90 s -- 90926 ms
    - claude/one 37ceeb025: green 123 s
- `test_sk_magic_wilds` [c51d725a] rc 1, 644 s, 0 SCRIPT ERROR, peak 3818 MB, 2 beside at start
    - FAIL MW3 rot eats its hide and weakens its arm  [wild_1044991_2: Flame 32.4 before, 26.9 after; rot 16.5, arm x0.55]
    - claude/one 37ceeb025: does not exist there 0 s
- `test_wild_places_journey` [c51d725a] rc 1, 257 s, 0 SCRIPT ERROR, peak 3728 MB, 2 beside at start
    - FAIL WJ11 at the den: scout it, drive the pack off, and the roads are quiet of it  [[] |  | ]
    - claude/one 37ceeb025: RED too (rc 1): FAIL WJ11 at the den: scout it, drive the pack off, and the roads are quiet of it  [[] |  | ] 199 s
- `test_wild_places_reach` [c51d725a] rc 1, 283 s, 0 SCRIPT ERROR, peak 3528 MB, 2 beside at start
    - FAIL WR4 the wolf den: the prompt is up where the explorer stood  [HUD '' at (120,137) 13 m from the place, d1 16:05, hp 100]
    - claude/one 37ceeb025: RED too (rc 1): FAIL WR4 the wolf den: the prompt is up where the explorer stood  [HUD '' at (120,137) 13 m from the place, d1 16:04, hp 90] // FAIL WR5 the crag camp: the prompt is up where the explorer stood  [HUD '' at (-44,169) 7 m from the place, d1 16:34, hp 90] 205 s
- `test_wild_places_change` [c51d725a] rc 1, 392 s, 0 SCRIPT ERROR, peak 3612 MB, 2 beside at start
    - FAIL WC2 deepwood_wolf_den: its card opens
    - FAIL WC3 deepwood_wolf_den: its card opens
    - FAIL WC6 a place that remembers the valley's history opens its card
    - FAIL WC8 no SCRIPT ERROR  [["renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. "]]
    - claude/one 37ceeb025: RED too (rc 1): FAIL WC2 deepwood_wolf_den: its card opens // FAIL WC3 deepwood_wolf_den: its card opens // FAIL WC6 a place that remembers the valley's history opens its card // FAIL WC8 no SCRIPT ERROR  [["renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite( 359 s
- `test_wild_road_party` [c51d725a] rc 1, 1170 s, 0 SCRIPT ERROR, peak 3744 MB, 2 beside at start
    - FAIL RP4 a walk-in is drawn and seen on the walk on  [walked 1629 m, last_draw=drawn]
    - claude/one 37ceeb025: RED too (rc 1): FAIL RP4 a walk-in is drawn and seen on the walk on  [walked 1633 m, last_draw=drawn] 1055 s
- `test_story_play_wild` [c51d725a] rc -9 (killed, memory?), 375 s, 0 SCRIPT ERROR, peak 5166 MB, 2 beside at start
    - no FAIL line; last lines:
    -   STEP 1 [d1 15:00 1564 MB] (5,16) New Journey (buttons) seed 11, way '' => the road's ask: ; answered with key 1 | goal 'Reach the door of the Sunken Flagon before full dark.' | prompt ''
    - PASS P0 New Journey by its buttons reaches the valley
    - Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
    - InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 119 ms; the rest in the background
    - InnEvening: ready in 20269 ms { &"generate": 8468, &"region": 7372, &"world_mesh": 1979, &"set": 1023, &"people": 1427, &"total": 20269 }
    -   STEP 2 [d1 15:00 2336 MB] (-23,-19) in at the Flagon's door; E on Marta; click 'Anyone need a hand?' => talk open true, row true; she says: › Anyone else? Not that one? Bette Furrow was asking too. The wheat terraces, if you want   | goal
    - claude/one 37ceeb025: still to run
- `test_wayside_journey` [c51d725a] rc 1, 664 s, 0 SCRIPT ERROR, peak 3589 MB, 2 beside at start
    - FAIL WJ7 resting at the camp: an hour passes (the sky with it) and hurts mend  [0 min, hp 40/100, sky 18.16 -> 18.16]
    - claude/one 37ceeb025: green 481 s
- `test_onward_villages` [c51d725a] rc 124 (guard: cut for time), 1801 s, 1 SCRIPT ERROR, peak 4077 MB, 2 beside at start
    - FAIL VW1.a the road brings him to another town, in its own words  [Belorgard (, rich) d1 15:20: ~]
    - FAIL VW2.a nobody of the home town stands there or is on the HUD  [met ["Orin Hartley", "Marta Quillfeather", "Maelis Pryor", "Vela Ashcombe", "Dain Holloway", "Tessa Merrow", "Wendel Marsh", "Harl Tenpenny", "Odile Vane", "Ser Aldric", "Torwald Reed", "Garren Pike", "Lyra Fenwick", "Watchman Jory Wick", "Rowan Ash", "Edyth Barrow", "Goodwife Berta Lowe", "Nell Barrow", "Kit Marsh", "waiting comp_bram", "waiting comp
    - FAIL VW3.a the town's own  is met by the road, by keys  [? at (-9223372036854775808,-9223372036854775808) d1 15:26, HUD '', body at (-42.7406, 2.268819, 1.16643)]
    - FAIL VW5 F5 and F9: the answer, the town and its people are as saved  [{ "met": false, "regard": -4, "trouble": "gone", "choice": "gone", "day": 0, "told": false, "done": 1 } | { "met": false, "regard": 0, "trouble": "", "choice": "", "day": -1, "told": true, "done": 0 }]
    - FAIL VW2.b nobody of the home town stands there or is on the HUD  [met ["[@interact] Tally, Factor Maelis Pryor\'s horse", "[@interact] Constance, Ser Aldric of Belorgard\'s horse", "[@interact] Crumb, Caravaner Tessa Merrow\'s horse"] | there: Piema van Oudwold, Anneke Wobma, Sjoukje Baustra, Lysbet Fokstra, Hidmer Hidstra, Yttke ter Rietwold | 76 prompts | 'Uloholt']
    - FAIL VW6 two towns: other people, other words  [<null> / Trijn ter Kaarwold, shared [] |  | Trijn ter Kaarwold
    - FAIL VW8 some days on the same person tells what came of it, once  [Bridge-warden Edwin
    - SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary'.
    - claude/one 37ceeb025: green 553 s
- `test_ws9_census_hamlet` [c51d725a] rc -9 (killed, memory?), 268 s, 0 SCRIPT ERROR, peak 5406 MB, 3 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - == test_ws9_census_hamlet (headless proxy; the windowed perf_budget is the gate) ==
    -   [PASS][load] res://scenes/hamlet/hamlet_demo.tscn loads
    - claude/one 37ceeb025: still to run
- `test_settlement_actors` [c51d725a] rc 1, 99 s, 0 SCRIPT ERROR, peak 2316 MB, 2 beside at start
    - FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
    - FAILED (1)
    - claude/one 37ceeb025: RED too (rc 1): FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray // FAILED (1) 50 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_we_roads_unit | c51d725a4 | pass | 34 | 2.3 | 0 |
| test_water_query_wired | c51d725a4 | pass | 36 | 2.3 | 0 |
| test_config_live_road_sims | c51d725a4 | pass | 38 | 2.3 | 0 |
| test_water | c51d725a4 | pass | 88 | 3.2 | 0 |
| test_caption_places | c51d725a4 | pass | 4 | 0.3 | 0 |
| test_hero_voice_place | c51d725a4 | pass | 36 | 2.5 | 0 |
| test_places_voice | c51d725a4 | pass | 66 | 2.3 | 0 |
| test_site_secrets | c51d725a4 | pass | 70 | 2.3 | 0 |
| test_we_settlement_sky | c51d725a4 | pass | 99 | 2.3 | yes |
| test_config_region_reach | c51d725a4 | pass | 445 | 4.0 | 0 |
| test_valley_region_on | c51d725a4 | pass | 48 | 2.2 | 0 |
| test_valley_site_draw | c51d725a4 | pass | 204 | 5.3 | 0 |
| test_site_presets | c51d725a4 | pass | 351 | 3.4 | 0 |
| test_sk_magic_places | c51d725a4 | pass | 254 | 3.4 | yes |
| test_your_place | c51d725a4 | pass | 432 | 3.9 | yes |
| test_town_home_visits | c51d725a4 | pass | 40 | 2.5 | 0 |
| test_region_defeat_wake | c51d725a4 | pass | 227 | 3.5 | yes |
| test_wild_director | c51d725a4 | pass | 34 | 2.3 | 0 |
| test_town_home_journey | c51d725a4 | pass | 237 | 3.9 | yes |
| test_road_life_model | c51d725a4 | pass | 40 | 2.5 | 0 |
| test_wild_places_data | c51d725a4 | pass | 34 | 2.5 | 0 |
| test_wild_encounters_journey | c51d725a4 | pass | 245 | 3.6 | yes |
| test_wild_nests | c51d725a4 | pass | 34 | 2.3 | 0 |
| test_road_life_journey | c51d725a4 | pass | 418 | 3.5 | yes |
| test_wild_country_encounters | c51d725a4 | pass | 402 | 3.5 | yes |
| test_wild_country_data | c51d725a4 | pass | 199 | 2.3 | 0 |
| test_wild_country_places | c51d725a4 | pass | 411 | 3.7 | yes |
| test_wild_encounter_save | c51d725a4 | pass | 978 | 4.2 | yes |
| test_wild_scenic | c51d725a4 | pass | 46 | 2.3 | 0 |
| test_wild_country_nests | c51d725a4 | pass | 479 | 3.9 | yes |
| test_onward_data | c51d725a4 | pass | 2 | 0.0 | 0 |
| test_wild_scenic_reach | c51d725a4 | pass | 340 | 3.9 | yes |
| test_onward_journey | c51d725a4 | pass | 598 | 3.9 | yes |
| test_wayside_model | c51d725a4 | pass | 2 | 0.0 | 0 |
| test_ws3_hamlet_talk_live | c51d725a4 | pass | 221 | 3.8 | yes |
| test_talk_face_hamlet | c51d725a4 | pass | 268 | 3.8 | yes |
| test_hamlet_resident_lod | c51d725a4 | pass | 298 | 5.4 | 0 |
| test_hamlet_people_names | c51d725a4 | pass | 40 | 2.4 | 0 |
| test_chronicle_sites_and_poi_events | c51d725a4 | pass | 2 | 0.0 | 0 |
| test_m_caravan_road | c51d725a4 | pass | 46 | 2.2 | 0 |
| test_region_plan | c51d725a4 | pass | 82 | 2.4 | yes |
| test_settlement_start | c51d725a4 | pass | 135 | 2.3 | 0 |
| test_settlement_people | c51d725a4 | pass | 103 | 2.3 | 0 |
| test_draw_call_count | c51d725a4 | pass | 399 | 5.9 | 0 |
| test_valley_site_dungeons_live_backend | c51d725a4 | pass | 50 | 2.3 | yes |
| test_settlement_doors | c51d725a4 | pass | 443 | 4.8 | 0 |
| test_db_site_after | c51d725a4 | pass | 54 | 2.3 | 0 |
| test_s_site_dungeon_reach | c51d725a4 | pass | 208 | 3.6 | yes |
| test_valley_site_dungeon_mount | c51d725a4 | pass | 292 | 4.0 | yes |
