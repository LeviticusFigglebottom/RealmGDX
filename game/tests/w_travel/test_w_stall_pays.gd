extends "res://tests/w_travel/probe_w_road_post.gd"
## Cloud W: a day behind his own stall is worth about an honest day's part and never over one, whichever people he begins with
## (docs/cloud/w/reach/own_trade.md 7). New Journey's own worlds on the seeds its cards offer; the home and every near place, by the
## game's own boards and what its stalls would pay him; no valley (test_w_stall_day_live plays it by keys).
##   SP1  in each of the six the mean over its places is between LEAST and ERRAND, and no single day is over ERRAND
##   SP2  a load the place lacks pays more than a load of what it lives by
##   SP3  a week of it in one town and his shops there together stay inside what the town spends with him
##   SPp  planted: a square with no end of coin is over ERRAND
##   godot --headless --path game --script res://tests/w_travel/test_w_stall_pays.gd   (exit = failures)
const ERRAND := 75
const LEAST := 20
const TS := preload("res://world/townlife/tests/test_stall_day.gd")

var _bad := 0


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_bad += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


## Four goods of eight pieces each in his pack: the dearest here, or what is cheapest here.
func _pack(mid: StringName, dear: bool) -> void:
	for g: StringName in GOODS:
		sf.credit_goods(SLOT, g, -sf.goods_of(SLOT, g))
	var b := TownStand.board(sf, mid)
	var ids: Array = b.keys()
	ids.sort_custom(func(x: String, y: String) -> bool: return int(b[x]) > int(b[y]) if int(b[x]) != int(b[y]) else x < y)
	if not dear:
		ids.reverse()
	for g: String in ids.slice(0, 4):
		sf.credit_goods(SLOT, StringName(g), 8)


## One day there: what it is worth over the stalls, rent and fines taken off.
func _day(sid: int, wealth: int, mid: StringName, day: int, week_left := 1 << 20) -> Dictionary:
	var laid := TownStand.wares(host, SLOT, mid)
	var t := StallDay.open(int(s.world_seed), absi(("stand:%d:%d" % [SLOT, sid]).hash()), day, laid, {"wealth": wealth, "hours": 10.0, "week_left": week_left})
	TS._play(t, TownStand.board(sf, mid), "reads")
	return StallDay.count(t, StallDay.rent(wealth, false)).merged({"over": int(t["gain"])})


func _run() -> void:
	await _menu()
	var out := {}
	var lacks := 0
	var makes := 0
	var top := -999
	var deep := -999
	var places := 0
	for preset: String in (FirstSeeds.doc()["worlds"] as Dictionary):
		if not open(preset, FirstSeeds.seed_for(preset)):
			out[preset] = {"mean": 9999}
			continue
		var rows: Array = [[home, 1, &""]]
		for r: Dictionary in (host.world as World).region.design.settlement_recs:
			if int(r.get("settlement_id", 0)) != 0:
				rows.append([int(r["settlement_id"]), int(r.get("wealth", 1)), SettlementServices.open_market(sf, r, s.chronicle, s)])
		var sum := 0
		var n := 0
		for row: Array in rows:
			for dear: bool in [true, false]:
				_pack(row[2], dear)
				for d in 20:
					var c := _day(row[0], row[1], row[2], d * 3)
					top = maxi(top, int(c["gain"]))
					if dear:
						sum += int(c["gain"])
						n += 1
						lacks += int(c["gain"])
					else:
						makes += int(c["gain"])
			places += 1
			StallDay.planted_deep_purse = true
			_pack(row[2], true)
			deep = maxi(deep, int(_day(row[0], row[1], row[2], 1)["gain"]))
			StallDay.planted_deep_purse = false
		out[preset] = {"mean": sum / maxi(1, n), "places": rows.size()}
		if out.size() == 1:                                # a week of it at home
			_pack(&"", true)
			var cap := int((TownOwn.cfg("trade")["town_cap"] as Array)[1])
			var had := 0
			for d in 7:
				had += maxi(0, int(_day(home, 1, &"", 700 + d, cap - had)["over"]))
			var room := TownOwnTrade.room({"wealth": 1}, 100, {"spent": {100: had}})
			_ok("SP3", had > 0 and had <= cap and room == cap - had, "seven days running: %d of the %d the town spends with him, %d left for his shops" % [had, cap, room])
		shut()
	print("  over the stalls a day, rent off: ", out, "; a load that is lacked ", lacks / (places * 20), ", of what they make ", makes / (places * 20), "; best day ", top)
	_ok("SP1", out.size() == 6 and out.values().all(func(r: Dictionary) -> bool: return int(r["mean"]) >= LEAST and int(r["mean"]) <= ERRAND) and top <= ERRAND,
		"an honest day's part for each of the six, never more than an errand (%d at the best)" % top, out)
	_ok("SP2", lacks > makes * 5 / 4, "what a place lacks is worth bringing", [lacks, makes])
	_ok("SPp", deep > ERRAND, "planted: a square with no end of coin", deep)
	print("W_STALL_PAYS: %d failed" % _bad)
	quit(_bad)
