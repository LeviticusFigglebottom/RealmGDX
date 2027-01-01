# Result 1231_233941_interface-build5-p4_gt3 (FINAL, 00:08 UTC, by GT3)
- branch: claude/prod-interface-build @ fe4e1cbc9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 130 | 3.1 | 2 |
| test_hurt_and_fight | **red** | 131 | 4.4 | 1 |
| test_one_event_one_notice | PASS | 154 | 4.5 | 1 |

test_hurt_and_fight:
```
  FAIL: HF1 on the bar: You are badly hurt. [5] uses your roll of bandages.
  FAIL: HF2 the journey keeps it
```
