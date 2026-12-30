# Request 1230_190235_dungeons-walk
- lane: dungeons-walk
- branch: claude/prod-dungeons-r29-z
- commit: e92107fb2a54ca82e20d37f497c4a2bc7ddcd1ef
- suites: by hand, below

Not a suite: the key walk, one run a line, each its own process, headless. Please put the PLAY_ lines of each into the answer (PLAY_TOLD, PLAY_ROAD, PLAY_RIDDLE, PLAY_STUCK, PLAY_ROW) and every SCRIPT ERROR:
    godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/run_db_play.gd -- --place=bearers_fire --whole
    godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/run_db_play.gd -- --place=bearers_fire
The first asks for the way (his health is given back), the second for the fight as well. Up to 60 minutes each.
