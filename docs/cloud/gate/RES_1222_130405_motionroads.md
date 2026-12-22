# Result 1222_130405_motionroads
- branch: claude/prod-motion-roads @ f6bc2139459342f9ee5366c51e7ef3f034777001; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME
- all PASS, SCRIPT ERROR 0, no engine orphans

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_hand_grip | PASS | 41 | direct (not a row in run_godot_headless_ci.ps1) |
| test_road_life_journey | PASS | 397 | RJ17/RJ18p fixed |
| test_wayside_journey | PASS | 504 | |
| test_walk_smooth | PASS | 562 | headless numbers, not a GPU frame-pacing verdict |
| data_tools | PASS 76/76 | 848 | mod_lint fixture fixed |
