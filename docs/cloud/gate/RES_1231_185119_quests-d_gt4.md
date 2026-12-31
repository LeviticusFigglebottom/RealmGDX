# Result 1231_185119_quests-d_gt4 (final)
- branch: claude/prod-quests-p4; run on 91017bd3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

Run on 91017bd3, the newest head of the branch (quests-h), not on the commit asked for first.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wagon_and_boy | - | RED (exit 1) | 345 | 4.8 | 0 | - | 91017bd3 |

test_wagon_and_boy, the failing lines:
```
  [FAIL] WB2 the key opens the tally, and with it the line begins: Look in at the Sunken Flagon. -- ["", false, {  }, "flagon"]
  [FAIL] WB5 P: one on his way back stops him, and none does not -- [false, true]
```
