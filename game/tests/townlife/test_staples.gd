extends SceneTree
## Cloud CT (docs/cloud/ct/STAPLES.md): grain, timber and iron are sold in every place somebody trades in (SettlementServices.with_staples, goods_rows).
##   ST1  a staple nobody lays out lies beside the wares of the stall with the fewest; what is laid out already is not laid out twice
##        planted: the row before lacks it
##   ST2  it comes out of the place's own market: one bought is one less there, and when the handful is gone the row says so and nothing is sold
##   ST3  bought and sold again in the same place, in lots and one by one, nothing is gained
##   ST4  the next morning some have come in, never more than the handful
##   ST6  emptied, it stays empty all that day however often he looks, leaves and comes again, sells there, or saves and loads; planted: the next day it does not
##   ST5  in countries as the menu lays them every place that trades has all three  [-- lay=old_empire:5,frontier_colonies:3]
## Exit code = failures. godot --headless --path game --script res://tests/townlife/test_staples.gd

var fails := 0


class Clock:                       # a Chronicle that only knows the time
	extends RefCounted
	var tick := 0
	func get_tick() -> int:
		return tick


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


static func staples() -> Array:
	return SettlementPeople._data(SettlementPeople.PEOPLE_REL)["stall_row"]["staples"]


static func lacks(wares: Array) -> Array:
	return staples().filter(func(g: Variant) -> bool: return not wares.any(func(w: Array) -> bool: return w.has(g)))


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var bare := [["cloth", "grain"], [], ["cloth"], ["meat_fish"]]
	var full := SettlementServices.with_staples(bare)
	_ok("ST1", lacks(full).is_empty() and full[1] == [] and full[0] == bare[0] and full[2] == ["cloth", "timber"] and full[3] == ["meat_fish", "iron"], "what nobody lays out lies with the one that has the fewest", full)
	_ok("ST1", lacks(bare) == ["timber", "iron"] and bare[2] == ["cloth"], "PLANTED: the row before lacks two, and is left as it was")
	_ok("ST1", SettlementServices.with_staples([[], []]) == [[], []], "where nobody trades nothing is laid out")
	var rec := {"id": "t", "name": "Thornby", "settlement_id": 7, "culture": "clanfolk", "goods": ["cloth"], "wealth": 1, "buildings": []}
	var pt := {"rec": rec, "stall": {"id": "t_s0", "goods": ["cloth", "timber"]}}
	var sf := ValleySurfaces.new(1)
	var slot := sf.join_player(0, 1, 5000)
	if slot >= 0:
		var row: Dictionary = SettlementServices.goods_rows(sf, slot, pt)[1]
		var first := int(row["left"])
		_ok("ST2", row["good"] == "timber" and first > 0 and first <= 6 and int(row["buy"]) > int(row["sell"]) and row["why"] == "", "a handful of it lies there, dearer to buy than to sell", row)
		var coin0 := sf.coin_of(slot)
		for n in first:
			SettlementServices.buy(sf, slot, rec, "timber")
		row = SettlementServices.goods_rows(sf, slot, pt)[1]
		_ok("ST2", int(row["left"]) == 0 and sf.goods_of(slot, &"timber") == first and row["why"] != "" and int(row["buy"]) == 0, "bought out of the place's own market, and then there is none", row)
		var more := SettlementServices.buy(sf, slot, rec, "timber")
		_ok("ST2", not bool(more["ok"]) and sf.goods_of(slot, &"timber") == first and int(more["paid"]) == 0, "nothing out of nothing: no coin moves and no ware")
		for n2 in first:
			SettlementServices.sell(sf, slot, rec, "timber")
		_ok("ST3", sf.coin_of(slot) < coin0, "sold back one by one he is poorer", "%d of %d" % [sf.coin_of(slot), coin0])
		var coin1 := sf.coin_of(slot)
		for _r in 20:
			SettlementServices.buy(sf, slot, rec, "timber", 3)
			SettlementServices.sell(sf, slot, rec, "timber", 3)
		_ok("ST3", sf.coin_of(slot) < coin1, "nor in lots, twenty times", "%d of %d" % [sf.coin_of(slot), coin1])
		var mid := SettlementServices.market_id(rec)
		SettlementServices.buy(sf, slot, rec, "timber", first)
		var cf: Dictionary = SettlementServices.cfg()
		sf.refill_market(mid, 1, 600, {"timber": first}, int(cf["funds_back_bp"]), int(cf["stock_back_bp"]))
		sf.refill_market(mid, 2, 600, {"timber": first}, int(cf["funds_back_bp"]), int(cf["stock_back_bp"]))
		var next := int(SettlementServices.goods_rows(sf, slot, pt)[1]["left"])
		sf.refill_market(mid, 60, 600, {"timber": first}, int(cf["funds_back_bp"]), int(cf["stock_back_bp"]))
		var late := int(SettlementServices.goods_rows(sf, slot, pt)[1]["left"])
		_ok("ST4", next > 0 and next < first and late == first, "%d the next morning, %d after two months" % [next, late])
	_all_day(rec, pt)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("lay="):
			for j: String in a.trim_prefix("lay=").split(","):
				_lay(j)
	print("test_staples: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(fails)


func _all_day(rec: Dictionary, pt: Dictionary) -> void:
	var clock := Clock.new()
	clock.tick = 10 * 1440 + 360
	var sf := ValleySurfaces.new(1)
	var slot := sf.join_player(0, 1, 5000)
	var left := func(of: ValleySurfaces) -> int: return int(SettlementServices.goods_rows(of, slot, pt, clock)[1]["left"])
	var first: int = left.call(sf)
	SettlementServices.buy(sf, slot, rec, "timber", first, clock)
	var seen: Array = []
	for h in range(7, 24):
		clock.tick = 10 * 1440 + h * 60
		seen.append(left.call(sf))
	_ok("ST6", first > 0 and seen.max() == 0, "emptied at six, it is empty at every hour until midnight", seen)
	var back := ValleySurfaces.from_dict(JSON.parse_string(JSON.stringify(sf.to_dict())))
	_ok("ST6", left.call(back) == 0, "and after a save and a load on the same day")
	SettlementServices.sell(sf, slot, rec, "timber", 1, clock)
	_ok("ST6", left.call(sf) == 1, "what he sells there is there, and no more")
	SettlementServices.buy(sf, slot, rec, "timber", 1, clock)
	clock.tick = 11 * 1440 + 360
	_ok("ST6", left.call(sf) > 0 and left.call(sf) < first and left.call(back) > 0, "PLANTED: a day later some has come in, so the rows before could have been red", left.call(sf))


func _lay(j: String) -> void:
	var d: RegionDesign = load("res://world/settlement/tools/journey_country.gd").lay(int(j.get_slice(":", 1)), j.get_slice(":", 0))
	var laid := {}
	for p: Dictionary in SettlementServices.points_of(d):
		if String(p["kind"]) == "stall":
			(laid.get_or_add(String(p["settlement"]), []) as Array).append(SettlementServices.tradable((p["stall"] as Dictionary)["goods"], p["rec"]))
	var poor := laid.keys().filter(func(id: String) -> bool: return not lacks(laid[id]).is_empty())
	_ok("ST5", poor.is_empty() and not laid.is_empty(), "%s: %d places trade, all have the three" % [j, laid.size()], poor)
