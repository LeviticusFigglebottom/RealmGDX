# Result 0101_132405_creatures-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 620c81ce; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs_camp, test_foe_climbs, test_every_script_loads, 13:25 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 620c81ce | **FAIL** rc=1 | 353 | 5.2 | 0 |

**test_foe_climbs_camp [--fixed-fps 60]** @ 620c81ce (rc=1, 353 s)
```
  [FAIL] FC12 shot at from inside (2): 69 steps in his sight after two seconds; planted (2): 276
SUMMARY: 12/13 PASS, 1 FAIL
```
