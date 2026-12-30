# Request 1230_164551_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try1
- commit: 94544f55eea531051f6ddb440a60a598150334ba

Number 5 as new journeys would have it (one commit gives it to them, for this run only). The run of placement in 1230_161035 with REALM_COUNTRY=towns judged number 3: these suites lay NEW_JOURNEYS, not the variable. Please, with every indented line that stands before a FAIL uncut:
- every_script_loads
- game/world/region/tests/test_who_stands_where.gd -- seeds=1,2,3,4      (its whole output, please: the towns are what is wanted)
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/tests/test_quarters.gd
- game/world/settlement/tests/test_settlement_looks.gd
- game/world/settlement/tests/test_settlement_animals.gd
- game/world/settlement/tests/test_settlement_services.gd
- game/world/settlement/tests/test_settlement_voice.gd
- game/world/settlement/dress/tests/test_settlement_dress.gd
- game/world/settlement/dress/tests/test_quarter_edge_places.gd
- game/scenes/valley/n/tests/test_n_city_day.gd
- game/world/region/tests/test_region_pages.gd

And of 1230_162503: the indented lines of test_settlement_placement (4 faults) and of test_settlement_dress (seed 2, 3 breaches), uncut, if the logs are still there.
