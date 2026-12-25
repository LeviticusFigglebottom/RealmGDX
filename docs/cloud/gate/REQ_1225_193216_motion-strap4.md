# Request 1225_193216_motion-strap4
- lane: motion-strap4
- branch: claude/prod-motion-mount
- commit: 70b9dff019f94cfedfd7984c1dcd71198f3ae2bb
- suites: test_ride_pose test_getting_on test_every_script_loads test_valley_mounts test_n_horse_e2e test_valley_saddle test_saddle_pass
The final head; it takes the place of motion-strap2 (drop that one). test_ride_pose first, please: run it with MOUNT_TRACE=1 in the environment and paste its TR lines from 0.36 on if a MOUNT row is red. All FAIL lines.
