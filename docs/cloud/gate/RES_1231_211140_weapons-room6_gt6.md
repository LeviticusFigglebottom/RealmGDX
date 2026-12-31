# Result 1231_211140_weapons-room6_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-weapons-p8 @ d22897e2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, test_lock_choice, test_camera_lock_mouse, 21:13 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | d22897e2 | **FAIL** rc=4 | 50 | 3.6 | 0 |

**test_tall_foe_in_hall** @ d22897e2 (rc=4, 50 s)
```
  [FAIL] TF1 :: a host without one: 4 of 24 not whole: corner, 1.5 m, 2.1 tall: { "soles": (-0.14, -4.65), "head": (-0.37, 1.66), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (-0.18, -5.98), "head": (-0.34, 1.44), "his crest": (-0.19, 1.19), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.18, fov 62, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (-0.14, -4.36), "head": (-0.38, 1.74), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.27, fov 62, tight true) | corner, 3.0 m, 2.5 tal
  [FAIL] TF2 :: a host without one: 129 of 1238 ticks, at most 0.88 s on end ({ "soles": (0.22, -1.01) })
  [FAIL] TF1 :: a host with its own view: 3 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (0.2, -1.22), "his crest": (-0.68, 1.22) } (arm 0.3, lens 2.3 up, pitch -0.60, fov 73, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (0.22, -1.12), "his crest": (-0.4, 1.13) } (arm 0.1, lens 2.2 up, pitch -0.74, fov 73, tight true) | corner, 3.0 m, 2.5 tall: { "soles": (0.16, -1.2), "his crest": (-0.78, 1.21) } (arm 0.1, lens 2.2 up, pitch -0.64, fov 73, tight true)
  [FAIL] TF2 :: a host with its own view: 141 of 1238 ticks, at most 0.42 s on end ({ "soles": (-0.24, -1.01) })
TALL FOE IN HALL: 7 checks, 4 failed
```
