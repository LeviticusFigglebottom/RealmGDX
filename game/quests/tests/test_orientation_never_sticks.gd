extends SceneTree
## The first line can never stick, whatever the order of the deeds (QA AUDIT_PLAYTEST_2, row 4). Headless, no scene:
##   ON1  every ordered pair of the line's facts, the later done first and then the rest: the line ends at home, and where it
##        stands is never a step whose own fact is so already
##   ON2  the same with the overtaken fact never done: the line still ends
##   ON3  journeys saved on "The Road In", at each of its eight steps, open, go on from a step of this line and end at home
##   ON4  a journey that had finished the road or set it aside keeps that, and nothing of it changes in a save and a load
##   ON5  a save of today survives byte for byte
##   ON6  planted: a line that keeps its step and waits for that step's own fact is seen as stuck by the same judge
##   godot --headless --path game --script res://quests/tests/test_orientation_never_sticks.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const ORDER: Array[String] = ["at_flagon", "spoke", "heard", "yes", "aldric", "maud", "gorm", "crag", "tally", "met", "sent"]
## The fact that takes the line off each step.
const LEAVES := {"flagon": "spoke", "ask": "yes", "aldric": "aldric", "crag": "gorm", "wagon": "tally", "barrow": "met", "clear": "sent"}


func _new_line() -> OrientationLine:
	var l := LineT.new()
	l.offer(0, "blade")
	l.begin(0)
	return l


## A slot's state as "The Road In" saved it, at its step `i` (31 December 2026, fab4e31a8).
static func road(i: int, status := "active") -> Dictionary:
	var ids := ["arrival", "welcome", "rest", "errand", "yard", "road", "stable", "barrow"]
	return {"schema_version": 1, "status": status, "flavour": "blade", "step": i, "progress": {"guard": 2, "parry": 1} if i == 4 else {},
		"ahead": {}, "rest_base": 0, "bought_base": 0, "night_over": 1 if i > 2 else 0, "offered_tick": 900, "started_tick": 900, "arrival_tick": 960 if i > 0 else -1,
		"finished_tick": 9000 if status != "active" else -1, "step_tick": 960, "done": ids.slice(0, i), "set_aside": [], "rewarded": ids.slice(0, i),
		"items": [], "coin_cp": 10 if i > 3 else 0, "pinned": ids.slice(0, i + 1), "card_hidden": false, "offer_pending": false, "drive": "", "marta": 2 if i > 1 else 0, "met": {}}


func _initialize() -> void:
	var u = U.new("orientation_never_sticks")
	var bad: Array = []
	var never: Array = []
	var pairs := 0
	var planted := 0
	for a in ORDER.size():
		for b in range(a + 1, ORDER.size()):
			pairs += 1
			var order: Array[String] = []
			for i in ORDER.size():
				if i == a:
					order.append(ORDER[b])
				if i != b:
					order.append(ORDER[i])
			order.append("home")
			var l := _new_line()
			var old_at := "flagon"
			for n: String in order:
				l.set_fact(0, n)
				var at := l.current_step_id(0)
				if at != "" and l.fact(0, String(LEAVES.get(at, "home"))) > 0:
					bad.append([order, n, at])
				if String(LEAVES.get(old_at, "")) == n:          # planted: only the current step's own fact moves it on
					old_at = String(LEAVES.keys()[mini(LEAVES.keys().find(old_at) + 1, LEAVES.size() - 1)])
			planted += int(old_at != "clear" and l.fact(0, String(LEAVES[old_at])) > 0)
			if l.status(0) != LineT.ST_COMPLETE:
				bad.append([order, "end", l.current_step_id(0)])
			var m := _new_line()
			for n: String in order:
				if n != ORDER[a]:
					m.set_fact(0, n)
			if m.status(0) != LineT.ST_COMPLETE:
				never.append([ORDER[a], ORDER[b], m.current_step_id(0)])
	u.check(pairs == 55 and bad.is_empty(), "ON1 %d pairs in the wrong order: the line ends and never asks for what is done" % pairs, bad.slice(0, 4))
	u.check(never.is_empty(), "ON2 with the overtaken one never done it still ends", never.slice(0, 4))
	u.check(planted > 0, "ON6 planted: a line that waits for its own step's fact is seen as stuck", planted)

	var want := ["flagon", "flagon", "ask", "ask", "ask", "ask", "wagon", "wagon"]
	var got: Array = []
	var ends := true
	var journal := true
	for i in 8:
		var s := ValleySession.new()
		s.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
		var l := LineT.of(s)
		var id: String = ["arrival", "welcome", "rest", "errand", "yard", "road", "stable", "barrow"][i]
		s.quest_log.accept_quest(0, {"quest_id": "orient_" + id, "quest_kind": "orientation", "state": "active", "surfaces": {"title": "The Road In", "objective": "x", "journal_full": "x"}}, 900)
		s.quest_log.pin_quest(0, "orient_" + id)
		journal = journal and bool(l.from_dict(0, JSON.parse_string(JSON.stringify(road(i)))).get("ok", false)) and l.settle_old(0) and not l.settle_old(0)
		var open := s.quest_log.get_entries(0, "active")
		journal = journal and open.size() == 1 and String(open[0]["quest_id"]) == l.entry_id(0) and s.quest_log.get_pinned_quest_id(0) == l.entry_id(0) \
			and String(s.quest_log.get_entry(0, "orient_" + id)["status"]) == "completed"
		got.append(l.current_step_id(0))
		if i == 4:
			journal = journal and l.in_course(0) and l.count(0, "yard", "guard") == 2 and l.count(0, "yard", "parry") == 1
		for n: String in ["heard", "yes", "tally", "sent", "home"]:
			l.set_fact(0, n)
		ends = ends and l.status(0) == LineT.ST_COMPLETE and int(l.state(0)["coin_cp"]) == (70 if i > 3 else 60)
		s.release()
	u.check(got == want and ends, "ON3 a journey on any of the old road's steps goes on with Wilkin and ends at home, with what it was paid kept", [got, ends])
	u.check(journal, "ON3 its journal has one entry open, the one he follows; the pupil's lessons are still his")

	var kept := true
	for st: String in ["complete", "skipped"]:
		var l := LineT.new()
		l.from_dict(0, road(7, st))
		var once := JSON.stringify(l.to_dict(0))
		var again := LineT.new()
		again.from_dict(0, JSON.parse_string(once))
		kept = kept and l.status(0) == st and l.current_step_id(0) == "" and not l.set_fact(0, "yes") and not l.holds_others(0) and JSON.stringify(again.to_dict(0)) == once
	u.check(kept, "ON4 a road that was walked to its end, or set aside, stays so")

	var t := _new_line()
	for n: String in ["at_flagon", "spoke", "heard", "yes", "aldric"]:
		t.set_fact(0, n)
	t.set_fact(0, "lesson", 2)
	t.record(0, "guard")
	var r := LineT.new()
	r.from_dict(0, JSON.parse_string(JSON.stringify(t.to_dict(0))))
	u.check(r.state_hash(0) == t.state_hash(0) and r.current_step_id(0) == "crag" and r.fact(0, "lesson") == 2, "ON5 a save of today comes back as it was")
	quit(u.finish())
