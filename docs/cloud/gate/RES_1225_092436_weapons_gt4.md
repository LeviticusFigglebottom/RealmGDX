# Result 1225_092436_weapons_gt4 (final)
- branch: claude/prod-weapons-probe; run on 9c8c00b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_cloak_valley measures; "[FAIL] EXACT" is how it prints a line, and it always ends with quit(1): not a verdict.** In the living valley, near by, each way twice:

| way | m/s at most | hem in one frame, mm | frames over 45 mm | boot past the cloth's outer face, cm | looks |
|---|---|---|---|---|---|
| walks | 2.6 | 40 | 0 of 300 | 0.0 | 0 of 100 |
| walks | 2.6 | 40 | 0 of 300 | 0.0 | 0 of 100 |
| walks, turning | 2.6 | 40 | 0 of 300 | 0.0 | 0 of 100 |
| walks, turning | 2.6 | 40 | 0 of 300 | 0.0 | 0 of 100 |
| runs | 4.7 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| runs | 4.7 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| back | 2.6 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| back | 2.6 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| left | 2.6 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| left | 0.4 | 22 | 0 of 240 | 0.0 | 0 of 80 |
| right | 2.6 | 40 | 0 of 240 | 0.0 | 0 of 80 |
| right | 2.6 | 40 | 0 of 240 | 0.0 | 0 of 80 |

Standing between them (12 times): through by 0.0 cm at most, the hem 5 mm in a frame at most.

**Beside f34982dfa this morning: the hem leapt by up to 120 mm and a boot came through by up to 5.9 cm; now 40 mm at most and nothing through, any way he goes.** The second pass to the left counts for little: he got only 0.4 m/s there, so something stood in his way.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_cloak_valley | --fixed-fps 60 | RED (exit 1) | 349 | 3.8 | 0 | 1414 | 9c8c00b0 |

test_cloak_valley, the failing lines:
```
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT walks: 0.0 cm past its outer face; 3.8 by the old count, those 1.2 cm below that face at most; 20561 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT walks: 0.0 cm past its outer face; 4.5 by the old count, those 1.2 cm below that face at most; 24042 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 3.4 by the old count, those 1.2 cm below that face at most; 642 corners met cloth
  [FAIL] EXACT walks, turning: 0.0 cm past its outer face; 1.8 by the old count, those 1.2 cm below that face at most; 19677 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT walks, turning: 0.0 cm past its outer face; 1.8 by the old count, those 1.2 cm below that face at most; 16536 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT runs: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 47134 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT runs: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 48091 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT back: 0.0 cm past its outer face; 3.7 by the old count, those 1.2 cm below that face at most; 16950 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 414 corners met cloth
  [FAIL] EXACT back: 0.0 cm past its outer face; 4.0 by the old count, those 1.2 cm below that face at most; 14596 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT left: 0.0 cm past its outer face; 1.9 by the old count, those 1.2 cm below that face at most; 5527 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT left: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 0 corners met cloth
  [FAIL] EXACT right: 0.0 cm past its outer face; 3.6 by the old count, those 1.2 cm below that face at most; 14688 corners met cloth
  [FAIL] EXACT stands: 0.0 cm past its outer face; 0.0 by the old count, those 0.0 cm below that face at most; 230 corners met cloth
  [FAIL] EXACT right: 0.0 cm past its outer face; 2.5 by the old count, those 1.0 cm below that face at most; 7306 corners met cloth
```
