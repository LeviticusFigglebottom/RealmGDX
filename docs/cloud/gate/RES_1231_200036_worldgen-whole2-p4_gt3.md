# Result 1231_200036_worldgen-whole2-p4_gt3 (test_every_script_loads RED: the commit does not load; nothing else is run)

**This commit does not load: town_quarters.gd:777 declares `const BANK_M` a second time** (34:const BANK_M := 135.0                   # a town so near the river reaches down to it;777:const BANK_M := 15.0                  # so far off its water a quay is paved down to it in its whole width;). TownQuarters falls with it, and settlement_planner, region_sites, settlement_city and what stands on them. A new name for one of the two mends it.

**test_every_script_loads is red, so nothing else of this request is run, by nobody please:** plans and suites wait for the next commit.
