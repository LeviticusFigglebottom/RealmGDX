# Request 1223_020322_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: 5a25641f3492ac635004f62f1630f0a8b3de40fc
- suites: does NOT replace 1223_015353_worldgen: let that run to its end on cbc5deff, all but test_region_sweep. Here only: test_finished_houses test_region_sweep test_settlement_dress. Print every line of test_finished_houses, FAIL / ERROR / SCRIPT ERROR lines and the memory line of the others
