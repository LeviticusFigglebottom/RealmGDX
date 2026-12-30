extends SceneTree
## Cloud W: his shops and stalls on the page "Companions & Holdings": TownOwnTrade.holdings(session, slot), headless, no world.
##   HO1 nothing owned: no row, and asking lays no record down
##   HO2 a shop and a stall by the week: ids, kinds, town, place, till, hands in words
##   HO3 the week is the last settled one with its day, its lines add up; {} before the first
##   HO4 late rent: how much, where, by when; it is lost on the very day the row says (the week is run)
##   HO5 paid at the stall, the danger is gone; without the coin it is not (planted)
##   HO6 nobody has looked in: the same, and quiet while it is far off
##   HO7 it writes nothing: the record, read as a save gives it, is the same to the letter after a hundred readings
##   HO8 an old save that counted the weeks only has the sum
##   HO10 what lies in the storeroom, by goods
##   HO9 down the road of the old valley the place cannot be marked
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_town_holdings.gd

const SEED := 424242
const DAY := 1440

var _fails := 0


class Clock extends RefCounted:
	var tick := 0
	func get_tick() -> int:
		return tick


class Things extends RefCounted:
	var item_ledger: ItemLedger = null


class Session extends RefCounted:
	var m9_world := Things.new()
	var chronicle := Clock.new()
	var active_settlement_id := 11
	func settlement_name(id := 0) -> String:
		return {11: "Belorgard", 7: "Galormar", 9: "Zanigard"}.get(id if id != 0 else active_settlement_id, "?")


func _ok(id: String, cond: bool, what: String, more := "") -> void:
	print("PASS " if cond else "FAIL ", id, " ", what, "" if cond else ": " + more)
	if not cond:
		_fails += 1


func _biz(sid: String, bid: String, nm: String) -> Dictionary:
	return {"bid": bid, "kind": "general_shop", "sid": sid, "index": 0, "name": nm, "keeper": "Ada Keeper", "staff": [], "wealth": 1, "culture": "", "family": "",
		"building_id": "b1", "pos": Vector3(12, 3, -40), "why": "", "town": "Galormar"}


func _ctx() -> Dictionary:
	return {"seed": SEED, "slot": 0, "crises": [], "lord": false, "hazards": true}


func _row(rows: Array[Dictionary], kind: String) -> Dictionary:
	for r: Dictionary in rows:
		if r["kind"] == kind:
			return r
	return {}


## The first day on which settling takes `e` from him.
func _lost_on(e_in: Dictionary, today: int, ctx: Dictionary) -> int:
	var e := e_in.duplicate(true)
	for d in range(today, today + 200):
		if TownOwn.week_of(d) > int(e["week"]):
			TownOwn.settle(e, TownOwn.week_of(d), ctx)
			if String(e.get("lost", "")) != "":
				return d
	return -1


func _initialize() -> void:
	var s := Session.new()
	_ok("HO1", TownOwnTrade.holdings(s, 0).is_empty() and not s.has_meta(TownLifeLog.META) and TownOwnTrade.holdings(null, 0).is_empty(), "nobody has anything, and asking lays nothing down")
	var lg := TownLifeLog.new()
	s.set_meta(TownLifeLog.META, lg)
	_ok("HO1", TownOwnTrade.holdings(s, 0).is_empty() and lg.to_dict(0).is_empty(), "nor with a town's log")

	var day0 := 70
	s.chronicle.tick = day0 * DAY + 600
	var rec := lg.part(0, TownOwn.PART)
	rec.merge(TownOwn.blank_record())
	TownOwn.buy(rec, SEED, 0, _biz("valley", "valley:general_shop", "The Painted Cart"), 5000, 900, day0)
	var village := {"sid": "s7", "tier": "village", "wealth": 1, "name": "Galormar"}
	TownOwnTrade.take_pitch(rec, SEED, 0, village, _biz("s7", "s7:own:general_shop", "Galormar's Chalk-Mark Stall"), 500, day0)
	var shop := TownOwn.entry(rec, "valley:general_shop")
	var stall := TownOwn.entry(rec, "s7:own:general_shop")
	for e: Dictionary in [shop, stall]:
		e["rival"] = {}
		e["staff"] = [{"name": "Hob", "trait": "thief", "wage": 15}]
	var rows := TownOwnTrade.holdings(s, 0)
	var r0 := _row(rows, "shop")
	var r1 := _row(rows, "stall")
	_ok("HO2", rows.size() == 2 and r0["id"] == "shop:valley:general_shop" and r0["town"] == "Belorgard" and r0["sid"] == "valley" and r0["pos"] == Vector3(12, 3, -40), "a shop at home", str(r0))
	_ok("HO2", r1["id"] == "stall:s7:own:general_shop" and r1["town"] == "Galormar" and r1["sid"] == "s7" and (r1["hands"] as Array)[0]["trait"] == TownOwn._trait("trait_words", "thief") and r1["till"] == 0, "a stall at Galormar, its hand in words", str(r1))
	_ok("HO3", (r1["week"] as Dictionary).is_empty() and r1["urgent"] == "" and r1["lost_in_days"] == -1, "before the first week's end there is no week and no danger", str(r1))

	var today := day0
	var sums := true
	for wn in range(11, 60):
		for e: Dictionary in [shop, stall]:
			e["seen"] = wn
			TownOwn.settle(e, wn, _ctx())
		today = wn * 7
		s.chronicle.tick = today * DAY + 30
		for r: Dictionary in TownOwnTrade.holdings(s, 0):
			var w: Dictionary = r["week"]
			sums = sums and int(w["takings"]) + int(w["goods"]) - int(w["wages"]) - int(w["rent"]) - int(w["tax"]) - int(w["robbed"]) == int(w["net"])
			sums = sums and int(w["tick"]) / DAY == today - 1
	_ok("HO3", sums, "49 weeks of both: each week's lines add up and it ended yesterday", str(TownOwnTrade.holdings(s, 0)))
	_ok("HO4", _row(TownOwnTrade.holdings(s, 0), "stall")["urgent"] == "", "the rent paid out of the till is no danger")

	# Hard weeks: the till falls short of the rent.
	var hard := _ctx().merged({"people_bp": 1, "crises": ["siege", "famine"]}, true)
	stall["till"] = 0
	stall["staff"] = []
	stall["seen"] = 60
	TownOwn.settle(stall, 60, hard)
	shop["seen"] = 60
	TownOwn.settle(shop, 60, _ctx())
	today = 60 * 7 + 2
	s.chronicle.tick = today * DAY + 700
	r1 = _row(TownOwnTrade.holdings(s, 0), "stall")
	var owed := int(r1["owed"])
	var gone := _lost_on(stall, today, hard)
	_ok("HO4", owed > 0 and owed <= int(stall["rent"]) and String(r1["urgent"]).contains(str(owed)) and String(r1["urgent"]).contains("Galormar's Chalk-Mark Stall") and String(r1["urgent"]).contains("within %d days" % r1["lost_in_days"])
		and r1["cure_pos"] == r1["pos"], "late rent is said with the sum, the place and the days", str(r1))
	_ok("HO4", gone == today + int(r1["lost_in_days"]), "and it is lost on that very day (%d)" % gone, str([today, r1["lost_in_days"], gone]))
	print("  ", r1["urgent"])
	s.chronicle.tick = (gone - 1) * DAY + 700
	_ok("HO4", String(_row(TownOwnTrade.holdings(s, 0), "stall")["urgent"]).contains(TownOwn.word("hold_by_today")), "on the last day: before the day is out", str(_row(TownOwnTrade.holdings(s, 0), "stall")))
	s.chronicle.tick = today * DAY + 700

	var no := TownOwnTrade.pay_rent(rec, "s7:own:general_shop", owed - 1)
	_ok("HO5", not bool(no["ok"]) and int(no["paid"]) == 0 and int(stall["owed"]) == owed, "planted: with a copper too little it stays owed", str(no))
	var yes := TownOwnTrade.pay_rent(rec, "s7:own:general_shop", owed)
	r1 = _row(TownOwnTrade.holdings(s, 0), "stall")
	_ok("HO5", bool(yes["ok"]) and int(yes["paid"]) == owed and r1["urgent"] == "" and r1["owed"] == 0 and r1["lost_in_days"] == -1 and r1["cure_pos"] == null, "paid, the danger is gone", str(r1))
	_ok("HO5", _lost_on(stall, today, hard) == gone + 7, "and the weeks are counted anew", str(_lost_on(stall, today, hard)))
	_ok("HO5", not bool(TownOwnTrade.pay_rent(rec, "s7:own:general_shop", 999)["ok"]) and not bool(TownOwnTrade.pay_rent(rec, "s8:x", 999)["ok"]), "nothing owed, nothing taken; nor for a stall that is not his")

	# Both at once: the sooner danger is said, and the sum with it.
	var both := stall.duplicate(true)
	both["owed"] = 12
	both["late"] = 1
	both["seen"] = int(both["week"]) - int(TownOwn.cfg("neglect")["lost_after"])
	var rb := TownOwnTrade.holding(s, both, today)
	_ok("HO6", String(rb["urgent"]).contains("look over the books") and String(rb["urgent"]).contains("12 "), "neglected and in debt: he hears of both", str(rb["urgent"]))

	# Nobody looks in.
	var warn := int(TownOwn.cfg("holdings")["warn_days"])
	var last := (int(shop["seen"]) + int(TownOwn.cfg("neglect")["lost_after"])) * 7
	s.chronicle.tick = (last - warn - 1) * DAY
	_ok("HO6", _row(TownOwnTrade.holdings(s, 0), "shop")["urgent"] == "", "far off, nothing is said")
	s.chronicle.tick = (last - 9) * DAY
	r0 = _row(TownOwnTrade.holdings(s, 0), "shop")
	_ok("HO6", r0["lost_in_days"] == 9 and String(r0["urgent"]).contains("The Painted Cart") and String(r0["urgent"]).contains("within 9 days") and r0["owed"] == 0 and _lost_on(shop, last - 9, _ctx()) == last, "nine days before it is let to another, he is told to look in", str(r0))
	print("  ", r0["urgent"])

	_ok("HO10", (_row(TownOwnTrade.holdings(s, 0), "shop")["stock"] as Array).is_empty(), "no ledger, no stock")
	var led := ItemLedger.new()
	led.on_join_slot(0, 1001, 0)
	s.m9_world.item_ledger = led
	var cid := TownOwnTrade.STORE_PREFIX + "valley:general_shop"
	led.ensure_away(0, cid, {"kind": "own_shop", "bid": "valley:general_shop"})
	led.add_goods(0, "cloth", 3, {}, cid)
	led.add_goods(0, "grain", 7, {}, cid)
	led.add_goods(0, "iron", 9, {})
	var held := var_to_str(led.slot_state(0))
	rows = TownOwnTrade.holdings(s, 0)
	_ok("HO10", str(_row(rows, "shop")["stock"]) == str([{"good": "grain", "n": 7}, {"good": "cloth", "n": 3}]) and (_row(rows, "stall")["stock"] as Array).is_empty() and var_to_str(led.slot_state(0)) == held,
		"what lies in the storeroom, not what he carries; the ledger is as it was", str(_row(rows, "shop")["stock"]))

	# A record as a save gives it: read only.
	var raw: Dictionary = JSON.parse_string(JSON.stringify(rec))
	lg.slot(0)["parts"] = {TownOwn.PART: raw}
	var before := var_to_str(lg.slot(0))
	var first := str(TownOwnTrade.holdings(s, 0))
	var same := true
	for _i in 100:
		same = same and str(TownOwnTrade.holdings(s, 0)) == first
	_ok("HO7", same and var_to_str(lg.slot(0)) == before, "a hundred readings write nothing")
	TownOwn.normalize(raw)
	_ok("HO7", var_to_str(lg.slot(0)) != before, "planted: a reader that sets the record right in place is seen")
	var old := TownOwn.entry(raw, "s7:own:general_shop")
	old.erase("owed")
	old["late"] = 1.0
	_ok("HO8", _row(TownOwnTrade.holdings(s, 0), "stall")["owed"] == int(old["rent"]), "an older save counted the weeks: a week's rent is owed", str(_row(TownOwnTrade.holdings(s, 0), "stall")))
	old["sid"] = "valley_9"
	old["town_id"] = 9
	r1 = _row(TownOwnTrade.holdings(s, 0), "stall")
	_ok("HO9", r1["pos"] == null and r1["cure_pos"] == null and r1["town"] == "Zanigard" and r1["sid"] == "s9" and r1["urgent"] != "", "down the road there is no mark, but its town is named", str(r1))

	print("test_town_holdings: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
