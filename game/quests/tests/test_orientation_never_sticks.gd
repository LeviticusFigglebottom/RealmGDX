extends SceneTree
## QA AUDIT_PLAYTEST_2, row 4: the first day's card can never stick, whatever the order of the deeds. Headless, no scene:
##   ON1  every ordered pair of the 8 steps, all 4 flavours: the later step's deeds done first, then the rest in order: the
##        line ends, and the card never rests on a step that is done or past
##   ON2  the same, and the overtaken step's own deeds are never done, for every step that may be passed over: the line ends
##   ON3  a night slept anywhere, or the first morning well up without a night: the evening's steps are behind him; a horse,
##        grain or a lesson on the first evening does not send him past the inn
##   ON4  a passed step is closed in the journal and pays what it would have paid, once
##   ON5  a save of the old kind (none of the new fields) with the card on any evening step moves on; the new fields survive
##   ON6  planted: the old rule (only the current step counts) is seen as stuck by the same judge
##   godot --headless --path game --script res://quests/tests/test_orientation_never_sticks.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const DEEDS := {
	"arrival": [["at_flagon", 1]], "welcome": [["welcomed", 1]], "rest": [["rested", 1], ["morning", 1]],
	"errand": [["bought", 1], ["board_read", 1]],
	"yard": [["guard", 2], ["parry", 2], ["light", 1], ["heavy", 1], ["bow", 3], ["spell", 3]],
	"road": [["crag_clear", 1]], "stable": [["horse", 1]], "barrow": [["barrow_reached", 1]],
}
const FACTS: Array[String] = ["morning", "crag_clear", "horse"]
const NEW_FIELDS: Array[String] = ["ahead", "rest_base", "bought_base", "night_over"]


func _new_line(flavour: String) -> OrientationLine:
	var l := LineT.new()
	l.offer(0, flavour)
	l.begin(0)
	return l


func _do(l: OrientationLine, sid: String) -> void:
	for row: Array in DEEDS[sid]:
		for i in int(row[1]):
			if String(row[0]) in FACTS:
				l.set_fact(0, String(row[0]), 1)
			else:
				l.record(0, String(row[0]))


## The old rule, for the planted fault: a deed that is not the current step's is lost.
func _do_old(l: OrientationLine, sid: String) -> void:
	if l.current_step_id(0) == sid:
		_do(l, sid)


## Does the card rest on a step whose deeds are all in `did`?
func _stuck(l: OrientationLine, did: Array[String]) -> bool:
	return l.current_step_id(0) in did


func _initialize() -> void:
	var u = U.new("orientation_never_sticks")
	var ids := LineT.step_ids()
	var pairs := 0
	var bad: Array = []
	var bad_missing: Array = []
	var missing := 0
	var planted := 0
	for f: String in LineT.FLAVOURS:
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				pairs += 1
				# every step in order, but `b` is done just before `a`
				var order: Array[String] = []
				for i in ids.size():
					if i == a:
						order.append(ids[b])
					if i != b:
						order.append(ids[i])
				var l := _new_line(f)
				var did: Array[String] = []
				for sid: String in order:
					_do(l, sid)
					did.append(sid)
					if _stuck(l, did):
						bad.append([f, order, sid, l.current_step_id(0)])
				if l.status(0) != LineT.ST_COMPLETE:
					bad.append([f, order, "end", l.current_step_id(0)])
				var old := _new_line(f)
				did.clear()
				for sid: String in order:
					_do_old(old, sid)
					did.append(sid)
				planted += int(_stuck(old, did))
				# `a` is never done at all
				var passable: bool = ids[a] in ["arrival", "welcome", "rest"] or ids[b] in (LineT.step_def(ids[a]).get("past_with", []) as Array)
				if passable:
					missing += 1
					var m := _new_line(f)
					for sid: String in order:
						if sid != ids[a]:
							_do(m, sid)
						if sid == "rest" or (ids[a] == "rest" and sid == "welcome"):
							m.night_is_over(0)
					if m.status(0) != LineT.ST_COMPLETE:
						bad_missing.append([f, ids[a], ids[b], m.current_step_id(0)])
	u.check(pairs == 28 * LineT.FLAVOURS.size() and bad.is_empty(), "ON1 %d pairs in the wrong order: the line ends and never rests on a step already done" % pairs, bad.slice(0, 4))
	u.check(missing > 0 and bad_missing.is_empty(), "ON2 %d of them with the overtaken step never done: the line still ends" % missing, bad_missing.slice(0, 4))
	u.check(planted == pairs, "ON6 planted: under the old rule every one of the pairs is seen as stuck", [planted, pairs])

	var n := _new_line("blade")
	n.record(0, "rested")
	var after_sleep := n.current_step_id(0)
	n.set_fact(0, "morning", 1)
	var e := _new_line("blade")
	_do(e, "arrival")
	_do(e, "stable")
	_do(e, "errand")
	e.record(0, "guard")
	var evening := e.current_step_id(0)
	e.night_is_over(0)
	u.check(after_sleep == "rest" and n.current_step_id(0) == "errand" and evening == "welcome" and e.current_step_id(0) == "yard"
		and e.count(0, "yard", "guard") == 1,
		"ON3 slept elsewhere: straight to the morning; no night at all: past the evening once the morning is up, with what was done kept",
		[after_sleep, n.current_step_id(0), evening, e.current_step_id(0)])

	var s := ValleySession.new()
	s.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1})
	var l4 := LineT.of(s)
	l4.offer(0, "blade")
	s.purse.reconcile(0)
	var items0 := s.m9_world.item_ledger.list_items(0).size()
	l4.night_is_over(0)
	l4.night_is_over(0)
	_do(l4, "errand")
	_do(l4, "road")
	var st := l4.state(0)
	var closed := true
	for sid: String in ["arrival", "welcome", "rest", "yard"]:
		var en := s.quest_log.get_entry(0, LineT.QUEST_PREFIX + sid)
		closed = closed and String(en.get("status", "")) == "completed" and String(en.get("outcome_note", "")) == String(LineT.data()["pass_outcome"])
	u.check(closed and l4.current_step_id(0) == "stable" and st["set_aside"] == ["arrival", "welcome", "rest", "yard"] and st["done"] == ["errand", "road"]
		and s.m9_world.item_ledger.list_items(0).size() - items0 == 2 and int(st["coin_cp"]) == 50,
		"ON4 a step passed over is closed in the journal and pays its gift once", [closed, st["set_aside"], st["done"], st["coin_cp"]])

	var moved := true
	var why: Array = []
	for k in 3:
		var o := _new_line("blade")
		for i in k:
			_do(o, ids[i])
		var d: Dictionary = JSON.parse_string(JSON.stringify(o.to_dict(0)))
		for nf: String in NEW_FIELDS:
			d.erase(nf)
		for how in 2:
			var back := LineT.new()
			var ok: bool = bool(back.from_dict(0, d).get("ok", false)) and back.current_step_id(0) == ids[k]
			if how == 0:
				back.record(0, "rested")
				back.set_fact(0, "morning", 1)
			else:
				back.night_is_over(0)
			if not ok or back.current_step_id(0) != "errand":
				moved = false
				why.append([ids[k], how, back.current_step_id(0)])
	var keep := _new_line("bow")
	keep.record(0, "bow")
	_do(keep, "stable")
	var kept := LineT.new()
	kept.from_dict(0, JSON.parse_string(JSON.stringify(keep.to_dict(0))))
	u.check(moved and kept.state_hash(0) == keep.state_hash(0) and kept.count(0, "yard", "bow") == 1 and kept.count(0, "stable", "horse") == 1,
		"ON5 an old save with the card on any evening step moves on; what was done ahead is in the save", why)
	quit(u.finish())
