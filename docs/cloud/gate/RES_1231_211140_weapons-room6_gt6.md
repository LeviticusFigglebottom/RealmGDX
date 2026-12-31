# Result 1231_211140_weapons-room6_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ d22897e2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, test_lock_choice, test_camera_lock_mouse, 21:13 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on d22897e2: 3 of 7 (1 of 7 on fb4f15ba), the lens is at work here now:**
- TF3 green: at most 13 % ceiling (100 % before).
- TF1: 4 and 3 of 24 pictures not whole (10 and 8 before), **all that are named stand in the corner**, where the arm has 0.1 to 0.3 m; in two of them, without a view of his own, he is not in the picture at all.
- TF2: 129 and 141 of 1238 ticks, 0.88 and 0.42 s on end (309 and 322; 1.60 and 1.38 s), and only by the soles, a hair over the edge (-1.01).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | d22897e2 | **FAIL** rc=4 | 50 | 3.6 | 0 |
| test_room_lens_places [--fixed-fps 60] | d22897e2 | **FAIL** rc=5 | 642 | 5.2 | 0 |
| test_lock_choice | d22897e2 | pass | 44 | 3.5 | 0 |
| test_camera_lock_mouse | d22897e2 | pass | 50 | 3.3 | 0 |

**test_tall_foe_in_hall** @ d22897e2 (rc=4, 50 s)
```
  [FAIL] TF1 :: a host without one: 4 of 24 not whole: corner, 1.5 m, 2.1 tall: { "soles": (-0.14, -4.65), "head": (-0.37, 1.66), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (-0.18, -5.98), "head": (-0.34, 1.44), "his crest": (-0.19, 1.19), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.18, fov 62, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (-0.14, -4.36), "head": (-0.38, 1.74), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.27, fov 62, tight true) | corner, 3.0 m, 2.5 tal
  [FAIL] TF2 :: a host without one: 129 of 1238 ticks, at most 0.88 s on end ({ "soles": (0.22, -1.01) })
  [FAIL] TF1 :: a host with its own view: 3 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (0.2, -1.22), "his crest": (-0.68, 1.22) } (arm 0.3, lens 2.3 up, pitch -0.60, fov 73, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (0.22, -1.12), "his crest": (-0.4, 1.13) } (arm 0.1, lens 2.2 up, pitch -0.74, fov 73, tight true) | corner, 3.0 m, 2.5 tall: { "soles": (0.16, -1.2), "his crest": (-0.78, 1.21) } (arm 0.1, lens 2.2 up, pitch -0.64, fov 73, tight true)
  [FAIL] TF2 :: a host with its own view: 141 of 1238 ticks, at most 0.42 s on end ({ "soles": (-0.24, -1.01) })
TALL FOE IN HALL: 7 checks, 4 failed
```

**test_room_lens_places [--fixed-fps 60]** @ d22897e2 (rc=5, 642 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 82 of 1345 ticks
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 13 %
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 %
  [FAIL] RP1 :: flagon: cut above the hips in 70 of 2266 ticks
  [FAIL] RP1 :: delve: cut above the hips in 98 of 16610 ticks
```
