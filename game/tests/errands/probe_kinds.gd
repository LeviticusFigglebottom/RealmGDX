extends SceneTree
## Which kinds of work hang on the board on the first days, world by world, without a scene. Not a test: it prints. For choosing the
## world a play is to begin in.   godot --headless --path game --script res://tests/errands/probe_kinds.gd [-- presets=dark_age,old_empire seeds=1,2,3 days=4]


func _initialize() -> void:
	var o := {"presets": "dark_age,old_empire,shattered_provinces", "seeds": "1,2,3,5,7,11,13,21", "days": "4"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for pr: String in String(o.presets).split(","):
		for sd: String in String(o.seeds).split(","):
			var s := ValleySession.new()
			var b: Dictionary = s.boot({"seed": int(sd), "preset": pr, "player_slots": [0], "jump_in_year": 5})
			if not bool(b.get("ok", false)):
				print(pr, " ", sd, " does not boot")
				continue
			s.deeds.join_slot(0)
			s.quest_board.roads_shut = true
			var seen := {}
			for d in int(o.days):
				for n: Dictionary in s.quest_board.notices(0):
					var id := String(n["quest_id"])
					var k := String(n["source"]) if not (String(n["source"]) in ["chronicle", "m5"]) else String(ValleyPleas.quest(s, id).get("situation_kind", "?"))
					if id.begins_with(ValleyErrands.ERRAND_PREFIX):
						k = "town"
					if not seen.has(k):
						seen[k] = d + 1
				s.deeds.advance_minutes(1440)
			print("KINDS %s %s: %s" % [pr, sd, seen])
			s.release()
	quit(0)
