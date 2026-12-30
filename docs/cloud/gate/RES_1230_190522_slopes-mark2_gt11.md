# Result 1230_190522_slopes-mark2_gt11 (final, 19:42 UTC, by GT11)
- branch: claude/prod-slopes-one-reader @ b47d0f2c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **4 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:06 UTC: test_one_mark, test_finished_houses, test_settlement_looks, test_hamlet_integration, test_house_entries.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_one_mark | b47d0f2c | pass | 43 | 4.6 | 0 | 0 | 2 |
| test_finished_houses | b47d0f2c | pass | 67 | 3.7 | 0 | 0 | 2 |
| test_settlement_looks | b47d0f2c | pass | 79 | 3.2 | 0 | 0 | 2 |
| test_hamlet_integration | b47d0f2c | **killed, probably for memory: no verdict** | 227 | 4.9 | 0 | 0 | 2 |
| test_house_entries [--fixed-fps 60] | b47d0f2c | pass | 226 | 4.0 | 0 | 0 | 2 |
| test_hamlet_integration (again) | b47d0f2c | **killed, probably for memory: no verdict** | 242 | 4.9 | 0 | 0 | 2 |
| test_hamlet_integration (alone) | b47d0f2c | pass | 205 | 5.8 | 0 | 0 | 0 |

**test_hamlet_integration** @ b47d0f2c (rc=-9, 227 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org


```

**test_hamlet_integration (again)** @ b47d0f2c (rc=-9, 242 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org


```
