# Request 1223_140959_dungeons
- lane: dungeons
- branch: claude/prod-content
- commit: d58d66a6a75ace7ce4f451a0ac6343a77aabdc57
- suites: Head d58d66a6a. Fresh import first. (1) test_site_dungeon_plan: every FAIL line whole, and the G: lines, PASS too; (2) test_site_content: its CONTENT rows for delve_hold haunted_manor mine ruin_hideout sewer siege_tunnel sunken_temple smugglers_cove vault_library, the 'lacking, by size' and 'a plan takes' rows (the word ring is new; own, riddles and families still wait for another branch); (3) godot --headless --path game --script res://world/dungeons/tools/loops.gd -- kinds=delve_hold,haunted_manor,mine,ruin_hideout,sewer,siege_tunnel,sunken_temple,smugglers_cove,vault_library : all LOOP lines; (4) tools/op_lint/op_lint.py.
