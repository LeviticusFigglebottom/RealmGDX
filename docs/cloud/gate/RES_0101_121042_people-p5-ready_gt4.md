# Result 0101_121042_people-p5-ready_gt4 (part, 12:12 UTC, 4 to come)
- branch: claude/prod-people-p5-ready; run on 9690bc69; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 0 not green; SCRIPT ERROR 0

**Not asked, but in this sha: test_wagon_and_boy breaks off and hangs here** (line 149 still has `VoxelRig.new()` for a field declared CrowdRig; `CrowdRig.new()` is green, GT4 0101_113821). The game itself is right in it.


To come: test_talk_menu, test_grammar_fixes, test_every_script_loads, test_sk_teachers_live
