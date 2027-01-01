# Result 0101_113821_people-p5-k_gt4 (FINAL)
- branch: claude/prod-people-p5; run on a8291402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**WB9 is green on a8291402 with one word changed: `CrowdRig.new()` for `VoxelRig.new()`** (test_wagon_and_boy.gd:153). So the game is right: who speaks behind his shut door is seen on his own side of it, and the planted fault is found. As it stands the line breaks off with a script error (`StoryFigure.rig` is declared CrowdRig) and the suite hangs.
test_grammar_fixes goes on with 9690bc69 (0101_121042_people-p5-ready).

**test_take_over_anyone: not run here; superseded: GT6 has played it on the newer b42a4fa4 (0101_114029_people-p5-sk3).**
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wagon_and_boy (CrowdRig.new() for VoxelRig.new()) | - | PASS | 182 | 5.0 | 0 | - | a8291402 |

test_wagon_and_boy (CrowdRig.new() for VoxelRig.new()), the lines asked for:
```
  [PASS] WB9 behind his shut door his face is seen while he speaks
  [PASS] WB9 P: nobody in the picture is found
```
