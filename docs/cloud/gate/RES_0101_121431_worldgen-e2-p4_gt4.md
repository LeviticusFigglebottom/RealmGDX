# Result 0101_121431_worldgen-e2-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try49-p4; run on fdab99e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 7 pass, 0 not green; SCRIPT ERROR 0

**GT4 has test_quarter_things, test_common_rules, test_culture_halls, test_second_mouths, test_db_mouths, test_great_towers, test_street_net.** Free: test_hamlets_whole, test_settlement_people, test_seats, test_quarters, test_house_trades, test_town_duties.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_things | - | PASS | 97 | 3.6 | 0 | - | fdab99e1 |
| test_second_mouths | - | PASS | 373 | 3.8 | 0 | - | fdab99e1 |
| test_common_rules | - | PASS | 42 | 3.6 | 0 | - | fdab99e1 |
| test_great_towers | - | PASS | 66 | 3.6 | 0 | - | fdab99e1 |
| test_culture_halls | - | PASS | 148 | 3.6 | 0 | - | fdab99e1 |
| test_street_net | - | PASS | 173 | 3.6 | 0 | - | fdab99e1 |
| test_db_mouths | - | PASS | 1003 | 3.8 | 0 | - | fdab99e1 |

test_db_mouths, the lines asked for:
```
SUMMARY: 25/25 PASS, 0 FAIL
```
