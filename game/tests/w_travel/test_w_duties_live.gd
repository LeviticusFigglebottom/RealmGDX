extends "res://tests/w_travel/test_w_travel_live.gd"
## Cloud W: a town's duties by role (TownDuties; lead, INBOX_W 2026-12-23 08:01 ET), the wide country on, from New Journey.
##   TD1  every generated town of the country has a house for each duty of towns/duties.json (forge, kitchen, still)
##   TD2  by the waystone's trip to another town; at the house that serves as its forge E opens the house's card with the row
##   TD3  the row opens the forge's card in that house's name, with orders to its own smith and without the walk to the home anvil
##   TD4  stock bought, a knife made and sold there: the coin is his, and the books are that town's, not home's
##   TD6  a piece ordered there bears that town's smith's name when it is fetched, and home's smith knows of no order
##   TD7  a loan lapses while he is in that town: the counting house's man comes out of the house that does the counting
##        there, walks up to him and speaks
##   TD8  planted: a house that sends nobody is caught by TD7's check
##   TD5  planted: with the row's kinds emptied the town has no forge, and TD1's count says so
##   godot --headless --path game --script res://tests/w_travel/test_w_duties_live.gd


func _run() -> void:
	print("== W duties: the forge, the kitchen and the still in another town, by role ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_duties_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	OS.set_environment("REALM_REGION", "1")
	var la := _make_launcher("d")
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0)
	var v: LivingValley = j.get("valley") as LivingValley
	_gate("TD0", v != null, "New Journey boots the valley, the country on")
	if v != null:
		await _dismiss_start_question(v)
		await _frames(10)
		await _duties(v)
	la.return_to_menu()
	await _frames(3)
	_rm_tree(_tmp_root)
	print("W_DUTIES_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


static func _lacking(tl: TownLife, v: LivingValley) -> Array:
	var out: Array = []
	for t: Dictionary in tl.towns(v):
		var sid := int((t["town"] as Dictionary).get("settlement_id", 0))
		if sid == 0:
			continue
		for r: Dictionary in TownDuties.rows():
			if r.has("station") and not bool(TownDuties.at(tl, v, sid, String(r["id"]))["ok"]):
				out.append("%s: %s" % [String((t["town"] as Dictionary)["name"]), String(r["id"])])
	return out


func _duties(v: LivingValley) -> void:
	var s := v.session
	var slot := v.local_slot
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var twin := TownLife.new()
	twin.add_handler("twice", TownDuties.new())
	twin.add_handler("twice", TownDuties.new())
	_gate("TD0", tl.name_clashes.is_empty() and twin.name_clashes.size() == 1, "no two parts of town life share a name (planted: two that do are told)", str(tl.name_clashes))
	var towns := tl.towns(v).filter(func(t: Dictionary) -> bool: return int((t["town"] as Dictionary).get("settlement_id", 0)) != 0)
	var lack := _lacking(tl, v)
	for t: Dictionary in towns:
		print("    %s (%s): %s" % [t["town"]["name"], t["town"].get("tier", ""), ", ".join(TownDuties.rows().map(func(r: Dictionary) -> String:
			var h := TownDuties.house_of(tl, v, String(t["town"]["sid"]), String(r["id"]))
			return "%s by %s" % [r["id"], h.get("kind", "nobody")]))])
	_gate("TD1", towns.size() >= 2 and lack.is_empty(), "each of %d towns has a house for every duty" % towns.size(), str(lack))
	_set_purse(v, 1200)
	var idx := -1
	var forge := {}
	for i in range(1, s.valley_map.hamlets.size()):
		forge = TownDuties.at(tl, v, int((s.valley_map.hamlets[i] as Dictionary)["settlement_id"]), "forge") if v.world.hamlet_in_country(i) else {}
		if bool(forge.get("ok", false)):
			idx = i
			break
	if idx < 0:
		_gate("TD2", false, "a town with a forge can be travelled to")
		return
	var home_sid := s.active_settlement_id
	var rt := ValleyRoadTravel.find(v)
	await _trip_via_waystone(v, idx)
	await _settle_road(v, rt, slot)
	var sid := int((s.valley_map.hamlets[idx] as Dictionary)["settlement_id"])
	# by day, so that the house is open
	for _i in 30:
		var h := posmod(ValleyOrientation.visible_minute(v), 1440) / 60
		if h >= 8 and h < 15:
			break
		ValleyOrientation.pass_minutes(v, 60)      # the clock he sees with the Chronicle: a smithy keeps its hours by it
		await _frames(2)
	forge = TownDuties.at(tl, v, sid, "forge")
	var at: Vector3 = forge["pos"]
	await _stand(v, at + Vector3(0.0, 0.0, 1.0), at)
	await _press_action(&"interact")
	await _answer_the_official(v, {"use": at + Vector3(0.0, 0.0, 1.0), "pos": at})
	var ids := _card_ids(v)
	_gate("TD2", s.active_settlement_id == sid and "service:forge" in ids, "in %s, E at %s opens its card with the forge's row" % [s.settlement_name(sid), forge["name"]], str(ids))
	_click(v, "service:forge")
	await _frames(4)
	var cs := ValleyCraftStations.of(v)
	ids = _card_ids(v)
	_gate("TD3", cs.is_open() and cs.open_station == "forge" and _card_text(v).contains(String(forge["name"])) and "make" in ids and "order:open" in ids,
		"the forge's card opens in the house's name, and its smith takes orders", "%s | %s" % [str(ids), _card_text(v).left(120)])
	var sc := StationCraft.of(s)
	var p0 := s.purse.coin(slot)
	_click(v, "buy")
	await _frames(3)
	var t0 := ValleyOrientation.visible_minute(v)      # the walked clock: the Chronicle may still be coming after it
	_click(v, "make")
	await _frames(6)
	var made := sc.last_by_slot.get(slot, {}) as Dictionary
	_click(v, "sell")
	await _frames(4)
	var took := ValleyOrientation.visible_minute(v) - t0
	var there: Dictionary = (sc.buyers.get(str(sid), {}) as Dictionary).get("forge", {})
	var home: Dictionary = (sc.buyers.get(str(home_sid), {}) as Dictionary).get("forge", {})
	_gate("TD4", int(made.get("item_id", 0)) != 0 and int(there.get("spent_cp", 0)) > 0 and home.is_empty() and took >= 110 and took <= 130,
		"a knife made and sold there, in that town's books", "purse %d -> %d, there %s, home %s, took %d min" % [p0, s.purse.coin(slot), str(there), str(home), took])
	_click(v, "order:open")
	await _frames(3)
	_click(v, "order:place")
	await _frames(3)
	var mine := sc.orders_of(s, slot)
	v.living_clock.call(&"advance_minutes", 2 * 1440)
	v.living_clock.call(&"flush_jobs")
	await _frames(6)
	cs.close()
	await _frames(3)
	var iid := 0
	if not mine.is_empty():
		var res := s.submit_sim_command(slot, &"station_collect", {"station": "forge", "order_id": int(mine[0]["commission_id"])})
		iid = int((res.get("result", {}) as Dictionary).get("item_id", 0))
	var got: ItemModel = s.m9_world.item_ledger.get_item(slot, iid) if iid != 0 else null
	s.slot_locations[slot] = home_sid
	var at_home := sc.orders_of(s, slot).size()
	s.slot_locations[slot] = sid
	_gate("TD6", mine.size() == 1 and got != null and got.maker_name == String(forge["keeper"]) and at_home == 0, "a piece ordered of the smith there bears the smith's name",
		"%d order, by '%s', the keeper is '%s'" % [mine.size(), got.maker_name if got != null else "nobody", forge["keeper"]])
	await _debt(v, sid, home_sid)
	var r := TownDuties.row_of("forge")
	var kinds: Array = r["kinds"]
	r["kinds"] = []
	_gate("TD5", _lacking(tl, v).size() == towns.size(), "planted: a duty no kind serves is missed in every town", "%d" % _lacking(tl, v).size())
	r["kinds"] = kinds


## The first debt's collector, once he stands before the player and speaks: where he was first seen, {} when nobody comes.
func _comes(v: LivingValley, sec: float) -> Dictionary:
	var view := v.get_node(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	var from := Vector3.INF
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		for w: Variant in view.walkers.values():
			if String((w as Object).get(&"spec").get("role", "")) == "debt" and from == Vector3.INF:
				from = (w as Object).get(&"pos")
		if view._card != null and view._card.is_open() and view._card_ref.begins_with("debt:"):
			return {"from": from, "says": String(view.card_spec(view._card_ref).get("body", ""))}
		await _frames(10)
	return {}


func _debt(v: LivingValley, sid: int, home_sid: int) -> void:
	var s := v.session
	var slot := v.local_slot
	var lent := s.submit_sim_command(slot, &"bank_loan", {"branch_id": home_sid, "principal": 200, "term_days": 7, "collateral_value": 0})
	for _d in 14:
		if not ValleyDebtCollector.debts(s, slot).is_empty():
			break
		ValleyOrientation.pass_minutes(v, 1440)      # with the Chronicle, whose days the collector keeps
		await _frames(20)
	while posmod(ValleyOrientation.visible_minute(v), 1440) / 60 != 10:
		ValleyOrientation.pass_minutes(v, 60)      # with the Chronicle, whose days the collector keeps
		await _frames(4)
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var house := TownDuties.at(tl, v, sid, "counting")
	ValleyDebtCollector.planted_nobody = true
	var nobody := await _comes(v, 6.0)
	ValleyDebtCollector.planted_nobody = false
	_gate("TD8", nobody.is_empty(), "planted: a house that sends nobody is seen to send nobody")
	var got := await _comes(v, 150.0)
	var off := (got.get("from", Vector3.INF) as Vector3).distance_to(house["pos"] as Vector3) if not got.is_empty() else -1.0
	_gate("TD7", bool(lent.get("ok", false)) and bool(house["ok"]) and off >= 0.0 and off < 12.0, "a loan lapsed, the counting house's man comes out of %s and speaks to him" % house.get("name", "no house"),
		"first seen %.1f m from its door: %s" % [off, String(got.get("says", "")).left(140)])
	var view := v.get_node(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	view._card.dismiss()
	await _frames(4)
