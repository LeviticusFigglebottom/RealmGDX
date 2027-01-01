# Result 0101_113144_people-p5-j_gt4 (FINAL)
- branch: claude/prod-people-p5; run on cef775ed; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wagon_and_boy | - | RED (exit 1) | 197 | 4.8 | 0 | - | cef775ed |

test_wagon_and_boy, the failing lines:
```
  [FAIL] WB9 behind his shut door his face is seen while he speaks -- [[true, false, 7], [true, false, 7]]
```
