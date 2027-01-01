# Result 0101_113821_people-p5-k_gt4 (part, 11:52 UTC, 3 to come)
- branch: claude/prod-people-p5; run on a8291402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 0 not green; SCRIPT ERROR 0

**test_wagon_and_boy on a8291402 stops in WB9 with a script error and then hangs** (ended by hand): line 153 puts a VoxelRig into `boy.root.rig`, which is declared `CrowdRig`. `CrowdRig.new()` instead of `VoxelRig.new()` (it is one of its kind, `build` is the same); I run it so in my copy now.


To come: test_grammar_fixes, test_take_over_anyone, test_wagon_and_boy (CrowdRig.new() for VoxelRig.new())
