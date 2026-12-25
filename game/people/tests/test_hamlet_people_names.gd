extends SceneTree
## HamletPeople name rules (headless): a rule may be a list of [text, weight] or a single string
## (docs/CULTURES.md "Grammar": `rules{symbol: [[text, weight, gloss?], ...]}`, or a single string).
##   N1  single-string rules expand: wellfolk `family` (-> <nisba>), goblin_warren and imperial `given_f`
##       give real names, not "", for 40 entities each
##   N2  a single-string terminal (imperial `cognomen_rufus`) gives its own text
##   N3  same seed and entity give the same name twice (deterministic); two entities differ somewhere
##   N4  list-only cultures (hearthfolk given_m / family) still give names in bounds
##   N5  the mark that keeps a particle small ("~ter") is never in a name, and the particle stays small;
##       all eleven peoples, every rule a name is built from; a name kept by an older save is read clean
##   godot --headless --path game --script res://people/tests/test_hamlet_people_names.gd

var _fails := 0
var _checks := 0


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	for pair: Array in [["wellfolk", "family"], ["goblin_warren", "given_f"], ["imperial", "given_f"]]:
		var empty := 0
		for e in 40:
			if HamletPeople.generate(pair[0], pair[1], 11, 1000 + e) == "":
				empty += 1
		_ok(empty == 0, "N1 %s.%s: %d of 40 empty" % [pair[0], pair[1], empty])
	var ruf := HamletPeople.generate("imperial", "cognomen_rufus", 11, 7)
	_ok(ruf == "Rufus", "N2 imperial cognomen_rufus = '%s'" % ruf)
	var a := HamletPeople.generate("wellfolk", "family", 5, 42)
	var b := HamletPeople.generate("wellfolk", "family", 5, 42)
	_ok(a == b, "N3 same draw twice: '%s' vs '%s'" % [a, b])
	var seen := {}
	for e in 20:
		seen[HamletPeople.generate("wellfolk", "family", 5, e)] = true
	_ok(seen.size() > 1, "N3 twenty wellfolk families are all '%s'" % a)
	for rule: String in ["given_m", "family"]:
		var bad := 0
		for e in 40:
			var n := HamletPeople.generate("hearthfolk", rule, 3, e)
			if n.length() < 3 or n.length() > 13:
				bad += 1
		_ok(bad == 0, "N4 hearthfolk.%s: %d of 40 out of bounds" % [rule, bad])
	var marked := 0
	var small := 0
	for e in 60:
		var n := HamletPeople.generate("fenfolk", "family", 3, e)
		marked += int(n.contains("~"))
		small += int(n.contains("van ") or n.contains("ter "))
	_ok(marked == 0, "N5 fenfolk.family: %d of 60 show the ~ mark" % marked)
	_ok(small > 0, "N5 no fenfolk family with a particle in 60: the check above saw nothing")
	var rules_seen := 0
	var with_mark := 0
	var bad_names: Array = []
	var peoples := 0
	for f: String in DirAccess.get_files_at(HamletPeople.D.root().path_join(DataPacks.theme_rel("cultures"))):
		if not f.ends_with(".json") or f.begins_with("_"):
			continue
		peoples += 1
		var cul := f.get_basename()
		var rules: Dictionary = HamletPeople._rules(cul).get("rules", {})
		for rule: String in rules:
			rules_seen += 1
			with_mark += int(JSON.stringify(rules[rule]).contains("~"))
			for e in 6:
				var n := HamletPeople.generate(cul, rule, 5, e) + "|" + SettlementPeople._name(cul, rule, 5, e)
				if n.contains("~"):
					bad_names.append("%s.%s %s" % [cul, rule, n])
	_ok(peoples == 11 and with_mark >= 40, "N5 %d peoples, %d of %d rules carry the mark: nothing to see" % [peoples, with_mark, rules_seen])
	_ok(bad_names.is_empty(), "N5 %d names show the mark: %s" % [bad_names.size(), ", ".join(PackedStringArray(bad_names.slice(0, 5)))])
	_ok(HamletPeople.plain_name("Klaamer ~ter Zwanmere") == "Klaamer ter Zwanmere" and HamletPeople.plain_name("~The Vale ~Of Dun") == "the Vale of Dun"
		and HamletPeople.plain_name("Ann~a ~") == "Ann~a ~", "N5 a kept name is read clean, somebody's own sign stays")
	var ps := PersonStore.new()
	var pid: int = ps.add_person({"name": "Klaamer ~ter Zwanmere", "first": "Klaamer"})
	var ps2 := PersonStore.new()
	ps2.load_snapshot(ps.snapshot())
	_ok(ps.display_name(pid).contains("~") and ps2.display_name(pid) == "Klaamer ter Zwanmere", "N5 out of an older save: '%s'" % ps2.display_name(pid))
	print("peoples %d, rules %d, with the mark %d" % [peoples, rules_seen, with_mark])
	print("test_hamlet_people_names: %d/%d" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
