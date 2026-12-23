# Result 1223_155637_one-playtest3_f (final, 19:41 UTC, by GT5; 44 of 44)
- taken by GT5, 2026-12-23 18:27 UTC
- branch: claude/pc-playtest3 @ c6f5dee3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside
- **The lead's share for GT5 (INBOX 13:24 ET): core rows 420 (test_db_loot_rules) to 457 (test_n_month_e2e)**, counted as in the other parts: the list of b39e1a4d, 457 rows, the five static checks first. The long suites go first. A red one runs once more alone, then on claude/one 818bd4e47.
- **On c6f5dee3: test_n_month_e2e, test_n_week_e2e, test_db_loot_rules, test_db_loot_roller, test_db_loot_ten, test_db_loot_reach, test_n_mixed_week_e2e, test_db_bots, test_n_fights_e2e. Every other row runs on the frozen tree 5ab9c11b** (lead, 13:48 ET), from 18:50 UTC on.

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_month_e2e | PASS | 258 | 3.1 | 0 | 1 |
| test_n_week_e2e | PASS | 451 | 3.4 | 0 | 1 |
| test_db_loot_rules | PASS | 1 | 0.0 | 0 | 0 |
| test_db_loot_roller | PASS | 46 | 2.2 | 0 | 0 |
| test_db_loot_ten | PASS | 63 | 1.9 | 0 | 0 |
| test_db_loot_reach | PASS | 212 | 3.7 | 0 | 1 |
| test_n_fights_e2e | PASS | 1665 | 3.4 | 0 | 1 |
| test_db_bots | PASS | 619 | 2.9 | 0 | 0 |
| test_l10n_locale_pack_override | PASS | 37 | 2.1 | 0 | 1 |
| test_m12_structure_registry_planner_coverage | PASS | 37 | 2.2 | 0 | 1 |
| test_m13_sdk_scaffold_roundtrip | PASS | 39 | 2.1 | 0 | 1 |
| test_n_land_unit | PASS | 42 | 2.1 | 0 | 0 |
| test_n_land_e2e | PASS | 168 | 3.3 | 0 | 2 |
| test_n_needs_unit | PASS | 40 | 2.1 | 0 | 0 |
| test_w_ledger_land | PASS | 188 | 3.4 | 0 | 1 |
| test_n_home_unit | PASS | 35 | 2.1 | 0 | 0 |
| test_n_needs_e2e | PASS | 204 | 3.4 | 0 | 2 |
| test_n_home_e2e | PASS | 198 | 3.4 | 0 | 2 |
| test_n_mixed_week_e2e | PASS | 1815 | 3.1 | 0 | 1 |
| test_n_water_rules | PASS | 75 | 3.1 | 0 | 1 |
| test_n_family_unit | PASS | 85 | 3.2 | 0 | 2 |
| test_n_fix_barrel_dog | **red** (exit 5) | 125 | 3.2 | 0 | 1 |
| test_n_weave_unit | PASS | 34 | 2.1 | 0 | 0 |
| test_n_water_e2e | PASS | 291 | 3.5 | 0 | 2 |
| test_n_family_e2e | PASS | 363 | 3.7 | 0 | 2 |
| test_n_healer_e2e | PASS | 117 | 3.2 | 0 | 1 |
| test_n_siege_look_e2e | PASS | 103 | 3.0 | 0 | 1 |
| test_n_weave_e2e | PASS | 314 | 3.6 | 0 | 2 |
| test_n_time_e2e | PASS | 217 | 3.3 | 0 | 1 |
| test_n_cards_e2e | PASS | 106 | 3.1 | 0 | 1 |
| test_n_rv_plots_e2e | PASS | 132 | 3.1 | 0 | 1 |
| test_n_rv_words_e2e | PASS | 260 | 3.0 | 0 | 1 |
| test_n_wading_e2e | PASS | 86 | 3.2 | 0 | 1 |
| test_n_audit2_e2e | **red** (exit 1) | 151 | 3.1 | 0 | 1 |
| test_n_band_e2e | **red** (exit 2) | 323 | 3.1 | 0 | 1 |
| test_n_away_markets | PASS | 36 | 2.1 | 0 | 0 |
| test_n_battle_rest_e2e | PASS | 82 | 3.2 | 0 | 1 |
| test_n_fix_barrel_dog_on_818bd4e4 | **red** (exit 5) | 111 | 3.1 | 0 | 1 |
| test_n_orders_e2e | PASS | 139 | 3.4 | 0 | 1 |
| test_n_audit2_e2e_on_818bd4e4 | **red** (exit 5) | 131 | 3.1 | 0 | 1 |
| test_n_band_e2e_on_818bd4e4 | **red** (exit 3) | 319 | 3.0 | 0 | 1 |
| test_n_fix_barrel_dog_again_alone | **red** (exit 5) | 95 | 3.1 | 0 | 1 |
| test_n_audit2_e2e_again_alone | **red** (exit 1) | 134 | 3.0 | 0 | 1 |
| test_n_band_e2e_again_alone | **red** (exit 2) | 311 | 3.1 | 0 | 1 |



### test_n_fix_barrel_dog: failing lines
```
  [FAIL] BARREL :: walking up (keys), the HUD names the barrel -- HUD '[@interact] Speak with Emeric of Pellenford' at 15:12
  [FAIL] BARREL :: E opens the barrel's card and no time passes (no room, no sleep) -- card 'A name you put down' clock +0 min
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (1): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [FAIL] AGREE :: arriving at the barrel and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_audit2_e2e: failing lines
```
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```

### test_n_band_e2e: failing lines
```
  [FAIL] PLACES :: no tree or thicket within 8 m of any place, nest or ground -- crowded: ["wp:standing_stones(4, nearest 17.0 m (box (15.82759, 1.87, 14.04253)))", "deepwood_wolf_den(2, nearest 15.6 m (box (12.00744, 2.108, 11.38424)))"]
  [FAIL] PLACES :: from the road at the end of its way, each place the ground lets be seen is in view (13 of 14 ways) -- hidden: ["wp:fairy_ring from (129, 148): CraftCollision_54@(132,11.8,153),CraftCollision_54@(132,11.9,153),CraftCollision_54@(132,11.7,153),CraftCollision_54@(132,11.7,153)"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_fix_barrel_dog_on_818bd4e4: failing lines
```
  [FAIL] BARREL :: walking up (keys), the HUD names the barrel -- HUD '[@interact] Speak with Emeric of Pellenford' at 15:11
  [FAIL] BARREL :: E opens the barrel's card and no time passes (no room, no sleep) -- card 'A name you put down' clock +1 min
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (1): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [FAIL] AGREE :: arriving at the barrel and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +1
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_audit2_e2e_on_818bd4e4: failing lines
```
  [FAIL] BARREL_E :: under the barrel's words E opens the barrel, though somebody stepped nearer as the key went down -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [FAIL] SET :: E at the barrel opens its card -- HUD '[@interact] Speak with Emeric of Pellenford' card 'A name you put down'
  [FAIL] SET :: after the click the set plays: its first line on the card, less than the hour gone -- clock +0 lines 0 card 'A name you put down'
  [FAIL] SET :: at its end: the hour passed, 4 lines said, tips paid -- clock +0 over 0.0 s, lines [], purse +0
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```

### test_n_band_e2e_on_818bd4e4: failing lines
```
  [FAIL] PLACES :: no tree or thicket within 8 m of any place, nest or ground -- crowded: ["wp:standing_stones(4, nearest 17.0 m (box (15.82759, 1.87, 14.04253)))", "deepwood_wolf_den(2, nearest 15.6 m (box (12.00744, 2.108, 11.38424)))"]
  [FAIL] PLACES :: from the road at the end of its way, each place the ground lets be seen is in view (13 of 14 ways) -- hidden: ["wp:fairy_ring from (129, 148): CraftCollision_54@(132,11.8,153),CraftCollision_54@(132,11.9,153),CraftCollision_54@(132,11.7,153),CraftCollision_54@(132,11.7,153)"]
  [FAIL] FIGHT :: E beside Maren in the fight opens no follower's card -- pressed []
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_fix_barrel_dog_again_alone: failing lines
```
  [FAIL] BARREL :: walking up (keys), the HUD names the barrel -- HUD '[@interact] Speak with Emeric of Pellenford' at 15:11
  [FAIL] BARREL :: E opens the barrel's card and no time passes (no room, no sleep) -- card 'A name you put down' clock +0 min
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (1): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [FAIL] AGREE :: arriving at the barrel and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +1
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '' card '' clock +0
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_audit2_e2e_again_alone: failing lines
```
  [FAIL] BARREL_E :: planted: the old rule eats the press -- no barrel words: '[@interact] Speak with Emeric of Pellenford'
  [PASS] ERRORS :: 0 SCRIPT ERROR -- []
```

### test_n_band_e2e_again_alone: failing lines
```
  [FAIL] PLACES :: no tree or thicket within 8 m of any place, nest or ground -- crowded: ["wp:standing_stones(4, nearest 17.0 m (box (15.82759, 1.87, 14.04253)))", "deepwood_wolf_den(2, nearest 15.6 m (box (12.00744, 2.108, 11.38424)))"]
  [FAIL] PLACES :: from the road at the end of its way, each place the ground lets be seen is in view (13 of 14 ways) -- hidden: ["wp:fairy_ring from (129, 148): CraftCollision_54@(132,11.8,153),CraftCollision_54@(132,11.9,153),CraftCollision_54@(132,11.7,153),CraftCollision_54@(132,11.7,153)"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

## Notes
- SCRIPT ERROR: none so far; a 1 in that column would be the suites' own row 'ERRORS :: 0 SCRIPT ERROR in the run', which the counter took for one (put right).
- test_n_audit2_e2e and test_n_band_e2e are red in the rows GT3 explained in part b: BARREL_E is the test's own plant (Emeric of Pellenford stands nearer than the barrel), the two PLACES rows are as on claude/one 022f0390. test_n_rv_words_e2e, red there, is green here. **test_n_fix_barrel_dog is the same Emeric, but there it is the game's own row: at 15:12 the player walks up to the performer's barrel by keys and the key offers to speak with Emeric, not the barrel.** The runs on 818bd4e47 and the second runs follow.
- **All 38 rows have run: 35 green, 3 red, none new.** test_n_fix_barrel_dog has the same five rows red on 818bd4e47; test_n_audit2_e2e is worse there (five rows, here one: this tree mends four). test_n_band_e2e on 818bd4e47 runs now; then each once more alone.
- test_n_band_e2e on 818bd4e47: the same two PLACES rows, and FIGHT (Maren) red there as well, mended here. So all three reds are the trunk's.
- test_n_fix_barrel_dog alone on the box: the same five rows. test_n_band_e2e's second run has jobs beside it: its reds are places, not times, and the same in every run.
- Second runs done, the same rows red. **Rows 420 to 457 are finished: 35 green; test_n_fix_barrel_dog, test_n_audit2_e2e, test_n_band_e2e red, all three on 818bd4e47 too.**
