extends SceneTree
## One deal over two purses (CounterDeal): things and raw goods on one counter, on a real session with no scene.
##   CD1  the offer is the sum of its halves, and reading it a hundred times moves nothing
##   CD2  an empty purse buys grain with a dagger, and a thing with goods; each purse moves by its own half, once
##   CD3  whatever refuses one half refuses both: stock short, goods he has not, the market's purse, the keeper's day purse, his own
##        purse, one good both ways, a shut market. Coin, goods, things, shelves and both purses are to the letter what they were
##   CD4  F5 with the deal laid and not struck: nothing of it is in the save. Struck, saved, loaded: all of it is there, once
##   CD5  no swap of things for goods and back leaves more than it began with
##   CD6  the price said is the price paid, though a sale makes him a better trader in the middle of the deal
##   CD7  the handful is dearer than the stall, bounded below, and is missing from the one stock
##   CD8  the market is laid out anew whenever a trade is told, as the walked valley does (found by the older W session): every good of
##        one deal passes at the price named, and the world hears of each once, after the last. Planted: told one by one, it does not
##   PLANT (CD_PLANT=1) two trades behind one button, the goods not asked first: CD3 must go red
##   godot --headless --path game --script res://items/tests/test_counter_deal.gd

const U := preload("res://people/tests/t_util.gd")

var u: RefCounted
var s: ValleySession
var g: PlayerGear


func _initialize() -> void:
	_go.call_deferred()


func _make(base: String, salt := 0) -> ItemModel:
	var it := GearMaker.make(g.ledger.data, base, GearMaker.context(s, int(g.ledger.slot_state(0)["person_id"]), "middling", salt))
	g.take_new(it, false)
	return it


func _ids(a: Array) -> Array[int]:
	var o: Array[int] = []
	o.assign(a)
	return o


func _things(a: Array) -> Array[ItemModel]:
	var o: Array[ItemModel] = []
	o.assign(a)
	return o


func _purse(n: int) -> void:
	s.surfaces.credit_coin(0, n - s.surfaces.coin_of(0))
	s.purse.adopt(0)


func _give(good: StringName, n: int) -> void:
	s.surfaces.credit_goods(0, good, n - s.surfaces.goods_of(0, good))
	s.purse.adopt(0)


## Everything a deal can move, in letters.
func _all() -> String:
	var sf := s.surfaces
	var things: Array = g.ledger.list_items(0).map(func(i: ItemModel) -> int: return i.item_id)
	things.sort()
	return str([sf.coin_of(0), (sf._players[0] as Dictionary)["inventory"], sf.market, sf.markets, things, s.journey.get("shops", {}), int(g.ledger.slot_state(0)["coin"])])


func _boot(seed_v := 1) -> void:
	var c := CreatorRules.default_creator()
	c["discipline"] = "blade"
	s = ValleySession.new()
	var bo := s.boot({"preset": "old_empire", "seed": seed_v, "jump_in_year": 2, "creator": CreatorRules.finalize(c), "player_slots": [0]})
	u.check(bool(bo.get("ok", false)), "boot", bo.get("error", ""))
	g = PlayerGear.of(s, 0)
	s.purse.reconcile(0)


func _go() -> void:
	u = U.new("counter_deal")
	CounterDeal.planted_half = OS.get_environment("CD_PLANT") == "1"
	_boot()
	_passes()
	_refusals()
	_saved()
	_swaps()
	_taught()
	_handful()
	_laid_out_anew()
	quit(u.finish())


func _passes() -> void:
	var sf := s.surfaces
	var t := ItemTrade.open(s, 0, "smith")
	var c := CounterDeal.at(s, 0, t)
	sf.market.stock[&"grain"] = 40
	sf.market.stock[&"timber"] = 40
	sf.market.merchant_coin = 500
	_give(&"cloth", 4)
	_purse(300)
	var dag := _make("wpn.short.dagger", 1)
	var want: ItemModel = t.stock[0]
	for it: ItemModel in t.stock:
		want = it if t.ask(it) < t.ask(want) else want
	var before := _all()
	var o := {}
	for _i in 100:
		o = c.offer(_ids([dag.item_id]), _things([want]), {&"cloth": 2}, {&"grain": 3})
	var sum := t.pays(dag) - t.ask(want) + sf.trade_total(0, &"sell", &"cloth", 2) - sf.trade_total(0, &"buy", &"grain", 3)
	u.check(bool(o["ok"]) and int(o["net_cp"]) == sum and int(o["things_cp"]) + int(o["goods_cp"]) == sum, "CD1 the balance is the sum of what each comes to by itself", o)
	u.check(_all() == before, "CD1 a hundred looks at it have moved nothing")

	# an empty purse: the dagger pays for the grain
	var n := 1
	while sf.trade_total(0, &"buy", &"grain", n + 1) <= t.pays(dag) and n < 20:
		n += 1
	_purse(0)
	var mk0 := int(sf.market.merchant_coin)
	var cost := sf.trade_total(0, &"buy", &"grain", n)
	var got := t.pays(dag)
	var had := sf.goods_of(0, &"grain")
	var r := c.strike(_ids([dag.item_id]), _things([]), {}, {&"grain": n})
	u.check(bool(r["ok"]) and sf.coin_of(0) == got - cost and sf.goods_of(0, &"grain") == had + n and g.item(dag.item_id) == null,
		"CD2 with an empty purse a dagger buys %d grain" % n, [got, cost, sf.coin_of(0), r])
	u.check(int(sf.market.merchant_coin) == mk0 + cost and t.paid_today() == got, "CD2 the market's purse took the grain's price, the keeper's gave the dagger's", [mk0, sf.market.merchant_coin, cost, t.paid_today(), got])
	u.check(int(g.ledger.slot_state(0)["coin"]) == sf.coin_of(0) and s.purse.reconcile(0) == got - cost, "CD2 every mirror of the purse says the same")

	# and the other way: cloth buys the cheapest thing on the boards, and he gives the rest
	t = ItemTrade.open(s, 0, "smith")
	c = CounterDeal.at(s, 0, t)
	want = t.stock[0]
	for it: ItemModel in t.stock:
		want = it if t.ask(it) < t.ask(want) else want
	_give(&"cloth", 12)
	sf.market.merchant_coin = 5000
	_purse(maxi(0, t.ask(want) - sf.trade_total(0, &"sell", &"cloth", 12) + 3))
	o = c.offer(_ids([]), _things([want]), {&"cloth": 12}, {})
	r = c.strike(_ids([]), _things([want]), {&"cloth": 12}, {})
	u.check(bool(r["ok"]) and int(r["net_cp"]) == int(o["net_cp"]) and sf.goods_of(0, &"cloth") == 0 and want in g.ledger.list_items(0) and sf.coin_of(0) >= 0,
		"CD2 cloth pays for a thing off the boards", [r, sf.coin_of(0)])

	# he buys and sells goods in one deal: the market pays with what he has just paid in
	_purse(0)
	_give(&"cloth", 5)
	var owes := sf.trade_total(0, &"sell", &"cloth", 5)
	var k := 1
	while sf.trade_total(0, &"buy", &"grain", k + 1) <= owes and k < 20:
		k += 1
	sf.market.merchant_coin = maxi(0, owes - sf.trade_total(0, &"buy", &"grain", k))
	r = c.strike(_ids([]), _things([]), {&"cloth": 5}, {&"grain": k})
	u.check(bool(r["ok"]) and int(sf.market.merchant_coin) == 0 and sf.coin_of(0) == int(r["net_cp"]), "CD2 cloth for grain out of two empty purses", [r, sf.market.merchant_coin, sf.coin_of(0)])


func _refusals() -> void:
	var sf := s.surfaces
	sf.market.merchant_coin = 800
	sf.market.stock[&"grain"] = 6
	sf.market.stock[&"iron"] = 6
	_give(&"cloth", 4)
	_purse(5000)
	var dag := _make("wpn.short.dagger", 30)
	var heap: Array = []
	for i in 14:
		heap.append(_make("wpn.heavy.great_axe", 40 + i).item_id)
	var t := ItemTrade.open(s, 0, "smith")
	var c := CounterDeal.at(s, 0, t)
	var one := _ids([dag.item_id])
	var none := _ids([])
	var thing := _things([t.stock[0]])
	var bare := _things([])
	var rows := [
		["the market is short of iron, the last of three rows", one, thing, {&"cloth": 1}, {&"grain": 1, &"iron": 7}],
		["he has not so much cloth", one, thing, {&"cloth": 5}, {&"grain": 1}],
		["one good both ways", one, bare, {&"cloth": 1}, {&"cloth": 1}],
		["a good nobody knows", one, bare, {}, {&"moonshine": 1}],
		["the keeper's day purse cannot pay with the market's grain", _ids(heap), bare, {}, {&"grain": 6}],
	]
	for row: Array in rows:
		_refused(c, row)
	sf.market.merchant_coin = 1
	_refused(c, ["the market's purse is empty", one, thing, {&"cloth": 4}, {}])
	sf.market.merchant_coin = 800
	sf.market_closed_reason = "the gates are shut"
	_refused(c, ["the market is shut", one, bare, {}, {&"grain": 1}])
	sf.market_closed_reason = ""
	_purse(0)
	_refused(c, ["his purse lacks a copper or more for both, though the goods alone he could pay", none, thing, {&"cloth": 1}, {&"grain": 1}])
	_refused(c, ["an empty counter", none, bare, {}, {}])
	# one copper decides
	var net := int(c.offer(none, thing, {}, {&"grain": 2})["net_cp"])
	_purse(-net - 1)
	_refused(c, ["one copper short of both", none, thing, {}, {&"grain": 2}])
	_purse(-net)
	var had := sf.goods_of(0, &"grain")
	var r := c.strike(none, thing, {}, {&"grain": 2})
	u.check(bool(r["ok"]) and sf.coin_of(0) == 0 and thing[0] in g.ledger.list_items(0) and sf.goods_of(0, &"grain") == had + 2, "CD3 with that copper the whole of it passes", [r, sf.coin_of(0)])
	for i: int in heap:
		g.ledger.remove_item(0, i)


func _refused(c: CounterDeal, row: Array) -> void:
	var before := _all()
	var r := c.strike(row[1], row[2], row[3], row[4])
	var bare: bool = (row[1] as Array).is_empty() and (row[2] as Array).is_empty() and (row[3] as Dictionary).is_empty() and (row[4] as Dictionary).is_empty()
	u.check(not bool(r["ok"]) and (bare or String(r["error"]) != "") and _all() == before, "CD3 refused whole: " + String(row[0]), r["error"])


func _saved() -> void:
	var sf := s.surfaces
	_purse(200)
	sf.market.stock[&"grain"] = 20
	sf.market.merchant_coin = 500
	var dag := _make("wpn.short.dagger", 60)
	s.journey.erase("shops")
	var t := ItemTrade.open(s, 0, "smith")
	var c := CounterDeal.at(s, 0, t)
	var path := OS.get_user_data_dir().path_join("counter_deal.rlmsav")
	var nums := func(x: ValleySession) -> Array:
		var ids: Array = x.m9_world.item_ledger.list_items(0).map(func(i: ItemModel) -> int: return i.item_id)
		ids.sort()
		return [x.surfaces.coin_of(0), x.surfaces.goods_of(0, &"grain"), ids, ItemTrade.open(x, 0, "smith").paid_today()]
	var thing: ItemModel = t.stock[0]
	c.offer(_ids([dag.item_id]), _things([thing]), {}, {&"grain": 2})
	var before: Array = nums.call(s)
	s.save_valley(path)
	var s2 := ValleySession.new()
	s2.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0})
	var ld := s2.load_valley(path)
	u.check(bool(ld.get("ok", false)) and nums.call(s2) == before and dag.item_id in (before[2] as Array), "CD4 saved with the deal laid down and not struck: nothing of it has happened", [before, nums.call(s2)])
	var r := c.strike(_ids([dag.item_id]), _things([thing]), {}, {&"grain": 2})
	var after: Array = nums.call(s)
	s.save_valley(path)
	var s3 := ValleySession.new()
	s3.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0})
	s3.load_valley(path)
	u.check(bool(r["ok"]) and after != before and nums.call(s3) == after and int(after[1]) == int(before[1]) + 2 and int(after[0]) == int(before[0]) + int(r["net_cp"])
			and not dag.item_id in (after[2] as Array), "CD4 struck, saved and loaded: both halves are there, once", [after, nums.call(s3)])


func _swaps() -> void:
	var sf := s.surfaces
	var worst := 0
	var what := ""
	for good: StringName in ValleySurfaces.BASE_PRICES:
		sf.market.merchant_coin = 5000
		sf.market.stock[good] = 30
		_give(good, 0)
		_purse(3000)
		s.journey.erase("shops")
		var t := ItemTrade.open(s, 0, "smith")
		var c := CounterDeal.at(s, 0, t)
		var c0 := sf.coin_of(0)
		for _k in 3:
			var it: ItemModel = t.stock[0]
			for x: ItemModel in t.stock:
				it = x if t.ask(x) < t.ask(it) else it
			if not bool(c.strike(_ids([]), _things([it]), {}, {good: 2})["ok"]):
				break
			var mine := it.item_id
			c.strike(_ids([mine]), _things([]), {good: 2}, {})
			if g.item(mine) != null:
				g.ledger.remove_item(0, mine)
		if sf.goods_of(0, good) == 0 and sf.coin_of(0) - c0 > worst:
			worst = sf.coin_of(0) - c0
			what = String(good)
	u.check(worst <= 0, "CD5 a thing and two measures bought together and sold together, three times over, in every good: never a copper more", [worst, what])


func _taught() -> void:
	var sf := s.surfaces
	sf.market.merchant_coin = 5000
	sf.market.stock[&"grain"] = 30
	_give(&"cloth", 10)
	_purse(500)
	var b := SkillBook.of(s)
	b.unregister_slot(0)
	b.register_slot(0)
	var c := CounterDeal.at(s, 0, ItemTrade.open(s, 0, "smith"))
	var o := c.offer(_ids([]), _things([]), {&"cloth": 10}, {&"grain": 4})
	var learn := func(_rec: Dictionary) -> void:
		var all := {}
		for i in 10:
			all[i + 1] = "a"
		b.seed_slot(0, {"levels": {"trade": b.level_cap()}, "choices": {"trade": all}})
	sf.command_applied.connect(learn, CONNECT_ONE_SHOT)
	var c0 := sf.coin_of(0)
	var r := c.strike(_ids([]), _things([]), {&"cloth": 10}, {&"grain": 4})
	u.check(bool(r["ok"]) and sf.coin_of(0) - c0 == int(o["net_cp"]), "CD6 he learns his trade in the middle of it and is paid what was said", [o["net_cp"], sf.coin_of(0) - c0])
	u.check(int(c.offer(_ids([]), _things([]), {}, {&"grain": 4})["cost_cp"]) != 0, "CD6 (the next deal is at his new price)")


func _handful() -> void:
	var sf := s.surfaces
	sf.market.stock[&"iron"] = 5
	_purse(2000)
	var c := CounterDeal.at(s, 0, null, &"", {&"iron": 9000})      # a seller who is set cheaper than the least is still dearer
	var stall := sf.trade_total(0, &"buy", &"iron", 3)
	var n0 := sf.goods_of(0, &"iron")
	var o := c.offer(_ids([]), _things([]), {}, {&"iron": 3})
	u.check(int(o["cost_cp"]) * 4 >= stall * 5, "CD7 by the handful it costs a quarter more than at the stall, at least", [stall, o["cost_cp"]])
	var r := c.strike(_ids([]), _things([]), {}, {&"iron": 3})
	u.check(bool(r["ok"]) and int(sf.market.stock[&"iron"]) == 2 and sf.goods_of(0, &"iron") == n0 + 3, "CD7 and it is missing from the place's one stock", [r, sf.market.stock[&"iron"]])
	u.check(not bool(c.strike(_ids([]), _things([]), {}, {&"iron": 3})["ok"]), "CD7 when that is gone there is none to be had")


func _laid_out_anew() -> void:
	var sf := s.surfaces
	var heard: Array = []
	var anew := func(rec: Dictionary) -> void:
		heard.append([String(rec["op"]), sf.goods_of(0, &"timber"), sf.coin_of(0)])
		for k: StringName in sf.market["stock"]:
			sf.market["stock"][k] = 1
	sf.command_applied.connect(anew)
	for apart: bool in [false, true]:
		CounterDeal.planted_apart = apart
		heard.clear()
		sf.market.merchant_coin = 800
		_purse(3000)
		_give(&"iron", 10)
		_give(&"timber", 0)
		_give(&"grain", 0)
		for k: StringName in [&"grain", &"timber"]:
			sf.market["stock"][k] = 9
		var dag := _make("wpn.short.dagger", 90 + int(apart))
		s.journey.erase("shops")
		var c := CounterDeal.at(s, 0, ItemTrade.open(s, 0, "smith"))
		if apart:
			print("(two errors below are the plant's)")
		var r := c.strike(_ids([dag.item_id]), _things([]), {&"iron": 2}, {&"grain": 2, &"timber": 4})
		var whole := bool(r["ok"]) and sf.goods_of(0, &"timber") == 4 and sf.goods_of(0, &"grain") == 2 and sf.goods_of(0, &"iron") == 8 and sf.coin_of(0) == 3000 + int(r["net_cp"]) and g.item(dag.item_id) == null
		if apart:
			u.check(not whole, "CD8 planted: told one by one, a good of the same deal finds the stall empty", heard)
		else:
			u.check(whole and heard.size() == 3 and heard.all(func(h: Array) -> bool: return int(h[1]) == 4 and int(h[2]) == 3000 + int(r["net_cp"])), "CD8 all of it passes as named, and each is told once, when all is done", heard)
	CounterDeal.planted_apart = false
	sf.command_applied.disconnect(anew)
