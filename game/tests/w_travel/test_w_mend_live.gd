extends SceneTree
## Cloud W: worn gear mended at the forge, by his own hand or the smith's (docs/cloud/w/reach/craft.md section 7; spec P26).
## Played as QA plays: New Journey, the body walked to the forge, E, card rows and page buttons.
##   MD1  gear wears where he walks: blows struck by the attack key at the valley's foes wear his own weapon; one of the fallen
##        leaves him a worn one, its tag says so, and he takes it in hand
##   MD2  the forge's card offers the mending; without iron his own hand can do nothing; with a bar it can
##   MD3  mended himself: slips of iron, an hour, cheaper than the smith; back to what his hand can do, not to its make; it
##        bites as a sound one in his hand; practice grows and brings the reach up, never above the make
##   MD4  the smith makes it whole for coin; planted: a smith who forgets to charge is caught by the same check
##   MD5  F5, F9: the wear, the mend and the slips left are as they were saved
##   MD6  mending to sell never pays, for any weapon there is; a broken one only the smith remakes; a whetstone keeps an edge
##        and does not mend a worn blade
##   godot --headless --path game --script res://tests/w_travel/test_w_mend_live.gd
const TC := preload("res://tests/w_travel/w_table_common.gd")

var p: TC
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _sc() -> StationCraft:
	return StationCraft.of(p.v.session)


func _iron() -> int:
	return p.v.session.surfaces.goods_of(p.v.local_slot, &"iron")


func _last() -> Dictionary:
	return _sc().last_by_slot.get(p.v.local_slot, {})


## The harm the weapon in his hand does, as the fight reads it.
func _bite() -> float:
	return float((p.v.weapon_loadout.get_active_loadout() as Dictionary).get("quality_mult", -1.0))


## The forge's card at its mending page, turned to the piece `iid`.
func _mending(iid: int) -> bool:
	if not await p.station("forge"):
		return false
	await p.choose("mend:open")
	for _i in 12:
		if ValleyCraftStations.of(p.v).mending == iid:
			break
		await p.choose("mend:next")
	return ValleyCraftStations.of(p.v).mending == iid


static func _paid(before: int, after: int, price: int) -> bool:
	return price > 0 and before - after == price


## Stands before a foe of the valley's own encounters and cuts at him by the attack key until he is down: the blows that went
## home. (His breath and health are kept up meanwhile: it is the wear that is looked at, not the fight.)
func _fell(id: String) -> int:
	var t: Dictionary = p.v.combat_encounters._targets_by_id[id]
	var home := 0
	for _i in 40:
		if not bool(t.get("alive", false)):
			break
		var at: Vector3 = t["pos"]
		var from := at + (p.v.player_actor.global_position - at).normalized() * 1.3 if p.v.player_actor.global_position.distance_to(at) < 3.0 else at + Vector3(0, 0, 1.3)
		p.v.world.teleport_player(p.v.player_actor, Vector3(from.x, float(p.v.world.ground_y_at(from.x, from.z)) + 0.1, from.z))
		p.v.player_actor.velocity = Vector3.ZERO
		p.v.player_actor.vitals.reset()
		await physics_frame
		_look_at(t["pos"] + Vector3(0, 0.9, 0))
		await physics_frame
		var hp := float(t["hp"])
		Input.parse_input_event(TC.LJ.action_event(&"attack", true))
		await physics_frame
		await physics_frame
		Input.parse_input_event(TC.LJ.action_event(&"attack", false))
		for _j in 50:
			_look_at(t["pos"] + Vector3(0, 0.9, 0))
			p.v.player_actor.vitals.reset()
			await physics_frame
		home += int(float(t["hp"]) < hp)
	return home


func _look_at(at: Vector3) -> void:
	var ray: Dictionary = p.v._player_aim_ray()
	var to := (at - (ray["origin"] as Vector3)).normalized()
	var f := (ray["forward"] as Vector3).normalized()
	p.v.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
	p.v.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


## The most worn weapon he carries that is not broken.
func _worst() -> ItemModel:
	for it: ItemModel in _sc().mendable(p.v.session, p.v.local_slot):
		if GearCatalog.kind(it) == &"weapon" and not MendRules.broken(it):
			return it
	return null


func _run() -> void:
	p = TC.new(self, "mend")
	var b: Dictionary = await p.boot_life("")
	if not bool(b.get("ok", false)):
		_ok("MD0", false, "a New Journey begins", str(b))
		quit(1)
		return
	var slot := p.v.local_slot
	await p.sleep_flagon()
	var mine := p.v.valley_gear.gear.in_hand()
	print("    in hand: %s; purse %d" % [mine.display_name if mine != null else "nothing", p.purse()])

	# ---- the wear, by the attack key; and what the fallen carried
	var before := MendRules.share_left(mine) if mine != null else 1.0
	var home := 0
	var fallen := 0
	for t: Dictionary in p.v.combat_encounters._all_targets():
		if fallen >= 5 or String(t.get("kind", "")) in ["dummy", "duelist", "stag", "wolf"] or bool(t.get("friendly", false)) or not bool(t.get("alive", false)):
			continue
		var n := await _fell(String(t["id"]))
		home += n
		if bool(t.get("alive", false)):
			print("    %s still stands after %d" % [t["id"], n])
			continue
		fallen += 1
		for _i in 30:
			await physics_frame
		await p.run_to(t["pos"], 0.8)
		TC.LJ.face(p.v, t["pos"])
		await p.frames(3)
		var what := p.v.interact_prompt()
		await p.press(&"interact")
		await p.close_all()
		print("    %s (%s) down after %d blows; %s; %s" % [t["id"], t["kind"], n, what, p.toast().replace("\n", " | ")])
		if _worst() != null and String(_worst().condition["state"]) != "sound":
			break
	_ok("MD1", mine != null and home > 0 and MendRules.share_left(mine) < before, "blows that go home wear what he strikes with", "%d blows on %d foes: %.3f of its make" % [home, fallen, MendRules.share_left(mine) if mine != null else 0.0])
	var spear := _worst()
	_ok("MD1", spear != null and String(spear.condition["state"]) != "sound" and spear != mine, "one of the fallen leaves him a worn weapon", "%s %s" % [spear.display_name if spear != null else "none", spear.condition if spear != null else {}])
	if spear == null:
		await _finish()
		return
	var page := await p.look_at_thing(spear.item_id)
	if page != null:                         # its tag, and in the hand it goes ("Take in hand")
		var said := p.tag_text(page)
		_ok("MD1", said.containsn("worn"), "its tag says so", said.left(200))
		(page._card_box.find_child("EquipActionButton", true, false) as Button).pressed.emit()
		await p.frames(4)
	await p.close_all()
	await p.frames(6)
	_ok("MD1", p.v.valley_gear.gear.in_hand() == spear, "he takes it in hand")
	var id := spear.item_id
	var make := int(spear.condition["max_durability_hits"])
	var bite0 := float(GearCatalog.moveset(spear)["base_damage"])
	var lo0 := _bite()

	var up := await _mending(id)
	_ok("MD2", up and String(p.row("mend:next").get("text", "")).containsn(spear.display_name) and not bool(p.row("mend:self").get("on", true)) and _iron() == 0, "the forge's card: the worst piece first; no iron, no mending by hand", str(p.read_card().get("choices", [])))
	var smith_cp := MendRules.smith_price(spear, float(_sc().town_cost(p.v.session, {"goods": {"iron": 1}, "flora": {}})) / 8.0)
	var slip_cp := float(_sc().town_cost(p.v.session, {"goods": {"iron": 1}, "flora": {}})) / 8.0
	# He earns the iron: the smithy's own day labour until he can pay for a bar (the Market page's command).
	var price := p.v.session.surfaces.buy_price(&"iron")
	var shifts := 0
	while p.purse() < price + smith_cp + 5 and shifts < 12:
		p.v.session.submit_sim_command(slot, &"work_shift", {"workplace": "smithy"})
		shifts += 1
		await p.sleep_flagon()
	p.v.session.submit_sim_command(slot, &"buy", {"item": "iron", "qty": 1})
	_ok("MD2", _iron() == 1, "a bar of iron, earned and bought", "%d shifts, iron %d, purse %d" % [shifts, _iron(), p.purse()])

	await _mending(id)
	var hint := String(p.row("mend:self").get("hint", ""))
	var reach := MendRules.reach_of(_sc().hand_of(p.v.session, slot, "forge"))
	var slips := 8 - MendRules.slips_for(spear)
	var skill0 := _sc().skill_of(slot, "forge")
	var c0 := p.purse()
	var t0 := p.fine_tick()
	await p.choose("mend:self")
	var note := String(p.read_card().get("notice", ""))
	var left := MendRules.share_left(spear)
	_ok("MD3", bool(_last().get("ok", false)) and _iron() == 0 and int(_last().get("slips_left", 0)) == slips and p.purse() == c0 and p.fine_tick() - t0 >= 50, "mended by his own hand: slips of a bar and an hour", "%s | %s" % [hint, note])
	_ok("MD3", absf(left - reach) < 0.01 and left < 0.99 and note.contains("mended"), "to what his hand can do, not to its make", "%.2f of its make, reach %.2f" % [left, reach])
	_ok("MD3", slip_cp < float(smith_cp), "cheaper than the smith", "a slip %.1f, the smith %d" % [slip_cp, smith_cp])
	await p.close_all()
	await p.frames(4)
	_ok("MD3", float(GearCatalog.moveset(spear)["base_damage"]) > bite0 and _bite() > lo0, "it bites as a sound one in the hand again", "damage %.1f -> %.1f, loadout %.2f -> %.2f" % [bite0, GearCatalog.moveset(spear)["base_damage"], lo0, _bite()])
	_ok("MD3", _sc().skill_of(slot, "forge") > skill0 and MendRules.reach_of(55.0) > reach and MendRules.reach_of(100.0) <= 1.0, "practice brings the reach up, never above the make", "%.2f, %.2f, %.3f" % [reach, MendRules.reach_of(55.0), MendRules.reach_of(100.0)])

	# ---- saved here
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_mend.rlmsav")
	await p.press(&"quick_save")
	await p.frames(4)

	# ---- the smith, honest and planted
	await _mending(id)
	var asks := MendRules.smith_price(spear, slip_cp)
	c0 = p.purse()
	await p.choose("mend:smith")
	var c1 := p.purse()
	note = String(p.read_card().get("notice", ""))
	_ok("MD4", _paid(c0, c1, int(_last().get("paid_cp", 0))) and int(spear.condition["durability_hits"]) == make and int(spear.condition["max_durability_hits"]) == make and note.contains("smith"), "the smith makes it whole for coin", "%d -> %d, asked %d: %s" % [c0, c1, asks, note])
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(30)
	var back := p.ledger().get_item(slot, id)
	_ok("MD5", back != null and absf(MendRules.share_left(back) - left) < 0.01 and back.condition.has(MendRules.PATCHED) and int(_sc().slips_by_slot.get(slot, 0)) == slips, "F5 and F9: the wear, his own mend and the slips are as saved", "%s, slips %s" % [back.condition if back != null else {}, _sc().slips_by_slot])
	await _mending(id)
	StationCraft.planted_free_mend = true
	c0 = p.purse()
	await p.choose("mend:smith")
	StationCraft.planted_free_mend = false
	_ok("MD4", bool(_last().get("ok", false)) and not _paid(c0, p.purse(), int(_last().get("paid_cp", 0))), "planted: a smith who forgets his coin is caught", "%d -> %d" % [c0, p.purse()])
	await p.close_all()

	_rules(back, slip_cp)
	await _finish()


## MD6: the rules over every weapon there is, on things made for the purpose (not played).
func _rules(own: ItemModel, slip_cp: float) -> void:
	var led := p.ledger()
	var worst := -1.0e9
	var worst_id := ""
	var n := 0
	for w: Dictionary in WeaponLoadoutController.get_all_weapon_entries():
		for used: float in [0.45, 0.75, 1.0]:
			var it := GearMaker.make(led.data, String(w["id"]), GearMaker.context(p.v.session, 7, "rich", 600 + n), {"tier": "steel"})
			if it == null:
				continue
			n += 1
			it.condition["durability_hits"] = int(float(it.condition["max_durability_hits"]) * (1.0 - used))
			it.condition["state"] = "broken" if used >= 1.0 else ("damaged" if used >= 0.7 else "worn")
			var pays0 := float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX
			var cost := MendRules.smith_price(it, slip_cp)
			it.repair(1, "a smith", "x", 1, 1, 1.0, true)
			var gain := float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX - pays0 - float(cost)
			if gain > worst:
				worst = gain
				worst_id = "%s at %.2f" % [w["id"], used]
	_ok("MD6", n > 20 and worst <= 0.0, "paid mending to sell never pays", "%d pieces, best %s: %.1f copper" % [n, worst_id, worst])
	var g := p.v.valley_gear.gear
	own.condition["durability_hits"] = int(own.condition["max_durability_hits"] * 0.5)
	own.condition["state"] = "worn"
	var r := g.submit.call(&"repair_item", {"item_id": own.item_id}) as Dictionary
	_ok("MD6", not bool(r.get("ok", true)) and String(r.get("error", "")).contains("forge"), "a whetstone (his ledger's Mend too) does not mend a worn blade", str(r))
	if not MendRules.has_stone(led, p.v.local_slot):
		g.take_new(GearMaker.make(led.data, "whetstone", GearMaker.context(p.v.session, 7)))
	own.condition["durability_hits"] = int(own.condition["max_durability_hits"] * 0.8)
	own.condition["state"] = "sound"
	r = g.submit.call(&"repair_item", {"item_id": own.item_id})
	_ok("MD6", bool(r.get("ok", false)) and MendRules.has_stone(led, p.v.local_slot), "it keeps the edge of one in good order", str(r))
	# MD7 rust alone (an ooze's work, cloud DB): his card says a smith can clean it, so the forge offers it.
	own.condition["durability_hits"] = int(own.condition["max_durability_hits"])
	var clean := MendRules.wants_mending(own)
	own.condition["corrosion_steps"] = 2
	var wants := MendRules.wants_mending(own)
	r = own.repair(1, "his own hand", "x", 1, 1, 0.9, false)
	_ok("MD7", not clean and wants and bool(r.get("ok", false)) and int(own.condition["corrosion_steps"]) == 0 and MendRules.share_left(own) >= 1.0 and not own.condition.has(MendRules.PATCHED), "a blade with rust and no other wear is cleaned at the forge, and loses nothing by it", str(r))
	own.condition["durability_hits"] = 0
	own.condition["state"] = "broken"
	var by_hand := p.v.session.submit_sim_command(p.v.local_slot, &"station_mend", {"station": "forge", "item_id": own.item_id, "by": "self"}).get("result", {}) as Dictionary
	var by_smith := p.v.session.submit_sim_command(p.v.local_slot, &"station_mend", {"station": "forge", "item_id": own.item_id, "by": "smith"}).get("result", {}) as Dictionary
	_ok("MD6", String(by_hand.get("error", "")) == "broken" and (bool(by_smith.get("ok", false)) or String(by_smith.get("error", "")) == "short of coin"), "a broken one is the smith's to remake, not his", "%s; %s" % [by_hand, by_smith])


func _finish() -> void:
	print("W MEND: %d passed, %d failed" % [_passed, _failed])
	await p.close_journey()
	await process_frame
	quit(1 if _failed > 0 else 0)
