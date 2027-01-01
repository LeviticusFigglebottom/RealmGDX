extends SceneTree
## Row 10 of the slice plan: no run beats honest work beyond about twice. A search, not a list of known runs: over several
## seeds and years, with the best trade, smithing and medicine perks, every buying and selling the walked valley has is
## tried by the game's own functions (ValleySurfaces, ValleyLand's glut, StationCraft, ItemTrade, TownModel, TownBank,
## HomesteadBusinessSim, M8EconomySiege), on the Chronicle's own boards. No valley is built: a session and the land's
## ledger on a bare host. What brings coin and what bounds it: docs/cloud/w/MONEY_IN.md.
##   HONEST  an honest day in that town: a waking day (WAKE_H) filled with the game's works, the best paid hour first: shifts
##           at the forge with a beginner's hand, and what the race, the quarry and the wood give back in a day, sold to the
##           buyer (the pen is left out: its beasts must be bought first). A loop may earn LIMIT times that.
##   NL1 SPOT    buy and sell again on the same square, and sell and buy back, in every size of lot: no gain worth a walk
##   NL2 ROAD    buy here, sell there, both ways, all goods in one cart, day after day (a purse without bottom, so
##               borrowing adds nothing): the best pairs of towns for a week on the living Chronicle, which feels his trade
##               (ValleyTradeFlow), by the day; and one cart of one good, both markets rested
##   NL3 STALLS  the country towns' own stalls (args.market) carry his glut and dearth like Belorgard's, and one trade of
##               many units costs what the same units cost one by one
##   NL4 LATER   buy now, sell on a later day: the best good and the best days of the month
##   NL5 CRAFT   every recipe and material, bought at the market, made with the best hand, sold at the station and at the
##               smith's boards: the best day
##   NL6 GEAR    the smith's and the market's boards between two towns
##   NL7 SHOPS   the town's shops: what a shelf of market goods brings at the stalls, and what the shops pay for more
##   NL8 COIN    the changer's marks between two towns, the counting house's interest, a loan, a letter, a default
##   NL9 DEEDS   goods bought, a deed of one's own that raises their price, sold: less the watch's price for the deed
##   NL10 SHOP   the homestead's shop, stocked at the market, at its best price
##   NL11 CRIME  a game week of each: stall theft and the fence (in the open or hooded, one grab a day or many, the watch there
##               within the hour, paid or sat out), the syndicate's nightly job, caravans raided on the road, a loan never paid,
##               the granary burnt with grain bought before it: at most LIMIT honest weeks, with the best roguery
##   NL12 STRIP  every crop on the rented strip, by a good hand on good soil: ten days of it against ten shifts at the forge,
##            and an hour of its work against an honest one
##   NL13 HANDFUL a good by the handful from who has it by him (the baker's grain, the smith's iron: ValleySurfaces.handful_price_for) and
##            sold again in the same town, at the market and at a country stall, the same day and the next, after the best haggle a keeper
##            ever grants: never a copper. And two keepers of one market, one talked down and the other talked up: nor that
##   NLP         planted faults, each a value loosened or a rule taken out: each must be caught by the check named
##   NL_SEEDS=11,42 NL_YEARS=3,8 pick worlds; NL_TALK=1 prints every row.
##   godot --headless --path game --script res://tests/w_travel/test_w_no_money_loop.gd
const SLOT := 0
const LIMIT := 2.0
const WAKE_H := 16.0
const OPEN_MIN := 450            # 07:30, when the stalls are kept (ValleyDeedsPresenter.stalls_kept_at)
const RUN_DAYS := 5
const BOARD_DAYS := 30
const PURSE := 1000000
const LOT_MAX := 24
const WORLDS := [[11, 3], [42, 2], [7, 8]]


class Host extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var world: Variant = null
	var hud: Variant = null
	var living_clock: Variant = null
	var _region_on := false


var _passed := 0
var _failed := 0
var _talk := false
var s: ValleySession
var sf: ValleySurfaces
var land: ValleyLand
var host: Host
var book: SkillBook
var towns: Array[int] = []
var boards: Array = []           # day -> {sid: {"mult", "stock"}}
var hours := {}                  # "a|b" -> hours on the road
var home := 0
var plant := ""                  # a rule taken out for a planted fault: "strip" "bare_shelf" "full_till"
var handful_least := true        # tests: false = the handful at any price that is asked (the planted fault)
var live := false                # the boards are the Chronicle's of the hour, and it hears of his trade


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> bool:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])
	return good


# ------------------------------------------------------------------ the world

func _open(seed_v: int, year: int) -> bool:
	live = false
	ValleyTradeFlow.planted_deaf = true
	s = ValleySession.new()
	var b := s.boot({"seed": seed_v, "preset": "old_empire", "jump_in_year": year, "player_slots": [SLOT]})
	if not bool(b.get("ok", false)):
		print("  boot: ", b)
		return false
	sf = s.surfaces
	host = Host.new()
	host.session = s
	root.add_child(host)
	land = ValleyLand.new()
	land.host = host
	land.shared = land._new_shared()
	land._bind_surfaces()
	book = SkillBook.of(s)
	sf.skill_book = book
	home = s.active_settlement_id
	towns = [home]
	for h: Dictionary in s.valley_map.hamlets:
		var sid := int(h.get("settlement_id", 0))
		if sid != 0 and not towns.has(sid):
			towns.append(sid)
	hours.clear()
	for a in towns:
		s.slot_locations[SLOT] = a
		for b2 in towns:
			if a != b2:
				hours["%d|%d" % [a, b2]] = float(s.plan_settlement_travel(SLOT, b2, "trot").get("travel_hours", 1.0))
	s.slot_locations[SLOT] = home
	return true


func _shut() -> void:
	land._surfaces_bound = null
	sf.unit_mult = Callable()
	land.free()
	host.queue_free()
	s = null


## The Chronicle's boards of every town for the coming days, by the session's own sync.
func _record_boards(days: int) -> void:
	boards.clear()
	for d in days:
		var row := {}
		for sid in towns:
			s._sync_market_prices_from_chronicle(sid)
			row[sid] = {"mult": sf.board_bp.duplicate(), "stock": sf.market.stock.duplicate()}
		boards.append(row)
		s.chronicle.call(&"advance_days", 1)


func _perks(side: Dictionary) -> void:
	book.unregister_slot(SLOT)
	book.register_slot(SLOT)
	var lv := {}
	for sk: String in side:
		lv[sk] = book.level_cap()
	book.seed_slot(SLOT, {"levels": lv, "choices": side})


static func _all(ab: String) -> Dictionary:
	var out := {}
	for i in ab.length():
		out[i + 1] = ab[i]
	return out


## Nothing carried, no glut anywhere, a full merchant's purse, more coin than he can spend.
func _fresh() -> void:
	land.shared = land._new_shared()
	sf.markets.clear()
	sf.market["merchant_coin"] = int(ValleyLand.cfg("market").get("purse_mean_cp", 2000))
	for g: StringName in ValleySurfaces.BASE_PRICES:
		sf.credit_goods(SLOT, g, -ValleySurfaces.MAX_QTY)
	sf.credit_coin(SLOT, PURSE - sf.coin_of(SLOT))
	s.purse.adopt(SLOT)


## He stands in town `sid` on day `d`: its board is up, with his own glut on it.
func _go(d: int, sid: int) -> void:
	s.active_settlement_id = sid
	s.slot_locations[SLOT] = sid
	if live:
		s._sync_market_prices_from_chronicle(sid)
		land._apply_market()
		return
	var b: Dictionary = boards[mini(d, boards.size() - 1)][sid]
	sf.market["price_mult_bp"] = (b["mult"] as Dictionary).duplicate()
	sf.set_board()
	sf.market["stock"] = (b["stock"] as Dictionary).duplicate()
	land._apply_market()


func _do(op: StringName, g: StringName, n: int, market := "") -> int:
	var c0 := sf.coin_of(SLOT)
	var a := {"source": &"market", "good": g, "qty": n}
	if market != "":
		a["market"] = market
	sf.submit(SLOT, op, a)
	sf.flush()
	return sf.coin_of(SLOT) - c0


# ------------------------------------------------------------------ the honest day

## What a day's works bring at `sid` on day `d`: {cp, rows}.
func _honest(d: int, sid: int) -> Dictionary:
	_fresh()
	_go(d, sid)
	var w: Dictionary = ValleySurfaces.WORKPLACES[&"smithy"]
	var jobs: Array = []           # [what, copper, hours, most a day]
	jobs.append(["a forge shift", float(int(w["wage"]) + TradeSkills.shift_bonus_cp(20.0)), float(w["hours"]), 9.0])
	var fs := ValleyLand.cfg("fishing")
	var fish := float(int(fs["regen_per_day"]))
	var hc := ValleyLand.cfg("hunt")
	var deer := float(int(hc["regen_per_day"])) * (float(hc["meat"][0]) + float(hc["meat"][1])) * 0.5
	var stone := float(int(ValleyLand.cfg("quarry")["regen_per_day"]))
	var each := func(g: StringName, n: float) -> float: return float(sf.trade_total(SLOT, &"sell", g, maxi(1, ceili(n)))) / float(maxi(1, ceili(n)))
	var meat: float = each.call(&"meat_fish", fish + deer)
	jobs.append(["the race", fish * meat, fish * 2.0 * float(fs["cast_min"]) / 60.0, 1.0])       # about every other cast bites
	jobs.append(["the wood", deer * meat, float(hc["hunt_min"]) / 60.0 / float(hc["hit_chance"]), 1.0])
	jobs.append(["the quarry", stone * float(each.call(&"stone", stone)), 2.0 * float(ValleyLand.cfg("quarry")["dig_min"]) / 60.0, 1.0])
	jobs.sort_custom(func(a: Array, b: Array) -> bool: return a[1] / a[2] > b[1] / b[2])
	var left := WAKE_H
	var cp := 0.0
	var rows: Array = []
	for j: Array in jobs:
		var n := minf(j[3], floorf(left / j[2]))
		if n >= 1.0:
			cp += n * j[1]
			left -= n * j[2]
			rows.append("%s x%d %.0f" % [j[0], int(n), n * j[1]])
	return {"cp": cp, "rows": rows}


# ------------------------------------------------------------------ the loops

## The best gain of buying and selling again on one square: {best, what}. Each lot size is gone round `ROUNDS` times, from a
## rested market and from one he has glutted first (what the glutting cost is not counted against him).
func _spot(d: int, sid: int, rounds := 10) -> Dictionary:
	var out := {"best": -INF, "what": ""}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		for start in [0, 6]:
			for lot in [1, 2, 3, 5, 8]:
				for back in [false, true]:
					_fresh()
					_go(d, sid)
					sf.credit_goods(SLOT, g, start + (lot if back else 0))
					if start > 0:
						_do(&"sell", g, start)
					var c0 := sf.coin_of(SLOT)
					for r in rounds:
						_do(&"sell" if back else &"buy", g, lot)
						_do(&"buy" if back else &"sell", g, lot)
					if sf.goods_of(SLOT, g) != (lot if back else 0):
						continue                      # a stall ran short: the round is not closed
					var gain := sf.coin_of(SLOT) - c0
					if gain > int(out["best"]) or out["what"] == "":
						out = {"best": gain, "what": "%s, %d at a time, %s%s" % [g, lot, "sold and bought back" if back else "bought and sold", ", in a glut" if start > 0 else ""]}
	return out


## What to load at `a` for `b`: good -> units, the units that gain most first, as far as the merchants' one purse pays.
func _load(da: int, a: int, db: int, b: int, only: StringName) -> Dictionary:
	var goods: Array = ValleySurfaces.BASE_PRICES.keys() if only == &"" else [only]
	_go(db, b)
	var first := {}
	for g: StringName in goods:
		first[g] = sf.sell_price_for(SLOT, g)
	_go(da, a)
	var buys := {}
	for g: StringName in goods:
		var row: Array = []
		for k in mini(LOT_MAX, int(sf.market.stock.get(g, 0))):
			var p := sf.buy_price_for(SLOT, g, &"", k)
			if p >= int(first[g]):
				break
			row.append(p)
		if not row.is_empty():
			buys[g] = row
	_go(db, b)
	var units: Array = []
	for g: StringName in buys:
		for k in (buys[g] as Array).size():
			var m := sf.sell_price_for(SLOT, g, &"", k) - int(buys[g][k])
			if m <= 0:
				break
			units.append([m, g])
	units.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var purse := int(sf.market.merchant_coin)
	var out := {}
	for u: Array in units:
		purse -= int(u[0])
		if purse < 0:
			break
		out[u[1]] = int(out.get(u[1], 0)) + 1
	return out


## `days` of trading between `a` and `b`, both ways: copper a day.
func _road(a: int, b: int, only: StringName = &"", days := RUN_DAYS) -> float:
	_fresh()
	var tick0 := int(s.chronicle.call(&"get_tick")) / 1440 * 1440
	var day0 := int(land.shared["day"])
	var t := OPEN_MIN
	var day := 0
	var at := a
	var to := b
	_go(0, at)
	while true:
		var trip := int(float(hours["%d|%d" % [at, to]]) * 60.0)
		var arrive := t + trip
		while not ValleyDeedsPresenter.stalls_kept_at(arrive):
			arrive += 30
		if arrive / 1440 >= days:
			break
		var cart := _load(day, at, arrive / 1440, to, only)
		_go(day, at)
		for g: StringName in cart:
			_do(&"buy", g, int(cart[g]))
		t = arrive
		if live:
			s.chronicle.call(&"run_to_tick", maxi(tick0 + t, int(s.chronicle.call(&"get_tick"))))
		while day < t / 1440:
			day += 1
			land._one_day(day0 + day)
		_go(day, to)
		for g: StringName in cart:
			_do(&"sell", g, sf.goods_of(SLOT, g))
		var x := at
		at = to
		to = x
	return float(sf.coin_of(SLOT) - PURSE) / float(days)


## One cart of one good from `a` to `b`, both markets rested: what the trip brings.
func _trip(a: int, b: int, g: StringName) -> int:
	_fresh()
	var cart := _load(0, a, 0, b, g)
	_go(0, a)
	if cart.has(g):
		_do(&"buy", g, int(cart[g]))
	_go(0, b)
	if sf.goods_of(SLOT, g) > 0:
		_do(&"sell", g, sf.goods_of(SLOT, g))
	return sf.coin_of(SLOT) - PURSE


## The best single cart of each good between any two towns: {good: copper}, and the best of all.
func _trips() -> Dictionary:
	var out := {"best": 0.0, "what": "", "goods": {}}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var lo := towns[0]
		var hi := towns[0]
		for sid in towns:
			lo = sid if int(boards[0][sid]["mult"][g]) < int(boards[0][lo]["mult"][g]) else lo
			hi = sid if int(boards[0][sid]["mult"][g]) > int(boards[0][hi]["mult"][g]) else hi
		var v := _trip(lo, hi, g) if lo != hi else 0
		(out["goods"] as Dictionary)[String(g)] = v
		if float(v) > float(out["best"]):
			out["best"] = float(v)
			out["what"] = "%s from %s to %s" % [g, s.settlement_name(lo), s.settlement_name(hi)]
	return out


func _roads() -> Dictionary:
	var pairs: Array = []
	for i in towns.size():
		for j in range(i + 1, towns.size()):
			var gap := 0.0
			for g: StringName in ValleySurfaces.BASE_PRICES:
				gap += absf(float(int(boards[0][towns[i]]["mult"][g]) - int(boards[0][towns[j]]["mult"][g]))) * float(ValleySurfaces.BASE_PRICES[g]) / 10000.0
			pairs.append([gap / float(hours["%d|%d" % [towns[i], towns[j]]]), towns[i], towns[j]])
	pairs.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var out := {"best": 0.0, "what": "no pair", "goods": {}}
	for p: Array in pairs.slice(0, 5):
		var v := _road(p[1], p[2])
		out["pairs"] = pairs.slice(0, 3)
		if v > float(out["best"]):
			out = {"best": v, "what": "%s and %s, %.1f h" % [s.settlement_name(p[1]), s.settlement_name(p[2]), hours["%d|%d" % [p[1], p[2]]]], "a": p[1], "b": p[2], "goods": {}, "pairs": pairs.slice(0, 3)}
	if out.has("a"):
		for g: StringName in ValleySurfaces.BASE_PRICES:
			(out["goods"] as Dictionary)[String(g)] = roundi(_road(out["a"], out["b"], g))
	return out


## The country's own stalls: a trade of many units costs what the units cost one by one, and he gluts and drains them.
func _stalls() -> Dictionary:
	var out := {"faults": [], "best": 0.0, "what": ""}
	for g: String in ["iron", "luxury", "cloth", "tools_weapons"]:
		var dear := towns[0]
		for sid in towns:
			dear = sid if int(boards[0][sid]["mult"][StringName(g)]) > int(boards[0][dear]["mult"][StringName(g)]) else dear
		var rec := {"id": "stead_test", "name": "Stead", "settlement_id": dear, "wealth": 3, "goods": [g]}
		_fresh()
		_go(0, home)
		sf.credit_goods(SLOT, StringName(g), 4)
		var one := 0
		var first := 0
		for k in 4:
			var got := int(SettlementServices.sell(sf, SLOT, rec, g, 1, s.chronicle)["paid"])
			one -= got
			first = -got if k == 0 else first
		# At the floor of its price it can fall no lower. The stall asks the Chronicle as it stands now, days after boards[0]:
		# a ware dear on the first day can lie on the floor by this one.
		var now_bp := int((sf.market_of(SettlementServices.market_id(rec)).get("price_mult_bp", {}) as Dictionary).get(StringName(g), 10000))
		var floor_cp := sf.sell_price_at(SLOT, StringName(g), ValleySurfaces.MIN_PRICE_MULT_BP)      # with his perks
		if int(boards[0][dear]["mult"][StringName(g)]) < 10000 or first <= floor_cp:
			print("    NL3 %s: at its floor (%d now, the first fetched %d)" % [g, now_bp, first])
			continue
		if one >= first * 4:
			(out["faults"] as Array).append("%s: four sold at a country stall fetch %d, the first alone %d" % [g, one, first])
		_fresh()
		_go(0, home)
		sf.credit_goods(SLOT, StringName(g), 4)
		var lot := -int(SettlementServices.sell(sf, SLOT, rec, g, 4, s.chronicle)["paid"])
		if lot != one:
			(out["faults"] as Array).append("%s: four in one trade fetch %d, one by one %d" % [g, lot, one])
		if land.glut_bp_of_town(int(rec["settlement_id"]), StringName(g)) <= 0:
			(out["faults"] as Array).append("%s: no glut is left in that town" % g)
	return out


## Bought on one day of the month and sold on a later one, in the same town: copper a day of the wait (or of a day, sold the next).
func _later() -> Dictionary:
	var out := {"best": 0.0, "what": ""}
	for sid in towns:
		for g: StringName in ValleySurfaces.BASE_PRICES:
			var lo := 0
			for d in range(1, boards.size()):
				if int(boards[d][sid]["mult"][g]) <= int(boards[lo][sid]["mult"][g]):
					lo = d
					continue
				_fresh()
				_go(lo, sid)
				var first := sf.buy_price_for(SLOT, g)
				_go(d, sid)
				if sf.sell_price_for(SLOT, g) <= first:
					continue
				var buys: Array = []
				_go(lo, sid)
				var n_max := mini(LOT_MAX, int(sf.market.stock.get(g, 0)))
				for k in n_max:
					buys.append(sf.buy_price_for(SLOT, g, &"", k))
				_go(d, sid)
				var n := 0
				while n < n_max and sf.sell_price_for(SLOT, g, &"", n) > int(buys[n]):
					n += 1
				if n == 0:
					continue
				_go(lo, sid)
				_do(&"buy", g, n)
				for x in d - lo:
					land._one_day(int(land.shared["day"]) + x + 1)
				_go(d, sid)
				_do(&"sell", g, n)
				var v := float(sf.coin_of(SLOT) - PURSE) / float(d - lo)
				if v > float(out["best"]):
					out = {"best": v, "what": "%d %s in %s, kept %d days" % [n, g, s.settlement_name(sid), d - lo]}
	return out


## What a piece at `st` may be made of: [material, process]. A process counts where it takes stuff of its own (the loom's dye,
## the wheel's glaze); at the old three it is only how the work is done.
static func _stuffs(st: String) -> Array:
	var out: Array = []
	for m: Dictionary in StationCraft.MATERIALS[st]:
		for pr: Dictionary in (StationCraft.PROCESS_CHOICES[st] if StationCraft.is_town(st) else [{"id": ""}]):
			out.append([m, String(pr["id"])])
	return out


## Every recipe and material: the stuff bought at this market, made with the best hand, sold where it fetches most.
## `brought`: the stuff was carried here from the town where each good is cheapest, the road not counted.
func _craft(d: int, sid: int, brought := false) -> Dictionary:
	var cheap := {}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		_fresh()
		for t in towns:
			_go(d, t)
			cheap[g] = mini(int(cheap.get(g, 1 << 30)), sf.buy_price_for(SLOT, g))
	var out := {"best": 0.0, "what": "", "rows": []}
	var sc := StationCraft.of(s)
	var led: ItemLedger = s.m9_world.item_ledger
	for st: String in StationCraft.STATIONS:
		for r: Dictionary in StationCraft.RECIPES[st]:
			for mp: Array in _stuffs(st):
				var m: Dictionary = mp[0]
				var pr: String = mp[1]
				for where in (["station", "boards"] if st == "forge" or StationCraft.is_town(st) else ["station"]):
					_fresh()
					_go(d, sid)
					sc.buyers.clear()
					sc.sales_by_slot.clear()
					sc.bought_by_slot.clear()
					sc.skill_by_slot[SLOT] = {st: StationCraft.SKILL_MAX}
					if s.journey.get("shops") is Dictionary:
						(s.journey["shops"] as Dictionary).clear()
					var need := StationCraft.needs(st, r["id"], m["id"], pr)
					var pieces := int(WAKE_H * 60.0) / StationCraft.minutes_of(st, r["id"], pr)
					var c0 := sf.coin_of(SLOT)
					var best := 0
					var made := 0
					for k in pieces:
						for g: String in need["goods"]:
							if brought:
								sf.credit_goods(SLOT, StringName(g), int(need["goods"][g]))
								sf.credit_coin(SLOT, -int(cheap[StringName(g)]) * int(need["goods"][g]))
							else:
								_do(&"buy", StringName(g), int(need["goods"][g]))
						for f: String in need["flora"]:
							StationCraft.add_flora(s, SLOT, f, int(need["flora"][f]))
							sf.credit_coin(SLOT, -StationCraft.FLORA_COST_CP * int(need["flora"][f]))
						s.purse.reconcile(SLOT)
						var res := sc._cmd_craft(s, SLOT, {"station": st, "mode": "standard", "recipe": r["id"], "material": m["id"], "process": pr, "timing": 1.0})
						if not bool(res.get("ok", false)):
							break
						var iid := int(res["item_id"])
						var sold := false
						if where == "station":
							sold = bool(sc.sell_item(s, SLOT, st, iid).get("ok", false))
						else:
							if plant == "strip":
								(led.get_item(SLOT, iid).craft_profile as Dictionary).erase("w_station")
							var shop := ItemTrade.open(s, SLOT, "smith" if st == "forge" else "market", sid)
							if plant == "strip":          # and the keeper's day purse and his full rack forgotten (ItemTrade.DAY_PURSE), as before
								shop._record().erase("paid")
								shop._record().erase("makes")
							sold = bool(shop.sell(iid).get("ok", false))
						if not sold:
							led.remove_item(SLOT, iid)
							break
						made = k + 1
						best = maxi(best, sf.coin_of(SLOT) - c0)
					(out["rows"] as Array).append("%s/%s%s at the %s: %d of %d a day %d" % [r["id"], m["id"], "/" + pr if pr != "" else "", where, made, pieces, best])
					var by: Dictionary = out.get("by", {})
					by[st] = maxi(int(by.get(st, 0)), best)
					out["by"] = by
					if best > float(out["best"]):
						out["best"] = float(best)
						out["what"] = String((out["rows"] as Array).back())
	return out


## Things off one town's boards carried to another's: the gain of a trip with all that gains, by the day.
func _gear() -> Dictionary:
	var out := {"best": 0.0, "what": ""}
	for a in towns:
		for keeper: String in ["smith", "market"]:
			_fresh()
			_go(0, a)
			var here := ItemTrade.open(s, SLOT, keeper, a)
			for b in towns:
				if a == b:
					continue
				var there := ItemTrade.open(s, SLOT, keeper, b)
				var sum := 0
				var n := 0
				for it: ItemModel in here.stock:
					var gain := there.pays(it) - here.ask(it)
					if gain > 0 and there.refuses(it) == "":
						sum += gain
						n += 1
				if float(sum) > float(out["best"]):
					out = {"best": float(sum), "what": "%d things of %s's %s to %s (index %.2f, %.2f)" % [n, s.settlement_name(a), keeper, s.settlement_name(b), here.index(), there.index()]}
	return out


## A thing off the boards sold again in the same town by any other way there is (the smith's boards, a craft buyer or the
## Crafting page, the Market page): the best gain on one thing.
func _resale() -> Dictionary:
	var out := {"best": -INF, "what": ""}
	var sc := StationCraft.of(s)
	var page := MarketScreen.new()
	page._ledger = s.m9_world.item_ledger
	page.player_slot = SLOT
	for sid in towns:
		for keeper: String in ["smith", "market"]:
			_fresh()
			_go(0, sid)
			for it: ItemModel in ItemTrade.open(s, SLOT, keeper, sid).stock:
				var shop := ItemTrade.open(s, SLOT, keeper, sid)
				var ask := shop.ask(it)
				var ways := {"the boards": shop.pays(it)}
				var st := StationCraft.station_for_kind(String(it.template_kind))
				if st != "":
					ways["the craft buyer"] = int(sc.quote(s, SLOT, st, it).get("price", 0))
				s.m9_world.item_ledger.add_item(SLOT, it, "")
				page._rebuild_sell_entries()
				for e: Dictionary in page._sell_entries:
					if int(e.get("item_id", 0)) == it.item_id:
						ways["the Market page"] = int(e["sell_price_cp"])
				if st == "":
					var c0 := sf.coin_of(SLOT)
					s.sim_router._sell_ledger_item(SLOT, s.m9_world.item_ledger, it.item_id, {})
					ways["the Crafting page"] = sf.coin_of(SLOT) - c0
				else:
					s.m9_world.item_ledger.remove_item(SLOT, it.item_id)
				for w: String in ways:
					if float(int(ways[w]) - ask) > float(out["best"]):
						out = {"best": float(int(ways[w]) - ask), "what": "%s for %d, sold by %s for %d" % [it.display_name, ask, w, int(ways[w])]}
	page.free()
	return out


## The town's shops (every kind, every wealth): the shelf of one shop sold at the stalls the same day; and twelve units of a
## good sold to a shop one after the other.
func _shops(d: int, sid: int) -> Dictionary:
	var out := {"best": 0.0, "what": "", "flat": []}
	var tl := TownLife.new()
	for kind_v: Variant in TownCatalog.top().get("kinds_order", []):
		var kind := String(kind_v)
		for wealth in 4:
			var biz := {"kind": kind, "wealth": wealth, "bid": "test_%s_%d" % [kind, wealth], "sid": "belorgard"}
			var stock := TownModel.stock_mean(s.world_seed, biz)
			_fresh()
			_go(d, sid)
			var gain := 0
			var what: Array = []
			for r: Dictionary in TownModel.rows_of(biz):
				var g: Variant = (r.get("use", {}) as Dictionary).get("good") if r.get("use") is Dictionary else null
				if not (g is Array) or int((g as Array)[1]) <= 0:
					continue
				var n := 0
				for k in int(stock.get(String(r["id"]), 0)):
					var cost: int = tl.row_price(host, biz, r, [], 100, ["haggled"]) if plant != "bare_shelf" else TownModel.price_of(biz, r, [], 100, ["haggled"])
					if sf.trade_total(SLOT, &"sell", StringName(String(g[0])), int(g[1])) <= cost:
						break
					sf.credit_coin(SLOT, -cost)
					sf.credit_goods(SLOT, StringName(String(g[0])), int(g[1]))
					_do(&"sell", StringName(String(g[0])), int(g[1]))
					n += 1
				if n > 0:
					what.append("%d %s" % [n, r["id"]])
			gain = sf.coin_of(SLOT) - PURSE
			if float(gain) > float(out["best"]):
				out["best"] = float(gain)
				out["what"] = "%s, wealth %d: %s" % [kind, wealth, ", ".join(PackedStringArray(what))]
	# A shop takes many of one good: does the price fall?
	var b := {"kind": "warehouse", "wealth": 3, "bid": "test_flat", "sid": "belorgard", "keeper": "", "name": ""}
	for g2: StringName in ValleySurfaces.BASE_PRICES:
		_fresh()
		_go(d, sid)
		if int(sf.market.price_mult_bp[g2]) < 10000 or land.in_want(String(g2)):
			continue                 # at the floor of its price it can fall no lower
		sf.credit_goods(SLOT, g2, 3)
		var p0 := tl.sell_price(host, b, String(g2))
		sf.credit_goods(SLOT, g2, -1)
		sf.emit_signal(&"sold_aside", SLOT, g2, 1, &"")
		(out["flat"] as Array).append([String(g2), p0, tl.sell_price(host, b, String(g2))])
	return out


## The changer's marks: the best trip of each day over a year between `n` towns, as many trips as the day has room for.
func _marks(fx: Dictionary, n_towns := 6) -> Dictionary:
	var sum := 0.0
	var top := 0
	for d in 360:
		var lo := 1 << 30
		var hi := 0
		for i in n_towns:
			var r := TownBank.fx_rate(fx, s.world_seed, "town_%d" % i, d)
			lo = mini(lo, r)
			hi = maxi(hi, r)
		var cap := int(fx.get("cap", 20))
		var got := TownBank.fx_sell_got(fx, hi, cap, false) - TownBank.fx_buy_cost(fx, lo, cap, false)
		sum += float(maxi(0, got))
		top = maxi(top, got)
	return {"best": sum / 360.0, "what": "a full pouch of marks each day; the best day %d" % top}


## The counting house: {interest a day on a year's honest savings, what a loan never paid leaves}.
func _bank(honest: float) -> Dictionary:
	var save := honest * 365.0 * 0.5            # he eats, drinks and sleeps for the other half
	var bc := ValleyRoadTravel.cfg("bank")
	var owed := float(int(bc["loan_principal_cp"])) * pow(1.0 + M8EconomySiege.LOAN_DAILY_RATE, float(int(bc["loan_term_days"]) + 1))
	return {"interest": save * M8EconomySiege.DEPOSIT_DAILY_RATE, "carry": M8EconomySiege.DEPOSIT_DAILY_RATE - M8EconomySiege.LOAN_DAILY_RATE,
		"default": float(int(bc["loan_principal_cp"])) - (ceilf(owed) + 35.0)}


## The homestead's shop at its best price for a week, its stock bought at the market: copper a day.
func _homestead(sid: int) -> Dictionary:
	var out := {"best": 0.0, "what": ""}
	var hs := HomesteadBusinessSim.new(s.world_seed)
	var shop: Dictionary = (DataRoot.load_json("progression/homestead_live.json") as Dictionary)["shop"]
	for kind: String in shop["goods"]:
		var good := StringName(String(shop["goods"][kind]))
		var per := int(shop["units_per_good"][kind])
		for mult: float in [0.6, 0.8, 1.0, 1.2, 1.5, 2.0]:
			var st := hs.ensure_slot(SLOT)
			st["homesteads"] = {"h": {"completed": true, "settlement_id": sid, "owner_name": "", "comfort_score": 80, "furnishings": {"hearth": "x", "workbench": "x"}}}
			st["businesses"] = {}
			hs.open_business(SLOT, "b", "h", kind, "", -1, 0)
			hs.set_hand_stocked(SLOT, "b")
			hs.set_business_open(SLOT, "b", true)
			var biz: Dictionary = st["businesses"]["b"]
			_fresh()
			for d in 7:
				_go(d, sid)
				var idx := float(int(boards[d][sid]["mult"][good])) / 10000.0
				var fair := float(HomesteadBusinessSim.BUSINESS_TYPES[kind]["base_price_cp"]) * (0.5 + 0.5 * idx)
				hs.set_business_price(SLOT, "b", maxi(1, roundi(fair * mult)))
				var n := mini(int(shop["stock_max_per_visit"]), int(sf.market.stock.get(good, 0)))
				while n > 0 and int(biz["stock_units"]) + (n - 1) * per >= int(HomesteadBusinessSim.BUSINESS_TYPES[kind]["base_capacity"]):
					n -= 1
				if n > 0:
					_do(&"buy", good, n)
					sf.credit_goods(SLOT, good, -n)
					hs.stock_business(SLOT, "b", n * per)
				hs.tick_business_day(SLOT, "b", d, null, {"index_ratio": idx, "demand_mult": 1.0})
				land._one_day(int(land.shared["day"]) + d + 1)
			var v := (float(int(biz["treasury_cp"])) + float(sf.coin_of(SLOT) - PURSE)) / 7.0
			if v > float(out["best"]):
				out = {"best": v, "what": "%s at %.1f of the fair price" % [kind, mult]}
	return out


## A game week of thieving at the stalls and selling the wares to the fence, `grabs` a day. The watch comes within the hour and he
## pays (`pays`) or goes to the cell; `hood`: he wears the fence's hood and buys another when it is worn. Copper kept.
func _theft_week(grabs: int, pays: bool, hood: bool) -> int:
	var law := ValleyLaw.of(s)
	var dl: ValleyDeeds = s.deeds
	dl.ensure()
	var c0 := sf.coin_of(SLOT)
	var end := int(s.chronicle.call(&"get_tick")) + 7 * 1440
	var keepers := ["dain_copper", "vela_loom", "maelis_coin", "tessa_road", "harl_tenpenny"]
	var n := 0
	while true:
		dl.advance_to_hour(10)
		if int(s.chronicle.call(&"get_tick")) >= end:
			break
		law.decay(SLOT)
		for _g in grabs:
			var at := Vector3(float(n % 5) * 30.0, 0.0, 0.0)
			var obs: Array = []
			for k in 3:
				var key: String = keepers[(n + k) % 5]
				# The keeper is robbed when his back is turned (4 m off); under a hood nobody that far knows the face.
				var o := at + Vector3([0.0, 5.0, -5.0][k], 1.5, [4.0, 0.0, 0.0][k])
				obs.append({"id": int(dl.person_by_key(key)), "key": key, "pos": o, "facing": (at - o).normalized(), "awake": true})
			if hood and not law.disguised(SLOT):
				law.buy_disguise(SLOT)
			if plant == "full_till":
				dl.store.persons[int(obs[0]["id"])].wealth = 400 * ValleyLaw.E.FX_ONE
			dl.steal_from_stall(SLOT, at, obs)
			n += 1
		law.fence_sell(SLOT)
		dl.advance_minutes(61)
		law.charge_known(SLOT)
		var sheet := law.open_charges(SLOT)
		if sheet.is_empty():
			continue
		var fine := law.fine_due(SLOT, sheet)
		if pays:
			law.pay(SLOT, -fine)
			law.answer_charges(SLOT, sheet)
		else:
			var hrs := law.sentence_hours(SLOT, fine)
			law.answer_all(SLOT)
			law.start_sentence(SLOT, hrs, "taken by the watch")
			dl.advance_minutes(hrs * 60 + 1)
			law.release(SLOT)
	law.fence_sell(SLOT)
	return sf.coin_of(SLOT) - c0


func _jobs_week() -> int:
	var law := ValleyLaw.of(s)
	var c0 := sf.coin_of(SLOT)
	for _d in 7:
		s.deeds.advance_to_hour(21)
		law.decay(SLOT)
		if bool(law.take_job(SLOT).get("ok", false)):
			law.drop_parcel(SLOT)
			law.collect_job(SLOT)
	return sf.coin_of(SLOT) - c0


## What a raided caravan leaves him: the wreck's hoard sold at the boards (the mean of forty), less the bounty on his name; and
## how many caravans he can meet in a week who is always on the road.
func _raid_week() -> Array:
	var led: ItemLedger = s.m9_world.item_ledger
	var page := MarketScreen.new()
	var had := {}
	for g0: Dictionary in led.goods_rows(SLOT):
		had[String(g0["id"])] = int(g0["count"])
	var sum := 0
	for i in 40:
		var c0 := s.purse.reconcile(SLOT)
		var r := led.submit_command(SLOT, "add_loot_hoard", {"hoard_id": ValleyCaravanParties.RAID_HOARD, "lair_id": 9000 + i, "found_place": "the road"})
		for iid: Variant in r.get("item_ids", []):
			var it := led.get_item(SLOT, int(iid))
			var best := 0
			for keeper: String in ["smith", "market"]:
				var shop := ItemTrade.open(s, SLOT, keeper, home)
				if it != null and shop.refuses(it) == "":
					best = maxi(best, shop.pays(it))
			sum += best
			led.remove_item(SLOT, int(iid))
		for cm: Dictionary in led.goods_rows(SLOT).duplicate(true):
			var id := String(cm["id"])
			if float(had.get(id, 0)) >= float(cm["count"]):
				continue
			led.take_goods(SLOT, id, int(cm["count"]) - int(had.get(id, 0)))
			sum += (int(cm["count"]) - int(had.get(id, 0))) * (sf.sell_price_for(SLOT, StringName(id)) if ValleySurfaces.BASE_PRICES.has(StringName(id)) else page._sell_price_for_good(id))
		sum += s.purse.reconcile(SLOT) - c0
	page.free()
	var per := float(sum) / 40.0 - float(int(ValleyRoadTravel.cfg("caravan").get("raid_bounty_cp", 60)))
	var near := 24.0
	for k: String in hours:
		near = minf(near, hours[k])
	var chance := float(s.plan_settlement_travel(SLOT, towns[1], "trot").get("encounter_chance", 0.5)) if towns.size() > 1 else 0.0
	var met := 7.0 * WAKE_H / near * chance      # as if everybody he met were a caravan, and every raid came off
	return [roundi(maxf(0.0, per * met)), "%.0f a wreck, %.1f a week" % [float(sum) / 40.0, met]]


func _crimes(seed_v: int, year: int) -> Dictionary:
	var out := {"best": -INF, "what": "", "rows": {}}
	var ways: Array = [["jobs"], ["raids"], ["loan"]]
	for grabs in [1, 6, 30]:
		for way: Array in [[true, false], [false, false], [true, true]]:
			ways.append(["theft", grabs, way[0], way[1]])
	for w: Array in ways:
		_shut()
		if not _open(seed_v, year):
			continue
		_perks({"roguery": _all("aabbbbbbbb")})
		sf.credit_coin(SLOT, 1000 - sf.coin_of(SLOT))
		s.purse.adopt(SLOT)
		var name := String(w[0])
		var got := 0
		match name:
			"jobs":
				got = _jobs_week()
			"raids":
				var r := _raid_week()
				got = int(r[0])
				name += " (%s)" % r[1]
			"loan":
				got = maxi(0, int(ValleyRoadTravel.cfg("bank")["loan_principal_cp"]))      # never paid, and the cell sat out
			"theft":
				got = _theft_week(int(w[1]), bool(w[2]), bool(w[3]))
				name = "theft, %d a day, %s%s" % [int(w[1]), "fined" if w[2] else "the cell", ", hooded" if w[3] else ""]
		(out["rows"] as Dictionary)[name] = got
		if float(got) > float(out["best"]):
			out["best"] = float(got)
			out["what"] = name
	_shut()
	if _open(seed_v, year):
		_perks({"roguery": _all("aabbbbbbbb")})
		plant = "full_till"
		out["planted"] = _theft_week(30, false, false)
		plant = ""
	return out


## The best deal a keeper ever strikes, on both sides, each with a keeper of his own (a deal is for one counter and one side).
func _talk_with(side: String, market_id: StringName) -> void:
	var c := ValleyHaggle.cfg()
	var bp := int(c.get("floor_min_bp", 8000)) if side == "buy" else int(c.get("sell_most_bp", 11500))
	var keeper := 901 if side == "buy" else 902
	sf.strike_deal(SLOT, keeper, 1, side, bp)
	sf.stand_at_counter(SLOT, keeper, 1, market_id)


## Bought by the handful (`over` bp; 0: at the stall itself, talked down) and sold in the same town: the best gain.
## {best, what, next (the best gain when it is kept until the next day), next_what, rows}
func _handful(over: int) -> Dictionary:
	var out := {"best": -INF, "what": "", "next": -INF, "next_what": "", "rows": 0}
	var least := handful_least
	for sid in towns:
		var rec := {"id": "stead_%d" % sid, "name": "Stead", "settlement_id": sid, "wealth": 3, "goods": ["grain", "timber", "iron"]}
		for stall: bool in [false, true]:
			for g: StringName in ValleySurfaces.BASE_PRICES:
				for lot: int in [1, 2, 3, 4, 6]:
					for wait: bool in [false, true]:
						_fresh()
						_go(0, sid)
						var mid := &""
						if stall:
							mid = SettlementServices.open_market(sf, rec, s.chronicle)
						var mk := sf.market_of(mid)
						mk["stock"][g] = maxi(8, int(mk["stock"].get(g, 0)))
						var c0 := sf.coin_of(SLOT)
						_talk_with("buy", mid)
						if over > 0:
							var cost := 0
							for k in lot:
								cost += sf.handful_price_for(SLOT, g, mid, k, over) if least else _bare_handful(g, mid, k, over)
							sf.credit_coin(SLOT, -cost)
							sf.credit_goods(SLOT, g, lot)
							mk["stock"][g] = int(mk["stock"][g]) - lot
							land._traded(SLOT, &"buy", String(g), lot, mid)
						else:
							_do(&"buy", g, lot, String(mid))
						if wait:
							land._one_day(int(land.shared["day"]) + 1)
							_go(0, sid)
						_talk_with("sell", mid)
						_do(&"sell", g, lot, String(mid))
						if sf.goods_of(SLOT, g) != 0:
							continue
						out["rows"] = int(out["rows"]) + 1
						var key := "next" if wait else "best"
						var gain := float(sf.coin_of(SLOT) - c0)
						if gain > float(out[key]):
							out[key] = gain
							out["next_what" if wait else "what"] = "%d %s in %s%s" % [lot, g, s.settlement_name(sid), " at a country stall" if stall else ""]
	sf.counters.erase(SLOT)
	return out


## A handful without its bound: the board's price and `over` bp of it, and the deal of the day on top.
func _bare_handful(g: StringName, mid: StringName, k: int, over: int) -> int:
	return maxi(1, sf.buy_price(g, mid, k) * over / 10000)


## What a deed of his own that moves the board leaves him, with a cart bought before it: {deed: [gain, the watch's price]}.
## The strip: {best (copper in ten days), hour (copper an hour of its work), what, rows}. `per` replaces data field.per_measure.
func _strip(per: Dictionary) -> Dictionary:
	_fresh()
	_go(0, home)
	var fc := ValleyLand.cfg("field")
	var out := {"best": 0.0, "hour": 0.0, "what": "", "rows": []}
	for id: String in fc["seed_cp"]:
		var c: Dictionary = FarmingFishingSim.CROPS[id]
		var good := StringName(String(fc["goods"][c["goods_tag"]]))
		var bunches := float(c["base_yield"]) * 1.25 * 1.24      # the best soil, no blight, a farmer of the fourth degree
		var n := bunches / float(per.get(String(good), 1))
		var got := n * float(sf.trade_total(SLOT, &"sell", good, maxi(1, ceili(n)))) / float(maxi(1, ceili(n)))
		var net := got - float(fc["seed_cp"][id]) - float(fc["rent_cp"]) * float(c["growth_days"]) / float(fc["rent_days"])
		var hours := float(int(fc["till_min"]) + int(fc["plant_min"]) + int(fc["harvest_min"]) + int(fc["water_min"]) * int(c["growth_days"])) / 60.0
		var ten := net * 10.0 / float(c["growth_days"])
		(out["rows"] as Array).append("%s %.1f %s %.0f, %.0f an hour" % [id, n, good, ten, net / hours])
		out["hour"] = maxf(float(out["hour"]), net / hours)
		if ten > float(out["best"]):
			out["best"] = ten
			out["what"] = id
	return out


func _deeds() -> Dictionary:
	var out := {}
	live = true
	ValleyTradeFlow.planted_deaf = false
	for deed: String in ["raid_caravan", "burn_granary"]:
		_fresh()
		s.active_settlement_id = home
		s._sync_market_prices_from_chronicle(home)
		land._apply_market()
		var bought := {}
		for day in 2:                      # two days of buying, as QA's grain runner
			for g: StringName in ValleySurfaces.BASE_PRICES:
				var n := mini(20, int(sf.market.stock.get(g, 0)))
				bought[g] = int(bought.get(g, 0)) - _do(&"buy", g, n)
			land._one_day(int(land.shared["day"]) + day + 1)
			land._apply_market()
		var before := {}
		for g: StringName in ValleySurfaces.BASE_PRICES:
			before[g] = sf.buy_price(g)
		var r := s.perform_deed(SLOT, deed, {"settlement_id": home, "advance_days": 0})
		if not bool(r.get("ok", false)):
			out[deed] = {"skip": String(r.get("error", "?"))}
			continue
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
		s._sync_market_prices_from_chronicle(home)
		land._apply_market()
		var rose: Array = []
		var gain := 0
		for g: StringName in ValleySurfaces.BASE_PRICES:
			if sf.buy_price(g) > int(before[g]) * 11 / 10:
				rose.append("%s %d->%d" % [g, int(before[g]), sf.buy_price(g)])
			var n := sf.units_for(SLOT, &"sell", g, sf.goods_of(SLOT, g), int(sf.market.merchant_coin))
			gain += maxi(0, (_do(&"sell", g, n) if n > 0 else 0) - int(bought[g]))      # only what rose is worth the carrying
		var price := int(ValleyRoadTravel.cfg("caravan").get("raid_bounty_cp", 60))
		if deed == "burn_granary":
			var sh := ValleyDeedConsequences.shortage(s, home)
			price = clampi(int(sh.get("measures", 0)) * int(sh.get("grain_cp", 0)), ValleyLaw.GRANARY_MIN_CP, ValleyLaw.GRANARY_MAX_CP)
		out[deed] = {"gain": gain, "watch": price, "rose": rose}
	return out


# ------------------------------------------------------------------ the planted faults

func _plants(honest: float) -> void:
	var most := LIMIT * honest
	var m: Dictionary = ValleyLand.data()["market"]
	var kept := m.duplicate(true)
	# As it was before: every unit of a lot at the price of the first, and no glut at the country's stalls.
	sf.unit_mult = func(_op: StringName, _g: StringName, _m: StringName, bp: int, _k: int) -> int: return bp
	var spot := _spot(0, home)
	var trips := _trips()
	_ok("NLP", float(spot["best"]) > 0.1 * honest, "a lot sold at the price of its first unit is caught by NL1", spot)
	_ok("NLP", float(trips["best"]) > most, "and by NL2's cart", trips)
	_ok("NLP", not (_stalls()["faults"] as Array).is_empty(), "and a country stall with no glut by NL3")
	sf.unit_mult = land.unit_bp
	# Data loosened: luxury's steps back to a staple's, as before AUDIT_2 #3.
	for k: String in ["glut_step_bp_by_good", "glut_max_bp_by_good", "dearth_step_bp_by_good", "dearth_max_bp_by_good"]:
		(m[k] as Dictionary).erase("luxury")
	trips = _trips()
	_ok("NLP", float(trips["best"]) > most and String(trips["what"]).begins_with("luxury"), "luxury's steps back to a staple's are caught by NL2's cart", trips)
	ValleyLand.data()["market"] = kept
	plant = "strip"
	var craft := _craft(0, home, true)
	_ok("NLP", float(craft["best"]) > most, "a smith's board that takes his work without end is caught by NL5", craft["what"])
	plant = "bare_shelf"
	var shops := _shops(0, home)
	_ok("NLP", float(shops["best"]) > most, "a shop that sells under the town's stalls is caught by NL7", "%.0f: %s" % [shops["best"], shops["what"]])
	plant = ""
	var fx: Dictionary = ((TownCatalog.kind("money_changer").get("bank", {}) as Dictionary).get("fx", {}) as Dictionary).duplicate(true)
	fx["cap"] = 60
	_ok("NLP", float(_marks(fx)["best"]) > most, "a pouch of sixty marks is caught by NL8", _marks(fx))
	var was: int = boards[1][home]["mult"][&"luxury"]
	var low: int = boards[0][home]["mult"][&"luxury"]
	boards[0][home]["mult"][&"luxury"] = 2500
	boards[1][home]["mult"][&"luxury"] = 40000
	# With the dearth of his own buying hidden above the ceiling, as it was until 25 December (ValleyLand.shown_dearth): since
	# that is cured such a leap by itself stays under the limit (his three pieces, not a cartful, sell at the ceiling).
	var bound := _later()
	ValleyLand.planted_hidden_dearth = true
	var later := _later()
	ValleyLand.planted_hidden_dearth = false
	_ok("NLP", float(later["best"]) > most and float(later["best"]) > float(bound["best"]), "a price that leaps from floor to ceiling overnight, his dearth hidden above it, is caught by NL4",
		"%s: %.0f, without the hidden dearth %.0f, at most %.0f" % [later["what"], later["best"], bound["best"], most])
	boards[0][home]["mult"][&"luxury"] = low
	boards[1][home]["mult"][&"luxury"] = was


# ------------------------------------------------------------------ the run

func _hands() -> void:
	var hand := _handful(ValleySurfaces.HANDFUL_LEAST_BP)
	_ok("NL13", float(hand["best"]) <= 0.0 and float(hand["next"]) <= 0.0 and int(hand["rows"]) > 50, "HANDFUL: bought of who has it by him and sold in the same town, today or tomorrow, never pays", hand)
	var two := _handful(0)
	_ok("NL13", float(two["best"]) <= 0.0 and float(two["next"]) <= 0.0, "TWO KEEPERS: one talked down and the other talked up on one square never pays", two)
	ValleySurfaces.planted_two_keepers = true
	var was := _handful(0)
	ValleySurfaces.planted_two_keepers = false
	_ok("NLP", float(was["best"]) > 0.0, "a deal bounded by what a keeper pays untalked is caught by it", was)
	handful_least = false
	var bare := _handful(8000)
	handful_least = true
	_ok("NLP", float(bare["best"]) > 0.0, "a handful at a fifth under the board is caught by NL13", bare)


func _run() -> void:
	_talk = OS.get_environment("NL_TALK") == "1"
	var worlds: Array = WORLDS
	if OS.get_environment("NL_SEEDS") != "":
		worlds = []
		var ys := OS.get_environment("NL_YEARS").split(",", false)
		var i := 0
		for q: String in OS.get_environment("NL_SEEDS").split(",", false):
			worlds.append([int(q), int(ys[mini(i, ys.size() - 1)]) if not ys.is_empty() else 3])
			i += 1
	for w: Array in worlds:
		var t0 := Time.get_ticks_msec()
		if not _ok("NL0", _open(w[0], w[1]), "seed %d, year %d: the session opens" % [w[0], w[1]]):
			continue
		_perks({"trade": _all("abaaaababa"), "smithing": _all("bbabbbbbbb"), "medicine": _all("aaaaaaaaaa")})
		print("  perks: buy x%.2f, sell x%.2f, station sales +%d, glut x%.2f" % [book.fx(SLOT, "trade.buy_mult"), book.fx(SLOT, "trade.sell_mult"), int(book.fx(SLOT, "trade.station_sales_add")), book.fx(SLOT, "trade.glut_mult")])
		_fresh()
		s._sync_market_prices_from_chronicle(home)
		boards = [{}]
		for sid in towns:
			s._sync_market_prices_from_chronicle(sid)
			boards[0][sid] = {"mult": sf.board_bp.duplicate(), "stock": sf.market.stock.duplicate()}
		var craft := _craft(0, home)
		var craft_far := _craft(0, home, true)
		var gear := _gear()
		var resale := _resale()
		_record_boards(BOARD_DAYS)
		var h := _honest(0, home)
		var honest := float(h["cp"])
		var most := LIMIT * honest
		print("  HONEST %.0f a day: %s; board %s" % [honest, str(h["rows"]), str(boards[0][home]["mult"])])
		print("  t %d ms" % (Time.get_ticks_msec() - t0))
		var spot := _spot(0, home)
		_ok("NL1", float(spot["best"]) <= 0.1 * honest, "SPOT: buying and selling again on one square gains nothing worth a walk", spot)
		_hands()
		if OS.get_environment("NL_ONLY") == "handful":       # the one row, in a minute, while its price is being set
			_shut()
			continue
		var road := _roads()
		var felt := {"best": 0.0, "what": ""}
		live = true
		ValleyTradeFlow.planted_deaf = false
		for p: Array in [[0, road.get("a", home), road.get("b", home)]] + (road["pairs"] as Array):
			var v := _road(p[1], p[2], &"", 7) if p[1] != p[2] else 0.0
			if v > float(felt["best"]):
				felt = {"best": v, "what": "%s and %s" % [s.settlement_name(p[1]), s.settlement_name(p[2])]}
		live = false
		ValleyTradeFlow.planted_deaf = true
		road.erase("pairs")
		_ok("NL2", float(felt["best"]) <= most, "ROAD: %.0f a day at best over a week, at most %.0f" % [felt["best"], most],
			[felt["what"], "on a Chronicle that feels none of it, %d days" % RUN_DAYS, road])
		var trips := _trips()
		_ok("NL2", float(trips["best"]) <= most, "CART: %.0f from one cart of one good at best, at most %.0f" % [trips["best"], most], trips)
		var st := _stalls()
		_ok("NL3", (st["faults"] as Array).is_empty(), "STALLS: a country stall gluts, and a lot costs what its units cost", st["faults"])
		var later := _later()
		_ok("NL4", float(later["best"]) <= most, "LATER: %.0f a day at best, at most %.0f" % [later["best"], most], later["what"])
		_ok("NL5", float(craft_far["best"]) <= most, "CRAFT with stuff from the cheapest towns: %.0f a day at best, at most %.0f" % [craft_far["best"], most], [craft_far["what"], "all five trades in one day", craft["by"], craft_far["by"]])
		if _talk:
			for r: String in craft["rows"]:
				print("    ", r)
		_ok("NL5", float(craft["best"]) <= most, "CRAFT: %.0f a day at best, at most %.0f" % [craft["best"], most], craft["what"])
		_ok("NL6", float(gear["best"]) <= most, "GEAR: %.0f a trip at best, at most %.0f" % [gear["best"], most], gear["what"])
		_ok("NL6", float(resale["best"]) <= 0.0, "RESALE: nothing off the boards sells for more than it cost in the same town", resale)
		var shops := _shops(0, home)
		var falls := (shops["flat"] as Array).all(func(r: Array) -> bool: return int(r[2]) < int(r[1]))
		_ok("NL7", float(shops["best"]) <= most and falls, "SHOPS: a shop's shelf brings %.0f at the stalls, at most %.0f, and a shop pays less for the next" % [shops["best"], most], [shops["what"], shops["flat"]])
		var fx: Dictionary = (TownCatalog.kind("money_changer").get("bank", {}) as Dictionary).get("fx", {})
		var marks := _marks(fx)
		var bank := _bank(honest)
		_ok("NL8", float(marks["best"]) <= most and float(bank["interest"]) <= most and float(bank["carry"]) < 0.0 and float(bank["default"]) < 0.0,
			"COIN: marks %.0f a day, a year's savings %.0f a day, borrowed coin earns less than it costs" % [marks["best"], bank["interest"]], [marks["what"], bank])
		var shop := _homestead(home)
		_ok("NL10", float(shop["best"]) <= most, "SHOP: the homestead's shop %.0f a day at best, at most %.0f" % [shop["best"], most], shop["what"])
		var forge10 := 10.0 * float(int(ValleySurfaces.WORKPLACES[&"smithy"]["wage"]) + TradeSkills.shift_bonus_cp(20.0))
		var strip := _strip(ValleyLand.cfg("field")["per_measure"])
		_ok("NL12", float(strip["best"]) <= LIMIT * forge10 and float(strip["hour"]) <= LIMIT * honest / WAKE_H,
			"STRIP: ten days of the strip bring %.0f at best (ten forge shifts %.0f), an hour of its work %.0f (an honest one %.0f)" % [strip["best"], forge10, strip["hour"], honest / WAKE_H], strip["rows"])
		if w == worlds[0]:
			_plants(honest)
			var was := _strip({"luxury": 5})
			_ok("NLP", float(was["hour"]) > LIMIT * honest / WAKE_H, "a measure of five bunches, and flax by the bolt, are caught by NL12", was["rows"])
		var deeds := _deeds()
		var bad: Array = []
		for k: String in deeds:
			if deeds[k].has("gain") and float(int(deeds[k]["gain"]) - int(deeds[k]["watch"])) > most:
				bad.append(k)
		_ok("NL9", bad.is_empty(), "DEEDS: a price he raised himself leaves at most %.0f after the watch" % most, deeds)
		var fire: Dictionary = deeds.get("burn_granary", {})
		var crimes := _crimes(w[0], w[1]) if w == worlds[0] else {"best": 0.0, "what": "", "rows": {}}      # a session for each: one world
		crimes["rows"]["the granary, fined"] = int(fire.get("gain", 0)) - int(fire.get("watch", 0))
		crimes["rows"]["the granary, the cell"] = int(fire.get("gain", 0))
		var worst := maxf(float(crimes["best"]), float(int(fire.get("gain", 0))))
		_ok("NL11", worst <= 7.0 * most, "CRIME: %.0f in a week at best (%.2f honest weeks), at most %.0f" % [worst, worst / (7.0 * honest), 7.0 * most], crimes)
		if crimes.has("planted"):
			_ok("NLP", float(int(crimes["planted"])) > 7.0 * most, "tills that fill again at once are caught by NL11", "%d in a week" % int(crimes["planted"]))
		print("  world %s: %d ms" % [str(w), Time.get_ticks_msec() - t0])
		_shut()
	print("W NO MONEY LOOP: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
