# Result 1231_202602_slopes-notch18-p4_gt4 (final)
- branch: claude/prod-slopes-falls; run on 655c6023; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_work_free_notch | --fixed-fps 60 | PASS | 163 | 3.3 | 0 | - | 655c6023 |

test_work_free_notch, the lines asked for:
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 9 of 9, not out: []
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 6 of 9, not out: ["0/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 13 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "1/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "2/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 9 of 9, not out: []
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 9 of 9, not out: []
```
