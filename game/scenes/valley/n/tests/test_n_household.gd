extends SceneTree
## Lane N: the household's rules without a scene (HouseholdDay, docs/cloud/n/reach/household.md).
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_household.gd
## Planted: N_HOUSEHOLD_PLANT=hopeless (care changes nothing): HR4 red.

var passed := 0
var failed := 0


func _ok(id: String, ok: bool, what: String, got := "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "" if got == "" else "  [%s]" % got])


func _initialize() -> void:
	var last := ""
	var order: Array = []
	for d in 40:
		var s := HouseholdDay.stage(d)
		if s != last:
			order.append(s)
			last = s
	_ok("HR1", order == ["cradle", "small", "child", "youth", "grown"] and HouseholdDay.stage(HouseholdDay.grown_after()) == "grown" and HouseholdDay.stage(HouseholdDay.grown_after() - 1) == "youth",
		"a child passes each age once, and is grown when it may take up the road", str(order))
	var gaps := PackedStringArray()
	for st: String in ["small", "child", "youth", "grown"]:
		for tr: Dictionary in [{"bold": 50}, {"kind": 50}, {}]:
			var hrs := HouseholdDay.town_hours(st, tr)
			for m in range(0, 1440, 10):
				var n := hrs.filter(func(h: Array) -> bool: return AiData.in_window(m, AiData.parse_hm(h[0]), AiData.parse_hm(h[1]))).size()
				if n != 1:
					gaps.append("%s %d:%02d x%d" % [st, m / 60, m % 60, n])
	var table := ResidentScheduleTable.new(1)
	var places := BelorgardPlaces.data()
	for st2: String in ["small", "child", "youth", "grown"]:
		for h2: Array in HouseholdDay.town_hours(st2, {}) + HouseholdDay.town_hours(st2, {"bold": 50}) + HouseholdDay.town_hours(st2, {"kind": 50}):
			if not (places["zones"] as Dictionary).has(h2[2]) or not (places["activities"] as Dictionary).has(h2[3]):
				gaps.append("no such place: %s %s" % [h2[2], h2[3]])
	table.add_rows([HouseholdDay.town_row("family_0_heir_1_1", "Wren Hearthbrook", "f", "child", "cottage_n", "vela_loom", {})])
	var kid: Dictionary = table.people.filter(func(p: Dictionary) -> bool: return String(p["key"]) == "family_0_heir_1_1")[0]
	var noon := table.at_person(kid, 10 * 60)
	var night := table.at_person(kid, 2 * 60)
	_ok("HR2", gaps.is_empty() and String(noon["activity"]) == "children_playing" and String(night["activity"]) == "asleep", "each hour of a child's day has one place, that there is; it plays by day and sleeps by night", ", ".join(gaps.slice(0, 5)) + str([noon.get("activity"), night.get("activity")]))
	table.bidden["family_0_heir_1_1"] = {"zone": "homes", "activity": "at_home"}
	var bid := String(table.at_person(kid, 10 * 60)["activity"])
	table.posted["family_0_heir_1_1"] = {"zone": "market", "activity": "browsing"}
	var post := String(table.at_person(kid, 10 * 60)["activity"])
	table.drop_row("family_0_heir_1_1")
	_ok("HR3", bid == "at_home" and post == "browsing" and not table.row_keys().has("family_0_heir_1_1"), "the family's day goes before one's own, and the town's before the family's", str([bid, post]))
	# An illness: rare, foretold, and care counts.
	var plant := OS.get_environment("N_HOUSEHOLD_PLANT")
	var died := {"left": 0, "cared": 0}
	for n in 2000:
		died["left"] += int(HouseholdDay.dies(1, 1000 + n, {"since": 50}, "adult"))
		died["cared"] += int(HouseholdDay.dies(1, 1000 + n, {"since": 50} if plant == "hopeless" else {"since": 50, "care": 2, "healer": true}, "adult"))
	var fell := {"adult": 0, "elder": 0}
	var early := 0
	for age: String in fell:
		for n2 in 40:
			var sp := {"wed_day": 0}
			for d2 in 360:
				if HouseholdDay.falls_ill(7, 500 + n2, sp, age, d2, false):
					early += int(d2 < 30 or d2 - int(sp.get("ill_last", -999)) < 90)
					sp["ill_last"] = d2
					fell[age] += 1
	_ok("HR4", died["cared"] == 0 and died["left"] > 400 and died["left"] < 800, "of the grown nobody dies who is cared for, of the others three in ten", str(died))
	_ok("HR5", early == 0 and fell["adult"] < 40 and fell["elder"] > fell["adult"] and fell["elder"] <= 160, "nobody falls ill in the first month nor twice in a season; the old more often: in 40 years of marriage each", str(fell))
	_ok("HR6", HouseholdDay.risk({"care": 9, "healer": true}, "elder") > 0.0, "age has the last word sometimes")
	var rows: Array = []
	for i in 30:
		rows.append([3000 - i * 100, "k%d" % i])
	var few := HouseholdDay.pick_guests(rows.slice(20), 6, 12)
	_ok("HR7", HouseholdDay.pick_guests(rows, 6, 12).size() == 12 and few.size() == 6 and few[0] == "k20", "kin and those who know him come first, never more than twelve; else six neighbours", str(few))
	var loose := PackedStringArray()
	var re := RegEx.create_from_string("\\{([a-z]+)\\}")
	for t: String in _texts(HouseholdDay.doc()):
		for m2: RegExMatch in re.search_all(t):
			if not m2.get_string(1) in ["spouse", "you", "who", "child", "late", "days", "names", "n", "cost", "coin", "keepsake", "cause", "name", "town", "inn", "tokens",
					"others", "heir", "first", "share", "a", "b"]:
				loose.append(t)
		if t.contains("—") or t.contains("–"):
			loose.append(t)
	_ok("HR8", loose.is_empty(), "no word asks for what nobody fills in", ", ".join(loose))
	print("N_HOUSEHOLD_SUMMARY: passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _texts(v: Variant) -> Array:
	var out: Array = []
	if v is String:
		out.append(v)
	elif v is Array:
		for x: Variant in v:
			out.append_array(_texts(x))
	elif v is Dictionary:
		for k: String in v:
			if k != "doc":
				out.append_array(_texts(v[k]))
	return out
