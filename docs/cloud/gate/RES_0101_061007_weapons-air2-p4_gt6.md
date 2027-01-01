# Result 0101_061007_weapons-air2-p4_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-weapons-p4 @ b610d2a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 1

taken by GT6: suites probe_board_air, table_gear_on_back, test_arms_worn, test_bow_on_his_back, test_ride_pose, 06:11 UTC. **What is not named here is free.**

**test_gear_on_back.gd does not compile since aebac25601, so nothing that stands on it can run (probe_board_air, table_gear_on_back, test_gear_on_back):** line 299 asks `FigureOps.BONES`; the list is in `RigParts` (rig/rig_parts.gd:23). Still so on the tip 65d6c248e0. **The rows "one_word_mended" are run with that one word changed in GT6's own tree, nothing else.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| table_gear_on_back [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_arms_worn [--fixed-fps 60] | b610d2a2 | pass | 36 | 3.3 | 0 |
| test_ride_pose | b610d2a2 | pass | 40 | 3.5 | 0 |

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
