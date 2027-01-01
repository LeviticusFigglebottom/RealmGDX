extends SceneTree
## Things and raw goods over one counter (items/counter_deal.gd), on a real session with no scene.
##   CD1  a thing and goods given, a thing and goods taken: his coin moves by the balance named, each purse by its own part, and all of it
##        lies on the other side
##   CD2  goods pay for a thing he has not the coin for, and a thing for goods
##   CD3  whatever is wrong with one half, nothing of the other moves: too little in the pack, on the stall, in either purse, a shut
##        market, one good on both sides, too little coin. Planted: the goods not asked first, and the thing is gone with the goods refused
##   CD4  a lot costs what the stall takes for the lot, and no coin is made: purse, market and keeper add up
##   CD6  the market is laid out anew when a trade is told (as the valley does): all goods of one deal pass all the same, at the prices
##        named, and the world hears of each once, after the last. Planted: told one by one, a good finds the stall empty
##   CD5  saved right after it, all of it is there
##   godot --headless --path game --script res://items/tests/test_counter_deal.gd
const U := preload("res://people/tests/t_util.gd")

var u: RefCounted
var s: ValleySession
var g: PlayerGear


func _initialize() -> void:
	_go.call_deferred()


func _ids(a: Array) -> Array[int]:
	var o: Array[int] = []
	o.assign(a)
	return o


func _things(a: Array) -> Array[ItemModel]:
	var o: Array[ItemModel] = []
	o.assign(a)
	return o


func _blade(salt: int) -> int:
	var led := g.ledger
	var it := GearMaker.make(led.data, "wpn.short.dagger", GearMaker.context(s, int(led.slot_state(0)["person_id"]), "middling", salt))
	g.take_new(it, false)
	return it.item_id


func _coin(n: int) -> void:
	s.surfaces.credit_coin(0, n - s.purse.reconcile(0))
	s.purse.adopt(0)


## Everything a deal may move.
func _state(t: ItemTrade) -> Dictionary:
	return {"coin": s.purse.reconcile(0), "goods": (s.surfaces.player_state(0)["inventory"] as Dictionary).duplicate(), "stock": (s.surfaces.market["stock"] as Dictionary).duplicate(),
		"merchant": int(s.surfaces.market["merchant_coin"]), "paid": t.paid_today(), "things": g.ledger.list_items(0).map(func(i: ItemModel) -> int: return i.item_id), "shelf": t.stock.size()}


func _go() -> void:
	u = U.new("counter_deal")
	s = ValleySession.new()
	var bo := s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]})
	u.check(bool(bo.get("ok", false)), "boot", bo.get("error", ""))
	g = PlayerGear.of(s, 0)
	var sf := s.surfaces
	sf.market["merchant_coin"] = 2000
	for good: StringName in [&"iron", &"cloth", &"grain", &"timber"]:
		sf.credit_goods(0, good, 12 - sf.goods_of(0, good))
		sf.market["stock"][good] = 12
	_coin(400)
	var t := ItemTrade.open(s, 0, "smith")
	var cheap: ItemModel = t.stock[0]
	for it: ItemModel in t.stock:
		cheap = it if t.ask(it) < t.ask(cheap) else cheap
	var d := CounterDeal.new(t)
	var a := _blade(1)
	var was := _state(t)
	var lot := sf.trade_total(0, &"sell", &"cloth", 5)
	var o := d.offer(_ids([a]), _things([cheap]), {"cloth": 5}, {"grain": 3})
	u.check(bool(o["ok"]) and _state(t) == was, "CD1 an offer moves nothing", o)
	u.check(int(o["rows"]["cloth"]) == lot and lot <= 5 * sf.sell_price_for(0, &"cloth"), "CD4 a lot is priced as the stall prices it", [o["rows"], lot])
	var r := d.deal(_ids([a]), _things([cheap]), {"cloth": 5}, {"grain": 3})
	var now := _state(t)
	u.check(bool(r["ok"]) and int(now["coin"]) == int(was["coin"]) + int(o["net_cp"]) and int(o["net_cp"]) == int(o["things_cp"]) + int(o["goods_cp"]), "CD1 his coin moves by the balance that was named", [was["coin"], now["coin"], o])
	u.check(sf.goods_of(0, &"cloth") == 7 and sf.goods_of(0, &"grain") == 15 and int(now["stock"][&"cloth"]) == 17 and int(now["stock"][&"grain"]) == 9 and g.item(a) == null and cheap in g.ledger.list_items(0),
		"CD1 and everything lies on the other side")
	u.check(int(now["merchant"]) == int(was["merchant"]) - int(o["goods_cp"]), "CD4 the market's purse has moved by the goods alone", [was["merchant"], now["merchant"]])

	# CD2: an empty purse
	_coin(0)
	t = ItemTrade.open(s, 0, "smith")
	d = CounterDeal.new(t)
	cheap = t.stock[0]
	for it: ItemModel in t.stock:
		cheap = it if t.ask(it) < t.ask(cheap) else cheap
	var pay := {"iron": 12, "timber": 12, "cloth": 7}
	o = d.offer(_ids([]), _things([cheap]), pay)
	r = d.deal(_ids([]), _things([cheap]), pay)
	u.check(int(o["goods_cp"]) >= t.ask(cheap) and bool(r["ok"]) and s.purse.reconcile(0) == int(o["net_cp"]) and cheap in g.ledger.list_items(0), "CD2 with no coin at all his goods pay for a thing", [o, t.ask(cheap)])
	_coin(0)
	sf.market["stock"][&"grain"] = 12
	var b := _blade(2)
	t = ItemTrade.open(s, 0, "smith")
	d = CounterDeal.new(t)
	r = d.deal(_ids([b]), _things([]), {}, {"grain": 1})
	u.check(bool(r["ok"]) and g.item(b) == null and s.purse.reconcile(0) == int(r["net_cp"]), "CD2 and a thing for goods", r)

	# CD3: one half wrong
	_coin(5000)
	for good: StringName in [&"iron", &"cloth"]:
		sf.credit_goods(0, good, 10 - sf.goods_of(0, good))
	var c := _blade(3)
	t = ItemTrade.open(s, 0, "smith")
	d = CounterDeal.new(t)
	var bad: Array = []
	var cases := {"more than he carries": [[c], {"iron": 11}, {}], "more than the stall has": [[c], {}, {"grain": 900}], "one good on both sides": [[c], {"iron": 1}, {"iron": 1}],
		"no such good": [[c], {"moonlight": 1}, {}], "no such thing": [[999999], {"iron": 1}, {}]}
	for k: String in cases:
		was = _state(t)
		r = d.deal(_ids(cases[k][0]), _things([]), cases[k][1], cases[k][2])
		if bool(r["ok"]) or String(r["error"]) == "" or _state(t) != was:
			bad.append([k, r])
	sf.market["merchant_coin"] = 1
	was = _state(t)
	r = d.deal(_ids([c]), _things([]), {"iron": 5})
	if bool(r["ok"]) or _state(t) != was:
		bad.append(["the market's purse is empty", r])
	sf.market["merchant_coin"] = 2000
	sf.market_closed_reason = "the town is under siege"
	was = _state(t)
	r = d.deal(_ids([c]), _things([]), {"iron": 1})
	if bool(r["ok"]) or _state(t) != was:
		bad.append(["the market is shut", r])
	sf.market_closed_reason = ""
	_coin(0)
	was = _state(t)
	r = d.deal(_ids([]), _things([t.stock[0]]), {}, {"grain": 1})
	if bool(r["ok"]) or not String(r["error"]).contains("short") or _state(t) != was:
		bad.append(["no coin", r])
	u.check(bad.is_empty(), "CD3 whatever is wrong with one half, nothing of the other moves", bad)
	CounterDeal.planted_half = true
	was = _state(t)
	d.deal(_ids([c]), _things([]), {"iron": 11})
	u.check(_state(t) != was and g.item(c) == null, "CD3 planted: with the goods not asked first the thing is gone and the goods are refused")
	CounterDeal.planted_half = false

	# CD6
	var heard: Array = []
	var anew := func(rec: Dictionary) -> void:
		heard.append([String(rec["op"]), String(rec["args"]["good"]), sf.goods_of(0, &"timber")])
		for k: StringName in sf.market["stock"]:
			sf.market["stock"][k] = 1
	sf.command_applied.connect(anew)
	for planted: bool in [false, true]:
		CounterDeal.planted_apart = planted
		heard.clear()
		_coin(3000)
		sf.credit_goods(0, &"iron", 10 - sf.goods_of(0, &"iron"))
		sf.credit_goods(0, &"timber", -sf.goods_of(0, &"timber"))
		for k: StringName in [&"grain", &"timber"]:
			sf.market["stock"][k] = 9
		t = ItemTrade.open(s, 0, "smith")
		r = CounterDeal.new(t).deal(_ids([]), _things([]), {"iron": 2}, {"grain": 2, "timber": 4})
		var whole := bool(r["ok"]) and sf.goods_of(0, &"timber") == 4 and s.surfaces.coin_of(0) == 3000 + int(r["net_cp"])
		if planted:
			u.check(not whole, "CD6 planted: told one by one, a good of the same deal finds the stall empty", [sf.goods_of(0, &"timber"), heard])
		else:
			u.check(whole and heard.size() == 3 and heard.all(func(h: Array) -> bool: return int(h[2]) == 4), "CD6 all goods pass as named, and each is told once, after the last", heard)
	CounterDeal.planted_apart = false
	sf.command_applied.disconnect(anew)

	# CD5
	_coin(900)
	var e := _blade(4)
	t = ItemTrade.open(s, 0, "smith")
	d = CounterDeal.new(t)
	r = d.deal(_ids([e]), _things([]), {"iron": 2}, {"timber": 1})
	var p := JSON.stringify(s.surfaces.player_state(0)["inventory"])
	u.check(bool(r["ok"]) and int(g.ledger.slot_state(0)["coin"]) == s.surfaces.coin_of(0) and s.surfaces.coin_of(0) == 900 + int(r["net_cp"]), "CD5 the purse and its mirror in the ledger say the same the moment it is done", [r, p])
	quit(u.finish())
