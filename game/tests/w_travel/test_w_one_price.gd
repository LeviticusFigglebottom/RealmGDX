extends SceneTree
## Cloud W (PERF, 2026-12-29): the price of the home market had several hands. The refugees' mouths (RealmCollectors), a decree's tax
## (ValleyLordWorks) and the season with the player's own trade (ValleyLand) each read the price back out of the market, took the
## others' work in it for the board's, and laid their own on it again: with refugees in town the season came off twice, grain at 3161
## instead of 3593. ValleySurfaces.settle_prices is the one writer now and asks them all (docs/cloud/w/ONE_PRICE.md).
##   OP1  a whole year, every good, refugees and decrees coming and going, his own trade, each hand called in a turning order and
##        twice: every day the price is the board's, once with each cause on it
##   OP2  the country's markets over the same year: the place's board in its season, whoever opens them
##   OP3  saved and loaded with refugees in town: the same prices, that day and the next
##   OP4  a save of before (no board kept, the season in its prices twice): right at the first settling, the stalls' stock untouched
##   OP5  planted: a second hand that reads the price back and writes on it is caught by OP1's row
##   OP6  the moment after a price sync, before any hand has looked: a lot's second measure goes by the same board as its first
##   OP_DAYS=30 for a short look (default 360, a year)
##   godot --headless --path game --script res://tests/w_travel/test_w_one_price.gd
const SLOT := 0
const FOOD := [&"grain", &"meat_fish"]
const COUNTRY := {501: ["grain"], 502: ["timber", "cloth"]}


class Host extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var world: Variant = null
	var hud: Variant = null
	var living_clock: Variant = null
	var _region_on := false


var fails := 0
var s: ValleySession
var sf: ValleySurfaces
var land: ValleyLand
var works: ValleyLordWorks
var rc: RealmCollectors
var host: Host


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> bool:
	fails += int(not good)
	print("  [%s] [%s] %s -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])
	return good


func _open() -> bool:
	s = ValleySession.new()
	var b := s.boot({"seed": 1, "preset": "old_empire", "jump_in_year": 3, "player_slots": [SLOT]})
	if not bool(b.get("ok", false)):
		print("  boot: ", b)
		return false
	_hang()
	return true


## The hands that touch the market, as the walked valley has them, on a bare host.
func _hang() -> void:
	sf = s.surfaces
	host = Host.new()
	host.session = s
	root.add_child(host)
	land = ValleyLand.new()
	land.host = host
	land.shared = land._new_shared()
	land._bind_surfaces()
	works = ValleyLordWorks.new()
	works.host = host
	rc = RealmCollectors.of(s)


func _day() -> int:
	return int(s.chronicle.call(&"get_tick")) / 1440


## The board as the Chronicle, the law, a siege and the rest leave it: the sync with nobody else at the market.
func _bare_board() -> Dictionary:
	var terms := sf.price_terms
	var own := sf.own_trade
	var stock: Dictionary = (sf.market.stock as Dictionary).duplicate()
	sf.price_terms = {}
	sf.own_trade = Callable()
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	var out: Dictionary = (sf.market.price_mult_bp as Dictionary).duplicate()
	sf.price_terms = terms
	sf.own_trade = own
	sf.market.stock = stock
	return out


## What every good must cost: the board, the decree, the refugees, the season, his glut, each once.
func _due(board: Dictionary, tax: int) -> Dictionary:
	var out := {}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var bp := int(board[g])
		bp = clampi(bp * (10000 + tax) / 10000, 2500, 40000)
		if g in _eaten():
			bp = clampi(bp * (10000 + rc._food_bp()) / 10000, 2500, 40000)
		bp = roundi(float(bp) * ValleyWeSeasons.worth(s, String(g)))
		out[g] = ValleyLand.glutted_bp(bp, int((land.shared["glut"] as Dictionary).get(String(g), 0)), land._band())
	return out


func _eaten() -> Array:
	return rc._food_goods().map(func(g: Variant) -> StringName: return StringName(String(g)))


func _wrong(due: Dictionary) -> Array:
	var out: Array = []
	for g: StringName in due:
		if int(sf.market.price_mult_bp[g]) != int(due[g]):
			out.append("%s %d, due %d" % [g, int(sf.market.price_mult_bp[g]), int(due[g])])
	return out


## Every hand at the market, twice, in an order that turns with the day.
func _hands(day: int, tax: int, more: Array = []) -> void:
	var by: Array = [rc.apply_market, land._apply_market, works._apply_prices.bind(tax), sf.settle_prices]
	by.append_array(more)
	for i in by.size() * 2:
		(by[(i + day) % by.size()] as Callable).call()


func _refugees(now: int, n: int) -> void:
	rc.refugees_arrive("ref|one|%d" % n, "refugees_famine", s.active_settlement_id, {"place": "Testford"}, now)


func _country(sid: int) -> Dictionary:
	return {"id": "op%d" % sid, "settlement_id": sid, "name": "Op%d" % sid, "biome": "mixed_forest", "tier": "village", "wealth": 1, "goods": COUNTRY[sid]}


func _year(days: int) -> void:
	var bad: Array = []
	var far_bad: Array = []
	var seen := {}
	var with := {"refugees": 0, "decree": 0, "both": 0, "glut": 0, "season": 0}
	for sid: int in COUNTRY:
		s.place_lands[sid] = _country(sid)
	LandWorth._bind_wants(s.place_lands)
	RoadDays.bind(s.place_lands, 1)
	var knobs: Dictionary = RealmCollectors.of(s).refugees_arrive("ref|probe", "refugees_famine", s.active_settlement_id, {"place": "Testford"}, 0)
	print("  refugees: %s, food +%d bp for %s" % [str(knobs.get("names", [])), rc._food_bp(), str(_eaten())])
	rc.refugees.clear()
	for d in days:
		s.chronicle.call(&"advance_days", 1)
		s.sync_weather_to_world()
		land._one_day(_day())
		var now := int(s.chronicle.call(&"get_tick"))
		if d % 23 == 5:
			_refugees(now, d)
		rc.step(now)
		var tax: int = [0, 1500, 0, -1000][(d / 17) % 4]
		var board := _bare_board()
		s._sync_market_prices_from_chronicle(s.active_settlement_id)
		if d % 5 == 2:      # he trades: whatever he sells gluts, whatever he buys grows dear
			var g: StringName = ValleySurfaces.BASE_PRICES.keys()[(d / 5) % ValleySurfaces.BASE_PRICES.size()]
			land._traded(SLOT, &"sell" if d % 10 == 2 else &"buy", String(g), 3, &"")
		_hands(d, tax)
		var due := _due(board, tax)
		for w: String in _wrong(due):
			bad.append("day %d: %s" % [d, w])
		seen[ValleyWeSeasons.season(s)] = true
		with["refugees"] += int(rc._food_bp() > 0)
		with["decree"] += int(tax != 0)
		with["both"] += int(tax != 0 and rc._food_bp() > 0)
		with["glut"] += int(not (land.shared["glut"] as Dictionary).is_empty())
		with["season"] += int(ValleyWeSeasons.worth(s, "grain") != 1.0)
		for sid: int in COUNTRY:
			var rec: Dictionary = s.place_lands[sid]
			var mid := SettlementServices.open_market(sf, rec, s.chronicle, s)
			var ratios := SettlementServices.board_ratios(rec, s.chronicle)
			var pr := SettlementPeople.prices_for(rec, s.chronicle)
			for g: StringName in ValleySurfaces.BASE_PRICES:
				var want := clampi(roundi(float(ratios.get(String(g), pr.get(String(g), 1.0))) * ValleyWeSeasons.worth(s, String(g)) * 10000.0), 2500, 40000)
				var has := int(sf.market_of(mid).price_mult_bp[g])
				if absi(has - want) > 1:
					far_bad.append("day %d %s %s %d, due %d" % [d, rec["name"], g, has, want])
	_ok("OP1", bad.is_empty() and (days < 360 or seen.size() == 4) and int(with["both"]) > 0 and int(with["glut"]) > 0 and int(with["season"]) > 0,
		"%d days, 8 goods, every hand twice in a turning order: the board's price, once with each cause" % days, [bad.size(), bad.slice(0, 6), seen.keys(), with])
	_ok("OP2", far_bad.is_empty(), "the country's markets: the place's board in its season", [far_bad.size(), far_bad.slice(0, 6)])


func _saves() -> void:
	var tmp := OS.get_user_data_dir().path_join("w_one_price")
	DirAccess.make_dir_recursive_absolute(tmp)
	var now := int(s.chronicle.call(&"get_tick"))
	_refugees(now, 9001)
	works._apply_prices(0)
	land._traded(SLOT, &"sell", "cloth", 4, &"")
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	_hands(1, 0)
	var was: Dictionary = (sf.market.price_mult_bp as Dictionary).duplicate()
	var glut: Dictionary = land.capture_shared()
	var stock: Dictionary = (sf.market.stock as Dictionary).duplicate()
	var kept: Dictionary = sf.to_dict()
	var path := tmp.path_join("one.sav")
	var saved := s.save_valley(path)
	sf.market.price_mult_bp[&"grain"] = 12345
	sf.settle_prices()
	rc.refugees.clear()
	var loaded := s.load_valley(path)
	sf = s.surfaces
	rc = RealmCollectors.of(s)
	land.apply_restored_shared(glut)
	land._bind_surfaces()
	_ok("OP3", bool(saved.get("ok", false)) and bool(loaded.get("ok", false)) and sf.market.price_mult_bp == was, "loaded, before anybody looks: the prices of the save", [saved.get("error", ""), loaded.get("error", ""), was, sf.market.price_mult_bp])
	_hands(2, 0)
	_ok("OP3", rc._food_bp() > 0 and sf.market.price_mult_bp == was, "and when every hand has been at the market", [rc._food_bp(), sf.market.price_mult_bp])
	s.chronicle.call(&"advance_days", 1)
	s.sync_weather_to_world()
	rc.step(int(s.chronicle.call(&"get_tick")))
	var board := _bare_board()
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	_hands(3, 0)
	_ok("OP3", _wrong(_due(board, 0)).is_empty(), "the next day too", _wrong(_due(board, 0)))

	# A save of before: no board in it, and in its prices the season twice.
	sf.market.stock = stock.duplicate()
	board = _bare_board()
	var old := ValleySurfaces.new()
	(kept["market"] as Dictionary).erase("board_bp")
	for g: String in kept["market"]["price_mult_bp"]:
		kept["market"]["price_mult_bp"][g] = maxi(2500, roundi(float(kept["market"]["price_mult_bp"][g]) * 0.88))
	old = ValleySurfaces.from_dict(kept)
	for g: StringName in ValleySurfaces.BASE_PRICES:
		sf.market.price_mult_bp[g] = int(old.market.price_mult_bp[g])
	sf.load_board({})
	var twice := _wrong(_due(board, 0)).size()
	_hands(4, 0)
	_ok("OP4", twice > 0 and _wrong(_due(board, 0)).is_empty(), "a save of before: its prices are right at the first settling", [twice, _wrong(_due(board, 0))])
	var emptied: Array = ValleySurfaces.BASE_PRICES.keys().filter(func(g: StringName) -> bool: return int(sf.market.stock[g]) > int(stock[g]))
	_ok("OP4", emptied.is_empty(), "and no stall is filled by it", [emptied, stock, sf.market.stock])


## The old way of RealmCollectors: the price read back, the mouths laid on it, written again.
var _rec := {}


func _old_hand() -> void:
	for g: StringName in _eaten():
		var cur := int(sf.market.price_mult_bp[g])
		var rec: Array = _rec.get(g, [])
		var base := int(rec[0]) if rec.size() == 2 and cur == int(rec[1]) else cur
		var wrote := clampi(base * (10000 + rc._food_bp()) / 10000, 2500, 40000)
		sf.market.price_mult_bp[g] = wrote
		_rec[g] = [base, wrote]


func _planted() -> void:
	var board := _bare_board()
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	_hands(5, 0, [_old_hand])
	_ok("OP5", rc._food_bp() > 0 and not _wrong(_due(board, 0)).is_empty(), "planted: a second hand at the market is caught", _wrong(_due(board, 0)))


func _lot() -> void:
	var bad: Array = []
	(land.shared["glut"] as Dictionary).clear()
	land.shared["base_bp"] = {}
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var one := sf.buy_price_for(SLOT, g)
		var two := sf.buy_price_for(SLOT, g, &"", 1)
		if two < one or two > one * 3 / 2 + 1:      # a step of luxury's is 18 in the hundred
			bad.append([g, one, two])
	_ok("OP6", bad.is_empty(), "a lot's second measure after a sync goes by the same board", bad)


func _run() -> void:
	print("== W: one price, one writer ==")
	if _ok("OP0", _open(), "the session opens"):
		var days := OS.get_environment("OP_DAYS").to_int()
		_year(days if days > 0 else 360)
		_saves()
		_planted()
		_lot()
		land.free()
		works.free()
		host.free()
	print("== %s ==" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
