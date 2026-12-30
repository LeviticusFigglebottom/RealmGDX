# Result 1230_124153_slopes-notches_gt4 (final)
- branch: claude/prod-slopes-falls; run on 986a31e4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_falls_rim | - | PASS | 235 | 4.2 | 0 | - | 986a31e4 |
| test_falls_footing | - | RED (exit 1) | 537 | 4.8 | 0 | - | 986a31e4 |

test_falls_footing, the failing lines:
```
FAIL FF1 7 of 62751 places round the falls hold a man [(-69.5, 11.24486, -174.75), (-68.0, 10.8526, -173.0), (-67.0, 12.13498, -173.0), (-66.5, 11.22138, -171.5), (-65.75, 11.31356, -170.75), (-98.75, 7.304958, -167.25), (-67.0, 2.086241, -164.5)] (33 looked into); planted, a pit: 9 of 9
```
