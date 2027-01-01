# Result 0101_121748_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 3b650e21; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs, test_foe_climbs_camp, test_wolves_wary, 12:19 UTC. **What is not named here is free.**

**All three green on 3b650e21. FU4, red since c9caa755, is cured: the wolves bite 11 times on open ground and 11 times up on the block.** The camp 13 of 13 (two rows more than on 35bb256f), the men's rows as before.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs [--fixed-fps 60] | 3b650e21 | pass | 173 | 4.5 | 0 |
| test_foe_climbs_camp [--fixed-fps 60] | 3b650e21 | pass | 331 | 5.0 | 0 |
| test_wolves_wary | 3b650e21 | pass | 120 | 4.8 | 0 |

