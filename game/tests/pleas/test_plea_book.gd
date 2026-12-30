extends SceneTree
## Cloud MQ, what people ask of him: the rules and the data (PleaBook), without a world (docs/cloud/mq/GENERATED.md).
##   PB1  the data is sound in every theme: each kind and variant has two ways or more that end it differently, each says its
##        price, each end leaves a mark and has somebody speak of it a week later; PLANTED: an end nobody speaks of is seen
##   PB2  no word is left unfilled: every card, way, goal, end and week-later word of every kind and variant; nor too long
##   PB3  the same quest gives the same people and places; another seed another
##   PB4  a way he cannot pay is shut and says so; one that wants the other side heard is shut until then
##   PB5  the word a week later: not before, not after its weeks, by the end he chose
##   PB6  the book through JSON is the book; a scene no longer known is let go; a bad one is refused
##   PB7  the board offers what can be ended here and nothing else; PLANTED: as before, it offers a siege
##   PB8  what he left: who ended it and how, read off the quest; one word a day, none on the first evening, none stale, none about
##        what he never saw or did himself; called in the street only from the day after; PLANTED: silence
##   PB9  every wish of the people's that a living person can stop has a scene (WishPleas); PLANTED: one without is named
##   godot --headless --path game --script res://tests/pleas/test_plea_book.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _q(kind: String, n := 7) -> Dictionary:
	return {"quest_id": "q_%d" % n, "situation_kind": kind, "settlement_id": 77, "surfaces": {"title": "A Title"}}


func _run(kind: String, variant := "", sd := 11, n := 7) -> Dictionary:
	var b := PleaBook.new()
	if kind.begins_with(WishPleas.QID):          # a townsman's own stopped wish: who stands in the way is given, not drawn
		var q := _q("ambition_blocked", n)
		q["scene"] = kind
		return b.begin(0, q, {"seed": sd, "day": 3, "names": {"a": "Old Wendel Marsh", "b": "Ser Aldric"}, "firsts": {"a": "Wendel", "b": "Aldric"}, "ids": {"a": 5, "b": 9}, "keys": {"a": "wendel_marsh", "b": variant},
			"variant": variant, "wish": kind.trim_prefix(WishPleas.QID), "third": "Marta", "place": "Belorgard", "urgency": 0.0})
	var sub := 1 if kind == "threat_wolves" else 0
	var k := "threat" if sub == 1 else kind
	for i in 200:
		var r := b.begin(0, _q(k, n + i), {"seed": sd, "day": 3, "subkind": sub, "names": {"giver": "Hobb", "s0": "Alden", "s1": "Wynn"}, "ids": {}, "origin": "Fenarfell", "good": "grain",
			"item": "a tin ring", "place": "Belorgard", "urgency": 0.5})
		if variant == "" or String(r["variant"]) == variant:
			return r
	return {}


func _initialize() -> void:
	for th: String in ["fantasy", "prehistoric"]:
		ThemeData.set_active(th)
		DataPacks.set_active_theme(th)
		_theme(th)
	ThemeData.set_active("fantasy")
	DataPacks.set_active_theme("fantasy")
	_rules()
	print("PLEA BOOK: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


func _theme(th: String) -> void:
	var d := PleaBook.data()
	var errs := PleaBook.validate(d, StoryEngine.anchors())
	var bad: Dictionary = d.duplicate(true)
	bad["kinds"]["debt"]["ends"]["paid"].erase("after")
	_ok("PB1", errs.is_empty() and not PleaBook.validate(bad, StoryEngine.anchors()).is_empty(), th + ": the data is sound, and a planted fault is seen", errs)
	var idle: Dictionary = d.duplicate(true)
	idle["kinds"]["lost_item"]["causes"]["brother"]["goal"][2]["why"] = "Something is gone that {g} was keeping for a brother."
	_ok("PB1", PleaBook.validate(idle, StoryEngine.anchors()).size() == 1, th + ": PLANTED: a goal that is no deed is seen", PleaBook.validate(idle, StoryEngine.anchors()))
	var faults: Array = []
	var all: Array = []
	var n := 0
	for k: String in d["kinds"]:
		for vr: String in (d["kinds"][k] as Dictionary).get("variants", [""]):
			var r := _run(k, vr)
			if r.is_empty():
				faults.append("%s/%s never drawn" % [k, vr])
				continue
			r["state"] = "asked"
			var words: Array = [PleaBook.word("pin", {"who": "Alden", "title": "A Title"})]
			var marks := {"": true}
			for w: Dictionary in d["kinds"][k]["ways"]:
				for m: String in (w.get("if", []) as Array) + (w.get("marks", []) as Array):
					marks[m] = true
			for m: String in marks:
				r["marks"] = [m] if m != "" else []
				for role: String in r["people"]:
					words.append(PleaBook.says(r, role))
				var g := PleaBook.goal(r)
				if g.is_empty():
					faults.append("%s/%s: nowhere to go with %s" % [k, vr, m])
				else:
					words.append(PleaBook.word("objective", {"who": "Alden", "where": "the green", "why": PleaBook.fill(r, g["why"])}))
			for w: Dictionary in d["kinds"][k]["ways"]:
				if String(w.get("variant", vr)) != vr:
					continue
				words.append_array([PleaBook.fill(r, w["label"]), PleaBook.fill(r, w["hint"]), PleaBook.fill(r, w["text"]), PleaBook.fill(r, w.get("locked", ""))])
				var e := String((w.get("fight", {}) as Dictionary).get("won", w.get("end", "")))
				if e == "":
					continue
				for sd in [1, 2, 3, 4, 5, 6]:
					var c: Dictionary = r.duplicate(true)
					c["marks"] = w.get("marks", []) + ["bought"]
					PleaBook.close(c, e, 10, sd)
					var a := PleaBook.after(c, 17)
					words.append_array([c["sum"], a.get("body", "")])
					if String(a.get("body", "")) == "":
						faults.append("%s/%s %s: nothing a week later" % [k, vr, e])
					for aw: Dictionary in a.get("ways", []):
						words.append_array([PleaBook.fill(c, aw["label"]), PleaBook.fill(c, aw["hint"]), PleaBook.fill(c, aw["text"])])
			if (d["kinds"][k]["ends"] as Dictionary).has("other"):
				var o: Dictionary = r.duplicate(true)
				PleaBook.close(o, "other", 10, 1)
				words.append_array([o["sum"], PleaBook.after(o, 17)["body"]])
			all.append_array(words)
			for w: String in words:
				n += 1
				if w.contains("{") or w.contains("}") or w.length() > 330:
					faults.append("%s/%s: %s" % [k, vr, w])
	for k: String in d["left"]:
		for how: String in d["left"][k]:
			var pair: Array = d["left"][k][how]
			for one: String in pair:
				var r2 := args_all()
				var t := one.format(r2)
				all.append(t)
				n += 1
				if t.contains("{") or t.length() > 200 or (one == String(pair[1]) and ("Wilmot: " + t).length() > 58):
					faults.append("left %s/%s: %s" % [k, how, t])
	if th != "fantasy":                      # its own words: nobody there has a loom, a mill, a wagon or a reeve
		for w: String in ["loom", " mill ", "wagon", "copper", "reeve", "ledger", "smith", "axle", "sheep", "pedlar", "watch,", "chest", "calf", "geese", "Item", " bell", "captain", "harvest", "barley", "barn", "purse", "wage", "sergeant", "Flagon", "temple"]:
			for t: String in all:
				if t.contains(w):
					faults.append("%s: '%s' in %s" % [th, w, t])
	_ok("PB2", faults.is_empty() and n > 200, "%s: %d sentences whole" % [th, n], faults)


static func args_all() -> Dictionary:
	var r := {"By": "The town watch", "by": "the town watch", "item": "a keepsake", "Item": "A keepsake", "place": "Fenarfell"}
	for k: String in ["a", "b", "k", "x", "g", "w", "s"]:
		r[k] = "Aldwin"
	return r


func _left() -> void:
	var b := PleaBook.new()
	b.left_of(0)["first_day"] = 5
	var mo := _q("shortage", 1)
	mo.merge({"state": "moot", "settlement_name": "Fenarfell", "moot_cause": "The town watch resolved the trouble in Fenarfell on their own."})
	var fa := _q("shortage", 2)
	fa.merge({"state": "failed", "settlement_name": "Ostmark", "subject_ids": []})
	var his := _q("shortage", 3)
	his.merge({"state": "resolved", "settlement_name": "Home", "player_linked": true, "subject_ids": []})
	b.look_back(0, mo, 5)                                    # he never saw it
	var unseen := b.left_word(0, 6).is_empty()
	for q: Dictionary in [mo, fa, his]:
		b.saw(0, String(q["quest_id"]))
		b.look_back(0, q, 5)
	var evening := b.left_word(0, 5).is_empty()
	var one := b.left_word(0, 6)
	b.left_told(0, 6)
	var twice := b.left_word(0, 6).is_empty()
	var two := b.left_word(0, 7)
	b.saw(0, "q_9")
	var late := _q("shortage", 9)
	late.merge({"state": "moot", "settlement_name": "X", "subject_ids": []})
	b.left_told(0, 7)
	b.look_back(0, late, 8)
	var called := [b.left_word(0, 8, true).is_empty(), b.left_word(0, 9, true).is_empty()]
	PleaBook.planted_silent = true
	var silent := b.left_word(0, 9).is_empty()
	PleaBook.planted_silent = false
	var back := PleaBook.new()
	back.from_dict(0, JSON.parse_string(JSON.stringify(b.to_dict(0))))
	var same := JSON.stringify(back.to_dict(0)) == JSON.stringify(b.to_dict(0))
	var stale := b.left_word(0, 20).is_empty()
	_ok("PB8", unseen and evening and String(one["text"]).contains("The town watch") and twice and String(two["text"]).contains("Ostmark") and called == [true, false] and silent and same and stale
		and (b.left_of(0)["seen"] as Dictionary).is_empty(), "how what he left ended", [unseen, evening, one, twice, two, called, silent, same, stale])


## The wishes somebody can stand in the way of, by the people's own rules, that have no scene in `kinds`.
static func unstaged(kinds: Dictionary) -> Array:
	var c := PeopleAmbitions.cfg()
	var of_others := {}
	for k: String in c["cast"]:
		for w: Array in c["cast"][k]:
			if w.size() > 1:
				of_others[w[0]] = true
	return (c["templates"] as Dictionary).keys().filter(func(t: String) -> bool:
		var drive := String(c["templates"][t]["drive"])
		return (drive == "gifts" or (drive in ["coin", "post", "heart"] and of_others.has(t))) and not kinds.has(WishPleas.scene_of(t)))


func _rules() -> void:
	_left()
	var kinds: Dictionary = (PleaBook.data()["kinds"] as Dictionary).duplicate()
	var none := unstaged(kinds)
	kinds.erase("wish_far_field")
	_ok("PB9", none.is_empty() and unstaged(kinds) == ["far_field"], "every wish that can be stopped has a scene", [none, unstaged(kinds)])
	var a := _run("missing_person", "", 11, 40)
	var b := _run("missing_person", "", 11, 40)
	var others := {}
	for sd in range(12, 24):
		others[JSON.stringify(_run("missing_person", "", sd, 40)["people"])] = true
	_ok("PB3", JSON.stringify(a) == JSON.stringify(b) and others.size() > 2, "one quest, one cast; another seed another", [a["people"], a["variant"], others.size()])

	var r := _run("debt")
	r["state"] = "asked"
	var poor := PleaBook.ways(r, "b", 0)
	var rich := PleaBook.ways(r, "b", 500)
	PleaBook.mark(r, "heard")
	var heard := PleaBook.ways(r, "b", 500)
	_ok("PB4", not bool(poor[0]["enabled"]) and String(poor[0]["hint"]).contains("not that much") and bool(rich[0]["enabled"]) and not bool(rich[1]["enabled"]) and String(rich[1]["hint"]).contains("Hear")
		and bool(heard[1]["enabled"]), "shut ways say why", [poor, rich[1], heard[1]])

	PleaBook.close(r, "paid", 10, 11)
	var early := PleaBook.after(r, 16)
	var due := PleaBook.after(r, 17)
	var late := PleaBook.after(r, 32)
	r["state"] = "said"
	_ok("PB5", early.is_empty() and String(due.get("body", "")).contains("4 coppers") and int(due["give"]) == 4 and late.is_empty() and PleaBook.after(r, 18).is_empty(), "a week later, once", due)

	var bk := PleaBook.new()
	bk.begin(0, _q("feud", 3), {"seed": 1, "day": 2, "names": {"giver": "Hobb", "s0": "Alden", "s1": "Wynn"}, "ids": {"s0": 4503599627370497123}, "place": "Belorgard"})
	bk.runs(0)["q_3"]["people"]["a"]["cm"] = [1234, -567]
	bk.runs(0)["q_3"]["place"] = 4503599627370497123
	var was := JSON.stringify(bk.to_dict(0))
	var b2 := PleaBook.new()
	var got := b2.from_dict(0, JSON.parse_string(was))
	var gone: Dictionary = JSON.parse_string(was)
	gone["runs"]["q_3"]["scene"] = "no such scene"
	var b3 := PleaBook.new()
	b3.from_dict(0, gone)
	_ok("PB6", bool(got["ok"]) and JSON.stringify(b2.to_dict(0)) == was and int(b2.run_of(0, "q_3")["place"]) == 4503599627370497123 and b3.runs(0).is_empty()
		and not bool(b3.from_dict(0, {"schema_version": 9}).get("ok", true)), "through JSON and back", [was.left(200), got])

	var mine := [PleaBook.offered(_q("debt"), 77), PleaBook.offered(_q("debt"), 78), PleaBook.offered(_q("siege"), 77), PleaBook.offered(_q("shortage"), 78)]
	PleaBook.planted_nobody = true
	var before := PleaBook.offered(_q("siege"), 77)
	PleaBook.planted_nobody = false
	_ok("PB7", mine == [true, false, false, true] and before, "the board offers what can be ended", [mine, before])
