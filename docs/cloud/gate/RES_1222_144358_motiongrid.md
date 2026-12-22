# Result 1222_144358_motiongrid
- branch: claude/fix-prop-solids @ 1418de3a78cbfc29252c68f69d1cf8ee39afcde2; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME
- union with REQ_1222_141603 (adds test_life_companions, data_tools)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_wild_monsters | PASS | 9 | direct |
| test_m_warband_live | PASS 40/40 | 74 | direct |
| test_m_battle_live | PASS | 160 | direct |
| test_walk_round_live | **FAIL 13/14** | 173 | CAMP struck, still |
| test_ws5b_watch_pursuit | PASS | 109 | |
| test_life_companions | PASS 11/11 | 252 | LC4 fixed again |
| test_valley_life | PASS 17/17 (2 rows) | 168 | |
| data_tools | PASS 76/76 | 493 | |

```
test_walk_round_live  [FAIL] CAMP struck -- 44 boxes left
```
Same 44 boxes as on 8f4b4379 and prod-motion-roads d4070c4a; it passed on cc0a5df6 (14/14).

- SCRIPT ERROR: 0; engine orphans: none reported
