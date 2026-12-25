# Result 1225_122000_n-evening2_gt4 (final)
- branch: claude/cloud-n-evening as joined into claude/cloud-z-batch10; run on 303b539c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**Runs on batch 10, 5c5f66ad8, which holds this branch whole:** nobody had taken it for four hours, and the joined tree is what counts now. test_hamlet_play runs for 1225_152433_z-b10-second, test_rumours_journey for 1225_113039_sk-traces, both on the same tree.

What had not begun by 16:31 runs on 303b539ce, the tree of 1225_162730_z-b10-third (the last column says which); test_town_voices_live and test_z_first_hour are asked there by name and run for that request.

**test_first_hour: no such file on 303b539c, so no verdict and no red.** The only one of that kind is test_z_first_hour, which GT9 has under 1225_162730_z-b10-third; test_pad_first_hour is green on the same tree (sk-traces).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_country_night | - | PASS | 367 | 4.7 | 0 | 1414 | 303b539c |
| test_town_near_places | - | PASS | 1247 | 5.2 | 0 | 1415 | 303b539c |
| test_town_joins_b | - | PASS | 349 | 5.1 | 0 | 1414 | 303b539c |
| test_first_hour | 0 files of that name | RED (exit none: 0 files of that name) | 0 | 0 | 0 | - | 303b539c |
| test_town_joins_a | - | PASS | 1117 | 5.0 | 0 | 1414 | 303b539c |

test_first_hour, the failing lines:
```
0 files of that name
```
