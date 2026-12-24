extends SceneTree
## HamletPeople name rules (headless): a rule may be a list of [text, weight] or a single string
## (docs/CULTURES.md "Grammar": `rules{symbol: [[text, weight, gloss?], ...]}`, or a single string).
##   N1  single-string rules expand: wellfolk `family` (-> <nisba>), goblin_warren and imperial `given_f`
##       give real names, not "", for 40 entities each
##   N2  a single-string terminal (imperial `cognomen_rufus`) gives its own text
##   N3  same seed and entity give the same name twice (deterministic); two entities differ somewhere
##   N4  list-only cultures (hearthfolk given_m / family) still give names in bounds
##   N5  a household of each of the ten peoples has its names in that people's form, children after their father
##       (PeopleNames.christen); the check bites: "given family" is not that form
##   N6  a journey begun before the forms keeps its people's names (PeopleNames.own_forms)
##   N7  the mark that keeps a particle small ("~ter") is never in a name, and the particle stays small;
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
	const WORD := "[A-Z][\\w'-]+"
	const FORM := {
		"hearthfolk": ["^W W$", "^W W$"], "fenfolk": ["^W ((van|ter|van der|van den) )?W$", "^W ((van|ter|van der|van den) )?W$"], "hedgefolk": ["^W W$", "^W W$"], "forgefolk": ["^W W$", "^W W$"],
		"fjordfolk": ["^W Wson$", "^W Wdotter$"], "wellfolk": ["^W sa W W$", "^W sa W W$"], "canopy_kin": ["^W of W$", "^W of W$"],
		"imperial": ["^W W W$", "^W (Maior|Minor|Tertia|Quarta|Quinta)$"], "clanfolk": ["^W mac W$", "^W nic W$"], "steppe_riders": ["^W of the W( W)*$", "^W of the W( W)*$"]}
	for folk: String in FORM:
		var re: Array = (FORM[folk] as Array).map(func(f: String) -> RegEx: return RegEx.create_from_string(f.replace("W", WORD)))
		var bad: Array = []
		var plain := 0
		var after := 0
		var kids := 0
		var sample: Array = []
		for hi in 12:
			var hh := {"id": "h%d" % hi, "family": HamletPeople.generate(folk, "family", 5, 900 + hi)}
			var people: Array = []
			for mi in 4:
				var sex := "m" if mi % 2 == 0 else "f"
				people.append({"id": "p%d" % mi, "household": hh["id"], "sex": sex, "age": 40 if mi < 2 else 9, "age_band": "adult" if mi < 2 else "child", "role": "smith" if mi == 0 else "commoner", "person": 0,
					"name": "%s %s" % [HamletPeople.generate(folk, "given_f" if sex == "f" else "given_m", 5, hi * 8 + mi), hh["family"]]})
			for r: Dictionary in people:
				plain += int((re[0 if r["sex"] == "m" else 1] as RegEx).search(String(r["name"])) != null)
			PeopleNames.christen(people, [hh], folk, 5, func(n: int) -> int: return hi * 100000 + n)
			var father := String(people[0]["name"]).get_slice(" ", 0)
			for r: Dictionary in people:
				if (re[0 if r["sex"] == "m" else 1] as RegEx).search(String(r["name"])) == null:
					bad.append(r["name"])
				if r["age_band"] == "child":
					kids += 1
					after += int(String(r["name"]).contains(" " + father) or String(r["name"]).contains("mac " + father) or String(r["name"]).contains("nic " + father))
			if hi == 0:
				sample = people.map(func(r: Dictionary) -> String: return r["name"])
		print("     %s: %s" % [folk, ", ".join(sample)])
		_ok(bad.is_empty(), "N5 %s: not in their form: %s" % [folk, bad])
		if folk in ["fjordfolk", "wellfolk", "clanfolk"]:
			_ok(after == kids, "N5 %s: %d of %d children named after their father" % [folk, after, kids])
		if not folk in ["hearthfolk", "fenfolk", "hedgefolk", "forgefolk"]:
			_ok(plain == 0, "N5 the check bites: %s 'given family' passes for their form %d times" % [folk, plain])
	# A journey from before keeps the names its people had.
	var one := {"id": "p", "household": "h", "sex": "m", "age": 40, "age_band": "adult", "role": "smith", "person": 0, "name": "Leif Ketvar"}
	PeopleNames.own_forms = false
	PeopleNames.christen([one], [{"id": "h", "family": "Ketvar"}], "fjordfolk", 5, func(n: int) -> int: return n)
	_ok(one["name"] == "Leif Ketvar", "N6 an old journey's people keep their names: %s" % one["name"])
	PeopleNames.own_forms = true
	PeopleNames.christen([one], [{"id": "h", "family": "Ketvar"}], "fjordfolk", 5, func(n: int) -> int: return n)
	_ok(one["name"] != "Leif Ketvar", "N6 and a new one's do not: %s" % one["name"])
	var marked := 0
	var small := 0
	for e in 60:
		var n := HamletPeople.generate("fenfolk", "family", 3, e)
		marked += int(n.contains("~"))
		small += int(n.contains("van ") or n.contains("ter "))
	_ok(marked == 0, "N7 fenfolk.family: %d of 60 show the ~ mark" % marked)
	_ok(small > 0, "N7 no fenfolk family with a particle in 60: the check above saw nothing")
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
	_ok(peoples == 11 and with_mark >= 40, "N7 %d peoples, %d of %d rules carry the mark: nothing to see" % [peoples, with_mark, rules_seen])
	_ok(bad_names.is_empty(), "N7 %d names show the mark: %s" % [bad_names.size(), ", ".join(PackedStringArray(bad_names.slice(0, 5)))])
	_ok(HamletPeople.plain_name("Klaamer ~ter Zwanmere") == "Klaamer ter Zwanmere" and HamletPeople.plain_name("~The Vale ~Of Dun") == "the Vale of Dun"
		and HamletPeople.plain_name("Ann~a ~") == "Ann~a ~", "N7 a kept name is read clean, somebody's own sign stays")
	var ps := PersonStore.new()
	var pid: int = ps.add_person({"name": "Klaamer ~ter Zwanmere", "first": "Klaamer"})
	var ps2 := PersonStore.new()
	ps2.load_snapshot(ps.snapshot())
	_ok(ps.display_name(pid).contains("~") and ps2.display_name(pid) == "Klaamer ter Zwanmere", "N7 out of an older save: '%s'" % ps2.display_name(pid))
	print("peoples %d, rules %d, with the mark %d" % [peoples, rules_seen, with_mark])
	print("test_hamlet_people_names: %d/%d" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
