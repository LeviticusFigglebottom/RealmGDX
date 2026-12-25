extends SceneTree
## Lane N with W (docs/cloud/n/reach/market_habit.md): the outlying towns' markets. No valley: a booted ValleySession, the
## settlement record and the Chronicle's day; about ten seconds.
##   AW01 EMPTIED   a purse emptied by sales and a stock bought out come back day by day, by the data's shares, to their
##                  first sums and never past them; a purse filled over its sum goes down again
##   AW02 SAME_DAY  opening the card again on the same day gives nothing
##   AW03 SAVE      the journey's save carries the outlying purse, stock and day, and its loader reads them back (it wrote
##                  them and never read them: a Continue filled every purse and shelf)
##   AW04 OLD_SAVE  a save without the day opens; the first look only takes the day
##   AW05 PLANTED   no refill, a refill at a stroke, and a loader that skips the places are each caught
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_away_markets.gd

const REC := {"id": "wilimere_test", "name": "Wilimere", "wealth": 1, "goods": ["cloth", "luxury"], "trade": "cloth"}

var _passed := 0
var _failed := 0


## The Chronicle as open_market asks it: only the time (no price board, so the record's own fallback prices hold).
class Days extends RefCounted:
	var day := 100

	func get_tick() -> int:
		return day * 1440 + 600


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


## Empties a market and looks at it once a day for `days` days with `look` (Callable(surfaces, days_clock)): the purse and
## the stock of cloth each day.
func _regrow(look: Callable, days: int, coin0: int, cloth0: int) -> Array:
	var sf := ValleySurfaces.new(1)
	var ch := Days.new()
	SettlementServices.open_market(sf, REC, ch)
	var m := sf.market_of(&"wilimere_test")
	m.merchant_coin = coin0
	m.stock[&"cloth"] = cloth0
	var rows: Array = [[coin0, cloth0]]
	for _d in days:
		ch.day += 1
		look.call(sf, ch)
		rows.append([int(m.merchant_coin), int(m.stock[&"cloth"])])
	return rows


func _faults(rows: Array, coin_mean: int, cloth_mean: int) -> Array[String]:
	var out: Array[String] = []
	var last: Array = rows[rows.size() - 1]
	if int(last[0]) != coin_mean or int(last[1]) != cloth_mean:
		out.append("ends at %s, not %d and %d" % [str(last), coin_mean, cloth_mean])
	if absi(int((rows[1] as Array)[0]) - int((rows[0] as Array)[0])) > coin_mean / 5 or absi(int((rows[1] as Array)[1]) - int((rows[0] as Array)[1])) > cloth_mean / 2:
		out.append("a day moves it from %s to %s" % [str(rows[0]), str(rows[1])])
	for r: Array in rows:
		if int(r[0]) < mini(int(rows[0][0]), coin_mean) or int(r[0]) > maxi(int(rows[0][0]), coin_mean):
			out.append("overshoots: %s" % str(r))
	return out


func _session(day: int) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 1, "player_slots": [0]})
	s.join_slot(0)
	var ch := Days.new()
	ch.day = day
	SettlementServices.open_market(s.surfaces, REC, ch)
	return s


func _run() -> void:
	print("== lane N: the outlying markets ==")
	var cf := SettlementServices.cfg()
	var coin_mean := int((cf["merchant_coin_by_wealth"] as Array)[1])
	var cloth_mean := int(cf["stock_own"])
	var real := func(sf: ValleySurfaces, ch: Days) -> void: SettlementServices.open_market(sf, REC, ch)
	var empty := _regrow(real, 14, 0, 0)
	_ok("AW01", "an emptied purse and shelf come back over the days", _faults(empty, coin_mean, cloth_mean).is_empty(), "%s | %s" % [str(_faults(empty, coin_mean, cloth_mean)), str(empty)])
	var full := _regrow(real, 14, coin_mean * 2, cloth_mean * 2)
	_ok("AW01", "a purse and a shelf over their sums go down again", _faults(full, coin_mean, cloth_mean).is_empty(), "%s | %s" % [str(_faults(full, coin_mean, cloth_mean)), str(full.slice(0, 4))])

	var sf2 := ValleySurfaces.new(1)
	var ch2 := Days.new()
	SettlementServices.open_market(sf2, REC, ch2)
	sf2.market_of(&"wilimere_test").merchant_coin = 5
	for _i in 20:
		SettlementServices.open_market(sf2, REC, ch2)
	_ok("AW02", "looking twenty times on one day gives nothing", int(sf2.market_of(&"wilimere_test").merchant_coin) == 5)

	var a := _session(100)
	var am := a.surfaces.market_of(&"wilimere_test")
	am.merchant_coin = 37
	am.stock[&"cloth"] = 3
	var ad := ValleySession._EconSaveAdapter.new(a)
	var saved: Variant = JSON.parse_string(JSON.stringify(ad.call(&"save_shared_dict")))
	var b := _session(100)
	var r: Dictionary = ValleySession._EconSaveAdapter.new(b).load_shared_dict(saved)
	var bm := b.surfaces.market_of(&"wilimere_test")
	_ok("AW03", "the journey's save brings the purse, the shelf and the day back", bool(r.get("ok", false)) and int(bm.get("merchant_coin", -1)) == 37 and int((bm.get("stock", {}) as Dictionary).get(&"cloth", -1)) == 3 and int(bm.get("day", -1)) == 100, str(bm))
	var c := ValleySurfaces.from_dict(a.surfaces.to_dict())
	_ok("AW03", "the surfaces' own reader agrees, byte for byte", c.encode_json() == a.surfaces.encode_json())

	var old: Dictionary = (saved as Dictionary).duplicate(true)
	((old["markets"] as Dictionary)["wilimere_test"] as Dictionary).erase("day")
	var o := _session(100)
	var ro: Dictionary = ValleySession._EconSaveAdapter.new(o).load_shared_dict(old)
	var cho := Days.new()
	cho.day = 160
	SettlementServices.open_market(o.surfaces, REC, cho)
	var om := o.surfaces.market_of(&"wilimere_test")
	var first := int(om.merchant_coin)
	cho.day = 161
	SettlementServices.open_market(o.surfaces, REC, cho)
	_ok("AW04", "a save without the day opens, takes the day, and refills from the next", bool(ro.get("ok", false)) and first == 37 and int(om.merchant_coin) > 37, "%d, then %d" % [first, int(om.merchant_coin)])

	var none := func(_sf: ValleySurfaces, _ch: Days) -> void: pass
	var stroke := func(sf: ValleySurfaces, _ch: Days) -> void:
		sf.market_of(&"wilimere_test").merchant_coin = coin_mean
		sf.market_of(&"wilimere_test").stock[&"cloth"] = cloth_mean
	_ok("AW05", "PLANTED: no refill, and one at a stroke, are both caught", not _faults(_regrow(none, 14, 0, 0), coin_mean, cloth_mean).is_empty() and not _faults(_regrow(stroke, 14, 0, 0), coin_mean, cloth_mean).is_empty())
	var skip: Dictionary = (saved as Dictionary).duplicate(true)
	skip.erase("markets")
	var p := _session(100)
	ValleySession._EconSaveAdapter.new(p).load_shared_dict(skip)
	SettlementServices.open_market(p.surfaces, REC, cho)
	_ok("AW05", "PLANTED: a loader that skips the places gives a full purse, which AW03 refuses", int(p.surfaces.market_of(&"wilimere_test").merchant_coin) == coin_mean)
	print("N_AWAY_MARKETS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
