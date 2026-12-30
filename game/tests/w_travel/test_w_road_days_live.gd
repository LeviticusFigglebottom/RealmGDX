extends "res://tests/w_travel/test_w_country_run_live.gd"
## Cloud W: the day the long carts stand in one place of the country (RoadDays, docs/cloud/w/ROAD_DAYS.md), by keys from New Journey.
##   RL1  the road post names the place and the day beforehand, and what the carts buy and bring
##   RL2  he buys a load of what they want where it is cheap, and is there on the day: E at the carts opens their card
##   RL3  the load brings more than it cost, and no more than twice an honest day (DAY_CP)
##   RL4  what they bring lies there cheaper than the usual, and a quick save and load does not fill it again
##   RL5  after dusk they are gone, and the post names the next place
##   RL6  planted: with no carts (RoadDays.planted_none) the same load does not pay so
##   godot --headless --path game --script res://tests/w_travel/test_w_road_days_live.gd


func _carts() -> Array:
	return SettlementServices.carts_of(SettlementServices.design_of(v), LandWorth.day_of(v.session), posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0)


func _post_text() -> String:
	var rec := _wayfarer_use(v)
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
	await _answer_the_official(v, rec)
	var t := _card_text(v)
	ValleyRoadTravel.find(v).close_card()
	await _frames(3)
	return t


func _idx_of(sid: int) -> int:
	for i in v.session.valley_map.hamlets.size():
		if int(v.session.valley_map.hamlets[i]["settlement_id"]) == sid:
			return i
	return -1


func _pass_to(day: int, hour: float) -> void:
	for _i in 8:
		var left := (day - LandWorth.day_of(v.session)) * 1440 + roundi(hour * 60.0) - posmod(ValleyOrientation.visible_minute(v), 1440)
		if left <= 0:
			break
		ValleyOrientation.pass_minutes(v, mini(left, 1200))
		await _frames(30)


func _far() -> void:
	var s := v.session
	var slot := v.local_slot
	_set_purse(v, 600)
	await _by_day()
	var today := LandWorth.day_of(s)
	var visit := RoadDays.next(today + 1)
	if int(visit["day"]) - today > int(RoadDays.doc()["soon"]):
		await _pass_to(int(visit["day"]) - 2, 9.0)
	var place := s.settlement_name(int(visit["sid"]))
	var said := await _post_text()
	var wants: Array = (visit["buys"] as Array).map(func(g: String) -> String: return ValleySurfaces.display_name(StringName(g)).to_lower().replace("&", "and"))
	# (Today's visit, if there is one, is the one named: the next stands on the post the day after.)
	if not said.contains(place):
		await _pass_to(LandWorth.day_of(s) + 1, 9.0)
		said = await _post_text()
	_gate("RL1", said.contains(place) and wants.all(func(w: String) -> bool: return said.contains(w)), "the road post names the carts' place and what they pay for", "%s on day %+d, %s | %s" % [place, int(visit["day"]) - today, str(visit), said.left(400).replace("\n", " / ")])
	# Where one of the goods they want is cheapest, and he can be in time: he stands there the day before.
	var best := {}
	for g: String in visit["buys"]:
		for sid: int in s.place_lands:
			if sid == int(visit["sid"]) or not g in ((s.place_lands[sid] as Dictionary)["goods"] as Array):
				continue
			var p := LandWorth.place_ratio(s, sid, g, 1.0)
			if best.is_empty() or p < float(best["p"]):
				best = {"p": p, "sid": sid, "good": g}
	var went := await _go(_idx_of(int(best["sid"])), -1.0)
	await _pass_to(int(visit["day"]) - 1, 10.0)
	var buy := "buy:" + String(best["good"])
	var paid := 0
	var n := 0
	if went and await _stall_for(buy):
		for _k in 10:
			var c0 := s.purse.coin(slot)
			if not _click(v, buy):
				break
			await _frames(3)
			if s.purse.coin(slot) >= c0:
				break
			paid += c0 - s.purse.coin(slot)
			n += 1
	await _shut()
	await _pass_to(int(visit["day"]), 6.5)
	var there := await _go(_idx_of(int(visit["sid"])), -1.0)
	var here := _carts()
	var ids: Array[String] = []
	if not here.is_empty():
		ids = await _open(here[0])
	var text := _card_text(v)
	_gate("RL2", there and here.size() == int(RoadDays.doc()["stands"]) and text.contains(RoadDays.word("title")) and ("sell:" + String(best["good"])) in ids, "on the day the carts stand in %s, and E opens their card" % place,
		"%d carts at %.1f h, %s | %s" % [here.size(), posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0, str(ids), text.left(260).replace("\n", " / ")])
	RoadDays.planted_none = true
	SettlementServices.open_market(sf, s.place_lands[int(visit["sid"])], s.chronicle, s)
	var mid := SettlementServices.market_id(s.place_lands[int(visit["sid"])])
	var plain := sf.sell_price_for(slot, StringName(String(best["good"])), mid)
	RoadDays.planted_none = false
	SettlementServices.open_market(sf, s.place_lands[int(visit["sid"])], s.chronicle, s)
	var with_carts := sf.sell_price_for(slot, StringName(String(best["good"])), mid)
	_gate("RL6", with_carts > plain, "planted: without the carts the first piece brings less", "%d, %d without" % [with_carts, plain])
	var got := 0
	for _k2 in n:
		var c1 := s.purse.coin(slot)
		if not _click(v, "sell:" + String(best["good"])):
			break
		await _frames(3)
		if s.purse.coin(slot) <= c1:
			break
		got += s.purse.coin(slot) - c1
	_gate("RL3", n >= 5 and got > paid and got - paid <= 2 * DAY_CP, "the load pays, within twice an honest day", "%d %s for %d, sold for %d: %+d" % [n, best["good"], paid, got, got - paid])
	var bring := StringName(String((visit["brings"] as Array)[0]))
	var asks := int(_ware("buy:" + String(bring))[1])
	var c2 := s.purse.coin(slot)
	_click(v, "buy:" + String(bring))
	await _frames(3)
	var left := int(sf.market_of(mid).stock.get(bring, 0))
	await _shut()
	await _press_action(&"quick_save")
	await _frames(6)
	await _press_action(&"quick_load")
	await _frames(40)
	sf = v.session.surfaces
	s = v.session
	var again := _carts()
	if not again.is_empty():
		await _open(again[0])
	var left2 := int(sf.market_of(mid).stock.get(bring, 0))
	await _shut()
	_gate("RL4", asks > 0 and asks < int(ValleySurfaces.BASE_PRICES[bring]) and s.purse.coin(slot) < c2 and left2 == left, "what they bring is cheap, and is unloaded once", "%s for %d (usual %d), %d left, %d after a load" % [bring, asks, ValleySurfaces.BASE_PRICES[bring], left, left2])
	await _pass_to(int(visit["day"]), 18.5)
	var gone: bool = _carts().is_empty() and (here.is_empty() or SettlementServices.of(v).point_near(here[0]["pos"]).get("id", "") != "visit")
	var next := RoadDays.next(int(visit["day"]) + 1)
	var said2 := await _post_text()
	_gate("RL5", gone and said2.contains(s.settlement_name(int(next["sid"]))) and int(next["day"]) == int(visit["day"]) + int(RoadDays.doc()["every"]), "after dusk they are gone, and the next place is named", said2.left(300).replace("\n", " / "))
