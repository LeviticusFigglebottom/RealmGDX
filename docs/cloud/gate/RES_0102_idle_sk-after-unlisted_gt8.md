# Result 0102_idle_sk-after-unlisted_gt8 (part, 14 to come, 20:03 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_barrow_nowhere_safe | PASS | 0 | 239 | 0 | 0 |
| test_biome_flora | **FAIL** | 1 | 534 | 0 | 0 |
| test_city_state | PASS | 0 | 103 | 0 | 1 |
| test_cloak_under_board | **FAIL** | 1 | 352 | 0 | 0 |
| test_dress_countries | PASS | 0 | 143 | 0 | 0 |

**test_barrow_nowhere_safe** (rc=0, 239 s)
```
BARROW_NOWHERE_SAFE_SUMMARY: passed=2 failed=0
```

**test_biome_flora** (rc=1, 534 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (8288be4f3ac26f11/11073, expected 3801b8f80fca9414/11077)
FAIL A the woods the game plants in Belorgard unchanged (123f9a3d13c6ac19/6155, expected 1aad5c7964da82fd/6150)
(tail)
ok   D the same page scattered twice gives the same flora, block for block
ok   D no shrub, stone or log of the page stands in a tree's foot (0 of 1052; set beside their trees on purpose: 1052)
ok   D the check finds each that is put there (1052 of 1052)
     page flora: { "juniper_snag": 64, "red_ledges": 32, "thornbush": 18, "hoodoo": 17, "hazel": 339, "holly": 174, "elm": 24, "ash_tree": 101, "oak_young": 80, "copper_beech": 39, "acacia": 33, "oak_b": 26, "lime_tree": 97, "birch_a": 45, "maple": 102, "oak_old": 34, "oak_dead_bark": 19, "amber_map
     Belorgard's rule on it: { "thicket": 91, "pine_a": 773, "rocks": 35, "pine_b": 779, "birch_a": 1888, "oak_b": 1099, "oak_a": 962, "deadfall": 6 }
     E kinds of far tree in one block: biome flora at most 16, mean 6.5; Belorgard's rule at most 3, mean 3.0
ok   E outlines of far tree over all 39 biomes: 26, a draw call each for the whole country (at most 30)
FAILS 2
```

**test_city_state** (rc=0, 103 s)
```
SUMMARY 7 passed, 0 failed
```

**test_cloak_under_board** (rc=1, 352 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 0.8 cm, calf -27.7 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, guard: a calf -inf cm through the cloth, as it was -27.7
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -6.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.6 cm, calf -2.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 3, 0.3)
  [PASS] CB2 heater, walk: a calf -6.2 cm through the cloth, as it was -2.6
  [PASS] CB1 heater, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 5); a calf -3.7 cm through the cloth below it; the board gave 0.05 to 0.12 rad; as it was 3 cells, 1.7 cm, calf -5.5 cm; of the gown 2 cells at most, 0.2 on the mean (were 1, 0.0)
  [PASS] CB2 heater, run: a calf -3.7 cm through the cloth, as it was -5.5
  [PASS] CB1 heater, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -16.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, back: a calf -16.7 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 1 cells of cloth before the shield, 3.2 cm (tick 6); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -23.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, sag: a calf -27.1 cm through the cloth, as it was -23.9
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [PASS] CB2 heater, roll_ahead: a calf -13.1 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 44 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [PASS] CB2 heater, roll_back: a calf 12.2 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [PASS] CB2 heater, roll_left: a calf -4.9 cm through the cloth, as it was 12.9
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -34.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, guard: a calf -34.2 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -6.9 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 6, 0.6)
  [PASS] CB2 kite, mail, walk: a calf -6.9 cm through the cloth, as it was -2.6
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 16); a calf 1.9 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.5 cm; of the gown 6 cells at most, 0.4 on the mean (were 1, 0.0)
  [PASS] CB2 kite, mail, run: a calf 1.9 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -10.5 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, back: a calf -10.5 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 2 cells of cloth before the shield, 5.4 cm (tick 16); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 11 cells, 9.0 cm, calf -24.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, sag: a calf -27.1 cm through the cloth, as it was -24.9
  [FAIL] CB1 kite, mail, roll_ahead: at most 143 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [PASS] CB2 kite, mail, roll_ahead: a calf -14.8 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 8.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [PASS] CB2 kite, mail, roll_back: a calf 8.8 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [PASS] CB2 kite, mail, roll_left: a calf -2.8 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -40.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 0 cells, 0.0 cm, calf -21.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, guard: a calf -40.7 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -12.6 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 3 cells, 1.2 cm, calf 4.5 cm; of the gown 0 cells at most, 0.0 on the mean (were 11, 1.6)
  [PASS] CB2 round, short woman, walk: a calf -12.6 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.4 cm (tick 9); a calf 0.4 cm through the cloth below it; the board gave 0.07 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.1 cm; of the gown 6 cells at most, 0.4 on the mean (were 2, 0.1)
  [PASS] CB2 round, short woman, run: a calf 0.4 cm through the cloth, as it was -3.1
  [PASS] CB1 round, short woman, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -23.8 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm; of the gown 0 cells at most, 0.0 on the mean (were 5, 0.3)
  [PASS] CB2 round, short woman, back: a calf -23.8 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.2 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 1 cells of cloth before the shield, 3.2 cm (tick 10); a calf -23.9 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 4 cells, 1.3 cm, calf -21.4 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, sag: a calf -23.9 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [PASS] CB2 round, short woman, roll_back: a calf 4.9 cm through the cloth, as it was 8.8
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
CLOAK_UNDER_BOARD_SUMMARY: passed=53 failed=11
```

**test_dress_countries** (rc=0, 143 s)
```
SUMMARY PASS (0 breaches in 108 settlements of 36 countries)
```

**Taken by GT8, 19:50 UTC: test_barrow_nowhere_safe, test_biome_flora, test_city_state, test_dress_countries, test_dungeon_space, test_hamlets_whole, test_home_plants, test_m2_fixes, test_place_finds, test_poi_setpieces, test_region_pages, test_cloak_under_board, test_unified_playable_audit, test_z_long_play, test_wave7_perf_certification, test_grand_full_game_e2e, test_life_led_to_cell, test_settle_arson, test_fall.** What is not named here is free.

GT8's idle work, behind every request: 19 suites that stand OUTSIDE CI's list (tools/ci/test_list_guard/unlisted.json), most of them because they were red on 25 December and "go into the full list when green". Asked here on SK's join 070e4a28: which of them are green by now? Left out: the collections whose parts are listed each by itself, and what only the owner's PC can judge.

**One by one:**

