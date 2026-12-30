extends "res://tests/stories/test_story_marks.gd"
## Cloud MQ: what the townspeople's own wishes leave to be seen (data/pleas/pleas.json "mark_at", each end's "mark", "own_marks") stands
## on open ground in the town as it is built, is named by the HUD and read with the key. New Journey by its buttons; the ends are put
## into the book by code.
##   WM1  no thing stands in a wall, a stall or a tree, on a slope, on a meeting place, or on another thing's place (the great lines' too)
##   WM2  every end of every wish, and what they came by of themselves: the HUD names it to a man who stands before it, E opens its words
##   WM3  F5 and F9: it stands there still; a book that lets old runs go keeps the one that left something
##   WM4  planted: with no wishes nothing of theirs stands there
##   WM5  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pleas/test_wish_marks.gd [-- find]   (exit = failures)
##   find: prints for each a place that is sound ("OFF {...}")

const A := preload("res://people/people_ambitions.gd")


func _run() -> void:
	p = SP.new(self, "wishmarks")
	if not await p.boot(11):
		_gate("WM0", false, "New Journey reaches the valley")
		quit(1)
		return
	await p.idle(2.0)
	var find := "find" in OS.get_cmdline_user_args()
	var vs: ValleyStories = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	var d := PleaBook.data()
	var where := {}                                          # name -> the row with at and off
	var widest := {}
	for k: String in d["kinds"]:
		if (d["kinds"][k] as Dictionary).has("mark_at"):
			where[k.trim_prefix(WishPleas.QID)] = d["kinds"][k]["mark_at"]
			for e: String in d["kinds"][k]["ends"]:
				var pr := String(d["kinds"][k]["ends"][e]["mark"]["prop"])
				if AiVoxelModels.size_m(pr).x >= AiVoxelModels.size_m(String(widest.get(k.trim_prefix(WishPleas.QID), pr))).x:
					widest[k.trim_prefix(WishPleas.QID)] = pr
	for t: String in d["own_marks"]:
		where[t] = d["own_marks"][t]
		widest[t] = String(d["own_marks"][t]["prop"])
	var lines: Array = []                                    # where the great lines' marks can stand
	for lid: String in StoryEngine.line_ids():
		for en: String in (StoryEngine.line(lid)["endings"] as Dictionary):
			var m: Dictionary = (StoryEngine.line(lid)["endings"][en] as Dictionary).get("mark", {})
			if not m.is_empty():
				lines.append(_at(m))
	var bad: Array = []
	var off := {}
	for t: String in where:
		var a := ValleyStories.anchor_pos(String(where[t]["at"]))
		LJ.stand(p.v, Vector3(a.x, p.v.world.landscape.ground_y_at(a.x, a.z), a.z))
		await p.idle(0.6)
		var others: Array = lines + where.keys().filter(func(o: String) -> bool: return o != t and (not find or off.has(o))).map(func(o: String) -> Vector3: return _at(where[o]))
		if find:
			for r: float in [2.8, 3.2, 3.7, 4.3, 5.0, 6.0, 7.0, 8.0]:
				for i in 24:
					var at := a + Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * r
					if not off.has(t) and _fault(at, String(widest[t]), others) == "":
						where[t]["off"] = [snappedf(at.x - a.x, 0.1), snappedf(at.z - a.z, 0.1)]
						off[t] = where[t]["off"]
		var why := _fault(_at(where[t]), String(widest[t]), others)
		if why != "":
			bad.append("%s %s: %s" % [t, where[t], why])
	if find:
		print("OFF " + JSON.stringify(off))
	_gate("WM1", where.size() == 10 and bad.is_empty(), "%d places, all on open ground" % where.size(), bad)
	# WM2
	var unseen: Array = []
	var n := 0
	for t: String in where:
		var ends: Array = (d["kinds"][WishPleas.QID + t]["ends"] as Dictionary).keys() if (d["kinds"] as Dictionary).has(WishPleas.QID + t) else ["own"]
		for e: String in ends:
			n += 1
			if e == "own":
				_got(t)
			else:
				_ended(t, e)
			var line := "%s%s" % [WishPleas.QID + ("own_" if e == "own" else ""), t]
			var mine: Dictionary = vs._mark_of(p.v, line)
			if mine.is_empty():
				unseen.append("%s.%s: nothing there" % [t, e])
				continue
			var pr := ""
			for _wait in 5:
				pr = await _before(mine["pos"], ValleyStories.anchor_pos(String(where[t]["at"])))
				if pr.contains(String(mine["prompt"])):
					break
				await p.idle(4.0)
			var read := ""
			if pr.contains(String(mine["prompt"])):
				await p.key(KEY_E)
				await p.frames(6)
				read = p.card_line()
				await p.press_card("close")
				await p.close_all()
			if not read.contains(String(mine["title"])) or str(mine).contains("{a}") or str(mine).contains("{b}") or str(mine).contains("{you}"):
				unseen.append("%s.%s: HUD '%s' card '%s' row %s" % [t, e, pr, read.left(120), mine])
	_gate("WM2", n == 24 and unseen.is_empty(), "%d things, each named by the HUD and read with E" % n, unseen)
	# WM3
	var was := _rows(vs)
	var b := PleaBook.of(p.v.session)
	for i in 20:
		b.runs(p.v.local_slot)["old_%d" % i] = {"qid": "old_%d" % i, "state": "said", "day": 9000 + i, "end": "", "end_day": -1}
	b._trim(p.v.local_slot)
	var kept := _rows(vs)
	for i in 20:
		b.runs(p.v.local_slot).erase("old_%d" % i)
	var s1: Dictionary = p.v.action_quick_save(true)
	b.runs(p.v.local_slot).clear()
	var gone := _rows(vs)
	var s2: Dictionary = p.v.action_quick_load(true)
	await p.idle(1.0)
	vs = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	var now := _rows(vs)
	_gate("WM3", was.size() == 10 and kept == was and gone != was and now == was and bool(s1.get("ok", false)) and bool(s2.get("ok", false)), "saved and loaded, and through a full book, all of it stands", [was, kept, now, s1.get("error", ""), s2.get("error", "")])
	WishPleas.planted_none = true
	_gate("WM4", _rows(vs).is_empty(), "planted: without the wishes there is nothing", _rows(vs))
	WishPleas.planted_none = false
	_gate("WM5", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	print("WISH MARKS: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(fails)


func _at(m: Dictionary) -> Vector3:
	var a := ValleyStories.anchor_pos(String(m["at"]))
	return Vector3(a.x + float(m["off"][0]), 0.0, a.z + float(m["off"][1]))


func _rows(vs: ValleyStories) -> Array:
	var out: Array = vs.marks(p.v).filter(func(m: Dictionary) -> bool: return String(m["line"]).begins_with(WishPleas.QID)).map(func(m: Dictionary) -> String: return "%s:%s" % [m["line"], m["ending"]])
	out.sort()
	return out


## The run of wish `t` as it stands after its end `e`.
func _ended(t: String, e: String) -> void:
	var st: Object = p.v.session.deeds.ensure()
	var b := PleaBook.of(p.v.session)
	var a := int(st.person_by_key(&"wendel_marsh"))
	var c := int(st.person_by_key(&"ser_aldric"))
	var qid := "%s9%d_%d" % [WishPleas.QID, PleaBook.data()["kinds"].keys().find(WishPleas.QID + t), 1]
	b.runs(p.v.local_slot).erase(qid)
	var run := b.begin(p.v.local_slot, {"quest_id": qid, "scene": WishPleas.QID + t, "quest_kind": "wish", "situation_kind": "ambition_blocked", "settlement_id": 1, "surfaces": {"title": "A wish"}},
		{"seed": 1, "day": 10, "names": {"a": st.display_name(a), "b": st.display_name(c)}, "firsts": {"a": st.first_name(a), "b": st.first_name(c)}, "ids": {"a": a, "b": c},
		"keys": {"a": "wendel_marsh", "b": "ser_aldric"}, "variant": "ser_aldric", "wish": t, "third": "Marta", "urgency": 0.0})
	PleaBook.close(run, e, 10, 1)
	run["state"] = "said"


func _got(t: String) -> void:
	var st: Object = p.v.session.deeds.ensure()
	var id := int(st.person_by_key(StringName({"kind_mule": "harl_tenpenny", "wide_loom": "vela_loom", "second_wagon": "tessa_road"}[t])))
	var row: Dictionary = st.persons[id]["ambitions"][0]
	row["done"] = (row.get("done", []) as Array) + [int(A.cfg()["templates"][t]["n"])]
	st._touch("persons", id)
