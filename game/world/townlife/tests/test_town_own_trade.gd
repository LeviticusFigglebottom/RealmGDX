extends SceneTree
## Cloud W: the pure rules that tie an owned business to its town (TownOwnTrade), headless, no world.
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_town_own_trade.gd

const SEED := 424242
const KIND := "general_shop"
const HONEST_DAY_CP := 75     # as test_w_grain_run_live

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	print("PASS " if cond else "FAIL ", what)
	if not cond:
		_fails += 1


func _biz(kind := KIND, wealth := 1, sid := "t1") -> Dictionary:
	return {"bid": "%s:%s" % [sid, kind], "kind": kind, "sid": sid, "index": 0, "name": "Test Business", "keeper": "Ada Keeper", "staff": [],
		"wealth": wealth, "culture": "", "family": "", "building_id": "b1", "pos": Vector3(1, 2, 3), "why": "", "town": "Testford"}


func _own(kind := KIND, day := 70) -> Dictionary:
	var e := TownOwn.new_entry(SEED, 0, _biz(kind), 1290, day, false)
	e["rival"] = {}
	e["staff"] = [{"name": "Ada Keeper", "trait": "honest", "wage": 20}]
	return e


func _ctx(more := {}) -> Dictionary:
	var c := {"seed": SEED, "slot": 0, "crises": [], "lord": false}
	c.merge(more, true)
	return c


func _sum(rows: Array, k: String) -> int:
	var n := 0
	for r: Dictionary in rows:
		n += int(r[k])
	return n


func _initialize() -> void:
	# The town's people and prices.
	var e := _own()
	var plain := int(TownOwn.week_result(e, 12, _ctx())["takings"])
	_ok(plain > 0 and int(TownOwn.week_result(e, 12, _ctx({"people_bp": 5000}))["takings"]) < plain, "half the people, less custom (from %d)" % plain)
	_ok(int(TownOwn.week_result(e, 12, _ctx({"dear_bp": 40000}))["takings"]) < plain, "a dear board, less custom")
	_ok(int(TownOwn.week_result(e, 12, _ctx({"people_bp": 10000, "dear_bp": 10000}))["takings"]) == plain, "a town as it was, the same week")

	# The first week runs from the day he came.
	var late := _own(KIND, 76)
	_ok(int(TownOwn.week_result(late, 10, _ctx())["takings"]) < int(TownOwn.week_result(late, 11, _ctx())["takings"]) / 3, "bought on the last day of a week: a day's custom, not a week's")

	# His own goods sell in place of what the shop would buy in, at the town's price, and no further.
	var c := _ctx({"goods": {"grain": 40, "timber": 5}, "prices": {"grain": 9, "timber": 9}, "spent": {}})
	var es := _own()
	es["week"] = 10
	var w1 := TownOwn.settle(es, 11, c)
	var sold: Dictionary = c["sold"]
	var n_sold := _sum([{"n": int(sold.get("grain", 0)) + int(sold.get("timber", 0))}], "n")
	_ok(n_sold > 0 and _sum(w1, "goods") == n_sold * 9, "goods from the storeroom sell at the town's price (%d for %d)" % [n_sold, _sum(w1, "goods")])
	_ok(int((c["goods"] as Dictionary)["grain"]) == 40 - int(sold.get("grain", 0)), "what is sold leaves the storeroom")
	var cap := int((TownOwn.cfg("trade")["town_cap"] as Array)[1])
	_ok(_sum(w1, "takings") + _sum(w1, "goods") <= cap, "takings and goods stay inside what the town spends (%d of %d)" % [_sum(w1, "takings") + _sum(w1, "goods"), cap])
	# Planted fault: goods with no price on the town's board sell for nothing and stay.
	var c0 := _ctx({"goods": {"grain": 40}, "prices": {}, "spent": {}})
	TownOwn.settle(_own().merged({"week": 10}, true), 11, c0)
	_ok(int((c0["goods"] as Dictionary)["grain"]) == 40, "planted fault: goods without a price do not turn into coin")

	# Seven shops in one town take no more than the town has for him; the bound catches a town without one.
	var kinds := ["general_shop", "inn", "smith", "bakery", "stable", "tailor", "tavern"]
	var spent: Dictionary = {}
	var free := 0
	for k: String in kinds:
		var ek := _own(k)
		ek["week"] = 12
		ek["bid"] = "t1:" + k
		free += _sum(TownOwn.settle(ek.duplicate(true), 13, _ctx()), "takings")
		TownOwn.settle(ek, 13, _ctx({"spent": spent}))
	_ok(int(spent[12]) <= cap and int(spent[12]) > cap / 2, "seven shops in one town: %d a week, the town's %d" % [int(spent[12]), cap])
	_ok(free > cap, "planted fault: without the town's bound they would take %d" % free)

	# A year of one shop, minded: about a day's honest work a week, never two.
	var year := _own()
	year["week"] = 10
	var yc := _ctx({"hazards": true, "spent": {}})
	var net := 0
	for wn in range(11, 63):
		year["seen"] = wn - 1
		net += _sum(TownOwn.settle(year, wn, yc), "net")
	print("a year of a general shop, minded: %d a week" % (net / 52))
	_ok(net / 52 >= HONEST_DAY_CP / 2 and net / 52 <= HONEST_DAY_CP * 2, "a shop pays about a day's work a week (%d)" % (net / 52))

	# Lease: rent down, then rent out of the till; three weeks missed and it is gone.
	var rec := TownOwn.blank_record()
	var price := TownOwn.sale_price(_biz())
	var r := TownOwnTrade.lease(rec, SEED, 0, _biz(), TownOwnTrade.down_of(price) - 1, price, 70)
	_ok(not bool(r["ok"]) and (rec["owned"] as Dictionary).is_empty(), "planted fault: a lease without the coin is refused")
	r = TownOwnTrade.lease(rec, SEED, 0, _biz(), 150, price, 70)
	var el := TownOwn.entry(rec, "t1:" + KIND)
	_ok(bool(r["ok"]) and int(r["paid"]) <= 150 and int(r["paid"]) < price / 5, "a newcomer's purse takes a lease (%d down of a price of %d, %d a week)" % [int(r["paid"]), price, int(el["rent"])])
	el["rival"] = {}
	_ok(int(TownOwn.week_result(el, 11, _ctx())["rent"]) == 0 and int(TownOwn.week_result(el, 14, _ctx())["rent"]) == int(el["rent"]), "the weeks paid down owe nothing, the next do")
	el["seen"] = 14
	el["week"] = 14
	var rows := TownOwn.settle(el, 18, _ctx())
	_ok(_sum(rows, "net") > 0, "a leased shop pays its rent and leaves something (%d in 4 weeks)" % _sum(rows, "net"))
	_ok(TownOwnTrade.resale(el, price, 30) == 0, "a leased shop is not his to sell")
	var ew := el.duplicate(true)
	ew["week"] = 20
	ew["till"] = 0
	ew["staff"] = []
	TownOwn.settle(ew, 30, _ctx({"people_bp": 1, "dear_bp": 90000, "crises": ["siege", "famine"]}))
	_ok(String(ew.get("lost", "")) == "rent", "rent missed three weeks running: the keeper takes it back (week %d)" % int((ew["ledger"] as Array).back()["week"]))

	# Neglect: slack work, then the shop is let to another; an owner who comes by keeps it.
	var en := _own()
	en["week"] = 10
	var nr := TownOwn.settle(en, 22, _ctx({"hazards": true}))
	_ok(String(en.get("lost", "")) == "neglect" and nr.size() == 12, "twelve weeks away and it is gone (%d)" % nr.size())
	_ok(int(TownOwn.week_result(_own(), 14, _ctx({"hazards": true}))["takings"]) < int(TownOwn.week_result(_own(), 14, _ctx())["takings"]), "the work is slack when nobody looks in")
	_ok(String(year.get("lost", "")) == "", "planted fault: a year minded is not neglect")

	# A full till draws thieves, an emptied one does not.
	var hits := 0
	var empty_hits := 0
	for i in 200:
		var er := _own()
		er["bid"] = "t%d:x" % i
		hits += int(TownOwnTrade.robbed(er, 900, 18, _ctx({"hazards": true})) > 0)
		empty_hits += int(TownOwnTrade.robbed(er, 80, 18, _ctx({"hazards": true})) > 0)
	_ok(hits > 30 and hits < 100 and empty_hits == 0, "a till of 900 is robbed %d weeks of 200, one of 80 never (%d)" % [hits, empty_hits])

	# Selling up: never for more than was paid, not at once.
	var eo := _own()
	_ok(TownOwnTrade.resale(eo, 1290, 11) == 0, "nobody buys a shop that changed hands last week")
	var got := TownOwnTrade.resale(eo, 1290, 16)
	_ok(got > 0 and got < 1290 and TownOwnTrade.resale(eo, 6000, 16) == got, "a buyer gives %d of 1290, whatever the town asks today" % got)
	_ok(TownOwnTrade.resale(eo, 903, 16) < got, "in hard times less")

	# A stall by the week on the square (own.json `pitch`).
	var village := {"sid": "t1", "tier": "village", "wealth": 1, "name": "Testford"}
	var wares := TownOwnTrade.pitch_kinds(village)
	var terms := TownOwnTrade.pitch_terms(1)
	_ok(wares.size() >= 2 and int(terms["down"]) <= 60, "a village lets a place for %d down, a newcomer can pay it (%s)" % [int(terms["down"]), str(wares)])
	var nets := {}
	for k: String in wares:
		var pr := {"owned": {}}
		var pb := _biz(k)
		pb["bid"] = "t1:own:" + k
		var took := TownOwnTrade.take_pitch(pr, SEED, 0, village, pb, 150, 70)
		var pe := TownOwn.entry(pr, String(pb["bid"]))
		_ok(bool(took["ok"]) and int(took["paid"]) == int(terms["down"]) and TownOwnTrade.is_pitch(pe) and TownOwnTrade.pitch_in(pr, "t1") == String(pb["bid"]), "he takes the place for a %s" % k)
		pe["rival"] = {}
		var alone := TownOwn.settle(pe.duplicate(true), 18, _ctx())
		pe["staff"] = [{"name": "Hob", "trait": "honest", "wage": 20}]
		var kept := TownOwn.settle(pe, 18, _ctx())
		nets[k] = _sum(kept.slice(2), "net") / 6
		_ok(_sum(alone, "takings") < _sum(kept, "takings"), "with nobody behind it a %s sells less (%d, %d)" % [k, _sum(alone, "takings"), _sum(kept, "takings")])
	_ok(nets.values().max() > 0 and nets.values().max() <= HONEST_DAY_CP, "after rent and wage a week leaves at most an honest day's pay: %s" % str(nets))
	var two := {"owned": {}}
	var b1 := _biz(wares[0])
	b1["bid"] = "t1:own:" + wares[0]
	var b2 := _biz(wares[1])
	b2["bid"] = "t1:own:" + wares[1]
	_ok(bool(TownOwnTrade.take_pitch(two, SEED, 0, village, b1, 500, 70)["ok"]) and not bool(TownOwnTrade.take_pitch(two, SEED, 0, village, b2, 500, 70)["ok"]), "one place to a town")
	_ok(String(TownOwnTrade.take_pitch({"owned": {}}, SEED, 0, village, b1, int(terms["down"]) - 1, 70)["why"]) == "short", "not without the money")
	var owes := TownOwn.entry(two, String(b1["bid"]))
	TownOwn.settle(owes, 20, _ctx({"people_bp": 1, "crises": ["siege", "famine"]}))
	_ok(String(owes.get("lost", "")) == "pitch" and int((owes["ledger"] as Array).back()["week"]) == int(owes["rent_from"]) + int(TownOwn.cfg("pitch")["late_max"]) - 1, "rent missed two weeks running: the place goes to another")
	var was: Variant = TownOwn.cfg("pitch")["custom_bp"]
	TownOwn.cfg("pitch")["custom_bp"] = 40000
	var rich := {"owned": {}}
	TownOwnTrade.take_pitch(rich, SEED, 0, village, b1, 500, 70)
	var re := TownOwn.entry(rich, String(b1["bid"]))
	re["rival"] = {}
	re["staff"] = [{"name": "Hob", "trait": "honest", "wage": 20}]
	var over := _sum(TownOwn.settle(re, 18, _ctx()).slice(2), "net") / 6
	TownOwn.cfg("pitch")["custom_bp"] = was
	_ok(over > HONEST_DAY_CP, "planted fault: a stall that sells like four shops is over the bound (%d)" % over)
	var kept_rec: Dictionary = TownOwn.normalize(JSON.parse_string(JSON.stringify(two)))
	_ok(TownOwnTrade.pitch_in(kept_rec, "t1") == String(b1["bid"]), "a save keeps it a stall by the week")

	# An old save's entry (no fields of this lane) loads and starts its count now.
	var old := _own()
	for k: String in ["town_id", "pop0", "dear0", "rent", "rent_from", "late", "seen", "stall"]:
		old.erase(k)
	old["week"] = 40
	var orec := {"owned": {"t1:" + KIND: old}}
	TownOwn.normalize(orec)
	_ok(int(old["seen"]) == 40 and int(old["rent"]) == 0 and String(old.get("lost", "")) == "", "an older save keeps its shop and starts its count now")

	print("test_town_own_trade: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
