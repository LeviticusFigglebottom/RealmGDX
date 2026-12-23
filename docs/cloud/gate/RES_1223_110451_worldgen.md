# Result 1223_110451_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 6e9cf217b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Closed: replaced by 1223_110612_worldgen (5b2718e6); what is not in the table was not finished.
test_region_plan once on this commit, before it was replaced: only the three digests differ (values below).
test_region_plan ran once on this commit before it was replaced: only the three digests differ (values below).

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_plan | **red** | 149 | 1.9 | 3 |

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got f290c8f36e4dc47513c3a10d6a4fa892a2c7b3adc4f7dfcf38313c99b706c9da
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got c0e1403005d08c963ca628a4698cc48c2ed69ee7a5fe31fbb1dff3c23f988c12
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 664323a80a2e4e4512a886f33978d8417bbf9883b1172b255fc52a1138a5e7cd
```
