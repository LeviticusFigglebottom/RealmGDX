# Result 1230_200102_slopes-foot14_gt11 (final, 20:27 UTC, by GT11)
- branch: claude/prod-slopes-falls @ edb4bd56; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 20:06 UTC: both suites.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_falls_rim | edb4bd56 | **FAIL** rc=1 | 145 | 4.3 | 0 | 0 | 2 |
| test_falls_footing | edb4bd56 | **FAIL** rc=1 | 766 | 4.8 | 0 | 1 | 1 |
| test_falls_rim (again) | edb4bd56 | **FAIL** rc=1 | 118 | 4.2 | 0 | 0 | 1 |
| test_falls_footing (again) | edb4bd56 | **killed, probably for memory: no verdict** | 62 | 3.9 | 0 | 0 | 1 |

**test_falls_rim** @ edb4bd56 (rc=1, 145 s)
```
FAIL FR6 planted, told only so far as a metre and a half from the river's line: 0 places
test_falls_rim: 1 FAILED
```

**test_falls_footing** @ edb4bd56 (rc=1, 766 s)
```
FAIL-LIST (-69.5, 11.24955, -174.75) [(0.0, 0.02, 0.0) floor false, hangs 0.4 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.4 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.4 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.4 s, way [], air steps 0, touches FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg FallsRockBody 67 deg] [(0.0, 0.02, 0.0) floor false, hangs 0.4 s, way [], air steps 0
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.41, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg] [(0.66, 0.41, -0.16) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg] [(-0.01, 0.62, -0.16) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.16, 0.51, -0.16) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg] [(-0.16, 0.5, 0.0) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.16, 0.5, 0.66) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg] [(-0.01, 0.6, 0.66) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.66, 0.34, 0.66) floor false, hangs 0.3 s, way [], air steps 0, 
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.33, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.41, 0.33, -0.16) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.0, 0.62, -0.16) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.41, 0.43, -0.16) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.41, 0.42, 0.0) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.41, 0.42, 0.66) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.0, 0.61, 0.66) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.69, 0.0) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.16, 0.7, -0.16) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.0, 0.62, -0.16) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.66, 0.3, -0.16) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.66, 0.3, 0.0) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(-0.66, 0.29, 0.66) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9933 90 deg @StaticBody3D@9933 90 deg] [(0.0, 0.6, 0.66) floor false, hangs 0.5 s, way [], air steps 0, touches @StaticBody3D@9933 90
FAIL FF1 1 of 62781 places round the falls hold a man [(-69.5, 11.24955, -174.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```

**test_falls_rim (again)** @ edb4bd56 (rc=1, 118 s)
```
FAIL FR6 planted, told only so far as a metre and a half from the river's line: 0 places
test_falls_rim: 1 FAILED
```

**test_falls_footing (again)** @ edb4bd56 (rc=-9, 62 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org


```
