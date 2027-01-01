extends "res://tests/w_travel/test_w_travel_live.gd"
## Cloud W: haggling at the stalls of the country's towns (lead, INBOX_W 2026-12-23 08:01 ET: services in every town), the
## wide country on, from New Journey; in the far town E and the card's buttons.
##   FH1  a seller there has the row; the talk opens on his card with sums to offer
##   FH2  a fair offer is struck: his ware costs that much less on the card, and the purse pays what the card says
##   FH3  the next stall of the town asks the town's own price, and so does the home market
##   FH4  he does not bargain twice a day; the next day his price is as before and the row is open
##   FH5  no price struck lets him buy and sell on the spot for a gain
##   FH6  planted: a deal kept for the home counter only is caught by FH2's check
##   FH7  the town's row of stalls lays out several kinds of ware, seen on the cards; FH8 planted: the old row is caught
##   godot --headless --path game --script res://tests/w_travel/test_w_far_haggle_live.gd

var v: LivingValley
var sf: ValleySurfaces


func _run() -> void:
	print("== W far haggle: a talk moves the price in another town ==")
	_tmp_root = OS.get_user_data_dir().path_join("w_far_haggle_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	OS.set_environment("REALM_REGION", "1")
	var la := _make_launcher("h")
	await _frames(3)
	var j: Dictionary = await _wizard_journey(la, "old_empire", 11, 0)
	v = j.get("valley") as LivingValley
	_gate("FH0", v != null, "New Journey boots the valley, the country on")
	if v != null:
		await _dismiss_start_question(v)
		await _frames(10)
		sf = v.session.surfaces
		await _far()
	la.return_to_menu()
	await _frames(3)
	_rm_tree(_tmp_root)
	print("W_FAR_HAGGLE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _stalls() -> Array:
	return SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v)).filter(func(pt: Dictionary) -> bool:
		return String(pt["kind"]) == "stall" and int((pt["rec"] as Dictionary).get("settlement_id", 0)) == v.session.active_settlement_id)


## Stands before the stall and opens its card by E: the choices' ids.
func _open(pt: Dictionary) -> Array[String]:
	var at: Vector3 = pt["pos"]
	for k in 8:
		var a := TAU * float(k) / 8.0
		await _stand(v, at + Vector3(sin(a), 0.0, cos(a)) * 1.6, at)
		if v.interact_prompt().contains("Trade"):
			await _press_action(&"interact")
			await _frames(3)
			return _card_ids(v)
	return []


func _shut() -> void:
	_click(v, "leave")
	await _frames(3)


## The dearest ware he sells: its good and the sum on its button (a tenth off a cheap one rounds away to nothing).
func _ware(only := "") -> Array:
	var best: Array = ["", -1, ""]
	for id: String in _card_ids(v):
		if id.begins_with("buy:") and (only == "" or id == only):
			var words := String(StallHand.row(v, id).get("text", "")) if StallHand.is_open(v) else (_card_button(v, id).text if _card_button(v, id) != null else "")
			var rx := RegEx.create_from_string("(\\d+)(?!.*\\d)").search(words)
			var w: Array = [id.trim_prefix("buy:"), int(rx.get_string(1)) if rx != null else -1, id]
			if int(w[1]) > int(best[1]):
				best = w
	return best


func _far() -> void:
	var s := v.session
	var slot := v.local_slot
	_set_purse(v, 3000)
	var stalls: Array = []
	for i in range(1, s.valley_map.hamlets.size()):
		if not v.world.hamlet_in_country(i):
			continue
		var went := await _trip_via_waystone(v, i)
		await _settle_road(v, ValleyRoadTravel.find(v), slot)
		stalls = _stalls()
		print("  to %s: %s, %d stalls" % [s.settlement_name(int((s.valley_map.hamlets[i] as Dictionary)["settlement_id"])), "there" if bool(went.get("ok", false)) else str(went.get("error", "no trip")), stalls.size()])
		if stalls.size() >= 2:
			break
	if stalls.size() < 2:
		_gate("FH1", false, "a town with two stalls can be travelled to")
		return
	var now := posmod(ValleyOrientation.visible_minute(v), 1440)      # the road took the afternoon: he waits for the stalls to open
	if now < 8 * 60 or now > 15 * 60:
		ValleyOrientation.pass_minutes(v, posmod(9 * 60 + 30 - now, 1440))
		await _frames(60)
	var ids := await _open(stalls[0])
	var w0 := _ware()
	_click(v, "haggle")
	await _frames(3)
	var talk := _card_ids(v)
	_gate("FH1", "haggle" in ids and talk.any(func(x: String) -> bool: return x.begins_with("offer:")), "in %s a seller haggles" % s.settlement_name(s.active_settlement_id),
		"%s then %s | %s" % [str(ids), str(talk), _card_text(v).replace("\n", " / ").left(200)])
	_click(v, "offer:9000")
	await _frames(3)
	if "take" in _card_ids(v):
		_click(v, "take")
		await _frames(3)
	var w1 := _ware(String(w0[2]))
	var said := _card_text(v)
	var p0 := s.purse.coin(slot)
	_click(v, String(w1[2]))
	await _frames(3)
	var paid := p0 - s.purse.coin(slot)
	var good := StringName(String(w1[0]))
	var struck := func() -> bool: return int(w1[1]) < int(w0[1]) and paid == int(w1[1])
	_gate("FH2", w0[0] == w1[0] and struck.call(), "the price struck stands on his card and is what he pays", "%s: %d, then %d, paid %d" % [w1[0], w0[1], w1[1], paid])
	var again := StallHand.row(v, "haggle")
	_gate("FH4", not again.is_empty() and not bool(again["enabled"]), "he does not bargain twice a day")
	var mid := SettlementServices.market_id(stalls[0]["rec"])
	var loops: Array = []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if sf.sell_price_for(slot, g, mid) >= sf.buy_price_for(slot, g, mid):
			loops.append(g)
	_gate("FH5", loops.is_empty(), "nothing is bought and sold on the spot for a gain", str(loops))
	# planted: the counter forgets which market he stands at
	var c: Array = (sf.counters[slot] as Array).duplicate()
	sf.counters[slot] = [c[0], c[1], &""]
	_gate("FH6", sf.buy_price_for(slot, good, mid) > int(w1[1]), "planted: a deal kept for the home counter only is missed on the card", str(sf.buy_price_for(slot, good, mid)))
	sf.counters[slot] = c
	await _shut()
	await _open(stalls[1])
	var here := sf.buy_price_for(slot, good, mid)
	var home := sf.buy_price_for(slot, good)
	await _shut()
	_gate("FH3", here > int(w1[1]) and home == sf.buy_price_for(slot, good), "the next stall asks the town's own price; the home market never heard of it", "there %d, at the next stall %d, home %d" % [w1[1], here, home])
	v.living_clock.call(&"advance_minutes", 1440)
	v.living_clock.call(&"flush_jobs")
	await _frames(6)
	await _open(stalls[0])
	var b := StallHand.row(v, "haggle")
	_gate("FH4", not b.is_empty() and bool(b["enabled"]) and sf.deal_at_counter(slot, "buy", mid) == ValleySurfaces.BP, "the next day he hears him again, at the common price")
	await _shut()
	if said == "":
		print("  (no words on the card)")
	await _row_of_wares(stalls)


## FH7: a town's row of stalls lays out several kinds, each at its own keeper's (QA AUDIT_6: twenty times timber).
func _row_of_wares(stalls: Array) -> void:
	var row := stalls
	var kinds := func(cards: Array) -> int:
		var seen := {}
		for goods: Array in cards:
			for g: String in goods:
				seen[g] = true
		return seen.size()
	var cards: Array = []            # what the cards opened by E offer
	for pt: Dictionary in row.slice(0, 6):
		var goods: Array = (await _open(pt)).filter(func(x: String) -> bool: return x.begins_with("buy:")).map(func(x: String) -> String: return x.trim_prefix("buy:"))
		if not goods.is_empty():
			cards.append(goods)
		await _shut()
	var want := 3 if row.size() >= int(SettlementPeople._data(SettlementPeople.PEOPLE_REL)["stall_row"]["row_from"]) else mini(cards.size(), 2)
	_gate("FH7", cards.size() >= want and int(kinds.call(cards)) >= want, "the town's stalls lay out %d kinds of ware or more (%d stalls)" % [want, row.size()], str(cards))
	# planted: the cast's own goods, as every stall sold them before
	var raw := row.map(func(pt: Dictionary) -> Array: return SettlementServices.tradable((SettlementServices.cast_of(pt["rec"], SettlementServices.design_of(v).seed_val)["stalls"] as Array).filter(
		func(s: Dictionary) -> bool: return s["id"] == pt["id"])[0]["goods"], pt["rec"]))
	print("  planted, the old row: %s" % str(raw))
	_gate("FH8", want == 1 or int(kinds.call(raw)) < want, "planted: a row where all sell the place's own goods is seen", str(kinds.call(raw)))
