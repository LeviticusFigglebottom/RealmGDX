extends SceneTree
## Cloud PR gate: the town tells of its own cradles, burials and new hearths (TownYear, SIM_CONTRACT 20.23).
##   TY01 every kind has words, each filled, with nothing left over and none over 150 characters; ages in words, 0 to 104
##   TY02 one a day, each once, the freshest burial first; not of another town, nor what is a week old, nor by the one it is about
##   TY03 through a save
##   TY04 with the library that has these events (else said so): in a year of a real town they come, with names, and are told
##   TY05 PLANTED: without the note of what was told the same is told again
##   TY06 a wedding is asked to on its own day and kept at the inn that evening: not the day after, not for a town that is not his,
##        nor for one who moved out alone
##   TY07 the crown's works (EK_TOWN_WORKS): told once while they last and once when they are done, with who pays
##   TY08 the board has it for its days, and only in the town it is in
##   TY09 a player who rules and pays for it is told so to his face
##   godot --headless --path game --script res://tests/pr/test_town_year.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const KINDS := ["cradle", "twins", "child", "grown", "old", "hearth", "wed", "wed_tonight"]


class Ch extends RefCounted:
	var rows: Array = []
	var crown := 0                                            # who the player of slot 0 is
	func players() -> Array: return [{"slot": 0, "person": crown}]
	func event_count() -> int: return rows.size()
	func events_since(a: int, b: float, _m: bool) -> Array: return rows.slice(a).filter(func(e: Dictionary) -> bool: return float(e["importance"]) >= b)


func _initialize() -> void:
	_go.call_deferred()


func _ev(id: int, kind: int, day: int, place := 7, age := 40, who := "Hild", sex := 1, many := 1) -> Dictionary:
	return {"id": id, "kind": kind, "tick": day * 1440, "place": place, "age": age, "sex": sex, "many": many, "who": who, "importance": 0.04}


func _go() -> void:
	var u: Object = U.new("town_year")
	var bad: Array = []
	for k: String in KINDS:
		var pool: Array = TownYear.doc().get(k, [])
		if pool.is_empty():
			bad.append([k, "no words"])
		for raw: String in pool:
			for age: int in [1, 72]:
				var a := {"who": "Hild", "with": "Osric", "age": TownYear.age_words(age)}
				var t := StoryEngine.begin_well(raw, a).format(a)
				if t.contains("{") or not t.contains("Hild") or t.length() > 150:
					bad.append([k, t.length(), t])
	var ages: Array = [TownYear.age_words(0), TownYear.age_words(7), TownYear.age_words(13), TownYear.age_words(40), TownYear.age_words(72), TownYear.age_words(104)]
	u.check(bad.is_empty() and ages == ["not two years old", "seven", "thirteen", "forty", "seventy-two", "a hundred"], "TY01 words for every kind", [bad, ages])
	var e := StoryEngine.new()
	e.join(0)
	e.day = 100
	var ch := Ch.new()
	ch.rows = [_ev(1, TownYear.BIRTH, 92), _ev(2, TownYear.BIRTH, 99, 8, 0, "Elsewhere"), _ev(3, TownYear.BIRTH, 100, 7, 0, "Cradle"), _ev(4, TownYear.DEATH, 99, 7, 72, "Oldest"), _ev(5, TownYear.HOUSE, 98, 7, 22, "Mover"), _ev(6, 73, 100)]
	var first := TownYear.line(e, 0, ch, 7)
	var second := TownYear.line(e, 0, ch, 7)
	e.day = 101
	var self_said := TownYear.line(e, 0, ch, 7, "Cradle of Somewhere")
	e.day = 102
	var kept: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict(0)))
	var e2 := StoryEngine.new()
	e2.from_dict(0, kept)
	e2.day = 102
	var third := TownYear.line(e2, 0, ch, 7)
	e2.day = 103
	var none := TownYear.line(e2, 0, ch, 7)
	u.check(first.contains("Oldest") and second == "" and self_said.contains("Mover"), "TY02 one a day, a burial first, and nobody of himself", [first, second, self_said])
	u.check(third.contains("Cradle") and none == "", "TY03 through a save, and each once", [third, none])
	TownYear.planted_again = true
	var again := TownYear.line(e2, 0, ch, 7)
	TownYear.planted_again = false
	u.check(again != "", "TY05 PLANTED: without the note it is told again", again)
	var e4 := StoryEngine.new()
	e4.join(0)
	e4.day = 100
	var wed := _ev(9, TownYear.HOUSE, 100, 7, 24, "Hild of Ashford")
	wed["with"] = "Osric of Ashford"
	ch.rows = [wed]
	var asked := TownYear.line(e4, 0, ch, 7)
	var there := TownYear.evening(ch, 7, 100, "Marta")
	var late := TownYear.evening(ch, 7, 101, "Marta")
	var other := TownYear.evening(ch, 8, 100, "Marta")
	ch.rows = [_ev(9, TownYear.HOUSE, 100)]
	var alone := TownYear.evening(ch, 7, 100, "Marta")
	var tonight: Array = (TownYear.doc()["wed_tonight"] as Array).map(func(t: String) -> String: return t.format({"who": "Hild", "with": "Osric"}))
	u.check(asked in tonight and there.contains("Hild") and there.contains("Osric") and not there.contains("{") and not there.contains(" of ") and late == "" and other == "" and alone == "",
		"TY06 a wedding is kept at the inn on its own evening", [asked, there, late, other, alone])
	var e7 := StoryEngine.new()
	e7.join(0)
	ch.rows = [_ev(30, TownYear.WORKS, 100, 7, 0, "Odo of Selothas"), _ev(31, TownYear.WORKS, 100, 8, 0, "Elsewhere")]
	for r: Dictionary in ch.rows:
		r.merge({"subkind": 4, "payload1": 8, "actors": [{"id": 7}, {"id": 55}, {"id": 3}]}, true)
	var told7: Array = []
	for d: int in [100, 101, 107, 108, 109, 120]:
		e7.day = d
		told7.append(TownYear.line(e7, 0, ch, 7))
	var board: Array = [100, 106, 107, 108].map(func(d: int) -> String: return TownWorks.notice(ch, 7, d))
	var on_road := (TownYear.doc()["works_road"] as Array).map(func(x: String) -> String: return x.format({"who": "Odo"}))
	var worded: Array = []
	for w7: String in TownYear.WORK_KINDS.values():
		if (TownYear.doc().get("works_" + w7, []) as Array).size() < 3 or (TownYear.doc().get("done_" + w7, []) as Array).is_empty() or String(TownYear.doc().get("board_" + w7, "")) == "":
			worded.append(w7)
	u.check(worded.is_empty() and String(told7[0]) in on_road and told7[1] == "" and told7[2] == "" and String(told7[3]) == String(TownYear.doc()["done_road"][0]) and told7[4] == "" and told7[5] == "",
		"TY07 the crown's work is told once while it lasts, and once when it is done", [worded, told7])
	u.check(String(board[0]).contains("Odo") and String(board[0]).contains("eight days") and String(board[1]).contains("tomorrow") and String(board[2]).contains("this evening") and board[3] == ""
		and board.all(func(x: String) -> bool: return not x.contains("{")) and TownWorks.now(ch, 8, 100).size() == 1 and TownWorks.now(ch, 9, 100).is_empty(), "TY08 the board says it for its days, and only that town's", board)
	var e9 := StoryEngine.new()
	e9.join(0)
	ch.crown = 55
	var told9: Array = []
	for d: int in [100, 108]:
		e9.day = d
		told9.append(TownYear.line(e9, 0, ch, 7))
	ch.crown = 0
	u.check((TownYear.doc()["own_works"] as Array).any(func(x: String) -> bool: return x.format({"what": "the road"}) == told9[0]) and String(told9[1]).begins_with("The road") and not str(told9).contains("{") and not str(told9).contains("Odo"),
		"TY09 who pays for it himself is told so to his face, not of a stranger", told9)
	var s := ValleySession.new()
	var ok := bool(s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0], "threads": 2}).get("ok", false))
	var c: Object = s.chronicle
	var home := int(s.active_settlement_id)
	var e3 := StoryEngine.new()
	e3.join(0)
	var said: Array = []
	var seen := {}
	var full := false                       # a neighbour says the first name alone
	for k in 150:                                             # five days at a time, two years
		c.call(&"run_to_tick", int(c.call(&"get_tick")) + 5 * 1440)
		e3.day = int(c.call(&"get_tick")) / 1440
		for r: Dictionary in TownYear.rows(c, home, e3.day):
			seen[r["id"]] = r["kind"]
			full = full or String(r["who"]).contains(" of ") or String(r["with"]).contains(" of ")
		var t := TownYear.line(e3, 0, c, home)
		if t != "":
			said.append(t)
	if seen.is_empty():
		print("SKIP TY04: this Chronicle library has no EK_TOWN_* events (claude/cloud-pr-town-year)")
	else:
		var kinds := {}
		for k: Variant in seen.values():
			kinds[k] = int(kinds.get(k, 0)) + 1
		u.check(ok and not full and said.size() >= 20 and (kinds.has("hearth") or kinds.has("wed")) and kinds.has("cradle") and (kinds.has("old") or kinds.has("grown")) and not said.any(func(t: String) -> bool: return t.contains("{") or t.length() > 160),
			"TY04 a real town's year is told", [said.size(), kinds, said.filter(func(t: String) -> bool: return t.contains("{") or t.length() > 160), said.slice(0, 5)])
	quit(u.finish())
