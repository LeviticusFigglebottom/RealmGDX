extends SceneTree
## Lane N part land, the fast part (docs/cloud/n/reach/land.md): no valley, instant.
##   BOUND    ValleyLand.glutted_bp keeps every price within economy.price_band (and the surfaces' floor and ceiling)
##            and never more than glut_max below the board's mean, over a sweep of means, gluts and bands
##   LOOP     the glut a sale adds is capped; a day eases it and it always falls to 0 (the price comes back)
##   HABIT    the same goods day after day pay less and less, down to about half; a lot is not paid at its first unit's
##            price; a week left alone brings the price back. Planted: the rule before (half gone overnight, one price)
##   ORDERS   a neighbour's wish (ValleyOrders) comes every few days, at the good's worth, for a good the player is not
##            glutting; a promise lapses the day after its day; the record goes through the save
##   DATA     data/ai/land.json names the eight places, the tools, and every line the cards use
##   SAVE     ValleyLandSave: a slot and the shared record go through make -> JSON -> validate -> read unchanged
##   PLANTED  each check catches its fault: a glut function that ignores the band, one that never eases, a save
##            record with a fractional count and one with a wrong schema are all caught
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_land_unit.gd

const FULL := 48          # what the stalls pay for a unit of stone at four times its base (the habit's yardstick)

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("N_LAND_UNIT_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


## What is wrong with a purse rule `fn` (Callable(coin, mean, step) -> int): from empty and from double it must reach
## the mean within mean/step + 1 days and never move by more than a step.
static func purse_faults(fn: Callable, mean: int, step: int) -> Array:
	var out: Array = []
	if mean <= 0 or step <= 0:
		return ["no purse in the data"]
	for start: int in [0, mean * 2]:
		var c := start
		for d in int(mean / step) + 1:
			var nx := int(fn.call(c, mean, step))
			if absi(nx - c) > step:
				out.append("moved %d in a day" % absi(nx - c))
				break
			c = nx
		if c != mean:
			out.append("from %d it stands at %d" % [start, c])
	return out


## Violations of the price bound by `fn` (Callable(base, glut, band) -> int) over a sweep.
static func bound_violations(fn: Callable, glut_max: int) -> Array:
	var out: Array = []
	for band: float in [2.0, 3.0, 4.0, 8.0]:
		var lo := maxi(ValleySurfaces.MIN_PRICE_MULT_BP, int(ceil(10000.0 / band)))
		var hi := mini(ValleySurfaces.MAX_PRICE_MULT_BP, int(floor(10000.0 * band)))
		for base: int in [lo, 5000, 10000, 20000, hi]:
			for glut: int in [0, 300, 1500, glut_max]:
				var v := int(fn.call(base, glut, band))
				var floor_by_glut := clampi(base - base * glut_max / 10000 - 1, lo, hi)
				if v < lo or v > hi or v < floor_by_glut or v > base:
					out.append([band, base, glut, v])
	return out


## Days `fn` (Callable(before, decay) -> int) takes to ease `start` to 0, or -1 when it never does in 60 days.
static func days_to_clear(fn: Callable, start: int, decay: float) -> int:
	var g := start
	for d in 60:
		if g <= 0:
			return d
		var n := int(fn.call(g, decay))
		if n >= g and g > 0:
			return -1
		g = n
	return -1 if g > 0 else 60


## What one seller sees: `qty` units of a good brought every day for `days` days, from a clean market, each day's lot by
## `lot` (Callable(good, qty, multipliers) -> copper); the day's take as a share of the first unit's price.
static func habit(m: Dictionary, good: String, qty: int, days: int, keep: float, lot: Callable) -> Array[float]:
	var out: Array[float] = []
	var g := 0
	for _d in days:
		out.append(float(lot.call(good, qty, ValleyLand.path_of(m, good, 40000, g, qty, false, 4.0))) / float(FULL * qty))
		g = ValleyLand.glut_after_day(ValleyLand._glut_after(m, good, g, qty, false), keep, int(m.get("glut_ease_min_bp", 1)))
	return out


## Faults of the habit rule: the same goods day after day pay less and less, never under the floor; a week left alone
## brings most of the price back; a cartload is not paid at the first unit's price.
static func habit_faults(m: Dictionary, keep: float, lot: Callable) -> Array[String]:
	var out: Array[String] = []
	var few := habit(m, "stone", 3, 14, keep, lot)
	var many := habit(m, "stone", 6, 14, keep, lot)
	if few[6] > 0.75:
		out.append("three a day for a week still pay %.2f" % few[6])
	if many[13] > 0.55 or many[13] < 0.45:
		out.append("six a day for two weeks pay %.2f, not about half" % many[13])
	if habit(m, "stone", 20, 1, keep, lot)[0] > 0.8:
		out.append("a cartload of twenty pays %.2f of the first unit's price each" % habit(m, "stone", 20, 1, keep, lot)[0])
	return out


## Sixty days of one slot's orders under `glut` (Callable(good) -> int), every one promised; each brought on its second day
## while `keeps`. [record, asked goods, kinds in order, faults].
static func order_days(keeps: bool, glut: Callable) -> Array:
	var rec := {}
	var goods: Array[String] = []
	var kinds: Array[String] = []
	var bad: Array[String] = []
	var open_since := -1
	var last_end := -99
	for d in range(100, 160):
		var had: Dictionary = rec.get("order", {})
		var cands := ValleyOrders.candidates(String(rec.get("order_last", "")), "autumn", func(_k: String) -> bool: return true, glut)
		var got := ValleyOrders.turn(rec, d, cands, func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(1, 7, ValleyLand.STREAM, d, salt, lo, hi), func(_g: String) -> int: return 40)
		var o: Dictionary = rec.get("order", {})
		if got == "asked":
			if String(o["id"]) in kinds.slice(-int(ValleyOrders.cfg()["recent"])):
				bad.append("%s asked again so soon" % String(o["id"]))
			if d - last_end < int(ValleyOrders.cfg()["gap_days"]):
				bad.append("no gap before day %d" % d)
			var each := 40.0 / float(ValleyOrders.per(ValleyOrders.kind(String(o["id"]))))
			if float(o["pay"]) < floorf(each * float(o["qty"])) or float(o["pay"]) > 1.25 * each * float(o["qty"]):
				bad.append("%d for %d" % [int(o["pay"]), int(o["qty"])])
			kinds.append(String(o["id"]))
			goods.append(String(o["good"]))
			o["taken"] = 1
			open_since = d
		elif got == "lapsed":
			last_end = d
			if d != int(had["until"]) + 1:
				bad.append("lapsed on the wrong day")
		if keeps and not o.is_empty() and d >= open_since + 2:
			ValleyOrders.fulfil(rec, d)
			last_end = d
	return [rec, goods, kinds, bad]


func _run_orders() -> void:
	var pou := ValleyOrders.kind("poultice")
	var per := ValleyLand.per_measure("luxury")
	_ok("ORDERS", "a wish for bunches is met from the barn first, else by opening one measure, and nothing is lost", ValleyOrders.have(pou, 0, 3) == 3 and ValleyOrders.hand_over(pou, 3, 4) == Vector2i(0, 1)
		and ValleyOrders.have(pou, 1, 1) == per + 1 and ValleyOrders.hand_over(pou, 3, 1) == Vector2i(1, per - 2) and ValleyOrders.hand_over(ValleyOrders.kind("chimney"), 4, 9) == Vector2i(4, 9), "%d a measure" % per)
	_ok("ORDERS", "one cut of moonleaf fills it (as whole measures it took four)", int((pou["n"] as Array)[1]) <= int(FarmingFishingSim.CROPS["moonherb"]["base_yield"]) and per > int(FarmingFishingSim.CROPS["moonherb"]["base_yield"]), "")
	var free := func(_g: String) -> int: return 0
	var r := order_days(true, free)
	_ok("ORDERS", "sixty days of kept promises: a wish every few days, never one of the last five, at the good's worth", (r[3] as Array).is_empty() and (r[1] as Array).size() >= 10 and (r[1] as Array).size() <= 16
		and int((r[0] as Dictionary)["orders_done"]) >= 10, "%d asked, %s, faults %s" % [(r[1] as Array).size(), str(r[2]), str(r[3])])
	var b := order_days(false, free)
	_ok("ORDERS", "promises not kept lapse the day after, and the next wish waits its gap", (b[3] as Array).is_empty() and int((b[0] as Dictionary).get("orders_done", 0)) == 0 and (b[1] as Array).size() >= 6, "%d asked, faults %s" % [(b[1] as Array).size(), str(b[3])])
	var fishy := func(g: String) -> int: return 5000 if g == "meat_fish" else 0
	var f := order_days(true, fishy)
	_ok("ORDERS", "who sells nothing but meat is asked for other things", not (f[1] as Array).has("meat_fish"), str(f[1]))
	_ok("PLANTED", "a chooser blind to the glut asks him for meat all the same", (r[1] as Array).has("meat_fish"), str(r[1]))
	var ids := {}
	var words_ok := true
	for k: Dictionary in ValleyOrders.cfg()["kinds"]:
		ids[String(k["id"])] = true
		words_ok = words_ok and String(k["ask"]) != "" and String(k["after"]) != "" and StringName(String(k["good"])) in ValleyLand.LAND_GOODS
	_ok("ORDERS", "every wish has its words and a good the land gives", words_ok and ids.size() == (ValleyOrders.cfg()["kinds"] as Array).size(), "%d wishes" % ids.size())
	var rec := {"order": {"id": "chimney", "good": "stone", "qty": 4, "until": 2010, "pay": 170, "taken": 1}, "order_next": 2004, "orders_done": 2, "order_last": "wedding", "thanks": {"id": "wedding", "day": 2007}, "sold": {}}
	var sv := ValleyLandSave.make_slot(rec)
	var parsed: Variant = JSON.parse_string(JSON.stringify(sv))
	_ok("ORDERS", "an order survives the save, byte for byte", ValleyLandSave.validate_slot(parsed) == "" and JSON.stringify(ValleyLandSave.make_slot(ValleyLandSave.read_slot(parsed))) == JSON.stringify(sv) and int((sv["order"] as Dictionary)["taken"]) == 1)
	_ok("ORDERS", "a slot nobody has asked anything keeps its old bytes", not ValleyLandSave.make_slot({"sold": {}}).has("order"))
	(parsed["order"] as Dictionary)["qty"] = 1.5
	_ok("PLANTED", "half a measure in a saved order is refused", ValleyLandSave.validate_slot(parsed) != "")


func _run_habit(m: Dictionary) -> void:
	var keep := ValleyLand.keep_of(m, "stone", 1)
	var sf := ValleySurfaces.new()
	var lot := func(good: String, qty: int, path: PackedInt32Array) -> int:
		sf.unit_mult = func(_op: StringName, _g: StringName, _m: StringName, _bp: int, k: int) -> int: return path[k]
		return sf.trade_total(0, &"sell", StringName(good), qty)
	var f := habit_faults(m, keep, lot)
	_ok("HABIT", "the same goods day after day pay less, down to about half; a cartload is not paid at the first unit's price", f.is_empty(),
		"%s | three a day %s" % [str(f), str(habit(m, "stone", 3, 7, keep, lot).map(func(x: float) -> String: return "%.2f" % x))])
	var g := int(m.get("glut_max_bp", 3000))
	for _d in 7:
		g = ValleyLand.glut_after_day(g, keep, int(m.get("glut_ease_min_bp", 1)))
	_ok("HABIT", "a week left alone brings the price back to nine tenths", g <= 1100 and g > 0, "%d bp left" % g)
	_ok("HABIT", "a dearth and a trader's luxury ease as before (half a day)", ValleyLand.keep_of(m, "stone", -1) == 0.5 and ValleyLand.keep_of(m, "luxury", 1) == 0.5)
	_ok("PLANTED", "the old rule (half gone overnight, the lot at the first price) is caught on every count",
		habit_faults(m, 0.5, func(good: String, qty: int, path: PackedInt32Array) -> int: return ValleySurfaces._stall_pays(StringName(good), path[0]) * qty).size() == 3)
	var one := 0
	var at := 0
	for _i in 5:
		one += int(lot.call("stone", 1, ValleyLand.path_of(m, "stone", 40000, at, 1, false, 4.0)))
		at = ValleyLand._glut_after(m, "stone", at, 1, false)
	_ok("HABIT", "a lot pays what the same units sold one by one would", one == int(lot.call("stone", 5, ValleyLand.path_of(m, "stone", 40000, 0, 5, false, 4.0))) and at == ValleyLand._glut_after(m, "stone", 0, 5, false), str(one))


func _run() -> void:
	print("== lane N land: unit ==")
	var m := ValleyLand.cfg("market")
	var gmax := int(m.get("glut_max_bp", 3000))
	var real_v := bound_violations(Callable(ValleyLand, &"glutted_bp"), gmax)
	_ok("BOUND", "the glutted price stays within the band and within glut_max of the mean", real_v.is_empty(), str(real_v.slice(0, 3)))
	var capped := ValleyLand._glut_after(m, "stone", 0, 1000, false)
	_ok("LOOP", "a sale's glut is capped at glut_max", capped == gmax, "%d" % capped)
	var least := int(m.get("glut_ease_min_bp", 1))
	var eases := func(before: int, keep: float) -> int: return ValleyLand.glut_after_day(before, keep, least)
	var d := days_to_clear(eases, gmax, ValleyLand.keep_of(m, "stone", 1))
	_ok("LOOP", "a full glut eases to nothing within three weeks", d > 0 and d <= 20, "days=%d" % d)
	_run_habit(m)
	_run_orders()
	var pm := int(m.get("purse_mean_cp", 0))
	var ps := int(m.get("purse_step_cp", 0))
	_ok("PURSE", "the market's purse comes back from empty and from full to its mean, by at most a day's step", purse_faults(Callable(ValleyLand, &"purse_after_day"), pm, ps).is_empty(),
		str(purse_faults(Callable(ValleyLand, &"purse_after_day"), pm, ps)))
	_ok("PLANTED", "a purse nobody fills, and one filled at a stroke, are both caught", not purse_faults(func(c: int, _m: int, _s: int) -> int: return c, pm, ps).is_empty()
		and not purse_faults(func(_c: int, mm: int, _s: int) -> int: return mm, pm, ps).is_empty())
	_ok("LOOP", "even with no decay set the glut still falls", days_to_clear(Callable(ValleyLand, &"glut_after_day"), 50, 1.0) > 0)

	var doc := ValleyLand.data()
	var ids: Array[String] = []
	for p: Dictionary in doc.get("places", []):
		ids.append(String(p["id"]))
	_ok("DATA", "the eight places are in data", ids == ["field", "pen", "fishing", "pond", "quarry", "hunt", "buyer", "carter"], str(ids))
	var tools_ok := true
	for t: String in ["rod", "pick", "bow"]:
		tools_ok = tools_ok and int(ValleyLand.tool_row(t).get("price_cp", 0)) > 0 and String(ValleyLand.tool_row(t).get("seller", "")) != ""
	_ok("DATA", "each tool has a seller and a price", tools_ok)
	var src := FileAccess.get_file_as_string("res://scenes/valley/n/valley_land.gd")
	var re := RegEx.create_from_string("line\\(\"([a-z_]+)\"\\)")
	var missing: Array[String] = []
	for mt: RegExMatch in re.search_all(src):
		if ValleyLand.line(mt.get_string(1)) == "":
			missing.append(mt.get_string(1))
	_ok("DATA", "every line the cards use is in data", missing.is_empty(), str(missing))
	var no_model: Array[String] = []
	for p2: Dictionary in doc.get("places", []):
		for pr: Array in p2.get("props", []):
			if AiVoxelModels.model(String(pr[0])).is_empty():
				no_model.append(String(pr[0]))
	_ok("DATA", "every prop a place shows is a voxel model the game has", no_model.is_empty(), str(no_model))
	var gear := String(ValleyLand.tool_row("rod").get("gear", ""))
	_ok("DATA", "the rod is a gear FarmingFishingSim knows", FarmingFishingSim.FISHING_GEAR.has(gear), gear)

	var rec := {"tools": {"rod": true, "bow": true}, "rent_until": 2085, "hens": 2, "goats": 1, "fed_day": 2004,
		"eggs": 3, "milk": 1, "caught": 7, "dug": 4, "hunted": 1, "harvested": 12, "sold": {"meat_fish": 5, "stone": 2}}
	var sv := ValleyLandSave.make_slot(rec)
	var parsed: Variant = JSON.parse_string(JSON.stringify(sv))
	_ok("SAVE", "a slot record survives JSON and validates", parsed is Dictionary and ValleyLandSave.validate_slot(parsed) == "", ValleyLandSave.validate_slot(parsed) if parsed is Dictionary else "")
	var back := ValleyLandSave.make_slot(ValleyLandSave.read_slot(parsed))
	_ok("SAVE", "read -> make gives the same bytes", JSON.stringify(back) == JSON.stringify(sv))
	var sh := ValleyLandSave.make_shared({"day": 2004, "stock": {"fishing": 5, "quarry": 12, "hunt": 6}, "glut": {"stone": 600}, "base_bp": {"stone": 40000}})
	var psh: Variant = JSON.parse_string(JSON.stringify(sh))
	_ok("SAVE", "the shared record survives JSON and validates", psh is Dictionary and ValleyLandSave.validate_shared(psh) == "")
	_ok("SAVE", "the shared record reads back the same", JSON.stringify(ValleyLandSave.make_shared(ValleyLandSave.read_shared(psh))) == JSON.stringify(sh))

	# PLANTED faults: each check above must catch them.
	var no_band := func(base: int, glut: int, _band: float) -> int: return base * 2 - glut
	_ok("PLANTED", "a glut function that ignores the band is caught", not bound_violations(no_band, gmax).is_empty())
	var never_eases := func(before: int, _decay: float) -> int: return before
	_ok("PLANTED", "a glut that never eases is caught", days_to_clear(never_eases, gmax, 0.5) == -1)
	var bad := sv.duplicate(true)
	bad["hens"] = 1.5
	_ok("PLANTED", "a fractional count in a save is refused", ValleyLandSave.validate_slot(bad) != "")
	var bad2 := sh.duplicate(true)
	bad2["schema_version"] = 99
	_ok("PLANTED", "a save of an unknown schema is refused", ValleyLandSave.validate_shared(bad2) != "")
