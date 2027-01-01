extends SceneTree
## What people are after, and what becomes of it (PeopleAmbitions, G046), on Belorgard's own store (ValleyPeople).
##   AM1  after the first night the named ones have their wishes in their two slots, at most two each; an outlaw and a player have none
##   AM2  a season of 120 days, three seeds: wishes come true and wishes are given up, at least three in all and never more than
##        three in a week; every end is one event with holder, template, progress and days; never more than two stand open
##   AM3  the same seed gives the same season; saved half way and loaded, it ends the same (planted: another seed does not)
##   AM4  a gift from a player tips it: it moves by the gift, and the event names the player's deed (planted: without it, none is named)
##   AM5  who took Tessa's wagons is dead: she has her answer, caused by the deed (planted: while he lives she has none)
##   AM6  who stands in the way: the Situation opens, names them both, and closes when they think well of the asker (planted: it
##        stays open when nothing is done, and on its day the wish is given up)
##   AM7  settle(): a quest's word ends it either way, the seat's loser and winner; nobody is asked twice, and the seat comes back
##   AM8  people speak of it: the holder of their own, others by hearsay and of the one in the way; no line with an open slot, none
##        that calls the speaker "me has"
##   AM9  the dead: one who stood in the way is dead, the situation is over that night and the wish goes on; the holder is dead, nothing
##        of theirs stands open; a captain's heir is the one asked next; whoever is married to another is not waited for; no child and
##        no visitor wants anything here (planted: while both live it stays open)
##   AM10 in every world one stopped wish is told in the first week, never two by the tenth day, and not the same one everywhere
##   godot --headless --path game --script res://people/tests/test_ambitions.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const People := preload("res://people/valley_people.gd")
const Store := preload("res://people/person_store.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const W := preload("res://people/crime_witness.gd")
const A := preload("res://people/people_ambitions.gd")
const DAY := 1440

var u: Object


func _initialize() -> void:
	_go.call_deferred()


func _store(seed := 4242, nights := 1) -> Object:
	var s: Object = People.build(seed, 200 * DAY + 9 * 60)
	s.advance_ticks(nights * DAY)
	return s


func _id(s: Object, key: String) -> int:
	return s.person_by_key(StringName(key))


func _row(s: Object, key: String, template: String) -> Dictionary:
	for a: Dictionary in s.persons[_id(s, key)]["ambitions"]:
		if A.template_of(a) == template:
			return a
	return {}


func _ends(s: Object) -> Array:
	var out: Array = []
	for id: int in A._sorted(s.events):
		if E.EVENT_KINDS[int(s.events[id]["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"]:
			out.append(s.events[id])
	return out


func _open(s: Object) -> int:
	return A._open_now(s)


func _kill(s: Object, victim: int, by: int) -> int:
	s.submit_deed(W.deed("Kill", by, [victim], s.venue, 1.0, []))
	s.advance_ticks(1)
	s.persons[victim]["flags"] = int(s.persons[victim]["flags"]) & ~E.P_ALIVE
	return A._last_deed_on(s, victim)


func _go() -> void:
	u = U.new("ambitions")
	_wishes()
	_season()
	_gift()
	_answer()
	_way()
	_settled()
	_said()
	_dead()
	_early()
	quit(u.finish())


func _wishes() -> void:
	var s := _store()
	var most := 0
	var held := 0
	for id: int in s.persons:
		most = maxi(most, A.of(s, id).size())
		held += 1 if not A.of(s, id).is_empty() else 0
	u.check(most == 2 and held >= 10 and held <= int(A.cfg()["settings"]["holders_most"]), "AM1 the named ones have their wishes", "%d people, at most %d each" % [held, most])
	u.check(A.of(s, _id(s, "bandit_cleaver")).is_empty() and not _row(s, "harl_tenpenny", "kind_mule").is_empty(), "AM1 an outlaw has none, Harl his mule", A.of(s, _id(s, "harl_tenpenny")))
	var p: int = s.player_join(0, "Wren Alder")
	s.advance_ticks(DAY)
	u.check(A.of(s, p).is_empty(), "AM1 a player has none")


func _season() -> void:
	var won := 0
	var lost := 0
	for seed: int in [4242, 7, 991]:
		var s := _store(seed)
		var open_most := 0
		for d in 119:
			s.advance_ticks(DAY)
			open_most = maxi(open_most, _open(s))
		var ends := _ends(s)
		var week := {}
		var sound := true
		for ev: Dictionary in ends:
			var w := int(ev["tick"]) / DAY / 7
			week[w] = int(week.get(w, 0)) + 1
			var n: String = s.token(int(ev["subkind"]))
			sound = sound and int(ev["actors"][0][1]) == E.R_AGENT and (A.cfg()["templates"] as Dictionary).has(n) and int(ev["payload"][0]) >= 0 and int(ev["payload"][1]) >= 0 \
				and int(ev["place"]) == s.settlement_id
			var yes: bool = E.EVENT_KINDS[int(ev["kind"])] == &"AmbitionFulfilled"
			won += 1 if yes else 0
			lost += 0 if yes else 1
			print("     seed %d day %d: %s %s %s (%d days)%s" % [seed, int(ev["tick"]) / DAY - 200, s.first_name(int(ev["actors"][0][0])), "has" if yes else "gives up", n,
				int(ev["payload"][1]), (", " + s.first_name(int(ev["actors"][1][0]))) if (ev["actors"] as Array).size() > 1 else ""])
		var most := 0
		for w: int in week:
			most = maxi(most, int(week[w]))
		u.check(ends.size() >= 3 and most <= 3 and sound and open_most <= int(A.cfg()["settings"]["blocked_open_most"]), "AM2 seed %d: a season of wishes" % seed,
			"%d ends, %d in the fullest week, %d open at most" % [ends.size(), most, open_most])
	u.check(won > 0 and lost > 0, "AM2 some come true and some are given up", "%d and %d" % [won, lost])
	# AM3
	var a := _store(4242, 60)
	var b := _store(4242, 30)
	var c: Object = Store.new(1)
	c.load_snapshot(b.snapshot())
	c.advance_ticks(30 * DAY)
	u.check(a.state_hash() == c.state_hash(), "AM3 saved on day 30 and loaded, day 60 is the same")
	u.check(a.state_hash() != _store(7, 60).state_hash(), "AM3 planted, another seed is another season")


func _gift() -> void:
	for with_gift: bool in [true, false]:
		var s := _store()
		var p: int = s.player_join(0, "Wren Alder")
		var harl := _id(s, "harl_tenpenny")
		var row := _row(s, "harl_tenpenny", "kind_mule")
		row["progress"] = 300
		if with_gift:
			s.submit_deed(W.deed("Gift", p, [harl], s.venue, 1.0, [], 1, [40, 0]))
		s.advance_ticks(DAY)
		var now := A.of(s, harl)
		if not now.is_empty() and with_gift:
			print("     after the gift %s" % [now])
		s.advance_ticks(30 * DAY)
		var ev := {}
		for e: Dictionary in _ends(s):
			if int(e["actors"][0][0]) == harl and s.token(int(e["subkind"])) == &"kind_mule":
				ev = e
		var by := A._actor(s.events.get(int(ev["causes"][1]), {"actors": []}), E.R_AGENT) if not ev.is_empty() else -1
		if with_gift:
			u.check(by == p, "AM4 a gift tips it, and the event names the deed", ev)
		else:
			u.check(by == 0, "AM4 planted, without the gift no deed is named", ev)


func _answer() -> void:
	var s := _store(4242, 12)
	var tessa := _id(s, "tessa_road")
	var row := _row(s, "tessa_road", "avenge_wrong")
	u.check(not row.is_empty() and E.EVENT_KINDS[int(s.events[int(row["cause"])]["kind"])] == &"CaravanLost", "AM5 planted, while he lives Tessa waits, and it grew from the raid", row)
	var p: int = s.player_join(0, "Wren Alder")
	var before: int = s.opinion(tessa, p)
	var deed := _kill(s, _id(s, "bandit_cleaver"), p)
	s.advance_ticks(DAY)
	var last := A.lately(s, tessa)
	u.check(not last.is_empty() and s.token(int(last["subkind"])) == &"avenge_wrong" and deed != 0 and int(last["causes"][1]) == deed and s.opinion(tessa, p) > before,
		"AM5 he is dead: she has her answer, by the player's deed, and thinks the better of them", [last, before, s.opinion(tessa, p)])


func _way() -> void:
	for mend: bool in [true, false]:
		var s := _store()
		var garren := _id(s, "garren_pike")
		var torwald := _id(s, "torwald_reed")
		for k: String in ["dain_copper", "odile_vane", "edyth_barrow"]:        # (only his stands to be judged here)
			for a: Dictionary in s.persons[_id(s, k)]["ambitions"]:
				a["template"] = 0
				a["since"] = s.tick + 300 * DAY
		var wendel := _id(s, "wendel_marsh")
		var aldric := _id(s, "ser_aldric")
		_row(s, "wendel_marsh", "far_field")["progress"] = 800
		_row(s, "garren_pike", "captains_post")["progress"] = 100
		s.advance_ticks(8 * DAY)
		var sit := {}
		for o: Dictionary in s.open_situations():
			if int(o["kind"]) == E.situation_kind(&"ambition_blocked") and wendel in o["wanting"]:
				sit = o
		u.check(not sit.is_empty() and int(sit["subjects"][0]) == aldric and s.token(int(sit["subkind"])) == &"far_field" and int(sit["due"]) > s.tick,
			"AM6 the one in the way is named", sit)
		if mend:
			s.nudge_rel(aldric, wendel, 700)
			s.advance_ticks(2 * DAY)
			u.check(not s.open_situations().any(func(o: Dictionary) -> bool: return wendel in o["wanting"]), "AM6 he thinks well of him: it is open no longer", s.opinion(aldric, wendel))
			s.advance_ticks(20 * DAY)
			u.check(_ends(s).any(func(e: Dictionary) -> bool: return int(e["actors"][0][0]) == wendel and E.EVENT_KINDS[int(e["kind"])] == &"AmbitionFulfilled"), "AM6 and he has his field")
		else:
			var still: bool = s.open_situations().any(func(o: Dictionary) -> bool: return wendel in o["wanting"])
			s.advance_ticks(22 * DAY)
			u.check(still and _ends(s).any(func(e: Dictionary) -> bool: return int(e["actors"][0][0]) == wendel and E.EVENT_KINDS[int(e["kind"])] == &"AmbitionThwarted" and int(e["actors"][1][0]) == aldric), "AM6 planted, nothing done: it stays, and on its day he gives it up")
		u.check(torwald != 0 and garren != 0 and not _row(s, "garren_pike", "captains_post").is_empty(), "AM6 the sergeant goes on hoping", A.of(s, garren))


func _settled() -> void:
	var s := _store()
	var p: int = s.player_join(0, "Wren Alder")
	var orin := _id(s, "orin_forge")
	var marta := _id(s, "marta_quillfeather")
	var dain := _id(s, "dain_copper")
	s.submit_deed(W.deed("Mediate", p, [orin], s.venue, 1.0, []))
	s.advance_ticks(1)
	var deed := 0
	for e: int in s.events:
		if int(s.events[e]["deed_kind"]) == E.deed_kind(&"Mediate"):
			deed = maxi(deed, e)
	var a := A.settle(s, orin, "guild_seat", true, deed)
	var b := A.settle(s, marta, "guild_seat", false, deed)
	var c := A.settle(s, dain, "guild_seat", false, 0)
	u.check(E.EVENT_KINDS[int(s.events[a]["kind"])] == &"AmbitionFulfilled" and E.EVENT_KINDS[int(s.events[b]["kind"])] == &"AmbitionThwarted" and c != 0
		and int(s.events[a]["causes"][1]) == deed and _row(s, "orin_forge", "guild_seat").is_empty() and s.opinion(orin, p) > s.opinion(marta, p),
		"AM7 the seat is settled for all three", [s.events[a], s.events[b]])
	u.check(A.settle(s, orin, "no_such_wish", true) == 0, "AM7 planted, an unknown wish is no event")
	s.advance_ticks(10 * DAY)
	var soon := _row(s, "marta_quillfeather", "guild_seat")
	s.advance_ticks(int(A.cfg()["settings"]["rest_days"]) * DAY)
	u.check(soon.is_empty() and not _row(s, "marta_quillfeather", "guild_seat").is_empty(), "AM7 she rests, and later wants it again")


func _said() -> void:
	var s := _store()
	var p: int = s.player_join(0, "Wren Alder")
	var svc: Object = Svc.new(s)
	var harl := _id(s, "harl_tenpenny")
	var tessa := _id(s, "tessa_road")
	var hopes := _lines(svc, p, harl, "topic:self")
	u.check(hopes.contains("mule of my own"), "AM8 Harl says what he is after", hopes)
	A.settle(s, harl, "kind_mule", true)
	s.advance_ticks(30)
	var own := _lines(svc, p, harl, "topic:self")
	u.check(not own.contains("One day") and (own.contains("have it") or own.contains("mine") or own.contains("after") or own.contains("Years")), "AM8 and that he has it", own)
	var told := ""
	var me := ""
	for i in 12:
		told += " | " + _lines(svc, p, tessa, "topic:rumours")
		me += " | " + _lines(svc, p, harl, "topic:rumours")
		s.advance_ticks(60)
	u.check(told.contains("Harl") and told.contains("a mule of their own"), "AM8 Tessa tells of it", told.left(500))
	u.check(not me.contains("me has") and not me.contains("mule"), "AM8 he does not tell it of himself as news", me.left(300))
	# who stands in the way
	var wendel := _id(s, "wendel_marsh")
	_row(s, "wendel_marsh", "far_field")["progress"] = 800
	s.advance_ticks(9 * DAY)
	var way := ""
	for i in 12:
		way += " | " + _lines(svc, p, wendel, "topic:rumours")
		s.advance_ticks(60)
	var all := told + me + own + hopes + way
	u.check(way.contains("the far field") or way.contains("Aldric"), "AM8 and of the one in the way", way.left(500))
	u.check(not all.contains("{") and not all.contains("}") and not all.contains("#"), "AM8 no line with an open slot")


func _dead() -> void:
	for who: String in ["nobody", "aldric", "wendel"]:
		var s := _store()
		_row(s, "wendel_marsh", "far_field")["progress"] = 800
		s.advance_ticks(8 * DAY)
		var wendel := _id(s, "wendel_marsh")
		var stood: bool = s.open_situations().any(func(o: Dictionary) -> bool: return int(o["kind"]) == E.situation_kind(&"ambition_blocked") and wendel in o["wanting"])
		if who != "nobody":
			_kill(s, _id(s, "ser_aldric" if who == "aldric" else "wendel_marsh"), 0)
		s.advance_ticks(DAY)
		var still: bool = s.open_situations().any(func(o: Dictionary) -> bool: return int(o["kind"]) == E.situation_kind(&"ambition_blocked") and wendel in o["wanting"])
		u.check(stood and still == (who == "nobody"), "AM9 %s dead: %s" % [who, "it stays open (planted)" if who == "nobody" else "it is over that night"], [stood, still])
	var s2 := _store()
	var row := _row(s2, "garren_pike", "captains_post")
	var late := int(row["target"])
	_kill(s2, late, 0)
	s2.lives = {"posts": {}}
	s2.advance_ticks(DAY)
	var waits := A.template_of(row) == "captains_post" and int(row["target"]) == late
	s2.extra[late]["key"] = "late_1_torwald_reed"
	var heir: int = s2.add_person({"key": "torwald_reed", "name": "Una Reed", "first": "Una", "role": &"role.guard"})
	A.nightly(s2)
	u.check(waits and int(row["target"]) == heir, "AM9 the captain is dead: Garren waits for whoever comes after, and asks them", [waits, row, heir])
	var s3 := _store()
	var orin := _id(s3, "orin_forge")
	var p: int = s3.player_join(0, "Wren Alder")
	(s3.persons[orin]["ambitions"][1] as Dictionary).merge({"template": 15, "target": _id(s3, "marta_quillfeather"), "since": s3.tick, "moved": s3.tick, "progress": 0, "cause": 0, "sit": 0}, true)
	s3.advance_ticks(DAY)
	var hopes := not _row(s3, "orin_forge", "marry_above").is_empty()
	s3.nudge_rel(_id(s3, "marta_quillfeather"), p, 300, 80, E.B_SPOUSE)
	s3.advance_ticks(DAY)
	u.check(hopes and _row(s3, "orin_forge", "marry_above").is_empty() and not A.lately(s3, orin).is_empty(), "AM9 Marta has married another: Orin gives it up", A.of(s3, orin))
	var none := true
	for id: int in s3.persons:
		if String((s3.extra.get(id, {}) as Dictionary).get("age_band", "adult")) in ["child", "youth"] or s3.is_visitor(id):
			none = none and A.of(s3, id).is_empty()
	u.check(none, "AM9 the young and the passers-by want nothing here")


## AM10: in every world one stopped wish is told in the first week, not always the same one, and never two at once by the tenth day.
func _early() -> void:
	var which := {}
	var bad: Array = []
	for seed: int in [1, 2, 3, 5, 7, 11, 13, 21]:
		var s := _store(seed)
		var on := 0
		var most := 0
		for d in range(1, 11):
			most = maxi(most, _open(s))
			if on == 0 and _open(s) > 0:
				on = d
				for o: Dictionary in s.open_situations():
					if int(o["kind"]) == E.situation_kind(&"ambition_blocked"):
						which[String(s.token(int(o["subkind"])))] = int(which.get(String(s.token(int(o["subkind"]))), 0)) + 1
			s.advance_ticks(DAY)
		if on < 2 or on > 7 or most > 1:
			bad.append([seed, on, most])
	u.check(bad.is_empty() and which.size() >= 2, "AM10 one stopped wish in the first week, never two, not always the same", [bad, which])


func _lines(svc: Object, p: int, npc: int, choice: String) -> String:
	svc.choose(p, npc, "open")
	var r: Dictionary = svc.choose(p, npc, choice)
	svc.choose(p, npc, "farewell")
	var out: PackedStringArray = []
	for l: Variant in r.get("lines", []):
		out.append(String((l as Dictionary).get("text", "")) if l is Dictionary else str(l))
	return " / ".join(out)
