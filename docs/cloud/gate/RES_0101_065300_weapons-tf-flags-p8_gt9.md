# Result 0101_065300_weapons-tf-flags-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-tf-flags @ 8d7cc550; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 07:16 UTC: test_tall_foe_in_hall.** What is not named here is free.

**In number: the same as the joined tree 7c4243b7 to the tick** (917 of 1238 ticks, 4.85 s on end, without a view of its own; 0101_044948_weapons-tall-tip-p8_gt9), so whatever this branch switches does not act in this suite.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 8d7cc550 | **FAIL** rc=4 | 42 | 3.6 | 0 |

**test_tall_foe_in_hall** @ 8d7cc550 (rc=4, 42 s)
```
  [FAIL] TF1 :: a host without one: 6 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.03) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.53, -1.65) } (arm 1.6, lens 2.9 up, pitch -0.31, fov 61, tight true) | corner, 1.5 m, 2.1 tall: { "soles": (0.36, -1.97), "head": (0.7, -1.48), "his soles": (-0.35, -1.04) } (arm 0.3, lens 2.9 up, pitch -0.61, fov 61, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (0.27, -1.06), "his crest": (-0.78, 1.28) } (arm 0.2, lens 2.9 up, pitch -0.96, fov 61, tight true) | corner, 3.
  [FAIL] TFS a host without one :: tick 47 to 57; soles soles soles soles soles soles soles soles soles soles soles; he at (1.1, 0.0, 4.8), the foe 1.7 m off, arm 0.54, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 83 to 424; soles soles soles soles his crest his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,his crest soles soles soles soles; he at (0.3, 0.0, 0.4), the foe 2.9 m off, arm 2.35, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 618 to 908; soles soles soles soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head soles,head soles,head soles,head soles,head soles,head soles soles soles soles; he at (0.6, 0.0, -3.9), the foe 1.6 m off, arm 2.62, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 947 to 1009; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (2.2, 0.0, -2.0), the foe 2.0 m off, arm 2.58, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1050 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.68, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1328 to 1398; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.5, 0.0, 5.0), the foe 2.5 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 917 of 1238 ticks, at most 4.85 s on end ({ "soles": (-0.45, -1.01) })
  [FAIL] TF1 :: a host with its own view: 4 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.02) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | corner, 1.5 m, 2.1 tall: { "soles": (0.09, -4.54), "head": (0.67, 1.81), "his crest": (0.83, 1.11), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (-0.35, -6.9), "head": (-1.13, 1.91), "his soles": (-0.63, -1.05), "his crest": (-0.83, 1.44), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.18, fov 62, tight true) | corner, 3.0 m, 2.
  [FAIL] TFS a host with its own view :: tick 47 to 348; soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his ; he at (1.6, 0.0, 2.2), the foe 2.3 m off, arm 2.46, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 653 to 893; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (0.3, 0.0, -4.1), the foe 1.5 m off, arm 2.65, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1053 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.72, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1328 to 1390; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.4, 0.0, 5.0), the foe 2.4 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 740 of 1238 ticks, at most 4.02 s on end ({ "soles": (-0.45, -1.01) })
TALL FOE IN HALL: 7 checks, 4 failed
```

test_tall_foe_in_hall @ 8d7cc550, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       middle, 1.5 m, 2.1 tall: both whole (arm 4.0, lens 2.9 up, pitch -0.30, fov 52, tight false)
       middle, 1.5 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.37, fov 61, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 4.0, lens 2.9 up, pitch -0.31, fov 52, tight false)
       middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.03) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false)
       across, 1.5 m, 2.1 tall: both whole (arm 2.8, lens 2.8 up, pitch -0.35, fov 61, tight true)
       across, 1.5 m, 2.5 tall: both whole (arm 3.0, lens 3.1 up, pitch -0.37, fov 61, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 2.8, lens 2.9 up, pitch -0.36, fov 61, tight true)
       across, 3.0 m, 2.5 tall: both whole (arm 3.6, lens 3.1 up, pitch -0.33, fov 52, tight false)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 5.2, lens 3.0 up, pitch -0.29, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: both whole (arm 6.0, lens 3.1 up, pitch -0.33, fov 52, tight false)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 5.2, lens 3.0 up, pitch -0.29, fov 52, tight false)
       along the side wall, 3.0 m, 2.5 tall: both whole (arm 6.0, lens 3.1 up, pitch -0.32, fov 52, tight false)
       back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.53, -1.65) } (arm 1.6, lens 2.9 up, pitch -0.31, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: both whole (arm 2.8, lens 3.1 up, pitch -0.35, fov 61, tight true)
       back to the end wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.9 up, pitch -0.35, fov 61, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.33, fov 61, tight true)
       back to the side wall, 1.5 m, 2.1 tall: both whole (arm 3.1, lens 2.9 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.32, fov 61, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.2, lens 2.9 up, pitch -0.35, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.34, fov 61, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.36, -1.97), "head": (0.7, -1.48), "his soles": (-0.35, -1.04) } (arm 0.3, lens 2.9 up, pitch -0.61, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (0.27, -1.06), "his crest": (-0.78, 1.28) } (arm 0.2, lens 2.9 up, pitch -0.96, fov 61, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.35, -1.94), "head": (0.68, -1.48) } (arm 0.3, lens 2.9 up, pitch -0.62, fov 61, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (0.27, -1.04), "his crest": (-1.02, 1.62) } (arm 0.3, lens 2.9 up, pitch -0.92, fov 61, tight true)
  [FAIL] TF1 :: a host without one: 6 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.03) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.53, -1.65) } (arm 1.6, lens 2.9 up, pitch -0.31, fov 61, tight true) | corner, 1.5 m, 2.1 tall: { "soles": (0.36, -1.97), "head": (0.7, -1.48), "his soles": (-0.35, -1.04) } (arm 0.3, lens 2.9 up, pitch -0.61, fov 61, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (0.27, -1.06), "his crest": (-0.78, 1.28) } (arm 0.2, lens 2.9 up, pitch -0.96, fov 61, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (0.35, -1.94), "head": (0.68, -1.48) } (arm 0.3, lens 2.9 up, pitch -0.62, fov 61, tight true) | corner, 3.0 m, 2.5 tall: { "soles": (0.27, -1.04), "his crest": (-1.02, 1.62) } (arm 0.3, lens 2.9 up, pitch -0.92, fov 61, tight true)
  [FAIL] TFS a host without one :: tick 47 to 57; soles soles soles soles soles soles soles soles soles soles soles; he at (1.1, 0.0, 4.8), the foe 1.7 m off, arm 0.54, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 83 to 424; soles soles soles soles his crest his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,his crest soles soles soles soles; he at (0.3, 0.0, 0.4), the foe 2.9 m off, arm 2.35, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 618 to 908; soles soles soles soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head soles,head soles,head soles,head soles,head soles,head soles soles soles soles; he at (0.6, 0.0, -3.9), the foe 1.6 m off, arm 2.62, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 947 to 1009; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (2.2, 0.0, -2.0), the foe 2.0 m off, arm 2.58, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1050 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.68, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1328 to 1398; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.5, 0.0, 5.0), the foe 2.5 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 917 of 1238 ticks, at most 4.85 s on end ({ "soles": (-0.45, -1.01) })
  [PASS] TF3 :: a host without one: at most 15 % ceiling (lens -0.15, 3.08 up, 12.19 from the wall before it, pitch -0.37, fov 61, he at (-2.6, 0.0, -3.7), the foe at (-2.8, 0.0, -2.2))
       middle, 1.5 m, 2.1 tall: both whole (arm 4.0, lens 2.9 up, pitch -0.30, fov 52, tight false)
       middle, 1.5 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.37, fov 61, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 3.9, lens 2.9 up, pitch -0.32, fov 52, tight false)
       middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.02) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false)
       across, 1.5 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.31, fov 52, tight false)
       across, 1.5 m, 2.5 tall: both whole (arm 3.0, lens 3.1 up, pitch -0.37, fov 61, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 2.8, lens 2.8 up, pitch -0.35, fov 61, tight true)
       across, 3.0 m, 2.5 tall: both whole (arm 3.0, lens 3.1 up, pitch -0.40, fov 61, tight true)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 4.3, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: both whole (arm 4.9, lens 3.1 up, pitch -0.33, fov 52, tight false)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 4.3, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 3.0 m, 2.5 tall: both whole (arm 4.9, lens 3.1 up, pitch -0.33, fov 52, tight false)
       back to the end wall, 1.5 m, 2.1 tall: both whole (arm 3.0, lens 2.8 up, pitch -0.32, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.32, fov 61, tight true)
       back to the end wall, 3.0 m, 2.1 tall: both whole (arm 3.2, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.33, fov 61, tight true)
       back to the side wall, 1.5 m, 2.1 tall: both whole (arm 2.3, lens 2.7 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.35, fov 61, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 2.5, lens 2.7 up, pitch -0.35, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.38, fov 61, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.09, -4.54), "head": (0.67, 1.81), "his crest": (0.83, 1.11), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (-0.35, -6.9), "head": (-1.13, 1.91), "his soles": (-0.63, -1.05), "his crest": (-0.83, 1.44), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.18, fov 62, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (-0.26, -4.87), "head": (-1.32, 2.36), "he is not in it": (1.0, 0.0) } (arm 0.2, lens 1.5 up, pitch -0.27, fov 62, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (-0.3, -5.62), "head": (-1.24, 2.16), "his crest": (-0.81, 1.05), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.23, fov 62, tight true)
  [FAIL] TF1 :: a host with its own view: 4 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.02) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | corner, 1.5 m, 2.1 tall: { "soles": (0.09, -4.54), "head": (0.67, 1.81), "his crest": (0.83, 1.11), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (-0.35, -6.9), "head": (-1.13, 1.91), "his soles": (-0.63, -1.05), "his crest": (-0.83, 1.44), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.18, fov 62, tight true) | corner, 3.0 m, 2.5 tall: { "soles": (-0.3, -5.62), "head": (-1.24, 2.16), "his crest": (-0.81, 1.05), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.23, fov 62, tight true)
  [FAIL] TFS a host with its own view :: tick 47 to 348; soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his ; he at (1.6, 0.0, 2.2), the foe 2.3 m off, arm 2.46, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 653 to 893; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (0.3, 0.0, -4.1), the foe 1.5 m off, arm 2.65, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1053 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.72, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1328 to 1390; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.4, 0.0, 5.0), the foe 2.4 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 740 of 1238 ticks, at most 4.02 s on end ({ "soles": (-0.45, -1.01) })
  [PASS] TF3 :: a host with its own view: at most 17 % ceiling (lens -0.70, 3.07 up, 11.92 from the wall before it, pitch -0.35, fov 61, he at (-2.7, 0.0, -4.4), the foe at (-1.9, 0.0, -2.6))
       middle, 1.5 m, 2.1 tall: both whole (arm 4.0, lens 2.9 up, pitch -0.31, fov 52, tight false)
       middle, 1.5 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.37, fov 61, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 3.9, lens 2.9 up, pitch -0.31, fov 52, tight false)
       middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.02) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false)
       across, 1.5 m, 2.1 tall: both whole (arm 2.8, lens 2.7 up, pitch -0.34, fov 61, tight true)
       across, 1.5 m, 2.5 tall: both whole (arm 3.0, lens 3.1 up, pitch -0.37, fov 61, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 2.8, lens 2.8 up, pitch -0.35, fov 61, tight true)
       across, 3.0 m, 2.5 tall: both whole (arm 3.6, lens 3.1 up, pitch -0.33, fov 52, tight false)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 4.2, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: both whole (arm 4.9, lens 3.1 up, pitch -0.33, fov 52, tight false)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 4.3, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 3.0 m, 2.5 tall: both whole (arm 4.9, lens 3.1 up, pitch -0.33, fov 52, tight false)
       back to the end wall, 1.5 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.32, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.32, fov 61, tight true)
       back to the end wall, 3.0 m, 2.1 tall: both whole (arm 3.2, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 3.1, lens 3.1 up, pitch -0.33, fov 61, tight true)
       back to the side wall, 1.5 m, 2.1 tall: both whole (arm 2.7, lens 2.8 up, pitch -0.33, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.32, fov 61, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.2, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: both whole (arm 3.2, lens 3.1 up, pitch -0.34, fov 61, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.09, -4.54), "head": (0.67, 1.81), "his crest": (0.83, 1.11), "he is not in it": (1.0, 0.0) } (arm 0.2, lens 1.5 up, pitch -0.25, fov 62, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (-0.36, -6.9), "head": (-1.14, 1.92), "his soles": (-0.63, -1.05), "his crest": (-0.83, 1.44), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.18, fov 62, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (-0.26, -4.87), "head": (-1.32, 2.36), "he is not in it": (1.0, 0.0) } (arm 0.2, lens 1.5 up, pitch -0.27, fov 62, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (-0.3, -5.62), "head": (-1.24, 2.16), "his crest": (-0.81, 1.05), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.23, fov 62, tight true)
  [PASS] TF4 :: planted: 4 of 24 not whole
TALL FOE IN HALL: 7 checks, 4 failed
```
