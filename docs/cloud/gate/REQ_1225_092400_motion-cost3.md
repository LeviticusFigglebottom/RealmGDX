# Request 1225_092400_motion-cost3
- lane: motion-cost3
- branch: claude/prod-motion-ride
- commit: 0e9ce8d3d1fcf7ecc0e34b28fa9747273ac74cab
- suites: test_every_script_loads test_horse_ride test_horse_gaits test_valley_mounts
- note: TICK COST again, urgent for batch 9. test_valley_mounts alone on its machine, one after the other on the same machine: e6a20152c, 0e9ce8d3d1fcf7ecc0e34b28fa9747273ac74cab, 0e9ce8d3d1fcf7ecc0e34b28fa9747273ac74cab, e6a20152c; the PERF lines of each with its commit. [FAIL] lines in full.
