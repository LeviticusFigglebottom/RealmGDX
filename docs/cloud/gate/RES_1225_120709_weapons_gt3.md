# Result 1225_120709_weapons_gt3 (final, 12:17 UTC, by GT3)
- branch: claude/prod-weapons-probe @ 3179b5f11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Side by side, on one machine:** eda779713 `45 without a cloak: 307074364; 15 with: 2010698335, their shapes and colours alone 504294874`; 3179b5f11 `45 without a cloak: 307074364; 15 with: 2727283034, their shapes and colours alone 504294874`. So people without a cloak are the same to the last corner and weight; those with one have the same corners, normals, colours and faces; what differs is among the rest of their arrays (bones, weights, UVs). (Red by design, so that the line shows.)

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_fig_hash | **red** | 66 | 2.6 | 2 |

test_fig_hash:
```
  [FAIL] HASH 45 without a cloak: 307074364; 15 with: 2727283034, their shapes and colours alone 504294874
```
