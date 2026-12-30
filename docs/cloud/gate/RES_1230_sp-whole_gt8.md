# Result 1230_sp-whole_gt8 (8 answered, 31 to come, 30 December 20:38 UTC, by GT8)
- branch: claude/lead-r29-build@e7710a3f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_envoys, test_fallen_ruler_told, test_sk_points. Waiting: AGAIN_test_valley_memory_journey, test_chroniclers_play, test_dg_earth_e2e, test_fix_forge, test_hud_layout, test_life_home_country, test_life_law, test_map_country, test_n_home_e2e, test_old_deeds_live, test_own_story, test_pack_country_e2e, test_pack_dungeon_e2e, test_pad_first_hour, test_plot_rope, test_ruler_save, test_sk_magic_tutor, test_town_blessing_live, test_town_fair_day, test_town_home_country, test_valley_named, test_valley_vitality, test_w_forge_game_live, test_w_mend_live, test_w_smith_order_live, test_w_trading_days_live, test_we_roads_e2e, test_z_e_rule.

**GT8 has read it, 18:01 UTC, and takes part 3 of 6, all 37.** They begin when the 40 suites of MOTION's round (1230_174900, 1230_175024) are through, as requests go before; the order stays as given. What anybody has green on d972e8f90c itself is named here and skipped.

**Reds, as they come**
- **test_pad_pages: OLD.** "shut shops: the first open choice is a theft on 0 cards" is red the same way on 86ae59887d and fed5ee5c (RES_1229_222413_lead-core_gt8); that build's second red there (the notice board) is green here.
- **test_valley_memory_journey MJ3: OLD** (10 of 11). Asked from the carved stone, the book opens at another year than the stone's event (here at 25 Leafshed, Year 2). The same row on 9ea60e94 of 25 December and on 6cde800646 (GT4, RES_1229_222413_lead-core_gt4). A player sees it.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_pad_pages | **FAIL** | 1 | 115 | 0 | 1 |
| test_pack_errands_e2e | **FAIL** | 1 | 369 | 3 | 0 |
| test_pad_pages | **FAIL** | 1 | 164 | 0 | 1 |
| test_valley_memory_journey | **FAIL** | 1 | 370 | 0 | 0 |
| test_country_parties | PASS | 0 | 126 | 0 | 0 |
| test_household_service | PASS | 0 | 257 | 0 | 0 |
| test_n_known_e2e | PASS | 0 | 379 | 0 | 1 |
| test_we_horse_e2e | PASS | 0 | 242 | 0 | 2 |

**AGAIN_test_pad_pages** (rc=1, 115 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 1 failed)
(tail)
CHECK ok   talk: the d-pad moves down the choices /root/LivingValley/ValleyTalk/DialoguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/ChoiceColumn/ChoiceScroll/ChoicesList/Choice2
CHECK ok   talk: A says the focused choice 
CHECK ok   talk: B says farewell and the panel shuts 
CHECK ok   every page closed again; nothing left open 
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 1 failed)
```

**test_pack_errands_e2e** (rc=1, 369 s)
```
SCRIPT ERROR: Invalid access to property or key 'giver' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'giver' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'giver' on a base object of type 'Dictionary'.
CHECK FAIL PE3 the smith answers the word he is given ["orin_forge", ["By your boots you\'ve walked a long way. Welcome.", "You came by the road, then. The dark\'s only the day with its hood up. I say that, and I walk faster.", "*Whistles*", "Have you a pair of hands and an hour? I\'m short of both.", "It\'s on the board as \"An answer has come from the capital\", and there\'s 3 days left.", "You. You go to the Flagon, do you not? Come here. Closer. Nobody is to hear."]]
CHECK FAIL PE3 it is given once, and the errand is done 
CHECK FAIL PE6 after a save and a load errand_word_of_the_fires is handed in ["accept:story:petition", "accept:errand_peat_for_the_hearth", "accept:errand_town_9_1996_timber", "accept:errand_town_9_1996_tools_weapons", "accept:q_500001", "laws"]
CHECK FAIL PE6 the journal closes it 
CHECK FAIL PE6 after a save and a load errand_stones_on_the_moor is handed in ["accept:story:petition", "accept:errand_peat_for_the_hearth", "accept:errand_town_9_1996_timber", "accept:errand_town_9_1996_tools_weapons", "accept:q_500001", "laws"]
CHECK FAIL PE6 the journal closes it 
CHECK FAIL PE6 after a save and a load errand_boars_in_the_alders is handed in ["accept:story:petition", "accept:errand_peat_for_the_hearth", "accept:errand_town_9_1996_timber", "accept:errand_town_9_1996_tools_weapons", "accept:q_500001", "laws"]
CHECK FAIL PE6 the journal closes it 
CHECK FAIL PE6 and all three pay 0
TEST pack_errands_e2e FAIL (25 checks, 9 failed)
(tail)
CHECK FAIL PE6 after a save and a load errand_stones_on_the_moor is handed in ["accept:story:petition", "accept:errand_peat_for_the_hearth", "accept:errand_town_9_1996_timber", "accept:errand_town_9_1996_tools_weapons", "accept:q_500001", "laws"]
CHECK FAIL PE6 the journal closes it 
CHECK FAIL PE6 after a save and a load errand_boars_in_the_alders is handed in ["accept:story:petition", "accept:errand_peat_for_the_hearth", "accept:errand_town_9_1996_timber", "accept:errand_town_9_1996_tools_weapons", "accept:q_500001", "laws"]
CHECK FAIL PE6 the journal closes it 
CHECK FAIL PE6 and all three pay 0
TEST pack_errands_e2e FAIL (25 checks, 9 failed)
```

**test_pad_pages** (rc=1, 164 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 1 failed)
(tail)
CHECK ok   talk: the d-pad moves down the choices /root/LivingValley/ValleyTalk/DialoguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/ChoiceColumn/ChoiceScroll/ChoicesList/Choice2
CHECK ok   talk: A says the focused choice 
CHECK ok   talk: B says farewell and the panel shuts 
CHECK ok   every page closed again; nothing left open 
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 1 failed)
```

**test_valley_memory_journey** (rc=1, 370 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan came in at Pellaemund. We had all stopped saying that it would. / Because of this: Leafshed, Year 2 — A missing caravan troubles Pellaemund / 24 Leafshed, Year 2 / At Pellaemund we have a missing caravan ]
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
VALLEY MEMORY JOURNEY: 10/11 passed
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
    HITCH 35187 ms at d2 07:29 ()
    TOAST [d2 07:29] Journey restored.
PASS MJ9 after a load it is as it was, and both days are in the book
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
VALLEY MEMORY JOURNEY: 10/11 passed
```
