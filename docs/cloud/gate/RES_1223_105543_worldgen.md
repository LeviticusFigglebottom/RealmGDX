# Result 1223_105543_worldgen (part, 9 to come, 10:59 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ c22ba2b4c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_plan | **red** | 86 | 1.9 | 3 |

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got eb867b21e98f097876f93d23d143be0e38aefb3b4a5343aef6e56b7110b09bc4
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 3685559d0d0869b7226731e5dbe324ed91c6c7e2c13c16463a781c997fa2b021
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got cdcf0a11cb19c0fb021a8a4ec70f15ebd6b5b8b94934d2877a944fcdbb9e1108
```
