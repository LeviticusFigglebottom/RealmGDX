# Result 1225_120656_weapons_gt3 (final, 12:15 UTC, by GT3)
- branch: claude/prod-weapons-probe @ eda779713; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_fig_hash | **red** | 79 | 2.6 | 2 |

test_fig_hash:
```
  [FAIL] HASH 45 without a cloak: 307074364; 15 with: 2010698335, their shapes and colours alone 504294874
```
