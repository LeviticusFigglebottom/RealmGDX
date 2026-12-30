# Result 1230_010451_weapons-round2c_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-round2-1229 @ 45408673; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_every_script_loads, test_wind_mercy_lock, test_person_foe, test_fix_defeat, 01:09 UTC. **What is not named here is free.**

- **test_fix_defeat DW1** (standing still at the den) turns by chance, on 86ae5988 too (GT4, row 518 of the core list, with GT3 red and GT6 green there); no repeat here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 45408673 | pass | 118 | 3.2 | 0 |
| test_wind_mercy_lock [--fixed-fps 60] | 45408673 | pass | 86 | 3.2 | 0 |
| test_person_foe | 45408673 | pass | 56 | 3.2 | 0 |
| test_fix_defeat | 45408673 | **FAIL** rc=1 | 658 | 5.1 | 0 |
| test_fix_defeat (join_before_it) | 6cde8006 | pass | 658 | 4.9 | 0 |

**test_fix_defeat** @ 45408673 (rc=1, 658 s)
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1]
```
