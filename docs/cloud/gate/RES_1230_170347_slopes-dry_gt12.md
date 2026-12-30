# Result 1230_170347_slopes-dry_gt12 (complete, by GT12, 17:40 UTC)
- branch: claude/prod-slopes-seas @ efa848b23b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 252; leak or orphan lines: 0

**The 252 lines with SCRIPT ERROR: the test's set-up, by my reading.** test_great_water_dry.gd:68 lays the plan with number 4 (`RegionSwitch.QUARTERED`), but the `RegionDesign` it builds afterwards (lines 74, 75) is never told so: `d.country_rev` stays at NEW_JOURNEYS, which on this branch is not 4. So the planner reads the older rules, which have no `quarters`, and Quarter.name_it breaks off for each village's hamlet. Cure to try: `d.country_rev = RegionSwitch.QUARTERED` before `d.setup(...)`; country_sums.gd does the same. Then the settlements of these 20 worlds are laid by the right rules, and the five red rows should be asked again: the landings and the one road in the water (seed 20) may or may not hang on it.

**Uncut, run once** (1525 s; it lays countries, which come out alike each time):
```
FAIL seed 6 frozen large: 380 landings, none breaks off in a step [[(-3588.0, 1692.0), 33, 1.0]]
FAIL seed 12 frozen medium: 360 landings, none breaks off in a step [[(2268.0, 2314.0), 58, 9.2]]
FAIL seed 18 frozen small: 339 landings, none breaks off in a step [[(-174.0, 2577.0), 9, 1.1]]
FAIL seed 19 temperate small: 110 landings, none breaks off in a step [[(1551.0, 2560.0), 30, 1.1], [(1558.0, 2519.0), 30, 1.6], [(1600.0, 2511.0), 31, 1.0]]
FAIL seed 20 hot small: the plan is sound ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
GREAT WATER DRY 5 FAILED
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 1 temperate small: 23 places (2 a town or city), 30 sites, 111 roads, 454 houses, 0 of them in the water
PASS seed 1 temperate small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 2 hot small: 21 places (2 a town or city), 31 sites, 113 roads, 330 houses, 0 of them in the water
PASS seed 2 hot small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 3 frozen medium: 11 places (2 a town or city), 35 sites, 100 roads, 214 houses, 0 of them in the water
PASS seed 3 frozen medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 4 temperate medium: 23 places (2 a town or city), 38 sites, 130 roads, 434 houses, 0 of them in the water
PASS seed 4 temperate medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 5 hot medium: 28 places (2 a town or city), 37 sites, 139 roads, 515 houses, 0 of them in the water
PASS seed 5 hot medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 6 frozen large: 31 places (2 a town or city), 40 sites, 156 roads, 537 houses, 0 of them in the water
PASS seed 6 frozen large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 7 temperate large: 32 places (2 a town or city), 29 sites, 137 roads, 592 houses, 0 of them in the water
PASS seed 7 temperate large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 8 hot large: 18 places (2 a town or city), 40 sites, 125 roads, 370 houses, 0 of them in the water
PASS seed 8 hot large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 9 frozen small: 18 places (2 a town or city), 34 sites, 106 roads, 356 houses, 0 of them in the water
PASS seed 9 frozen small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 10 temperate small: 13 places (2 a town or city), 33 sites, 91 roads, 305 houses, 0 of them in the water
PASS seed 10 temperate small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 11 hot small: 17 places (2 a town or city), 34 sites, 100 roads, 294 houses, 0 of them in the water
PASS seed 11 hot small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 12 frozen medium: 33 places (2 a town or city), 37 sites, 149 roads, 594 houses, 0 of them in the water
PASS seed 12 frozen medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 13 temperate medium: 31 places (2 a town or city), 35 sites, 144 roads, 544 houses, 0 of them in the water
PASS seed 13 temperate medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 14 hot medium: 27 places (2 a town or city), 36 sites, 148 roads, 469 houses, 0 of them in the water
PASS seed 14 hot medium: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 15 frozen large: 38 places (2 a town or city), 38 sites, 160 roads, 647 houses, 0 of them in the water
PASS seed 15 frozen large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 16 temperate large: 9 places (2 a town or city), 35 sites, 90 roads, 238 houses, 0 of them in the water
PASS seed 16 temperate large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 17 hot large: 30 places (2 a town or city), 40 sites, 152 roads, 499 houses, 0 of them in the water
PASS seed 17 hot large: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 18 frozen small: 20 places (2 a town or city), 36 sites, 129 roads, 306 houses, 0 of them in the water
PASS seed 18 frozen small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 19 temperate small: 29 places (2 a town or city), 39 sites, 146 roads, 484 houses, 0 of them in the water
PASS seed 19 temperate small: the plan is sound []
--
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
          at: Quarter.name_it (res://world/settlement/quarter.gd:225)
          GDScript backtrace (most recent call first):
              [0] name_it (res://world/settlement/quarter.gd:225)
              [1] plan_all (res://world/settlement/settlement_planner.gd:1431)
              [2] plan (res://world/region/region_sites.gd:122)
              [3] setup (res://world/region/region_design.gd:318)
              [4] _run (res://world/region/tests/test_great_water_dry.gd:75)
PASS seed 20 hot small: 29 places (2 a town or city), 38 sites, 143 roads, 452 houses, 0 of them in the water
FAIL seed 20 hot small: the plan is sound ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_great_water_dry | efa848b2 | **FAIL** rc=1 | 1525 | 3.3 | 252 | 1 |

**test_great_water_dry** @ efa848b2 (rc=1, 1525 s)
```
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'quarters' on a base object of type 'Dictionary'.
```
