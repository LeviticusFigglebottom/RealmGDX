# Result 1230_015542_worldgen_gt3 (part, 1 to come, 05:38 UTC, by GT3)
- branch: claude/prod-worldgen-r29 (the base of 580f8a80) @ 62c9a3d8e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_we_roof_every_km.on_base_62c9a3d8.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- GT3 helps GT12 with three runs on the BASE 62c9a3d8e, 05:40 UTC: test_settlement_placement, test_settlement_services, test_we_roof_every_km.

- **test_settlement_placement on the base: red as well, but smaller.** "nothing loose, nothing askew": 2 faults here (way 1, hamlet_1 1) against 16 on 580f8a80 (GT12: hamlet_3 12, hamlet_2 1, hamlet_1 3). "a well in the middle of the way is caught" is red on both. So the row is old, 14 more faults come with the wide country.
- **test_settlement_services on the base: GREEN.** Its red on 580f8a80 (GT12) comes with the switch.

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
