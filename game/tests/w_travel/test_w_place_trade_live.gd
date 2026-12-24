extends "res://tests/wild/test_wild_places_change.gd"
## Cloud W: the mill's trade by keys. New Journey by clicks, then walked, E and the card's buttons:
##   TL1  he lends a hand at the windmill: paid, and the card says to which town the flour goes; the Chronicle heard of it
##   TL2  the card offers a load for the market with its price and what the town would pay; bought, it is grain in the
##        purse and in the one ledger, the price paid to the copper
##   TL3  no second load that day; F5 and F9 keep that; the next day there is one again
##   TL4  no line with a state tag, a doubled article or an unfilled word; no script error
##   TL5  planted: silent as before, no word of a town and nothing sent
##   godot --headless --path game --script res://tests/w_travel/test_w_place_trade_live.gd   (exit 0 = all pass)


func _daylight(v: LivingValley) -> void:
	var h := posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0
	if h < 8.0 or h > 14.0:
		ValleyOrientation.pass_minutes(v, posmod(9 * 60 - posmod(ValleyOrientation.visible_minute(v), 1440), 1440))


func _run() -> void:
	var p := QP.new(self, "w_place_trade")
	if not await p.boot(true):
		_gate("TL0", false, "New Journey boots the valley")
		_end(p)
		return
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var mill := _place_of(pl, "windmill")
	_daylight(v)
	await p.frames(20)
	if mill == "" or not await _open(p, pl, mill):
		_gate("TL1", false, "the windmill's card opens", mill)
		_end(p)
		return
	var c0: int = p.purse()
	var h := await _press(p, pl, "help")
	var town := v.session.settlement_name(v.session.active_settlement_id)
	var sent: Dictionary = v.session.trade_flow.last
	_gate("TL1", p.purse() > c0 and String(h.get("text", "")).contains(town) and String(sent.get("good", "")) == "grain" and bool(sent.get("ok", false)),
		"a day's work at the mill is paid, and the town gets the flour", "%s | %s" % [h.get("text", ""), sent])
	if p.purse() < 200:                                    # (days of work not played)
		pl._pay(v, 200)
	var c1: int = p.purse()
	var led: ItemLedger = v.session.m9_world.item_ledger
	var g0 := v.session.surfaces.goods_of(v.local_slot, &"grain")
	var l0 := led.goods_count(v.local_slot, "grain")
	var row := ""
	for c: Dictionary in pl._place_spec(v, mill, {})["choices"]:
		if String(c["id"]) == PlaceTrade.LOAD:
			row = "%s (%s)" % [c["text"], c["hint"]]
	var b := await _press(p, pl, PlaceTrade.LOAD)
	var n := int((b.get("load", {}) as Dictionary).get("n", 0))
	_gate("TL2", n > 0 and row.contains(town) and slip(row) == "" and v.session.surfaces.goods_of(v.local_slot, &"grain") - g0 == n and led.goods_count(v.local_slot, "grain") - l0 == n
		and c1 - p.purse() == int(b["cost_cp"]), "a load of flour, paid, in the purse and the one ledger", "%s | %s | %d paid" % [row, b.get("text", ""), c1 - p.purse()])
	var two := await _press(p, pl, PlaceTrade.LOAD)
	await p.close_all()
	await p.key("F5")
	await p.frames(30)
	await p.key("F9")
	await p.frames(120)
	v = p.v
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var kept: Dictionary = {}
	var next: Dictionary = {}
	if await _open(p, pl, mill):
		kept = await _press(p, pl, PlaceTrade.LOAD)
	await p.close_all()
	ValleyOrientation.pass_minutes(v, 1440)
	_daylight(v)
	await p.frames(30)
	if await _open(p, pl, mill):
		next = await _press(p, pl, PlaceTrade.LOAD)
		v.session.trade_flow.last = {}
		PlaceTrade.planted_silent = true
		var mute := await _press(p, pl, "help")
		PlaceTrade.planted_silent = false
		_gate("TL5", not String(mute.get("text", town)).contains(town) and v.session.trade_flow.last.is_empty(), "planted: silent, no town is named and nothing sent", String(mute.get("text", "")))
	else:
		_gate("TL5", false, "the card opens the next day")
	_gate("TL3", String(two.get("refused", "")) == "today" and String(kept.get("refused", "")) == "today" and bool(next.get("ok", false)), "one load a day, kept over a load of the save",
		"%s / %s / %s" % [two.get("text", ""), kept.get("text", ""), next.get("text", "")])
	var bad := told.filter(func(t: String) -> bool: return slip(t) != "")
	_gate("TL4", bad.is_empty() and told.size() >= 5 and p.trap.count == 0, "every word whole, no script error", "%d told; %s %s" % [told.size(), bad, p.trap.lines.slice(0, 3)])
	await p.close_all()
	_end(p)
