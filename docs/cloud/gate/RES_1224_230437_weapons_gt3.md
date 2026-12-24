# Result 1224_230437_weapons_gt3 (part, 1 to come, 23:11 UTC, by GT3)
- branch: claude/prod-weapons-throw @ 747608336; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_throwing

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_throwing | **red** | 252 | 3.6 | 2 |

test_throwing:
```
CHECK FAIL REST he can take it up life
CHECK FAIL FAR wpn.thrown.knife: and there it comes down (31.33679, 2.49435, 47.83881), the feather (31.33926, 2.5, 52.69808)
CHECK FAIL FAR wpn.thrown.javelin: and there it comes down (31.36006, 2.204081, 70.56931), the feather (31.42883, 2.0124, 73.68211)
TEST throwing FAIL (29 checks, 3 failed)
```
