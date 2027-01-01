# Result 0101_051029_perf-start3_gt4 (part, 06:12 UTC, 2 to come)
- branch: claude/prod-perf-start-p4; run on 295e8e78; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_first_page | - | PASS | 85 | 3.6 | 0 | 22 | 295e8e78 |

To come: test_launcher, test_every_script_loads
