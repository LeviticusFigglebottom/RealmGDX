extends SceneTree
## Cloud PR gate: "A Merchant's Life" begins with a trade that works while the roads are shut: a running shop in the
## walked town (TownOwn.start_shop, experiences.json `own_business`). From New Journey, the menu's own way to begin.
##   MS01 he owns one shop in the town he stands in, its keeper staying on, and his purse paid nothing for it
##   MS02 the card he begins with names it
##   MS03 two weeks of trade: the till holds coin and collecting puts it in the one purse, once
##   MS04 a save keeps the shop and does not hand him a second one
##   MS05 another way to begin (The Open World) owns nothing (planted: the grant asked of everybody)
##
##   godot --headless --path game --script res://tests/pr/test_merchant_shop.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _begin(way: String) -> LivingValley:
	var tmp := OS.get_user_data_dir().path_join("pr_shop_" + way)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, way)
	for _i in 3:
		await process_frame
	var menu := la.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.start_watch_world(5)
	menu.select_experience(way)
	var cfg: Dictionary = menu.launch_new_world()
	if not bool(cfg.get("ok", false)):
		push_error("journey: " + String(cfg.get("error", "")))
	for _i in 30:
		await process_frame
	return la.active_world as LivingValley


func _own(v: LivingValley) -> Dictionary:
	var parts: Dictionary = TownLifeLog.of(v.session).slot(v.local_slot)["parts"]
	return (parts.get("own", {}) as Dictionary).get("owned", {})


func _go() -> void:
	await process_frame
	var u = U.new("merchant_shop")
	var v := await _begin("trade")
	var owned := _own(v)
	var e: Dictionary = owned.values()[0] if owned.size() == 1 else {}
	var purse0 := int(v.session.surfaces.coin_of(v.local_slot))
	print("shop: %s | purse %d" % [str(e), purse0])
	u.check(owned.size() == 1 and int(e.get("till", -1)) == 0 and (e.get("staff", []) as Array).size() == 1 and purse0 > 0, "MS01 he owns one shop", owned.keys())
	var words: Dictionary = ValleyOrientation.of(v).way_words()
	u.check(str(words).contains(String(e.get("name", "?"))), "MS02 the card names it", words)
	ValleyOrientation.of(v).set_process(false)
	var goal := String((v.get_node("ValleyFirstHour") as ValleyFirstHour).goal())
	print("goal: ", goal)
	u.check(not goal.contains("Find work"), "MS02b his goal is not to look for work", goal)
	var tl: Object = ValleyLife.of(v).provider("townlife")
	var part: TownOwn = tl.handlers["own"]
	v.session.chronicle.call(&"advance_days", 15)
	part.sync(tl, v, part.record(v))
	var bid := String(e.get("bid", ""))
	var till := int(TownOwn.entry(part.record(v), bid).get("till", 0))
	part.choose(tl, v, tl.call(&"business", v, bid), "own_collect:" + bid)
	var got := int(v.session.surfaces.coin_of(v.local_slot)) - purse0
	part.choose(tl, v, tl.call(&"business", v, bid), "own_collect:" + bid)
	print("two weeks: till %d, collected %d, ledger %s" % [till, got, str(TownOwn.entry(part.record(v), bid).get("ledger"))])
	u.check(till > 0 and got == till and int(v.session.surfaces.coin_of(v.local_slot)) - purse0 == till, "MS03 the till pays, once", [till, got])
	var path := OS.get_user_data_dir().path_join("pr_shop.rlmsav")
	var sv := v.session.save_valley(path)
	var ld := v.session.load_valley(path)
	for _i in 20:
		part.tick(tl, v, 5.0)
	u.check(bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and _own(v).keys() == owned.keys(), "MS04 a save keeps it, and one only", [sv.get("error", ""), ld.get("error", ""), _own(v).keys()])
	v.queue_free()
	await process_frame
	var o := await _begin("sandbox")
	var none := _own(o).size()
	o.session.journey["experience"] = {"id": "trade"}
	o.session.journey["experience_business"] = ""
	var tl2: Object = ValleyLife.of(o).provider("townlife")
	(tl2.handlers["own"] as TownOwn).tick(tl2, o, 5.0)
	u.check(none == 0 and _own(o).size() == 1, "MS05 nobody else is given one; planted: asked of him, he would be", [none, _own(o).size()])
	quit(u.finish())
