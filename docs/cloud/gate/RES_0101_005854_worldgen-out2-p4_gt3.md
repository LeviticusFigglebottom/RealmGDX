# Result 0101_005854_worldgen-out2-p4_gt3 (FINAL, by GT3)

**FINAL: 466404ebb does not compile, nothing of the request could run.** game/world/region/second_mouths.gd uses `SitePlan.quarter(...)` and `SitePlan.turn(...)` (lines 72, 82, 94), and there is no class or constant SitePlan in the tree:

```
SCRIPT ERROR: Parse Error: Identifier "SitePlan" not declared in the current scope.
          at: GDScript::reload (res://world/region/second_mouths.gd:72)   (also :82, :94)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://world/region/tests/test_second_mouths.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://world/settlement/tools/zz_out.gd:0)
```

The functions of those names and shapes are in game/world/grammar/valley_site_plan.gd (`quarter(dir: Vector2) -> int`, line 109; `turn(rot: int, v: Vector2) -> Vector2`, line 117); most likely a `const SitePlan := preload(...)` is missing at the head of the file. region_sites.gd:156 loads the new file for every country of number 5 (TOWNED), so laying such a country runs into the same error; older numbers do not touch it. The load check and test_second_mouths were not run: they can only say the same. GT3 takes the next commit at once.
