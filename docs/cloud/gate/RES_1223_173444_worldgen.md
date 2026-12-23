# Result 1223_173444_worldgen (part, 1 to come, 17:48 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 2b0868438; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_biome_looks on 2b086843: 324 of 325, one red row: the new planted fault passes** (`planted: snow that thins above the snowline is caught (1.00)`). The row before it, "a frozen home lies white in field and wood", is green, but until the plant bites it proves little.
**Why:** the plant writes into the image (`lk.pal.set_pixel`), while `snow_at` reads through `_pc()` from `_pal_f`, the copy that `_build_palette` makes at its end (region_biome_look.gd:422). So the plant never reaches what is read.
**Proved with a scratch copy (uncommitted):** with `lk._pal_f[RegionBiomeLook.C_SNOW_HOW] = Color(1.05, 0.7, how.b, how.a)` in place of the `lk.pal.set_pixel(...)` line the plant is caught (0.00) and the suite is green, 325 of 325. The snow of the game itself is right as it is.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 112 | 2.2 | 3 |

test_biome_looks:
```
FAIL planted: snow that thins above the snowline is caught (1.00)
FAIL: 324 passed, 1 failed
```
