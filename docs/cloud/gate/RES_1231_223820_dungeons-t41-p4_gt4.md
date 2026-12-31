# Result 1231_223820_dungeons-t41-p4_gt4 (part, 22:58 UTC, 2 to come)
- branch: claude/prod-dungeons-p4; run on 53499d82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: test_barrow_end, test_barrow_mouth, test_every_script_loads. Both runs of test_db_barrow_e2e: superseded by 1231_225052_dungeons-t42-p4 (GT3), not run here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_end | - | RED (exit 1) | 324 | 4.8 | 0 | - | 53499d82 |

test_barrow_end, the failing lines:
```
  [FAIL] BE2b a metre behind the stone nothing to read, a metre before it the stone: ["", ""]
  [FAIL] BE2 chest, stone, between, way out, 34 m from it: ["[@interact] Open the chest", "", "", "[@interact] Climb back up", ""]
SUMMARY test_barrow_end: 9 passed, 2 failed
```

To come: test_barrow_mouth, test_every_script_loads
