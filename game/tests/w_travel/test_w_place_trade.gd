extends SceneTree
## Cloud W: what the working places make reaches the towns (PlaceTrade, data/surfacing/place_trade.json). A session without
## its valley; the keys are test_w_place_trade_live's.
##   PT1  every kind of the table is a working place with one of the market's goods, and its words are whole
##   PT2  a load leaves something and never more than gain_cp, whatever the town pays (1 to 600 a measure)
##   PT3  a day's help moves the town's own stock in the Chronicle by what was made, and the card says where it goes
##   PT4  the load: goods in the purse and the one ledger, the price paid, once a day, not in the dark, not without money
##   PT5  sold in the town at once it brings gain_cp at most
##   PT6  planted: silent as before, nothing reaches the town
##   godot --headless --path game --script res://tests/w_travel/test_w_place_trade.gd   (exit = failures)

class Host extends Node:
	var session: ValleySession = null
	var world: Variant = null


var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(500)])


func _stock(s: ValleySession, good: String) -> float:
	for g: Dictionary in ((s.chronicle.call(&"view") as Object).call(&"prices", s.active_settlement_id) as Dictionary).get("goods", []):
		if String(g.get("theme_id", "")) == good:
			return float(g.get("stock", 0.0))
	return -1.0


func _run() -> void:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 11, "jump_in_year": 5, "player_slots": [0]})
	var host := Host.new()
	host.session = s
	root.add_child(host)
	var wp := WildPlaces.new()
	var odd: Array = []
	var ks: Dictionary = PlaceTrade.data()["kinds"]
	for k: String in ks:
		var e: Dictionary = wp.places.get(k, {})
		if String(e.get("template", "")) != "work" or not ValleySurfaces.BASE_PRICES.has(StringName(String(ks[k]["good"]))) or String(ks[k]["noun"]) == "":
			odd.append(k)
	_ok("PT1", odd.is_empty() and ks.size() >= 7, "every kind is a working place, its ware a market's", odd)
	var most := -1
	var least := 1 << 30
	for unit in range(1, 601):
		for n: int in [1, 2, 4, 6]:
			var l := PlaceTrade.priced(unit, n, "grain", 1)
			var gain := int(l["worth"]) - int(l["cost"])
			most = maxi(most, gain)
			least = mini(least, gain if unit * n >= 4 else 0)
	_ok("PT2", most <= int(PlaceTrade.data()["gain_cp"]) and least >= 0, "a load leaves %d at most" % int(PlaceTrade.data()["gain_cp"]), [least, most])

	var camp := {"id": "t", "poi": "woodcutters_camp", "pos": Vector3.ZERO}
	# The Chronicle takes a trade in at its next step: a day with the help is set against the day before without it.
	PlaceTrade.planted_silent = true
	var a0 := _stock(s, "timber")
	var mute := PlaceTrade.helped(host, 0, camp)
	s.chronicle.call(&"advance_days", 1)
	var a1 := _stock(s, "timber")
	PlaceTrade.planted_silent = false
	var said := PlaceTrade.helped(host, 0, camp)
	var units := int(ks["woodcutters_camp"]["helped"]) * ValleyTradeFlow.units_of(&"timber")
	s.chronicle.call(&"advance_days", 1)
	var a2 := _stock(s, "timber")
	_ok("PT3", said.contains(s.settlement_name(s.active_settlement_id)) and int(s.trade_flow.last.get("units", 0)) == units and (a2 - a1) - (a1 - a0) > units * 0.5,
		"a day's help reaches the town's stock", "%.0f, a day without %.0f, a day with %.0f (%d sent); %s" % [a0, a1, a2, units, said])
	_ok("PT6", mute == "" and absf(a1 - a0) < units * 0.5, "planted: silent, nothing reaches the town", [a0, a1])

	var sf := s.surfaces
	sf.call(&"credit_coin", 0, 500 - int(sf.call(&"coin_of", 0)))  # theme-lint: ok (ValleySurfaces API name)
	s.purse.reconcile(0)
	var st := {}
	var c0 := int(sf.call(&"coin_of", 0))  # theme-lint: ok (ValleySurfaces API name)
	var g0 := sf.goods_of(0, &"timber")
	var led: ItemLedger = s.m9_world.item_ledger
	var l0 := led.goods_count(0, "timber")
	var dark := PlaceTrade.buy(host, 0, camp, st, 9, false)
	var one := PlaceTrade.buy(host, 0, camp, st, 9, true)
	var two := PlaceTrade.buy(host, 0, camp, st, 9, true)
	var n := int((one.get("load", {}) as Dictionary).get("n", 0))
	var c1 := int(sf.call(&"coin_of", 0))  # theme-lint: ok (ValleySurfaces API name)
	_ok("PT4", String(dark["refused"]) == "hours" and bool(one["ok"]) and n > 0 and sf.goods_of(0, &"timber") - g0 == n and led.goods_count(0, "timber") - l0 == n
		and c0 - c1 == int(one["cost_cp"]) and String(two["refused"]) == "today", "a load a day, in the purse and the ledger", [one["text"], c0 - c1, two["text"]])
	var got := sf.trade_total(0, &"sell", &"timber", n)
	_ok("PT5", got - int(one["cost_cp"]) <= int(PlaceTrade.data()["gain_cp"]), "sold at once it brings %d at most" % int(PlaceTrade.data()["gain_cp"]), "%d for %d" % [got, int(one["cost_cp"])])
	sf.call(&"credit_coin", 0, -c1)  # theme-lint: ok (ValleySurfaces API name)
	var poor := PlaceTrade.buy(host, 0, camp, st, 10, true)
	_ok("PT4", String(poor["refused"]) == "broke" and int(st["load_day"]) == 9, "an empty purse buys no load", poor["text"])
	print("W_PLACE_TRADE: %d failed" % _failed)
	quit(_failed)
