extends SceneTree
## Cloud WE, horses as goods: the rules without a valley (HorseStock, HorseBook, MountData, HorseBody's breed).
##   STOCK  every horse has a breed, a coat that is painted, a name, a mark and a price; every breed gives something up;
##          no line of the theme's file leaves a {mark} unfilled that the code does not fill
##   RISK   a horse is at risk only loose, out of the town, lawless and not lately robbed; the sign must come first
##   SAVE   the book comes back as it went through JSON; an empty one writes nothing; a broken one opens empty
##   BODY   breed and bags change pace and wind, the plain mare's ride stays as it was to the last bit
## Planted faults (a check that cannot fail is no check): a breed better at everything, a sign given too late, a row for a
## horse nobody has heard of.
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_horse_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


## Whether a breed gives something up for what it has (worse than the plain mare somewhere, better somewhere), or is her equal.
static func _honest(b: Dictionary) -> bool:
	var d := [float(b["speed"]) - 1.0, 1.0 - float(b["drain"]), float(b["seat"]), float(b["load_kg"]) - 30.0]
	var up := d.any(func(x: float) -> bool: return x > 0.001)
	var down := d.any(func(x: float) -> bool: return x < -0.001)
	return up == down


func _run() -> void:
	_stock()
	_risk()
	_save()
	_body()
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _stock() -> void:
	var coats: Dictionary = (AiData.load_doc("horse_goods").get("breeds", {}) as Dictionary)
	var raw: Variant = DataRoot.load_json("creatures/horse.json")
	var painted: Dictionary = (raw as Dictionary).get("coats", {})
	var bad: Array = []
	for id: String in HorseStock.ids(""):
		var h := MountData.horse(id)
		var v := HorseStock.vars_of(id)
		if not coats.has(String(h.get("breed", ""))) or not painted.has(String(h.get("coat", ""))) or int(h.get("price_cp", 0)) <= 0 \
				or String(v["mark"]) == "" or String(v["breed"]) == "" or String(h["name"]) == id:
			bad.append(id)
	_ok("STOCK", "every horse has a breed, a painted coat, a name, a mark and a price", bad.is_empty() and HorseStock.ids("").size() >= 5, str(bad))
	var names := {}
	var seen := {}
	var at_home := HorseStock.ids("").filter(func(id: String) -> bool: return not id.begins_with("market_"))      # those of the horse markets (lane N) are bought, nobody misses them
	for id2: String in HorseStock.ids(""):
		names[MountData.horse(id2)["name"]] = true
		if id2 in at_home:
			seen[MountData.horse(id2)["coat"]] = true
	_ok("STOCK", "no two share a name, and none of the valley's five a coat: an owner can know his own", at_home.size() == 5 and seen.size() == 5 and names.size() == HorseStock.ids("").size(), "%s, %s" % [seen.keys(), names.keys()])
	var crooked: Array = []
	for k: String in coats:
		if k != "doc" and not _honest(coats[k]):
			crooked.append(k)
	_ok("STOCK", "every breed gives something up for what it has", crooked.is_empty(), str(crooked))
	_ok("STOCK", "planted: a breed better at everything is caught", not _honest({"speed": 1.2, "drain": 0.8, "seat": 5.0, "load_kg": 40.0}))
	_ok("STOCK", "the stable's first horse is still MountData's own", String(MountData.horse("bramble")["name"]) == "Bramble" and MountData.horse_ids() == (["bramble"] as Array[String]) and MountData.horse("nobody").is_empty())
	var all := {"name": 1, "mark": 1, "mark_cap": 1, "breed": 1, "of": 1, "told": 1, "owner": 1, "first": 1, "price": 1, "n": 1, "dir": 1, "far": 1, "max": 1, "what": 1, "page": 1, "pages": 1, "stable": 1}
	var open: Array = []
	_unfilled(ThemeData.table(HorseStock.WORDS), all, open)
	_ok("STOCK", "no line asks for a mark nobody fills", open.is_empty(), str(open))
	var n := Vector3.ZERO
	_ok("STOCK", "north is north and south-east south-east", HorseStock.dir_word(n, Vector3(0, 0, -10)) == "north" and HorseStock.dir_word(n, Vector3(10, 0, 10)) == "south-east" and HorseStock.dir_word(n, Vector3(-10, 0, 0)) == "west")


func _unfilled(v: Variant, known: Dictionary, out: Array) -> void:
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			if String(k) != "doc":
				_unfilled((v as Dictionary)[k], known, out)
	elif v is Array:
		for x: Variant in (v as Array):
			_unfilled(x, known, out)
	elif String(v).format(known).contains("{"):
		out.append(v)


func _risk() -> void:
	var base := {"loose": true, "town_m": 80.0, "lawless": true, "last_theft": -1, "now": 50000}
	_ok("RISK", "loose, out of the town, lawless: at risk", bool(HorseBook.at_risk(base)["risk"]))
	for c: Array in [["loose", false, "safe"], ["town_m", 20.0, "town"], ["lawless", false, "lawful"], ["last_theft", 49000, "lately"]]:
		var d := base.duplicate()
		d[c[0]] = c[1]
		var r := HorseBook.at_risk(d)
		_ok("RISK", "%s keeps her" % c[2], not bool(r["risk"]) and String(r["why"]) == String(c[2]))
	var b := HorseBook.new()
	var turn := 3 * 1440 + 120
	_ok("RISK", "no sign, no theft", not b.was_warned(0, "bramble", turn))
	b.st(0)["sign_horse"] = "bramble"
	b.st(0)["sign_tick"] = turn - 300
	_ok("RISK", "a sign the evening before counts, for that horse and that player alone", b.was_warned(0, "bramble", turn) and not b.was_warned(0, "sale_cob", turn) and not b.was_warned(1, "bramble", turn))
	b.st(0)["sign_tick"] = turn - 30
	_ok("RISK", "planted: a sign half an hour before is no warning", not b.was_warned(0, "bramble", turn))
	b.st(0)["sign_tick"] = turn - 5 * 1440
	_ok("RISK", "an old sign is forgotten", not b.was_warned(0, "bramble", turn))
	_ok("RISK", "the night turns at two", HorseBook.night_of(1440 + 119) == 0 and HorseBook.night_of(1440 + 120) == 1)


func _save() -> void:
	var b := HorseBook.new()
	b.st(0)
	_ok("SAVE", "nothing to tell writes nothing", b.to_dict(0).is_empty() and b.to_dict(1).is_empty())
	b.set_other(0, "own_factor", {"st": "taken", "ev": 77, "tick": 1234, "known": true, "named": true, "asked": 1300, "times": 2, "paid": true})
	b.st(0)["bags"]["bramble"] = true
	b.st(0)["theft"] = {"horse": "bramble", "tick": 9000, "at": [100, -20], "den": [150, 60], "told": true, "vouched": false, "found": false}
	b.st(0)["last_theft"] = 9000
	b.st(0)["active"] = "own_factor"
	var d := b.to_dict(0)
	var j: Dictionary = JSON.parse_string(JSON.stringify(d))
	var b2 := HorseBook.new()
	b2.from_dict(0, j)
	_ok("SAVE", "the book comes back as it was", RealmRng.canonical_json(b2.to_dict(0)) == RealmRng.canonical_json(d), str(b2.to_dict(0)))
	_ok("SAVE", "for that player alone", b2.to_dict(1).is_empty())
	j["others"]["nobody_knows"] = {"st": "taken"}
	j["theft"] = {"horse": "nobody_knows"}
	j["bags"] = [1, 2]
	b2.from_dict(0, j)
	_ok("SAVE", "planted: a horse nobody has heard of, bags that are no table: left out", not (b2.st(0)["others"] as Dictionary).has("nobody_knows") and b2.theft(0).is_empty() and (b2.st(0)["bags"] as Dictionary).is_empty())
	_ok("SAVE", "a slot from before opens; goods that are no table are refused", ValleyMountSave.validate({"schema_version": 1, "horses": []}) == "" and ValleyMountSave.validate({"schema_version": 1, "horses": [], "goods": 3}) != "")


## A horse on an endless flat: her gallop after ten seconds and what it cost her.
func _gallop(id: String, laden := 0.0) -> Dictionary:
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.setup(id, HorseTerrain.new(null), false)
	hb.laden = laden
	hb.set_physics_process(false)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, 0.0)
	for i in 300:
		hb._step(Vector3(0, 0, 1), true, false, 1.0 / 30.0, false)
	var out := {"speed": hb.speed, "spent": 100.0 - hb.stamina}
	hb.free()
	return out


func _body() -> void:
	var plain := _gallop("bramble")
	var runner := _gallop("sale_runner")
	var cob := _gallop("sale_cob")
	_ok("BODY", "the runner is quicker, the cob slower, than the plain mare", float(runner["speed"]) > float(plain["speed"]) + 0.5 and float(cob["speed"]) < float(plain["speed"]) - 0.5, "%s %s %s" % [runner, plain, cob])
	_ok("BODY", "the cob spends less wind", float(cob["spent"]) < float(plain["spent"]))
	var full := _gallop("bramble", 1.0)
	_ok("BODY", "full bags cost her a quarter more wind, not her pace", float(full["speed"]) == float(plain["speed"]) and absf(float(full["spent"]) / float(plain["spent"]) - 1.25) < 0.01, "%s" % full)
	_ok("BODY", "one of the plain breed rides to the last bit as she does", str(_gallop("own_knight")) == str(plain))
