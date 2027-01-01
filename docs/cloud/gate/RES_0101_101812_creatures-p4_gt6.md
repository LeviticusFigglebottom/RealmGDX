# Result 0101_101812_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 35bb256f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs_camp, test_foe_climbs, test_every_script_loads, 10:19 UTC. **What is not named here is free.**

**On 35bb256f: test_foe_climbs_camp 11 of 11** (on the camp's own ground 14 blows, 8 of them late), **test_every_script_loads follows, test_foe_climbs 10 of 11: FU4 is still red, 11 bites on open ground and 0 up on the block.** The cure in this commit ("the spring carries up on to a stone") does not take hold at FU4's place: the wood's pack by day, a low block of 0.44 m, he stands still. It is the same red since c9caa755 (GT5, GT7, GT10; 7 bites on its parent 288eb6aa). The men's rows are all green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 35bb256f | pass | 239 | 5.0 | 0 |
| test_foe_climbs [--fixed-fps 60] | 35bb256f | **FAIL** rc=1 | 170 | 4.5 | 0 |
| test_every_script_loads | 35bb256f | pass | 126 | 3.7 | 0 |

**test_foe_climbs [--fixed-fps 60]** @ 35bb256f (rc=1, 170 s)
```
  [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
SUMMARY: 10/11 PASS, 1 FAIL
```
