# Result 0101_125822_worldgen-s1-p4_gt3 (part, 1 to come, 13:05 UTC, by GT3)
- branch: claude/prod-worldgen-five-try52-p4 @ 81a4b0b48; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: zz_duties.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**1. zz_census people:steppe_riders:1, the first five SCRIPT ERRORs whole, on 81a4b0b48b:**
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedVector2Array')
          at: MarketPlace.strips (res://world/settlement/market_place.gd:262)
          GDScript backtrace (most recent call first):
              [0] strips (res://world/settlement/market_place.gd:262)
              [1] take (res://world/settlement/market_place.gd:288)
              [2] plan (res://world/settlement/settlement_city.gd:1030)
              [3] plan_one (res://world/settlement/settlement_planner.gd:1269)
              [4] plan_all (res://world/settlement/settlement_planner.gd:1478)
              [5] plan (res://world/region/region_sites.gd:122)
              [6] setup (res://world/region/region_design.gd:314)
              [7] _forced (res://world/settlement/tools/zz_census.gd:110)
              [8] _run (res://world/settlement/tools/zz_census.gd:22)
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedVector2Array')
          at: TownQuarters.lane_round (res://world/settlement/town_quarters.gd:547)
          GDScript backtrace (most recent call first):
              [0] lane_round (res://world/settlement/town_quarters.gd:547)
              [1] plan (res://world/settlement/settlement_city.gd:1031)
              [2] plan_one (res://world/settlement/settlement_planner.gd:1269)
              [3] plan_all (res://world/settlement/settlement_planner.gd:1478)
              [4] plan (res://world/region/region_sites.gd:122)
              [5] setup (res://world/region/region_design.gd:314)
              [6] _forced (res://world/settlement/tools/zz_census.gd:110)
              [7] _run (res://world/settlement/tools/zz_census.gd:22)
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
          at: Ground.add_street (res://world/settlement/settlement_city.gd:104)
          GDScript backtrace (most recent call first):
              [0] add_street (res://world/settlement/settlement_city.gd:104)
              [1] plan (res://world/settlement/settlement_city.gd:1092)
              [2] plan_one (res://world/settlement/settlement_planner.gd:1269)
              [3] plan_all (res://world/settlement/settlement_planner.gd:1478)
              [4] plan (res://world/region/region_sites.gd:122)
              [5] setup (res://world/region/region_design.gd:314)
              [6] _forced (res://world/settlement/tools/zz_census.gd:110)
              [7] _run (res://world/settlement/tools/zz_census.gd:22)
SCRIPT ERROR: Invalid access to property or key 'real' on a base object of type 'Dictionary'.
          at: SettlementCity.<anonymous lambda> (res://world/settlement/settlement_city.gd:1117)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://world/settlement/settlement_city.gd:1117)
              [1] plan (res://world/settlement/settlement_city.gd:1117)
              [2] plan_one (res://world/settlement/settlement_planner.gd:1269)
              [3] plan_all (res://world/settlement/settlement_planner.gd:1478)
              [4] plan (res://world/region/region_sites.gd:122)
              [5] setup (res://world/region/region_design.gd:314)
              [6] _forced (res://world/settlement/tools/zz_census.gd:110)
              [7] _run (res://world/settlement/tools/zz_census.gd:22)
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
          at: Build.place_work (res://world/settlement/settlement_city.gd:3363)
          GDScript backtrace (most recent call first):
              [0] place_work (res://world/settlement/settlement_city.gd:3363)
              [1] plan (res://world/settlement/settlement_city.gd:1139)
              [2] plan_one (res://world/settlement/settlement_planner.gd:1269)
              [3] plan_all (res://world/settlement/settlement_planner.gd:1478)
              [4] plan (res://world/region/region_sites.gd:122)
              [5] setup (res://world/region/region_design.gd:314)
              [6] _forced (res://world/settlement/tools/zz_census.gd:110)
              [7] _run (res://world/settlement/tools/zz_census.gd:22)
```

**2. zz_duties, every line that begins with LACK (it runs):**
```
(none)
```

1 pass, 0 not; SCRIPT ERROR lines 46; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_census_steppe_riders | PASS | 105 | 3.7 | 1 |

zz_census_steppe_riders:
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedVector2Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedVector2Array')
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'real' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'points' on a base object of type 'Dictionary'.
```
