# Result 1230_170211_dungeons_gt12 (part, 12 to come, by GT12, 18:18 UTC)
- branch: claude/prod-dungeons-r29 @ 6edb44ee05; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 2 not, 12 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_barrow_road_seed11, test_barrow_road_seed12, test_barrow_road_seed13, test_barrow_road_seed14, test_barrow_road_seed15, test_barrow_road_seed16, test_barrow_road_seed17, test_barrow_road_seed18, test_barrow_road_seed19, test_barrow_road_seed20, test_db_boss_duels.again, test_db_bots.again.** What is not named here or below is free.

**BT9 (new):**
```
  [PASS] BT9 nothing is read before it can be seen, 0.4 s less often than 0.7 s, 1.2 s oftener -- 0.13 0.35 0.60
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_db_boss_duels | 6edb44ee | **FAIL** rc=1 | 992 | 5.2 | 0 | 1 |
| test_db_bots | 6edb44ee | **FAIL** rc=1 | 1310 | 4.3 | 0 | 1 |
| test_db_first_room | 6edb44ee | pass | 947 | 4.6 | 0 | 2 |
| test_last_procession | 6edb44ee | pass | 68 | 3.7 | 0 | 2 |

**test_db_boss_duels** @ 6edb44ee (rc=1, 992 s)
```
  [FAIL] DD2 the one who does not loses to every boss -- ["forge_thrall:won", "rime_wight:won"]
SUMMARY: 9/10 PASS, 1 FAIL
```

**test_db_bots** @ 6edb44ee (rc=1, 1310 s)
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["blows_taken: 14 vs 15", "blows_blocked: 1 vs 2", "swings: 25 vs 26", "swing_hits: 25 vs 26", "spent: { \"walk\": 27, \"fight\": 29, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 9, \"wait\": 20 } vs { \"walk\": 27, \"fight\": 30, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 9, \"wait\": 20 }"]
SUMMARY: 24/25 PASS, 1 FAIL (1263688 ms)
```
