# Result 1230_015542_worldgen_gt3 (part, 1 to come, 05:37 UTC, by GT3)
- branch: claude/prod-worldgen-r29 (the base of 580f8a80) @ 62c9a3d8e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_we_roof_every_km.on_base_62c9a3d8.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- GT3 helps GT12 with three runs on the BASE 62c9a3d8e, 05:40 UTC: test_settlement_placement, test_settlement_services, test_we_roof_every_km.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_placement.on_base_62c9a3d8 | **red** | 141 | 3.2 | 0 |
| test_settlement_services.on_base_62c9a3d8 | PASS | 87 | 3.2 | 1 |

test_settlement_placement.on_base_62c9a3d8:
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```
