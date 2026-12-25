extends SceneTree
## Lane N, the horse market by keys (docs/cloud/n/HORSE_MARKET.md): from New Journey to a village of the near country on its market day. He is
## set down where its road comes in (code); from then on E, the card's buttons, the mounting key, F5 and F9 are his.
##   HE1 RAIL     on market day horses stand beside the road, none inside another or in a wall; the day after there are none
##   HE2 PAGE     E beside them opens the dealer's page; a hand down her legs costs a quarter of an hour and finds the fault or finds her sound
##   HE3 BOUGHT   he pays what the button says; she is led out to the road, is his, and is ridden; the key beside her is hers
##   HE4 KEPT     F5 and F9: still his; she is not for sale any more
##   HE5 SOLD     sold back he has less than before; she is gone from him
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_n_horse_market_e2e.gd [-- seed=5]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var launcher: Object = null
var rec := {}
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


func arrive() -> void:
	var a: Vector2 = rec["arrival"]
	await D.run_to(Vector3(a.x, 0.0, a.y))
	await D.frames(120)


## Up to the horse at `i` of the row, and E.
func to_horse(i: int) -> void:
	tl.put_down()
	await D.frames(3)
	var p: Vector3 = part().at_rail[i]["pos"]
	await D.run_to(p, p, 1.9)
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
	for r: Dictionary in v.world.region.design.settlement_recs:
		if rec.is_empty() and int((TownHorses.doc()["many"] as Dictionary).get(String(r.get("tier", "")), 0)) > 0 and int(r["settlement_id"]) != 0:
			rec = r
	if rec.is_empty():
		_ok("HE0", false, "the country has a village")
		await _end()
		return
	var many := int((TownHorses.doc()["many"] as Dictionary)[String(rec["tier"])])
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	var p := Vector3((rec["arrival"] as Vector2).x, 0.0, (rec["arrival"] as Vector2).y)
	LJ.stand(v, p)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and v.world.is_held(v.player_actor):
		await physics_frame
	LJ.stand(v, p)
	await D.frames(200)
	var sid := "s%d" % int(rec["settlement_id"])
	var md := -1
	for d in range(TownLife.today(v) + 1, TownLife.today(v) + 30):
		if md < 0 and bool(TownCity.rhythm_on(tl, v, sid, d, []).get("market_day", false)):
			md = d
	await day_to(md, 10.0)
	await arrive()
	# ---- HE1
	var stood := part().at_rail.duplicate(true)
	var near := INF
	for i in stood.size():
		for k in i:
			near = minf(near, (stood[i]["pos"] as Vector3).distance_to(stood[k]["pos"]))
	print("NOTE %s, a %s, day %d: %s" % [rec["name"], rec["tier"], md, str(stood)])
	if stood.is_empty():
		_ok("HE1", false, "horses stand beside the road on market day", str(tl.rhythm_at(v, sid)).left(200))
		await _end()
		return
	await to_horse(0)
	# ---- HE2
	print("NOTE card %s" % str(D.card_ids()))
	var ids: Array = Array(D.card_ids()).filter(func(i: String) -> bool: return i.begins_with("horses:buy:"))
	var hid := String(ids[0]).get_slice(":", 2) if not ids.is_empty() else ""
	var m0 := TownLife.now_min(v)
	var before := button("horses:buy:" + hid).text if hid != "" else ""
	var felt: bool = await D.click("horses:feel:" + hid)
	await D.frames(4)
	var after := button("horses:buy:" + hid).text if button("horses:buy:" + hid) != null else ""
	_ok("HE2", ids.size() == many and felt and TownLife.now_min(v) - m0 >= 14.0 and before != after, "E opens the dealer's page, and a hand down her legs says more", "\"%s\" then \"%s\"" % [before, after])
	# ---- HE3
	var rx := RegEx.create_from_string(": (\\d+)").search(after)
	var cost := int(rx.get_string(1)) if rx != null else -1
	var p0 := purse()
	await D.click("horses:buy:" + hid)
	await D.frames(4)
	var paid := p0 - purse()
	await D.click("leave")
	tl.put_down()
	await D.frames(20)
	var vm := ValleyMounts.of(v)
	var hb := vm.body(v.local_slot, hid)
	var off := INF
	for r2: Dictionary in stood:
		if String(r2["hid"]) == hid and hb != null:
			off = hb.global_position.distance_to(r2["pos"])
	await D.run_to(hb.global_position, hb.global_position, 1.4)
	await D.frames(10)
	var prompt := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(60)
	_ok("HE3", cost > 0 and paid == cost and (vm.owned[v.local_slot] as Dictionary).has(hid) and off < 5.0 and prompt != TownHorses.word("look") and not prompt.contains("post") and vm.is_mounted(v.local_slot), "%s is his for %d, is led out to the road and ridden" % [HorseStock.vars_of(hid)["name"], paid],
		"asked %d; %.1f m from her place; prompt \"%s\"" % [cost, off, prompt])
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
			if tl != null:
				break
		await process_frame
	await D.frames(200)
	vm = ValleyMounts.of(v)
	await arrive()
	for i2 in part().at_rail.size():
		if not bool(part().at_rail[i2]["sold"]):
			await to_horse(i2)
			break
	var kept := (vm.owned.get(v.local_slot, {}) as Dictionary).has(hid)
	_ok("HE4", kept and button("horses:buy:" + hid) == null and v.get_node_or_null(TownHorses.NODE + "/Market_" + hid) == null, "saved and loaded she is his, and nobody sells her twice", str(D.card_ids()))
	if not bool(v.hud_orchestrator.interaction_card.call(&"is_open")):
		print("NOTE no card; prompt %s, row %s" % [v.interact_prompt(), str(part().at_rail)])
	# ---- HE5
	var p1 := purse()
	var sold: bool = await D.click("horses:sell:" + hid)
	await D.frames(4)
	_ok("HE5", sold and purse() > p1 and purse() - p1 < paid and not (vm.owned.get(v.local_slot, {}) as Dictionary).has(hid) and button("horses:buy:" + hid) == null, "sold back, for less than she cost", "%d paid, %d had" % [paid, purse() - p1])
	await D.click("leave")
	tl.put_down()
	await day_to(md + 1, 11.0)
	await arrive()
	_ok("HE1", stood.size() == many and near > 1.4 and part().at_rail.is_empty(), "%d horses stand beside the road on market day, and none the day after" % many, "%d, nearest two %.1f m apart; the day after %d" % [stood.size(), near, part().at_rail.size()])
	await _end()
