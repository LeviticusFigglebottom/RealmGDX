# Request 1230_161035_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five
- commit: a66afba4847343ac128cb944d901d863be4f21af
- suites, in this order: test_every_script_loads, test_seat_in_reach, test_seats (all four parts, and small=1), test_region_plan, test_town_forms, test_people_walls, test_people_halls, test_two_countries, test_journey_countries, test_settlement_placement with REALM_COUNTRY=towns
- commit is country number 5 (towns with their people's walls, halls and seats); NEW_JOURNEYS is still 3, so the suites that lay a country by number do it themselves
- please print every line of test_seat_in_reach uncut (it tells which place each journey has as its seat, how far, and what missed), and every FAIL with the indented lines before it
- stop after the first two when every_script_loads is red

