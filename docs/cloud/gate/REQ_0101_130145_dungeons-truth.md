# Request 0101_130145_dungeons-truth
- lane: dungeons-truth
- branch: claude/prod-dungeons-lords
- commit: 4de8439222fb98700c71c3437497ed68eff62387
- suites: test_every_script_loads test_db_judge test_db_judge_live test_site_presets test_site_made test_site_composer test_howe_rumour test_site_way_out test_site_deal test_db_bosses_unit test_lord_roofs test_lord_rooms test_db_lord_sees test_db_lord_sheets

This newer commit takes the place of 0101_121006_dungeons-deal (3557447dd): whatever of that is not begun, please do here instead, test_mouth_walks and the falls excepted (nothing of theirs changed, either commit will do). First the loads and the judge (J5, W5: no line tells of what does not stand there), for these a READY waits. test_db_lord_sees and test_db_lord_sheets with -- --fights=8. Then the table of places on this commit: godot --headless --path game --script res://world/dungeons/tools/places_table.gd -- --out=<.jsonl> (six worlds, seeds 1,2), then python places_table.py on it; please put the table and the list of pairs told alike into the answer.
