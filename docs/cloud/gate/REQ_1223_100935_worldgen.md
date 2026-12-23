# Request 1223_100935_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-lands
- commit: 7c1422a05b35cf627bf2950bb1c79f6091ce2a67
- suites: test_region_lands (first; if it parses, once more as: test_region_lands -- seeds=40 sizes=tiny,small,medium,large,huge, one size a process side by side, all its L and T lines into the answer) test_region_plan test_region_sites
