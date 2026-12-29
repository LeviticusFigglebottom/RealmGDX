# Result 1229_173713_worldgen_gt4 (final)
- branch: claude/prod-worldgen-r29; run on f0a1d85b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_things | - | PASS | 138 | 3.1 | 0 | - | f0a1d85b |
| test_hamlets_whole | - | PASS | 158 | 3.2 | 0 | - | f0a1d85b |
| test_place_works | - | PASS | 208 | 3.2 | 0 | - | f0a1d85b |
| test_region_plan | - | RED (exit 1) | 108 | 3.1 | 0 | - | f0a1d85b |

test_region_plan, the failing lines:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a
```
