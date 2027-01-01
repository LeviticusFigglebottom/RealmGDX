# Result 0101_101812_creatures-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 35bb256f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs_camp, test_foe_climbs, test_every_script_loads, 10:19 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 35bb256f | pass | 239 | 5.0 | 0 |
| test_foe_climbs [--fixed-fps 60] | 35bb256f | **FAIL** rc=1 | 170 | 4.5 | 0 |

**test_foe_climbs [--fixed-fps 60]** @ 35bb256f (rc=1, 170 s)
```
  [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
SUMMARY: 10/11 PASS, 1 FAIL
```
