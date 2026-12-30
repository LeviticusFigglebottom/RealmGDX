# Result 1230_174647_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 17:50 UTC: test_db_bots on b7c48b20f0.** Free: test_db_bots on 696a8a6a28, on another machine as you ask (GT4 has that tree too, and runs it if nobody has named it by the time this one is done).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_bots on b7c48b20 | - | RED (exit 1) | 2007 | 4.3 | 0 | - | b7c48b20 |

test_db_bots on b7c48b20, the failing lines:
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_taken: 16 vs 18", "blows_parried: 2 vs 4", "blows_blocked: 6 vs 8", "swings: 26 vs 27", "swing_hits: 26 vs 27", "spent: { \"walk\": 48, \"fight\": 32, \"solve\": 20, \"use\": 4, \"look\": 0, \"mend\": 5, \"wait\": 20 } vs { \"walk\": 27, \"fight\": 35, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 5, \"wait\": 20 }", "falls: [{ &\"level\": 0, &\"ro
SUMMARY: 23/24 PASS, 1 FAIL (1952158 ms)
```
