extends SceneTree
## Cloud WE, the horses in the stables of the country (docs/cloud/we/stables.md): the rules, pure.
##   SY1 SAME     the same day in the same town has the same horses; towns differ; in a week most of a yard is as it was, in half a year none
##   SY2 PEOPLE   each of the ten peoples' yards has its own breed oftener than any other (the canopy kin breed none); planted "one_breed": found
##   SY3 LAND     the same people on two lands keep two mixes
##   SY4 TIER     a town has more than a village, a city more than a town, an inn fewer than a stable; never two of one name in a yard
##   SY5 LEVY     in a war one stands there, the one worth least, dearer than in peace, and nobody lends her; planted "levy": found
##   SY6 SEASON   in autumn she is cheaper than in spring, in a famine cheaper still
##   SY7 ID       her id says what she is: breed, coat, name, years, fault; an id this data does not know is no horse
##   SY8 FAULT    a fault and her years change how she goes and what she is worth; every fault has its words, every coat its marks and a body
##   SY9 NO GAIN  a horse bought on the cheapest day is sold for less than she cost; a loan never costs more than its pledge before its time is up
##   SY10 MARE    some hamlets have one old mare, some of them would part with her, and she is the same mare all year
##   SY11 KEEP    the stable that is hers comes back out of a save's JSON; a broken one is refused
##   SY12 WORDS   every line of the theme's towns/stables.json has its marks filled from what the page gives
##   SY13 TIDY    his bargains come back whole from JSON, and what is long over is forgotten
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_stables_unit.gd

const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "steppe_riders", "wellfolk", "canopy_kin", "hedgefolk", "forgefolk"]

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _town(ent: int, more := {}) -> Dictionary:
	return {"seed": 3, "ent": ent, "tier": "town", "people": "hearthfolk", "land": "temperate_meadow", "season": "summer", "crises": []}.merged(more, true)


func _ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return r["hid"])


## The share of each breed in the yards of 120 towns of `people` on `land`.
func _mix(people: String, land: String) -> Dictionary:
	var n := {}
	for e in 120:
		for h: String in _ids(StableYard.on_day("stable", _town(e * 7 + 1, {"people": people, "land": land}), 50)):
			var b: String = StableYard.parts(h)["breed"]
			n[b] = int(n.get(b, 0)) + 1
	return n


func _most(n: Dictionary) -> String:
	var best := ""
	for k: String in n:
		if best == "" or int(n[k]) > int(n[best]):
			best = k
	return best


func _own_wrong() -> Array:
	return PEOPLES.filter(func(p: String) -> bool:
		var own := StableYard.own_breed(p)
		return p != "canopy_kin" and (own == "" or _most(_mix(p, "mixed_forest")) != own))


func _run() -> void:
	var a := _ids(StableYard.on_day("stable", _town(11), 100))
	var kept := 0
	var kept_long := 0
	var all := 0
	var differ := 0
	for e in 60:
		var now := _ids(StableYard.on_day("stable", _town(e), 100))
		var week := _ids(StableYard.on_day("stable", _town(e), 107))
		var far := _ids(StableYard.on_day("stable", _town(e), 280))
		all += now.size()
		kept += now.filter(func(h: String) -> bool: return h in week).size()
		kept_long += now.filter(func(h: String) -> bool: return h in far).size()
		differ += int(now != _ids(StableYard.on_day("stable", _town(e + 1), 100)))
	_ok(a == _ids(StableYard.on_day("stable", _town(11), 100)) and differ >= 59 and float(kept) / all > 0.55 and kept < all and kept_long == 0, "SY1 a yard is what it is, and changes by the weeks", "%d of %d there a week later, %d after half a year" % [kept, all, kept_long])

	var wrong := _own_wrong()
	StableYard.planted = "one_breed"
	var found := _own_wrong()
	StableYard.planted = ""
	_ok(wrong.is_empty() and found.size() >= 8 and StableYard.own_breed("canopy_kin") == "", "SY2 each people's own breed stands oftenest in its yards; planted: found", "%s; planted %d" % [str(wrong), found.size()])
	var fen := _mix("hearthfolk", "salt_marsh")
	var hill := _mix("hearthfolk", "highland_moor")
	_ok(int(fen.get("wader", 0)) > 20 and int(hill.get("wader", 0)) == 0 and int(hill.get("garron", 0)) > 20, "SY3 the land brings its own", "marsh %s, moor %s" % [fen, hill])

	var n := {"village": 0, "town": 0, "city": 0}
	var inn := 0
	var twins := 0
	for e2 in 80:
		for tier: String in n:
			var rows := StableYard.on_day("stable", _town(e2, {"tier": tier, "people": "steppe_riders" if e2 % 2 == 0 else "imperial"}), 60 + e2)
			n[tier] += rows.size()
			var names := {}
			for h2: String in _ids(rows):
				names["%s %s" % [StableYard.parts(h2)["breed"], HorseStock.horse(h2)["name"]]] = true
			twins += rows.size() - names.size()
		inn += StableYard.on_day("inn", _town(e2), 60 + e2).size()
	_ok(n["village"] > 80 and n["town"] > n["village"] and n["city"] > n["town"] and inn == 80 and twins == 0, "SY4 more in a larger place, one at an inn, no two of a name", "%s, inns %d, twins %d" % [n, inn, twins])

	var levy := func() -> int:
		var bad := 0
		for e3 in 60:
			var peace := StableYard.on_day("stable", _town(e3), 90)
			var war := StableYard.on_day("stable", _town(e3, {"crises": ["war"]}), 90)
			if war.size() != 1 or not bool(war[0]["levy"]):
				bad += 1
				continue
			for r: Dictionary in peace:
				bad += int(StableYard.worth(StableYard.parts(r["hid"])) < StableYard.worth(StableYard.parts(war[0]["hid"])) or r["hid"] == war[0]["hid"] and int(r["price"]) >= int(war[0]["price"]))
		return bad
	var bad_levy: int = levy.call()
	StableYard.planted = "levy"
	var seen_levy: int = levy.call()
	StableYard.planted = ""
	_ok(bad_levy == 0 and seen_levy > 50, "SY5 the levy leaves the one worth least, and dear; planted: found", "%d bad, planted %d" % [bad_levy, seen_levy])

	var hid: String = a[0]
	var pr := func(season: String, crises: Array) -> int: return StableYard.price(3, 11, hid, season, crises)
	_ok(pr.call("autumn", []) < pr.call("summer", []) and pr.call("summer", []) < pr.call("spring", []) and pr.call("autumn", ["famine"]) < pr.call("autumn", []), "SY6 dear in spring, cheap in autumn, cheaper in a famine",
		"spring %d, autumn %d, famine %d" % [pr.call("spring", []), pr.call("autumn", []), pr.call("autumn", ["famine"])])

	var h3 := HorseStock.horse("yard-runner-dun-6-shy-15-12x3x4")
	var v := HorseStock.vars_of("yard-runner-dun-6-shy-15-12x3x4")
	var none := ["yard-runner-dun-6-shy-15", "yard-zebra-dun-6-shy-15-1", "yard-runner-pink-6-shy-15-1", "yard-runner-dun-6-haunted-15-1", "yard-runner-dun-x-shy-15-1", "yard-"].filter(func(i: String) -> bool: return not MountData.horse(i).is_empty())
	_ok(h3["breed"] == "runner" and h3["coat"] == "dun" and String(h3["name"]) == "No Rope" and String(v["mark"]).contains("dun") and String(v["breed"]) == "steppe runner" and not String(h3["id"]).contains(":") and none.is_empty(), "SY7 her id says what she is; another is no horse", "%s, %s; %s" % [h3["name"], v["mark"], none])

	var faults: Dictionary = StableYard.cfg()["faults"]
	var coats: Dictionary = (DataRoot.load_json("creatures/horse.json") as Dictionary)["coats"]
	var mute: Array = []
	var same: Array = []
	var plain := HorseStock.breed("yard-vale-dun-1-none-8-x")
	for f: String in faults:
		var id := "yard-vale-dun-1-%s-8-x" % f
		if String(StableYard.fault_words(id).get("told", "")) == "" or String(StableYard.fault_words(id).get("fact", "")) == "":
			mute.append(f)
		if (HorseStock.breed(id) == plain and f != "bites") or int(HorseStock.horse(id)["price_cp"]) >= int(HorseStock.horse("yard-vale-dun-1-none-8-x")["price_cp"]):
			same.append(f)
	for c: String in StableYard.COATS:
		if not coats.has(c) or (StableYard.yard_words("marks").get(c, []) as Array).is_empty():
			mute.append(c)
	for b2: String in StableYard.cfg()["price"]:
		if (StableYard.yard_words("names").get(b2, []) as Array).size() != 16 or String(HorseStock.vars_of("yard-%s-dun-1-none-8-x" % b2)["told"]) == "":
			mute.append(b2)
	var old := HorseStock.breed("yard-vale-dun-1-none-16-x")
	_ok(mute.is_empty() and same.is_empty() and float(old["speed"]) < float(plain["speed"]) and int(HorseStock.horse("yard-vale-dun-1-none-16-x")["price_cp"]) < 140, "SY8 a fault and her years tell, in how she goes and what she costs, and have their words", "mute %s, no difference %s" % [mute, same])

	var gain := func() -> int:
		var g := 0
		for e4 in 40:
			for d in range(0, 360, 9):
				for r2: Dictionary in StableYard.on_day("stable", _town(e4, {"season": "autumn", "crises": ["famine"]}), d):
					g += int(TownStables.gives(r2["hid"]) >= int(r2["price"]))
		return g
	var gained: int = gain.call()
	TownStables.planted = "resale"
	var seen: int = gain.call()
	TownStables.planted = ""
	var dear := 0
	for b3: String in StableYard.cfg()["price"]:
		for f2: String in [StableYard.SOUND] + faults.keys():
			for age: int in [6, 17]:
				var q := StableYard.terms("yard-%s-dun-1-%s-%d-x" % [b3, f2, age], 0)
				dear += int(int(q["day"]) * (int(q["days"]) + int(StableYard.hire("grace_days"))) > int(q["pledge"]))
	_ok(gained == 0 and seen > 100 and dear == 0 and int(StableYard.terms(hid, 40)["pledge"]) == 0, "SY9 nobody lives by it, and a pledge covers its loan; known well he leaves none; planted: found", "%d gained, planted %d, %d loans dearer than their pledge" % [gained, seen, dear])

	var has := 0
	var parts := 0
	var moved := 0
	for e5 in 200:
		var m := StableYard.old_mare(_town(e5, {"tier": "hamlet"}), 30)
		if m.is_empty():
			continue
		has += 1
		parts += int(m["parts"])
		moved += int(StableYard.old_mare(_town(e5, {"tier": "hamlet"}), 300)["hid"] != m["hid"] or int(StableYard.parts(m["hid"])["age"]) < 15)
	_ok(has > 90 and has < 150 and parts > has / 4 and parts < has * 3 / 4 and moved == 0, "SY10 an old mare in some hamlets, for sale in some of those", "%d of 200, %d would part with her, %d another mare" % [has, parts, moved])

	var keep := ValleyHorseKeep.fresh(5)
	keep["home"] = ValleyHorseKeep.home_of("s12", "The Hay and Halter", "Ulla", Vector3(1203.37, 41.5, -77.25))
	var back: Dictionary = JSON.parse_string(JSON.stringify(keep))
	var read := ValleyHorseKeep.read(back)
	var broken := back.duplicate(true)
	broken["home"]["at"] = [1, 2]
	_ok(ValleyHorseKeep.validate(back) == "" and read == keep and ValleyHorseKeep.validate(broken) != "" and ValleyHorseKeep.door_of(read["home"]).distance_to(Vector3(1203.37, 41.5, -77.25)) < 0.02, "SY11 her own stable is kept with her, and a broken one refused", ValleyHorseKeep.validate(broken))

	var given := ["keeper", "stable", "name", "mark", "cost", "n", "breed", "of", "age", "days", "day", "pledge", "back", "have", "owner", "town"]
	var rx := RegEx.create_from_string("\\{(\\w+)\\}")
	var odd: Array = []
	var texts: Array = []
	for w: Variant in (TownStables.doc()["words"] as Dictionary).values():
		texts.append_array(w if w is Array else [w])
	for g2: String in TownStables.doc()["yard"]:
		texts.append_array((TownStables.doc()["yard"][g2] as Dictionary).values())
	for t: String in texts:
		for mt: RegExMatch in rx.search_all(t):
			if not mt.get_string(1) in given:
				odd.append(t)
	var lines := {}
	for p2: String in PEOPLES:
		lines[TownStables.yard_line(p2, "winter", [], 2)] = true
	_ok(odd.is_empty() and lines.size() == 10 and TownStables.yard_line("imperial", "winter", ["war"], 2) == String(TownStables.doc()["yard"]["crisis"]["war"]) and TownStables.yard_line("", "spring", [], 2) != "", "SY12 every line can be filled, and each people's yard has its own", "%d lines, odd %s" % [texts.size(), odd])

	var r3 := {"got": {hid: 300, "yard-x": 2}, "sold": {"b1": [[hid, 295], [hid, 100], ["nobody", 299]]}, "hire": {hid: {"bid": "b1", "sid": "s1", "stable": "X", "keeper": "Y", "day": 298, "until": 305, "rate": 4, "pledge": 80, "told": 0}, "nobody": {}}}
	var want := {"got": {hid: 300}, "sold": {"b1": [[hid, 295]]}, "hire": {hid: r3["hire"][hid].duplicate()}}
	_ok(TownStables.tidy(JSON.parse_string(JSON.stringify(r3)), 301) == want, "SY13 his bargains come back whole, and what is long over is forgotten")
	print("WE_STABLES_UNIT_SUMMARY: passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
