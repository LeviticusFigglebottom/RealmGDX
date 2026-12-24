# Result 1224_230801_worldgen_gt3 (final, 23:31 UTC, by GT3)
- branch: claude/prod-worldgen-country @ 85cb80fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_n_home_e2e: the row GT10 has red on this sha too, and explains (next6's, GT7 has it there): the price stops at 3, the band's low end is 2. test_n_land_e2e: GT10's, not run here.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_n_home_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_n_home_e2e | **red** | 309 | 4.1 | 2 |

test_n_home_e2e:
```
  [FAIL] SHOP :: the price cannot go under the band -- 3
```
