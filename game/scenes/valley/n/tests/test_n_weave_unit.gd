extends SceneTree
## Lane N weave, the fast gate beside the end-to-end one (docs/cloud/n/reach/weave.md). Pure rules and data, no scene.
##   DATA     every remark kind in the order has lines (plain text, no placeholders); the standing kinds are in the
##            order; the work kinds name the land's own minutes; the land's eat rows exist for grain and meat_fish
##   WORK     blend_exertion: work minutes count at their exertion, the rest at what the frames saw; work beyond a
##            drained span waits for the next one; nothing noted changes nothing
##   PICK     pick_kind: an event is due the day it happens and fresh_days after; each kind once a day; standing kinds
##            every day; the day's cap
##   DAYS     three simulated days of a resident passing every 5 s keep every bound (check_log empty)
##   PLANT    check_log catches a planted fault in each bound: a kind twice a day, lines too close, over the day's cap,
##            an empty line; and a picker that forgets what was said (the planted bug) is caught by it
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_weave_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


## A resident passes the player every `step_s` seconds for `days` days while `events` ({day: [kinds]}) happen and
## `standing` kinds are held; `picker` chooses as ValleyWeave does. The log it would say.
static func simulate(picker: Callable, days: int, step_s: float, events: Dictionary, standing: Array) -> Array:
	var rc := ValleyWeave.sec("remark")
	var order: Array = rc["order"]
	var every := float(rc["every_s"])
	var fresh := {}
	var said := {}
	var log: Array = []
	var t := 0.0
	var cool := 0.0
	for d in days:
		for k: Variant in (events.get(d, []) as Array):
			fresh[String(k)] = d
		for _i in 60:
			t += step_s
			cool = maxf(0.0, cool - step_s)
			if cool > 0.0:
				continue
			var kind := String(picker.call(order, fresh, standing, said, d, int(rc["fresh_days"]), int(rc["max_per_day"])))
			if kind == "":
				continue
			said[kind] = d
			cool = every
			var ls := ValleyWeave.lines(kind)
			log.append({"slot": 0, "day": d, "kind": kind, "t": t, "text": String(ls[0]) if not ls.is_empty() else ""})
	return log


func _run() -> void:
	print("== lane N weave: fast gates ==")
	# ---- DATA
	var rc := ValleyWeave.sec("remark")
	var order: Array = rc.get("order", [])
	var all_lines := true
	var plain := true
	for k: Variant in order:
		var ls := ValleyWeave.lines(String(k))
		all_lines = all_lines and ls.size() >= 2
		for l: Variant in ls:
			plain = plain and String(l) != "" and not String(l).contains("{") and not String(l).contains("%")
	_ok("DATA", "every remark kind has at least two lines", all_lines and order.size() == 7, str(order))
	_ok("DATA", "the lines are plain text (no placeholders left to fill)", plain)
	var standing_ok := true
	for k: Variant in (rc.get("standing", []) as Array):
		standing_ok = standing_ok and order.has(k)
	_ok("DATA", "the standing kinds are in the order", standing_ok)
	_ok("DATA", "the bounds are set: a gap, a day's cap, freshness", float(rc.get("every_s", 0.0)) >= 5.0 and int(rc.get("max_per_day", 0)) >= 1 and int(rc.get("fresh_days", -1)) >= 0)
	var kinds: Dictionary = ValleyWeave.sec("work").get("kinds", {})
	var minutes_ok := kinds.size() == 4
	for k: Variant in kinds.keys():
		var row: Array = kinds[k]
		minutes_ok = minutes_ok and int(ValleyLand.cfg(String(row[0])).get(String(row[1]), 0)) > 0
	_ok("DATA", "the four kinds of hard work take the land's own minutes", minutes_ok, str(kinds))
	var eat_ok := true
	for g: String in ["grain", "meat_fish"]:
		eat_ok = eat_ok and float((ValleyLand.cfg("eat").get(g, {}) as Dictionary).get("nutrition", 0.0)) > 0.0 \
			and ValleyLand.line("eat_" + g) != "" and ValleyLand.line("ate_" + g) != ""
	_ok("DATA", "the land's eat rows for your own grain and eggs/meat", eat_ok)
	for key: String in ["house_label", "moved_in_toast", "moved_in_notice", "child_home_notice", "door_spouse", "door_children"]:
		_ok("DATA", "word %s" % key, ValleyWeave.word(key) != key)
	_ok("DATA", "the house label names the plan", ValleyWeave.word("house_label", {"plan": "cottage"}) == "your cottage")

	# ---- WORK
	var b := ValleyWeave.blend_exertion(0.7, 60.0, 45.0, 90.0)
	_ok("WORK", "45 of 60 minutes digging at 2.0, the rest idle: (90 + 0.7*15)/60", is_equal_approx(float(b[0]), (90.0 + 10.5) / 60.0) and is_zero_approx(float(b[1])) and is_zero_approx(float(b[2])), str(b))
	b = ValleyWeave.blend_exertion(0.7, 60.0, 120.0, 240.0)
	_ok("WORK", "two hours of hunting drained one hour at a time: 2.0 now, an hour of it waits", is_equal_approx(float(b[0]), 2.0) and is_equal_approx(float(b[1]), 60.0) and is_equal_approx(float(b[2]), 120.0), str(b))
	b = ValleyWeave.blend_exertion(1.3, 60.0, 0.0, 0.0)
	_ok("WORK", "no work noted: the frames' own exertion", is_equal_approx(float(b[0]), 1.3), str(b))
	b = ValleyWeave.blend_exertion(1.0, 0.0, 30.0, 60.0)
	_ok("WORK", "nothing drained: the work waits whole", is_equal_approx(float(b[0]), 1.0) and is_equal_approx(float(b[1]), 30.0), str(b))

	# ---- PICK
	var fd := int(rc["fresh_days"])
	var cap := int(rc["max_per_day"])
	_ok("PICK", "nothing happened, nothing held: nothing to say", ValleyWeave.pick_kind(order, {}, [], {}, 5, fd, cap) == "")
	_ok("PICK", "a catch today is due", ValleyWeave.pick_kind(order, {"catch": 5}, [], {}, 5, fd, cap) == "catch")
	_ok("PICK", "said today: not again today", ValleyWeave.pick_kind(order, {"catch": 5}, [], {"catch": 5}, 5, fd, cap) == "")
	_ok("PICK", "yesterday's catch unsaid is still fresh", ValleyWeave.pick_kind(order, {"catch": 4}, [], {}, 5, fd, cap) == ("catch" if fd >= 1 else ""))
	_ok("PICK", "yesterday's catch, said yesterday: done", ValleyWeave.pick_kind(order, {"catch": 4}, [], {"catch": 4}, 5, fd, cap) == "")
	_ok("PICK", "an old catch is stale", ValleyWeave.pick_kind(order, {"catch": 5 - fd - 1}, [], {}, 5, fd, cap) == "")
	_ok("PICK", "a standing boat is said again the next day", ValleyWeave.pick_kind(order, {}, ["boat"], {"boat": 4}, 5, fd, cap) == "boat")
	_ok("PICK", "events before standing kinds, in the data's order", ValleyWeave.pick_kind(order, {"harvest": 5}, ["boat"], {}, 5, fd, cap) == "harvest")
	var full := {}
	for i in cap:
		full["k%d" % i] = 5
	_ok("PICK", "the day's cap holds", ValleyWeave.pick_kind(order, {"catch": 5}, ["boat"], full, 5, fd, cap) == "")

	# ---- DAYS: a busy player, a resident passing every 5 s
	var events := {0: ["catch", "glut"], 1: ["harvest", "catch"], 2: ["hunt", "glut", "catch"]}
	var good := simulate(Callable(ValleyWeave, &"pick_kind"), 3, 5.0, events, ["boat", "gear", "shop"])
	var errs := ValleyWeave.check_log(good, float(rc["every_s"]), cap)
	_ok("DAYS", "three busy days keep every bound", errs.is_empty() and good.size() >= 9, "%s lines=%d" % [str(errs), good.size()])
	var per_day := [0, 0, 0]
	for e: Dictionary in good:
		per_day[int(e["day"])] += 1
	_ok("DAYS", "each day's lines are at most the cap, and the standing kinds are said each day", per_day.max() <= cap and per_day.min() >= 3, str(per_day))

	# ---- PLANT: each bound caught
	var every := float(rc["every_s"])
	var twice := [{"slot": 0, "day": 1, "kind": "catch", "t": 0.0, "text": "a"}, {"slot": 0, "day": 1, "kind": "catch", "t": every + 1.0, "text": "b"}]
	_ok("PLANT", "a kind twice a day is caught", not ValleyWeave.check_log(twice, every, cap).is_empty(), str(ValleyWeave.check_log(twice, every, cap)))
	var close := [{"slot": 0, "day": 1, "kind": "catch", "t": 0.0, "text": "a"}, {"slot": 0, "day": 1, "kind": "boat", "t": every * 0.5, "text": "b"}]
	_ok("PLANT", "lines too close together are caught", not ValleyWeave.check_log(close, every, cap).is_empty())
	var over: Array = []
	for i in cap + 1:
		over.append({"slot": 0, "day": 1, "kind": "k%d" % i, "t": every * float(i + 1), "text": "x"})
	_ok("PLANT", "more than the day's cap is caught", not ValleyWeave.check_log(over, every, cap).is_empty())
	var empty := [{"slot": 0, "day": 1, "kind": "catch", "t": 0.0, "text": ""}]
	_ok("PLANT", "an empty line is caught", not ValleyWeave.check_log(empty, every, cap).is_empty())
	var other_slot := [{"slot": 0, "day": 1, "kind": "catch", "t": 0.0, "text": "a"}, {"slot": 1, "day": 1, "kind": "catch", "t": 1.0, "text": "b"}]
	_ok("PLANT", "two players' lines are their own (no false alarm)", ValleyWeave.check_log(other_slot, every, cap).is_empty())
	# the planted bug: a picker that forgets what was said today
	var forgetful := func(o: Array, fr: Dictionary, stn: Array, _sd: Dictionary, d: int, f: int, c: int) -> String:
		return ValleyWeave.pick_kind(o, fr, stn, {}, d, f, c)
	var bad := simulate(forgetful, 1, 5.0, {0: ["catch"]}, [])
	_ok("PLANT", "a picker that forgets what it said repeats itself, and the check catches it", not ValleyWeave.check_log(bad, every, cap).is_empty(),
		"lines=%d %s" % [bad.size(), str(ValleyWeave.check_log(bad, every, cap)).left(120)])

	print("N_WEAVE_UNIT_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
