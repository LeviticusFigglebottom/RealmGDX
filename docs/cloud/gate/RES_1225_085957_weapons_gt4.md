# Result 1225_085957_weapons_gt4 (final)
- branch: claude/prod-weapons-probe; run on f34982df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_cloak_film | - | PASS | 96 | 3.8 | 0 | 1414 | f34982df |
| test_cloak_valley | - | RED (exit 1) | 310 | 3.8 | 0 | 1414 | f34982df |

test_cloak_valley, the failing lines:
```
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT walks: 5.3 cm past its outer face; 10.4 by the old count, those 1.0 cm below that face at most; 29047 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 356 corners met cloth
  [FAIL] EXACT walks: 4.5 cm past its outer face; 8.8 by the old count, those 1.0 cm below that face at most; 4088 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT walks, turning: 1.7 cm past its outer face; 7.2 by the old count, those 1.0 cm below that face at most; 18411 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 49 corners met cloth
  [FAIL] EXACT walks, turning: 5.9 cm past its outer face; 7.0 by the old count, those 1.2 cm below that face at most; 26211 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT runs: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 50615 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT runs: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 51446 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 3144 corners met cloth
  [FAIL] EXACT back: 3.7 cm past its outer face; 9.0 by the old count, those 1.2 cm below that face at most; 22663 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT back: 0.0 cm past its outer face; 4.6 by the old count, those 1.0 cm below that face at most; 19113 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 623 corners met cloth
  [FAIL] EXACT left: 0.7 cm past its outer face; 4.8 by the old count, those 1.2 cm below that face at most; 22109 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 3.3 by the old count, those 1.0 cm below that face at most; 628 corners met cloth
  [FAIL] EXACT left: 3.0 cm past its outer face; 8.1 by the old count, those 1.0 cm below that face at most; 22611 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT right: 0.7 cm past its outer face; 6.4 by the old count, those 1.0 cm below that face at most; 20299 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 4.5 by the old count, those 1.0 cm below that face at most; 618 corners met cloth
  [FAIL] EXACT right: 4.5 cm past its outer face; 10.1 by the old count, those 1.2 cm below that face at most; 22408 corners met cloth
```
