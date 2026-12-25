# Result 1225_085957_weapons_gt4 (final)
- branch: claude/prod-weapons-probe; run on f34982df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_cloak_valley measures; its "[FAIL] EXACT" is how it prints a line, and it always ends with quit(1): not a verdict.** In the living valley, near by, in the order it goes through them (the ways come twice, as the probe asks them):

| way | m/s at most | hem in one frame, mm | frames over 45 mm | boot past the cloth's outer face, cm | looks |
|---|---|---|---|---|---|
| walks | 2.6 | 120 | 31 of 300 | 5.3 | 7 of 100 |
| walks | 2.6 | 120 | 3 of 300 | 4.5 | 1 of 100 |
| walks, turning | 2.6 | 120 | 18 of 300 | 1.7 | 3 of 100 |
| walks, turning | 2.6 | 108 | 35 of 300 | 5.9 | 3 of 100 |
| runs | 5.0 | 49 | 1 of 240 | 0.0 | 0 of 80 |
| runs | 5.0 | 120 | 3 of 240 | 0.0 | 0 of 80 |
| back | 2.8 | 113 | 18 of 240 | 3.7 | 3 of 80 |
| back | 2.8 | 120 | 20 of 240 | 0.0 | 0 of 80 |
| left | 2.8 | 120 | 23 of 240 | 0.7 | 0 of 80 |
| left | 2.8 | 120 | 24 of 240 | 3.0 | 4 of 80 |
| right | 2.8 | 116 | 19 of 240 | 0.7 | 0 of 80 |
| right | 2.8 | 109 | 24 of 240 | 4.5 | 2 of 80 |

Standing between them (12 times): never through, the hem 20 mm in a frame at most. Running nothing goes through. So the living valley shows what the bare figure of test_cloak_falls does not: there the hem kept to 40 mm in a frame, here it leaps by up to 120, and a boot comes through by up to 5.9 cm. The worst places are all bone 11, about (0, -11, -9), just over the cloth's end.

**test_cloak_film: runs to its end headless (walk, back, run, turning, about; "FILM CLOAK DONE"), but takes its pictures only with a window:** there is nothing to look at from here.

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
