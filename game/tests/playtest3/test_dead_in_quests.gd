extends SceneTree
## Whoever a quest names may die (lane people, 29 December): no list by hand, the data is walked. Every errand, every person it
## names, at every step he can be at, dead by the player's hand and dead by another cause. Within DAYS days the errand has gone on by
## another way, or is closed with words that name the dead, and what he had earned is paid unless he killed them himself.
##   DQ1  the errands in hand: none stays open that nobody can end; where one way is left it can be walked to its end
##   DQ2  the errands done, their thanks still to come: paid by the house, not to the killer; the dead send no words
##   DQ3  an heir asks for no favour that was the dead one's, and hears no answer meant for them
##   DQ5  The first line: it leads past its dead to its end, with no keepsake from their hands; the yard and the road still
##        end; the stable has a new keeper within DAYS days, who is a woman of the house; an heir teaches nobody in Ser Aldric's name
##   DQ6  work in hand from the guild, the temple or the yard: a deputy or the heir settles it, and the days nobody held the post do
##        not count against him
##   DQ7  who may not die yet (TownDead.needs): the innkeeper till the first night is over; whoever a quest without an ending for it
##        names, for either of two players; nobody for a quest that has one. The list is printed with the quests' names
##   DQ8  an older build's false killing in the Flagon (fire or shock, they only lay there): on loading the living one wins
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
	s.deeds.begin_lives(ResidentScheduleTable.new(1, false).people)      # as ValleyLivesLife does on the first day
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


## DQ8: a journey in which an older build booked Marta as killed by his flame in the Flagon while she only lay there. After `days` days
## it is saved and loaded: she lives and has her post, no grave, no charge of murder. By a blade as well (`blade`): she stays dead.
func _booked_dead(days: int, blade: bool) -> void:
	var s := _world()
	var pid := int(s.deeds.person_by_key("marta_quillfeather"))
	var burnt := {"kind": "Kill", "subkind": "spell.ember_dart", "magnitude": 1.0, "victim": {"name": s.deeds.store.display_name(pid)},
		"witnesses": [{"name": "Harl Tenpenny"}]}
	InnDeedsBridge.apply_to_valley(s, 0, [burnt])
	if blade:
		s.deeds.record(0, &"Kill", {"victim_key": "marta_quillfeather", "observers": [], "magnitude": 1.0})
	for d in days:
		s.deeds.advance_days(1)
	var st: Object = s.deeds.store
	var before := {"alive": int(st.persons[pid].flags) & E.P_ALIVE, "empty": (st.lives["empty"] as Dictionary).has("marta_quillfeather"),
		"charges": ValleyLaw.of(s).open_charges(0).map(func(c: Dictionary) -> String: return String(c.kind))}
	var path := "user://dq8_%d_%s.rsav" % [days, blade]
	var wrote: Dictionary = s.save_valley(path)
	var u := ValleySession.new()
	u.boot({"seed": 11, "preset": "old_empire", "player_slots": [0]})
	var got: Dictionary = u.load_valley(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	st = u.deeds.store
	var alive := (int(st.persons[pid].flags) & E.P_ALIVE) != 0
	var now := {"alive": alive, "key": st.extra[pid]["key"], "empty": (st.lives["empty"] as Dictionary).has("marta_quillfeather"),
		"mourned": (st.lives["funerals"] as Array).size() + (st.lives["graves"] as Array).filter(func(g: Dictionary) -> bool: return String(g["key"]) == "marta_quillfeather").size(),
		"charges": ValleyLaw.of(u).open_charges(0).map(func(c: Dictionary) -> String: return String(c.kind))}
	_ok("DQ8", bool(wrote.get("ok", false)) and bool(got.get("ok", false)) and int(before.alive) == 0 and (days == 0 or bool(before.empty)), "the older build's book: dead after %d days" % days, [before, wrote.get("error"), got.get("error")])
	if blade:
		_ok("DQ8", not alive, "whom a blade killed as well stays dead", now)
	else:
		_ok("DQ8", alive and String(now.key) == "marta_quillfeather" and not now.empty and int(now.mourned) == 0 and not ("Kill" in now.charges),
			"loaded, she lives, has her post and no grave, and nobody charges him with murder", now)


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
	var who := {}
	for k: String in ValleyErrands.people_of(r):
		who[k] = s.deeds.person_by_key(k)
	var there := func(k: String) -> bool:               # the one it was said of still lives and still answers to that key
		return s.deeds.person_by_key(k) == int(who[k]) and (int(s.deeds.store.persons[int(who[k])].flags) & E.P_ALIVE) != 0
	var called := String(s.deeds.store.first_name(s.deeds.person_by_key(key)))
	_kill(s, key, by_him)
	for _d in DAYS:
		s.deeds.advance_days(1)
	var e := s.quest_log.get_entry(0, ValleyErrands.quest_id_of(id))
	if String(e.get("status", "")) == "active":
		if r.has("step") and not asked:                  # there must be a way on, to an end
			if not there.call(String(r["step"]["at"])) or not bool(book.say(0, String(r["step"]["at"]), id + ":step")["ok"]):
				return "open, and nobody can be asked"
		for w: Dictionary in r["ways"]:
			if there.call(String(w["at"])) and bool(book.say(0, String(w["at"]), "%s:%s" % [id, w["id"]])["ok"]):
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
	for days: int in [0, 1, 2]:
		_booked_dead(days, false)
	_booked_dead(1, true)
	if "booked" in OS.get_cmdline_user_args():
		print("RESULT %d failed" % _failed)
		quit(1 if _failed > 0 else 0)
		return
	var sw := _sweep()
	_ok("DQ1", int(sw.n) >= 30 and (sw.bad as Array).is_empty(), "%d deaths in ten errands: each goes on or is closed with the name" % sw.n, sw.bad)

	var wrong: Array = []
	var paid := 0
	for which in 2:
		for by_him: bool in [false, true]:               # all ten to their end in one town, then everybody dies who had thanks to send
			var s := _world()
			var book := s.quest_board.errand_book()
			s.surfaces.credit_coin(0, 400)
			var due := 0
			var words := 0
			var whom := {}
			for r: Dictionary in book.asked_rows():
				var w: Dictionary = r["ways"][which]
				var a: Dictionary = w["after"]
				book.take_asked(0, String(r["id"]))
				if r.has("step"):
					book.say(0, String(r["step"]["at"]), String(r["id"]) + ":step")
				if not bool(book.say(0, String(w["at"]), "%s:%s" % [r["id"], w["id"]])["ok"]):
					wrong.append([r["id"], w["id"], "not ended"])
				whom[String(a["who"])] = true
				due += int(a.get("pay", 0))
				words += int(int(a.get("pay", 0)) > 0 or a.has("good"))
			for key: String in whom:
				_kill(s, key, by_him)
			var had := s.surfaces.coin_of(0)
			for _d in 14:
				s.deeds.advance_days(1)
			var got := s.surfaces.coin_of(0) - had
			var sent: Array = (TownMatters.of(s).news.get("0", []) as Array).filter(func(n: Dictionary) -> bool: return String(n["kind"]) == "word")
			var untold := book.asked_rows().filter(func(r: Dictionary) -> bool: return not bool(book.asked_state(0, String(r["id"]))["told"])).map(func(r: Dictionary) -> String: return r["id"])
			paid += due
			if got != (0 if by_him else due) or sent.size() != (0 if by_him else words) or not untold.is_empty():
				wrong.append([which, "by him" if by_him else "by another", "paid %d of %d" % [got, due], "words %d of %d" % [sent.size(), words], untold])
	_ok("DQ2", wrong.is_empty() and paid > 0, "what was earned is paid by the house, nothing to the killer, no words from the dead", [paid, wrong])

	var s3 := _world()
	var book3 := s3.quest_board.errand_book()
	var first := String(book3.asks(0, "orin_forge").get("id", ""))
	_kill(s3, "orin_forge", false)
	for _d in DAYS + 2:
		s3.deeds.advance_days(1)
	var heir := s3.deeds.person_by_key("orin_forge")
	_ok("DQ3", first != "" and heir != 0 and book3.asks(0, "orin_forge").is_empty() and book3.asks(0, "garren_pike").is_empty() and not book3.asks(0, "ser_aldric").is_empty(),
		"the smith's heir asks no favour of his, nobody sends one to him, the others ask as before", [first, heir, s3.deeds.store.first_name(heir)])

	_road()
	_work_in_hand()
	_who_may_not_die()
	ValleyErrands.planted_undying = true
	var hung := 0
	for r: Dictionary in _world().quest_board.errand_book().asked_rows():
		if _in_hand(r, false, String(r["ways"][0]["at"] if not r.has("step") else r["step"]["at"]), false) != "":
			hung += 1
	ValleyErrands.planted_undying = false
	_ok("DQ4", hung > 0, "PLANTED: with deaths unnoticed the sweep finds errands that are wrong", hung)
	print("RESULT %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _work_in_hand() -> void:
	for planted: bool in [false, true]:
		var bad: Array = []
		var n := 0
		for r: Dictionary in _world().quest_board.errand_book().rows().filter(func(x: Dictionary) -> bool: return x.has("giver") and not x.has("ways")):
			var s := _world()
			var book := s.quest_board.errand_book()
			var giver := String(r["giver"])
			var id := String(r["id"])
			if not bool(book.accept(0, id).get("ok", false)):
				bad.append([id, "not taken"])
				continue
			n += 1
			_kill(s, giver, false)
			ValleyErrands.planted_undying = planted
			for _d in DAYS:
				s.deeds.advance_days(1)
				var who := book.stands_for(giver)
				if String(book.in_hand(0, who).get("id", "")) != id:
					bad.append([id, giver, "day %d" % _d, String(s.quest_log.get_entry(0, ValleyErrands.quest_id_of(id)).get("status", ""))])
					break
			if planted and not bad.is_empty():
				ValleyErrands.planted_undying = false
				break
			if s.deeds.person_by_key(giver) == 0 or (int(s.deeds.store.persons[s.deeds.person_by_key(giver)].flags) & E.P_ALIVE) == 0:
				bad.append([id, "no heir after %d days" % DAYS])
			ValleyErrands.planted_undying = false
		if planted:
			_ok("DQ6", not bad.is_empty(), "PLANTED: the days run on over an empty post, and work lapses", bad)
		else:
			_ok("DQ6", n >= 9 and bad.is_empty(), "%d works in hand outlive their giver" % n, bad)


func _guarded(s: ValleySession) -> Dictionary:
	var out := {}
	for key: String in s.deeds.store.lives["base"]:
		var what := TownDead.needs(s, key)
		if what != "":
			out[key] = what
	return out


func _who_may_not_die() -> void:
	var s := _world()
	var l := OrientationLine.of(s)
	l.offer(0, "blade", "", 0, 0)
	l.begin(0)
	var seen := {}
	var bad: Array = []
	for f: String in ["spoke", "yes", "aldric", "gorm", "tally", "met", "sent", "home"]:
		var at := l.current_step_id(0)
		var g := _guarded(s)
		seen[at] = g
		if at == "" or g.keys() != (["marta_quillfeather"] if at in ["flagon", "ask"] else []):
			bad.append([at, g])
		l.set_fact(0, f)
	print("INFO who may not die, by step of the road: ", seen)
	_ok("DQ7", bad.is_empty() and seen.size() == WilkinLine.STEPS.size(), "the innkeeper until he has answered her, and nobody else for the first line", bad)

	bad = []
	for r: Dictionary in _world().quest_board.errand_book().rows():
		var s2 := _world()
		s2.surfaces.credit_coin(0, 200)
		var id := String(r["id"])
		if r.has("ways"):
			s2.quest_board.errand_book().take_asked(0, id)
		else:
			s2.quest_board.errand_book().accept(0, id)
		if not _guarded(s2).is_empty():
			bad.append([id, _guarded(s2)])
	_ok("DQ7", bad.is_empty(), "no errand and no work in hand guards anybody: each has its ending", bad)

	var s3 := _world()
	var smith := String(s3.deeds.store.first_name(s3.deeds.person_by_key("orin_forge")))
	s3.quest_log.accept_quest(1, {"quest_id": "x_no_ending", "state": "active", "state_token": "open", "giver_name": smith, "surfaces": {"title": "The Unwritten End", "objective": "."}}, 0)
	var g3 := _guarded(s3)
	s3.quest_log.complete_quest(1, "x_no_ending", 1, "")
	_ok("DQ7", g3 == {"orin_forge": "The Unwritten End"} and _guarded(s3).is_empty(), "a quest without an ending guards whom it names, the second player's too, and only while it runs", g3)


func _road() -> void:
	var s := _world()
	var st: Object = s.deeds.store
	var l := OrientationLine.of(s)
	l.offer(0, "blade", "", 0, 0)
	l.begin(0)
	var bad: Array = []
	for f: String in ["at_flagon", "spoke", "heard", "yes"]:
		l.set_fact(0, f)
	if int(st.person_by_key(&"maud_harrow")) == 0:
		st.add_person({"key": "maud_harrow", "name": "Maud Harrow", "first": "Maud", "role": "role.herder", "age_band": "adult", "sex": "f", "wealth": 40, "home": st.venue, "location": st.venue})
	if l.current_step_id(0) != "aldric" or l.giver_gone("yard"):
		bad.append(["gone before the death", l.current_step_id(0)])
	for key: String in ["ser_aldric", "maud_harrow", "marta_quillfeather"]:
		_kill(s, key, false)
	if l.current_step_id(0) != "crag" or not l.giver_gone("yard"):
		bad.append(["he is sent to the dead", l.current_step_id(0)])
	for f: String in ["gorm", "crag", "tally", "met", "sent"]:
		l.set_fact(0, f)
	if l.current_step_id(0) != "home" or String(WilkinLine.PLACE["home"]) != "flagon":
		bad.append(["the way home", l.current_step_id(0)])
	_ok("DQ5", bad.is_empty(), "the first line leads past its dead to the end", bad)
	for _d in DAYS + 1:
		s.deeds.advance_days(1)
	var h := TownLives.holder(st.lives, "maud_harrow")
	_ok("DQ5", h.has("late") and String(h["sex"]) == "f" and String(h["first"]) != "Maud" and s.deeds.person_by_key("maud_harrow") != 0, "the stable has a new keeper", h)
	_ok("DQ5", l.giver_gone("yard") and s.deeds.person_by_key("ser_aldric") != 0, "an heir in the yard is not Ser Aldric", st.lives["posts"].keys())
	for c: Array in [["yard", "guard", 9], ["yard", "parry", 9], ["yard", "light", 9], ["yard", "heavy", 9], ["yard", "bow", 9], ["yard", "spell", 9]]:
		l.record(0, String(c[1]), int(c[2]))
	_ok("DQ5", l.needs(0, "yard").keys().all(func(k: String) -> bool: return l.count(0, "yard", k) >= int(l.needs(0, "yard")[k])), "the yard's lessons can all still be learnt", l.needs(0, "yard"))
