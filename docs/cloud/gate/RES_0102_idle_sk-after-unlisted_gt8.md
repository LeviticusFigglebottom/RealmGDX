# Result 0102_idle_sk-after-unlisted_gt8 (part, 15 to come, 20:02 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_barrow_nowhere_safe | PASS | 0 | 239 | 0 | 0 |
| test_biome_flora | **FAIL** | 1 | 534 | 0 | 0 |
| test_city_state | PASS | 0 | 103 | 0 | 1 |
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

**test_dress_countries** (rc=0, 143 s)
```
SUMMARY PASS (0 breaches in 108 settlements of 36 countries)
```

**Taken by GT8, 19:50 UTC: test_barrow_nowhere_safe, test_biome_flora, test_city_state, test_dress_countries, test_dungeon_space, test_hamlets_whole, test_home_plants, test_m2_fixes, test_place_finds, test_poi_setpieces, test_region_pages, test_cloak_under_board, test_unified_playable_audit, test_z_long_play, test_wave7_perf_certification, test_grand_full_game_e2e, test_life_led_to_cell, test_settle_arson, test_fall.** What is not named here is free.

GT8's idle work, behind every request: 19 suites that stand OUTSIDE CI's list (tools/ci/test_list_guard/unlisted.json), most of them because they were red on 25 December and "go into the full list when green". Asked here on SK's join 070e4a28: which of them are green by now? Left out: the collections whose parts are listed each by itself, and what only the owner's PC can judge.

**One by one:**

