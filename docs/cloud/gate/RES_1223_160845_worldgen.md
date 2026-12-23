# Result 1223_160845_worldgen (part, 7 to come, 16:16 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5e8b96115; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside


**test_every_script_loads PASS on 5e8b9611: test_biome_flora parses again. test_region_plan: the three RGN-D3 digests only, those of 0569b1cf to the digit** (seed1 bca86000..., seed7 62c6e637..., seed424242 be1ebb4b...).

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 119 | 2.2 | 3 |
| test_region_plan | **red** | 71 | 2.1 | 3 |

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945
```
