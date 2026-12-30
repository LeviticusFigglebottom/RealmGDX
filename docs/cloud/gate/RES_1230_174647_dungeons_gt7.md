# RES 1230_174647_dungeons_gt7
- **FINAL**, GT7, 2026-12-30 18:43 UTC. claude/prod-dungeons-r29, **on 696a8a6a2** (before the reading curve), the half for another machine. **Taken by GT7, 17:53 UTC: test_db_bots on 696a8a6a2.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **BT5 is red on 696a8a6a2 too, before the reading curve: so it is not the curve's.** Whether it is older than the bots' change is what the run on b7c48b20f says (GT4). The two runs part early: the first dies in L0R01 at 79 s, the second does not. Only one run of the suite, with up to 2 others beside; it has no `--fixed-fps` in its call. BT5 whole:

```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "supplies_used: 3 vs 4", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_parried: 2 vs 4", "spent: { \"walk\": 48, \"fight\": 33, \"solve\": 20, \"use\": 4, \"look\": 0, \"mend\": 5, \"wait\": 20 } vs { \"walk\": 27, \"fight\": 34, \"solve\": 6, \"use\": 0, \"look\": 0, \"mend\": 7, \"wait\": 20 }", "falls: [{ &\"level\": 0, &\"room\": \"L0R01\", &\"by\": [\"Wigmund the Oath-Keeper:17%\"], &\"lord\": true, &\"at_s\": 79, &\"kit\": { \"healing_draught\": 2, \"bandages\": 4 }, &\"blows\": [\"restless_ghost blocked 3 at 33.2\", \"restless_ghost parried 0 at 35.0\", \"skeleton blocked 3 at 47.7\", \"skeleton blocked 3 at 50.0\", \"skeleton blocked 3 at 51.5\", \"barrow_wight blocked 1 at 71.4\", \"barrow_wight hit 18 at 73.7\", \"barrow_wight hit 30 at 76.8\", \"barrow_wight hit 8 at 77.0\", \"barrow_wight downed 6 at 78.5\"], &\"before\": { &\"at_s\": 67, &\"hp\": 63, &\"kit\": { \"healing_draught\": 3, \"bandages\": 4 } }, &\"lord_blows\": [{ &\"t\": 71.4, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"blocked\", &\"lost\": 1, &\"hp\": 62, &\"shown_s\": 0.75, &\"read\": true, &\"how\": \"block\", &\"breath\": 83, &\"busy\": true, &\"counter\": false, &\"dark\": false }, { &\"t\": 73.7, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"hit\", &\"lost\": 18, &\"hp\": 43, &\"shown_s\": 0.7, &\"read\": false, &\"how\": \"dodge\", &\"breath\": 75, &\"busy\": true, &\"counter\": false, &\"dark\": false }, { &\"t\": 76.8, &\"lord\": true, &\"stroke\": \"sweep\", &\"res\": \"hit\", &\"lost\": 30, &\"hp\": 13, &\"shown_s\": 2.2, &\"read\": true, &\"how\": \"dodge\", &\"breath\": 55, &\"busy\": true, &\"counter\": true, &\"dark\": false }, { &\"t\": 77.0, &\"lord\": false, &\"stroke\": \"barrow_wight#1\", &\"res\": \"hit\", &\"lost\": 8, &\"hp\": 6, &\"shown_s\": 0.7, &\"read\": true, &\"how\": \"block\", &\"breath\": 47, &\"busy\": true, &\"counter\": false, &\"dark\": true }, { &\"t\": 78.5, &\"lord\": true, &\"stroke\": \"\", &\"res\": \"downed\", &\"lost\": 6, &\"hp\": 0, &\"shown_s\": 0.0, &\"read\": false, &\"how\": \"\", &\"breath\": -1, &\"busy\": false, &\"counter\": false, &\"dark\": true }], \"up_s\": 78.5067530943785, \"up_hp\": 0.85, \"back_s\": 34 }] vs <null>"]
```

## Red
- `test_db_bots` rc 1, 1091 s, 0 SCRIPT ERROR, peak 4458 MB, 1 beside at start
    - [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "supplies_used: 3 vs 4", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_parried: 2 vs 4", "spent: { \"walk\": 48, \"fight\": 33, \"solve\": 20, \"use\": 4, \"look\": 0, \"mend\": 5, \"wait\": 20 } vs { \"walk\": 27, \"figh
    - SUMMARY: 23/24 PASS, 1 FAIL (1056117 ms)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
