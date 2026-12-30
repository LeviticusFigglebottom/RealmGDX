# Result 1230_192806_dungeons-bk5_gt4 (part, 19:52 UTC, 3 to come)
- branch: claude/prod-dungeons-r29; run on b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**GT4 has all four shas, in the order asked, on one machine.** b7c48b20f0: **green, 28 of 28,** BK5 and BF1 too, 0 SCRIPT ERROR (its lines come with the others). To come: 3cd6d29b78, 6edb44ee05, 5060b25c1b; they stand behind the two walks of 1230_195100, which tonight's preview waits for.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king on b7c48b20 | - | PASS | 167 | 3.7 | 0 | - | b7c48b20 |

To come: test_db_barrow_king on 3cd6d29b, test_db_barrow_king on 6edb44ee, test_db_barrow_king on 5060b25c
