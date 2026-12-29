extends SceneTree
## Whoever a quest names may die (lane people, 29 December): no list by hand, the data is walked. Every errand, every person it
## names, at every step he can be at, dead by the player's hand and dead by another cause. Within DAYS days the errand has gone on by
## another way, or is closed with words that name the dead, and what he had earned is paid unless he killed them himself.
##   DQ1  the errands in hand: none stays open that nobody can end; where one way is left it can be walked to its end
##   DQ2  the errands done, their thanks still to come: paid by the house, not to the killer; the dead send no words
##   DQ3  an heir asks for no favour that was the dead one's, and hears no answer meant for them
##   DQ4  PLANTED: with deaths unnoticed the sweep finds errands that hang
##   godot --headless --path game --script res://tests/playtest3/test_dead_in_quests.gd

const DAYS := 5
const E := preload("res://people/people_enums.gd")

var _failed := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1200)])


func _world() -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 11, "preset": "old_empire", "player_slots": [0], "jump_in_year": 5})
	s.deeds.join_slot(0)
	return s


## Dead as the game writes it: the flag, and the player's deed when it was his. Before the next day TownLives finds them.
func _kill(s: ValleySession, key: String, by_him: bool) -> int:
	var st: Object = s.deeds.store
	var pid := int(s.deeds.person_by_key(key))
	if by_him:
		s.deeds.record(0, &"Kill", {"victim_key": key, "observers": [], "magnitude": 1.0})
	st.persons[pid].flags = int(st.persons[pid].flags) & ~E.P_ALIVE
	st.persons[pid].death_tick = int(st.tick)
	return pid


## One errand, taken in a fresh town, `asked` first or not, `key` killed: what is wrong with it after DAYS days ("" for nothing).
func _in_hand(r0: Dictionary, asked: bool, key: String, by_him: bool) -> String:
	var s := _world()
	var book := s.quest_board.errand_book()
	var id := String(r0["id"])
	var r := book.row(id)
	s.surfaces.credit_coin(0, 200)
	if not book.take_asked(0, id):
		return "not taken"
	if asked and not bool(book.say(0, String(r["step"]["at"]), id + ":step")["ok"]):
		return "the step was not said"
	var called := String(s.deeds.store.first_name(s.deeds.person_by_key(key)))
	_kill(s, key, by_him)
	for _d in DAYS:
		s.deeds.advance_days(1)
	var e := s.quest_log.get_entry(0, ValleyErrands.quest_id_of(id))
	if String(e.get("status", "")) == "active":
		if r.has("step") and not asked:                  # there must be a way on, to an end
			if not bool(book.say(0, String(r["step"]["at"]), id + ":step")["ok"]):
				return "open, and nobody can be asked"
		for w: Dictionary in r["ways"]:
			if bool(book.say(0, String(w["at"]), "%s:%s" % [id, w["id"]])["ok"]):
				return ""
		return "open, and nobody to end it with"
	return "" if JSON.stringify(e).contains(called) else "closed without the dead one's name: " + str(e)


func _sweep() -> Dictionary:
	var out := {"n": 0, "bad": []}
	var rows := _world().quest_board.errand_book().asked_rows()
	for r: Dictionary in rows:
		var people := {}
		for k: String in ValleyErrands.people_of(r):
			people[k] = true
		for asked: bool in ([false, true] if r.has("step") else [false]):
			for key: String in people:
				var how := _in_hand(r, asked, key, (int(out.n) & 1) == 0)
				out.n += 1
				if how != "":
					out.bad.append([r["id"], "asked" if asked else "taken", key, how])
	return out


func _initialize() -> void:
	var sw := _sweep()
	_ok("DQ1", int(sw.n) >= 40 and (sw.bad as Array).is_empty(), "%d deaths in ten errands: each goes on or is closed with the name" % sw.n, sw.bad)

	var wrong: Array = []
	var paid := 0
	for r0: Dictionary in _world().quest_board.errand_book().asked_rows():
		for which in 2:
			for by_him: bool in [false, true]:
				var s := _world()
				var book := s.quest_board.errand_book()
				var id := String(r0["id"])
				var w: Dictionary = book.row(id)["ways"][which]
				var a: Dictionary = w["after"]
				s.surfaces.credit_coin(0, 200)
				book.take_asked(0, id)
				if r0.has("step"):
					book.say(0, String(r0["step"]["at"]), id + ":step")
				book.say(0, String(w["at"]), "%s:%s" % [id, w["id"]])
				_kill(s, String(a["who"]), by_him)
				var had := s.surfaces.coin_of(0)
				for _d in int(a["days"]) + DAYS:
					s.deeds.advance_days(1)
				var got := s.surfaces.coin_of(0) - had
				var due := 0 if by_him else int(a.get("pay", 0))
				paid += int(due > 0)
				var word: Array = (TownMatters.of(s).news.get("0", []) as Array).filter(func(n: Dictionary) -> bool: return String(n["kind"]) == "word")
				var owed := int(a.get("pay", 0)) > 0 or a.has("good")
				if got != due or not bool(book.asked_state(0, id)["told"]) or (word.size() > 0) != (owed and not by_him):
					wrong.append([id, w["id"], by_him, "paid %d of %d" % [got, due], word.size()])
	_ok("DQ2", wrong.is_empty() and paid >= 3, "what was earned is paid by the house, nothing to the killer, no words from the dead", [paid, wrong])

	var s3 := _world()
	var book3 := s3.quest_board.errand_book()
	var first := String(book3.asks(0, "orin_forge").get("id", ""))
	_kill(s3, "orin_forge", false)
	for _d in DAYS + 2:
		s3.deeds.advance_days(1)
	var heir := s3.deeds.person_by_key("orin_forge")
	_ok("DQ3", first != "" and heir != 0 and book3.asks(0, "orin_forge").is_empty() and book3.asks(0, "garren_pike").is_empty() and not book3.asks(0, "ser_aldric").is_empty(),
		"the smith's heir asks no favour of his, nobody sends one to him, the others ask as before", [first, heir, s3.deeds.store.first_name(heir)])

	ValleyErrands.planted_undying = true
	var hung := 0
	for r: Dictionary in _world().quest_board.errand_book().asked_rows():
		if _in_hand(r, false, String(r["ways"][0]["at"] if not r.has("step") else r["step"]["at"]), false) != "":
			hung += 1
	ValleyErrands.planted_undying = false
	_ok("DQ4", hung > 0, "PLANTED: with deaths unnoticed the sweep finds errands that are wrong", hung)
	print("RESULT %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
