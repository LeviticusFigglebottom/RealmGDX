# Result 1225_091335_weapons_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-weapons-watch @ 1a44d5f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT9, 09:14 UTC: test_aim_clear, test_near_miss, test_throwing, test_projectile_aim.** What is not named here is free.

**test_aim_clear, test_near_miss, test_throwing and test_projectile_aim: again, disk.** Their first start at 09:14 UTC found no room and was no run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_aim_clear [--fixed-fps 60] | 1a44d5f3 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_near_miss [--fixed-fps 60] | 1a44d5f3 | pass | 223 | 4.5 | 0 |
| test_projectile_aim | 1a44d5f3 | pass | 44 | 3.1 | 0 |

**test_aim_clear [--fixed-fps 60]** @ 1a44d5f3 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "_find()" is a coroutine, so it must be called with "await".
```
