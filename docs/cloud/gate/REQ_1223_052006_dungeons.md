# Request 1223_052006_dungeons
- lane: dungeons
- branch: claude/prod-bow-probe
- commit: 49da8971d99158fd026406310993f551ae42e381
- suites: ROW 5 (by keys, 2 of 2): godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/run_db_play.gd -- --size=hold --tier=1 --cap=15 --seed=21 --kind=K for K in insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout,sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren . Import once first. One run for each kind K, three or four at a time, each with its own user folder; a run may take 30 minutes of real time. Not pass or fail: wanted are the PLAY_ROW lines, all of them whole, in docs/cloud/gate/rows/<this request's name>.jsonl, and in RES any SCRIPT ERROR, PLAY_FAIL, and the count of PLAY_IDLE lines a kind.
