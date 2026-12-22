# Result 1222_090913_lead-dirv
- branch: claude/fix-directive-save @ de96b0f66d069eebfe2f8848bb0f12b81921029c; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ruler_save | PASS 7 checks | 67 | |
| test_ruler_war | PASS 9 checks | 53 | |
| test_save_behind_play | PASS 24/24 | 45 | direct (not a row in run_godot_headless_ci.ps1) |
| test_full_world_integration | PASS 50/50 | 19 | direct; digest 15d33d70e366fcf4... |
| data_tools | PASS 70/70 | 334 | |

- SCRIPT ERROR: 0; engine orphans: none reported
