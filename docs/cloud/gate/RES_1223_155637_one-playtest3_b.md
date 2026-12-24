# Result 1223_155637_one-playtest3_b (final, 01:53 UTC, by GT3)
- branch: claude/pc-playtest3 @ 5ab9c11bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The red rows of 24 December:**

- **test_wild_places_reach**: 7 of 9 in the first run on 5ab9c11b (the standing stones: the prompt is up, E opens no card), **9 of 9 in the second**. On the trunk 5db69a54 8 of 9, and another row (the wolf den: no prompt 13 m off). So it turns from run to run; nothing of the playtest's.
- **test_wild_places_change, WC6**: red on the trunk too, and it is the test: among the places of Belorgard's plan it finds none whose act by day tells "history" (`grave` stays ""), `pos_of("")` answers Vector3.INF, and the walk there puts the player at NaN (110 000 warnings). On 5ab9c11b the run never came out of that and was cut at 1800 s; **WC0 to WC5 were green there**. On the trunk it ended: 6 of 10, WC2 and WC3 (the den's card) red as in the row above, WC8 red from the NaN. Wanted: the test says "no such place" and stops, or a place that tells history stands in the valley again. In the data (wild_places.json) the kinds that tell history are oracle_cave, plague_pit, crypt, barrow, sacrificial_altar, plague_village and blight_heart.
- **test_wild_road_party, RP4** ("a walk-in is drawn and seen on the walk on"): red on 5ab9c11b and **the same on the trunk 5db69a54** (1629 and 1639 m walked, last_draw=drawn): one is drawn, but never seen within the 1600 m. Not the playtest's. The second run on 5ab9c11b has the same row red.

15 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: test_ledger_as_player.on_5ab9c11b, test_town_credit.on_5ab9c11b, test_town_life_journey.on_5ab9c11b, test_town_work_time.on_5ab9c11b, test_wild_country_encounters.on_5ab9c11b, test_wild_country_nests.on_5ab9c11b, test_wild_country_places.on_5ab9c11b, test_wild_encounter_save.on_5ab9c11b, test_wild_places_change.on_trunk_5db69a54, test_wild_places_journey.on_5ab9c11b, test_wild_places_reach.on_5ab9c11b, test_wild_places_reach.on_5ab9c11b_run2, test_wild_places_reach.on_trunk_5db69a54, test_wild_road_party.on_5ab9c11b, test_wild_road_party.on_5ab9c11b_run2, test_wild_road_party.on_trunk_5db69a54

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ledger_as_player.on_5ab9c11b | PASS | 117 | 3.3 | 2 |
| test_town_credit.on_5ab9c11b | PASS | 33 | 2.2 | 1 |
| test_town_life_journey.on_5ab9c11b | PASS | 157 | 3.2 | 2 |
| test_town_own_card.on_5ab9c11b | PASS | 33 | 2.2 | 0 |
| test_town_work_time.on_5ab9c11b | PASS | 115 | 3.1 | 2 |
| test_wild_country_data.on_5ab9c11b | PASS | 142 | 2.1 | 2 |
| test_wild_country_encounters.on_5ab9c11b | PASS | 351 | 3.3 | 2 |
| test_wild_country_nests.on_5ab9c11b | PASS | 426 | 3.4 | 2 |
| test_wild_country_places.on_5ab9c11b | PASS | 349 | 3.3 | 2 |
| test_wild_encounter_save.on_5ab9c11b | PASS | 686 | 3.6 | 3 |
| test_wild_nests.on_5ab9c11b | PASS | 6 | 0.3 | 1 |
| test_wild_places_change.on_5ab9c11b | **guard** | 1801 | 3.2 | 2 |
| test_wild_places_change.on_trunk_5db69a54 | **red** | 321 | 3.1 | 3 |
| test_wild_places_data.on_5ab9c11b | PASS | 38 | 2.1 | 2 |
| test_wild_places_journey.on_5ab9c11b | PASS | 195 | 3.3 | 1 |
| test_wild_places_reach.on_5ab9c11b | **red** | 207 | 3.1 | 1 |
| test_wild_places_reach.on_5ab9c11b_run2 | PASS | 209 | 3.1 | 2 |
| test_wild_places_reach.on_trunk_5db69a54 | **red** | 198 | 3.1 | 2 |
| test_wild_road_party.on_5ab9c11b | **red** | 1021 | 3.3 | 3 |
| test_wild_road_party.on_5ab9c11b_run2 | **red** | 961 | 3.2 | 2 |
| test_wild_road_party.on_trunk_5db69a54 | **red** | 967 | 3.4 | 2 |
| test_wild_scenic.on_5ab9c11b | PASS | 43 | 2.1 | 2 |

test_wild_places_change.on_5ab9c11b:
```
WARNING: Vector3 cannot be normalized, the elements must be finite. Making (0, 0, 0) as a fallback.
     at: normalize (./core/math/vector3.h:548)
     GDScript backtrace (most recent call first):
         [0] _sync_goal (res://scenes/valley/valley_hud.gd:838)
         [1] _sync_compass_and_prompt_from_parent (res://scenes/valley/valley_hud.gd:1097)
         [2] _process (res://scenes/valley/valley_hud.gd:1068)
WARNING: Vector3 cannot be normalized, the elements must be finite. Making (0, 0, 0) as a fallback.
     at: normalize (./core/math/vector3.h:548)
     GDScript backtrace (most recent call first):
         [0] _sync_goal (res://scenes/valley/valley_hud.gd:838)
         [1] _sync_compass_and_prompt_from_parent (res://scenes/valley/valley_hud.gd:1097)
         [2] _process (res://scenes/valley/valley_hud.gd:1068)
```

test_wild_places_change.on_trunk_5db69a54:
```
FAIL WC2 deepwood_wolf_den: its card opens
FAIL WC3 deepwood_wolf_den: its card opens
FAIL WC6 a place that remembers the valley's history opens its card
FAIL WC8 no SCRIPT ERROR  [["renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true. ", "renderer_scene_cull.cpp:1032 instance_set_transform Condition \"!v.is_finite()\" is true.
```

test_wild_places_reach.on_5ab9c11b:
```
FAIL WR3 the standing stones: the prompt is up where the explorer stood, and the act changes something  [[@interact] Walk among the standing stones | ids [] |  | pins 5 -> 6 | at (136,132) 13 m from the place, d1 15:57, hp 100]
FAIL WR7 every prompt E answered opened its card (no act without its words)  [["[@interact] Walk among the standing stones ->  (places:wp:standing_stones)"]]
PASS WR8 no SCRIPT ERROR on the walk  [[]]
```

test_wild_places_reach.on_trunk_5db69a54:
```
FAIL WR4 the wolf den: the prompt is up where the explorer stood  [HUD '' at (120,137) 13 m from the place, d1 16:00, hp 100]
PASS WR8 no SCRIPT ERROR on the walk  [[]]
```

test_wild_road_party.on_5ab9c11b:
```
FAIL RP4 a walk-in is drawn and seen on the walk on  [walked 1629 m, last_draw=drawn]
PASS RP5 no SCRIPT ERROR on the walk  [[]]
```

test_wild_road_party.on_5ab9c11b_run2:
```
FAIL RP4 a walk-in is drawn and seen on the walk on  [walked 1629 m, last_draw=no_roll]
PASS RP5 no SCRIPT ERROR on the walk  [[]]
```

test_wild_road_party.on_trunk_5db69a54:
```
FAIL RP4 a walk-in is drawn and seen on the walk on  [walked 1639 m, last_draw=drawn]
PASS RP5 no SCRIPT ERROR on the walk  [[]]
```


## The rows of the session before (23 December)

_As the session before left it: part, 17 to come, 20:20 UTC, by GT3_
- branch: claude/pc-playtest3 @ 5ab9c11bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**My part since 13:24 ET (lead): rows 229 to 305, test_sk_might to test_wild_scenic, on c6f5dee3, since 18:50 UTC on the frozen 5ab9c11b (13:47 ET).** (test_town_at_peace is a new row 110, so in the list of c6f5dee3 these are 230 to 306. GT4's part then begins with test_wild_scenic_reach if you count by the old list.) Rows without a suffix ran on b39e1a4d; the others name their commit.

**For GT4, GT5, GT6 and GT8, already run here beyond row 305:**
- green on b39e1a4d: db_bosses_unit, fix_companions, m_caravan_road, n_away_markets, n_battle_rest_e2e, n_cards_e2e, n_fights_e2e (1635 s, give it 2100), n_mixed_week_e2e, n_month_e2e, n_orders_e2e, n_rv_plots_e2e, n_wading_e2e, n_week_e2e, onboarding_card_height, orientation_line, orientation_save_and_multislot, region_plan, save_released_formats, save_scale_recovery_and_migration, settlement_actors, wide_bodies
- green on a3cfded7: settlement_people; on 85539dd1: m_caravan_road, n_healer_e2e, n_siege_look_e2e, n_time_e2e, valley_site_dungeons_live_backend
- red, explained below: n_audit2_e2e, n_band_e2e, n_rv_words_e2e
- Of these fix_companions, n_fights_e2e, n_battle_rest_e2e, wide_bodies and db_bosses_unit touch what has changed since (rig, warband, encounter_actor, dungeon paths) and should run once more on the new tip; I leave that to whoever has the row.

**test_fix_companions is 11 of 11 on b39e1a4d:** 060583e7 ("Whoever he stops before answers him") mends what was red on 81679b04. The shield's mend e701ce6a is in as well.

**test_n_audit2_e2e 10 of 11: BARREL_E, a row about the test's own plant** ("the old rule eats the press"): at the barrel the key has "[@interact] Speak with Emeric of Pellenford" and no words of the barrel. **The same on 81679b04, so 060583e7 did not bring it.** Emeric stands nearer than the barrel when the plant is tried; the game's own rows are green.

**test_n_band_e2e, two old rows (PLACES: a thicket too near the standing stones and the wolf den; the fairy ring hidden from its road by one box), word for word as on claude/one 022f0390** (1223_150447_people). The FIGHT row that was new in batch 5's line is green here: 060583e7 mends it too.

**test_n_rv_words_e2e 22 of 23, ASSIZE:** "a shout from the stall is heard at the stall and not at the court", the keeper was 10 m from the player, twice alike. A shout carries 14 m (`barks.hearing`, valley_deeds_presenter.gd:747), and after the verdict he stands 10 m from the stall: by its own rule the game is right to let him hear it, the row wants a place further off than he is here. Not seen in another answer; whether it is new I have not tested.
(test_toll_takers_strike was killed once for memory by an import of mine beside it, no verdict; it runs again.)

87 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_crime_seen.on_5ab9c11b, test_defeat_frame.on_5ab9c11b, test_enlist_absent.on_5ab9c11b, test_enlist_fell.on_5ab9c11b, test_enlist_field.on_5ab9c11b, test_enlist_miss.on_5ab9c11b, test_enlist_peace.on_5ab9c11b, test_enlist_serve.on_5ab9c11b, test_enlist_walk.on_5ab9c11b, test_fix_companions, test_fix_crime.on_5ab9c11b, test_fix_defeat.on_5ab9c11b, test_fix_forge.on_5ab9c11b, test_fix_lessons.on_5ab9c11b, test_groom_bound.on_5ab9c11b, test_life_factions.on_c6f5dee3, test_life_law.on_c6f5dee3, test_n_audit2_e2e, test_n_audit2_e2e.on_81679b04, test_n_band_e2e, test_n_battle_rest_e2e, test_n_cards_e2e, test_n_fights_e2e, test_n_healer_e2e.on_85539dd1, test_n_mixed_week_e2e, test_n_month_e2e, test_n_orders_e2e, test_n_rv_plots_e2e, test_n_rv_words_e2e, test_n_rv_words_e2e.run2, test_n_siege_look_e2e.on_85539dd1, test_n_time_e2e.on_85539dd1, test_n_wading_e2e, test_n_week_e2e, test_region_defeat_wake.on_5ab9c11b, test_road_life_journey.on_5ab9c11b, test_siege_host.on_5ab9c11b, test_siege_town.on_5ab9c11b, test_sk_finesse.on_c6f5dee3, test_sk_lore.on_c6f5dee3, test_sk_might.on_c6f5dee3, test_sk_wits.on_c6f5dee3, test_sleep_frame.on_5ab9c11b, test_small_crown.on_5ab9c11b, test_three_crowns.on_5ab9c11b, test_toll_takers_strike.on_5ab9c11b, test_town_brew_live.on_5ab9c11b, test_voice_names.on_5ab9c11b, test_voice_slips.on_5ab9c11b, test_w_dear_morning.on_5ab9c11b, test_w_ledger_law.on_5ab9c11b, test_w_watch_comes.on_5ab9c11b, test_war_brought.on_5ab9c11b, test_war_lose.on_5ab9c11b, test_war_march.on_5ab9c11b, test_war_recall.on_5ab9c11b, test_war_stay.on_5ab9c11b, test_war_walls.on_5ab9c11b, test_wild_encounters_journey.on_5ab9c11b

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_crime_notice.on_5ab9c11b | PASS | 32 | 2.1 | 3 |
| test_crime_seen.on_5ab9c11b | PASS | 232 | 3.3 | 3 |
| test_db_bosses_unit | PASS | 29 | 2.2 | 3 |
| test_defeat_frame.on_5ab9c11b | PASS | 219 | 3.3 | 2 |
| test_enlist_absent.on_5ab9c11b | PASS | 149 | 3.2 | 2 |
| test_enlist_fell.on_5ab9c11b | PASS | 190 | 3.2 | 2 |
| test_enlist_field.on_5ab9c11b | PASS | 200 | 3.2 | 2 |
| test_enlist_miss.on_5ab9c11b | PASS | 173 | 3.2 | 2 |
| test_enlist_peace.on_5ab9c11b | PASS | 200 | 3.2 | 2 |
| test_enlist_serve.on_5ab9c11b | PASS | 327 | 3.5 | 2 |
| test_enlist_walk.on_5ab9c11b | PASS | 212 | 3.5 | 2 |
| test_fix_companions | PASS | 201 | 3.1 | 3 |
| test_fix_crime.on_5ab9c11b | PASS | 281 | 3.1 | 3 |
| test_fix_defeat.on_5ab9c11b | PASS | 343 | 3.3 | 2 |
| test_fix_forge.on_5ab9c11b | PASS | 148 | 3.2 | 3 |
| test_fix_lessons.on_5ab9c11b | PASS | 233 | 3.4 | 3 |
| test_grammar_fixes.on_5ab9c11b | PASS | 5 | 0.2 | 3 |
| test_groom_bound.on_5ab9c11b | PASS | 88 | 3.0 | 3 |
| test_life_factions.on_c6f5dee3 | PASS | 905 | 3.4 | 3 |
| test_life_law.on_c6f5dee3 | PASS | 463 | 3.3 | 3 |
| test_m_caravan_road | PASS | 30 | 2.1 | 3 |
| test_m_caravan_road.on_85539dd1 | PASS | 31 | 2.1 | 3 |
| test_n_audit2_e2e | **red** | 141 | 3.1 | 3 |
| test_n_audit2_e2e.on_81679b04 | **red** | 161 | 3.1 | 3 |
| test_n_away_markets | PASS | 28 | 2.1 | 3 |
| test_n_band_e2e | **red** | 317 | 3.0 | 3 |
| test_n_battle_rest_e2e | PASS | 76 | 3.0 | 3 |
| test_n_cards_e2e | PASS | 97 | 3.0 | 2 |
| test_n_fights_e2e | PASS | 1635 | 3.2 | 3 |
| test_n_healer_e2e.on_85539dd1 | PASS | 111 | 3.0 | 3 |
| test_n_mixed_week_e2e | PASS | 1751 | 3.1 | 3 |
| test_n_month_e2e | PASS | 182 | 3.1 | 2 |
| test_n_orders_e2e | PASS | 135 | 3.4 | 2 |
| test_n_rv_plots_e2e | PASS | 148 | 3.2 | 3 |
| test_n_rv_words_e2e | **red** | 204 | 3.1 | 3 |
| test_n_rv_words_e2e.run2 | **red** | 189 | 3.0 | 3 |
| test_n_siege_look_e2e.on_85539dd1 | PASS | 140 | 3.1 | 3 |
| test_n_time_e2e.on_85539dd1 | PASS | 262 | 3.2 | 3 |
| test_n_wading_e2e | PASS | 78 | 3.1 | 3 |
| test_n_week_e2e | PASS | 328 | 3.5 | 3 |
| test_onboarding_card_height | PASS | 8 | 0.3 | 3 |
| test_orientation_line | PASS | 31 | 2.1 | 3 |
| test_orientation_save_and_multislot | PASS | 41 | 2.1 | 3 |
| test_region_defeat_wake.on_5ab9c11b | PASS | 127 | 3.2 | 2 |
| test_region_plan | PASS | 61 | 2.1 | 3 |
| test_road_life_journey.on_5ab9c11b | PASS | 398 | 3.2 | 3 |
| test_road_life_model.on_5ab9c11b | PASS | 31 | 2.1 | 3 |
| test_save_released_formats | PASS | 47 | 2.1 | 3 |
| test_save_scale_recovery_and_migration | PASS | 5 | 0.2 | 3 |
| test_service_rules.on_5ab9c11b | PASS | 2 | 0 | 2 |
| test_settlement_actors | PASS | 35 | 2.1 | 3 |
| test_settlement_people.on_a3cfded7 | PASS | 36 | 2.1 | 3 |
| test_siege_host.on_5ab9c11b | PASS | 301 | 3.2 | 2 |
| test_siege_town.on_5ab9c11b | PASS | 222 | 3.1 | 2 |
| test_sink_chain.on_5ab9c11b | PASS | 31 | 2.1 | 3 |
| test_sk_finesse.on_c6f5dee3 | PASS | 367 | 3.3 | 2 |
| test_sk_finesse_keys.on_c6f5dee3 | PASS | 37 | 2.2 | 3 |
| test_sk_lore.on_c6f5dee3 | PASS | 264 | 3.4 | 2 |
| test_sk_lore_keys.on_c6f5dee3 | PASS | 40 | 2.1 | 3 |
| test_sk_might.on_c6f5dee3 | PASS | 246 | 3.3 | 3 |
| test_sk_wits.on_c6f5dee3 | PASS | 532 | 3.3 | 2 |
| test_sk_wits_keys.on_c6f5dee3 | PASS | 37 | 2.1 | 3 |
| test_sleep_frame.on_5ab9c11b | PASS | 252 | 3.4 | 2 |
| test_small_crown.on_5ab9c11b | PASS | 508 | 4.8 | 2 |
| test_three_crowns.on_5ab9c11b | PASS | 177 | 3.3 | 2 |
| test_toll_takers_strike.on_5ab9c11b | PASS | 748 | 3.2 | 2 |
| test_town_arena.on_5ab9c11b | PASS | 33 | 2.2 | 2 |
| test_town_bank.on_5ab9c11b | PASS | 31 | 2.2 | 2 |
| test_town_brew_live.on_5ab9c11b | PASS | 70 | 3.0 | 2 |
| test_town_crises.on_5ab9c11b | PASS | 27 | 2.2 | 1 |
| test_town_kinds1.on_a3cfded7 | PASS | 29 | 2.1 | 3 |
| test_town_kinds2 | PASS | 35 | 2.1 | 3 |
| test_town_kinds3 | PASS | 26 | 2.1 | 3 |
| test_town_matter.on_5ab9c11b | PASS | 32 | 2.2 | 2 |
| test_town_model.on_a3cfded7 | PASS | 28 | 2.1 | 3 |
| test_town_own | PASS | 27 | 2.1 | 3 |
| test_town_sizes.on_5ab9c11b | PASS | 28 | 2.2 | 2 |
| test_valley_site_dungeons_live_backend.on_85539dd1 | PASS | 52 | 2.1 | 3 |
| test_voice_names.on_5ab9c11b | PASS | 74 | 3.1 | 2 |
| test_voice_slips.on_5ab9c11b | PASS | 158 | 3.5 | 3 |
| test_w_dear_morning.on_5ab9c11b | PASS | 74 | 3.2 | 2 |
| test_w_ledger_law.on_5ab9c11b | PASS | 396 | 3.5 | 3 |
| test_w_watch_comes.on_5ab9c11b | PASS | 110 | 3.2 | 3 |
| test_war_brought.on_5ab9c11b | PASS | 344 | 3.5 | 2 |
| test_war_lose.on_5ab9c11b | PASS | 167 | 3.2 | 3 |
| test_war_march.on_5ab9c11b | PASS | 270 | 3.3 | 3 |
| test_war_recall.on_5ab9c11b | PASS | 163 | 3.1 | 3 |
| test_war_stay.on_5ab9c11b | PASS | 247 | 3.3 | 3 |
| test_war_walls.on_5ab9c11b | PASS | 359 | 3.1 | 2 |
| test_wide_bodies | PASS | 431 | 2.6 | 3 |
| test_wild_director.on_5ab9c11b | PASS | 27 | 2.1 | 3 |
| test_wild_encounters_journey.on_5ab9c11b | PASS | 234 | 3.1 | 2 |

test_n_audit2_e2e:
```
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```

test_n_audit2_e2e.on_81679b04:
```
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```

test_n_band_e2e:
```
  [FAIL] PLACES :: no tree or thicket within 8 m of any place, nest or ground -- crowded: ["wp:standing_stones(4, nearest 17.0 m (box (15.82759, 1.87, 14.04253)))", "deepwood_wolf_den(2, nearest 15.6 m (box (12.00744, 2.108, 11.38424)))"]
  [FAIL] PLACES :: from the road at the end of its way, each place the ground lets be seen is in view (13 of 14 ways) -- hidden: ["wp:fairy_ring from (129, 148): CraftCollision_54@(132,11.8,153),CraftCollision_54@(132,11.9,153),CraftCollision_54@(132,11.7,153),CraftCollision_54@(132,11.7,153)"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

test_n_rv_words_e2e:
```
  [FAIL] ASSIZE :: a shout from the stall is heard at the stall and not at the court (stale shouts do not bury the verdict) -- keeper 10 m from the player
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

test_n_rv_words_e2e.run2:
```
  [FAIL] ASSIZE :: a shout from the stall is heard at the stall and not at the court (stale shouts do not bury the verdict) -- keeper 10 m from the player
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```
