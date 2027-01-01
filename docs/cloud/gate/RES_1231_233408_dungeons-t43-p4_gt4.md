# Result 1231_233408_dungeons-t43-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-p4; run on 9b388352; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 7 pass, 0 not green; SCRIPT ERROR 0

taken by GT4: test_every_script_loads, test_db_barrow_king, test_barrow_end, test_barrow_mouth, test_db_bosses_unit, test_db_lord_event, test_db_lord_ship. The rest is free unless another page names it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 249 | 3.3 | 0 | - | 9b388352 |
| test_db_barrow_king | - | PASS | 284 | 3.9 | 0 | - | 9b388352 |
| test_barrow_end | - | PASS | 245 | 4.6 | 0 | - | 9b388352 |
| test_db_bosses_unit | - | PASS | 76 | 3.3 | 0 | - | 9b388352 |
| test_barrow_mouth | - | PASS | 330 | 4.9 | 0 | - | 9b388352 |
| test_db_lord_ship | - | PASS | 160 | 3.9 | 0 | - | 9b388352 |
| test_db_lord_event | - | PASS | 1039 | 3.8 | 0 | - | 9b388352 |

test_db_barrow_king, the lines asked for:
```
SUMMARY: 40/40 PASS, 0 FAIL
```

test_db_bosses_unit, the lines asked for:
```
SUMMARY: 47/47 PASS, 0 FAIL
```

test_db_lord_ship, the lines asked for:
```
SUMMARY: 27/27 PASS, 0 FAIL
```

test_db_lord_event, the lines asked for:
```
SUMMARY: 49/49 PASS, 0 FAIL
```
