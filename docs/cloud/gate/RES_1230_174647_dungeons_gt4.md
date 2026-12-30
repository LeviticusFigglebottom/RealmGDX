# Result 1230_174647_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**BT5 is red on b7c48b20f0 too: it is older than the bots' change.** 23 of 24, BT5 the only red, 0 SCRIPT ERROR (2007 s, two games beside). So neither the bots nor the reading curve brought it (GT7 has it red on 696a8a6a28).

Two things beside it, for the search:

- **It does not look like chance.** On both commits, on two machines, the FIRST run falls to the lord in L0R01 (at 78 s here, 79 s at GT7) and takes 2.2 min with 6 revisits, and the SECOND does not fall and takes 1.6 min with 2. A run that differs by luck would not split the same way twice. It points at something the first run leaves behind, or finds not yet there, within the process (a guess from the two tables, not tried).
- **It was green on 6cde800629** (GT14, RES_1229_222413_lead-core_gt14.md, 29 Dec, 1 run). That commit is no ancestor of b7c48b20f0, so it only says that the suite can be green, not where the change lies.

BT5, whole:
```
[FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_taken: 16 vs 18", "blows_parried: 2 vs 4", "blows_blocked: 6 vs 8", "swings: 26 vs 27", "swing_hits: 26 vs 27", "spent: { \"walk\": 48, \"fight\": 32, \"solve\": 20, \"use\": 4, \"look\": 0, \"mend\": 5, \"wait\": 20 } vs { \"walk\": 27, \"fight\": 35, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 5, \"wait\": 20 }", "falls: [{ &\"level\": 0, &\"room\": \"L0R01\", &\"by\": [\"Wigmund the Oath-Keeper:17%\", \"Mummy:100%\"], &\"lord\": true, &\"at_s\": 78, &\"kit\": { \"healing_draught\": 2, \"bandages\": 4 }, &\"blows\": [\"restless_ghost blocked 3 at 33.2\", \"restless_ghost parried 0 at 35.0\", \"skeleton blocked 3 at 47.7\", \"skeleton blocked 3 at 50.0\", \"skeleton blocked 3 at 51.5\", \"barrow_wight blocked 1 at 71.4\", \"barrow_wight hit 18 at 73.7\", \"barrow_wight hit 30 at 76.8\", \"barrow_wight hit 8 at 77.0\", \"barrow_wight downed 6 at 78.4\"], &\"before\": { &\"at_s\": 67, &\"hp\": 63, &\"kit\": { \"healing_draught\": 3, \"bandages\": 4 } }, &\"lord_blows\": [{ &\"t\": 71.4, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"blocked\", &\"lost\": 1, &\"hp\": 62, &\"shown_s\": 0.75, &\"read\": true, &\"how\": \"block\", &\"breath\": 83, &\"busy\": true, &\"counter\": false, &\"dark\": false }, { &\"t\": 73.7, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"hit\", &\"lost\": 18, &\"hp\": 43, &\"shown_s\": 0.7, &\"read\": false, &\"how\": \"dodge\", &\"breath\": 75, &\"busy\": true, &\"counter\": false, &\"dark\": false }, { &\"t\": 76.8, &\"lord\": true, &\"stroke\": \"sweep\", &\"res\": \"hit\", &\"lost\": 30, &\"hp\": 13, &\"shown_s\": 2.2, &\"read\": true, &\"how\": \"dodge\", &\"breath\": 55, &\"busy\": true, &\"counter\": true, &\"dark\": false }, { &\"t\": 77.0, &\"lord\": false, &\"stroke\": \"barrow_wight#1\", &\"res\": \"hit\", &\"lost\": 8, &\"hp\": 6, &\"shown_s\": 0.7, &\"read\": true, &\"how\": \"block\", &\"breath\": 47, &\"busy\": true, &\"counter\": false, &\"dark\": true }, { &\"t\": 78.4, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"downed\", &\"lost\": 6, &\"hp\": 0, &\"shown_s\": 0.0, &\"read\": false, &\"how\": \"\", &\"breath\": -1, &\"busy\": false, &\"counter\": false, &\"dark\": true }], \"up_s\": 78.3567530943785, \"up_hp\": 0.85, \"back_s\": 34 }] vs <null>"]
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_bots on b7c48b20 | - | RED (exit 1) | 2007 | 4.3 | 0 | - | b7c48b20 |

test_db_bots on b7c48b20, the failing lines:
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_taken: 16 vs 18", "blows_parried: 2 vs 4", "blows_blocked: 6 vs 8", "swings: 26 vs 27", "swing_hits: 26 vs 27", "spent: { \"walk\": 48, \"fight\": 32, \"solve\": 20, \"use\": 4, \"look\": 0, \"mend\": 5, \"wait\": 20 } vs { \"walk\": 27, \"fight\": 35, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 5, \"wait\": 20 }", "falls: [{ &\"level\": 0, &\"ro
SUMMARY: 23/24 PASS, 1 FAIL (1952158 ms)
```
