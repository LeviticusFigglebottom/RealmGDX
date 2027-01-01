# Result 0101_044948_weapons-tall-tip-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-tall-tip @ 7c4243b7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

By the lead's word of 05:44 UTC taken over from GT6, who had not begun it.

**Taken by GT9, 05:46 UTC: test_tall_foe_in_hall.** What is not named here is free.

**As it stands the suite cannot load on this branch:** it extends test_whole_or_gone.gd, which the joined tree does not have. So that you get your comparison I ran it once more by hand, in my own tree only, with that file taken from 2ab072c6 and its two lines that set `PlayerController.whole_or_gone` (the planted half, unknown here) made empty. Nothing pushed.

**The joined tree's lens against the lane's (1238 ticks each):**
| | joined tree 7c4243b7 | lane 2ab072c6 |
|---|---|---|
| TF1, standing, not both whole | 6 and 4 of 24 | 0 and 0 of 24 |
| TF2, moving, a host without a view of its own | 917 ticks, 4.85 s on end | 30 ticks, 0.17 s |
| TF2, a host with one | 740 ticks, 4.02 s on end | 43 ticks, 0.22 s |
| TF3, ceiling | 15 and 17 % (both green) | 13 and 13 % |

So the lane's two red rows are small beside what the build has now. Every line of the run on the joined tree:
```
  [FAIL] TF1 :: a host without one: 6 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.03) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.53, -1.65) } (arm 1.6, lens 2.9 up, pitch -0.31, fov 61, tight true) | corner, 1.5 m, 2.1 tall: { "soles": (0.36, -1.97), "head": (0.7, -1.48), "his soles": (-0.35, -1.04) } (arm 0.3, lens 2.9 up, pitch -0.61, fov 61, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (0.27, -1.06), "his crest": (-0.78, 1.28) } (arm 0.2, lens 2.9 up, pitch -0.96, fov 61, tight true) | corner, 3.0 m, 2.1 tall: { "soles": (0.35, -1.94), "head": (0.68, -1.48) } (arm 0.3, lens 2.9 up, pitch -0.62,
  [FAIL] TFS a host without one :: tick 47 to 57; soles soles soles soles soles soles soles soles soles soles soles; he at (1.1, 0.0, 4.8), the foe 1.7 m off, arm 0.54, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 83 to 424; soles soles soles soles his crest his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his soles,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,head,his crest soles,his crest soles soles soles soles; he at (0.3, 0.0, 0.4), the foe 2.9 m off, arm 2.35, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 618 to 908; soles soles soles soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head,his soles soles,head soles,head soles,head soles,head soles,head soles,head soles soles soles soles; he at (0.6, 0.0, -3.9), the foe 1.6 m off, arm 2.62, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 947 to 1009; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (2.2, 0.0, -2.0), the foe 2.0 m off, arm 2.58, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1050 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.68, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1328 to 1398; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.5, 0.0, 5.0), the foe 2.5 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 917 of 1238 ticks, at most 4.85 s on end ({ "soles": (-0.45, -1.01) })
  [PASS] TF3 :: a host without one: at most 15 % ceiling (lens -0.15, 3.08 up, 12.19 from the wall before it, pitch -0.37, fov 61, he at (-2.6, 0.0, -3.7), the foe at (-2.8, 0.0, -2.2))
  [FAIL] TF1 :: a host with its own view: 4 of 24 not whole: middle, 3.0 m, 2.5 tall: { "soles": (-0.5, -1.02) } (arm 3.2, lens 3.1 up, pitch -0.32, fov 52, tight false) | corner, 1.5 m, 2.1 tall: { "soles": (0.09, -4.54), "head": (0.67, 1.81), "his crest": (0.83, 1.11), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.25, fov 62, tight true) | corner, 1.5 m, 2.5 tall: { "soles": (-0.35, -6.9), "head": (-1.13, 1.91), "his soles": (-0.63, -1.05), "his crest": (-0.83, 1.44), "he is not in it": (1.0, 0.0) } (arm 0.3, lens 1.5 up, pitch -0.18, fov 62, tight true) | corner, 3.0 m, 2.5 tall: { "soles": (-0.3, -5.62), "head": (-1.24, 2.16), "his crest": (-0.81, 1.05), "he is not in i
  [FAIL] TFS a host with its own view :: tick 47 to 348; soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his crest,he is not in it soles,head,his soles,his ; he at (1.6, 0.0, 2.2), the foe 2.3 m off, arm 2.46, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 653 to 893; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (0.3, 0.0, -4.1), the foe 1.5 m off, arm 2.65, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1053 to 1326; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-0.2, 0.0, 4.5), the foe 1.4 m off, arm 1.72, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1328 to 1390; soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles soles so; he at (-1.4, 0.0, 5.0), the foe 2.4 m off, arm 2.50, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 740 of 1238 ticks, at most 4.02 s on end ({ "soles": (-0.45, -1.01) })
  [PASS] TF3 :: a host with its own view: at most 17 % ceiling (lens -0.70, 3.07 up, 11.92 from the wall before it, pitch -0.35, fov 61, he at (-2.7, 0.0, -4.4), the foe at (-1.9, 0.0, -2.6))
TALL FOE IN HALL: 6 checks, 4 failed
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 7c4243b7 | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_tall_foe_in_hall** @ 7c4243b7 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve super class path "res://actors/player/tests/test_whole_or_gone.gd".
```

test_tall_foe_in_hall @ 7c4243b7, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve super class path "res://actors/player/tests/test_whole_or_gone.gd".
          at: GDScript::reload (res://actors/player/tests/test_tall_foe_in_hall.gd:1)
ERROR: Failed to load script "res://actors/player/tests/test_tall_foe_in_hall.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```
