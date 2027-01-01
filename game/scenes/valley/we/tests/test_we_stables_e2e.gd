extends SceneTree
## Cloud WE, a country stable by keys (docs/cloud/we/stables.md): New Journey, set down (code) before a stable of the near country; then E
## and the card's buttons are his.
##   SE1 YARD     horses stand in the open by the stable's door while it is open
##   SE2 BOUGHT   E beside them opens the yard; one is looked at and bought for what the button says; she is his, and this is her stable
##   SE3 CARE     left in care and led out again by the card
##   SE4 LOAN     one is borrowed against a pledge, and given back the pledge returns less her day
##   SE5 KEPT     F5 and F9: still his, her stable still this one
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/we/tests/test_we_stables_e2e.gd [-- seed=5]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var launcher: Object = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	passed += int(cond)
	failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "" if detail == "" else " -- " + detail])


func part() -> TownStables:
	return tl.handlers[TownStables.PART] as TownStables


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func day_to(day: int, h: float) -> void:
	for _i in 90:
		var left := day * 1440.0 + h * 60.0 - TownLife.now_min(v)
		if left <= 0.5:
			break
		ValleyOrientation.pass_minutes(v, mini(720, ceili(left)))
		await D.frames(4)
	await D.frames(150)


func to(p: Vector3, near: float) -> void:
	tl.put_down()
	await D.frames(3)
	await D.run_to(p, p, near)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(6)


func button(id: String) -> Button:
	var c: Control = v.hud_orchestrator.interaction_card
	return c.call(&"choice_button", id) as Button if c != null and bool(c.call(&"is_open")) else null


func _end() -> void:
	print("WE_STABLES_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


func _run() -> void:
	print("test_we_stables_e2e")
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "we_stables")
	var j := await LJ.begin(self, "we_stables", "old_empire", int(args.get("seed", "5")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("SE0", false, "New Journey lays the country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	v.session.surfaces.credit_coin(v.local_slot, 2000)
	v.session.purse.reconcile(v.local_slot)
	var sl := v.local_slot
	var biz := {}
	for t: Dictionary in tl.towns(v):
		for b: Dictionary in t["businesses"]:
			if biz.is_empty() and TownStables.house_kind(tl, v, b) != "" and TownStables.in_yard(tl, v, b).size() >= 2:
				biz = b
	if biz.is_empty():
		_ok("SE0", false, "the country has a stable with two horses")
		await _end()
		return
	var door: Vector3 = biz["pos"]
	var at := door + Vector3(2.0, 0.0, 2.0)
	LJ.stand(v, at)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 200000 and v.world.is_held(v.player_actor):
		await physics_frame
	LJ.stand(v, at)
	await day_to(TownLife.today(v) + 1, 10.0)
	var stood := part().stands.duplicate(true)
	print("NOTE %s, %s: %s" % [biz["name"], biz["kind"], stood])
	_ok("SE1", stood.size() >= 2, "horses stand by the door of a country stable", str(stood.size()))
	if stood.is_empty():
		await _end()
		return
	await to(stood[0]["pos"], 1.9)
	print("NOTE card %s" % str(D.card_ids()))
	var hid := String(stood[0]["hid"])
	await D.click("stables:one:" + hid)
	await D.frames(3)
	var p0 := purse()
	var price: int = part()._price_of(tl, v, biz, hid)
	await D.click("stables:buy:" + hid)
	await D.frames(4)
	var vm := ValleyMounts.of(v)
	_ok("SE2", p0 - purse() == price and price > 0 and (vm.owned.get(sl, {}) as Dictionary).has(hid) and String(vm.home_words(sl, hid)["stable"]) == String(biz["name"]), "bought by the card, and this is her stable", "%d paid of %d; %s" % [p0 - purse(), price, vm.home_words(sl, hid)])
	await D.click("leave")
	await to(door, 1.2)
	var care := "service:stable:" + hid
	print("NOTE card %s" % str(D.card_ids()))
	var inn: bool = await D.click(care)
	var stalled := vm.body(sl, hid).mode == &"stabled"
	var out: bool = await D.click(care)
	_ok("SE3", inn and stalled and out and vm.body(sl, hid).mode == &"idle", "left in care and led out", "%s %s %s" % [inn, stalled, out])
	await D.click("stables:yard")
	var hid2 := ""
	for i: String in D.card_ids():
		if hid2 == "" and i.begins_with("stables:one:"):
			hid2 = i.get_slice(":", 2)
	await D.click("stables:one:" + hid2)
	var p1 := purse()
	var took: bool = await D.click("stables:hire:" + hid2)
	await D.frames(4)
	var lent := vm.is_lent(sl, hid2)
	var p2 := purse()
	var back: bool = await D.click("stables:back:" + hid2)
	await D.frames(4)
	_ok("SE4", took and lent and p2 < p1 and back and not vm.is_lent(sl, hid2) and purse() > p2 and purse() < p1, "borrowed and given back", "%d, %d, %d" % [p1, p2, purse()])
	tl.put_down()
	await D.frames(10)
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(60)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 200000:
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			break
		await process_frame
	await D.frames(200)
	vm = ValleyMounts.of(v)
	_ok("SE5", (vm.owned.get(sl, {}) as Dictionary).has(hid) and String(vm.home_words(sl, hid)["stable"]) == String(biz["name"]), "saved and loaded she is his, and her stable is hers", str(vm.owned.get(sl, {})))
	await _end()
