# Result 1230_175015_worldgen_gt3 (final, 17:58 UTC, by GT3)
- branch: claude/prod-worldgen-five-try3 @ ad3057bb0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**ad3057bb0c: the game loads, but its new test does not. test_every_script_loads is red by one script:** test_towns_on_river.gd:49 names `RegionPlan`, and region_plan.gd has no class name:

```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
          at: GDScript::reload (res://world/region/tests/test_towns_on_river.gd:49)
FAIL ES0 3756 scripts load  [res://world/region/tests/test_towns_on_river.gd]
```

The mend is the line region_plan.gd's own head gives: `const RegionPlan := preload("res://world/region/region_plan.gd")` at the top of the test (GT4: test_towns_on_river needs it to run at all).

SCRIPT ERROR lines in both halves of the plans: 0.

**The plans: eight files, on the branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_175015.tar.gz`** (`git fetch origin claude/cloud-gt3-plans`, then `git show FETCH_HEAD:docs/cloud/gate/files/plans_1230_175015.tar.gz > plans.tar.gz`). My push rule on the hub covers RES pages and my status only, so it does not lie in gate/files there.

**zz_plan_dump, every line with DUMP, "  A ", misses and TIME, uncut** (the audit's lines and the misses stand before the DUMP of their town):

```
  A hamlet_4 square: roadside_campfire at (-367.125, 1418.75) stands alone, 4.2 m from any way
  A wall hamlet_4: two pieces overlap at (-380, 1597)
  A way hamlet_4: the gate's floor lies 0.22 m off its road at (-347, 1385)
  misses { "taken": 3340, "door": 40, "street": 358, "outline": 37, "row": 58, "wet": 1, "wall_road": 4, "wall_wet": 1 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 140 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 129, wealth 3
  misses { "street": 227, "taken": 2227, "outline": 140, "door": 4, "row": 34 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 67 houses, 6 quarters, ruled by -, river 93 m, water 999 m, walls 0, wealth 3
TIME 91431 ms
  A hamlet_4 square: roadside_well at (136.375, -1550.75) stands alone, 6.8 m from any way
  misses { "taken": 3192, "street": 302, "door": 13, "outline": 163, "row": 101 }
DUMP free_cities:1:5 settlement_hamlet_4 Wilowyn city of fjordfolk, 153 houses, 14 quarters, ruled by realm, river 96 m, water 999 m, walls 128, wealth 3
  misses { "taken": 1939, "street": 213, "door": 7, "outline": 94, "row": 59 }
DUMP free_cities:1:5 settlement_hamlet_5 Fenunmere town of hearthfolk, 83 houses, 7 quarters, ruled by -, river 80 m, water 80 m, walls 0, wealth 3
TIME 40792 ms
  misses { "compound_temple_close": 1, "taken": 1771, "street": 144, "door": 1, "outline": 68, "row": 19 }
DUMP frontier_colonies:1:5 settlement_hamlet_4 Fenothas town of clanfolk, 56 houses, 5 quarters, ruled by realm, river 100 m, water 999 m, walls 85, wealth 2
  misses { "street": 167, "taken": 1860, "door": 3, "outline": 120, "row": 36 }
DUMP frontier_colonies:1:5 settlement_hamlet_5 Ashilwyn town of hearthfolk, 60 houses, 5 quarters, ruled by -, river 99 m, water 999 m, walls 0, wealth 2
TIME 92744 ms
  A hamlet_4 square: 4 stalls, 6 are the least for a town
  misses { "taken": 1755, "street": 220, "door": 10, "outline": 48, "row": 50 }
DUMP dark_age:1:5 settlement_hamlet_4 Ashilwyn town of hearthfolk, 60 houses, 6 quarters, ruled by -, river 91 m, water 999 m, walls 0, wealth 3
  misses { "street": 398, "taken": 2908, "relief": 45, "door": 12, "outline": 68, "row": 120, "wet": 11, "wall_wet": 2 }
DUMP dark_age:1:5 settlement_hamlet_5 Wilowyn city of hearthfolk, 113 houses, 11 quarters, ruled by realm, river 85 m, water 96 m, walls 114, wealth 3
TIME 49240 ms
```

The survey and test_towns_on_river are GT4's, who claimed first.

2 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 136 | 3.0 | 2 |
| zz_plan_dump.part1 | PASS | 173 | 3.2 | 2 |
| zz_plan_dump.part2 | PASS | 182 | 3.3 | 2 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
FAIL ES0 3756 scripts load  [res://world/region/tests/test_towns_on_river.gd]
```
