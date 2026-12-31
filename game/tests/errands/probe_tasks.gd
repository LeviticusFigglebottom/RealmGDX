extends SceneTree
## What a player reads of every task on the board, world by world, without a scene: the notice, and once it is taken the journal. Each
## kind once. Not a test: it prints (docs/cloud/mq/TASKS_30.md is made from it).
##   godot --headless --path game --script res://tests/errands/probe_tasks.gd [-- presets=dark_age,old_empire seeds=1,2,3 days=4]


func _initialize() -> void:
	var o := {"presets": "dark_age,old_empire,shattered_provinces", "seeds": "1,5,11", "days": "5"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var seen := {}
	for pr: String in String(o.presets).split(","):
		for sd: String in String(o.seeds).split(","):
			var s := ValleySession.new()
			var b: Dictionary = s.boot({"seed": int(sd), "preset": pr, "player_slots": [0], "jump_in_year": 5})
			if not bool(b.get("ok", false)):
				print(pr, " ", sd, " does not boot")
				continue
			s.deeds.join_slot(0)
			s.quest_board.roads_shut = true
			for d in int(o.days):
				for n: Dictionary in s.quest_board.notices(0):
					var id := String(n["quest_id"])
					var k := String(n["source"]) if not (String(n["source"]) in ["chronicle", "m5"]) else String(ValleyPleas.quest(s, id).get("situation_kind", "?"))
					if String(n["source"]) in ["story", "errand", "below"] or id.begins_with("hamlet"):
						k += ":" + String(n["title"])
					if seen.has(k):
						continue
					seen[k] = true
					print("TASK %s | %s %s day %d | %s" % [k, pr, sd, d + 1, id])
					print("   TITLE ", n["title"])
					print("   OFFER ", String(n["offer"]).replace("\n", " / "))
					print("   OBJ   ", n["objective"])
					var r: Dictionary = s.quest_board.accept(0, id)
					var e: Dictionary = s.quest_log.get_entry(0, id)
					print("   TOOK  %s: %s" % [r.get("ok", false), e.get("objective", "")])
					print("   NOTES ", str(e.get("notes", [])).replace("\n", " / "))
				s.deeds.advance_minutes(1440)
			s.release()
	quit(0)
