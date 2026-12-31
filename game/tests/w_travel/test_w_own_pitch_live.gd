extends "res://tests/w_travel/test_w_own_trade_live.gd"
## Cloud W (the lead, 30 December, for the second month): a stall of his own in the square, let by the week, kept by a hired hand
## (docs/cloud/w/reach/own_trade.md 6). New Journey, "The Open World", seed 11, a newcomer's purse; E, clicks, F5 and F9.
##   PI1  the first morning at the shop: the place on the square is offered, and his purse pays it
##   PI2  it stands at the market cross and answers E; its rent is on its page
##   PI3  he hires somebody, who stands behind it by day
##   PI4  F5 and F9 keep it: the place, the hand, the rent, the purse
##   PI5  two weeks: the till has the takings less wage and levy, then the rent
##   PI6  he gives the place up, and nothing stands there
##   PI7  in a place of the country (he is SET DOWN there, his purse filled): it stands on the square clear of the long carts, answers E
##   PI9  the till falls short of the rent: the page of all he owns says how much, where and by when; he pays it there out of his purse
##   PI8  the rent unpaid: the place is let to another, and he is told
## Days between visits are passed by the living clock, not by keys.
##   godot --headless --path game --script res://tests/w_travel/test_w_own_pitch_live.gd


func _look(bid: String) -> Dictionary:
	return ((tl.handlers["own"] as TownOwn).look as Dictionary).get(bid, {})


func _run() -> void:
	p = QP.new(self, "own_pitch")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		_ok("PI0", false, "The Open World begins", str(b))
		quit(1)
		return
	await p.frames(30)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	await _morning()
	var shop := _shop()
	await _till_open(shop)
	await _visit(shop)
	await _click("own:found:valley")
	var row := _row("own:pitch:valley:general_shop")
	var purse0 := p.purse()
	_ok("PI1", bool(row.get("on", false)), "a newcomer with %d copper is offered a stall by the week" % purse0, str(row))
	await _click("own:pitch:valley:general_shop")
	var bid := "valley:own:general_shop"
	var e := TownOwn.entry(_rec(), bid)
	var stall := tl.business(p.v, bid)
	print("  its page: ", str(p.read_card()).left(900))
	var paid := purse0 - p.purse()
	var met := await _visit(stall) if not stall.is_empty() else false
	await _click("own:manage:" + bid)
	_ok("PI2", paid == int(TownOwnTrade.pitch_terms(int(e.get("wealth", 1)))["down"]) and met and int(e.get("rent", 0)) > 0 and str((p.card().get(&"_spec") as Dictionary).get("facts", [])).contains(TownOwn.word("fact_rent")),
		"it stands by the market cross and answers E", "%s, %d paid, %d a week, at %s" % [e.get("name", ""), paid, int(e.get("rent", 0)), str(e.get("pos", []))])
	await _click("own:staff:" + bid)
	var hires: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("own:hire:"))
	await _click(String(hires[0]) if not hires.is_empty() else "")
	await p.close_all()
	await p.frames(260)
	e = TownOwn.entry(_rec(), bid)
	_ok("PI3", (e.get("staff", []) as Array).size() == 1 and bool(_look(bid).get("minded", false)), "somebody hired stands behind it", "%s; %s" % [str(e.get("staff", [])), str(_look(bid))])
	var before := JSON.stringify(_rec(), "", true) + str(p.purse())
	await p.press(&"quick_save")
	await p.frames(10)
	(_rec()["owned"] as Dictionary).erase(bid)
	await p.press(&"quick_load")
	await p.frames(60)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	_ok("PI4", before == JSON.stringify(_rec(), "", true) + str(p.purse()) and TownOwnTrade.pitch_in(_rec(), "valley") == bid, "a quick save and load keep it")
	await _pass_days(21)
	await _morning()
	stall = tl.business(p.v, bid)
	await _visit(stall)
	await _click("own:manage:" + bid)
	e = TownOwn.entry(_rec(), bid)
	var led: Array = e.get("ledger", [])
	var rents := led.filter(func(w: Dictionary) -> bool: return int(w["rent"]) == int(e["rent"])).size()
	_ok("PI5", led.size() >= 3 and rents >= 1 and int((led[1] as Dictionary)["takings"]) > 0, "three weeks on the square, the rent out of the till since the third", "till %d; %s" % [int(e.get("till", 0)), str(led)])
	print("  its book: ", String(p.read_card().get("body", "")).left(700))
	await _click("own:collect:" + bid)
	await _click("own:leave:" + bid)
	await _click("own:leave_yes:" + bid)
	await p.frames(260)
	_ok("PI6", not TownOwn.owns(_rec(), bid) and tl.business(p.v, bid).is_empty() and _look(bid).is_empty() and ValleyGroundedProps.of(p.v).get_node_or_null("OwnStallBody") == null, "given up, nothing stands there")
	await _country()
	print("W_OWN_PITCH: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _country() -> void:
	var host := {}
	for t: Dictionary in tl.towns(p.v):
		var sid := String(t["town"]["sid"])
		if sid == TownLife.VALLEY_SID or not host.is_empty():
			continue
		for b: Dictionary in t["businesses"]:
			if String(b["kind"]) == (tl.handlers["own"] as TownOwn)._host_kind(tl, p.v, sid):
				host = b
	if host.is_empty():
		_ok("PI7", false, "a country place with a town hall or a shop")
		return
	var sid := String(host["sid"])
	p.v.world.teleport_player(p.v.player_actor, (host["pos"] as Vector3) + Vector3(0, 0.1, 1.4))
	await p.set_down()
	p.v.session.surfaces.credit_coin(p.v.local_slot, 300)
	p.v.session.purse.reconcile(p.v.local_slot)
	await _till_open(host)
	var met := await _visit(host)
	await _click("own:found:" + sid)
	var rows: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("own:pitch:"))
	print("  %s, %s: %s" % [host["name"], host["town"], str(_ids())])
	await _click(String(rows[0]) if not rows.is_empty() else "")
	var bid := TownOwnTrade.pitch_in(_rec(), sid)
	var e := TownOwn.entry(_rec(), bid)
	var stall := tl.business(p.v, bid)
	var at := Vector2.INF
	var clear := true
	if (e.get("stall", []) as Array).size() == 3:
		at = Vector2(float(e["stall"][0]), float(e["stall"][1]))
		for rec: Dictionary in SettlementServices.design_of(p.v).settlement_recs:
			if "s%d" % int(rec.get("settlement_id", 0)) == sid:
				for q: Vector2 in RoadDays.spots(rec):
					clear = clear and q.distance_to(at) > 3.2
	var answers := await _visit(stall) if not stall.is_empty() else false
	await p.close_all()
	await p.frames(260)
	_ok("PI7", met and bid != "" and answers and clear and not _look(bid).is_empty(), "his stall stands on the square of %s and answers E" % host.get("town", "?"), "%s at %s, drawn %s" % [e.get("name", ""), str(at), str(_look(bid))])
	e["rent"] = 90                                   # more than this till can pay
	for _d in 42:
		if int(e.get("owed", 0)) > 0 or e.has("lost"):
			break
		await _pass_days(1)
	e = TownOwn.entry(_rec(), bid)
	var owed := int(e.get("owed", 0))
	var rows2 := TownOwnTrade.holdings(p.v.session, p.v.local_slot).filter(func(r: Dictionary) -> bool: return r["id"] == "stall:" + bid)
	var urgent := String((rows2[0] as Dictionary)["urgent"]) if not rows2.is_empty() else ""
	p.v.session.surfaces.credit_coin(p.v.local_slot, 100)
	p.v.session.purse.reconcile(p.v.local_slot)
	stall = tl.business(p.v, bid)
	await _visit(stall)
	await _click("own:manage:" + bid)
	var had := p.purse()
	await _click("own:rent:" + bid)
	e = TownOwn.entry(_rec(), bid)
	var after := TownOwnTrade.holdings(p.v.session, p.v.local_slot).filter(func(r: Dictionary) -> bool: return r["id"] == "stall:" + bid)
	_ok("PI9", owed > 0 and urgent.contains(str(owed)) and had - p.purse() == owed and int(e.get("owed", 1)) == 0 and after.size() == 1 and String((after[0] as Dictionary)["urgent"]) == "",
		"the rent the till fell short of is told on his page, and paid at the stall", "%d owed; %s; paid %d" % [owed, urgent, had - p.purse()])
	e["rent"] = 5000                                 # a week no till can pay
	await _pass_days(35)
	var lost := not TownOwn.owns(_rec(), bid)
	await _till_open(host)
	await _visit(host)
	var told := String(p.read_card().get("body", ""))
	_ok("PI8", lost and told.contains("let to another") and _look(bid).is_empty(), "the rent unpaid, the place is let to another, and he is told", told.left(300))
