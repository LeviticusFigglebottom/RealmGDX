# Result 1230_194752_slopes-foot11_gt11 (part, 1 to come, 20:05 UTC, by GT11)
- branch: claude/prod-slopes-falls @ e982fb7b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:52 UTC: test_ledge, test_slip_out, test_house_back, test_falls_rim, test_falls_footing.** What is not named here is free.

- **test_falls_rim: FR4 and FR6 themselves are green now** (13 and 308 places on c33d56ab, 4 and 11 on 03637194). The one row left is a plant: FR6 "told only so far as a metre and a half from the river's line" is not caught any more (0 places).

Still to come: test_falls_footing

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_ledge | e982fb7b | pass | 79 | 3.3 | 0 | 0 | 1 |
| test_house_back [--fixed-fps 60] | e982fb7b | pass | 42 | 3.3 | 0 | 0 | 2 |
| test_falls_rim | e982fb7b | **FAIL** rc=1 | 123 | 4.2 | 0 | 0 | 2 |
| test_slip_out [--fixed-fps 60] | e982fb7b | pass | 234 | 3.0 | 0 | 0 | 2 |

**test_falls_rim** @ e982fb7b (rc=1, 123 s)
```
FAIL FR6 planted, told only so far as a metre and a half from the river's line: 0 places
test_falls_rim: 1 FAILED
```
