extends SceneTree
## Lane DG hamlet, the parts that need no valley (docs/cloud/dg/HAMLET.md). With `-- --plant=NAME` the thing one check
## looks at is broken, and the run must fail; `-- --plants` runs every plant and counts those that were caught.
##   WORDS   every line the code asks for is in data/ai/player_hamlet.json, and no line keeps an unfilled {name}
##   NAMES   a name is two letters to forty bytes, without quotation marks; proposals are four, different, repeatable
##   SAVE    the adapter gives back the same record; a broken one is refused; a save without it loads
##   ROUTE   the way round a house keeps out of its walls
##   HOURS   by night indoors, at work by day, at the fire in the evening; a child to bed before its elders
##   KINDS   the Chronicle's event numbers and names are the ones the valley tells
##   JOIN    the builders' real records (ValleyWorks, WorksRules) are read as they are; skipped on a branch without them
##   PLAN    a founded place is no town of the region's plan

const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RULES := "res://world/works/works_rules.gd"
const PLANTS := ["WORDS", "NAMES", "SAVE", "ROUTE", "HOURS", "KINDS", "PLAN", "JOIN"]

var _failed: Array[String] = []
var _passed := 0
var _plant := ""
var _quiet := false


func _initialize() -> void:
	var all := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.get_slice("=", 1)
		all = all or a == "--plants"
	_run()
	print("DG_HAMLET_UNIT: passed=%d failed=%d" % [_passed, _failed.size()])
	var code := _failed.size()
	if all or _plant == "":
		_quiet = true
		var missed := 0
		for p: String in PLANTS:
			_plant = p
			_failed.clear()
			_run()
			if p == "JOIN" and not ResourceLoader.exists(RULES):
				continue
			var caught := _failed.any(func(g: String) -> bool: return g == p)
			missed += 0 if caught else 1
			print("  [%s] planted fault in %s is %s" % ["PASS" if caught else "FAIL", p, "caught" if caught else "NOT caught"])
		code += missed
	quit(code)


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(gate)
	if not _quiet:
		print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _run() -> void:
	_words()
	_names()
	_save()
	_route()
	_hours()
	_kinds()
	_plan()
	_join()


func _words() -> void:
	var src := ""
	for f: String in ["valley_hamlet", "valley_hamlet_people", "valley_hamlet_raid", "valley_hamlet_fire", "valley_hamlet_fallen", "valley_hamlet_stand"]:
		src += FileAccess.get_file_as_string("res://scenes/valley/dg/%s.gd" % f)
	var re := RegEx.create_from_string("(EarthWays\\.)?\\bword\\(\"([a-z0-9_]+)\"")
	var words: Dictionary = (ValleyHamlet.data()["words"] as Dictionary).duplicate()
	if _plant == "WORDS":
		words.erase("name_title")
	var missing: Array[String] = []
	var n := 0
	for m in re.search_all(src):
		n += 1
		var k := m.get_string(2)
		if m.get_string(1) != "":                        # a line of the ways (data/ai/earth_ways.json), "" when it has none
			if EarthWays.word(k) == "":
				missing.append("ways:" + k)
			continue
		if not words.has(k) and not ["count_", "souls_", "safe_", "need_", "who_", "give_", "good_", "why_"].has(k):
			missing.append(k)
	for k2: String in ["count_0", "count_1", "count_2", "souls_0", "souls_1", "safe_0", "safe_1", "safe_2", "safe_3", "safe_4", "need_hearth", "need_homes", "need_food",
			"need_safety", "need_road", "need_nobody", "who_bandits", "who_beasts", "who_war", "give_1", "give_5", "good_grain_1", "good_grain_5", "good_meat_fish_1", "good_meat_fish_5"]:
		if not words.has(k2):
			missing.append(k2)
	_ok("WORDS", "every line is there", missing.is_empty() and n > 40, "%d asked for, missing %s" % [n, str(missing)])
	var filled := ValleyHamlet.word("came", {"family": "The Harrows", "place": "Larkrest", "n": 4, "town": "Yrestead", "why": ValleyHamlet.why("come", "hunger")})
	_ok("WORDS", "a line is filled", not filled.contains("{") and filled.contains("Larkrest"), filled)
	var open := 0
	for r: String in ValleyHamlet.REASONS:
		if ValleyHamlet.why("come", r).is_empty() or ValleyHamlet.why("leave", r).is_empty() or ValleyHamlet.why("say", r).is_empty():
			open += 1
	_ok("WORDS", "every reason has its words", open == 0)


func _names() -> void:
	var bad := ["A", "x".repeat(41), "Sam \"the\" Hill", "a\nb"]
	var good := ["Larkrest", "Widow's Acre", "Hollås"]
	if _plant == "NAMES":
		good.append("")
	_ok("NAMES", "good names pass", good.all(func(n: String) -> bool: return ValleyHamlet.name_ok(n)))
	_ok("NAMES", "bad names do not", not bad.any(func(n: String) -> bool: return ValleyHamlet.name_ok(n)))
	var h := ValleyHamlet.new()
	var a := h.proposals(0, 3)
	var b := h.proposals(0, 3)
	var c := h.proposals(0, 4)
	h.free()
	var uniq := {}
	for n: String in a:
		uniq[n] = true
	_ok("NAMES", "four different proposals, the same for the same roll", a.size() == 4 and uniq.size() == 4 and a == b and a != c, "%s then %s" % [str(a), str(c)])


func _save() -> void:
	var ad := ValleyHamletSave.Adapter.new()
	var rec := ValleyHamletSave.make_slot({"hearth_x_cm": 8123, "hearth_z_cm": -4410, "town_serial": 7, "seen_event": 91234, "rent_tick": 1036800, "name_rolls": 2})
	var hold := {"r": rec}
	ad.capture_slot = func(_s: int) -> Dictionary: return hold["r"]
	var text := RealmRng.canonical_json(ad.to_dict(0))
	var back := ValleyHamletSave.Adapter.new()
	back.begin_staged_load()
	var parsed: Dictionary = JSON.parse_string(text)
	if _plant == "SAVE":
		parsed["hearth_x_cm"] = 1
	var r := back.from_dict(0, parsed)
	_ok("SAVE", "the record comes back as it was", bool(r["ok"]) and RealmRng.canonical_json(back.take_restored(0)) == text, text)
	var broken := rec.duplicate()
	broken["seen_event"] = -3
	_ok("SAVE", "a broken record is refused", not bool(back.from_dict(0, broken)["ok"]))
	_ok("SAVE", "a save from before it loads", bool(back.from_dict(1, {})["ok"]) and back.take_restored(1).is_empty())
	var old := {"schema_version": 1, "hearth_x_cm": 8123, "hearth_z_cm": -4410, "town_serial": 7, "seen_event": 91234, "rent_tick": 1036800, "name_rolls": 2}
	var got := {} if _plant == "SAVE" or not bool(back.from_dict(2, old)["ok"]) else back.take_restored(2)
	_ok("SAVE", "a save from before raids and fires were kept loads with none open", int(got.get("fire_event", -1)) == 0 and int(got.get("raid_event", -1)) == 0 and int(got.get("seen_event", 0)) == 91234)


func _route() -> void:
	var p := ValleyHamletPeople.new()
	p._houses = [{"centre": Vector3(0, 0, 0), "half": Vector2(3, 2)}, {"centre": Vector3(9, 0, 1), "half": Vector2(2, 3)}]
	var worst := 0
	for i in 24:
		var a := Vector2.from_angle(TAU * i / 24.0) * 16.0
		for j in 24:
			var b := Vector2.from_angle(TAU * j / 24.0 + 0.1) * 15.0
			var from := a
			var way := p.route(a, b) if _plant != "ROUTE" else PackedVector2Array([b])
			for q in way:
				for s in 40:
					if p.inside_house(from.lerp(q, float(s) / 40.0), 0.0):
						worst += 1
				from = q
	_ok("ROUTE", "no way leads through a wall", worst == 0, "%d steps inside of 576 ways" % worst)
	p.free()


func _hours() -> void:
	var shift := 12.0 if _plant == "HOURS" else 0.0
	var at := func(h: float, age: String) -> String: return ValleyHamletPeople.phase_at(fmod(h + shift, 24.0), age)
	_ok("HOURS", "night in, day at work, evening at the fire", at.call(2.0, "adult") == "in" and at.call(9.0, "adult") == "work" and at.call(12.5, "adult") == "fire"
		and at.call(19.0, "adult") == "fire" and at.call(22.0, "adult") == "in")
	_ok("HOURS", "a child is in bed first", at.call(20.0, "child") == "in" and at.call(20.0, "adult") == "fire")


func _kinds() -> void:
	var k: Array = (load("res://people/people_enums.gd") as GDScript).get(&"EVENT_KINDS")
	var off := 1 if _plant == "KINDS" else 0
	_ok("KINDS", "numbers and names agree", k[ValleyHamlet.EK_FOUNDED_PLACE + off] == &"PlaceFounded" and k[ValleyHamlet.EK_CAME] == &"HouseholdCame" and k[ValleyHamlet.EK_LEFT] == &"HouseholdLeft"
		and k[ValleyHamlet.EK_RAIDED] == &"PlaceRaided" and k[ValleyHamlet.EK_HELPED] == &"PlaceHelped" and k[ValleyHamlet.EK_FAMINE] == &"Famine"
		and k[ValleyHamlet.EK_FIRE_STARTED] == &"FireStarted" and k[ValleyHamlet.EK_CAPTURED] == &"SettlementCaptured")
	var parsed: Dictionary = ChronicleFormat.parse_event_line("SETTLERS  a household of 5 leaves Yrestead for Larkrest, from hunger", 1440)
	_ok("KINDS", "the annals' tag is taken off the line", String(parsed.get("body", "")).begins_with("A household"), str(parsed.get("body", "")))


func _plan() -> void:
	var rows: Array = RegionPlanInputs.demo_settlements()
	var n: int = RegionPlanInputs.reduce_settlements(rows).size()
	rows.append({"id": (3 << 56) | 7, "name": "Larkrest", "x": 101, "z": 99, "population": 9, "tier": 0, "founded_by_player": _plant != "PLAN"})
	_ok("PLAN", "a founded place is not planned as a town", RegionPlanInputs.reduce_settlements(rows).size() == n)


## Three huts of two bays by two, a bed in two of them and a fire on the grass, as the player's hands would leave them:
## walls all round, a door in the front, a roof over every square (quarters of a metre; a bay is eight).
func _join() -> void:
	if not ResourceLoader.exists(RULES):
		if not _quiet:
			print("  (info) JOIN skipped: no ValleyWorks on this branch")
		return
	var rules: GDScript = load(RULES)
	var recs: Array[Dictionary] = []
	var add := func(kind: String, x: int, z: int, rot: int) -> void:
		recs.append(rules.call(&"make", recs.size() + 1, kind, "", "timber", x, 0, z, rot, 0, 0, 0, 1))
	for h: Array in [[400, 0, true], [440, 0, true], [400, 48, false]]:
		var ox: int = h[0]
		var oz: int = h[1]
		for i in 2:
			add.call("wall", ox + i * 8 + 4, oz, 2)
			add.call("door" if i == 0 else "wall", ox + i * 8 + 4, oz + 16, 0)
			add.call("wall", ox, oz + i * 8 + 4, 3)
			if not (_plant == "JOIN" and i == 1):
				add.call("wall", ox + 16, oz + i * 8 + 4, 1)
			for j in 2:
				add.call("roof", ox + i * 8 + 4, oz + j * 8 + 4, 0)
		if bool(h[2]):
			add.call("bed", ox + 8, oz + 8, 0)
	add.call("hearth", 428, 40, 0)
	var host := Node.new()
	var works: Node = (load("res://scenes/valley/dg/valley_works.gd") as GDScript).new()
	works.name = "ValleyWorks"
	works.set(&"state", {0: {"next_id": 99, "pieces": recs}})
	host.add_child(works)
	var hm := ValleyHamlet.new()
	hm.host = host
	var sv := hm.survey(0)
	_ok("JOIN", "three real houses and a real fire are a place, with a house to let", bool(sv.get("ok", false)) and (sv["houses"] as Array).size() == 3
		and (sv["let"] as Array).size() >= 1 and Vector2((sv["hearth"] as Vector3).x, (sv["hearth"] as Vector3).z).distance_to(Vector2(107, 10)) < 0.1,
		"%d houses, %d to let, fire %s" % [(sv.get("houses", []) as Array).size(), (sv.get("let", []) as Array).size(), str(sv.get("hearth", ""))])
	hm.host = null
	hm.free()
	host.free()
