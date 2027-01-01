# Result 0101_132405_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 620c81ce; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs_camp, test_foe_climbs, test_every_script_loads, 13:25 UTC. **What is not named here is free.**

**test_foe_climbs_camp on 620c81ce: 12 of 13, NEW red: FC12. Shot at from inside, the beast that waits before the door stands 69 steps in his sight after the two seconds are over** (0 on 3b650e21, run here this morning; planted 276, then 293). So it draws out of his sight later than it did, or comes back.
What this commit was for is done: FC9 has 0 steps with a hind end in the wall (36 on 3b650e21), 10 bites (14). The rest green, the men's 14 blows with 8 late as before.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 620c81ce | **FAIL** rc=1 | 353 | 5.2 | 0 |
| test_foe_climbs [--fixed-fps 60] | 620c81ce | pass | 177 | 4.5 | 0 |
| test_every_script_loads | 620c81ce | pass | 122 | 3.7 | 0 |

**test_foe_climbs_camp [--fixed-fps 60]** @ 620c81ce (rc=1, 353 s)
```
  [FAIL] FC12 shot at from inside (2): 69 steps in his sight after two seconds; planted (2): 276
SUMMARY: 12/13 PASS, 1 FAIL
```
