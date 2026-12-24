extends SceneTree
## A world with a long prologue behind it: the affairs its realm settled before anyone played are history, not quests.
##   H1  one sync of the whole realm makes no quest of an affair settled over a year ago, and there were many to make
##   H2  the affairs that are open, and those settled within the year, are quests as before
##   H3  a quest the board has held stays, however long ago it closed
##   H4  the save's quest part stays small
##   H5  the rule itself: planted rows, old and new, a player's own old one kept
##   godot --headless --path game --script res://tests/world/test_quest_old_history.gd

const YEAR := 360 * 1440
const BYTES_MAX := 6_000_000

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 60, "player_slots": [0]}).get("ok", false)):
		_ok("H0", false, "the Chronicle boots")
		quit(1)
		return
	var qd := s.quest_director
	qd.sync(s.chronicle, s.quest_log, 0)
	var now := int(s.chronicle.call(&"get_tick"))
	var view: Object = s.chronicle.call(&"view")
	var old := 0
	var late := 0
	var wrong := 0
	var missing := 0
	for sit: Dictionary in view.call(&"get_all_situations", 0):
		if qd.data.quest_kind_for_situation(String(sit.get("kind_token", ""))) == "":
			continue
		var has := not qd.get_quest_for_situation(int(sit["id"])).is_empty()
		var open := String(sit.get("state_token", "open")) == "open"
		if not open and maxi(int(sit["created"]), int(sit["due"])) < now - YEAR and not bool(sit.get("player_linked", false)):
			old += 1
			wrong += 1 if has else 0
		else:
			late += 1
			missing += 0 if has else 1
	_ok("H1", old > 500 and wrong == 0, "of %d affairs settled over a year ago %d are quests" % [old, wrong])
	_ok("H2", late > 5 and missing == 0, "of %d open or lately settled ones %d are missing" % [late, missing])
	var kept: Array[String] = []
	for q: Dictionary in qd.get_all_quests():
		kept.append(String(q["quest_id"]))
	s.chronicle.call(&"run_to_tick", now + 2 * YEAR)
	qd.sync(s.chronicle, s.quest_log, 0)
	var gone := kept.filter(func(id: String) -> bool: return qd.get_quest(id).is_empty())
	var stale := kept.filter(func(id: String) -> bool: return String(qd.get_quest(id).get("state", "")) == "active")
	_ok("H3", kept.size() > 5 and gone.is_empty() and stale.size() < kept.size(), "two years on %d of the %d quests held then are gone, %d still open" % [gone.size(), kept.size(), stale.size()])
	var bytes := JSON.stringify(qd.save_shared_dict()).length()
	_ok("H4", bytes < BYTES_MAX, "the quests of the save are %d kB (%d quests)" % [bytes / 1024, qd.get_all_quests().size()])
	var t := 50 * YEAR
	var rule: Callable = Callable(qd.get_script(), &"_is_old_history")
	_ok("H5", bool(rule.call({"created": 1, "due": 2}, t)) and not bool(rule.call({"created": 1, "due": t - 5}, t))
			and not bool(rule.call({"created": t - 5, "due": 0}, t)) and not bool(rule.call({"created": 1, "due": 2, "player_linked": true}, t)),
			"an old affair is history; one of this year, and a player's own, are not")
	print("QUEST OLD HISTORY: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
