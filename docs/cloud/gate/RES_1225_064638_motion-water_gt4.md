# Result 1225_064638_motion-water_gt4 (part, 07:01 UTC, 2 to come)
- branch: claude/prod-motion-water; run on 932b1774; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_dodge_feet | - | PASS | 79 | 3.0 | 0 | - | 932b1774 |
| test_n_water_rules | - | PASS | 210 | 4.1 | 0 | 1414 | 932b1774 |

To come: test_out_of_the_water, test_n_water_e2e
