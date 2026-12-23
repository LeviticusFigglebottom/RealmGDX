# Result 1223_150029_worldgen (part, 3 to come, 15:06 UTC, by GT3)
- branch: claude/prod-worldgen-home @ ab13c99e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

1 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_plan | **red** | 77 | 1.9 | 3 |
| test_settlement_actors | PASS | 96 | 2.0 | 3 |

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 6f5ebe1bda2909479b9ddce1dd3ef402dff7f00824e124002b233b63decf8b40
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got b8821ecd7f58bb3c1ee67de65849d53391282c832162f8dd30707c9096d86d24
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 443ed622e825753ebc30599a8ae994c667de4a56815b19a7459c51871b6887a2
```
