extends SceneTree
## One record for every task (cloud MQ, the lead's standard of 31 December; PlayerQuestLog.TASK): what the card and the journal draw.
##   TR1  a field that is none of the record's, or not of its type, is refused and nothing is written; so is a quest he has not taken
##   TR2  the defaults: the entry's objective is the aim, its giver the who, its first note the why, the days it counts down a due day
##   TR3  every notice the board shows in three worlds, taken: each says what to do, for whom, why and how big; one that has a day says
##        what happens after it. PLANTED: a kind whose owner writes nothing, with a blank entry, is found out
##   TR4  saved and read back it is the same, and the numbers are whole numbers
##   godot --headless --path game --script res://tests/errands/test_task_record.gd      (about a minute)

var checks := 0
var fails := 0


func _ok(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(more).left(900)])


static func lacks(t: Dictionary) -> Array:
	var out: Array = ["aim", "who", "why"].filter(func(k: String) -> bool: return String(t[k]).strip_edges() == "" or String(t[k]).contains("{"))
	if int(t["due"]) >= 0 and String(t["if_late"]) == "" and String(t["quest_kind"]) != "errand":
		out.append("if_late")
	return out


func _initialize() -> void:
	var ql := PlayerQuestLog.new()
	ql.ensure_slot(0)
	ql.accept_quest(0, {"quest_id": "a", "giver_name": "Marta", "surfaces": {"title": "A", "objective": "Find the cup.", "journal_full": "The cup is gone."}, "clock": {"days_remaining": 3, "clock_kind": "standard"}}, 0)
	_ok("TR1", not ql.set_task(0, "a", {"size": 1}) and not ql.set_task(0, "a", {"scale": "big"}) and not ql.set_task(0, "nobody", {"scale": 1}) and not ql.accepted_entry(0, "a").has("task"), "a wrong name, a wrong type and a quest he has not are refused")
	var t := ql.tasks(0, 10)[0]
	_ok("TR2", t["aim"] == "Find the cup." and t["who"] == "Marta" and t["why"] == "The cup is gone." and t["due"] == 13 and t["due_hour"] == -1 and t["scale"] == 0 and t["fresh"] == false and t["tracked"], "what nobody wrote comes from the entry", t)
	ql.set_task(0, "a", {"scale": 1})
	ql.set_task(0, "a", {"due": 12, "due_hour": 18})
	_ok("TR2", ql.tasks(0, 10)[0]["scale"] == 1 and ql.tasks(0, 10)[0]["due"] == 12, "what is not named stays as it was")
	var back := PlayerQuestLog.new()
	back.from_dict(JSON.parse_string(JSON.stringify(ql.to_dict())))
	_ok("TR4", back.tasks(0, 10) == ql.tasks(0, 10) and typeof(back.tasks(0, 10)[0]["due"]) == TYPE_INT, "saved and read back it is the same", back.tasks(0, 10))
	ql.accept_quest(0, {"quest_id": "b", "surfaces": {"title": "B"}}, 0)
	_ok("TR3", ql.tasks(0).any(func(x: Dictionary) -> bool: return x["quest_id"] == "b" and not lacks(x).is_empty()), "planted: a task that says nothing is found out")

	var bad: Array = []
	var seen := {}
	for w: Array in [["dark_age", 1], ["old_empire", 11], ["shattered_provinces", 5]]:
		var s := ValleySession.new()
		if not bool(s.boot({"seed": w[1], "preset": w[0], "player_slots": [0], "jump_in_year": 5}).get("ok", false)):
			bad.append([w, "does not boot"])
			continue
		s.deeds.join_slot(0)
		s.quest_board.roads_shut = true
		for d in 4:
			for n: Dictionary in s.quest_board.notices(0):
				if not bool(n["accepted"]):
					s.quest_board.accept(0, String(n["quest_id"]))
			var today := int(s.chronicle.call(&"get_tick")) / 1440
			for x: Dictionary in s.quest_log.tasks(0, today):
				var k := String(x["quest_kind"]) + ":" + String(x["title"])
				if not seen.has(k):
					seen[k] = true
					print("     %s | %s | %s | scale %d | due %s | %s" % [x["aim"], x["who"], String(x["why"]).left(90), x["scale"], int(x["due"]) - today if int(x["due"]) >= 0 else "-", x["if_late"]])
					if not lacks(x).is_empty():
						bad.append([k, lacks(x)])
			s.deeds.advance_minutes(1440)
		s.release()
	_ok("TR3", bad.is_empty() and seen.size() >= 8, "%d tasks from the board: what, for whom, why, how big" % seen.size(), bad)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
