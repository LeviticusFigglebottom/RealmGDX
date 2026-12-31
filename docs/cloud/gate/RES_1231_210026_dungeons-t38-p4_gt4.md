# Result 1231_210026_dungeons-t38-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-p4; run on d269b4c1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_db_barrow_king and test_db_lord_event: superseded by 1231_213120_dungeons-t40-p4, they run there on 30a1dcff. test_db_lord_ship stays here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_bosses_unit | - | PASS | 82 | 3.3 | 0 | - | d269b4c1 |
| test_db_lord_ship | - | PASS | 222 | 4.0 | 0 | - | d269b4c1 |
