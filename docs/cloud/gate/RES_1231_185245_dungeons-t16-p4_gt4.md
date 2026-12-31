# Result 1231_185245_dungeons-t16-p4_gt4 (part, 18:58 UTC, 1 to come)
- branch: claude/prod-dungeons-trial16-p4; run on 8e309001; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

test_db_barrow_e2e with -- --style=dodge --journey=1 and fixed-fps 60, as dungeons-t13 asked. It had begun before 1231_185542 (t17) took its place, and is run to its end.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_pieces | - | PASS | 97 | 3.4 | 0 | - | 8e309001 |

To come: test_db_barrow_e2e
