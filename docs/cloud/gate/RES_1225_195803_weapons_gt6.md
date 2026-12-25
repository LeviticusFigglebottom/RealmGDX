# Result 1225_195803_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-trunk @ eae5b116; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_shot_as_drawn, 20:00 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn [--fixed-fps 60] | eae5b116 | **FAIL** rc=2 | 456 | 4.7 | 0 |

**test_shot_as_drawn [--fixed-fps 60]** @ eae5b116 (rc=2, 456 s)
```
  [FAIL] ASE turned across the north first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
  [FAIL] ASL planted, more is owed than he is behind by, turned across the north first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
```
