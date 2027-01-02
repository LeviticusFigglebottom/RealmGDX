# Result 0102_idle_sk-after-sweep7_gt8 (FINAL, 19:50 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_keys_come_back | PASS | 0 | 238 | 0 | 0 |
| test_map_country | **FAIL** | 1 | 376 | 0 | 1 |
| test_map_truth | PASS | 0 | 316 | 0 | 1 |
| test_n_family_unit | PASS | 0 | 153 | 0 | 1 |
| test_n_hound_e2e | PASS | 0 | 606 | 0 | 2 |
| test_n_household | PASS | 0 | 53 | 0 | 0 |
| test_n_household_e2e | PASS | 0 | 1049 | 0 | 1 |
| test_n_household_home_e2e | PASS | 0 | 973 | 0 | 0 |
| test_n_light_hours | PASS | 0 | 56 | 0 | 0 |
| test_n_time_e2e | PASS | 0 | 307 | 0 | 1 |
| test_n_wish_house_e2e | PASS | 0 | 311 | 0 | 1 |
| test_n_wishes | PASS | 0 | 65 | 0 | 0 |
| test_n_wishes_e2e | PASS | 0 | 605 | 0 | 1 |
| test_no_read_back | PASS | 0 | 167 | 0 | 3 |
| test_noble_dynasties_integrated | PASS | 0 | 61 | 0 | 0 |
| test_notables_integrated | PASS | 0 | 50 | 0 | 0 |
| test_one_money_word | **FAIL** | 1 | 47 | 0 | 0 |
| test_optics_integrated | PASS | 0 | 65 | 0 | 0 |
| test_overhaul_p3_pbr_foliage | PASS | 0 | 1 | 0 | 1 |
| test_own_life_unasked | **FAIL** | 1 | 233 | 0 | 0 |
| test_pack_preset_off_e2e | **FAIL** | 1 | 176 | 0 | 0 |
| test_pack_story_play | PASS | 0 | 1340 | 0 | 0 |
| test_pageant_fireworks_integrated | PASS | 0 | 70 | 0 | 0 |
| test_papermill_vellum_integrated | PASS | 0 | 60 | 0 | 0 |
| test_place_troubles_journey | PASS | 0 | 508 | 0 | 1 |
| test_place_troubles_journey_2 | PASS | 0 | 392 | 0 | 1 |
| test_plague_medicine_integrated | PASS | 0 | 61 | 0 | 0 |
| test_playable_slice_release | PASS | 0 | 395 | 0 | 6 |
| test_playable_wave2_wiring | PASS | 0 | 406 | 0 | 8 |
| test_playable_wave3_wiring | PASS | 0 | 192 | 0 | 5 |
| test_playable_wave4_wiring | PASS | 0 | 174 | 0 | 3 |
| test_plot_warned | guard | 124 | 2700 | 0 | 0 |
| test_polder_dykes_integrated | PASS | 0 | 85 | 0 | 0 |
| test_post_m14_world_systems | PASS | 0 | 56 | 0 | 1 |
| test_post_roads_integrated | PASS | 0 | 67 | 0 | 0 |
| test_presenter | PASS | 0 | 45 | 0 | 0 |
| test_qa_first_hour_and_save_fuzz_bot | PASS | 0 | 51 | 0 | 0 |
| test_r104_materials | PASS | 0 | 49 | 0 | 0 |
| test_realm_agrarian_hub | PASS | 0 | 48 | 0 | 2 |
| test_realm_artisans_hub | PASS | 0 | 47 | 0 | 2 |
| test_realm_civic_martial_hub | PASS | 0 | 48 | 0 | 2 |
| test_realm_court_spectacle_hub | PASS | 0 | 45 | 0 | 2 |
| test_realm_enterprise_hub | PASS | 0 | 51 | 0 | 2 |
| test_region_landforms | PASS | 0 | 164 | 0 | 0 |
| test_region_lands | PASS | 0 | 198 | 0 | 0 |
| test_region_line | PASS | 0 | 1042 | 0 | 0 |
| test_region_site_out | PASS | 0 | 48 | 0 | 0 |
| test_region_stream_cost | **FAIL** | 1 | 400 | 0 | 0 |
| test_region_valley_build | PASS | 0 | 254 | 0 | 0 |
| test_story_play_war | **FAIL** | 1 | 1320 | 0 | 1 |
| test_town_remembers | no verdict (killed) | 143 | 239 | 1 | 0 |

**test_keys_come_back** (rc=0, 238 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 45 passed, 0 failed ===
```

**test_map_country** (rc=1, 376 s)
```
CHECK FAIL CM16: the towns' names stay where they were as he learns his map: 3 of 112 moved [["Belorgard", (740.0, 606.0), 1.5, 2], ["Belorgard", (740.0, 606.0), 1.5, 5], ["Belorgard", (740.0, 606.0), 1.5, 6]]
CHECK FAIL CM16: on the smallest frame 7 moved; planted: names placed by what he knows alone go about 17 times [["Belorgard", (450.0, 370.0), 1.0, 2], ["Belorgard", (450.0, 370.0), 1.0, 5], ["Belorgard", (450.0, 370.0), 1.5, 1], ["Belorgard", (450.0, 370.0), 1.5, 2], ["Belorgard", (450.0, 370.0), 1.5, 3], ["Belorgard", (450.0, 370.0), 1.5, 4], ["Belorgard", (450.0, 370.0), 1.5, 5]]
INFO CM24: lines { false: 15, true: 14 }, signs passed 1 (planted 4): [["Shelter", 1, (1500.0, 900.0), 330.0]]
CHECK ok   CM24 planted: the first free place, and more signs are passed [["Market Cross", 1, (1200.0, 560.0), 210.0], ["Shelter", 1, (1200.0, 560.0), 210.0], ["Shelter", 1, (420.0, 640.0), 210.0], ["Shelter", 1, (1500.0, 900.0), 330.0]]
TEST map_country FAIL (73 checks, 2 failed)
```

**test_map_truth** (rc=0, 316 s)
```
```

**test_n_family_unit** (rc=0, 153 s)
```
```

**test_n_hound_e2e** (rc=0, 606 s)
```
FIX DEFEAT: 6/6 passed (walks: keys 26, step 0)
```

**test_n_household** (rc=0, 53 s)
```
N_HOUSEHOLD_SUMMARY: passed=8 failed=0
```

**test_n_household_e2e** (rc=0, 1049 s)
```
N_EVENING_E2E_SUMMARY: passed=16 failed=0
```

**test_n_household_home_e2e** (rc=0, 973 s)
```
N_EVENING_E2E_SUMMARY: passed=13 failed=0
```

**test_n_light_hours** (rc=0, 56 s)
```
```

**test_n_time_e2e** (rc=0, 307 s)
```
test_n_time_e2e: 13 passed, 0 failed
```

**test_n_wish_house_e2e** (rc=0, 311 s)
```
N_EVENING_E2E_SUMMARY: passed=7 failed=0
```

**test_n_wishes** (rc=0, 65 s)
```
test_n_wishes: 11 passed, 0 failed
```

**test_n_wishes_e2e** (rc=0, 605 s)
```
N_EVENING_E2E_SUMMARY: passed=10 failed=0
```

**test_no_read_back** (rc=0, 167 s)
```
```

**test_noble_dynasties_integrated** (rc=0, 61 s)
```
=== NOBLE DYNASTIES GATE SUMMARY: 29 passed, 0 failed (14831 ms) -> PASS ===
```

**test_notables_integrated** (rc=0, 50 s)
```
```

**test_one_money_word** (rc=1, 47 s)
```
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS MW1 every sum is named in the one word  [[]]
PASS MW2 what is right already stays
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
PASS MW4 planted: without the function the rows fail
ONE MONEY WORD: 1 failed
```

**test_optics_integrated** (rc=0, 65 s)
```
=== OPTICS, SPYGLASSES & LIGHTHOUSES SUMMARY: 28 passed, 0 failed (19859 ms) -> PASS ===
```

**test_overhaul_p3_pbr_foliage** (rc=0, 1 s)
```
=== PHASE 3 SUMMARY: 34 passed, 0 failed (448 ms) -> PASS ===
```

**test_own_life_unasked** (rc=1, 233 s)
```
CHECK FAIL OU2 nobody of the first line calls to him { "marta_quillfeather opens": [{ "who": -1057090827, "text": "Emeric, my liege, of your own court.", "kind": "scene" }, { "who": -1057090827, "text": "The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. Orchard End is dry. Bramble is at Harrow\'s Stable, and there\'s an iron rapier and a heater shield by your bed.", "kind": "scene" }, { "who": -1057090827, "text": "The sworn of the Empire of Osuric speak well of you, when they think nobody carries it.", "kind": "scene" }, { "who": -1057090827, "text": "The square has one thing in its mouth this morning, my liege. It is nailed over the plate of the column, for all to read. Those who can read have gone quiet. Ask Goodman Tull, on the green. They\'ll give it 3 days, no more.", "kind": "scene" }] }
TEST take_over_anyone FAIL (7 checks, 1 failed)
(tail)
CHECK ok   a journey as somebody of the town (rule) { "id": 72057594037928230, "name": "Fulk of Ashorford", "role": "ruler", "role_word": "ruler", "age": 34, "leanings": "loyal", "office": 0, "spouse": 130076831960091218, "sex": "m", "station": "rule" }
CHECK ok   OU1 no road, no card, no aim (New Journey's road: ) ["waiting", "", "", [], []]
CHECK FAIL OU2 nobody of the first line calls to him { "marta_quillfeather opens": [{ "who": -1057090827, "text": "Emeric, my liege, of your own court.", "kind": "scene" }, { "who": -1057090827, "text": "The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. Orchar
CHECK ok   OU3 her usual talk, and one row to ask what ails her [["scene:keep:ways_marta", "scene:keep:wilkin_neighbour", "matters:claim", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "fla
CHECK ok   OU3 asked, she tells it, and he may say that he goes [["scene:row:who", "scene:row:bed", "farewell"], { "at_flagon": 1, "heard": 1, "spoke": 1, "yes": 1 }, "active", "Ask Ser Aldric about the crag."]
CHECK ok   OU4 the open world: she calls to no newcomer either { "wilkin": true }
CHECK ok   OU4 planted: on the guided road she calls to a stranger, and never to a neighbour [{ "marta_quillfeather": true, "wilkin": true }, false]
TEST take_over_anyone FAIL (7 checks, 1 failed)
```

**test_pack_preset_off_e2e** (rc=1, 176 s)
```
CHECK FAIL S7:  
TEST pack_preset_off_e2e FAIL (9 checks, 1 failed)
(tail)
         [12] _build_then_calm (res://scenes/launcher.gd:1107)
         [13] _veiled (res://scenes/launcher.gd:1063)
         [14] build_veiled (res://scenes/launcher.gd:1099)
         [15] _behind_card (res://scenes/valley/living_valley.gd:1873)
         [16] _unhandled_input (res://scenes/valley/living_valley.gd:4860)
CHECK ok   S7: saved without the pack and opened again (F5, F9) has the preset's rules and its parent's ["burnt_moors", []]
5 key presses; 1963 MB held
TEST pack_preset_off_e2e FAIL (9 checks, 1 failed)
```

**test_pack_story_play** (rc=0, 1340 s)
```
  STEP 51 [d9 07:00 3668 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (lives on, day 0 after the ending) => HUD said '[@interact] Ask for a bed for the night'; clock +960 min; A proclamation is nailed to the notice board: The council: Fund Town Watch passed
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_pageant_fireworks_integrated** (rc=0, 70 s)
```
=== MIDSUMMER PAGEANTS GATE SUMMARY: 30 passed, 0 failed (20247 ms) -> PASS ===
```

**test_papermill_vellum_integrated** (rc=0, 60 s)
```
=== PAPERMILLS, VELLUM & BOOKBINDING GATE SUMMARY: 27 passed, 0 failed (15350 ms) -> PASS ===
```

**test_place_troubles_journey** (rc=0, 508 s)
```
TOWN CRISIS MATTERS: 9/9 passed
```

**test_place_troubles_journey_2** (rc=0, 392 s)
```
TOWN CRISIS MATTERS: 10/10 passed
```

**test_plague_medicine_integrated** (rc=0, 61 s)
```
=== PLAGUE & MEDICINE GATE SUMMARY: 27 passed, 0 failed (16933 ms) -> PASS ===
```

**test_playable_slice_release** (rc=0, 395 s)
```
=== Full-Slice Release Suite Summary: 36 passed, 0 failed (codex=952, subsystems=79, orphans=0) ===
```

**test_playable_wave2_wiring** (rc=0, 406 s)
```
```

**test_playable_wave3_wiring** (rc=0, 192 s)
```
=== PLAYABLE WAVE 3 WIRING: 37 PASS, 0 FAIL ===
```

**test_playable_wave4_wiring** (rc=0, 174 s)
```
=== Wave 4 Summary: 29 passed, 0 failed (orphan_delta=0) ===
```

**test_plot_warned** (rc=124, 2700 s)
```
(tail)
  the world: old_empire, seed 4 (great)
region settlement hamlet_1 "Queniaford" at (120, 560): grain, street round green, 61 buildings, fjordfolk, fen
region settlement hamlet_2 "Rosenbrook" at (-560, -280): cloth, scatter round fold, 122 buildings, clanfolk, highland_moor
region settlement hamlet_3 "Drailbrook" at (100, -600): timber, street round timber_yard, 31 buildings, fjordfolk, pine_upland
[u_plot_warned] BOOT {"begin_button":true,"boot_ms":89250,"crown_button":true,"crown_card":"A Great Crown / The Empire of Bramaemere, under Wynn of Zanenholt / 36 towns, 30,708 people, 22,508 in the treasury. / Your strongest neighbour, the Duchy of Lorundor, can call out 120 men to your 766. The wa
PASS [BOOT] Rule a Realm boots
     { "alive": true, "captive": false, "outlaw": false, "standing": 3.5, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Bramaemere", "ruler": 131746496399995675, "ruler_name": "Wynn of Zanenholt", "is_ruler": true, "legitimacy": 0.59603881835938, "cohe
PASS [BOOT] he rules, there is a plot against him, and he has not heard of it
```

**test_polder_dykes_integrated** (rc=0, 85 s)
```
=== POLDER GATE SUMMARY: 31 passed, 0 failed (29895 ms) -> PASS ===
```

**test_post_m14_world_systems** (rc=0, 56 s)
```
=== POST-M14 GATE SUMMARY: 47 passed, 0 failed (8943 ms) -> PASS ===
```

**test_post_roads_integrated** (rc=0, 67 s)
```
=== ROYAL POST ROADS GATE SUMMARY: 27 passed, 0 failed (20539 ms) -> PASS ===
```

**test_presenter** (rc=0, 45 s)
```
```

**test_qa_first_hour_and_save_fuzz_bot** (rc=0, 51 s)
```
ok   [FUZZ_1_MARKET] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_2_QUEST] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_3_DEED] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_4_FINAL] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
```

**test_r104_materials** (rc=0, 49 s)
```
SUMMARY PASS 33/33
```

**test_realm_agrarian_hub** (rc=0, 48 s)
```
=== SUMMARY: 37 passed, 0 failed (orphans=0) ===
```

**test_realm_artisans_hub** (rc=0, 47 s)
```
=== SUMMARY: 40 passed, 0 failed (orphans=0) ===
```

**test_realm_civic_martial_hub** (rc=0, 48 s)
```
=== SUMMARY: 34 passed, 0 failed (orphans=0) ===
```

**test_realm_court_spectacle_hub** (rc=0, 45 s)
```
=== SUMMARY: 38 passed, 0 failed (orphans=0) ===
```

**test_realm_enterprise_hub** (rc=0, 51 s)
```
=== SUMMARY: 37 passed, 0 failed (orphans=0) ===
```

**test_region_landforms** (rc=0, 164 s)
```
```

**test_region_lands** (rc=0, 198 s)
```
SUMMARY PASS (400 worlds)
```

**test_region_line** (rc=0, 1042 s)
```
```

**test_region_site_out** (rc=0, 48 s)
```
PASS RO1 what a load has freed is passed over, the rest is freed  [empty true, freed true]
test_region_site_out: 2/2 passed
```

**test_region_stream_cost** (rc=1, 400 s)
```
FAIL every kind of step (seen 200 times or more) stays under about 2 ms headless 99 times in 100 (the slowest: _step_rock_faces under 2750 us); the single worst steps 4792 us _want_pages at the load, 10234 us _step_add_body on the ride
(tail)
     frames over 8 ms: 2 of 14853 (load average 2.76 2.74 2.72: the box is shared, and a thread put aside by the scheduler shows here as a slow frame of whatever step it was in)
ok   the pager's worst main-thread time in one frame: 6.70 ms at the cold load, 10.87 ms on the ride (budget 35 ms headless)
     frames with steps to do 6651, in 217 of them the looking round had used the budget up before the first (steps_own_share true)
     steps, the whole run: <anonymous lambda> 1 steps, 99 % under 250 us, worst 53 us, mean 53 us; _caster_shadows 40635 steps, 99 % under 250 us, worst 741 us, mean 7 us; _note_shown 269 steps, 99 % under 250 us, worst 1080 us, mean 36 us; _page_done 19 steps, 99 % under 250 us, worst 108 us, mean 
FAIL every kind of step (seen 200 times or more) stays under about 2 ms headless 99 times in 100 (the slowest: _step_rock_faces under 2750 us); the single worst steps 4792 us _want_pages at the load, 10234 us _step_add_body on the ride
ok   the region's buffers stay within 0.8 GB over Belorgard's: at most 312.3 MB on the ride, its site prefabs counted whole (Belorgard's own 611.9 MB)
ok   no error was printed (0; first: )
REGION STREAM COST: 1 FAILED (5 checks)
```

**test_region_valley_build** (rc=0, 254 s)
```
```

**test_story_play_war** (rc=1, 1320 s)
```
FAIL P8 the town says something of it  [[{ "who": "brannoc", "kind": "stories", "text": "Wynn of Nororbrook was in here asking if anyone had been down the barrow lately. Lately!", "day": 4 }]]
PASS P7 0 SCRIPT ERROR  [[]]
(tail)
PASS P9 what it left is there to be looked at  [The Empty Place | The spears of those who didn't come home, each with a name scratched on the shaft. In the middle somebody has left a gap, wide enough for one more. It isn't out of respect. It's yours.]
PASS P11 on no day do all three systems come to him  [{ 1: [], 2: [], 3: [], 4: ["stories"], 5: ["stories"], 6: ["stories"], 7: ["stories"], 8: ["stories"], 9: ["stories"], 10: ["stories"], 11: ["stories"], 12: [], 13: [], 14: [], 15: [], 16: [], 17: [], 18: ["stories"] }]
PASS P7 0 SCRIPT ERROR  [[]]
  SONG What they sing at the Flagon | Put down your cup and count your sons, The Kingdom of Caelenbrook declares war on the Kingdom of Moriaven. The drums were cheap, the bread was not, and somebody's boots still stand by the door.  Who sold the hour, who sold the gate? / Ask the one who came home
  PLAYED war (turncoat): ending turncoat; { "ending": "completed", "iterations": 64, "walks": 11, "sleeps": 7, "asks": 8, "meetings": 11, "days": 10, "saved": true }; steps 74; went along 8 times; in-game days 17; keys { "E": 48, "click": 107, "Escape": 22, "N": 71, "F5": 1, "F9": 1 }; wall 1257 s; 
STORY PLAY WAR TURNCOAT: 14 checks, 1 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_town_remembers** (rc=143, 239 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
          at: _initialize (res://tests/matters/test_town_remembers.gd:45)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/matters/test_town_remembers.gd:45)
Terminated
```

**Taken by GT8, 15:54 UTC: test_keys_come_back, test_map_country, test_map_truth, test_n_family_unit, test_n_hound_e2e, test_n_household, test_n_household_e2e, test_n_household_home_e2e, test_n_light_hours, test_n_time_e2e, test_n_wish_house_e2e, test_n_wishes, test_n_wishes_e2e, test_no_read_back, test_noble_dynasties_integrated, test_notables_integrated, test_one_money_word, test_optics_integrated, test_overhaul_p3_pbr_foliage, test_own_life_unasked, test_pack_preset_off_e2e, test_pack_story_play, test_pageant_fireworks_integrated, test_papermill_vellum_integrated, test_place_troubles_journey, test_place_troubles_journey_2, test_plague_medicine_integrated, test_playable_slice_release, test_playable_wave2_wiring, test_playable_wave3_wiring, test_playable_wave4_wiring, test_plot_warned, test_polder_dykes_integrated, test_post_m14_world_systems, test_post_roads_integrated, test_presenter, test_qa_first_hour_and_save_fuzz_bot, test_r104_materials, test_realm_agrarian_hub, test_realm_artisans_hub, test_realm_civic_martial_hub, test_realm_court_spectacle_hub, test_realm_enterprise_hub, test_region_landforms, test_region_lands, test_region_line, test_region_site_out, test_region_stream_cost, test_region_valley_build, test_story_play_war, test_town_remembers.** What is not named here is free.

The seventh part of GT8's idle work on SK's join 070e4a28, behind every request: what was left of CI's list without a result on this join at 15:55 UTC, 2 January. Most of it GT10 had given back free on 1 January.

**Reds, one by one:**

**test_map_country RED in two rows of 73, both CM16, "the towns' names stay where they were as he learns his map": THE GAME'S (INTERFACE), known, and better here than on the named head.** Belorgard's name alone jumps to another place as more of the map is known: on the smallest frame 7 times (450 x 370, letters 1.0 and 1.5), and at 740 x 606 with letters 1.5 3 times of 112. On the head the row stands at 16 moved on the smallest frame and Belorgard has no name at all there; 10e9f3431b ("town names stay on the smallest map"), which is in this join, has cured most of it. The 740 x 606 case is not in GT9's page nor in the head's run, so it may be new with that cure. (The head's third red, CM13, is green here.)

**test_one_money_word RED in one row of 4, MW3: old (30 December, and on the named head), and the test's.** It fills "Win over {name} with a gift of {amount}" with a bare 96. The game's only place for that line gives the sum with its word (`VoiceWords.money(GIFT_CP)`, plot_desk.gd:169), so a player reads the coppers. Cure: `"amount": VoiceWords.money(96)` in the row, or another string that carries its own word (read, not run).

**test_own_life_unasked RED in one row of 7, OU2 "nobody of the first line calls to him": the test's, the heir again.** While he stands before Marta a talk opens, and the row takes it for hers; it is `own_life_caller` ("Emeric, my liege, of your own court."), who comes to whoever takes over a life and whom the test does not know yet. With that one visitor left out of the count: green, 7 of 7. Nobody of the first line calls.

**test_pack_preset_off_e2e RED in one row of 9: THE GAME'S (INTERFACE), on the named head too (with its two lines never told).** Who goes on with a journey whose mod is off should read three lines; he reads the first, and the two others ("The Burnt Moors comes from the mod Heathland kit, which is off. This journey keeps its rules ..."; "Ember Heath, Heathkin: ... goes on without its looks") **never come on the screen, not in 50 seconds.**
What happens, seen line by line: on arrival a watchman's call stands there too, the stack is full, and the two lines step back into the queue (`_steps_back`, world's minute 1038240). When the words before them are through, 8 seconds later, it is 1038246. `_next_waiting` drops a returning line once more than `NEWS_MINUTES` = 5 of the world's minutes have gone by, and here the world's clock went six minutes in those 8 seconds. So they are thrown away unread.
**Proof:** with `ValleyHUD.planted_long_ago = true` (that rule off) the suite is green, 9 of 9.
**It should be wider than mods** (from the code, not tried elsewhere): any line that steps back from a full stack and has to wait some 7 seconds or more is lost so. The rule's own words speak of a line "that has stood there already"; these two had hardly stood at all. Two ways out, neither tried: the rule only for a line that has stood `STOOD_READ_S`, or reckoned in seconds of play.

**test_plot_warned: stopped by the clock (2700 s) in the wait for the one who warns the ruler; no red row till then: the slow frames of a life taken over (GT6's finding), cured by GT4's branch.** On claude/cloud-gt4-night-cures c46c1d07 it is green whole, 13 of 13, in 1081 s beside another suite. (The copy run there would also have shut the heir's talk, but he never came, so that changed nothing.) 650 to 850 s on earlier commits. One more for the list of suites that want GT4's cure in this join.

**test_town_remembers: breaks off with a script error at line 45 (`get_quests_by_state("active")[0]` on an empty list) and then idles to its clock; stopped by me: the test's.** In this join's world of seed 11, old_empire, the Chronicle has no quest open on the first day; on the named head it has one, and the suite is green there (2 of 2). That is the world of one seed, not a poorer join: counted over seeds 1 to 20, old_empire opens with 10 quests in all here and 12 on the head, dark_age with 24 and 27. With seed 1 in place of 11: see the line below.
For QUESTS and MQ, by the way: in old_empire 12 of these 20 worlds here (11 on the head) open without a single quest of the Chronicle's; what the board and the people have besides was not counted.
With seed 1 in place of 11 (in the list and in the branch): green, 2 of 2. Cure: a seed that has a quest, or `if` before `[0]`.

**Found beside it, THE GAME'S words (MQ or PEOPLE, whoever has the songs): in seed 1, old_empire, the season's song sings the Chronicle's ledger.** "Here is a true thing, sing it with me. **Kelunbrook is now tier 2.** It's all that I know and it's all that I'll say ..." The line is theme.cpp:244, EK_TIER_CHANGE ("%s is now tier %lld"); `ValleyStories.season_song` takes it as it stands through `PeopleTies.news_words`, which cuts the tag and has no words for a town that grows. No row catches it: TR2 asks only that the songs differ. To cure: a sentence for that kind, or leave it out of `_year_song` (neither tried). Whoever else tells events through `news_words` says it in the same words.

**test_story_play_war RED in P8 alone ("the town says something of it"), every other row green to the end: THE GAME'S, known; number 1 on GT8's list.** The engine ticks the town's word on a story off when it is offered, and the talk's menu then puts it by for something more pressing (RES_0101_idle_sk-after-sweep_gt8, with the count: 1 of 7 heard). Here he heard one line in all, on day 4, and that of another tale (the barrow). With below_2, crown_2 and GT4's on 2b it is now the third play on this join that ends so. Not probed anew.

**test_region_stream_cost RED in one row of 5, "every kind of step stays under about 2 ms, 99 times in 100": THE GAME'S (SLOPES), small, and on the named head too.** Three runs, two of them with nothing else on the box: join beside another game, join alone, head alone; each time the same step, `_step_rock_faces`, its 99th percentile in the bracket up to 2750 us (limit 2000), mean 0.42 to 0.43 ms, worst 4.5 to 7.2 ms. Everything else keeps its bounds (the pager's time a frame at the 99th percentile and at its worst, the memory, no error printed).
The step came on 29 December (3b971d9d14, the faces of steep rock in beds). It hands all the triangles of a block's beds to the physics in one piece (`set_faces`, region_pager.gd:3921), where the ground beside it is laid in quarters. To cure: the same in pieces, or a limit of its own for this step (neither tried). On this box without a graphics card; on the owner's machine it may well stay under two.

**test_region_line:** killed once for want of memory beside another suite (8.2 GB), green with the box to itself (1042 s).

**Part 7 is through, 19:10 UTC, 2 January: 51 suites, 43 green, 8 not. With it every suite of CI's list has a result on SK's join 070e4a28, by one runner or another.**
- The GAME'S, 5: pack_preset_off_e2e (lines lost unread, INTERFACE), map_country (a town's name jumps, INTERFACE, known), story_play_war (the town's word not said, MQ and PEOPLE, known), region_stream_cost (the rock faces' step, SLOPES, small), plot_warned (the slow frames of a life taken over, cured on GT4's branch).
- The tests', 3: one_money_word, own_life_unasked, town_remembers.
- Found beside them: the season's song sings "Kelunbrook is now tier 2."

