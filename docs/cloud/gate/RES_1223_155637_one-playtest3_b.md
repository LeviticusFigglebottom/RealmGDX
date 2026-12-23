# Result 1223_155637_one-playtest3_b (part, 205 to come, 18:19 UTC, by GT3)
- branch: claude/pc-playtest3 @ b39e1a4d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_fix_companions is 11 of 11 on b39e1a4d:** 060583e7 ("Whoever he stops before answers him") mends what was red on 81679b04. The shield's mend e701ce6a is in as well.

**test_n_audit2_e2e 10 of 11: BARREL_E, a row about the test's own plant** ("the old rule eats the press"): at the barrel the key has "[@interact] Speak with Emeric of Pellenford" and no words of the barrel. **The same on 81679b04, so 060583e7 did not bring it.** Emeric stands nearer than the barrel when the plant is tried; the game's own rows are green.

**test_n_band_e2e, two old rows (PLACES: a thicket too near the standing stones and the wolf den; the fairy ring hidden from its road by one box), word for word as on claude/one 022f0390** (1223_150447_people). The FIGHT row that was new in batch 5's line is green here: 060583e7 mends it too.

**test_n_rv_words_e2e 22 of 23, ASSIZE:** "a shout from the stall is heard at the stall and not at the court", the keeper was 10 m from the player, twice alike. A shout carries 14 m (`barks.hearing`, valley_deeds_presenter.gd:747), and after the verdict he stands 10 m from the stall: by its own rule the game is right to let him hear it, the row wants a place further off than he is here. Not seen in another answer; whether it is new I have not tested.

**Which commit a row ran on:** rows without a suffix ran on b39e1a4d, `.on_a3cfded7` and `.on_85539dd1` on those (lead, 12:02 and 12:36 ET). From 17:40 UTC on everything runs on 85539dd1. The new core row test_town_at_peace is in GT7's half.
**To be repeated on 85539dd1 at the end,** since they touch the rig, the warband, encounter_actor, dungeon paths or bosses: db_bosses_unit, fix_companions, n_fights_e2e, n_band_e2e, n_battle_rest_e2e, n_orders_e2e, wide_bodies, settlement_actors, m_caravan_road, and n_audit2_e2e for its red row.

32 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_fix_companions, test_n_audit2_e2e, test_n_audit2_e2e.on_81679b04, test_n_band_e2e, test_n_battle_rest_e2e, test_n_cards_e2e, test_n_fights_e2e, test_n_healer_e2e.on_85539dd1, test_n_mixed_week_e2e, test_n_month_e2e, test_n_orders_e2e, test_n_rv_plots_e2e, test_n_rv_words_e2e, test_n_rv_words_e2e.run2, test_n_siege_look_e2e.on_85539dd1, test_n_time_e2e.on_85539dd1, test_n_wading_e2e, test_n_week_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_bosses_unit | PASS | 29 | 2.2 | 3 |
| test_fix_companions | PASS | 201 | 3.1 | 3 |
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
| test_region_plan | PASS | 61 | 2.1 | 3 |
| test_save_released_formats | PASS | 47 | 2.1 | 3 |
| test_save_scale_recovery_and_migration | PASS | 5 | 0.2 | 3 |
| test_settlement_actors | PASS | 35 | 2.1 | 3 |
| test_settlement_people.on_a3cfded7 | PASS | 36 | 2.1 | 3 |
| test_town_kinds1.on_a3cfded7 | PASS | 29 | 2.1 | 3 |
| test_town_kinds2 | PASS | 35 | 2.1 | 3 |
| test_town_kinds3 | PASS | 26 | 2.1 | 3 |
| test_town_model.on_a3cfded7 | PASS | 28 | 2.1 | 3 |
| test_town_own | PASS | 27 | 2.1 | 3 |
| test_valley_site_dungeons_live_backend.on_85539dd1 | PASS | 52 | 2.1 | 3 |
| test_wide_bodies | PASS | 431 | 2.6 | 3 |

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
