# Result 1230_173632_worldgen_gt3 (part, by GT3)
**Taken by GT3, 17:38 UTC: test_every_script_loads and zz_plan_dump.** The survey is GT4's, who claimed first.

**f00ba0355b does not load: no plan can be drawn, and the survey will meet the same.** 1803 SCRIPT ERROR lines, all from the first:

```
SCRIPT ERROR: Parse Error: Static function "form_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Parse Error: Static function "half_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
          at: GDScript::reload (res://world/settlement/settlement_planner.gd:0)
```

`form_of` and `half_of` are methods of the inner class `Build` (settlement_city.gd:2281 and 2289), not static functions of SettlementCity; the call came with 5af0bac940. I try a mended copy now and send its plans as a mended copy's.
