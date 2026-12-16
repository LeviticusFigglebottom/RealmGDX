extends SceneTree
## WS5b: the Market page's sell price is the price the stall pays (docs/slice/ws5b/README.md; ws7 left a 1 cp gap:
## the page showed 75% of the rounded slate price, the stall paid 75% of the unrounded one).
## A booted valley session, the valley's own market state (ValleyEconomyBinding.market_state) and the real Market page
## trading through the CommandBus: for every market good at a sweep of price multipliers, the sell price the page
## shows equals ValleySurfaces.sell_price, and selling one pays exactly that into the purse.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_ws5b_market_price.gd

const MULTS := [7000, 8333, 9100, 10000, 10750, 11111, 12345, 13700, 15000, 17777, 20000]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail: Variant = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])


func _run() -> void:
	print("== WS5b Market: the price shown is the price paid ==")
	var s := ValleySession.new()
	var b := s.boot({"seed": 1, "player_slots": [0]})
	s.join_slot(0)
	_ok("the valley session boots and the slot joins", bool(b.get("ok", false)) and s.m9_world != null)
	var econ := ValleyEconomyBinding.new()
	econ.session = s
	var state := econ.market_state()
	var ms := MarketScreen.new()
	root.add_child(ms)
	ms.apply_local_trade = false
	ms.bind(0, econ.ledger(), state, null, s.notice_feed, s.game_session.bus)
	ms.trade_command_emitted.connect(econ._on_trade_command)
	s.surfaces.market["merchant_coin"] = 100000
	s.surfaces.credit_coin(0, 20000)            # enough to buy one of each good at every price level
	s.purse.reconcile(0)
	var goods: Array = ValleySurfaces.BASE_PRICES.keys()
	goods.sort()
	var checked := 0
	var shown_bad: Array = []
	var paid_bad: Array = []
	var old_gap := 0
	for g: StringName in goods:
		for m: int in MULTS:
			s.surfaces.market.price_mult_bp[g] = m
			econ.market_state()
			ms.refresh()
			var have := s.surfaces.goods_of(0, g)
			if have < 1:
				var buy := ms.buy_good(String(g), 1)
				if not bool(buy.get("ok", false)):
					shown_bad.append("%s@%d buy: %s" % [g, m, str(buy.get("error", ""))])
					continue
				ms.refresh()
			var key := "comm:" + ValleyPurse.stack_key(g)
			var shown := -1
			for e: Dictionary in ms.get_sell_entries():
				if String(e.key) == key:
					shown = int(e.sell_price_cp)
			var pays := s.surfaces.sell_price(g)
			@warning_ignore("integer_division")
			var old_shown := maxi(1, (s.surfaces.buy_price(g) * MarketScreen.SELL_RATIO_BP) / 10000)
			if old_shown != pays:
				old_gap += 1
			if shown != pays:
				shown_bad.append("%s@%d shows %d, stall pays %d" % [g, m, shown, pays])
			var before := s.surfaces.coin_of(0)
			var sell := ms.sell_entry(key, 1)
			var got := s.surfaces.coin_of(0) - before
			if not bool(sell.get("ok", false)) or got != shown:
				paid_bad.append("%s@%d shown %d, paid %d (%s)" % [g, m, shown, got, str(sell.get("error", ""))])
			checked += 1
	_ok("every good at %d price levels: the page shows the stall's sell price" % MULTS.size(), shown_bad.is_empty() and checked == goods.size() * MULTS.size(),
		"%d checked; %s" % [checked, str(shown_bad.slice(0, 4))])
	_ok("every sale pays exactly the price shown", paid_bad.is_empty(), str(paid_bad.slice(0, 4)))
	print("  (the page's old formula would have shown a different price in %d of %d cases)" % [old_gap, checked])
	ms.queue_free()
	econ.free()
	await process_frame
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
