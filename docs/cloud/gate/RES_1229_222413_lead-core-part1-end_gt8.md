# Result 1229_222413_lead-core-part1-end_gt8 (10 answered, 2 to come, 30 December 05:06 UTC, by GT8)
- branch: claude/cloud-z-r29@6cde8006; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_wild_country_places, test_z_belorgard_fit. Waiting: nothing.

**Taken by GT8, 03:53 UTC, of part 1 (GT3's), from its end upwards, rows 667 to 1081:** test_n_upland_e2e test_n_mixed_week_e2e test_n_villages_e2e test_db_posts test_w_table_live test_free_goal test_z_belorgard_fit test_keys_random_walk_3 test_story_play_wild_2 test_story_play_past_2 test_story_anchor_reach test_wild_country_places

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_db_posts | PASS | 0 | 821 | 0 | 0 |
| test_free_goal | PASS | 0 | 335 | 0 | 1 |
| test_keys_random_walk_3 | PASS | 0 | 593 | 0 | 0 |
| test_n_mixed_week_e2e | PASS | 0 | 1641 | 0 | 1 |
| test_n_upland_e2e | PASS | 0 | 707 | 0 | 0 |
| test_n_villages_e2e | PASS | 0 | 251 | 0 | 1 |
| test_story_anchor_reach | PASS | 0 | 998 | 0 | 1 |
| test_story_play_past_2 | PASS | 0 | 567 | 0 | 0 |
| test_story_play_wild_2 | PASS | 0 | 970 | 0 | 0 |
| test_w_table_live | PASS | 0 | 390 | 0 | 0 |

**test_db_posts** (rc=0, 821 s)
```
SUMMARY: 23/23 PASS, 0 FAIL (782842 ms)
```

**test_free_goal** (rc=0, 335 s)
```
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_keys_random_walk_3** (rc=0, 593 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 7 passed, 0 failed ===
```

**test_n_mixed_week_e2e** (rc=0, 1641 s)
```
test_n_mixed_week_e2e: 7 passed, 0 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_n_upland_e2e** (rc=0, 707 s)
```
test_n_upland_e2e: 10 passed, 0 failed
```

**test_n_villages_e2e** (rc=0, 251 s)
```
N_VILLAGES_E2E_SUMMARY: passed=6 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_story_anchor_reach** (rc=0, 998 s)
```
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_story_play_past_2** (rc=0, 567 s)
```
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_wild_2** (rc=0, 970 s)
```
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_w_table_live** (rc=0, 390 s)
```
W TABLE: 26 passed, 0 failed
```
