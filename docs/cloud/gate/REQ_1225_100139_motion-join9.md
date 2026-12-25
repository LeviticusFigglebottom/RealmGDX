# Request 1225_100139_motion-join9
- lane: motion-join9
- branch: claude/prod-motion-ride
- commit: 43c5316612acf84e5ad1393f3e26bd44f1487e89
- suites: test_every_script_loads test_valley_mounts test_horse_ride test_dismount_hillside test_valley_saddle test_place_dismount test_mod_lint
- note: URGENT, the ride for batch 9 (joined with its tip c667554d14c68928553bcc31764b1ee24d211a2c). [FAIL] lines in full, and the PERF lines. A red one: is it red on c667554d14c68928553bcc31764b1ee24d211a2c too? test_mod_lint = tools/mod_lint's own tests (the fixture expected.json).
