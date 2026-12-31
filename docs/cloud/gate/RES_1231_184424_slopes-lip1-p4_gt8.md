# Result 1231_184424_slopes-lip1-p4_gt8 (final, 20:48 UTC, by GT8)
- branch: claude/prod-slopes-probe@5d8c77c1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_probe_lip | **FAIL** | 1 | 49 | 0 | 0 |

**test_probe_lip** (rc=1, 49 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

FAIL-LIST O 0 false 0 (0.0, 0.42, 0.0) v (-0.1, 0.0, 0.0) floor 1 t 0.00 way [] freed 0 stood inf low 40.42 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 8 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood inf low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 16 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 24 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 32 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 40 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 48 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 56 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 64 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 72 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 80 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 88 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 96 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 104 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 112 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 120 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 128 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 136 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 144 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 152 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 160 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 168 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
FAIL-LIST O 0 false 176 (0.0, 0.41, 0.0) v (0.0, 0.0, 0.0) floor 1 t 0.13 way [] freed 0 stood 40.41 low 40.41 up [0, 0, 0, 0] left [0, 0, 0]
test_probe_lip: 1 FAILED
```

**Taken by GT8, 18:57 UTC: test_probe_lip.** What is not named here is free.

**test_probe_lip is a trace: the lines above are its answer, its "red" is no verdict.**

