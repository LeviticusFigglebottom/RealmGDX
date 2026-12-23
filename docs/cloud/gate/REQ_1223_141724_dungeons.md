# Request 1223_141724_dungeons
- lane: dungeons
- branch: claude/prod-content
- commit: 8cae4f82cc4ee146e171d46dcdb50731528af38e
- suites: Head 8cae4f82c; this replaces 1223_140959_dungeons (skip it if not begun, its parts are all in here). Fresh import first. (0) FIRST: godot --headless --path game --script res://world/dungeons/tools/loops.gd at 8cae4f82c, all LOOP and DIGEST lines; then the same script put into a checkout of d58d66a6a (git show 8cae4f82c:game/world/dungeons/tools/loops.gd over it): do all DIGEST lines agree? They must; name each that does not. (1) test_site_dungeon_plan: every FAIL line whole and the G: lines, PASS too; (2) test_site_content: the 'lacking, by size' and 'a plan takes' rows (the word ring is new; own, riddles and families wait for another branch); (3) test_site_kept, test_db_judge, test_db_kinds, test_site_presets: FAIL lines; (4) tools/op_lint/op_lint.py.
