# Result 1225_195803_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-trunk @ eae5b116; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: test_shot_as_drawn, 20:01 UTC.

**test_shot_as_drawn on eae5b116: 108 of 110. The two reds (ASE and ASL "turned across the north first") are the test's setup, not the arrow: he never turns across the north here.** The arrow itself is quiet: the mark leaps by 13.1 degrees and it turns by at most 1.6 in a frame, as in the five green rows past the trunks.
- Both rows also ask that the bow's angle has counted past PI (`round > PI`), as the proof that he went over the seam. It counts **0.12**.
- Why, read from `_round` (test_shot_as_drawn.gd:523) and not tried: he looks away by `PI - |way| + 0.6` and is then turned back to the lane, and `rotate_toward` takes the shorter way. On this box the lane chosen has `way` = 0.12, nearly the opposite of the seam, so he looks away by 3.62 rad, more than half a circle; the shorter way back does not touch the seam. The setup holds only for lanes with `|way|` above 0.6.
- For the same reason the plant (ASL) cannot bite: nothing is owed when he does not cross.
- Cure for the test: turn him back in two steps (first over the seam to the far side, then on to the lane), or let `_lane` take for this row only a lane with `|way| > 0.7`. The mended seam in `rig_actor.gd` is therefore neither proved nor disproved by this run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn [--fixed-fps 60] | eae5b116 | **FAIL** rc=2 | 456 | 4.7 | 0 |

**test_shot_as_drawn [--fixed-fps 60]** @ eae5b116 (rc=2, 456 s)
```
  [FAIL] ASE turned across the north first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
  [FAIL] ASL planted, more is owed than he is behind by, turned across the north first (the bow's angle counts 0.12): the mark leaps by 13.1 degrees, the arrow turns by at most 1.6 in a frame
```
