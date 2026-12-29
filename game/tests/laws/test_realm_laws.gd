extends SceneTree
## Cloud U laws (docs/cloud/u/LAWS.md): the laws of a realm, pure (RealmLaws; seconds, no Chronicle).
##   COUNT    four to six laws, three or four of them custom, one or two the ruler's own; none twice, none that exclude each other
##   STABLE   the same seed, realm and ruler always read the same; another seed or realm does not
##   PEOPLE   the peoples differ: which laws, and what each is called; what a people will not have is never its custom
##   RULER    the greedy one tolls, the pious one tithes; a new ruler changes one or two laws, never the customs
##   WHY      the reason names the lean of this ruler; without a lean, or against it, the old custom's story
##   MOTIVE   (V155) across ten seeds a greedy and a pious ruler give different reasons for the same act, for every law and
##            every decree of the household, each naming the lean; a ruler who leans nowhere gives none
##   WORDS    every law has a name in every people, a sentence with every number in it, a reason for every lean that
##            can speak for it, folk it pleases and galls; no em dash; names are not shared by two laws of a people
##   THEME    another theme's words replace these and nothing else
##   PLANTED  each check above fails on a planted fault
##   godot --headless --path game --script res://tests/laws/test_realm_laws.gd

const PEOPLES := ["hearthfolk", "imperial", "fjordfolk", "clanfolk", "fenfolk", "steppe_riders", "wellfolk", "canopy_kin", "hedgefolk", "forgefolk"]
const GOVS := ["monarchy", "council", "theocracy", "free_city", "chiefdom"]
const FIXTURE := "user://laws_theme_fixture"

var _checks := 0
var _fails := 0


func _init() -> void:
	print("== the laws of a realm ==")
	_count()
	_stable()
	_people()
	_ruler()
	_why()
	_motive()
	_words()
	_theme()
	print("realm_laws: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _ok(gate: String, what: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, what, ("  (" + detail + ")") if detail != "" else ""])


static func _realm(id: int, culture: String, traits: Array, gov := "monarchy", ruler_id := 77) -> Dictionary:
	return {"id": id, "name": "Testmark", "government": gov, "culture": culture, "ruler_id": ruler_id, "ruler": "Aldith of Testmark", "traits": traits}


static func _traits(seed_v: int, id: int) -> Array:
	var out: Array = []
	for i in 8:
		out.append(clampi(roundi(RealmRng.draw_bell(seed_v, id, RealmRng.STREAM_GEN_TRAITS, i, 22.0)), -100, 100))
	return out


static func _tags(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r.tag))


## "" when `rows` is a lawful book, else what is wrong.
static func book_fault(rows: Array) -> String:
	if rows.size() < 4 or rows.size() > 6:
		return "%d laws" % rows.size()
	var own := rows.filter(func(r: Dictionary) -> bool: return bool(r.own)).size()
	if own < 1 or own > 2:
		return "%d of the ruler's own" % own
	var ts := _tags(rows)
	for i in ts.size():
		if ts.find(ts[i]) != i:
			return "%s twice" % ts[i]
		for ex: Variant in (RealmLaws.template(ts[i]).get("excludes", []) as Array):
			if String(ex) in ts:
				return "%s beside %s" % [ts[i], ex]
	return ""


func _count() -> void:
	var bad := ""
	var sizes := {}
	var seen := {}
	for p: String in PEOPLES + ["goblin_warren"]:
		for g: String in GOVS:
			for k in 24:
				var rows := RealmLaws.pick(900 + k, _realm(1000 + k, p, _traits(5, k), g))
				if bad == "":
					bad = book_fault(rows)
				sizes[rows.size()] = int(sizes.get(rows.size(), 0)) + 1
				for t: String in _tags(rows):
					seen[t] = int(seen.get(t, 0)) + 1
	_ok("COUNT", "four to six laws in every realm of 1320, one or two the ruler's own", bad == "", bad + str(sizes))
	_ok("COUNT", "four, five and six all happen", sizes.has(4) and sizes.has(5) and sizes.has(6), str(sizes))
	var dry := 0
	for sd in 200:
		var rr: Dictionary = _realm(sd + 1, "", _traits(sd, 1), "council").duplicate()
		rr["without"] = ["water_rights"]
		dry += int(RealmLaws.pick(sd, rr).any(func(l: Dictionary) -> bool: return String(l.tag) == "water_rights"))
	_ok("COUNT", "a law nobody could feel in this journey is never drawn", dry == 0, "%d of 200" % dry)
	var aside := 0
	for sd in 100:
		var plain: Dictionary = _realm(sd + 1, "hearthfolk", _traits(sd, 2)).duplicate()
		plain["casting"] = ""
		var held := plain.duplicate()
		held["casting"] = "licensed"
		aside += int(_tags(RealmLaws.pick(sd, held)) == ["magic_license"] + _tags(RealmLaws.pick(sd, plain)))
	_ok("COUNT", "the law on spells stands beside the others and pushes none out", aside == 100, "%d of 100" % aside)
	_ok("COUNT", "every law stands somewhere", seen.size() == RealmLaws.tags().size(), str(seen))
	_ok("PLANTED", "three laws, a law twice and a pair that excludes are all caught", book_fault([{"tag": "tolls", "own": true}]) != ""
		and book_fault(_fake(["tolls", "tolls", "alms", "curfew"])) != "" and book_fault(_fake(["open_market", "guild_charter", "alms", "curfew"])) != "")


static func _fake(ts: Array) -> Array:
	return ts.map(func(t: String) -> Dictionary: return {"tag": t, "own": t == ts[-1]})


func _stable() -> void:
	var r := _realm(42, "fenfolk", _traits(3, 3))
	var a := JSON.stringify(RealmLaws.of(7, r))
	_ok("STABLE", "the same realm reads the same twice", a == JSON.stringify(RealmLaws.of(7, r)) and a.length() > 200)
	var other := 0
	var other_realm := 0
	for k in 20:
		if _tags(RealmLaws.pick(100 + k, r)) != _tags(RealmLaws.pick(7, r)):
			other += 1
		var r2 := r.duplicate()
		r2["id"] = 500 + k
		if _tags(RealmLaws.pick(7, r2)) != _tags(RealmLaws.pick(7, r)):
			other_realm += 1
	_ok("STABLE", "another seed, and another realm of the same people, read otherwise", other >= 16 and other_realm >= 16, "%d and %d of 20" % [other, other_realm])
	_ok("STABLE", "a realm that is no realm has no laws", RealmLaws.pick(7, {}).is_empty())


func _customs_of(p: String, n: int) -> Dictionary:
	var c := {}
	for k in n:
		for row: Dictionary in RealmLaws.pick(7000 + k, _realm(60 + k, p, _traits(8, k), GOVS[k % GOVS.size()])):
			if not bool(row.own):
				c[row.tag] = int(c.get(row.tag, 0)) + 1
	return c


func _people() -> void:
	var by := {}
	for p: String in PEOPLES:
		by[p] = _customs_of(p, 120)
	_ok("PEOPLE", "the well folk keep water rights as custom far oftener than the hearth folk", int(by.wellfolk.get("water_rights", 0)) > 2 * int(by.hearthfolk.get("water_rights", 0)),
		"%s and %s of 120" % [by.wellfolk.get("water_rights", 0), by.hearthfolk.get("water_rights", 0)])
	_ok("PEOPLE", "the wood is no custom's business on the steppe, and it is under the hedges", int(by.hedgefolk.get("forest_law", 0)) > 4 * int(by.steppe_riders.get("forest_law", 0)),
		"%s and %s" % [by.hedgefolk.get("forest_law", 0), by.steppe_riders.get("forest_law", 0)])
	var top := {}
	for p: String in PEOPLES:
		var ks: Array = (by[p] as Dictionary).keys()
		ks.sort_custom(func(a: String, b: String) -> bool: return int(by[p][a]) > int(by[p][b]) or (by[p][a] == by[p][b] and a < b))
		top[p] = ks.slice(0, 3)
	var kinds := {}
	for p: String in PEOPLES:
		kinds[",".join(PackedStringArray(top[p]))] = true
	_ok("PEOPLE", "ten peoples, at least eight different pictures of their three commonest customs", kinds.size() >= 8, str(top))
	var same := 0
	for t: String in RealmLaws.tags():
		var names := {}
		for p: String in PEOPLES:
			names[RealmLaws.name_of(t, p)] = true
		if names.size() < PEOPLES.size():
			same += 1
	_ok("PEOPLE", "each law has a name of its own in each of the ten peoples", same == 0, "%d laws share a name" % same)


func _ruler() -> void:
	var greedy := [0, 0, 0, 60, 0, 0, 0, 0]
	var pious := [0, 0, 0, 0, 60, 0, 0, 0]
	var tolls := 0
	var tithes := 0
	var most := 0
	var moved := 0
	var customs_kept := true
	for k in 60:
		var p: String = PEOPLES[k % PEOPLES.size()]
		var a := RealmLaws.pick(300 + k, _realm(20 + k, p, greedy, "monarchy", 1000 + k))
		var b := RealmLaws.pick(300 + k, _realm(20 + k, p, pious, "monarchy", 2000 + k))
		tolls += int("tolls" in _tags(a))
		tithes += int("tithes" in _tags(b))
		var c := RealmLaws.pick(300 + k, _realm(20 + k, p, _traits(9, k), "monarchy", 3000 + k))
		for pair: Array in [[a, b], [b, c]]:
			var ch := RealmLaws.change(_tags(pair[0]), _tags(pair[1]))
			most = maxi(most, maxi((ch["in"] as Array).size(), (ch["out"] as Array).size()))
			moved += int(not (ch["in"] as Array).is_empty() or not (ch["out"] as Array).is_empty())
		var old_a := a.filter(func(r: Dictionary) -> bool: return not bool(r.own))
		var old_b := b.filter(func(r: Dictionary) -> bool: return not bool(r.own))
		customs_kept = customs_kept and _tags(old_a) == _tags(old_b)
	_ok("RULER", "a greedy ruler's realm always tolls and a pious one's always tithes", tolls == 60 and tithes == 60, "%d, %d of 60" % [tolls, tithes])
	_ok("RULER", "a new ruler brings in at most two laws and strikes out at most two", most <= 2 and most >= 1, "at most %d" % most)
	_ok("RULER", "and most new rulers do change something", moved >= 90, "%d of 120" % moved)
	_ok("RULER", "the customs stand whoever rules", customs_kept)
	var t := RealmLaws.template("tolls")
	_ok("RULER", "greed moves the toll, inside its bounds", RealmLaws.scale_bp(t, greedy) > 10000 and RealmLaws.scale_bp(t, [0, 0, 0, -100]) == 5000
		and RealmLaws.scale_bp(t, []) == 10000 and RealmLaws.scale_bp(t, [0, 0, 0, 100]) <= 20000)
	_ok("PLANTED", "a ruler who rewrote the book would be caught", (RealmLaws.change(["a", "b", "c"], ["d", "e", "f"])["in"] as Array).size() > 2)


func _why() -> void:
	var w := RealmLaws.words_doc()
	var r := _realm(5, "wellfolk", [0, 0, 0, 40, 0, 0, 0, 0])
	var why := String(RealmLaws.tell(r, "tolls", true).reason)
	_ok("WHY", "the greedy ruler's toll says so", why.begins_with(String(w.leans.greedy[0]) + ":") and why.contains("Aldith"), why)
	r["traits"] = [0, 0, 0, -40, 0, 0, 0, 0]
	var grudge := String(RealmLaws.tell(r, "tolls", false).reason)
	_ok("WHY", "an open-handed ruler only suffers the old toll", grudge.contains(RealmLaws.fill(String(w.reasons.tolls.old), {"ruler": "Aldith"})) and grudge != RealmLaws.fill(String(w.reasons.tolls.old), {"ruler": "Aldith"}), grudge)
	r["traits"] = [0, 0, 0, 3, 0, 0, 0, 0]
	_ok("WHY", "a ruler who leans nowhere keeps it because it was there", String(RealmLaws.tell(r, "tolls", false).reason) == RealmLaws.fill(String(w.reasons.tolls.old), {"ruler": "Aldith"}))


## How many of ten seeds' greedy and pious rulers say the same of `act`, or do not name their lean.
static func same_motive(act: String, say: Callable) -> int:
	var w := RealmLaws.words_doc()
	var bad := 0
	for sd in 10:
		var g := _traits(4000 + sd, 1).map(func(v: int) -> int: return clampi(v, -20, 20))
		var p := g.duplicate()
		g[3] = 60
		p[3] = 0
		p[4] = 60
		g[4] = 0
		var a := String(say.call(act, g, "Aldith of Testmark"))
		var b := String(say.call(act, p, "Aldith of Testmark"))
		if a == b or not a.begins_with(String(w.leans.greedy[0]) + ":") or not b.begins_with(String(w.leans.pious[0]) + ":"):
			bad += 1
	return bad


func _motive() -> void:
	var acts: Array = RealmLaws.tags() + RealmLawBook.DECREES.values()
	var bad: Array = acts.filter(func(a: String) -> bool: return same_motive(a, RealmLaws.motive) > 0)
	_ok("MOTIVE", "ten seeds, %d acts: the greedy and the pious ruler never give one reason" % acts.size(), bad.is_empty(), str(bad))
	for a: String in ["tolls", "raise_taxes", "make_peace"]:
		print("     %s: %s / %s" % [a, RealmLaws.motive(a, [0, 0, 0, 60, 0, 0, 0, 0], "Aldith"), RealmLaws.motive(a, [0, 0, 0, 0, 60, 0, 0, 0], "Aldith")])
	var none := RealmLaws.motive("muster", [0, 0, 0, 0, 0, 0, 0, 0], "Aldith of Testmark")
	_ok("MOTIVE", "a ruler who leans nowhere gives none", none.contains("Aldith") and not none.contains(":"), none)
	var deaf := func(act: String, _t: Array, _r: String) -> String: return RealmLaws.motive(act, [0, 0, 0, 60, 0, 0, 0, 0], "Aldith")
	_ok("PLANTED", "a crier who gives every ruler the same motive is caught", same_motive("tolls", deaf) == 10)


## What is missing or wrong in a words document, [] when it is whole.
static func word_faults(w: Dictionary) -> Array:
	var out: Array = []
	var used := {}
	for t: Dictionary in RealmLaws.doc().laws:
		var tag := String(t.id)
		for p: String in PEOPLES + ["goblin_warren"]:
			var n := String(((w.names as Dictionary).get(p, {}) as Dictionary).get(tag, ""))
			if n == "" or used.has(p + n):
				out.append("name %s/%s" % [p, tag])
			used[p + n] = true
		if String((w.plain as Dictionary).get(tag, "")) == "":
			out.append("plain " + tag)
		var why: Dictionary = (w.reasons as Dictionary).get(tag, {})
		if String(why.get("old", "")) == "":
			out.append("old reason " + tag)
		for tr: String in (t.likes as Dictionary):
			var ln: String = RealmLaws.LEANS[tr][0 if float(t.likes[tr]) > 0.0 else 1]
			if String(why.get(ln, "")) == "":
				out.append("reason %s/%s" % [tag, ln])
		for f: Variant in (t.pleases as Array) + (t.galls as Array):
			if String((w.folk as Dictionary).get(String(f), "")) == "":
				out.append("folk " + String(f))
		if (t.pleases as Array).is_empty() or (t.galls as Array).is_empty():
			out.append("nobody minds " + tag)
	for ps: Array in RealmLaws.LEANS.values():
		for ln: String in ps:
			if String((w.any_motive as Dictionary).get(ln, "")) == "":
				out.append("motive " + ln)
	for act: String in RealmLawBook.DECREES.values():
		if ((w.decrees as Dictionary).get(act, {}) as Dictionary).size() < 4:
			out.append("decree " + act)
	if JSON.stringify(w).contains("—"):
		out.append("em dash")
	return out


func _words() -> void:
	var w := RealmLaws.words_doc()
	var f := word_faults(w)
	_ok("WORDS", "a name in every people, a sentence, a reason for every lean, folk on both sides", f.is_empty(), str(f.slice(0, 5)))
	var holes := 0
	for p: String in PEOPLES:
		for l: Dictionary in RealmLaws.of(3, _realm(9, p, _traits(1, 1)), RealmLaws.tags()):
			for k: String in ["name", "plain", "reason", "pleases", "galls"]:
				if String(l[k]) == "" or String(l[k]).contains("{") or String(l[k]).contains(" 0 "):
					holes += 1
					print("     hole: %s %s %s" % [l.tag, k, l[k]])
	_ok("WORDS", "no sentence is left with a hole or a nought in it", holes == 0)
	var cut: Dictionary = w.duplicate(true)
	(cut.names.fenfolk as Dictionary).erase("curfew")
	(cut.reasons.tithes as Dictionary).erase("pious")
	cut.plain["alms"] = "a — b"
	_ok("PLANTED", "a missing name, a missing reason and an em dash are caught", word_faults(cut).size() == 3, str(word_faults(cut)))


func _theme() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE.path_join("realm"))
	var fa := FileAccess.open(FIXTURE.path_join("realm/law_words.json"), FileAccess.WRITE)
	var theirs: Dictionary = RealmLaws.words_doc().duplicate(true)
	theirs.names.hearthfolk["tolls"] = "Log Shell"
	(theirs.names as Dictionary).erase("wellfolk")
	fa.store_string(JSON.stringify(theirs))
	fa.close()
	var before := RealmLaws.name_of("tolls", "hearthfolk")
	var tithe := RealmLaws.name_of("tithes", "hearthfolk")
	ThemeData.set_pack_root("laws_fixture", ProjectSettings.globalize_path(FIXTURE))
	ThemeData.set_active("laws_fixture")
	_ok("THEME", "another theme names the toll itself", RealmLaws.name_of("tolls", "hearthfolk") == "Log Shell", RealmLaws.name_of("tolls", "hearthfolk"))
	_ok("THEME", "a people it does not know speaks with its default people's words", RealmLaws.name_of("tithes", "wellfolk") == tithe and tithe != "")
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	ThemeData.set_pack_root("laws_fixture", "")
	_ok("THEME", "the default theme has its own words back", RealmLaws.name_of("tolls", "hearthfolk") == before and before != "Log Shell", before)
	DirAccess.remove_absolute(FIXTURE.path_join("realm/law_words.json"))
	DirAccess.remove_absolute(FIXTURE.path_join("realm"))
	DirAccess.remove_absolute(FIXTURE)
