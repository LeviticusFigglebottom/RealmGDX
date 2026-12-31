# Result 1231_192529_dungeons-t26-p4_gt3 (FINAL, 19:32 UTC, by GT3)
- branch: claude/prod-dungeons-trial26-p4 @ 017de2312; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**berend_film.gd of the commit does not load, here or on the PC:** `HoweLight` (line 22) is declared nowhere: howe_light.gd has no `class_name`. `MY_COPY_berend_film` is the same file with `const HoweLight := preload("res://world/dungeons/db/howe_light.gd")` under `extends`; its lines are the answer to the question.

**With that line it walks through to its end** (148 s, no SCRIPT ERROR): the mouth, by keys down into the Lamplit Howe, the keeper there, the wall read ("One name, over and over, in three different hands: Aelfhere").

**But the pictures "talk" and "talk2" would show no talk.** At 2.6 m from Berend ("berend") the HUD offers no words, and after E and after 1 no page is open. TalkScenes is not in this tree (game/dialogue/talk_scenes.gd is missing), so that may be all; then these two pictures want the tree with PEOPLE's branch (as t15 and t20 were), or a step nearer if he answers only closer by.


**Every line, whole, of the runs that have ended:**

MY_COPY_berend_film
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
MOUTH { "at": (574.25, 58.25, -820.0), "out": (1.0, 0.0, 0.0) } site site_5
FOE Timber Target Post
FOE Mail-Clad Dummy
FOE Plate-Armored Knight Dummy
FOE Crag Skirmisher
FOE Ironhand Cleaver
FOE Watchtower Marksman
FOE Timber Wolf Alpha
FOE Deepwood Stalker
FOE Timber Pack-Runner
SHOT mouth prompt '' at (587.25, 58.66879, -820.0), page: 
SHOT mouth_side1 prompt '' at (583.25, 59.23774, -826.0), page: 
SHOT mouth_side-1 prompt '' at (583.25, 57.34745, -814.0), page: 
DOWN by keys prompt [@interact] Go down into The Lamplit Howe
KEEPER true in true
SHOT berend_far prompt '' at (8187.844, 2.501172, 2576.906), page: 
SHOT berend prompt '' at (8188.012, 3.007425, 2574.52), page: 
SHOT talk prompt '' at (8188.012, 3.007425, 2574.52), page: 
SHOT talk2 prompt '' at (8188.012, 3.007425, 2574.52), page: 
SHOT wall prompt '[@interact] Read what is scratched into the wall' at (8188.744, 2.501172, 2572.806), page: 
SHOT wall_read prompt '[@interact] Read what is scratched into the wall' at (8188.744, 2.501172, 2572.806), page: 
```

berend_film
```
SCRIPT ERROR: Parse Error: Identifier "HoweLight" not declared in the current scope.
```

1 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: MY_COPY_berend_film

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_berend_film | PASS | 148 | 5.1 | 1 |
| berend_film | **red** | 2 | 0 | 1 |

berend_film:
```
SCRIPT ERROR: Parse Error: Identifier "HoweLight" not declared in the current scope.
```
