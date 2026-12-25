extends SceneTree
## Cloud W: RoadDays, the days the long carts stand in one place of the country (docs/cloud/w/ROAD_DAYS.md). Pure.
##   RD1  every place has its turn, every fifth day one, the same for the same journey; and the days go on for years
##   RD2  they buy what a neighbour lives by and this place does not; they bring what nobody makes; never a fine thing
##   RD3  the price is LandWorth's last word: dear for what they buy, cheap for what they bring, that day and there alone; the stalls (board_ratios)
##        and the word from afar (place_ratio) say one number
##   RD4  no gain by standing still: what they brought is not sold back there for more on the days after
##   RD5  they are told of from `soon` days before, by the place's name; the evening after, the next visit is named
##   RD6  the market has their goods once: asked again, and after a save and a load, it is not filled a second time
##   RD7  in the places of two real countries (in 24 of eight, 25 December) two carts find room on the square, clear of houses and doors
##   RDp  planted: no carts come, and nobody speaks of any
##   godot --headless --path game --script res://world/settlement/tests/test_road_days.gd

const D := preload("res://world/region/region_design.gd")
const GOODS := {11: ["grain", "ale"], 12: ["timber", "charcoal"], 13: ["iron"]}

var _n := 0
var _fails := 0


class Knows extends RefCounted:
	var place_lands: Dictionary = {}
	var chronicle: Object = null
	var world_seed := 3
	var valley_map: Object = null


class Years extends RefCounted:
	var tick := 0

	func get_tick() -> int:
		return tick

	func view() -> Object:
		return self

	func prices(_sid: int) -> Dictionary:
		return {"goods": ValleySurfaces.BASE_PRICES.keys().map(func(g: StringName) -> Dictionary: return {"theme_id": String(g), "index_ratio": 1.0})}


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var k := Knows.new()
	k.chronicle = Years.new()
	for sid: int in GOODS:
		k.place_lands[sid] = {"id": "p%d" % sid, "settlement_id": sid, "name": "P%d" % sid, "biome": "mixed_forest", "tier": "village", "wealth": 1, "goods": GOODS[sid]}
	LandWorth._bind_wants(k.place_lands)
	RoadDays.bind(k.place_lands, 3)
	var every := int(RoadDays.doc()["every"])
	var seen := {}
	var wrong: Array = []
	for n in range(100, 160):
		var v := RoadDays.visit(n)
		seen[v["sid"]] = int(seen.get(v["sid"], 0)) + 1
		if RoadDays.next(int(v["day"])) != v or RoadDays.next(int(v["day"]) - every + 1) != v or RoadDays.here(int(v["sid"]), int(v["day"])).is_empty():
			wrong.append(n)
		for g: String in v["buys"]:
			if g in (GOODS[int(v["sid"])] as Array) or not GOODS.values().any(func(l: Array) -> bool: return g in l):
				wrong.append([n, "buys", g])
		for g2: String in v["brings"]:
			if GOODS.values().any(func(l: Array) -> bool: return g2 in l) or g2 == "luxury":
				wrong.append([n, "brings", g2])
		if (v["buys"] as Array).is_empty() or (v["brings"] as Array).is_empty():
			wrong.append([n, "nothing"])
	var said := str(range(100, 110).map(func(n2: int) -> Dictionary: return RoadDays.visit(n2)))
	RoadDays.bind(k.place_lands, 3)
	_ok("RD1", seen.size() == 3 and (seen.values() as Array).min() == 20 and str(range(100, 110).map(func(n2: int) -> Dictionary: return RoadDays.visit(n2))) == said, "each place has its turn, and the same journey the same days", str(seen))
	_ok("RD2", wrong.is_empty(), "they buy what the neighbours live by and bring what nobody makes", str(wrong.slice(0, 4)))
	var v2 := RoadDays.visit(200)
	var sid2 := int(v2["sid"])
	var day := int(v2["day"])
	var off: Array = []
	for g3: StringName in ValleySurfaces.BASE_PRICES:
		var plain := LandWorth.ratio(k.place_lands[sid2], String(g3), 1.0)
		var at := func(d: int, s: int) -> float:
			(k.chronicle as Years).tick = d * 1440 + 600
			return LandWorth.place_ratio(k, s, String(g3), 1.0)
		var now: float = at.call(day, sid2)
		if String(g3) in (v2["buys"] as Array) and now < 1.9 or String(g3) in (v2["brings"] as Array) and now > 0.55 or not (String(g3) in (v2["buys"] as Array) + (v2["brings"] as Array)) and now != plain:
			off.append([g3, now, plain])
		if not is_equal_approx(at.call(day - 1, sid2), plain) or float(SettlementServices.board_ratios(k.place_lands[sid2], k.chronicle)[String(g3)]) != LandWorth.place_ratio(k, sid2, String(g3), 1.0):
			off.append([g3, "the day before, or the stalls"])
		(k.chronicle as Years).tick = day * 1440
		if not is_equal_approx(float(SettlementServices.board_ratios(k.place_lands[sid2], k.chronicle)[String(g3)]), now):
			off.append([g3, "the stalls"])
		for other: int in GOODS:
			if other != sid2 and not is_equal_approx(at.call(day, other), LandWorth.ratio(k.place_lands[other], String(g3), 1.0)):
				off.append([g3, "elsewhere"])
	_ok("RD3", off.is_empty(), "dear and cheap that day and there alone, in one voice", str(off.slice(0, 4)))
	var idle: Array = []
	for g4: String in v2["brings"]:
		for after in range(1, every):
			var buy := RoadDays.price(sid2, g4, day, 1.7)
			var sell := RoadDays.price(sid2, g4, day + after, 1.7) * float(ValleySurfaces.SELL_RATIO_BP) / 10000.0
			if after <= int(RoadDays.doc()["brings"]["after"]) and sell > buy * 1.05:
				idle.append([g4, after, buy, sell])
	_ok("RD4", idle.is_empty(), "bought from the carts and sold on the spot on the days after, nothing is gained", str(idle))
	var nm := func(i: int) -> String: return "P%d" % i
	var before := RoadDays.told(11, day - 2, 9.0, nm)
	var late := RoadDays.told(sid2, day, 19.0, nm)
	_ok("RD5", before.contains("P%d" % sid2) and before.contains("2") and RoadDays.told(sid2, day, 9.0, nm) == RoadDays.told(sid2, day, 17.0, nm) and not late.contains("P%d" % sid2) and late != "" and not before.contains("{"),
		"told beforehand, and the next one when they are gone", "%s | %s | %s" % [before, RoadDays.told(sid2, day, 9.0, nm), late])
	(k.chronicle as Years).tick = day * 1440 + 500
	var sf := ValleySurfaces.new()
	var bring := StringName(String((v2["brings"] as Array)[0]))
	var mid := SettlementServices.open_market(sf, k.place_lands[sid2], k.chronicle)
	var full := int(sf.market_of(mid).stock[bring])
	sf.market_of(mid).stock[bring] = 2
	SettlementServices.open_market(sf, k.place_lands[sid2], k.chronicle)
	var twice := int(sf.market_of(mid).stock[bring])
	var d2: Dictionary = JSON.parse_string(JSON.stringify(sf.to_dict()))
	var sf2 := ValleySurfaces.new()
	sf2.load_places(d2)
	SettlementServices.open_market(sf2, k.place_lands[sid2], k.chronicle)
	_ok("RD6", full >= int(RoadDays.doc()["brings"]["stock"]) and twice == 2 and int(sf2.market_of(mid).stock[bring]) == 2, "their goods are unloaded once, over a load as well", "%d, %d, %d" % [full, twice, int(sf2.market_of(mid).stock[bring])])
	RoadDays.planted_none = true
	_ok("RDp", RoadDays.next(day).is_empty() and RoadDays.told(11, day - 1, 9.0, nm) == "" and RoadDays.price(sid2, String(bring), day, 1.0) == 1.0, "planted: no carts, no word, no price")
	RoadDays.planted_none = false
	var none: Array = []
	var places := 0
	for sd in range(1, 3):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var ds := RegionDesign.new()
		ds.setup(bel, sd, D.make_plan(sd), true)
		for rec: Dictionary in ds.settlement_recs:
			places += 1
			if RoadDays.spots(rec).size() < int(RoadDays.doc()["stands"]):
				none.append([sd, rec["hamlet_id"], RoadDays.spots(rec).size()])
	_ok("RD7", places >= 6 and none.is_empty(), "two carts find room in each of %d places" % places, str(none))
	print("ROAD DAYS: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
