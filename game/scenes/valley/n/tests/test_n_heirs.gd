extends SceneTree
## Lane N, the heirs: the rules without a scene (docs/cloud/n/reach/heirs.md).
##   HL1  every people's custom comes from its own data, and both customs are among them; the journey's rule narrows it
##   HL2  the eldest first by age, whatever the order of the book; twins keep it; whoever was named first where naming counts
##   HL3  the share has a floor and a ceiling; the purse is less the tenth
##   HL4  every word of the card is there, and nothing in it is left unfilled
## Planted: N_HEIRS_PLANT=bookish (the order of the book is taken for the custom's): HL2 red
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_heirs.gd

var _bad := 0
var _n := 0


func _ok(id: String, ok: bool, what: String, more := "") -> void:
	_n += 1
	_bad += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "  [" + more + "]" if more != "" else ""])


func _initialize() -> void:
	var seen := {}
	var said := PackedStringArray()
	for id: String in CultureRegistry.order():
		var law: Dictionary = (DataRoot.load_json("cultures/%s.json" % id) as Dictionary)["law"]
		var l := FamilyHeirs.law_of(law["succession_bias"], [])
		seen[l] = true
		said.append("%s %s" % [id, l])
	_ok("HL1", seen.has(FamilyHeirs.ELDEST) and seen.has(FamilyHeirs.NAMED), "each people's custom is its own", ", ".join(said))
	var steppe := {"primogeniture": 0.5, "elective": 2.5}
	_ok("HL1", FamilyHeirs.law_of(steppe, ["primogeniture"]) == FamilyHeirs.ELDEST and FamilyHeirs.law_of({"primogeniture": 2.0, "elective": 1.0}, ["elective"]) == FamilyHeirs.NAMED
		and FamilyHeirs.law_of(steppe, ["primogeniture", "elective"]) == FamilyHeirs.NAMED and FamilyHeirs.law_of({"primogeniture": 1.2, "elective": 1.2}, []) == FamilyHeirs.ELDEST, "the journey's rule of succession narrows it; where both weigh the same the eldest has it")
	var kids := [{"heir_id": "a", "given_name": "A", "born_day": 30}, {"heir_id": "b", "given_name": "B", "born_day": 10}, {"heir_id": "c", "given_name": "C", "born_day": 10}, {"heir_id": "d", "given_name": "D", "born_day": 50}]
	var ids := func(l: Array) -> String: return "".join(PackedStringArray(l.map(func(c: Dictionary) -> String: return String(c["heir_id"]))))
	var plant := OS.get_environment("N_HEIRS_PLANT") == "bookish"
	var eldest: String = "abcd" if plant else ids.call(FamilyHeirs.ordered(kids, FamilyHeirs.ELDEST, "d"))
	var named: String = ids.call(FamilyHeirs.ordered(kids, FamilyHeirs.NAMED, "d"))
	_ok("HL2", eldest == "bcad" and named == "dbca", "the eldest first; twins as in the book; whoever was named first where that counts", "%s, %s" % [eldest, named])
	_ok("HL3", FamilyHeirs.share_of(0) == 10 and FamilyHeirs.share_of(500) == 100 and FamilyHeirs.share_of(99999) == 400 and FamilyHeirs.purse_left(505) == 455, "the share between its floor and its ceiling; the purse less the tenth")
	var open := PackedStringArray()
	for k: String in (FamilyHeirs.sec()["words"] as Dictionary):
		var t := FamilyHeirs.word(k, {"others": "x", "heir": "x", "days": "x", "first": "x", "share": "x", "coin": "x", "child": "x", "a": "x", "b": "x"})
		if t == "" or t.contains("{"):
			open.append(k)
	_ok("HL4", open.is_empty() and FamilyHeirs.only_words([]) != "" and FamilyHeirs.only_words([kids[0], kids[1]]).contains("A and B"), "every word is there and filled", ", ".join(open))
	print("test_n_heirs: %d of %d" % [_n - _bad, _n])
	quit(mini(_bad, 100))
