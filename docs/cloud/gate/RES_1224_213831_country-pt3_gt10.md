# Result 1224_213831_country-pt3_gt10 (part, 2 to come, by GT10)
- branch: claude/pc-country-pt3 @ bff5aa4f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 21:40 UTC: test_projectile_aim, test_cloak_falls, test_shoulder_closed, test_hand_grip, test_saddle_fight, test_throwing.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_projectile_aim | bff5aa4f | pass | 58 | 2.5 | 0 |
| test_hand_grip [--fixed-fps 60] | bff5aa4f | pass | 84 | 2.6 | 0 |
| test_saddle_fight [--fixed-fps 60] | bff5aa4f | pass | 105 | 2.5 | 0 |
| test_throwing [--fixed-fps 60] | bff5aa4f | **FAIL** rc=1 | 246 | 3.8 | 0 |
| test_cloak_falls [--fixed-fps 60] | bff5aa4f | pass | 57 | 2.6 | 0 |
| test_shoulder_closed | bff5aa4f | pass | 530 | 2.7 | 0 |
| test_throwing (again) [--fixed-fps 60] | bff5aa4f | **FAIL** rc=1 | 183 | 3.9 | 0 |

**test_throwing [--fixed-fps 60]** @ bff5aa4f (rc=1, 246 s)
```
CHECK FAIL REST he can take it up life
TEST throwing FAIL (21 checks, 1 failed)
```

**test_throwing (again) [--fixed-fps 60]** @ bff5aa4f (rc=1, 183 s)
```
CHECK FAIL REST he can take it up life
TEST throwing FAIL (21 checks, 1 failed)
```
