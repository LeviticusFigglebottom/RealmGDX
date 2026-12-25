# Result 1225_195539_weapons_gt3 (final, 20:14 UTC, by GT3)
- branch: claude/prod-weapons-trunk @ e9e01c70f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_shot_as_drawn | **red** | 412 | 4.5 | 1 |

test_shot_as_drawn:
```
  [FAIL] ASE turned across the south first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
  [FAIL] ASL planted, more is owed than he is behind by, turned across the south first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
```
