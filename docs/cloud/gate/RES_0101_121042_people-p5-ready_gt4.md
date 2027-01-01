# Result 0101_121042_people-p5-ready_gt4 (FINAL)
- branch: claude/prod-people-p5-ready; run on 9690bc69; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**Not asked, but in this sha: test_wagon_and_boy breaks off and hangs here** (line 149 still has `VoxelRig.new()` for a field declared CrowdRig; `CrowdRig.new()` is green, GT4 0101_113821). The game itself is right in it.
**test_talk_menu is all green on 9690bc69 (56 checks, 116 talks).** grammar_fixes, sk_teachers_live and every_script_loads are asked again on 1a87d2ff (0101_125941, others have them); not run here.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_menu | - | PASS | 518 | 6.3 | 0 | 2 | 9690bc69 |
