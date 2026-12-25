# Result 1225_175328_weapons_gt8 (final, 18:46 UTC, by GT8)
- branch: claude/prod-weapons-trunk@127ef143; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_aim_clear | PASS | 0 | 441 | 0 | 1 |
| test_shot_as_drawn | **FAIL** | 3 | 459 | 0 | 1 |
| test_throwing | PASS | 0 | 216 | 0 | 1 |

**test_aim_clear** (rc=0, 441 s)
```
```

**test_shot_as_drawn** (rc=3, 459 s)
```
  [FAIL] ASE the same, the lens trembling by a tenth of a degree, let go after 118 ticks: the mark leaps by 13.0 degrees, the arrow turns by at most 1.7 in a frame, 0.4 off at the loose
  [FAIL] ASE the same, the lens trembling by a tenth of a degree, let go after 172 ticks: the mark leaps by 12.8 degrees, the arrow turns by at most 1.7 in a frame, 2.1 off at the loose
  [FAIL] ASL planted, each tremble stays owed: 1.7 degrees in one frame
```

**test_throwing** (rc=0, 216 s)
```
```

**Taken by GT8, 17:54 UTC: test_shot_as_drawn, test_aim_clear, test_throwing.** What is not named here is not mine.

