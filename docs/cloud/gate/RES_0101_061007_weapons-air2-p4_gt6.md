# Result 0101_061007_weapons-air2-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-p4 @ b610d2a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 0

taken by GT6: suites probe_board_air, table_gear_on_back, test_arms_worn, test_bow_on_his_back, test_ride_pose, 06:11 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| table_gear_on_back [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_arms_worn [--fixed-fps 60] | b610d2a2 | pass | 36 | 3.3 | 0 |

**probe_board_air [--fixed-fps 60]** @ b610d2a2 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

**table_gear_on_back [--fixed-fps 60]** @ b610d2a2 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

table_gear_on_back [--fixed-fps 60] @ b610d2a2, lines asked for:
```
(none printed)
```
