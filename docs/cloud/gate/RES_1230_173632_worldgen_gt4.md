# Result 1230_173632_worldgen_gt4 (final)
- branch: claude/prod-worldgen-five-try2; run on f00ba035; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 12873

**f00ba0355b does not compile, so no survey yet: game/world/settlement/seat_plan.gd line 118.** It asks for `SettlementCity.half_of(...)` and `SettlementCity.form_of(...)` as static functions; in settlement_city.gd both are methods of an inner class (lines 2281 and 2289), and no static one of either name is there. SettlementPlanner, SettlementCity, VillageShape, RegionDesign, RegionPager and ValleyWorld fall with it, so every suite and tool on this commit is void (GT3: every_script_loads and zz_plan_dump too). GT4 has stopped the survey; no SURVEY line was printed.

The first errors, whole:
```
SCRIPT ERROR: Parse Error: Static function "form_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Parse Error: Static function "half_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey first ten | daggerfall_classic:1 daggerfall_classic:2 daggerfall_classic:3 dark_age:1 dark_age:2 dark_age:3 free_cities:1 free_cities:2 free_cities:3 free_cities:4 | RED (exit -15) | 145 | 3.3 | 12873 | - | f00ba035 |

zz_survey first ten, the failing lines:
```
SCRIPT ERROR: Parse Error: Static function "form_of()" not found in base "SettlementCity".
SCRIPT ERROR: Parse Error: Static function "half_of()" not found in base "SettlementCity".
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
```
