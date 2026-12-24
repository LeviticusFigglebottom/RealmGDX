# Result 1224_214431_weapons_gt3 (final, 21:57 UTC, by GT3)
- branch: claude/prod-weapons-sight @ 030323e50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

030323e5 holds the new test without the cure (its own message: red, a foe behind a wall is taken when the locked one falls); the same test on the cure c8cd54c0 is in RES_1224_214316_weapons_gt3.md.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_lock_sight | **red** | 403 | 3.0 | 1 |

test_lock_sight:
```
  [FAIL] LS1 a wall between, as the locked one falls: taken
```
