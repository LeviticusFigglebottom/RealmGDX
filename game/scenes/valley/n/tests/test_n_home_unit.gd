extends SceneTree
## Lane N home, fast unit gates (no valley): the plan data, the save record's check (with planted faults it must
## catch), the hand-stocked shop's day in HomesteadBusinessSim, and the own-bed rest in ValleySurfaces.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_home_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _run() -> void:
	print("LANE N HOME -- unit")
	_data()
	_save_check()
	_shop_day()
	_rest()
	print("N_HOME_UNIT_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _data() -> void:
	var ids := ValleyHomestead.plan_ids()
	_ok("DATA", "three plans on the board", ids == ["plot_cottage", "plot_workshop", "plot_shopfront"], str(ids))
	var good_ok := true
	var sizes_ok := true
	for pid: String in ids:
		var n := ValleyHomestead.stage_count(pid)
		var pd := ValleyHomestead.plan_def(pid)
		sizes_ok = sizes_ok and n == 4 and (pd["labour"] as Array).size() == n and (pd["days"] as Array).size() == n and ValleyHomestead.GRAMMAR_TYPE.has(pid)
		for i in n:
			for g: Variant in ValleyHomestead.stage_bill(pid, i).keys():
				good_ok = good_ok and ValleySurfaces.BASE_PRICES.has(StringName(String(g))) and String(g) in ValleyHomesteadSave.GOODS
		for k: Variant in (pd.get("shops", []) as Array):
			good_ok = good_ok and HomesteadBusinessSim.BUSINESS_TYPES.has(String(k)) and ValleySurfaces.BASE_PRICES.has(StringName(ValleyHomestead.shop_good(String(k))))
	_ok("DATA", "every plan has a bill, a wage and days per stage", sizes_ok)
	_ok("DATA", "every bill is in the market's own goods; every shop sells a market good", good_ok)
	var furn_ok := true
	for sk: Variant in (ValleyHomestead.cfg()["furnish"] as Dictionary).keys():
		var item := String(ValleyHomestead.cfg()["furnish"][sk])
		furn_ok = furn_ok and HomesteadBusinessSim.FURNISHINGS.has(item) and String(HomesteadBusinessSim.FURNISHINGS[item]["slot_type"]) == String(sk)
	_ok("DATA", "every furnishing the joiner sells fits its slot", furn_ok)
	_ok("DATA", "the words have no unfilled names", ValleyHomestead.word("buy_plot", {"price": 7}) == "Buy the plot (7)")


func _save_check() -> void:
	var good := ValleyHomesteadSave.make_slot(0, "plot_cottage", {"stone": 3}, 1, 1, "", 12)
	_ok("SAVE", "a good record passes", ValleyHomesteadSave.validate(good) == "", ValleyHomesteadSave.validate(good))
	var plants := {
		"negative pile": func(d: Dictionary) -> void: (d["pile"] as Dictionary)["stone"] = -2,
		"unknown good": func(d: Dictionary) -> void: (d["pile"] as Dictionary)["gold"] = 1,  # theme-lint: ok (planted bad id)
		"wrong schema": func(d: Dictionary) -> void: d["schema_version"] = 99,
		"site out of range": func(d: Dictionary) -> void: d["site"] = 500,
		"plan not a string": func(d: Dictionary) -> void: d["plan"] = 4,
		"fractional days": func(d: Dictionary) -> void: d["work_days"] = 1.5,
		"a piece nobody sells moved": func(d: Dictionary) -> void: d["places"] = {"throne": 1},
		"a third place": func(d: Dictionary) -> void: d["places"] = {"bed": 2},
		"places not a dictionary": func(d: Dictionary) -> void: d["places"] = ["bed"],
		"negative settlement": func(d: Dictionary) -> void: d["settlement"] = -3,
	}
	for name: String in plants.keys():
		var d := good.duplicate(true)
		(plants[name] as Callable).call(d)
		_ok("SAVE", "planted fault caught: %s" % name, ValleyHomesteadSave.validate(d) != "", ValleyHomesteadSave.validate(d))
	var moved := ValleyHomesteadSave.make_slot(0, "plot_cottage", {"stone": 3}, 1, 1, "", 12, {"bed": 1, "chest": 0})
	_ok("SAVE", "a moved bed is kept, and passes; who moved nothing keeps his old bytes", moved["places"] == {"bed": 1} and ValleyHomesteadSave.validate(moved) == "" and not good.has("places"), str(moved))
	var ad := ValleyHomesteadSave.Adapter.new()
	var bad := good.duplicate(true)
	bad["pile"] = {"stone": -1}
	_ok("SAVE", "the adapter refuses a planted bad section and keeps nothing", not bool(ad.from_dict(0, bad)["ok"]) and ad.take_restored(0).is_empty())
	_ok("SAVE", "the adapter stages a good one for the valley", bool(ad.from_dict(0, good)["ok"]) and ad.take_restored(0) == good)


func _shop_day() -> void:
	var hb := HomesteadBusinessSim.new(11)
	hb.start_homestead(0, "h", "plot_shopfront", 1, "x")
	for i in ValleyHomestead.stage_count("plot_shopfront"):
		hb.deliver_materials(0, "h", ValleyHomestead.stage_bill("plot_shopfront", i))
	_ok("SHOP", "the shopfront's bills complete it", bool(hb.state_of(0)["homesteads"]["h"]["completed"]))
	hb.open_business(0, "b", "h", "bakery", "x", 9, 0)  # theme-lint: ok (business kind id)
	hb.set_hand_stocked(0, "b")
	var b: Dictionary = hb.state_of(0)["businesses"]["b"]
	_ok("SHOP", "hand-stocked: nothing on the counter, no wholesale, shut", int(b["stock_units"]) == 0 and not bool(b["auto_restock"]) and not bool(b["open"]))
	var r0 := hb.tick_business_day(0, "b", 1)
	_ok("SHOP", "a shut shop has no day and pays no upkeep", bool(r0.get("closed", false)) and int(hb.state_of(0)["businesses"]["b"]["treasury_cp"]) == 0)
	hb.stock_business(0, "b", 30)
	hb.set_business_open(0, "b", true)
	var r1 := hb.tick_business_day(0, "b", 2)
	var e1: Dictionary = r1["ledger_entry"]
	var cap := int(HomesteadBusinessSim.BUSINESS_TYPES["bakery"]["base_capacity"])  # theme-lint: ok (business kind id)
	_ok("SHOP", "an open, stocked shop sells within its stock and capacity, no restock bought", int(e1["units_sold"]) > 0 and int(e1["units_sold"]) <= mini(30, cap) and int(e1["restock_cost_cp"]) == 0,
		str(e1))
	var hb2 := HomesteadBusinessSim.new(11)
	hb2.from_dict(0, hb.to_dict(0))
	hb2.set_business_price(0, "b", 30)
	hb.stock_business(0, "b", 30)
	hb2.stock_business(0, "b", 30)
	var cheap := int(hb.tick_business_day(0, "b", 3)["ledger_entry"]["units_sold"])
	var dear := int(hb2.tick_business_day(0, "b", 3)["ledger_entry"]["units_sold"])
	_ok("SHOP", "a dearer price sells fewer on the same day (bounded by demand)", dear < cheap, "price 9: %d, price 30: %d" % [cheap, dear])


func _rest() -> void:
	var sf := ValleySurfaces.new(5)
	var slot := sf.join_player(0, 77, 100)
	sf.set_hp(slot, 20)
	var r := sf.rest_at_home(slot, &"homestead", 8)
	var ps := sf.player_state(slot)
	var trespass := false
	for d: Dictionary in sf.deeds_log:
		if StringName(d.get("kind", &"")) == &"Trespass":
			trespass = true
	_ok("REST", "a night in your own bed: rested, full health, no inn lease, no trespass", bool(r["ok"]) and int(ps["rest_count"]) == 1 and int(ps["hp"]) == int(ps["max_hp"])
		and (ps["leases"] as Dictionary).is_empty() and not trespass)
	var bad := sf.rest_at_home(slot, &"homestead", 0)
	_ok("REST", "a planted bad length is refused", not bool(bad["ok"]))
