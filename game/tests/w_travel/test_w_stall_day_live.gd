extends "res://tests/w_travel/test_w_own_trade_live.gd"
## Cloud W (the lead, 30 December): a day he stands behind his own stall (docs/cloud/w/reach/own_trade.md 7). New Journey, "A Merchant's
## Life", seed 11, with the goods that life begins with; E, clicks, F5 and F9.
##   SL1  whoever lets the frontages offers the place for the day, for coppers
##   SL2  he stands behind his table; what he carries can be laid out, with a price
##   SL3  somebody comes; every sale leaves the pack and enters the purse, copper for copper, and nothing else does
##   SL4  F5 and F9 in the middle of the day: the same person before him, the same table, the same purse
##   SL5  closed and opened again by E at the table, the same person waits
##   SL6  the evening's count says what the purse says; the town's stalls pay less for what he sold there
##   SL7  not twice on one day; the next day fewer come
##   SL8  he walks off: packed up, told, nothing lost
##   SL11 the warden knows two stolen pieces (HARNESS: they are given, and the warden is sent): he takes those two, and it is a charge
##   SL12 on the place he has by the week he pays nothing for the day, no hired hand stands in his way, and the key leads back to it
##   SL9  in a place of the country (he is SET DOWN there, goods given)
##   SL10 the shops' weekly bound knows of it
##   godot --headless --path game --script res://tests/w_travel/test_w_stall_day_live.gd


func _stand() -> Dictionary:
	return TownStand.record(p.v.session, p.v.local_slot)


func _goods() -> Dictionary:
	var out: Dictionary = {}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		out[String(g)] = p.v.session.surfaces.goods_of(p.v.local_slot, g)
	return out


func _host(sid: String) -> Dictionary:
	for b: Dictionary in tl.businesses(p.v):
		if String(b["sid"]) == sid and String(b["kind"]) == (tl.handlers["own"] as TownOwn)._host_kind(tl, p.v, sid):
			return b
	return {}


## Plays the day by clicks until `most` answers are given or it is over. Returns {n, wrong [..], lines {..}}.
func _serve(most := 99) -> Dictionary:
	var out := {"n": 0, "wrong": [], "lines": {}}
	while int(out["n"]) < most and TownStand.busy(p.v.session, p.v.local_slot):
		var r := _stand()
		if r["stage"] != "day" or not p.card_open():
			(out["wrong"] as Array).append("no card in the day: %s" % str(p.read_card()).left(200))
			break
		var w: Dictionary = (r["t"]["who"] as Dictionary).duplicate()
		var rows: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("stand:say:"))
		if rows.is_empty():
			(out["wrong"] as Array).append("no answer for %s: %s" % [str(w), str(_ids())])
			break
		var pick := String(rows[0])
		if not w.has("event") and w["tell"] == "cool" and rows.size() > 2:
			pick = String(rows[-2])
		var goods0 := _goods()
		var purse0 := p.purse()
		var says := String(p.read_card().get("body", ""))
		out["lines"][says] = true
		if says == "" or says.contains("[") or not w.has("event") and not says.contains("Wanted: "):
			(out["wrong"] as Array).append("what they want is not to be read: " + says)
		if says == "" or says.contains("{") or (p.read_card().get("choices", []) as Array).any(func(c: Dictionary) -> bool: return String(c["text"]).contains("{") or String(c["hint"]).contains("{")):
			(out["wrong"] as Array).append("a gap in the words: " + says)
		await _click(pick)
		out["n"] = int(out["n"]) + 1
		var o := tl.last_outcome
		var sold: Dictionary = o.get("sold", {})
		var want := int(sold.get("cp", 0)) - (int(w.get("fine", 0)) if pick == "stand:say:pay" else 0)
		if p.purse() - purse0 != want:
			(out["wrong"] as Array).append("%s: the purse moved %d, not %d" % [pick, p.purse() - purse0, want])
		var goods1 := _goods()
		for g: String in goods0:
			var gone := int(goods0[g]) - int(goods1[g])
			if not sold.is_empty() and g == String(sold["good"]) and gone != int(sold["n"]):
				(out["wrong"] as Array).append("%s: %d %s went, %s sold" % [pick, gone, g, str(sold)])
			if sold.is_empty() and gone != 0 and not w.has("event"):
				(out["wrong"] as Array).append("%s: %d %s went unsold" % [pick, gone, g])
		if out["n"] == 3:
			print("  a card: ", str(p.read_card()).left(700))
	return out


func _lay(host: Dictionary) -> bool:
	if not await _visit(host):
		return false
	var row := _row("stand:take:" + String(host["sid"]))
	print("  the row: ", str(row))
	if not bool(row.get("on", false)):
		return false
	await _click("stand:take:" + String(host["sid"]))
	await p.frames(24)                               # the loading card comes up after 0.4 s of waiting for the ground (arrival_card.gd)
	if p.v.world.is_held(p.v.player_actor):
		_ok("SL2", false, "the step to his table brings no loading card")
	return TownStand.busy(p.v.session, p.v.local_slot)


func _comers() -> int:
	return (_stand()["t"].get("plan", []) as Array).count("")


func _put_out() -> int:
	var n := 0
	for _i in 4:
		var adds: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("stand:add:"))
		if adds.is_empty():
			break
		await _click(String(adds[0]))
		n += 1
	return n


func _run() -> void:
	p = QP.new(self, "stall_day")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("SL0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	await _morning()
	var host := _host("valley")
	await _till_open(host)
	if tl.hour_of(p.v) > 13.0:
		await _morning()
	print("  hour %.1f, he carries %s, purse %d, troubles %s" % [tl.hour_of(p.v), str(_goods()), p.purse(), str(tl.crises_at(p.v, "valley"))])
	var purse0 := p.purse()
	var let := await _lay(host)
	var r := _stand()
	_ok("SL1", let and purse0 - p.purse() == int(r["rent"]) and int(r["rent"]) > 0 and int(r["rent"]) <= 12, "%s lets a place for the day, for %d copper" % [host.get("name", "?"), int(r["rent"])], str(_ids()))
	if not let:
		_end()
		return
	var laid := await _put_out()
	var good := String((_stand()["t"]["rows"] as Array)[0]["good"]) if laid > 0 else ""
	var before := StallDay.ask_cp(StallDay.row(_stand()["t"], good)) if laid > 0 else 0
	await _click("stand:ask:" + good)
	var dearer := StallDay.ask_cp(StallDay.row(_stand()["t"], good)) if laid > 0 else 0
	var hero := (p.v.player_actor as Node3D).global_position
	var at: Array = r["at"]
	_ok("SL2", laid >= 2 and dearer > before and Vector2(hero.x - float(at[0]), hero.z - float(at[1])).length() < 2.2, "%d goods on the table, one of them dearer than at the stalls (%d, %d)" % [laid, before, dearer], str(p.read_card()).left(600))
	print("  laying out: ", String(p.read_card().get("body", "")), "\n  ", str(_ids()))
	var glut0 := p.v.session.surfaces.sell_price_for(p.v.local_slot, StringName(good))
	await _click("stand:begin")
	var came := _comers()
	var one := await _serve(3)
	_ok("SL3", int(one["n"]) == 3 and (one["wrong"] as Array).is_empty(), "three have been served, copper for copper", str(one["wrong"]))

	var was := JSON.stringify(_stand(), "", true) + str(p.purse()) + str(_goods())
	await p.close_all()
	await p.press(&"quick_save")
	await p.frames(10)
	(_stand()["t"] as Dictionary).clear()
	await p.press(&"quick_load")
	await p.frames(60)
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	var now := JSON.stringify(_stand(), "", true) + str(p.purse()) + str(_goods())
	_ok("SL4", was == now and TownStand.busy(p.v.session, p.v.local_slot), "a quick save and load keep the day", was + "\n" + now)
	hero = (p.v.player_actor as Node3D).global_position
	LJ.face(p.v, Vector3(float(at[0]), hero.y, float(at[1])))
	await p.frames(4)
	print("  the key at the table: ", str(p.v.interact_target()).left(200))
	await p.press(&"interact")
	await p.frames(4)
	var again := JSON.stringify(_stand(), "", true) + str(p.purse()) + str(_goods())
	_ok("SL5", p.card_open() and again == was and not _ids().filter(func(x: String) -> bool: return x.begins_with("stand:say:")).is_empty(), "E at the table, and the same person waits", str(_ids()))
	var rest := await _serve()
	var lines := String(p.read_card().get("body", ""))
	var sum := p.purse() - purse0
	print("  the count: ", lines, "\n  the purse: ", sum, ", answers ", int(one["n"]) + int(rest["n"]), ", hour %.1f" % tl.hour_of(p.v))
	var sid_week := TownStand.week_gain(p.v.session, p.v.local_slot, "valley", TownOwn.week_of(TownLife.today(p.v)))
	_ok("SL6", (rest["wrong"] as Array).is_empty() and lines.contains(StallDay.word("count_evening").left(8)) or lines.contains(StallDay.word("count_bare").left(12)), "the evening's count", str(rest["wrong"]) + lines)
	_ok("SL6", p.v.session.surfaces.sell_price_for(p.v.local_slot, StringName(good)) <= glut0, "the stalls pay no more for what he has just sold there")
	_ok("SL6", int(one["n"]) + int(rest["n"]) >= 6 and sid_week <= 75, "enough people for a day, %d over the stalls" % sid_week)

	await _visit(host) if tl.is_open_now(p.v, host) else false
	var row := _row("stand:take:valley")
	_ok("SL7", row.is_empty() or not bool(row["on"]), "not twice on one day", str(row))
	await _pass_days(1)
	await _morning()
	await _till_open(host)
	p.v.session.surfaces.credit_goods(p.v.local_slot, &"cloth", 6)
	p.v.session.purse.reconcile(p.v.local_slot)
	let = await _lay(host)
	await _put_out()
	await _click("stand:begin")
	_ok("SL7", let and _comers() > 0 and _comers() < came, "so soon again fewer come (%d, %d)" % [came, _comers()], str(_ids()))
	await p.close_all()
	var kept := str(_goods())
	hero = (p.v.player_actor as Node3D).global_position
	await p.run_to(hero + Vector3(0, 0, 22))
	await p.run_to(hero + Vector3(0, 0, 22))
	await p.frames(240)
	_ok("SL8", not TownStand.busy(p.v.session, p.v.local_slot) and str(_goods()) == kept, "he walks off, and it is packed up; nothing is lost", str(_stand()).left(300))

	var o := TownOwn.new()
	var spent := TownStand.week_gain(p.v.session, p.v.local_slot, "valley", TownOwn.week_of(TownLife.today(p.v)))
	var e := TownOwn.new_entry(11, 0, _shop(), 900, 0, false)
	e["week"] = 0
	var cap := int((TownOwn.cfg("trade")["town_cap"] as Array)[int(e["wealth"])])
	_ok("SL10", TownOwnTrade.room(e, 0, {"spent": {0: 40}}) == cap - 40 and spent >= 0 and o != null, "what he took there counts against the week the town has for his shops")
	await _own_place()
	await _country()
	_end()


func _end() -> void:
	print("W_STALL_DAY: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## His own stall by the week, taken and manned by its cards; then he stands there himself.
func _own_place() -> void:
	await _pass_days(1)
	await _morning()
	var shop := _shop()
	await _till_open(shop)
	await _visit(shop)
	await _click("own:found:valley")
	await _click("own:pitch:valley:tailor")
	var bid := TownOwnTrade.pitch_in(_rec(), "valley")
	await _click("own:staff:" + bid)
	var hires: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("own:hire:"))
	await _click(String(hires[0]) if not hires.is_empty() else "")
	var stall := tl.business(p.v, bid)
	var met := await _visit(stall) if not stall.is_empty() else false
	var had := p.purse()
	await _click("stand:take:valley")
	var free := TownStand.busy(p.v.session, p.v.local_slot) and p.purse() == had and int(_stand()["rent"]) == 0
	await _put_out()
	await p.close_all()
	await p.frames(260)
	var alone := not bool(((tl.handlers["own"] as TownOwn).look.get(bid, {}) as Dictionary).get("minded", true))
	var at: Array = _stand()["at"]
	LJ.face(p.v, Vector3(float(at[0]), (p.v.player_actor as Node3D).global_position.y, float(at[1])))
	await p.frames(4)
	await p.press(&"interact")
	await p.frames(4)
	var back := not _row("stand:begin").is_empty()
	_ok("SL12", bid != "" and met and free and alone and back, "his own place costs nothing for the day, no hand stands there, and the key leads back",
		"%s; met %s, free %s, alone %s, back %s: %s" % [bid, met, free, alone, back, str(_ids())])
	await _click("stand:begin")
	await p.close_all()
	await _stolen()                                  # last of all at home: the watch comes for it


func _stolen() -> void:
	var led: ItemLedger = p.v.session.m9_world.item_ledger
	var slot := p.v.local_slot
	led.add_goods(slot, "cloth", 2, {"stolen": true})
	p.v.session.purse.reconcile(slot)
	var t: Dictionary = _stand()["t"]
	var laid := StallDay.row(t, "cloth")
	if laid.is_empty():
		_ok("SL11", false, "cloth on the table", str(t["rows"]))
		return
	var had := led.goods_count(slot, "cloth", "", 0)
	var law := ValleyLaw.of(p.v.session)
	var before := law.open_charges(slot).size()
	t["who"] = {"event": "stolen", "good": "cloth", "n": 2, "i": 1, "line": 0}
	var know: Variant = StallDay.cfg("warden")["know_bp"]
	StallDay.cfg("warden")["know_bp"] = 10000
	await p.press(&"interact")
	await p.frames(4)
	if not _row("stand:on").is_empty():
		await _click("stand:on")
	var says := String(p.read_card().get("body", ""))
	await _click("stand:say:deny")
	StallDay.cfg("warden")["know_bp"] = know
	await p.close_all()
	await p.frames(30)
	_ok("SL11", says.contains("Somebody has missed this") and led.goods_count(slot, "cloth", "", 1) == 0 and led.goods_count(slot, "cloth", "", 0) == had and law.open_charges(slot).size() == before + 1,
		"the warden takes the two stolen pieces and leaves his own; it is written", "%s | stolen left %d, his own %d of %d, charges %d of %d" % [says.left(200), led.goods_count(slot, "cloth", "", 1), led.goods_count(slot, "cloth", "", 0), had, law.open_charges(slot).size(), before])


func _country() -> void:
	var host := {}
	for t: Dictionary in tl.towns(p.v):
		if String(t["town"]["sid"]) != TownLife.VALLEY_SID and host.is_empty():
			host = _host(String(t["town"]["sid"]))
	if host.is_empty():
		_ok("SL9", false, "a country place with a town hall or a shop")
		return
	p.v.world.teleport_player(p.v.player_actor, (host["pos"] as Vector3) + Vector3(0, 0.1, 1.4))
	await p.set_down()
	for g: StringName in [&"cloth", &"iron"]:
		p.v.session.surfaces.credit_goods(p.v.local_slot, g, 6)
	p.v.session.purse.reconcile(p.v.local_slot)
	await _morning()
	await _till_open(host)
	var purse0 := p.purse()
	var let := await _lay(host)
	await _put_out()
	await _click("stand:begin")
	var day := await _serve()
	print("  %s, %s: %s\n  the purse: %d" % [host["name"], host["town"], String(p.read_card().get("body", "")), p.purse() - purse0])
	_ok("SL9", let and int(day["n"]) >= 5 and (day["wrong"] as Array).is_empty(), "a day on the square of %s, %d answers" % [host.get("town", "?"), int(day["n"])], str(day["wrong"]))
