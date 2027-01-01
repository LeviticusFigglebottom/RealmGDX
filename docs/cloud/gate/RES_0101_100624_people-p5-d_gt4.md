# Result 0101_100624_people-p5-d_gt4 (part, 10:38 UTC, 2 to come)
- branch: claude/prod-people-p5; run on 451cd799; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_talk_menu: superseded by 0101_101855_people-p5-e, see there (9a647eef).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_followups | --fixed-fps 60 | PASS | 73 | 5.5 | 0 | - | 451cd799 |
| test_hamlet_play | - | PASS | 1294 | 6.2 | 0 | 2 | 451cd799 |

To come: test_hamlet_book, test_errands_walked
