extends SceneTree
## Cloud W (spec A61, V133): a talk moves a price at a market stall. New Journey, by keys and the card's buttons.
##   HG1  the rules: a warm, open-handed keeper goes lower and hears more than a hot, greedy one; the same talk ends the same
##   HG2  he haggles: the keeper answers in words, a price is struck, and the stall's card and the purse both go by it
##   HG3  the next stall keeps the market's own price, and the same keeper does not bargain twice a day
##   HG4  F5 and F9: what was struck still holds
##   HG5  insults end it: the keeper asks more of him that day and thinks less of him
##   HG6  the next day everything is as before
##   HG7  no price struck, with or without a trader's perks, lets him buy and sell on the spot for a gain
##   HG8  planted: a deal nobody keeps is caught by HG2's check
##   HG9  in the walked valley one deal of a thing and three goods passes whole, at the sum named (CounterDeal; HARNESS: the call
##        itself, until INTERFACE's window makes it; the planted half is test_counter_deal CD7's)
##   godot --headless --path game --script res://tests/w_travel/test_w_haggle_live.gd   (exit 0 = all pass)

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, "  -- " + detail if detail != "" else ""])


func _row(id: String) -> Dictionary:
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == id:
			return c
	return {}


func _dp() -> ValleyDeedsPresenter:
	return p.v.deeds_presenter


func _sf() -> ValleySurfaces:
	return p.v.session.surfaces


func _keeper() -> int:
	return int(_dp()._card_ctx.get("keeper", 0))


## A kept stall whose keeper is not in `but`, its card open.
func _at_stall(but: Array = [], only := 0) -> bool:
	for _i in 4:          # a keeper may be off his stall for a moment (a cart to meet, the load just done): he waits a little
		if await _look_for_stall(but, only):
			return true
		await p.close_all()
		ValleyOrientation.pass_minutes(p.v, 10)
		await p.frames(60)
	return false


func _look_for_stall(but: Array = [], only := 0) -> bool:
	var places: Object = _dp()._residents().get(&"places")
	for i in int(places.call(&"anchor_count", "market", "stall_front")):
		await p.close_all()
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		await p.run_to(_dp().stall_front_at(i, 0.0))
		LJ.face(p.v, Vector3(vd.x, 0.0, vd.y))
		await p.frames(2)
		await p.press(&"interact")
		await p.frames(3)
		if not _row("steal").is_empty() and not (_keeper() in but) and (only == 0 or _keeper() == only):
			return true
	return false


func _click(id: String) -> bool:
	if not bool(_row(id).get("on", false)):
		return false
	await p.click_choice([id])
	await p.frames(3)
	return true


## The good's price at this counter against what he pays anywhere (a merchant's own perk is in both).
func _share(good: StringName) -> float:
	return float(_sf().buy_price_for(p.v.local_slot, good)) / maxf(1.0, float(_sf()._my_buy(p.v.local_slot, good, _sf().buy_price(good))))


## Is a price really struck: the card's row, the counter's price and what the purse pays all lower than the board's?
func _struck(good: StringName) -> bool:
	return _share(good) < 0.99 and _row("buy:" + String(good)).get("text", "").contains(str(_sf().buy_price_for(p.v.local_slot, good)))


## The keeper's dearest ware, to see the price move by.
func _ware() -> StringName:
	return ValleyHaggle.good_of(_sf(), p.v.local_slot, _dp().stall_goods(_keeper()), true)


func _model() -> void:
	var warm := [0, 60, 0, -70, 0, 0, 0, -60]        # kind, generous, calm (people_enums TRAIT_POLES)
	var hard := [0, -40, 0, 70, 0, 0, 0, 70]
	var a := ValleyHaggle.opening(warm, 400, 10, 3)
	var b := ValleyHaggle.opening(hard, -200, 0, 3)
	var ends: Array = []
	for _k in 2:
		var t := ValleyHaggle.opening(warm, 0, 0, 5)
		ends.append([ValleyHaggle.offer(t, 7000), ValleyHaggle.offer(t, 9000), t])
	_ok("HG1", int(a.floor) < int(b.floor) and int(a.patience) > int(b.patience) and str(ends[0]) == str(ends[1]),
		"a warm keeper goes lower and hears more than a hard one; the same talk ends the same", "%s / %s" % [a, b])


## No deal and no perk makes a buy cheaper than the sale on the spot.
func _no_loop() -> void:
	var sf := _sf()
	var slot: int = p.v.local_slot
	var bad: Array = []
	var day := 999
	sf.stand_at_counter(slot, 1, day)
	for side: String in ["buy", "sell"]:
		for bp: int in ([8000, 9000] if side == "buy" else [11500, 11000]):
			sf.strike_deal(slot, 1, day, side, bp)
			for g: StringName in ValleySurfaces.BASE_PRICES:
				if sf.sell_price_for(slot, g) >= sf.buy_price_for(slot, g) and sf.buy_price(g) > 4:
					bad.append([side, bp, g, sf.buy_price_for(slot, g), sf.sell_price_for(slot, g)])
	(sf._players[slot].deals as Dictionary).erase("1")
	sf.counters.erase(slot)
	_ok("HG7", bad.is_empty(), "no struck price can be bought at and sold at on the spot for a gain", str(bad.slice(0, 4)))


## Grain sold, two goods and a thing bought: {whole, ...}.
func _one_deal() -> Dictionary:
	var s: ValleySession = p.v.session
	var sf := _sf()
	var slot: int = p.v.local_slot
	s.purse.reconcile(slot)
	sf.credit_coin(slot, 2000)
	sf.credit_goods(slot, &"grain", 24)
	s.purse.adopt(slot)
	sf.market["merchant_coin"] = 2000
	for g: StringName in [&"cloth", &"timber"]:
		sf.market["stock"][g] = int(sf.market["stock"].get(g, 0)) + 400
	var n := {&"cloth": 30, &"timber": 30}
	var shop := ItemTrade.open(s, slot, "market")
	var thing: ItemModel = shop.stock[0]
	for it: ItemModel in shop.stock:
		thing = it if shop.ask(it) < shop.ask(thing) else thing
	var had := [sf.goods_of(slot, &"grain"), sf.goods_of(slot, &"cloth"), sf.goods_of(slot, &"timber"), sf.coin_of(slot)]
	var give: Array[int] = []
	var take: Array[ItemModel] = [thing]
	var r := CounterDeal.at(s, slot, shop).strike(give, take, {&"grain": 24}, n)
	var has := [sf.goods_of(slot, &"grain"), sf.goods_of(slot, &"cloth"), sf.goods_of(slot, &"timber"), sf.coin_of(slot)]
	return {"whole": bool(r["ok"]) and has == [int(had[0]) - 24, int(had[1]) + int(n[&"cloth"]), int(had[2]) + int(n[&"timber"]), int(had[3]) + int(r["net_cp"])],
		"had": had, "has": has, "net": r["net_cp"], "error": r["error"], "stock": [sf.market["stock"].get(&"cloth"), sf.market["stock"].get(&"timber")]}


func _run() -> void:
	_model()
	p = QP.new(self, "haggle")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("HG0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	_no_loop()
	if not await _at_stall():
		_ok("HG0", false, "he stands at a kept stall", p.clock())
		quit(1)
		return
	var first := _keeper()
	var ware := _ware()
	var opened := await _click("haggle")
	var said: Array = [String(p.read_card().get("body", ""))]
	var steps := 0
	for id: String in ["offer:9000", "take"]:
		if _row("haggle").is_empty() and await _click(id):
			steps += 1
			said.append(String(p.read_card().get("body", "")).left(160))
	if _row("steal").is_empty():
		await _click("leave")
	var share := _share(ware)
	var c0 := p.purse()
	var due := _sf().buy_price_for(p.v.local_slot, ware)
	var bought := await _click("buy:" + String(ware))
	_ok("HG2", opened and steps > 0 and _struck(ware) and bought and c0 - p.purse() == due, "a price is struck, and the card and the purse go by it",
		"%s at %.2f of the board, paid %d of %d; %s" % [ware, share, c0 - p.purse(), due, str(said).left(500)])

	var again := _row("haggle")
	var d := await p.quick_save_load()
	var back := await _at_stall([], first)
	# (Whole coppers: the board may have moved by one while he walked back, so the share is the same to a hundredth.)
	_ok("HG4", back and absf(_share(ware) - share) < 0.012 and share < 0.99, "after F5 and F9 it still holds", "%.2f %s" % [_share(ware), d])
	var keep: Dictionary = (_sf()._players[p.v.local_slot].deals as Dictionary).duplicate(true)
	(_sf()._players[p.v.local_slot].deals as Dictionary).clear()
	_dp().open_stall(first)
	_ok("HG8", not _struck(ware), "PLANTED FAULT: a deal nobody keeps is caught", "%.2f" % _share(ware))
	_sf()._players[p.v.local_slot]["deals"] = keep

	var next := await _at_stall([first])
	var second := _keeper()
	var w2 := _ware() if next else ware
	_ok("HG3", next and is_equal_approx(_share(w2), 1.0) and not again.is_empty() and not bool(again.on), "the next stall keeps the market's price, and nobody bargains twice a day",
		"%.2f; '%s'" % [_share(w2), again.get("hint", "")])

	var store: Object = p.v.session.deeds.store
	var pid: int = p.v.session.deeds.person_of(p.v.local_slot)
	var o0: int = store.opinion(second, pid)
	await _click("haggle")
	for _i in 6:
		if not await _click("offer:5000"):
			break
	_ok("HG5", not _row("steal").is_empty() and _share(w2) > 1.02 and store.opinion(second, pid) < o0, "insults end it: a dearer day, and he thinks less of him",
		"%.2f, opinion %d -> %d" % [_share(w2), o0, store.opinion(second, pid)])

	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, 1440)
	await p.frames(60)
	var third := await _at_stall()
	_ok("HG6", third and is_equal_approx(_share(_ware()), 1.0) and bool(_row("haggle").get("on", false)), "the next day everything is as before", "%.2f" % _share(_ware()))
	await p.close_all()
	var whole := _one_deal()
	_ok("HG9", bool(whole.whole), "one deal of a thing and three goods passes whole in the valley", str(whole))
	print("W_HAGGLE: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
