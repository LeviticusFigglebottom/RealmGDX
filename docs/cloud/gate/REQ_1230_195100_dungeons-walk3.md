# Request 1230_195100_dungeons-walk3
- lane: dungeons-walk3
- branch: claude/prod-dungeons-r29-z
- commit: 373f2e84e9d23c039ff70867fc861d5d55aa236f
- suites: tool: game/world/dungeons/db/tools/run_db_play.gd

The key walk for tonight's preview, headless, in parallel with the suites: godot --headless --path game --script res://world/dungeons/db/tools/run_db_play.gd -- --place=bearers_fire  (from the village, by keys, without --whole; time limit 60 min). Then the same with --whole. Send all lines that begin with PLAY_ or ERROR. Wanted: PLAY_ROW with boss_slain true and way_out true.
