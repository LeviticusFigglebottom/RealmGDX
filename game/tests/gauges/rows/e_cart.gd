extends "res://tests/gauges/rows/e_law_base.gd"
## Rows G063, V107, G062: a cart on the valley's road met, walked with, and robbed, by E and the card's buttons.
##   R1 E beside a cart opens its card: load, whence, whither; R2 "walk with them": the 90 metres and the fee; R3 raided: spoils, the charge,
##   and is it missed at the market it was bound for the next day? R0 CONTROL: E in the empty field opens no cart's card.
## HARNESS: set down beside the cart as it rolls; steps along with it at its own pace.


func cart() -> Dictionary:
	var cp: ValleyCaravanParties = ValleyEconomyBinding.of(v).caravans
	for g: Dictionary in v.ai_director.traffic.roster():
		if bool(g.get("moving", false)) and String(g.get("type", "")) in ValleyCaravanParties.CART_TYPES:
			var pt := cp.get_party(int(g["id"]))
			if not pt.is_empty():
				return pt.merged({"pos": g["pos"], "tid": int(g["id"])}, true)
	return {}


func beside(tid: int) -> bool:
	for g: Dictionary in v.ai_director.traffic.roster():
		if int(g["id"]) == tid:
			LJ.stand(v, (g["pos"] as Vector3) + Vector3(2.4, 0.0, 0.6), g["pos"])
			return true
	return false


func open_card(tid: int) -> bool:
	for _i in 8:
		await _esc()
		beside(tid)
		await _frames(10)
		beside(tid)
		await _frames(2)
		var pr := LJ.prompt(v)
		await _key(&"interact")
		await _frames(6)
		if LJ.card_ids(v).has("raid"):
			say("the words '%s'" % pr)
			return true
	return false


func prices(sid: int) -> String:
	var out: Array = []
	for g: Dictionary in v.session.price_board(sid).get("goods", []):
		out.append("%s %s/%s" % [g["theme_id"], str(g.get("shop_buy_cp", "")), str(g.get("shop_sell_cp", ""))])
	return " ".join(PackedStringArray(out))


func play() -> void:
	await to_hour(10.0)
	LJ.stand(v, Vector3(-60, 0, 60))
	await _frames(20)
	await _key(&"interact")
	await _frames(4)
	_gate("R0", not LJ.card_ids(v).has("raid"), "CONTROL: in the empty field no cart answers", str(LJ.card_ids(v)))
	await _esc()
	var c := {}
	for _i in 60:
		c = cart()
		if not c.is_empty():
			break
		await pass_min(10)
	if not _gate("R1a", not c.is_empty(), "a cart rolls on the valley's road by day"):
		return
	var tid := int(c.tid)
	var ok := await open_card(tid)
	say("cart %s: %s" % [str(c).left(700), card()])
	_gate("R1", ok, "E beside it opens the cart's card")
	var c0 := purse()
	await _press_card("escort")
	await _frames(6)
	say("walks with them: %s | %s" % [card(), new_toasts()])
	await _esc()
	var t0 := p.fine_tick()
	for _i in 60 * 150:
		if _i % 6 == 0:
			beside(tid)
		await physics_frame
		if purse() != c0:
			break
	say("beside it: purse %d -> %d after %d min of the clock | %s" % [c0, purse(), p.fine_tick() - t0, new_toasts()])
	_gate("R2", purse() > c0, "seen home, he is paid", "%+d" % (purse() - c0))
	ok = await open_card(tid)
	say("again at once: %s" % card())
	c = ValleyEconomyBinding.of(v).caravans.get_party(tid)
	var dest := int(c.get("destination", 0))
	var b0 := law().bounty(slot)
	var before := prices(dest) if dest != 0 else ""
	var it0 := str(v.session.surfaces.player_state(slot).get("inventory", {}))
	var hp0 := hp()
	await _press_card("raid")
	await _frames(10)
	var it1 := str(v.session.surfaces.player_state(slot).get("inventory", {}))
	say("RAIDED: %s | %s" % [card(), new_toasts()])
	if LJ.card_ids(v).has("raid"):
		await _press_card("raid")
		await _frames(10)
		say("a second time: %s | %s" % [card(), new_toasts()])
	say("purse %d, owed %d -> %d, health %d -> %d, things %s -> %s, charges %s, outcome %s" % [purse(), b0, law().bounty(slot), hp0, hp(), it0, it1, _charges(), str(ValleyEconomyBinding.of(v).caravans.get(&"last_outcome")).left(700)])
	_gate("R3", law().bounty(slot) > b0, "a raid on a cart is charged", _charges())
	await _esc()
	if dest != 0:
		for d in 3:
			await pass_min(1440)
			say("day %d after, %s: before %s | now %s" % [d + 1, v.session.settlement_name(dest), before, prices(dest)])
	else:
		say("the cart belongs to no caravan of the Chronicle: nobody waits for it")


## A carter with few guards, robbed by the card until it is done or he has tried on three carts: does the load come to him, and is the word out?
func rob_light() -> void:
	var tried := {}
	var got := false
	for _n in 40:
		var best := {}
		for g: Dictionary in v.ai_director.traffic.roster():
			if bool(g.get("moving", false)) and String(g.get("type", "")) in ValleyCaravanParties.CART_TYPES and not tried.has(int(g["id"])):
				var pt := ValleyEconomyBinding.of(v).caravans.get_party(int(g["id"]))
				if not pt.is_empty() and (best.is_empty() or int(pt["troops"]) < int(best["troops"])):
					best = pt
		if best.is_empty() or tried.size() >= 3:
			await pass_min(20)
			if tried.size() >= 3:
				break
			continue
		var tid := int(best["traffic_id"])
		tried[tid] = true
		if not await open_card(tid):
			continue
		var b0 := law().bounty(slot)
		await _press_card("raid")
		await _frames(10)
		var o: Dictionary = ValleyEconomyBinding.of(v).caravans.last_outcome
		say("falls on a cart with %d guards, of caravan %d: %s; owed %d -> %d; body %.0f of health, down %s; loot %s; %s" % [int(best["troops"]), int(best["caravan_id"]), str(o.get("outcome", "?")), b0, law().bounty(slot), v.player_actor.hp, v.player_actor.is_down(), str(o.get("loot", {})).left(400), card().left(300)])
		await _esc()
		if String(o.get("outcome", "")) == "raid_plundered":
			got = true
			break
	print("ROW V107 a cart robbed: %s after %d carts" % [got, tried.size()])
	_gate("R4", got, "one of three carts is robbed by the card", str(tried.size()))
