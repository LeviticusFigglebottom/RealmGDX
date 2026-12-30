extends "res://tests/life/test_silence_rules.gd"
## The witnesses speak before he pleads (docs/cloud/x/law.md; valley_hearing.gd), and threat and bribe read what he can do: the
## rules, on a headless valley session, no walked town. The card and the keys: test_life_silence LS4.
##   HR1  two of those who can speak are called, eyes before ears; each says something of the crime, in words without a hole
##   HR2  the answer that suits: the hour, the ears, the timid, a friend, anybody else
##   HR3  swayed, their word weighs less and the case with it; not swayed, more. PLANTED: an answer nobody writes down moves nothing
##   HR4  one answer a witness: the second changes nothing; a save keeps it, an older save has none
##   HR5  whoever pleads not guilty hears them in the verdict; who confesses does not; after the verdict nothing is left of it
##   HR6  the dead are not called. PLANTED: alive again, he is
##   HR7  the better he is with a weapon the likelier a threat; the better a rogue the likelier a bribe; charm goes by neither
##   godot --headless --path game --script res://tests/life/test_hearing_rules.gd

const Hearing := preload("res://scenes/valley/valley_hearing.gd")
const TIMID := -80


func _friend(key: String, n: int) -> void:
	dl.store.set_rel(_id(key), pid, n * 10, 120, 0)


## The first witness of a fresh theft at `hour`, seen by Marta and Harl.
func _case(hour := 11) -> Dictionary:
	_boot()
	if hour != 11:
		dl.advance_to_hour(hour)
	var rec := _theft("vela_loom", ["marta_quillfeather", "harl_tenpenny"])
	return {"ev": int(rec.event), "w": Hearing.next(law, 0)}


func _of(key: String) -> Dictionary:
	for w: Dictionary in law.court_witnesses(0):
		if int(w.witness_id) == _id(key):
			return w
	return {}


func _run() -> void:
	# ---- HR1 ----
	_case()
	var two := Hearing.called(law, 0)
	var said := Hearing.said(law, 0)
	_gate("HR1", two.size() == 2 and two.all(func(w: Dictionary) -> bool: return int(w.hops) == 0) and said.all(func(t: String) -> bool: return t.length() > 25 and not "{" in t),
		"two are called and speak", said)

	# ---- HR2 ----
	for k: String in ["marta_quillfeather", "harl_tenpenny"]:
		_temper(k, BOLD, 0)
		_friend(k, 0)
	var ways := [Hearing.way(law, _of("marta_quillfeather"))]
	_friend("marta_quillfeather", 40)
	ways.append(Hearing.way(law, _of("marta_quillfeather")))
	_temper("marta_quillfeather", BOLD, TIMID)
	ways.append(Hearing.way(law, _of("marta_quillfeather")))
	var ear := _of("marta_quillfeather")
	ear["hops"] = 1
	ways.append(Hearing.way(law, ear))
	var night := _case(23)
	ways.append(Hearing.way(law, night.w))
	_gate("HR2", ways == ["doubt", "kindness", "look", "hearsay", "dark"], "one answer for each kind of witness", ways)

	# ---- HR3, HR4 ----
	var yes := {}
	var no := {}
	var twice := true
	for how: int in [100, -100]:                       # a friend and an enemy, an honest one: the throw is the same, the odds are not
		_case()
		_temper("marta_quillfeather", BOLD, 0)
		_friend("marta_quillfeather", how)
		var w := _of("marta_quillfeather")
		var before := _score()
		var p := Hearing.chance(law, w)
		var r: Dictionary = Hearing.answer(law, 0, w)
		var after := _score()
		var again: Dictionary = Hearing.answer(law, 0, w)
		twice = twice and not bool(again.ok) and String(again.line) == "" and _score() == after
		(yes if bool(r.ok) else no)["%.2f" % p] = [before, after, r.line]
		if how == 100:
			var kept := law.to_dict(0)
			law.from_dict(0, kept)
			var same := _score() == after
			kept.erase("hearing")
			law.from_dict(0, kept)
			twice = twice and same and law.hearing(0).is_empty() and _score() == before
	for wid: Array in [[1, yes], [-1, no]]:             # whichever way the day's luck fell, the other is written down by hand
		if (wid[1] as Dictionary).is_empty():
			_case()
			var b := _score()
			law.note_hearing(0, Hearing.key_of(_of("marta_quillfeather")), int(wid[0]))
			wid[1]["set"] = [b, _score(), "set by the test"]
	_case()
	var b0 := _score()
	law.note_hearing(0, "nobody:0", 1)                 # PLANTED: written down for somebody who is not there
	_gate("HR3", yes.values().all(func(x: Array) -> bool: return float(x[1]) < float(x[0]) - 5.0) and no.values().all(func(x: Array) -> bool: return float(x[1]) > float(x[0]) + 2.0) and _score() == b0,
		"swayed weighs less, surer weighs more; PLANTED: a note for nobody moves nothing", [yes, no])
	_gate("HR4", twice, "one answer a witness, kept by a save, an older save has none")

	# ---- HR5 ----
	_case()
	law.note_hearing(0, Hearing.key_of(Hearing.next(law, 0)), 1)
	var t1 := law.stand_trial(0, false)
	var left := law.hearing(0).size()
	_case()
	var t2 := law.stand_trial(0, true)
	_gate("HR5", (t1.said as Array).size() == 2 and left == 0 and (t2.said as Array).is_empty(), "heard with the verdict, not after a confession; nothing is left of it", [t1.said, t1.verdict, t2.verdict])

	# ---- HR6 ----
	_case()
	var n0 := law.court_witnesses(0).size()
	dl.store.persons[_id("harl_tenpenny")].flags = int(dl.store.persons[_id("harl_tenpenny")].flags) & ~E.P_ALIVE
	var dead := law.court_witnesses(0).size()
	dl.store.persons[_id("harl_tenpenny")].flags = int(dl.store.persons[_id("harl_tenpenny")].flags) | E.P_ALIVE
	_gate("HR6", dead == n0 - 1 and law.court_witnesses(0).size() == n0, "the dead are not called; PLANTED: alive, he is", [n0, dead])

	# ---- HR7 ----
	_case()
	var npc := _id("marta_quillfeather")
	_temper("marta_quillfeather", HONEST, 0)
	var c: Dictionary = Ctx.build(dl.store, npc, pid, dl.dialogue.memory(pid), {})
	var odds := func() -> Dictionary:
		var o := {}
		for verb: String in ["threaten", "bribe", "charm"]:
			o[verb] = snappedf(dl.dialogue.attitude_p(verb, pid, npc, c), 0.001)
		return o
	var book := SkillBook.of(s)
	book.register_slot(0)
	dl.dialogue.skill_book = book                       # what SkHooksPresence does in the walked valley
	var raw: Dictionary = odds.call()
	_learn(book, "polearm", 150)
	var armed: Dictionary = odds.call()
	_learn(book, "roguery", 150)
	var sly: Dictionary = odds.call()
	_gate("HR7", book != null and armed.threaten > raw.threaten + 0.08 and armed.bribe == raw.bribe and sly.bribe > armed.bribe + 0.05 and sly.threaten == armed.threaten and sly.charm == raw.charm,
		"a threat by the best weapon, a bribe by roguery, charm by neither", [raw, armed, sly])
	print("HEARING: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _learn(book: SkillBook, skill: String, level: int) -> void:
	book.state(0)["level"][skill] = level
