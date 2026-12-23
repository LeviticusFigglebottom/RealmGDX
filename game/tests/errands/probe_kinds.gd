extends SceneTree
## Tool: every kind of notice posted over `days=` days of ten seeds, per source and situation kind, with how many could be
## ended with the roads shut and open (QuestWays). Writes the table of docs/cloud/mq/BOARD_REACH.md.

const EV := preload("res://tests/errands/evening_lib.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var days := 30
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = int(a.trim_prefix("days="))
	var tally := {}
	var roads := EV.Roads.new()
	for seed in range(1, 11):
		var s: ValleySession = await EV.open(self, seed)
		if s == null:
			continue
		var seen := {}
		s.road_gate = roads.why
		for _d in days:
			for pair: Array in [["chronicle", s.quest_director.get_quests_by_state("active")], ["m5", s.quest_board.density.beat_engine.get_quests_by_state("active") if s.quest_board.density != null else []]]:
				for q: Dictionary in pair[1]:
					var qid := String(q["quest_id"])
					var home := int(q.get("settlement_id", 0)) == int(s.active_settlement_id)
					var k := "%s | %s | %s" % [pair[0], QuestWays.kind_of(q), "home" if home else "away"]
					if not tally.has(k):
						tally[k] = {"n": 0, "shut": 0, "open": 0, "ways": {}, "ex": String((q.get("surfaces", {}) as Dictionary).get("title", "")) + " / " + String(q.get("template_id", ""))}
					if seen.has(qid):
						continue
					seen[qid] = true
					var t: Dictionary = tally[k]
					t["n"] = int(t["n"]) + 1
					roads.shut = true
					var a := QuestWays.of_quest(s, 0, q, pair[0])
					roads.shut = false
					var b := QuestWays.of_quest(s, 0, q, pair[0])
					t["shut"] = int(t["shut"]) + (1 if bool(a["ok"]) else 0)
					t["open"] = int(t["open"]) + (1 if bool(b["ok"]) else 0)
					(t["ways"] as Dictionary)[String(b["way"])] = true
			s.deeds.advance_days(1)
		print("seed %d: %d quests in %d days" % [seed, seen.size(), days])
	var ks := tally.keys()
	ks.sort()
	for k: String in ks:
		var t: Dictionary = tally[k]
		print("ROW | %s | %d | %d | %d | %s | %s" % [k, t["n"], t["shut"], t["open"], ", ".join(PackedStringArray((t["ways"] as Dictionary).keys())), t["ex"]])
	quit(0)
