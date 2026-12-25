extends "res://tests/stories/test_story_play_crown.gd"
## QA row 8: "The Crown" again by MQ's own player (keys and clicks), but another road: end=council (the petition to the king, riders'
## road refused, the steward's council, the lords fetched, the last door) or end=iron or end=old_king. Prints the goal line at every meeting's end.


func _init() -> void:
	super._init()
	var e := "council"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("end="):
			e = s.trim_prefix("end=")
		if s.begins_with("seed="):
			seed_val = int(s.trim_prefix("seed="))
	match e:
		"council":
			want = ["steward", "lords", "sign", "leave", "council", "hand"]
			avoid = ["no", "later", "story:leave", "close", "alms", "iron", "tear"]
			endings = ["council", "old_king"]
		"iron":
			want = ["serve", "leave", "hand"]
			avoid = ["no", "later", "story:leave", "close", "alms"]
			endings = ["iron"]


func world_check(p: Object, run: Dictionary) -> Array:
	if want.has("carry"):
		return super.world_check(p, run)
	return [true, "ending %s; vars %s; toasts/proclamations: %s" % [str(run.get("ending")), str(run.get("vars", {})), str((p.v.session.quest_board.get(&"proclamations") as Array).slice(0, 4)).left(900)]]
