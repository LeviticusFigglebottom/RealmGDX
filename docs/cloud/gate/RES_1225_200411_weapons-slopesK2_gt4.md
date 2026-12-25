# Result 1225_200411_weapons-slopesK2_gt4 (part, 20:10 UTC, 1 to come)
- branch: claude/prod-slopes-rock; run on 12113817; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_rock_body | - | RED (exit 1) | 47 | 2.9 | 0 | - | 12113817 |
| test_every_script_loads | - | PASS | 170 | 2.9 | 0 | - | 12113817 |

test_rock_body, the failing lines:
```
FAIL RB3 17 stones lie on the level before the foot, the furthest 3.0 m out, 1 of them afloat or buried
```

To come: test_region_pages
