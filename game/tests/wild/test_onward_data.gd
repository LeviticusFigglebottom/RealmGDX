extends SceneTree
## Cloud Y, the land calls him onward: data/surfacing/onward.json and the pure rules (OnwardThreads, OnwardLog). Headless,
## no world, seconds.
##   OD1  the shipped threads are sound (OnwardThreads.faults): two ways or more on every card, one of them free, every
##        choice leads somewhere, every end is reached, told by somebody and spoken of, no word unfilled, no line twice
##   OD2  planted faults, each caught by name: a dead-end choice, an end nobody reaches, an unfilled word, money taken
##        unasked, a card with one way only, an unknown effect, a need nothing sets
##   OD3  one new thread a day, never two at once, none on the first day; planted: the rule without the day lets two begin
##   OD4  a world tells its own first (when, fits), then every common one, each once, none of another kind of world; worlds
##        differ in which comes first; planted: a fact no world has
##   OD5  left alone, a start and an open thread both end; not a day too soon
##   OD6  a choice he has not earned is not shown, one he cannot pay is shut
##   OD7  the state comes back from a save as it was, whole numbers whole; a broken section is refused; a thread no longer
##        told is let go
##   OD8  every place kind a thread names exists, every boon and encounter kind too
##
## Run: godot --headless --path game --script res://tests/wild/test_onward_data.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_onward_data: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _planted(change: Callable, want: String) -> bool:
	var d: Dictionary = OnwardThreads.doc().duplicate(true)
	change.call(d)
	for f: String in OnwardThreads.faults(d):
		if f.contains(want):
			return true
	print("  not caught: ", want)
	return false


func _run() -> void:
	var d := OnwardThreads.doc()
	var fs := OnwardThreads.faults(d)
	_gate("OD1", not d.is_empty() and fs.is_empty(), "the threads are sound", str(fs.slice(0, 5)))
	var ids: Array = (d["threads"] as Dictionary).keys()
	var a := String(ids[0])
	var caught := [
		_planted(func(x: Dictionary) -> void: x["threads"][a]["start"]["choices"][0]["go"] = "end:nowhere", "goes to no end"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["ends"]["spare"] = x["threads"][a]["ends"].values()[0].duplicate(true), "is never reached"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["node"]["body"] = "Here is {nobody}.", "is never filled"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["node"]["choices"][0]["eff"] = {"money": -9}, "does not ask for"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["node"]["choices"].resize(1), "no choice to make"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["start"]["choices"][0]["eff"] = {"gold": 5}, "unknown effect"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["node"]["choices"][0]["needs"] = {"var": "luck"}, "which nothing sets"),
		_planted(func(x: Dictionary) -> void: x["threads"][a]["node"]["body"] = "It is far. {dir} of here.", "in lower case"),
	]
	_gate("OD2", not caught.has(false), "each planted fault is caught", str(caught))

	var st := OnwardLog.blank()
	st["first_day"] = 100
	var first := OnwardThreads.may_begin(st, 100, 11)
	var second := OnwardThreads.may_begin(st, 101, 11)
	var id1 := OnwardThreads.next_id(st["runs"], 11)
	st["runs"][id1] = {"state": "offer", "day": 101, "vars": {}, "end": "", "end_day": -1}
	st["begin_day"] = 101
	var two := OnwardThreads.may_begin(st, 102, 11)
	st["runs"][id1]["state"] = "done"
	var same_day := OnwardThreads.may_begin(st, 101, 11)
	var next_day := OnwardThreads.may_begin(st, 102, 11)
	st["begin_day"] = -1                                   # planted: nobody wrote down that one began today
	var planted_two := OnwardThreads.may_begin(st, 101, 11)
	_gate("OD3", not first and second and not two and not same_day and next_day and planted_two, "one a day, one at a time, none on the first day",
		str([first, second, two, same_day, next_day, planted_two]))

	# every kind of world: its own threads first, then the common ones, none of another world's, worlds of one kind in their own order
	var common := ids.filter(func(i: Variant) -> bool: return not (d["threads"][i] as Dictionary).has("when"))
	var worlds := {"plain": {}, "war": {"war": 1.0}, "dead": {"dead_walk": 1.0}, "wild": {"wild_world": 0.67}, "outlaws": {"outlaw_world": 1.0}, "trade": {"trade_world": 0.5},
		"dead at war": {"war": 1.0, "dead_walk": 1.0}}
	var said4: Array[String] = []
	var firsts := {}
	for wn: String in worlds:
		var facts: Dictionary = worlds[wn]
		var holds := func(i: String) -> bool: return ((d["threads"][i].get("when", []) as Array) + (d["threads"][i].get("fits", []) as Array)).any(func(f: Variant) -> bool: return facts.has(f))
		var starts := {}
		for sd in range(1, 40):
			var o := OnwardThreads.order(sd, facts)
			starts[o[0]] = true
			var want: Array = ids.filter(func(i: String) -> bool: return i in common or holds.call(i))
			var srt: Array = o.duplicate()
			srt.sort()
			want.sort()
			if str(srt) != str(want) or str(o) != str(OnwardThreads.order(sd, facts)):
				said4.append("%s %d tells %s" % [wn, sd, o])
			if not facts.is_empty() and not holds.call(o[0]):
				said4.append("%s %d begins with a common one" % [wn, sd])
		firsts[wn] = starts.keys()
	var plain_all: bool = (firsts["plain"] as Array).size() == common.size() and common.size() >= 3
	var own_kinds: Array = ["dead", "wild", "outlaws", "trade"].map(func(k: String) -> String: return str(firsts[k]))
	var differ: bool = own_kinds.all(func(x: String) -> bool: return own_kinds.count(x) == 1) and (firsts["dead at war"] as Array).size() == 2
	var alien := _planted(func(x: Dictionary) -> void: x["threads"][a]["when"] = ["rainbow"], "no world has the fact")
	_gate("OD4", said4.is_empty() and plain_all and differ and alien, "a world tells its own threads first, then all the common ones, and none of another kind of world", "%s | %s" % [firsts, said4.slice(0, 3)])

	var ok5 := true
	for id_v: Variant in ids:
		var id := String(id_v)
		var od := int(OnwardThreads.pacing("offer_days", 0))
		var pd := int(OnwardThreads.pacing("open_days", 0))
		var off := {"state": "offer", "day": 10}
		var opn := {"state": "open", "day": 10, "open_day": 11}
		ok5 = ok5 and OnwardThreads.lapse_of(id, off, 10 + od - 1) == "" and OnwardThreads.lapse_of(id, off, 10 + od) != "" \
			and OnwardThreads.lapse_of(id, opn, 11 + pd - 1) == "" and OnwardThreads.lapse_of(id, opn, 11 + pd) != "" \
			and String(OnwardThreads.end_of(id, OnwardThreads.lapse_of(id, off, 10 + od)).get("talk", "")) != ""
	_gate("OD5", ok5, "left alone, a thread ends in its time and is spoken of")

	var c := {"needs": {"var": "x"}}
	_gate("OD6", OnwardThreads.barred(c, {}, 0) == "hidden" and OnwardThreads.barred(c, {"x": 1}, 0) == "" and OnwardThreads.barred({"needs": {"not_var": "x"}}, {"x": 1}, 0) == "hidden"
		and OnwardThreads.barred({"needs": {"money": 5}}, {}, 4) == "money" and OnwardThreads.barred({"needs": {"money": 5}}, {}, 5) == "", "what he has not earned is hidden, what he cannot pay is shut")

	var log := OnwardLog.new()
	var sl := log.slot(0)
	sl["first_day"] = 700001
	sl["home"] = str(0x0300000000000009)
	sl["runs"][a] = {"state": "open", "day": 700002, "open_day": 700002, "end": "", "end_day": -1, "vars": {"read": 1}, "start": [-5123, 881], "spot": [900, -7], "place": {"id": "p", "title": "the stones", "dist": 120, "dir": "north"}}
	var before := log.state_hash()
	var js: Dictionary = JSON.parse_string(JSON.stringify(log.to_dict(0)))
	js["runs"]["a_thread_long_gone"] = {"state": "open"}
	var log2 := OnwardLog.new()
	var r := log2.from_dict(0, js)
	var bad := log2.from_dict(1, {"schema_version": 99, "runs": {}})
	_gate("OD7", bool(r["ok"]) and log2.state_hash() == before and not bool(bad["ok"]) and (log.to_dict(3)).is_empty(), "the state comes back from a save as it was", str(r))

	var wp := WildPlaces.load_json(WildPlaces.DATA_REL)
	var kinds: Dictionary = WildEncounterDirector.doc()["kinds"]
	var miss: Array[String] = []
	for id_v: Variant in ids:
		var t: Dictionary = d["threads"][id_v]
		for k: Variant in t["place"]:
			if not (wp["templates"] as Dictionary).has(k):
				miss.append(String(k))
		var effs: Array = []
		for e: Variant in (t["ends"] as Dictionary).values():
			effs.append((e as Dictionary).get("eff", {}))
			for ch: Dictionary in (e as Dictionary)["later"]["choices"]:
				effs.append(ch.get("eff", {}))
		for ef: Dictionary in effs:
			if ef.has("boon") and not (wp["boons"] as Dictionary).has(ef["boon"]["id"]):
				miss.append(String(ef["boon"]["id"]))
			if ef.has("foe") and not kinds.has(ef["foe"]["kind"]):
				miss.append(String(ef["foe"]["kind"]))
	for at: Variant in d["later_spots"]:
		if not StoryEngine.anchors().has(at):
			miss.append(String(at))
	_gate("OD8", miss.is_empty(), "every place kind, boon, danger and spot named exists", str(miss))
