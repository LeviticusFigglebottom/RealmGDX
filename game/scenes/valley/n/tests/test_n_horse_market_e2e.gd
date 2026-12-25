extends SceneTree
## Lane N, the horse market by keys (docs/cloud/n/HORSE_MARKET.md): from New Journey to a town of the near country on its market day. He is
## set down in the town (code); from then on E, the card's buttons, the mounting key, F5 and F9 are his.
##   HE1 RAIL     on market day horses stand before the stable, none inside another or in a wall; the day after there are none
##   HE2 PAGE     the stable's card has the page; a hand down her legs costs a quarter of an hour and finds the fault or finds her sound
##   HE3 BOUGHT   he pays what the button says; she stands at the stable's door, is his, and is ridden
##   HE4 KEPT     F5 and F9: still his; she is not for sale any more
##   HE5 SOLD     sold back he has less than before; she is gone from him
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_n_horse_market_e2e.gd [-- seed=5]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var launcher: Object = null
var bid := ""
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


func biz() -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["bid"]) == bid:
			return b
	return {}


func part() -> TownHorses:
	return tl.handlers["horses"] as TownHorses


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


func to_stable() -> void:
	tl.put_down()
	await D.frames(3)
	await D.go_to(biz())
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(6)


func button(id: String) -> Button:
	var c: Control = v.hud_orchestrator.interaction_card
	return c.call(&"choice_button", id) as Button if c != null and bool(c.call(&"is_open")) else null


func _end() -> void:
	print("N_HORSE_MARKET_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


func _run() -> void:
	print("test_n_horse_market_e2e: a horse bought on market day")
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_horse_market")
	var j := await LJ.begin(self, "n_horse_market", "old_empire", int(args.get("seed", "5")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("HE0", false, "New Journey lays the country", str(j.get("error", "")))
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
	for b: Dictionary in tl.businesses(v):
		if bid == "" and String(b["kind"]) == "stable" and String(b["sid"]) != TownLife.VALLEY_SID:
			bid = String(b["bid"])
	if bid == "":
		_ok("HE0", false, "a place of the country has a stable")
		await _end()
		return
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	var p: Vector3 = biz()["pos"]
	LJ.stand(v, p + Vector3(3, 0, 3))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and v.world.is_held(v.player_actor):
		await physics_frame
	LJ.stand(v, p + Vector3(3, 0, 3))
	await D.frames(200)
	var sid := String(biz()["sid"])
	var md := -1
	for d in range(TownLife.today(v) + 1, TownLife.today(v) + 30):
		if md < 0 and bool(TownCity.rhythm_on(tl, v, sid, d, []).get("market_day", false)):
			md = d
	await day_to(md, 10.0)
	await D.go_to(biz())
	await D.frames(120)
	# ---- HE1
	var stood := part().at_rail.duplicate(true)
	var near := INF
	for i in stood.size():
		for k in i:
			near = minf(near, (stood[i]["pos"] as Vector3).distance_to(stood[k]["pos"]))
	await day_to(md, 10.5)
	await to_stable()
	print("NOTE %s in %s, card %s" % [biz()["name"], tl.town_of(v, sid).get("name", ""), str(D.card_ids())])
	# ---- HE2
	var look: bool = await D.click("horses:look")
	await D.frames(4)
	var ids: Array = Array(D.card_ids()).filter(func(i: String) -> bool: return i.begins_with("horses:buy:"))
	var hid := String(ids[0]).get_slice(":", 2) if not ids.is_empty() else ""
	var m0 := TownLife.now_min(v)
	var before := button("horses:buy:" + hid).text if hid != "" else ""
	var felt: bool = await D.click("horses:feel:" + hid)
	await D.frames(4)
	var after := button("horses:buy:" + hid).text if button("horses:buy:" + hid) != null else ""
	_ok("HE2", look and ids.size() == 3 and felt and TownLife.now_min(v) - m0 >= 14.0 and before != after, "the page has three horses, and a hand down her legs says more", "\"%s\" then \"%s\"" % [before, after])
	# ---- HE3
	var rx := RegEx.create_from_string(": (\\d+)").search(after)
	var cost := int(rx.get_string(1)) if rx != null else -1
	var p0 := purse()
	await D.click("horses:buy:" + hid)
	await D.frames(4)
	var paid := p0 - purse()
	await D.click("horses:back")
	await D.click("leave")
	tl.put_down()
	await D.frames(20)
	var vm := ValleyMounts.of(v)
	var hb := vm.body(v.local_slot, hid)
	var off := hb.global_position.distance_to(biz()["pos"]) if hb != null else INF
	await D.run_to(hb.global_position, hb.global_position, 1.4)
	await D.frames(10)
	var prompt := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(60)
	_ok("HE3", cost > 0 and paid == cost and (vm.owned[v.local_slot] as Dictionary).has(hid) and off < 9.0 and vm.is_mounted(v.local_slot), "%s is his for %d, stands by the door and is ridden" % [HorseStock.vars_of(hid)["name"], paid],
		"asked %d; %.1f m from the door; prompt \"%s\"" % [cost, off, prompt])
	if vm.is_mounted(v.local_slot):
		vm.dismount(v.local_slot, true)
		await D.frames(30)
	# ---- HE4
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(60)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000:
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			D.v = v
			tl = ValleyLife.of(v).provider("townlife") as TownLife
			if tl != null and not biz().is_empty():
				break
		await process_frame
	await D.frames(200)
	vm = ValleyMounts.of(v)
	await to_stable()
	await D.click("horses:look")
	await D.frames(4)
	var kept := (vm.owned.get(v.local_slot, {}) as Dictionary).has(hid)
	_ok("HE4", kept and button("horses:buy:" + hid) == null and part().at_rail.all(func(r: Dictionary) -> bool: return String(r["hid"]) != hid), "saved and loaded she is his, and nobody sells her twice", str(D.card_ids()))
	# ---- HE5
	var p1 := purse()
	var sold: bool = await D.click("horses:sell:" + hid)
	await D.frames(4)
	_ok("HE5", sold and purse() > p1 and purse() - p1 < paid and not (vm.owned.get(v.local_slot, {}) as Dictionary).has(hid) and button("horses:buy:" + hid) == null, "sold back, for less than she cost", "%d paid, %d had" % [paid, purse() - p1])
	await D.click("horses:back")
	await D.click("leave")
	tl.put_down()
	await day_to(md + 1, 11.0)
	await D.go_to(biz())
	await D.frames(150)
	_ok("HE1", stood.size() == 3 and near > 1.4 and part().at_rail.is_empty(), "three horses stand before the stable on market day, and none the day after", "%d, nearest two %.1f m apart; the day after %d" % [stood.size(), near, part().at_rail.size()])
	await _end()
