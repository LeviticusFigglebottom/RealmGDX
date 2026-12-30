# Result 1230_122859_perf-wake1_gt4 (part, 12:41 UTC, 3 to come)
- branch: claude/prod-perf-wake; run on 8427cfcb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_player_screens | --fixed-fps 30 | PASS | 59 | 3.0 | 0 | - | 8427cfcb |
| test_pages_ahead | - | PASS | 188 | 4.4 | 0 | - | 8427cfcb |

To come: test_pages_after_load, test_hub_window_rule, test_town_inn_bed
