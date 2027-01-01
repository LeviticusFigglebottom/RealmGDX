extends SceneTree
## Cloud W (the lead's one standard for every quest, 31 December): what he promises or orders in trade, as the screen tells it. New
## Journey, "A Merchant's Life", seed 11, by keys and clicks.
##   WG1  a loan at the counting house: the journal has how much, where, by which day and what comes after it; the mark is the house;
##        the journal's own line about it is a sentence. Planted: as it was, nothing says it
##   WG2  paid back by the card: the entry ends as kept. A second one let lapse: it ends by saying who comes
##   WG3  a piece ordered from the smith: whose, what, when, what is still to pay; the mark is the forge; ready, and fetched, it says so
##   WG4  beside a cart: the goal line and the mark are the cart's while he walks, and his own again after it
##   HARNESS: days pass at once; beside the cart his body is set down by it.
##   godot --headless --path game --script res://tests/w_travel/test_w_word_given_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")

var p: QP
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _slot() -> int:
	return p.v.local_slot


func _entry(part: String) -> Dictionary:
	WordGiven.sync(p.v)
	var out := {}
	for e: Dictionary in p.v.session.quest_log.get_entries(_slot()):
		if String(e["quest_id"]).begins_with(WordGiven.QUEST + part):
			out = e
	return out


func _place(e: Dictionary) -> Vector3:
	var q := QuestGoal.place(p.v, _slot(), e)
	return q.get("pos", Vector3.INF)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _house(want: Array) -> bool:
	await p.close_all()
	await p.run_to(ValleyTravelPlaces.ensure(p.v).use_point("counting_house"))
	await p.press(&"interact")
	await p.frames(4)
	var got := false
	for ch: Dictionary in p.read_card().get("choices", []):
		if not got and bool(ch.on) and String(ch.id).begins_with(want[0]) and (want.size() == 1 or String(ch.id).get_slice("_", 3) != "0"):
			await p.click_choice([String(ch.id)])
			got = true
	await p.frames(4)
	await p.close_all()
	return got


func _days(n: int) -> void:
	for _d in n:
		ValleyOrientation.pass_minutes(p.v, 1440)
		await p.frames(20)


func _loan() -> void:
	WordGiven.planted_silent = true
	var lent := await _house(["bank_loan"])
	await p.idle(1.5)
	_gate("WG1p", lent and _entry("owed").is_empty(), "planted: as it was, he owes and nothing says so", p.v.session.quest_log.get_entries(_slot(), "active").map(func(e: Dictionary) -> String: return String(e["title"])))
	WordGiven.planted_silent = false
	var e := _entry("owed")
	var o := String(e.get("objective", ""))
	_gate("WG1", String(e.get("status", "")) == "active" and "counting house in" in o and " by day " in o and int(e.get("days_remaining", 0)) > 0 and "comes for it" in str(e.get("notes")), "how much, where, by when, and what then", [o, e.get("notes"), e.get("days_remaining")])
	@warning_ignore("integer_division")
	var day := int(p.v.session.chronicle.call(&"get_tick")) / 1440
	var tk: Array = p.v.session.quest_log.tasks(_slot(), day).filter(func(t: Dictionary) -> bool: return t["quest_id"] == e["quest_id"])
	_gate("WG1", tk.size() == 1 and int(tk[0]["due"]) == day + int(e["days_remaining"]) and String(tk[0]["if_late"]) != "" and String(tk[0]["who"]) != "", "the record of a task holds who, why, by when and what if not", tk)
	_gate("WG1", _flat(_place(e), ValleyTravelPlaces.ensure(p.v).use_point("counting_house")) < 1.0, "the mark is the counting house", _place(e))
	var raw := str(p.v.session.surfaces.player_state(_slot()).get("journal", []))
	_gate("WG1", "You borrowed" in raw and not "branch_id" in raw, "his journal has a sentence, not a machine's note", raw.right(300))
	var id := String(e["quest_id"])
	for _i in 6:
		if not await _house(["bank_repay"]):
			break
	_gate("WG2", String(p.v.session.quest_log.get_entry(_slot(), id)["status"]) == "completed" or String(_entry("owed")["status"]) == "completed", "paid back: kept", _entry("owed"))
	await _house(["bank_loan"])
	e = _entry("owed")
	_gate("WG2", String(e["quest_id"]) != id and String(e["status"]) == "active", "a second loan is a second word", e.get("objective"))
	await _days(9)
	e = _entry("owed")
	_gate("WG2", String(e["status"]) == "failed" and "sends somebody" in str(e), "let lapse: it says that somebody comes", [e["status"], e.get("notes")])


func _order() -> void:
	await p.close_all()
	await p.survey("forge")
	var found: Array = p.find(["rehost:craft:forge"])
	if found.is_empty():
		_gate("WG3", false, "the forge is found")
		return
	p.v.session.realm_watch.absent_keys.erase("orin_forge")
	await p.go_to_point(found[0])
	await p.press(&"interact")
	await p.frames(4)
	await p.click_choice(["order:open"])
	await p.click_choice(["order:place"])
	await p.close_all()
	var e := _entry("order")
	var o := String(e.get("objective", ""))
	_gate("WG3", String(e.get("status", "")) == "active" and "from Orin Hartley" in o and "ready in" in o or "ready tomorrow" in o, "what, from whom, when, and what is still to pay", [e.get("title"), o, e.get("notes")])
	_gate("WG3", _flat(_place(e), p.v.world.smithy_pos) < 1.0, "the mark is the forge")
	await _days(maxi(1, int(e.get("days_remaining", 0)) + 1))
	_gate("WG3", String(_entry("order").get("objective", "")).ends_with("It is ready."), "on its day it is ready", _entry("order").get("objective"))
	p.v.session.surfaces.credit_coin(_slot(), 500)
	await p.go_to_point(found[0])
	await p.press(&"interact")
	await p.frames(4)
	await p.click_choice(["order:take:"])
	await p.close_all()
	_gate("WG3", String(_entry("order").get("status", "")) == "completed", "fetched: done", _entry("order").get("status"))


func _cart() -> void:
	var eb := ValleyEconomyBinding.of(p.v)
	var cv := eb.caravans
	var before := ValleyFirstHour.of(p.v).goal()
	var ps := cv.parties().filter(func(x: Dictionary) -> bool: return String(x["status"]) != "raided" and cv.escort_refused(_slot(), int(x["traffic_id"])) == "")
	if ps.is_empty():
		_gate("WG4", false, "a cart is on the road")
		return
	var tid := int(ps[0]["traffic_id"])
	for _i in 12:
		var at: Vector3 = cv.get_party(tid)["pos"]
		p.v.player_actor.global_position = at + Vector3(1.6, 0.4, 0.0)
		preload("res://tests/life/life_journey.gd").face(p.v, at)
		await p.frames(3)
		await p.press(&"interact")
		await p.frames(3)
		if (p.read_card().get("choices", []) as Array).any(func(c: Dictionary) -> bool: return String(c.id) == "escort"):
			break
		await p.close_all()
	await p.click_choice(["escort"])
	await p.close_all()
	var g := ValleyFirstHour.of(p.v).goal()
	var m := QuestGoal.goal(p.v, _slot())
	_gate("WG4", not cv.escort_of(_slot()).is_empty() and "Stay beside the cart" in g and _flat(m.get("pos", Vector3.INF), cv.get_party(tid)["pos"]) < 3.0, "the line and the mark are the cart's", [g, m.get("key")])
	cv.end_escort(_slot())
	_gate("WG4", ValleyFirstHour.of(p.v).goal() == before or not "cart until" in ValleyFirstHour.of(p.v).goal(), "over: his own goal again", ValleyFirstHour.of(p.v).goal())


func _run() -> void:
	p = QP.new(self, "wordgiven")
	var b: Dictionary = await p.boot("trade")
	_gate("WG0", bool(b.get("ok", false)), "A Merchant's Life begins", b.get("error", ""))
	if fails > 0:
		quit(1)
		return
	await p.frames(30)
	p.v.enable_autosave = false
	await p.survey("arrival")
	await _cart()
	await _order()
	await _loan()
	print("== W WORD GIVEN: %s ==" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
