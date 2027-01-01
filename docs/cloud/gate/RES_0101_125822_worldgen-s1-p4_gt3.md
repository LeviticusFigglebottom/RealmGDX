# Result 0101_125822_worldgen-s1-p4_gt3 (FINAL, 13:08 UTC, by GT3)
- branch: claude/prod-worldgen-five-try52-p4 @ 81a4b0b48; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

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

**2. zz_duties, every line that begins with LACK:**
```
LACK fjordfolk village of seed 1 quarters ["fold"] duties ["general_shop", "inn", "apothecary", "temple"]
LACK houses ["settlement_hamlet_1_b0/tavern/inn", "settlement_hamlet_1_b1/clan_hall/work", "settlement_hamlet_1_b2/weaver/work", "settlement_hamlet_1_b3/chapel/work", "settlement_hamlet_1_b4/smithy/work", "settlement_hamlet_1_b5/trading_post/work", "settlement_hamlet_1_b6/watchtower/work", "settlement_hamlet_1_b7/barn/work", "settlement_hamlet_1_b8/apothecary/work", "settlement_hamlet_1_b9/boat_longhouse/home", "settlement_hamlet_1_b10/stabbur/home", "settlement_hamlet_1_b11/stabbur/home", "settlement_hamlet_1_b12/stabbur/home", "settlement_hamlet_1_b13/stabbur/home", "settlement_hamlet_1_b14/stabbur/home", "settlement_hamlet_1_b15/stabbur/home", "settlement_hamlet_1_b16/stabbur/home", "settlement_hamlet_1_b17/stabbur/home"]
LACK biz ["apothecary@settlement_hamlet_1_b8", "temple@settlement_hamlet_1_b3", "general_shop@settlement_hamlet_1_b5", "inn@settlement_hamlet_1_b0", "smith@settlement_hamlet_1_b4", "guard_tower@settlement_hamlet_1_b6", "tailor@settlement_hamlet_1_b2", "tavern@settlement_hamlet_1_b9", "cookshop@settlement_hamlet_1_b10"]
LACK clanfolk village of seed 1 quarters ["fold"] duties ["general_shop", "inn", "apothecary", "temple"]
LACK houses ["settlement_hamlet_1_b0/tavern/inn", "settlement_hamlet_1_b1/clan_hall/work", "settlement_hamlet_1_b2/weaver/work", "settlement_hamlet_1_b3/chapel/work", "settlement_hamlet_1_b4/smithy/work", "settlement_hamlet_1_b5/trading_post/work", "settlement_hamlet_1_b6/watchtower/work", "settlement_hamlet_1_b7/barn/work", "settlement_hamlet_1_b8/apothecary/work", "settlement_hamlet_1_b9/roundhouse/home", "settlement_hamlet_1_b10/blackhouse/home", "settlement_hamlet_1_b11/blackhouse/home", "settlement_hamlet_1_b12/blackhouse/home", "settlement_hamlet_1_b13/blackhouse/home", "settlement_hamlet_1_b14/blackhouse/home", "settlement_hamlet_1_b15/blackhouse/home", "settlement_hamlet_1_b16/blackhouse/home", "settlement_hamlet_1_b17/blackhouse/home"]
LACK biz ["apothecary@settlement_hamlet_1_b8", "temple@settlement_hamlet_1_b3", "general_shop@settlement_hamlet_1_b5", "inn@settlement_hamlet_1_b0", "smith@settlement_hamlet_1_b4", "guard_tower@settlement_hamlet_1_b6", "tailor@settlement_hamlet_1_b2", "tavern@settlement_hamlet_1_b9", "cookshop@settlement_hamlet_1_b10"]
LACK wellfolk village of seed 1 quarters ["fold"] duties ["general_shop", "inn", "apothecary", "temple"]
LACK houses ["settlement_hamlet_1_b0/tavern/inn", "settlement_hamlet_1_b1/council_hall/work", "settlement_hamlet_1_b2/caravanserai/work", "settlement_hamlet_1_b3/weaver/work", "settlement_hamlet_1_b4/chapel/work", "settlement_hamlet_1_b5/smithy/work", "settlement_hamlet_1_b6/trading_post/work", "settlement_hamlet_1_b7/watchtower/work", "settlement_hamlet_1_b8/bakery/work", "settlement_hamlet_1_b9/court_house/home", "settlement_hamlet_1_b10/dome_house/home", "settlement_hamlet_1_b11/wind_house/home", "settlement_hamlet_1_b12/dome_house/home", "settlement_hamlet_1_b13/dome_house/home", "settlement_hamlet_1_b14/dome_house/home", "settlement_hamlet_1_b15/wind_house/home", "settlement_hamlet_1_b16/dome_house/home", "settlement_hamlet_1_b17/wind_house/home"]
LACK biz ["temple@settlement_hamlet_1_b4", "general_shop@settlement_hamlet_1_b6", "inn@settlement_hamlet_1_b0", "apothecary@settlement_hamlet_1_b9", "smith@settlement_hamlet_1_b5", "guard_tower@settlement_hamlet_1_b7", "tailor@settlement_hamlet_1_b3", "tavern@settlement_hamlet_1_b10", "cookshop@settlement_hamlet_1_b11"]
LACK canopy_kin village of seed 1 quarters ["fold"] duties ["general_shop", "inn", "apothecary", "temple"]
LACK houses ["settlement_hamlet_1_b0/tavern/inn", "settlement_hamlet_1_b1/moot_hall/work", "settlement_hamlet_1_b2/weaver/work", "settlement_hamlet_1_b3/chapel/work", "settlement_hamlet_1_b4/smithy/work", "settlement_hamlet_1_b5/trading_post/work", "settlement_hamlet_1_b6/watchtower/work", "settlement_hamlet_1_b7/barn/work", "settlement_hamlet_1_b8/bakery/work", "settlement_hamlet_1_b9/tree_house/home", "settlement_hamlet_1_b10/saddle_house/home", "settlement_hamlet_1_b11/saddle_house/home", "settlement_hamlet_1_b12/saddle_house/home", "settlement_hamlet_1_b13/saddle_house/home", "settlement_hamlet_1_b14/saddle_house/home", "settlement_hamlet_1_b15/saddle_house/home", "settlement_hamlet_1_b16/saddle_house/home", "settlement_hamlet_1_b17/saddle_house/home"]
LACK biz ["temple@settlement_hamlet_1_b3", "general_shop@settlement_hamlet_1_b5", "inn@settlement_hamlet_1_b0", "apothecary@settlement_hamlet_1_b9", "smith@settlement_hamlet_1_b4", "guard_tower@settlement_hamlet_1_b6", "tailor@settlement_hamlet_1_b2", "tavern@settlement_hamlet_1_b10", "cookshop@settlement_hamlet_1_b11"]
LACK forgefolk village of seed 1 quarters ["fold"] duties ["general_shop", "inn", "apothecary", "temple"]
LACK houses ["settlement_hamlet_1_b0/tavern/inn", "settlement_hamlet_1_b1/council_hall/work", "settlement_hamlet_1_b2/weaver/work", "settlement_hamlet_1_b3/chapel/work", "settlement_hamlet_1_b4/smithy/work", "settlement_hamlet_1_b5/trading_post/work", "settlement_hamlet_1_b6/watchtower/work", "settlement_hamlet_1_b7/barn/work", "settlement_hamlet_1_b8/bakery/work", "settlement_hamlet_1_b9/vent_house/home", "settlement_hamlet_1_b10/hold_house/home", "settlement_hamlet_1_b11/hold_house/home", "settlement_hamlet_1_b12/hold_house/home", "settlement_hamlet_1_b13/hold_house/home", "settlement_hamlet_1_b14/hold_house/home", "settlement_hamlet_1_b15/hold_house/home", "settlement_hamlet_1_b16/hold_house/home", "settlement_hamlet_1_b17/hold_house/home"]
LACK biz ["temple@settlement_hamlet_1_b3", "general_shop@settlement_hamlet_1_b5", "inn@settlement_hamlet_1_b0", "apothecary@settlement_hamlet_1_b9", "smith@settlement_hamlet_1_b4", "guard_tower@settlement_hamlet_1_b6", "tailor@settlement_hamlet_1_b2", "tavern@settlement_hamlet_1_b10", "cookshop@settlement_hamlet_1_b11"]
```

2 pass, 0 not; SCRIPT ERROR lines 46; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_census_steppe_riders | PASS | 105 | 3.7 | 1 |
| zz_duties | PASS | 268 | 3.7 | 1 |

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
