extends "res://tests/life/test_life_law.gd"
## Cloud X, SP S26: being wanted shuts doors. After three seen thefts every stall and the smith served the thief as before.
## From New Journey, the thefts by the player's own steps and key (test_life_law's helpers).
##   WA0 a morning at the market: every keeper at a stall serves, at the board's price
##   WA1 a theft is seen and the watch holds a warrant
##   WA2 the keepers each answer by their nature: shut, dearer by half, or with a word of warning; and the smith has no work
##   WA3 where it is dear, a measure of grain costs what the card says
##   WA4 planted fault: keepers who do not look (the code before): every one of them serves as before, WA2 is red
##   WA5 quick save and quick load keep it so
##   WA6 the fine paid to the watch, every counter is open again at the old price
## The other keepers' cards are opened by their id where he stands, not walked to: the watch is seconds away.
##
## Run: godot --headless --path game --script res://tests/life/test_life_wanted.gd


## Everybody who stands behind a stall now.
func _keepers() -> Array[int]:
	var out: Array[int] = []
	var y := v.player_actor.global_position.y
	for i in int(_places().call(&"anchor_count", "market", "stall_front")):
		var k: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), dp().observers(), dp().stall_front_at(i, y), ValleyDeedsPresenter.STALL_REACH_M)
		if k != 0 and not out.has(k):
			out.append(k)
	return out


## {manner, buys, grain} of a keeper's card.
func _card_of(keeper: int) -> Dictionary:
	dp().open_stall(keeper)
	var ids := LJ.card_ids(v)
	var out := {"name": v.session.deeds.store.first_name(keeper), "manner": ValleyRegard.keeper_manner(v.session, slot, v.session.deeds.store, keeper),
		"buys": ids.has("buy_grain"), "grain": v.session.surfaces.buy_price_for(slot, &"grain")}
	LJ.StallHand.shut(v)
	dp().close_card()
	return out


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_wanted")
	v = j.get("v")
	if not _gate("WA0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", ""))):
		await _end(j, orphans)
		return
	slot = v.local_slot
	await _frames(4)
	await _rest()
	var st := await _manned_stall(_in_view)
	var who := _keepers()
	var price: int = v.session.surfaces.buy_price_for(slot, &"grain")
	var calm := who.map(_card_of)
	_gate("WA0b", not st.is_empty() and who.size() >= 2 and calm.all(func(c: Dictionary) -> bool: return bool(c["buys"]) and String(c["manner"]) == "" and int(c["grain"]) == price),
		"before it every keeper serves at the board's price", str(calm))
	if st.is_empty():
		await _end(j, orphans)
		return

	await _named_theft(st)
	var t0 := Time.get_ticks_msec()
	while not law().wanted_here(slot) and Time.get_ticks_msec() - t0 < 240000:
		await _frames(2)
	_gate("WA1", law().wanted_here(slot), "a theft is seen and the watch holds a warrant", "%.0f s" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	dp().close_card()

	who = _keepers()
	price = v.session.surfaces.buy_price_for(slot, &"grain")
	var now := who.map(_card_of)
	var shifts := int(v.session.surfaces.player_state(slot).get("shifts_worked", 0))
	v.action_forge_ask()
	await _frames(2)
	var smith: bool = not LJ.card_ids(v).has("shift_yes") and int(v.session.surfaces.player_state(slot).get("shifts_worked", 0)) == shifts
	_gate("WA2", _answered(now, price) and smith, "each keeper answers a wanted man by his nature, and the smith has no work for him", "%s smith=%s" % [str(now), str(smith)])
	print("  natures of the market: ", _natures())
	dp().close_card()

	var dear := who.filter(func(k: int) -> bool: return ValleyRegard.keeper_manner(v.session, slot, v.session.deeds.store, k) == "dear")
	if dear.is_empty():
		_gate("WA3", _dear_unit(price), "no dear keeper is at a stall today: the price rule by itself", "%d" % price)
	else:
		dp().open_stall(int(dear[0]))
		var say: int = v.session.surfaces.buy_price_for(slot, &"grain")
		var c0 := purse()
		await _press_card("buy_grain")
		_gate("WA3", c0 - purse() == say and say > price, "a dear keeper takes what his card says", "%d for %d, was %d" % [c0 - purse(), say, price])
	LJ.StallHand.shut(v)
	dp().close_card()

	ValleyRegard.planted_blind = true
	var blind := who.map(_card_of)
	ValleyRegard.planted_blind = false
	_gate("WA4", not _answered(blind, price), "planted fault caught: keepers who do not look serve him as before", str(blind))

	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	dp().close_card()
	price = v.session.surfaces.buy_price_for(slot, &"grain")
	var again := who.map(_card_of)
	_gate("WA5", law().wanted_here(slot) and _answered(again, price), "quick load: still wanted, still so answered", str(again))

	v.session.surfaces.credit_coin(slot, 400)      # days of work: the fine is not what this test checks
	v.session.deeds.arrest_choice(slot, "open")
	var paid: Dictionary = v.session.deeds.arrest_choice(slot, "pay")
	await _frames(4)
	price = v.session.surfaces.buy_price_for(slot, &"grain")
	var after := who.map(_card_of)
	_gate("WA6", not law().wanted_here(slot) and after.all(func(c: Dictionary) -> bool: return bool(c["buys"]) and int(c["grain"]) == price),
		"the fine paid, every counter is open again", "%s %s" % [str(paid.get("paid", paid)), str(after)])
	await _end(j, orphans)


## Everybody answers, and what each does is what his nature says.
static func _answered(rows: Array, price: int) -> bool:
	return not rows.is_empty() and rows.all(func(c: Dictionary) -> bool:
		match String(c["manner"]):
			"refuse": return not bool(c["buys"])
			"dear": return bool(c["buys"]) and int(c["grain"]) > price
			"warn": return bool(c["buys"]) and int(c["grain"]) == price
		return false)


func _dear_unit(price: int) -> bool:
	v.session.surfaces.risk_bp[slot] = 15000
	var up: int = v.session.surfaces.buy_price_for(slot, &"grain")
	v.session.surfaces.risk_bp.erase(slot)
	return up == ceili(float(price) * 1.5)


## How the whole town's people would meet a wanted man, were they behind a counter: {manner: names}.
func _natures() -> Dictionary:
	var out := {}
	var s: Object = v.session.deeds.store
	for id: int in (s.get(&"persons") as Dictionary):
		if not String((s.get(&"extra") as Dictionary).get(id, {}).get("key", "")).is_empty():
			var m := ValleyRegard.manner_of(s.persons[id].traits as Array)
			if not out.has(m):
				out[m] = []
			(out[m] as Array).append(s.call(&"first_name", id))
	return out
