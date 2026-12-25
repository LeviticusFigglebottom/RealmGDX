# Request 1225_195918_motion-down2
- lane: motion-down2
- branch: claude/prod-motion-getting-down
- commit: dfeb680b17eef219264e6994b1b7019cd468b794
- suites: test_ride_pose test_getting_down test_mount_saved_e2e test_valley_mounts test_every_script_loads test_getting_on test_dismount_hillside test_valley_saddle test_n_horse_e2e test_saddle_fight test_horse_river
Getting on and off as ONE sha for batch 11; it takes the place of motion-strap5 and motion-down1 (drop both). In this order, please. test_ride_pose with MOUNT_TRACE=1, TR lines only if a MOUNT row is red. All FAIL lines, the DISMOUNT and HELD rows, and all rows of test_getting_down and test_mount_saved_e2e.
