# Result 1222_101915_motionticks2
- branch: claude/prod-motion-ticks-2 @ a2e6f857938f49efcc94f8e4e13285f86ed7d47e; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores
- all PASS

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_tree_switch | PASS 5/5 | 5 | direct (not a row in run_godot_headless_ci.ps1) |
| test_ride_pose | PASS 37/37 | 5 | |
| test_two_players | PASS 19 checks | 11 | direct |
| test_camera_lock_mouse | PASS 60 checks | 2 | direct |
| test_hand_grip | PASS 818 checks | 33 | direct |
| test_rig | PASS 174 checks | 134 | |
| test_valley_mounts | PASS 100/100 | 142 | PERF line passes under load |
| test_walk_smooth | PASS 286/286 | 669 | headless motion numbers, not a frame-pacing verdict on a GPU |

- SCRIPT ERROR: 0; engine orphans: none reported
