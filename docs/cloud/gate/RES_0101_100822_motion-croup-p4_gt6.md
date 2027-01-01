# Result 0101_100822_motion-croup-p4_gt6 (part, 5 to come, by GT6)
- branch: claude/prod-motion-croupjoin @ 285e6430; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_gear_on_back, test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_arms_worn, test_cloak_statures, 10:09 UTC. **What is not named here is free.**

**test_cloak_rider on 285e6430: CR4 red at the trot, NEW: the hem goes 10.2 cm into her croup.** At the canter 3.1 cm (allowed), halt and gallop 0. Before this hem (SK's join 64174805, run here an hour ago; 91a5118e and 83268718 too) it was 0.0 at every gait. So where the hem now lies on the croup, it does not follow her back's rise and fall at the trot. The other 14 rows green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_gear_on_back [--fixed-fps 60] | 285e6430 | pass | 62 | 3.7 | 0 |
| test_cloak_rider [--fixed-fps 60] | 285e6430 | **FAIL** rc=1 | 40 | 3.7 | 0 |

**test_cloak_rider [--fixed-fps 60]** @ 285e6430 (rc=1, 40 s)
```
  [FAIL] CR4 trot: the hem 0.102 m into her croup at most
```
