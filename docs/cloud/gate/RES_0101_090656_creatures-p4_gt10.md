# Result 0101_090656_creatures-p4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-creatures-crag-p4 @ 66e29581; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 2 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 09:08 UTC: test_foe_climbs_camp, test_foe_climbs, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 66e29581 | **FAIL** rc=1 | 231 | 5.2 | 0 |
| test_foe_climbs [--fixed-fps 60] | 66e29581 | **FAIL** rc=1 | 182 | 4.8 | 0 |
| test_every_script_loads | 66e29581 | pass | 126 | 3.6 | 0 |

**test_foe_climbs_camp [--fixed-fps 60]** @ 66e29581 (rc=1, 231 s)
```
  [FAIL] FC9 the pack inside: 14 bites, 1645 steps with a hind end in the wall, 0 through one
SUMMARY: 10/11 PASS, 1 FAIL
```

**test_foe_climbs [--fixed-fps 60]** @ 66e29581 (rc=1, 182 s)
```
  [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
SUMMARY: 10/11 PASS, 1 FAIL
```
