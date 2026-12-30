# Result 1230_sp-whole_gt8 (2 answered, 36 to come, 30 December 20:21 UTC, by GT8)
- branch: claude/lead-r29-build@e7710a3f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_n_known_e2e, test_valley_memory_journey. Waiting: AGAIN_test_pad_pages, test_chroniclers_play, test_dg_earth_e2e, test_envoys, test_fallen_ruler_told, test_fix_forge, test_household_service, test_hud_layout, test_life_home_country, test_life_law, test_map_country, test_n_home_e2e, test_old_deeds_live, test_own_story, test_pack_country_e2e, test_pack_dungeon_e2e, test_pack_errands_e2e, test_pad_first_hour, test_plot_rope, test_ruler_save, test_sk_magic_tutor, test_sk_points, test_town_blessing_live, test_town_fair_day, test_town_home_country, test_valley_named, test_valley_vitality, test_w_forge_game_live, test_w_mend_live, test_w_smith_order_live, test_w_trading_days_live, test_we_horse_e2e, test_we_roads_e2e, test_z_e_rule.

**GT8 has read it, 18:01 UTC, and takes part 3 of 6, all 37.** They begin when the 40 suites of MOTION's round (1230_174900, 1230_175024) are through, as requests go before; the order stays as given. What anybody has green on d972e8f90c itself is named here and skipped.

**Reds, as they come**
- **test_pad_pages: OLD.** "shut shops: the first open choice is a theft on 0 cards" is red the same way on 86ae59887d and fed5ee5c (RES_1229_222413_lead-core_gt8); that build's second red there (the notice board) is green here.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_pad_pages | **FAIL** | 1 | 164 | 0 | 1 |
| test_country_parties | PASS | 0 | 126 | 0 | 0 |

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
