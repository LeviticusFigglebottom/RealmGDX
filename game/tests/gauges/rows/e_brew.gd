extends "res://scenes/valley/tests/test_w_craft_live.gd"
## Rows P80, P77, P81, P82, G165: at the stations of Belorgard by E and the card's buttons (test_w_craft_live's hands), then in another town.
##   B1 four brews made and drunk one by one, he at 40 of 100 health: what each does to him and what the game says
##   B2 a knife for each quench and each metal: what the card of the thing says
##   B3 the same knife made in Belorgard and at another town's forge: what differs
## HARNESS: purse and herbs given; stood before the bench; health set to 40 before each cup.
##   B0 CONTROL: the same brew drunk twice does the same (else a difference between two brews says nothing).


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	_tmp_root = OS.get_user_data_dir().path_join("e_brew_tmp")
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := _make_launcher()
	await _frames(3)
	var lv: LivingValley = await _wizard_journey(launcher)
	_ok("BOOT", "New Journey boots", lv != null)
	if lv == null:
		quit(1)
		return
	await _frames(30)
	lv.enable_autosave = false
	_set_purse(lv, 6000)
	await brews(lv)
	await knives(lv)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func pack(lv: LivingValley, flora: String, n: int) -> void:
	var led: ItemLedger = lv.session.m9_world.item_ledger
	print("  herbs given: %s" % str(led.submit_command(lv.local_slot, "add_goods", {"good": flora, "qty": n, "commodity": flora, "id": flora, "count": n})).left(200))


func text(it: ItemModel) -> String:
	if it == null:
		return "(none)"
	var pr: Dictionary = it.craft_profile
	return "%s | kind %s | stats %s | buffs %s | quirks %s | look %s | food %s heal %s | origin %s" % [it.display_name, it.template_kind, str(pr.get("stats", {})).left(420), str(pr.get("buffs", pr.get("buff", ""))).left(260), str(pr.get("quirks", "")).left(160),
		str(pr.get("palette_hexes", "")).left(90), GearCatalog.food_of(it), str(GearCatalog.stat_rows(it)).left(500), str(it.craft_spec.get("culture", "")) + "/" + str(it.craft_spec.get("biome", ""))]


func brews(lv: LivingValley) -> void:
	var slot := lv.local_slot
	for _i in 3:
		await _goto(lv, "bench")
		await _choose(lv, "buy")
		ValleyOrientation.pass_minutes(lv, 1440)
		await _frames(40)
	await _goto(lv, "bench")
	print("  the bench's rows: %s" % str(_ids(lv)))
	await _choose(lv, "mode:standard")
	print("  standard: %s" % str(_ids(lv)))
	var did := {}
	for k in 5:
		var pk := ValleyCraftStations.of(lv).pick("bench")
		var r := await _choose(lv, "make")
		if not bool(r.get("ok", false)):
			await _choose(lv, "buy")
			r = await _choose(lv, "make")
		var it := _item(lv, int(r.get("item_id", 0)))
		print("  made %s: %s %s" % [str(pk), str(r).left(260), text(it)])
		if it != null:
			var a := lv.player_actor
			a.vitals.hp = 40.0
			a.vitals.stamina = 50.0
			var w0: float = float(a.vitals.get("will")) if a.vitals.get("will") != null else -1.0
			var n0 := int(lv.hud.toasts_shown)
			var u: Dictionary = lv.valley_gear.use(it.item_id)
			await _frames(4)
			print("  DRUNK %s: health 40 -> %.1f, breath 50 -> %.1f, will %.1f -> %s; %s; the screen %s (%d)" % [str(pk), a.vitals.hp, a.vitals.stamina, w0, str(a.vitals.get("will")), str(u).left(420), str((lv.hud.get(&"_status_toast_lbl") as Label).text).left(200), int(lv.hud.toasts_shown) - n0])
			did[str(pk) + str(k)] = [snappedf(a.vitals.hp - 40.0, 0.1), str(u.get("meal_line", ""))]
		await _goto(lv, "bench")
		if k == 1:
			await _choose(lv, "cycle:material")
		elif k == 2:
			await _choose(lv, "cycle:recipe")
		elif k == 3:
			await _choose(lv, "cycle:material")
	print("  what they did: %s" % str(did))
	var v: Array = did.values()
	_ok("B0", "CONTROL: the same brew twice does the same", v.size() >= 2 and str(v[0]) == str(v[1]), str(v))
	_ok("B1", "brews of other stuff do other things to him", v.size() >= 4 and v.map(func(x: Array) -> String: return str(x)).slice(1).any(func(x: String) -> bool: return x != str(v[0])), str(v))
	ValleyCraftStations.of(lv).close()


## The same piece in Belorgard and in another town of the country, by the station's own command (the card's button sends it).
func knives(lv: LivingValley) -> void:
	var slot := lv.local_slot
	var s := lv.session
	for g: String in ["iron", "timber", "luxury"]:
		_buy(lv, g, 8)
	var sid0 := s.active_settlement_id
	var first := {}
	for rec: Dictionary in s.valley_map.hamlets:
		var sid := int(rec.get("settlement_id", 0))
		if sid == 0:
			continue
		s.slot_locations[slot] = sid           # HARNESS: he is taken to stand there
		var r := s.submit_sim_command(slot, &"station_craft", {"station": "forge", "mode": "simple", "recipe": "knife", "material": "bloom"})
		var it := _item(lv, int((r.get("result", {}) as Dictionary).get("item_id", 0)))
		print("  a knife of %s: %s %s" % [s.settlement_name(sid), str(r.get("result", {}).get("error", "")), text(it)])
		if it != null:
			first[sid] = str(it.craft_profile.get("stats", {})) + str(it.craft_profile.get("palette_hexes", "")) + str(it.craft_profile.get("quirks", ""))
	s.slot_locations[slot] = sid0
	var kinds := {}
	for k: int in first:
		kinds[first[k]] = true
	_ok("B3", "knives of different towns differ", kinds.size() > 1, "%d towns, %d sorts" % [first.size(), kinds.size()])
