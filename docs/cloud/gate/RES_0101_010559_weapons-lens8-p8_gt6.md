# Result 0101_010559_weapons-lens8-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 0cc82517; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_room_lens, test_whole_or_gone, test_tight_camera, 01:08 UTC. **What is not named here is free.**

**test_room_lens 21 of 24, the same three as on 99102909 (lens7).**
- **RL9 "the leaf of a door on its wall gives way": the test's stage no longer fits the new rule.** Since 99102909 `_is_leaf` ends with a ray upward 0.6 m behind the leaf: no roof there, no leaf. The test hangs its leaf free in the air, with nothing above it, so the answer is now always "no" (read in the sources, not tried). A ceiling over the three boards makes the row ask again what it says; a fourth row without one could then hold the new rule. The two other RL9 rows are green, but without a ceiling they can no longer turn red.
- RL2 in the small house: 191 and 198 of 1522 ticks, as on every commit since a0fb322f.

test_tight_camera: superseded by 0101_012810_weapons-lens9-p8, where GT6 has it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 0cc82517 | pass | 179 | 5.0 | 0 |
| test_room_lens | 0cc82517 | **FAIL** rc=3 | 209 | 3.6 | 0 |
| test_whole_or_gone | 0cc82517 | pass | 170 | 3.6 | 0 |

**test_room_lens** @ 0cc82517 (rc=3, 209 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.06 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
  [FAIL] RL9 :: the leaf of a door on its wall gives way
ROOM LENS: 24 checks, 3 failed
```
