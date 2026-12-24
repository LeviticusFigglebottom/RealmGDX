# Request 1224_181619_worldgen
- lane: worldgen
- branch: claude/one
- commit: b7919ac0ae3fdb382da84a76b34442e8baf3a5cb
- suites: test_region_lands
- note: the trunk against claude/prod-worldgen-home (red at 8 seeds: medium frozen 3.9 lands of 4; green at 40). claude/one may not hold this test: then take game/world/region/tests/test_region_lands.gd from 8436e257 and lay it over the trunk (say so, and say if the trunk's planner lacks what it calls). Run it three ways, one row each: as it is (8 seeds, tiny and medium); "-- seeds=40 sizes=medium"; "-- seeds=40" (all sizes; its seconds decide whether 40 becomes the default).
