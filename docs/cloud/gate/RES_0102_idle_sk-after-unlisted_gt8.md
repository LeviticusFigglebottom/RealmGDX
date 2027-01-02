# Result 0102_idle_sk-after-unlisted_gt8 (part, 17 to come, 19:56 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_barrow_nowhere_safe | PASS | 0 | 239 | 0 | 0 |
| test_city_state | PASS | 0 | 103 | 0 | 1 |

**test_barrow_nowhere_safe** (rc=0, 239 s)
```
BARROW_NOWHERE_SAFE_SUMMARY: passed=2 failed=0
```

**test_city_state** (rc=0, 103 s)
```
SUMMARY 7 passed, 0 failed
```

**Taken by GT8, 19:50 UTC: test_barrow_nowhere_safe, test_biome_flora, test_city_state, test_dress_countries, test_dungeon_space, test_hamlets_whole, test_home_plants, test_m2_fixes, test_place_finds, test_poi_setpieces, test_region_pages, test_cloak_under_board, test_unified_playable_audit, test_z_long_play, test_wave7_perf_certification, test_grand_full_game_e2e, test_life_led_to_cell, test_settle_arson, test_fall.** What is not named here is free.

GT8's idle work, behind every request: 19 suites that stand OUTSIDE CI's list (tools/ci/test_list_guard/unlisted.json), most of them because they were red on 25 December and "go into the full list when green". Asked here on SK's join 070e4a28: which of them are green by now? Left out: the collections whose parts are listed each by itself, and what only the owner's PC can judge.

**One by one:**

