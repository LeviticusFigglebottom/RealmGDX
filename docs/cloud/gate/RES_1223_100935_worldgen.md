# Result 1223_100935_worldgen (part, 6 to come, 10:18 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 7c1422a05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_region_lands parses and is red, 13 rows (80 worlds, 8 seeds): counts from fixed seeds, so load has no part in it.** The bar is 5 lands in a tiny world and 7 in every other (the message prints the number found, not the bar: "at least 6 lands" means 6 where 7 are wanted). Tiny misses it in frozen, cold and hot; medium in all five climates (frozen 3, cold 4 to 5, temperate and warm 6, hot 5 to 6). Frozen worlds are one and the same set in all 8 seeds, cold ones two sets. The smallest whole piece is 0.07 km2 (highland_moor, tiny temperate, seed 5; bar 0.1). Nine lands come in none of the 80 worlds: alpine, badlands, cactus_scrub, chalk_downs, desert_dunes, fen, lakeland, redrock_canyon, steppe. The 40 seeds a size follow below.

0 pass, 2 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands | **red** | 47 | 1.9 | 3 |
| test_region_plan | **red** | 68 | 1.9 | 3 |

test_region_lands:
```
FAIL tiny frozen: at least 3 lands
FAIL tiny frozen: worlds differ (1 sets in 8)
FAIL tiny cold: at least 4 lands
FAIL tiny cold: worlds differ (2 sets in 8)
FAIL tiny hot: at least 4 lands
FAIL medium frozen: at least 3 lands
FAIL medium frozen: worlds differ (1 sets in 8)
FAIL medium cold: at least 4 lands
FAIL medium cold: worlds differ (2 sets in 8)
FAIL medium temperate: at least 6 lands
FAIL medium warm: at least 6 lands
FAIL medium hot: at least 5 lands
FAIL the smallest land's whole piece is 0.07 km2 (highland_moor in tiny temperate seed 5)
SUMMARY 13 FAILED (80 worlds)
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got a6fd4838a1af4186d94e6bf2f9fe41fb1660e4599e1dfd0e5332ee354a2b4643
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got a1100c56d90902530fff197401d75892573fef9f0e8e9153b2d2bf1dfaf940cd
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got c64c58e68a215344fd667572806e34df67bdd2c69dcff014cc4653a7ac1c55c4
  [FAIL] [RGN-F1] world.climate cold: a valid plan that differs from the others -- ["biomes: 5 biomes, an automatic count wants at least 6"]
```
